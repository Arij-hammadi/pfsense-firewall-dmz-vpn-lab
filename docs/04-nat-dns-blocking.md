# 4 — NAT publishing and DNS filtering

[← Back to README](../README.md)

## Publishing the DMZ web server (port forward / DNAT)
**Firewall → NAT → Port Forward**: WAN, TCP, destination *WAN address* port 80 →
redirect to **192.168.12.2:80**, with an associated WAN filter rule.

pfSense rewrites the **destination** of the packet (DNAT); the reply is translated back
through the state table. Visitors only ever see the firewall's address.

![Port forward](../screenshots/09-nat-port-forward.png)

Path tested from the host:
```text
Browser → 127.0.0.1:8080 → VirtualBox NAT → pfSense WAN 10.0.2.15:80 → port forward → 192.168.12.2:80
```
(At home, with a bridged WAN, the same site was reached at the WAN address on the home network.)

![Site published via NAT](../screenshots/28-site-published-via-nat.png)

| Access | Goes through pfSense? |
|---|---|
| Host → `http://192.168.12.2` (original lab test) | No — same virtual switch |
| Host → `http://127.0.0.1:8080` | **Yes** — NAT + WAN rule |

## Blocking a social network (Facebook)
### 1. DNS level — Unbound
**Services → DNS Resolver → Custom options** (see [`configs/unbound-custom-options.txt`](../configs/unbound-custom-options.txt)):

```text
server:
local-zone: "facebook.com" always_nxdomain
local-zone: "facebook.net" always_nxdomain
local-zone: "fb.com" always_nxdomain
```
`always_nxdomain` answers "non-existent domain" for the domain **and all its subdomains**.
DNS was chosen over IP rules because Facebook uses many CDN addresses that change.

![DNS resolver](../screenshots/11-dns-resolver-block.png)

### 2. Anti-bypass
- The client's DNS server is set to **pfSense (192.168.11.1)**
- LAN rule: DNS allowed **only** to the LAN address
- LAN rule: DNS to any other server **blocked and logged**
- DNS-over-TLS (853) is blocked by the final "block all" rule

| `nslookup` via pfSense → NXDOMAIN · via 8.8.8.8 → timeout | Browser |
|---|---|
| ![](../screenshots/21-facebook-dns-blocked.png) | ![](../screenshots/22-facebook-browser-blocked.png) |

### Limits (and what production would use)
Access by direct IP, a personal VPN, or DNS-over-HTTPS inside the browser could still bypass a
DNS block. In production: **pfBlockerNG** (category lists, IP feeds), a filtering proxy, and
blocking known DoH endpoints.
