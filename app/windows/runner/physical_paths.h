#ifndef RUNNER_PHYSICAL_PATHS_H_
#define RUNNER_PHYSICAL_PATHS_H_

#include <windows.h>

#include <array>
#include <cstdint>
#include <optional>
#include <set>
#include <utility>

// A snapshot lives only inside the Windows runner. Dart receives a change
// signal with no identifiers, addresses, interface names or network names.
class PhysicalPaths final {
 public:
  using Path = std::pair<uint64_t, std::array<uint8_t, 16>>;
  using Snapshot = std::set<Path>;

  explicit PhysicalPaths(HWND window) : window_(window) {}
  ~PhysicalPaths();
  PhysicalPaths(const PhysicalPaths&) = delete;
  PhysicalPaths& operator=(const PhysicalPaths&) = delete;

  bool Start();
  bool Changed(UINT message, WPARAM parameter);

 private:
  HWND window_;
  HANDLE interfaces_ = nullptr;
  HANDLE addresses_ = nullptr;
  UINT_PTR timer_ = 0;
  std::optional<Snapshot> previous_;
};

#endif  // RUNNER_PHYSICAL_PATHS_H_
