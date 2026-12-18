# Ace HomeLab

![Hyper-V](https://img.shields.io/badge/Hypervisor-Hyper--V-0078D4)
![Windows Server 2025](https://img.shields.io/badge/Windows_Server-2025-0078D4)
![Active Directory](https://img.shields.io/badge/Active_Directory-ace.local-5C2D91)
![Ubuntu 24.04](https://img.shields.io/badge/Ubuntu_Server-24.04_LTS-E95420)
![Wazuh 4.14.6](https://img.shields.io/badge/Wazuh-4.14.6-3595F6)
![MITRE ATT&CK T1003.001](https://img.shields.io/badge/MITRE_ATT%26CK-T1003.001-C00000)

A small company network built on one PC with Hyper-V: an Active Directory domain, a domain-joined Windows 11 workstation, and a Wazuh SIEM that collects Sysmon logs and raises a custom alert for credential-dumping activity.

Built June to July 2026 to practise system administration, networking and security monitoring.

**Highlights:** 3 VMs on an isolated network · 4 scripted users and a hardening GPO · Sysmon logs from 2 endpoints into Wazuh · custom Level 12 detection rule · [36 problems solved and documented](docs/troubleshooting.md)

![Network diagram](images/network-diagram.svg)

## Skills shown

| Area | What I did |
| --- | --- |
| Virtualization | Built 3 Gen 2 VMs on Hyper-V with an internal switch; moved off VirtualBox when Server 2025 wouldn't install |
| Windows Server & AD | Promoted a DC for a new forest, set up DNS, designed an OU structure |
| Identity & access | Created users with PowerShell, kept a separate Domain Admin account, joined a client to the domain |
| Group Policy | Built and linked a workstation hardening GPO; checked it with `gpresult` |
| Linux & networking | Installed Ubuntu Server offline, gave one adapter two addresses with Netplan, fixed routing with `ip route`, used Windows ICS |
| SIEM | Installed the Wazuh all-in-one stack, deployed agents, searched and filtered alerts |
| Detection engineering | Added Sysmon to agents, read process lineage in alert JSON, wrote a custom rule mapped to MITRE ATT&CK |
| Troubleshooting | Logged 36 problems with cause and fix |

## What's in the lab

| VM | Role | OS | IP |
| --- | --- | --- | --- |
| `ACE-DC01` | Domain controller, DNS, Global Catalog for `ace.local` | Windows Server 2025 Standard (Eval) | 10.0.0.10 |
| `Ace-Workstation-01` | Domain-joined workstation | Windows 11 Enterprise LTSC 24H2 | 10.0.0.50 |
| `Ace-SIEM-Server` | Wazuh all-in-one (Indexer, Manager, Dashboard) | Ubuntu Server 24.04.4 LTS | 10.0.0.100 and 192.168.137.100 |

**Host:** Intel Core i5-13500 (14 cores / 20 threads), 32 GB DDR5, VMs on SSD. Each VM has 4 GB RAM, so all three run at once with 12 GB in use.

## What it does

- Runs the `ace.local` domain with an OU tree, scripted test users, a separate admin account and a hardening GPO (logon banner, Guest disabled, consumer features off).
- Joins a Windows 11 client to the domain and applies the GPO to it.
- Sends Windows and Sysmon logs from both Windows machines to Wazuh.
- Raises a Level 12 alert (custom rule 100002, MITRE T1003.001) when a command line contains `mimikatz`.

## Build guides

| # | Guide | Covers |
| --- | --- | --- |
| 1 | [Hyper-V and the domain controller VM](docs/01-hyper-v-and-domain-controller.md) | Why VirtualBox was dropped, internal switch, static IPs, firewall |
| 2 | [Active Directory and DNS](docs/02-active-directory.md) | AD DS install, new forest, domain password policy |
| 3 | [OUs, users and Group Policy](docs/03-users-and-group-policy.md) | OU tree, user script, admin account, hardening GPO |
| 4 | [Windows 11 client and domain join](docs/04-windows-11-client.md) | VM setup, DNS, domain join, policy check |
| 5 | [Wazuh SIEM server](docs/05-wazuh-siem-server.md) | Ubuntu install, getting internet via ICS, Wazuh install, agents |
| 6 | [Sysmon and a custom detection rule](docs/06-sysmon-and-detection.md) | Sysmon, agent config, finding events, rule 100002 |

Also: [Troubleshooting log](docs/troubleshooting.md) (36 problems and fixes) · [Lessons learned](docs/lessons-learned.md)

## Repository layout

```
ace-homelab/
├── README.md
├── docs/                      Build guides, troubleshooting, lessons
├── configs/
│   ├── netplan/               SIEM network config (two addresses on eth0)
│   ├── wazuh-agent/           ossec.conf log collection, incl. Sysmon
│   └── wazuh-manager/         local_rules.xml with rule 100002
├── scripts/
│   └── New-AceLabUsers.ps1    Creates the four test users
└── images/                    Diagram and screenshots
```

## Tools

Microsoft Hyper-V · Windows Server 2025 · Active Directory Domain Services · Group Policy · PowerShell · Windows 11 Enterprise LTSC · Ubuntu Server 24.04 · Netplan · Wazuh 4.14.6 · Microsoft Sysmon v15 with the [SwiftOnSecurity config](https://github.com/SwiftOnSecurity/sysmon-config)

## Next steps

- [ ] Run Atomic Red Team against the lab and record which techniques Wazuh detects.
- [ ] Add a rule for clearing the Security event log (`wevtutil cl`, Event ID 1102).
- [ ] Simulate Kerberoasting and alert on Event ID 4769 with weak encryption.
- [ ] Add the screenshots listed at the end of each guide.

## Notes

- Lab passwords are not included anywhere in this repository. Where a password was set, the guides say so without giving it.
- The lab uses weakened password policies on purpose to keep it simple. Don't copy those settings to a real network.
- The `mimikatz` test only runs `cmd.exe /c "mimikatz.exe"`. Mimikatz itself was never installed.
