# 4. Windows 11 client and domain join

**Result:** `Ace-Workstation-01` (VM name `Ace-Win11-Client`) is joined to `ace.local`, sits in the Workstations OU, and receives `Ace-Workstation-Policy`, including the logon banner.

Windows 11 Enterprise **LTSC** was picked over standard Windows 11 because it is smaller and has no consumer apps.

## Create the VM

| Setting | Value |
| --- | --- |
| Name | `Ace-Win11-Client`, in `D:\HomeLab OS\` |
| Generation | 2 |
| Memory | 4096 MB, dynamic memory off |
| Network | `Ace-Homelab-Switch` |
| Disk | 60 GB, dynamically expanding (see below) |
| Security | **Enable Secure Boot** and **Enable Trusted Platform Module** ticked (Windows 11 requires TPM) |
| Processors | 2 (Windows 11 needs at least 2) |

The disk was first made 50 GB. The LTSC installer refused it and asked for at least 52 GB. Fix: turn the VM off > Settings > Hard Drive > **Edit** > **Expand** > 60 GB.

During install, do not press a key at "Press any key to boot from CD or DVD" after the first reboot, or setup starts again.

## First-run setup

- Region and keyboard, then device name `Ace-Workstation-01`.
- At the network page, click **I don't have internet**. The VM is on the isolated switch, and this skips the Microsoft account requirement.
- A local staging account was created (no password) to reach the desktop. Privacy options were all set to No.

## Network settings

Win+R > `ncpa.cpl` > Ethernet > Properties:

1. Untick **Internet Protocol Version 6 (TCP/IPv6)**.
2. IPv4: IP 10.0.0.50, mask 255.255.255.0, gateway 10.0.0.1, preferred DNS **10.0.0.10** (the DC).

The client must use the DC for DNS, or it can't find the domain.

Test (the DC must be running; give it about 60 seconds after boot):

```
ping 10.0.0.10
nslookup ace.local
```

## Join the domain

1. Win+R > `sysdm.cpl` > Computer Name > **Change**.
2. Member of **Domain**: `ace.local`. Sign in with `aceadmin`.
3. A warning said the name would be shortened to `ACE-WORKSTATION`. NetBIOS names are limited to 15 characters; "Ace-Workstation-01" is 18. Clicked OK. The full name is still used in DNS.
4. "Welcome to the ace.local domain" appeared.
5. A follow-up error, "Changing the Primary Domain DNS name of this computer to ace.local failed", was harmless: the join had already succeeded and the name stayed `ace.local`. Restarted the client.

## Move it into the Workstations OU

On the DC: `dsa.msc` > the new computer `ACE-WORKSTATION` is in the default **Computers** container. Move it into **Ace-Corporation > Workstations**.

A GPO can't be linked to the default Computers container, so this move is what brings the client under `Ace-Workstation-Policy`.

## Check the policy

1. On the client, in an elevated prompt: `gpupdate /force`.
2. Sign in as a test user. The scripted passwords didn't work, so the user passwords were reset in `dsa.msc` (Reset Password, "must change password" unticked).
3. As `jdoe`, in a **normal** (not elevated) Command Prompt: `gpresult /r`. `Ace-Workstation-Policy` is listed under applied computer GPOs.
    - Running it elevated reported "The user "ACE\aceadmin" does not have RSoP data", because an elevated prompt runs as the admin, not the signed-in user.
4. After a restart, the **ACE CORP SECURITY NOTICE** banner appeared before the sign-in screen.

## Screenshots

- [ ] Figure 4.1: client IPv4 settings (10.0.0.50, DNS 10.0.0.10)
- [ ] Figure 4.2: "Welcome to the ace.local domain"
- [ ] Figure 4.3: `dsa.msc` with ACE-WORKSTATION in Workstations
- [ ] Figure 4.4: `gpresult /r` listing Ace-Workstation-Policy
- [ ] Figure 4.5: logon banner
