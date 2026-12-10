# 5 — OpenVPN remote access

[← Back to README](../README.md)

## Design
| Setting | Value | Why |
|---|---|---|
| Mode | Remote Access (SSL/TLS + User Auth) | Two factors: a **certificate** (something you have) + a **password** (something you know) |
| CA | `LabVPN-CA` (internal, 2048-bit, 10 years) | Signs the server and user certificates |
| Server certificate | `LabVPN-Server`, 398 days | Clients verify they talk to the real firewall (anti man-in-the-middle). Over 398 days, some platforms reject server certificates |
| TLS key | Generated (tls-crypt) | Packets without the key are dropped silently (anti-scan, anti-DoS) |
| Data ciphers | AES-256-GCM, AES-128-GCM, CHACHA20-POLY1305 | Modern authenticated encryption |
| Digest / DH | SHA256 / 2048 bits | |
| Tunnel network | 10.10.10.0/24 | pfSense = 10.10.10.1, clients get .2, .3… |
| Local networks | 192.168.11.0/24, 192.168.12.0/24 | Split tunnel: only company networks go through the VPN |
| Compression | Refused | Avoids the VORACLE attack |
| Interface | **any** | Survives WAN address changes (DHCP, bridge ↔ NAT) |
| Protocol / port | **TCP 1194** | UDP replies were dropped by VirtualBox NAT (see [troubleshooting](troubleshooting.md)) |

![OpenVPN server](../screenshots/12-openvpn-server.png)
![Certificate authority](../screenshots/13-certificate-authority.png)

## User
`vpnuser`, with a certificate signed by LabVPN-CA, and **not** a member of `admins`
(least privilege: VPN credentials cannot administer the firewall).

![User manager](../screenshots/14-user-manager.png)

## Firewall rules
- WAN: pass TCP → WAN address:1194 (created by the wizard)
- OpenVPN tab: pass traffic inside the tunnel (created by the wizard)
- LAN: pass TCP → LAN address:1194 (for the test from the LAN client)

## Client
- Profile exported with the **openvpn-client-export** package (Inline configuration)
- Client: **OpenVPN Connect** on the Windows 10 VM
- Profile adjustments for a test from inside the LAN (see [`configs/openvpn-client-adjustments.txt`](../configs/openvpn-client-adjustments.txt)):
  - `remote 192.168.11.1` — reach the server through its LAN address
  - `route-nopull` + `route 192.168.12.0 255.255.255.0` — the tunnel itself goes to 192.168.11.1;
    routing 192.168.11.0/24 *into* the tunnel would create a routing loop, so only the DMZ is routed through it

![Connected](../screenshots/24-vpn-connected.png)

## Proof: the path changes
| Without VPN — hop 1 = 192.168.11.1 (LAN routing) | With VPN — hop 1 = 10.10.10.1 (tunnel) |
|---|---|
| ![](../screenshots/23-vpn-before-tracert.png) | ![](../screenshots/25b-vpn-after-tests.png) |

The client receives a tunnel address and reaches the DMZ server through the encrypted tunnel:

![VPN tests](../screenshots/25a-vpn-after-tests.png)

pfSense side: real address of the client (192.168.11.2), virtual address in the tunnel, cipher AES-256-GCM.

![OpenVPN status](../screenshots/26-openvpn-status.png)

> At home (bridged WAN, UDP), the same VPN was also tested from the host PC through the WAN:
> the ping to 192.168.12.2 went from TTL 128 (direct host-only switch) to TTL 127 with
> `tracert` hop 1 = 10.10.10.1.
