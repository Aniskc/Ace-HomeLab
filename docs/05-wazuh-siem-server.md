# 5. Wazuh SIEM server

**Result:** Ubuntu Server 24.04.4 LTS running the Wazuh 4.14.6 all-in-one stack (Indexer, Manager, Dashboard). Agents on `ACE-DC01` and `Ace-Workstation-01` report to it at 10.0.0.100. After setup the SIEM has no internet route.

Getting the SIEM online to download Wazuh took five attempts. That story is below the build steps, because it is where most of the learning happened.

## Create the VM

| Setting | Value |
| --- | --- |
| Name | `Ace-SIEM-Server`, in `D:\HomeLab OS\` |
| Generation | 2 |
| Memory | 4096 MB, dynamic memory off |
| Network | `Ace-Homelab-Switch` |
| Disk | 50 GB, dynamically expanding |
| Processors | 2 |
| Secure Boot template | **Microsoft UEFI Certificate Authority** (Settings > Security). The default "Microsoft Windows" template blocks Linux. |
| Install media | `ubuntu-24.04.4-live-server-amd64.iso` |

Ubuntu **Server** (no desktop) was chosen so all RAM and CPU go to log processing. Version 24.04 LTS was chosen over the newer 26.04 because Wazuh and its dependencies support it well.

## Install Ubuntu Server

1. Boot and choose **Try or Install Ubuntu Server**, type **Ubuntu Server** (not minimized).
2. Network: edit IPv4 to **Manual**: subnet 10.0.0.0/24, address 10.0.0.100, gateway 10.0.0.1, name server 10.0.0.10, search domain `ace.local`.
3. Archive mirror: failed with "Temporary failure resolving 'archive.ubuntu.com'" because the switch has no internet. Chose **Continue** to install offline from the ISO.
4. Storage: use the entire disk, **untick "Set up this disk as an LVM group"**.
5. Profile: name Ace Admin, server name `ace-siem`, user `aceadmin`.
6. Skip Ubuntu Pro. Tick **Install OpenSSH server** (no key import). No snaps.
7. Reboot Now, press Enter when asked to remove the install media.

Check from the SIEM:

```bash
ping -c 4 10.0.0.10
ping -c 4 ace.local
```

Both worked: the SIEM reached the DC and resolved the domain through it.

## Getting internet access for the install

Wazuh's installer downloads its packages, so the SIEM needed temporary internet access.

| Attempt | What was tried | What happened |
| --- | --- | --- |
| 1 | Moved the VM's adapter to Hyper-V's **Default Switch** and tried DHCP | `dhclient` is not in Ubuntu 24.04 (`networkctl` and Netplan are used instead). Netplan DHCP still gave no internet. |
| 2 | Added a **second adapter** (eth1) on the Default Switch | eth1 got a 172.20.x.x address, but still no internet. **Tailscale VPN** was running on the host. Turning it off left the Default Switch adapter on the host with no gateway. |
| 3 | Created an **External switch** (`Ace-External`) bridged to the host's Ethernet | eth1 got an address from the home router, but traffic only left when forced (`ping -I eth1 8.8.8.8`). The Wazuh script download also failed. The external switch disrupted the host's own Ethernet and was removed. |
| 4 | Turned on **Internet Connection Sharing** on the host and moved the SIEM back to a single adapter on the lab switch with DHCP | Got a 192.168.137.x address, but it changed on every `netplan apply` (.24, .250, .169) and pings failed with "Destination Host Unreachable". |
| 5 | **ICS plus a static dual-address setup** and host-side fixes (below) | Worked. Pings to the DC and the internet both succeeded. |

### What made attempt 5 work

On the **host PC**:

1. Network Connections > physical Ethernet adapter > Properties > **Sharing** > tick "Allow other network users to connect through this computer's Internet connection" and choose **vEthernet (Ace-Homelab-Switch)**.
2. ICS **replaced** the host's 10.0.0.1 address on that adapter with 192.168.137.1. This broke the lab subnet. Fix: vEthernet (Ace-Homelab-Switch) > IPv4 > Advanced > **Add** 10.0.0.1 / 255.255.255.0 back next to 192.168.137.1.
3. The adapter showed as "Unidentified network", which Windows treats as Public. In an elevated PowerShell:

```powershell
Set-NetConnectionProfile -InterfaceAlias "vEthernet (Ace-Homelab-Switch)" -NetworkCategory Private
New-NetFirewallRule -DisplayName "Allow Hyper-V Internal Switch" -Direction Inbound -Action Allow -Group "Hyper-V"
```

In **Hyper-V**: Ace-SIEM-Server > Settings > Network Adapter > Advanced Features > tick **Enable MAC address spoofing**. Without it, the switch drops traffic when one adapter carries two addresses.

On the **SIEM**, [`configs/netplan/00-installer-config.yaml`](../configs/netplan/00-installer-config.yaml) gives eth0 both addresses:

- `10.0.0.100/24` for the lab (where agents send logs)
- `192.168.137.100/24` for ICS, with the default route via 192.168.137.1

```bash
sudo nano /etc/netplan/00-installer-config.yaml
sudo chmod 600 /etc/netplan/00-installer-config.yaml   # clears the "permissions too open" warning
sudo netplan apply
sudo ip link set eth0 down
sudo ip link set eth0 up
ping -c 4 10.0.0.10
ping -c 4 8.8.8.8
```

From here the SIEM could be managed over SSH from the host: `ssh aceadmin@192.168.137.100`. The Hyper-V console window can be closed; the VM keeps running.

## Install Wazuh

`sudo apt-get install wazuh-manager` had been run earlier. That installs only the manager, so the all-in-one script was used instead.

The download needed four tries:

- `curl --interface eth1 ...`: no file, because eth1 no longer existed.
- `https://packages.wazuh.com/4.x/wazuh-install.sh`: downloaded an XML `AccessDenied` error instead of the script.
- A raw GitHub URL: `404: Not Found`.
- The version-specific path **`/4.14/`** worked.

