# Troubleshooting log

[← Back to README](../README.md)

Real problems met while building the lab, how they were diagnosed, and the fix.

| # | Symptom | Diagnosis | Fix | Lesson |
|---|---|---|---|---|
| 1 | Installer looped / VM booted the ISO again | ISO still attached, optical drive before disk in boot order | Remove the ISO **after** starting the reboot | Boot order matters |
| 2 | `vm_fault: pager read error, pid 1 (init)` | ISO force-ejected while the live installer was still running from it | Power off, boot from disk — the installation was already complete | A live system pages its programs from its media |
| 3 | WAN and LAN both on 192.168.1.0/24 | pfSense default LAN overlapped the home network | LAN moved to 192.168.11.1/24 | Never overlap subnets on two interfaces |
| 4 | Windows Server stuck on "cannot find the Microsoft Software License Terms" | VirtualBox unattended install failed | Manual install from the ISO | — |
| 5 | Server had no GUI | Server Core edition chosen; 2019 cannot convert Core ↔ GUI | Reinstall with **Desktop Experience** | The choice is made at install time |
| 6 | `Name resolution of google.com failed` on the DMZ server | `Get-DnsClientServerAddress` returned `{}` | DNS set to 1.1.1.1 | Check the client before blaming the firewall |
| 7 | Package install failed: `Unable to update repository pfSense` | 2.7.2 after the 2.8 release | Branch saved again; `pkg-static clean -ay`, `pkg-static update -f` from the console shell | Old releases need care with repositories |
| 8 | HTTPS to the GUI timed out from the host while **ping worked** | No blocked SYN in the logs → packets dropped before filtering: bad TCP checksums from virtual NICs | **Disable hardware checksum offload / TSO / LRO** in pfSense, restart the host adapter | ICMP vs TCP behaviour points to offloading |
| 9 | GUI unreachable from a client after failed logins | Login Protection (anti brute-force) blocked the source IP | Wait, then reset the admin password with console option 3 | Built-in brute-force protection |
| 10 | WAN without an address on another network | Bridged clients refused by the university Wi-Fi | WAN switched to VirtualBox **NAT** + port forwards | Bridging depends on the upstream network |
| 11 | OpenVPN answered nothing after the WAN changed | Server bound to the WAN address that did not exist at boot | Interface set to **any**, service restarted; `Diagnostics → Sockets` shows `*:1194` | Check what a service listens on |
| 12 | OpenVPN over UDP: `TLS key negotiation failed`, 0 bytes received | **Packet capture on the WAN:** client packet in → pfSense **reply out** → *ICMP destination unreachable* from 10.0.2.2. pfSense worked; VirtualBox NAT could not return the UDP reply | Server, WAN rule and VirtualBox forward switched to **TCP 1194** | Capture packets instead of guessing |
| 13 | VPN from the LAN: `Server poll timeout` | Server still listening on UDP after the protocol change; LAN rules blocked TCP 1194 | Server saved as TCP + LAN rule TCP → LAN address:1194 | Check both the service and the path |
| 14 | Risk of routing loop for the LAN test | Pushed route 192.168.11.0/24 contains the VPN server itself | `route-nopull` + route only 192.168.12.0/24 | The tunnel must not route its own endpoint |
| 15 | UDP 443 blocked from the LAN although 443 is allowed | It is **QUIC (HTTP/3)** over UDP; `Web_Ports` is allowed for TCP only | None needed: browsers fall back to TCP | A rule's protocol matters as much as its port |
