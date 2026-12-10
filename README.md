# pfSense Firewall Lab — LAN / DMZ segmentation, NAT, DNS filtering & OpenVPN

A complete virtual network-security lab built on **VirtualBox** around **pfSense CE 2.7.2**:
three security zones (WAN / LAN / DMZ), a published IIS web server, least-privilege firewall
rules, DNS-based blocking of a social network with anti-bypass, and certificate-based
**OpenVPN** remote access.

> Based on a university lab (*Installation et Configuration de pfSense*, Ing. Meriam Taher)
> originally written for VMware Workstation, **adapted to VirtualBox** and **extended**
> with firewall hardening, NAT publishing, DNS filtering and VPN access.

---

## Architecture

```mermaid
flowchart TB
    INET(("Internet"))
    VBNAT["VirtualBox NAT<br/>10.0.2.2"]
    PF{{"pfSense CE 2.7.2"}}
    LAN["LAN — Windows 10 client<br/>192.168.11.2"]
    DMZ["DMZ — Windows Server 2019 + IIS<br/>192.168.12.2"]
    VPN["OpenVPN client<br/>tunnel 10.10.10.x"]

    INET --- VBNAT
    VBNAT -- "WAN em0 · 10.0.2.15 (DHCP)" --- PF
    PF -- "LAN em1 · 192.168.11.1/24" --- LAN
    PF -- "DMZ em2 · 192.168.12.1/24" --- DMZ
    VPN -. "OpenVPN TCP 1194 · AES-256-GCM" .- PF
```

| Zone | pfSense interface | Network | Host |
|---|---|---|---|
| WAN | em0 (VirtualBox NAT) | 10.0.2.0/24 — DHCP | pfSense 10.0.2.15 |
| LAN | em1 (Host-only #2) | 192.168.11.0/24 | Windows 10 — 192.168.11.2 |
| DMZ | em2 (Host-only #3) | 192.168.12.0/24 | Windows Server 2019 + IIS — 192.168.12.2 |
| VPN | ovpns1 | 10.10.10.0/24 | Remote clients |

---

## What was implemented

| # | Feature | Details |
|---|---|---|
| 1 | Lab setup on VirtualBox (VMware guide adapted) | [docs/01-setup.md](docs/01-setup.md) |
| 2 | LAN / DMZ segmentation + IIS web server in the DMZ | [docs/02-lan-dmz.md](docs/02-lan-dmz.md) |
| 3 | Least-privilege LAN rules (DNS, HTTP/HTTPS, ping only — everything else blocked and logged) | [docs/03-firewall-rules.md](docs/03-firewall-rules.md) |
| 4 | DMZ isolation (DMZ cannot reach the LAN or the firewall) | [docs/03-firewall-rules.md](docs/03-firewall-rules.md) |
| 5 | Web server published through the WAN (port forward / DNAT) | [docs/04-nat-dns-blocking.md](docs/04-nat-dns-blocking.md) |
| 6 | Facebook blocked at DNS level (Unbound `always_nxdomain`) + external DNS bypass blocked | [docs/04-nat-dns-blocking.md](docs/04-nat-dns-blocking.md) |
| 7 | OpenVPN remote access: internal CA, server & user certificates, TLS key, user + password | [docs/05-openvpn.md](docs/05-openvpn.md) |
| 8 | Troubleshooting log (checksum offloading, VirtualBox NAT and UDP, routing loop…) | [docs/troubleshooting.md](docs/troubleshooting.md) |

---

## Key results

### Least-privilege firewall rules (LAN)
![LAN rules](screenshots/06-firewall-rules-lan.png)

### Port filtering: HTTPS allowed, any other port blocked
![Port filtering](screenshots/20-port-filtering-tests.png)

### Social network blocked, even through an external DNS server
![Facebook DNS block](screenshots/21-facebook-dns-blocked.png)

### OpenVPN: the traffic to the DMZ goes through the tunnel
| Without VPN — first hop is the LAN gateway | With VPN — first hop is the tunnel endpoint |
|---|---|
| ![Before](screenshots/23-vpn-before-tracert.png) | ![After](screenshots/25b-vpn-after-tests.png) |

---

## Test matrix

| Test | Expected | Result | Evidence |
|---|---|---|---|
| LAN client reaches pfSense and the Internet | Reply, first hop 192.168.11.1 | ✅ | [18](screenshots/18-win10-network-tests.png) |
| LAN → DMZ web server | Page displayed | ✅ | [19](screenshots/19-win10-to-dmz-web.png) |
| LAN → portquiz.net:443 / :8080 | True / False | ✅ | [20](screenshots/20-port-filtering-tests.png) |
| `nslookup facebook.com` (via pfSense) / via 8.8.8.8 | NXDOMAIN / timeout | ✅ | [21](screenshots/21-facebook-dns-blocked.png) |
| facebook.com in the browser | DNS error | ✅ | [22](screenshots/22-facebook-browser-blocked.png) |
| DMZ → pfSense (ping) | Blocked (default deny) | ✅ | [15b](screenshots/15b-winserver-ipconfig-default-deny.png) |
| DMZ → Internet 443 / DMZ → LAN 3389 | True / False | ✅ | [17](screenshots/17-dmz-isolation-tests.png) |
| Web server published via WAN (`127.0.0.1:8080` → NAT → DMZ) | Page displayed | ✅ | [28](screenshots/28-site-published-via-nat.png) |
| VPN connection (TCP 1194, cert + password) | Connected, IP 10.10.10.x | ✅ | [24](screenshots/24-vpn-connected.png) · [26](screenshots/26-openvpn-status.png) |
| VPN client → DMZ server | Ping OK, first hop 10.10.10.1 | ✅ | [25a](screenshots/25a-vpn-after-tests.png) · [25b](screenshots/25b-vpn-after-tests.png) |
| Blocked traffic is logged | Entries in firewall logs | ✅ | [29](screenshots/29-firewall-logs.png) |

---

## Troubleshooting highlights

- **HTTPS to the GUI timed out from the host while ping worked** → hardware checksum offloading on virtual NICs; fixed by disabling offloading in pfSense.
- **Package repository errors on 2.7.2** → branch reset, cache cleaned, catalogue forced (`pkg-static clean -ay`, `pkg-static update -f`).
- **OpenVPN over UDP failed behind VirtualBox NAT** → a packet capture showed pfSense *did* answer, but VirtualBox returned *ICMP unreachable* for the UDP reply; switched the server to **TCP**.
- **Routing loop when connecting from the LAN** → client uses `route-nopull` and routes only the DMZ (`192.168.12.0/24`) into the tunnel.

Full write-up: [docs/troubleshooting.md](docs/troubleshooting.md)

---

## Repository structure

```text
.
├── README.md
├── docs/            # Step-by-step documentation for each part of the lab
├── screenshots/     # Evidence for every configuration step and test
├── configs/         # Configuration excerpts (no secrets)
└── scripts/         # PowerShell commands used on the Windows VMs
```

---

## Skills demonstrated

`pfSense` · `Firewall rules & least privilege` · `Network segmentation (DMZ)` · `NAT / port forwarding` ·
`DNS filtering (Unbound)` · `OpenVPN & PKI` · `VirtualBox networking` · `Windows Server / IIS` ·
`Packet capture analysis` · `Network troubleshooting`

---

## Security note

No secret is published in this repository: pfSense configuration backups, VPN profiles,
private keys, certificates and packet captures are excluded by [`.gitignore`](.gitignore).
All IP addresses shown are private lab addresses.

---

**Author:** Arij Hammadi — cybersecurity engineering student · [GitHub](https://github.com/Arij-hammadi)
