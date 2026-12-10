# 1 — Lab setup on VirtualBox

[← Back to README](../README.md)

## Environment
| Component | Version / details |
|---|---|
| Host | Windows 11 laptop, VirtualBox 7 |
| Firewall | pfSense CE **2.7.2** (offline ISO from the Netgate mirror, same version as the original lab) |
| LAN client | Windows 10 21H2 (32-bit) |
| DMZ server | Windows Server 2019 Standard **(Desktop Experience)** |

## VMware → VirtualBox mapping
The original lab is written for VMware Workstation. Equivalent settings used:

| VMware (original guide) | VirtualBox (this lab) |
|---|---|
| Virtual Network Editor | File → Tools → Network Manager |
| VMnet11 (host-only, LAN) | Host-Only Ethernet Adapter **#2** — 192.168.11.0/24 |
| VMnet12 (host-only, DMZ) | Host-Only Ethernet Adapter **#3** — 192.168.12.0/24 |
| Adapter "Custom → VMnet11" | Adapter "Host-only Adapter → #2" |
| em0 / em1 / em2 | Same names, with the **Intel PRO/1000 MT Desktop** adapter type |

## Host-only networks
| Network | Host address | DHCP | Why |
|---|---|---|---|
| #2 (LAN) | 192.168.11.100/24 | **Disabled** | All hosts use static IPs; a second DHCP server would conflict with pfSense |
| #3 (DMZ) | 192.168.12.100/24 | **Disabled** | Same reason |

On Windows, the two host adapters were renamed **VBox-LAN** and **VBox-DMZ**, given their
gateway (192.168.11.1 / 192.168.12.1) as in the original guide, and an **interface metric
of 500** so that the host keeps using its Wi-Fi as the default route to the Internet.

![Host-only networks](../screenshots/01-virtualbox-host-only-networks.png)

## pfSense virtual machine
- Type **BSD / FreeBSD (64-bit)** — pfSense 2.7.2 is based on FreeBSD 14
- 2 GB RAM, 20 GB dynamic disk, BIOS boot (no EFI)
- 3 network adapters, all **Intel PRO/1000 MT Desktop** → `em0`, `em1`, `em2`

| Adapter | Attachment | pfSense | Role |
|---|---|---|---|
| 1 | NAT (originally *Bridged* to the Wi-Fi card) | em0 — **WAN** | Internet access |
| 2 | Host-only #2 | em1 — **LAN** | Internal clients |
| 3 | Host-only #3 | em2 — **DMZ** | Public-facing server |

![pfSense VM adapters](../screenshots/02-pfsense-vm-adapters.png)

### Why the WAN moved from Bridged to NAT
At home the WAN was bridged to the Wi-Fi and received an address from the home router.
On other networks (university Wi-Fi), bridged clients were refused and the WAN got no address.
The WAN was therefore switched to **VirtualBox NAT**, with two VirtualBox port forwards so the
host can still reach services "from the Internet side" (double NAT):

| Rule | Protocol | Host | Guest (pfSense WAN) | Purpose |
|---|---|---|---|---|
| OpenVPN | TCP | 127.0.0.1:1194 | 10.0.2.15:1194 | VPN access |
| WebDMZ | TCP | 127.0.0.1:8080 | 10.0.2.15:80 | Published web server |

![VirtualBox port forwarding](../screenshots/03-virtualbox-port-forwarding.png)

## Installation
Install pfSense → **Auto (ZFS)** → **stripe** (single disk) → disk `ada0` → reboot.
The ISO must be removed **after** the reboot starts (ejecting it before rebooting crashes
the live installer, which still runs from the CD).

## Console configuration
| Interface | Setting | Why |
|---|---|---|
| WAN (em0) | DHCP (IPv4 + IPv6) | Address provided by the upstream network |
| LAN (em1) | Static **192.168.11.1/24**, no upstream gateway, no DHCP server | It is the gateway of the internal network; the default 192.168.1.1 overlapped with the home network |
| WebGUI | HTTPS kept | Admin credentials stay encrypted |

![pfSense console](../screenshots/04-pfsense-console.png)

## Setup wizard and system settings
- Hostname `pfSense`, domain `home.arpa`, DNS 1.1.1.1 / 8.8.8.8
- Timezone **Africa/Tunis** (not `Etc/GMT+1`, whose sign is inverted: it means UTC−1)
- WAN: **"Block RFC1918 private networks" unchecked** — the lab's "Internet side" uses private
  addresses (home network, then VirtualBox NAT 10.0.2.2), which would otherwise be dropped
- Default admin password changed
- **System → Advanced → Networking:** hardware checksum offload, TSO and LRO **disabled**
  (recommended for virtual NICs — see [troubleshooting](troubleshooting.md))

![Dashboard](../screenshots/05-dashboard-interfaces.png)
