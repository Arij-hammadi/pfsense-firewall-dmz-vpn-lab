# 2 — LAN and DMZ

[← Back to README](../README.md)

## LAN client (Windows 10)
- VirtualBox: a **single** adapter on Host-only #2 (no NAT adapter, so traffic cannot bypass the firewall)
- Static IP **192.168.11.2/24**, gateway **192.168.11.1**
- DNS: 1.1.1.1 at first, then **192.168.11.1 (pfSense)** once DNS filtering was enabled

`tracert -d 8.8.8.8` shows pfSense as the first hop: all client traffic goes through the firewall.

![Windows 10 network tests](../screenshots/18-win10-network-tests.png)

## DMZ interface
**Interfaces → Assignments → em2 → Add** → `OPT1` renamed **DMZ**:
- Static IPv4 **192.168.12.1/24**, no upstream gateway
- "Block private networks" and "Block bogon networks" **unchecked** (the DMZ itself uses a private range)

A new pfSense interface has **no firewall rule**, so everything entering it is blocked
(**default deny**) until rules are added — exactly what a DMZ needs.

## DMZ server (Windows Server 2019)
- Installed with **Desktop Experience** (Server Core cannot be converted to a GUI on 2019)
- Single adapter on Host-only #3, static IP **192.168.12.2/24**, gateway **192.168.12.1**
- Windows Firewall rule allowing incoming ping (ICMPv4 echo request), needed for the tests

![Server IP](../screenshots/15a-winserver-ipconfig-default-deny.png)

Before any DMZ rule existed, the server could not even ping its own gateway — default deny in action:

![Default deny on the DMZ](../screenshots/15b-winserver-ipconfig-default-deny.png)

## IIS web server
**Server Manager → Add roles and features → Web Server (IIS)** with the default role services.
The site root is `C:\inetpub\wwwroot`; a custom `index.html` replaces the default page so the
screenshots prove which server answers.

![IIS local test](../screenshots/16-iis-local.png)

## Access tests and what the TTL shows
Windows starts the TTL at 128 and every router decreases it by 1.

| From | To | TTL | Path |
|---|---|---|---|
| Host PC (VBox-DMZ 192.168.12.100) | 192.168.12.2 | **128** | Same virtual switch — pfSense is **not** in the path |
| Windows 10 (LAN) | 192.168.12.2 | **127** | Routed **by pfSense** from LAN to DMZ |

LAN → DMZ works because the traffic enters pfSense on the LAN (allowed) and the reply is
accepted by the **state table** (stateful firewall) even though the DMZ has no "allow" rule
towards the LAN.

| Windows 10 → DMZ web server | Host PC → DMZ web server (original lab's final test) |
|---|---|
| ![](../screenshots/19-win10-to-dmz-web.png) | ![](../screenshots/27-test-from-host.png) |
