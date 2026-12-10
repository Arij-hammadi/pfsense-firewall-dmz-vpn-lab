# 3 — Firewall rules

[← Back to README](../README.md)

## Principles applied
| Principle | Meaning in pfSense |
|---|---|
| Rules apply where traffic **enters** | LAN client traffic is filtered on the **LAN** tab, DMZ server traffic on the **DMZ** tab |
| **First match wins** | Rules are read top to bottom; order matters |
| **Implicit deny** | Anything not explicitly allowed is blocked |
| **Stateful** | Only the outgoing direction is allowed; replies are matched by the state table |
| **Least privilege** | Allow only what is needed, block and **log** the rest |
| **Aliases** | `Web_Ports` = 80, 443 keeps rules readable |

![Alias](../screenshots/10-alias-web-ports.png)

## LAN rules
The default "allow LAN to any" rules were **disabled** (kept for comparison) and replaced by:

| # | Action | Protocol | Destination | Port | Purpose |
|---|---|---|---|---|---|
| 1 | Pass | any | LAN address | 443, 80 | Anti-lockout (built-in) |
| 2 | Pass | TCP | LAN address | 1194 | OpenVPN tests from the LAN |
| 3 | Pass | TCP/UDP | LAN address | 53 | DNS **only** to pfSense |
| 4 | Block (log) | TCP/UDP | any | 53 | Anti-bypass: no external DNS |
| 5 | Pass | TCP | any | Web_Ports | Web browsing |
| 6 | Pass | ICMP echo request | any | — | Ping for tests |
| 7 | Block (log) | any | any | any | Everything else, logged |

![LAN rules](../screenshots/06-firewall-rules-lan.png)

Test: port 443 works, port 8080 to the same server is blocked while the server still answers
ping — the firewall filters **by port**, not by host.

![Port filtering](../screenshots/20-port-filtering-tests.png)

> Note: Edge also tries **UDP 443 (QUIC / HTTP/3)**, which is blocked by rule 7 because
> `Web_Ports` is allowed for TCP only; the browser falls back to TCP 443.

## DMZ rules — isolating the exposed server
| # | Action | Destination | Port | Purpose |
|---|---|---|---|---|
| 1 | Block (log) | LAN subnets | any | A compromised server must not reach internal PCs |
| 2 | Block (log) | This Firewall (self) | any | No access to the pfSense GUI/SSH from the DMZ |
| 3 | Pass TCP/UDP | any | 53 | DNS for updates |
| 4 | Pass TCP | any | Web_Ports | Windows updates over HTTP/HTTPS |

The two block rules **must** come first: the pass rules use destination "any", which includes the LAN.

![DMZ rules](../screenshots/07-firewall-rules-dmz.png)
![DMZ isolation tests](../screenshots/17-dmz-isolation-tests.png)

## WAN rules
| Action | Protocol | Destination | Port | Origin |
|---|---|---|---|---|
| Pass | TCP | 192.168.12.2 | 80 | Created by the NAT port forward |
| Pass | TCP | WAN address | 1194 | Created by the OpenVPN wizard (changed from UDP to TCP) |

Everything else arriving on the WAN is dropped (default deny, plus bogon blocking).

![WAN rules](../screenshots/08-firewall-rules-wan.png)

## Logs
**Status → System Logs → Firewall** shows the blocked attempts with the rule that matched:
external DNS (8.8.8.8:53) blocked by the anti-bypass rule, other LAN traffic, DMZ broadcasts.

![Firewall logs](../screenshots/29-firewall-logs.png)
