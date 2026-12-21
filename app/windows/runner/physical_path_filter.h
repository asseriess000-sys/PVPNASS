#ifndef RUNNER_PHYSICAL_PATH_FILTER_H_
#define RUNNER_PHYSICAL_PATH_FILTER_H_

#include <winsock2.h>
#include <ws2tcpip.h>
#include <iphlpapi.h>

#include <cstring>

#include "physical_paths.h"

// IP address churn, local-only virtual devices and changes to a VPN tunnel
// do not identify a new physical connection. Avoid guessing from names.
inline void AddPhysicalPath(const MIB_IF_ROW2& row,
                            PhysicalPaths::Snapshot& snapshot) {
  const auto flags = row.InterfaceAndOperStatusFlags;
  if (!flags.HardwareInterface || !flags.ConnectorPresent ||
      flags.FilterInterface || flags.EndPointInterface ||
      flags.NotMediaConnected || row.OperStatus != IfOperStatusUp ||
      row.MediaConnectState == MediaConnectStateDisconnected ||
      row.TunnelType != TUNNEL_TYPE_NONE) {
    return;
  }
  switch (row.Type) {
    case IF_TYPE_ETHERNET_CSMACD:
    case IF_TYPE_IEEE80211:
    case IF_TYPE_WWANPP:
    case IF_TYPE_WWANPP2:
      break;
    default:
      return;
  }
  PhysicalPaths::Path path{};
  path.first = row.InterfaceLuid.Value;
  static_assert(sizeof(row.NetworkGuid) == sizeof(path.second));
  std::memcpy(path.second.data(), &row.NetworkGuid, sizeof(row.NetworkGuid));
  snapshot.insert(path);
}

#endif  // RUNNER_PHYSICAL_PATH_FILTER_H_
