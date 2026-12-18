# 1. Hyper-V and the domain controller VM

**Result:** Windows Server 2025 running on Hyper-V as `Ace-DC01`, with a static IP on an isolated internal switch and two-way ping to the host.

## Why Hyper-V and not VirtualBox

The plan was a free, open-source Type-2 hypervisor, so the lab started on **Oracle VirtualBox** (with the Extension Pack). Windows Server 2025 would not finish installing on it:

- The installer first refused the 60 GB disk ("there is an error selecting this partition for install").
- After the copy reached 100 %, the reboot froze on a black screen with the cursor stuck.
- Booting again from the ISO gave the "It looks like you started an upgrade and booted from installation media" prompt, looping back into setup.
- Switching the display adapter to VBoxVGA gave "Invalid settings detected", and other attempts ended in "The virtual machine failed to boot".
- UEFI with VBoxSVGA and legacy BIOS with VBoxVGA both froze at the same post-install reboot.

The conclusion was a compatibility problem between VirtualBox and the Windows Server 2025 kernel on this 13th-gen Intel CPU. **Hyper-V**, which is built into Windows and free, ran the same ISO first time, so the whole lab moved there. VirtualBox was not used again.

## Steps

### Turn on Hyper-V (host)

1. Start menu > **Turn Windows features on or off**.
2. Tick **Hyper-V** (both Hyper-V Management Tools and Hyper-V Platform), click OK and restart the PC.

### Create the lab switch

1. Open **Hyper-V Manager** and click the host name (`KOUZI`) in the left pane. Virtual Switch Manager only appears in the Actions pane once a host is selected.
2. **Virtual Switch Manager** > **Internal** > **Create Virtual Switch**.
3. Name it `Ace-Homelab-Switch`, then Apply and OK.

An internal switch lets the VMs and the host talk to each other without reaching the home network.

### Create the VM

| Setting | Value |
| --- | --- |
| Name | `Ace-DC01`, stored in `D:\HomeLab OS\` (SSD) |
| Generation | 2 (UEFI) |
| Memory | 4096 MB, **Use Dynamic Memory** unticked |
| Network | `Ace-Homelab-Switch` |
| Disk | 60 GB, dynamically expanding |
| Install media | Windows Server 2025 Evaluation ISO |
| Processors | 2 to 4 (Settings > Processor) |

Connect to the VM, click Start, press a key at "Press any key to boot from CD or DVD", choose **Windows Server 2025 Standard Evaluation (Desktop Experience)** and **Custom** install onto the 60 GB disk.

### First sign-in

- The setup page enforces password complexity, so a complex placeholder password was used at first.
- To send Ctrl+Alt+Del, use the first button on the VM window's toolbar (or Action > Ctrl+Alt+Delete), not the physical keys.
- In the Enhanced Session display prompt, set the resolution to the monitor's native size.
- When Windows asks whether the PC should be discoverable on networks, click **No**.

### Relax the local password policy (lab only)

Server Manager > Tools > **Local Security Policy** > Account Policies > Password Policy:

- **Password must meet complexity requirements:** Disabled
- **Maximum password age:** 0 (never expires)

### Static IP on the server

Network adapter > IPv4 properties:

| Field | Value |
| --- | --- |
| IP address | 10.0.0.10 |
| Subnet mask | 255.255.255.0 |
| Default gateway | 10.0.0.1 |
| Preferred DNS | 127.0.0.1 |

A domain controller runs its own DNS, so it points DNS at itself.

### Address on the host

On the host PC, open Network Connections > **vEthernet (Ace-Homelab-Switch)** > IPv4 properties and set **10.0.0.1 / 255.255.255.0**. Leave gateway and DNS empty.

### Allow ping

The server could ping the host, but not the other way. Windows Firewall on the server blocks inbound ping by default. In an elevated PowerShell on the server:

```powershell
Enable-NetFirewallRule -DisplayName "File and Printer Sharing (Echo Request - ICMPv4-In)"
```

(The same rule can be enabled in `wf.msc` > Inbound Rules.) After this, `ping 10.0.0.10` from the host succeeded.

### Rename and restart

1. Server Manager > Local Server > click the computer name > **Change** > `Ace-DC01` (leave it in WORKGROUP). Choose **Restart Later**.
2. Apply the policy and restart:

```
gpupdate /force
shutdown /r /t 0
```

## Screenshots

- [ ] Hyper-V Virtual Switch Manager with `Ace-Homelab-Switch` (Internal)
- [ ] Server IPv4 settings (10.0.0.10, DNS 127.0.0.1)
- [ ] Successful ping from host to 10.0.0.10
