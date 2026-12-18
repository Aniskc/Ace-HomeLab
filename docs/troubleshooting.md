# Troubleshooting log

Every problem hit during the build, in order, with its cause and fix. Details are in the phase guides.

| # | Phase | Problem | Cause | Fix |
| --- | --- | --- | --- | --- |
| 1 | 1 | Server 2025 install refused the disk, froze on reboot, looped into "upgrade" setup, and wouldn't boot in VirtualBox | VirtualBox incompatible with the Server 2025 kernel on this CPU | Moved the lab to Hyper-V |
| 2 | 1 | Virtual Switch Manager not shown | No host selected in Hyper-V Manager | Clicked the host name (KOUZI) |
| 3 | 1 | Setup rejected a simple admin password | Default complexity policy | Used a complex placeholder, disabled complexity later |
| 4 | 1 | Host couldn't ping the server (server could ping host) | Windows Firewall blocks inbound ICMP | `Enable-NetFirewallRule -DisplayName "File and Printer Sharing (Echo Request - ICMPv4-In)"` |
| 5 | 1 | Policy change not applied yet | Group Policy refreshes on a timer (up to 90 min) | `gpupdate /force` |
| 6 | 2 | "Other User" sign-in rejected `.\administrator` | A DC has no local accounts | Signed in as `ACE\Administrator` (normal password, not DSRM) |
| 7 | 2 | Local password policy no longer applied | Domain policy overrides local policy on a DC | Edited the Default Domain Policy in `gpmc.msc` |
| 8 | 3 | Pasted script sat at `>>` | PowerShell waiting for the end of a block | Pressed Enter |
| 9 | 4 | LTSC installer refused a 50 GB disk | Needs at least 52 GB | Expanded the disk to 60 GB |
| 10 | 4 | `ping` "General failure"; DNS showed `fec0:0:0:ffff::1` | IPv6 on, IPv4 not applied | Unticked IPv6, set IPv4 in `ncpa.cpl` |
| 11 | 4 | `nslookup ace.local` timed out | The DC VM was off | Started the DC, waited 60 s |
| 12 | 4 | Name shortened to ACE-WORKSTATION | NetBIOS 15-character limit | Accepted; DNS keeps the full name |
| 13 | 4 | "Changing the Primary Domain DNS name ... failed" after joining | Harmless follow-up error | Clicked OK and restarted; join had succeeded |
| 14 | 4 | Scripted users couldn't sign in | Passwords set by the script didn't work | Reset in `dsa.msc` |
| 15 | 4 | `gpresult /r`: "does not have RSoP data" | Elevated prompt reports on the admin account | Ran it in a normal prompt as `jdoe` |
| 16 | 5 | Secure Boot blocked Ubuntu | VM template set to "Microsoft Windows" | Template: Microsoft UEFI Certificate Authority |
| 17 | 5 | Installer couldn't reach `archive.ubuntu.com` | Lab switch has no internet | Continued offline from the ISO |
| 18 | 5 | `dhclient: command not found` | Removed in Ubuntu 24.04 | Netplan / `networkctl` instead |
| 19 | 5 | No internet via the Default Switch, even on a second adapter | Tailscale on the host; turning it off left the Default Switch adapter with no gateway | Moved on to other approaches |
| 20 | 5 | External switch: traffic only left with `ping -I eth1`; host Ethernet disrupted | Routing on two adapters, and the bridge itself | Removed the external switch |
| 21 | 5 | ICS address changed on every `netplan apply` | DHCP from ICS kept re-leasing | Static `192.168.137.100` in Netplan |
| 22 | 5 | "Destination Host Unreachable" to DC and internet | ICS replaced 10.0.0.1 on the host; network marked Public; switch dropped the 2nd address | Re-added 10.0.0.1, set the profile to Private, added a firewall rule, enabled MAC spoofing |
| 23 | 5 | `New-NetFirewallRule` rejected `-DisplayGroup` | Wrong parameter name | Used `-Group "Hyper-V"` |
| 24 | 5 | Script download: no file, then XML `AccessDenied`, then 404 | Bad interface name; old `/4.x/` path; wrong GitHub URL | `curl -sO --interface 192.168.137.100 https://packages.wazuh.com/4.14/wazuh-install.sh`, checked with `head` |
| 25 | 5 | "Wazuh manager already installed" | Manager installed earlier with apt | `sudo bash wazuh-install.sh -a -o` |
| 26 | 5 | `ip route del ... metric 90`: "No such process" | No route with that metric | `ip route show`, then deleted by gateway |
| 27 | 5 | DC unreachable after deleting the ICS route | The default route via 10.0.0.1 still had top priority | `sudo ip route del default via 10.0.0.1 dev eth0`, `sudo ip neigh flush dev eth0` |
| 28 | 5 | SSH dropped and eth0 stayed down | `ip link set eth0 down && ... up` over SSH killed the session before "up" ran | Brought eth0 up from the Hyper-V console |
| 29 | 5 | Network dead after the PC idled overnight | Stale entries on the Hyper-V switch | Rebooted the SIEM VM |
| 30 | 5 | `ACE\jdoe` blocked with a Remote Desktop rights error | Enhanced Session uses RDP | Switched to Basic Session |
| 31 | 6 | Sysmon field searches returned nothing | Field names not in the index pattern yet | Plain `Sysmon` search; later refreshed the field list |
| 32 | 6 | `agent-control.exe` not found on Windows | It's a manager-side tool | Checked with `Get-Service -Name Wazuh` and `ossec.log` |
| 33 | 6 | "Security Events" menu missing | Menu changed in Wazuh 4.x | ☰ > Threat Intelligence > Threat Hunting > Events |
| 34 | 6 | "No fields found" for `win.system.providerName` | Stale index pattern field list | Stack Management > Index Patterns > `wazuh-alerts-*` > Refresh field list |
| 35 | 6 | `whoami`, `net user`, `schtasks` gave no alerts | Wazuh only shows Level 3+ | Tested with `cmd.exe /c "mimikatz.exe"` |
| 36 | 6 | Ctrl+F couldn't find the command in JSON | JSON escapes `\` and `"` | Searched for `mimikatz` alone |
