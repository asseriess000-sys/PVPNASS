#include "flutter_window.h"
#include "physical_paths.h"

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <optional>

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::ProtectDisplay(bool enabled) {
  const HWND window = GetHandle();
  if (!window) return false;
  if (!enabled) {
    if (!display_affinity_added_) return true;
    if (!SetWindowDisplayAffinity(window, WDA_NONE)) return false;
    display_affinity_added_ = false;
    return true;
  }
  // Keep the protection of a previously secured window intact on exit.
  DWORD previous = WDA_NONE;
  if (GetWindowDisplayAffinity(window, &previous) && previous != WDA_NONE) {
    return true;
  }
  // WDA_EXCLUDEFROMCAPTURE is only defined in recent Windows SDKs.
  constexpr DWORD exclude_from_capture = 0x00000011;
  display_affinity_added_ =
      SetWindowDisplayAffinity(window, exclude_from_capture) != FALSE ||
      SetWindowDisplayAffinity(window, WDA_MONITOR) != FALSE;
  return display_affinity_added_;
}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  flutter::MethodChannel<flutter::EncodableValue> private_display_channel(
      flutter_controller_->engine()->messenger(), "pvpnass/private-display",
      &flutter::StandardMethodCodec::GetInstance());
  private_display_channel.SetMethodCallHandler(
      [this](const auto& call, auto result) {
        const auto* enabled = std::get_if<bool>(call.arguments());
        if (call.method_name() == "protect" && enabled) {
          result->Success(flutter::EncodableValue(ProtectDisplay(*enabled)));
        } else {
          result->NotImplemented();
        }
      });
  // The shell needs its own top-level HWND even when another app has focus.
  flutter::MethodChannel<flutter::EncodableValue> window_channel(
      flutter_controller_->engine()->messenger(), "pvpnass/desktop",
      &flutter::StandardMethodCodec::GetInstance());
  window_channel.SetMethodCallHandler(
      [this](const auto& call, auto result) {
        if (call.method_name() == "windowHandle") {
          result->Success(flutter::EncodableValue(
              static_cast<int64_t>(reinterpret_cast<intptr_t>(GetHandle()))));
        } else if (call.method_name() == "watchPhysicalPaths") {
          if (!paths_) {
            auto paths = std::make_unique<PhysicalPaths>(GetHandle());
            if (paths->Start()) paths_ = std::move(paths);
          }
          result->Success(flutter::EncodableValue(paths_ != nullptr));
        } else if (call.method_name() == "stopPhysicalPaths") {
          paths_.reset();
          result->Success();
        } else {
          result->NotImplemented();
        }
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  ProtectDisplay(false);
  paths_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (paths_ && paths_->Changed(message, wparam)) {
    flutter::MethodChannel<flutter::EncodableValue> channel(
        flutter_controller_->engine()->messenger(), "pvpnass/desktop",
        &flutter::StandardMethodCodec::GetInstance());
    channel.InvokeMethod("physicalPathChanged", nullptr);
    return 0;
  }
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
