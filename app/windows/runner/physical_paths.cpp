#include "physical_path_filter.h"

#include <memory>

namespace {
constexpr UINT kHint = WM_APP + 0x6B1;
constexpr UINT_PTR kSettle = 0x5056504E;

// IP Helper can call these on worker threads. Never wait for the UI thread
// here as it also owns cancellation. No callback holds a pointer to Dart.
void CALLBACK OnInterface(PVOID context, PMIB_IPINTERFACE_ROW,
                          MIB_NOTIFICATION_TYPE) {
  PostMessageW(static_cast<HWND>(context), kHint, 0, 0);
}

void CALLBACK OnAddress(PVOID context, PMIB_UNICASTIPADDRESS_ROW,
                        MIB_NOTIFICATION_TYPE) {
  PostMessageW(static_cast<HWND>(context), kHint, 0, 0);
}

std::optional<PhysicalPaths::Snapshot> ReadPaths() {
  PMIB_IF_TABLE2 table = nullptr;
  if (GetIfTable2(&table) != NO_ERROR || !table) return std::nullopt;
  std::unique_ptr<MIB_IF_TABLE2, decltype(&FreeMibTable)> owned(
      table, &FreeMibTable);
  PhysicalPaths::Snapshot result;
  for (ULONG i = 0; i < table->NumEntries; ++i) {
    AddPhysicalPath(table->Table[i], result);
  }
  return result;
}
}  // namespace

bool PhysicalPaths::Start() {
  if (!window_ ||
      NotifyIpInterfaceChange(AF_UNSPEC, OnInterface, window_, FALSE,
                              &interfaces_) != NO_ERROR) {
    return false;
  }
  // Also catch a network change on the same adapter. Addresses themselves
  // are never used as identity. The interface callback suffices as fallback.
  NotifyUnicastIpAddressChange(AF_UNSPEC, OnAddress, window_, FALSE,
                               &addresses_);
  previous_ = ReadPaths();
  return previous_.has_value();
}

bool PhysicalPaths::Changed(UINT message, WPARAM parameter) {
  if (message == kHint) {
    if (timer_) return false;
    // The first event is handled immediately. Coalesce the remaining hints
    // and sample once more after Windows updates the network association.
    timer_ = SetTimer(window_, kSettle, 750, nullptr);
  } else if (message == WM_TIMER && timer_ && parameter == timer_) {
    KillTimer(window_, timer_);
    timer_ = 0;
  } else {
    return false;
  }
  auto next = ReadPaths();
  if (!next || next == previous_) return false;
  previous_ = std::move(next);
  return true;
}

PhysicalPaths::~PhysicalPaths() {
  if (interfaces_) CancelMibChangeNotify2(interfaces_);
  if (addresses_) CancelMibChangeNotify2(addresses_);
  if (timer_) KillTimer(window_, timer_);
}