```bash
rm -f wazuh-install.sh
curl -sO --interface 192.168.137.100 https://packages.wazuh.com/4.14/wazuh-install.sh
head -n 5 wazuh-install.sh          # must show #!/bin/bash, not XML
sudo bash wazuh-install.sh -a -o    # -o overwrites the manager installed earlier
```

Without `-o` the script stopped with "Wazuh manager already installed". It installed **Wazuh 4.14.6** and printed the admin username and password at the end; save them right away. The dashboard opened from the host at `https://192.168.137.100`.

## Cut the SIEM off from the internet

`ip route show` listed two default routes: via 10.0.0.1 (from the installer's static setup) and via 192.168.137.1 (metric 50). Both were removed:

```bash
sudo ip route del default via 192.168.137.1 dev eth0
sudo ip route del default via 10.0.0.1 dev eth0
sudo ip neigh flush dev eth0
```

Two things went wrong on the way:

- Running `sudo ip link set eth0 down && sudo ip link set eth0 up` **over SSH** cut the SSH session after the first half, so the second half never ran and eth0 stayed down. It was brought back up from the Hyper-V console.
- After the PC sat at the lock screen overnight, the network stopped working even though both addresses were present. Rebooting the SIEM VM fixed it.

## Install the agents

1. Dashboard > menu > **Agents** > **Deploy new agent**.
2. Package: Windows. Server address: **10.0.0.100** (the lab address, not 192.168.137.100). Group: default.
3. Run the PowerShell command the wizard generates in an elevated PowerShell on `ACE-DC01`, then start the agent service as the wizard shows.
4. Repeat on the Windows 11 client.

Both agents showed as active, named as in Hyper-V.

**Signing in as `ACE\jdoe` on the client** failed with "To sign in remotely, you need the right to sign in through Remote Desktop Services", even from the Hyper-V console. Hyper-V's **Enhanced Session** is an RDP connection over VMBus, and standard users have no RDP rights. Fix: View > untick **Enhanced Session** to use a Basic Session (it took one on/off toggle to take effect). The alternative is to add Domain Users to Remote Desktop Users by GPO.

## Screenshots

- [ ] Figure 5.1: Netplan file with both addresses
- [ ] Figure 5.2: Wazuh installer summary (blur the password)
- [ ] Figure 5.3: Dashboard with both agents active
