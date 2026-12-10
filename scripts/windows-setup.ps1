<#
  windows-setup.ps1 — commands used on the lab's Windows VMs.
  Reference script: run each section on the matching VM, as Administrator.
  Interface alias "Ethernet" may differ on your VM (check with Get-NetAdapter).
#>

# ============================================================
# Windows Server 2019 — DMZ (192.168.12.2)
# ============================================================

# Static IP, gateway = pfSense DMZ interface, DNS for updates
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.12.2 -PrefixLength 24 -DefaultGateway 192.168.12.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 1.1.1.1

# Allow incoming ping (ICMPv4 echo request), blocked by default on Windows Server
New-NetFirewallRule -DisplayName "Allow ICMPv4 Echo In" -Protocol ICMPv4 -IcmpType 8 -Direction Inbound -Action Allow

# IIS web server and a custom home page (index.html is served before iisstart.htm)
Install-WindowsFeature Web-Server -IncludeManagementTools
Set-Content -Path C:\inetpub\wwwroot\index.html -Value "<h1>DMZ Web Server - 192.168.12.2</h1><p>Mini-projet pfSense</p>"

# Tests: Internet allowed (HTTPS), LAN blocked by the DMZ rules
Test-NetConnection google.com -Port 443        # expected: True
Test-NetConnection 192.168.11.2 -Port 3389     # expected: False
ping 192.168.12.1                              # expected: timeout (DMZ -> firewall blocked)

# ============================================================
# Windows 10 — LAN client (192.168.11.2)
# ============================================================

# Static IP, gateway and DNS = pfSense LAN interface (required for DNS filtering)
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.11.2 -PrefixLength 24 -DefaultGateway 192.168.11.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 192.168.11.1
ipconfig /flushdns

# Tests
tracert -d 8.8.8.8                             # hop 1 = 192.168.11.1
Test-NetConnection portquiz.net -Port 443      # expected: True
Test-NetConnection portquiz.net -Port 8080     # expected: False (not in Web_Ports)
nslookup facebook.com                          # expected: Non-existent domain
nslookup facebook.com 8.8.8.8                  # expected: timeout (anti-bypass rule)

# With the VPN connected
tracert -d 192.168.12.2                        # hop 1 = 10.10.10.1
