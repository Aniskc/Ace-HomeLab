# 3. OUs, users and Group Policy

**Result:** a company-style OU tree, four test users created by script, a separate admin account, and a hardening GPO linked to the Workstations OU.

## OU structure

In Active Directory Users and Computers, right-click `ace.local` > New > Organizational Unit (leave "Protect container from accidental deletion" ticked):

```
ace.local
└── Ace-Corporation
    ├── Departments
    │   ├── IT-Admin
    │   ├── Human-Resources
    │   ├── Finance
    │   └── Sales
    ├── Groups
    └── Workstations
```

## Test users (script)

[`scripts/New-AceLabUsers.ps1`](../scripts/New-AceLabUsers.ps1) was run in PowerShell (Admin) on the DC. It creates:

| User | Name | Department OU | Title |
| --- | --- | --- | --- |
| jdoe | John Doe | IT-Admin | SysAdmin |
| jsmith | Jane Smith | Human-Resources | HR Manager |
| bjohnson | Bob Johnson | Finance | Accountant |
| awilliams | Alice Williams | Sales | Sales Executive |

Pasting the whole script left PowerShell at a `>>` prompt. It was waiting for the end of the block. Pressing Enter ran it. PowerShell ISE is an alternative that avoids this.

**Why a script:** in companies, new users usually come from an HR system feed or a bulk script; manual creation is mostly for one-off helpdesk tickets. Both were practised here.

## Admin account (manual)

The built-in Administrator should not be used for daily work, so a separate admin was created by hand:

1. ADUC > Ace-Corporation > Departments > right-click **IT-Admin** > New > User.
2. First name `Ace`, last name `Admin`, logon name `aceadmin`. Untick **User must change password at next logon**.
3. Open the user > **Member Of** > Add > `Domain Admins` > Check Names > OK > Apply.

## Workstation hardening GPO

A new GPO was used instead of editing the Default Domain Policy, which is kept for domain-wide account settings.

1. `gpmc.msc` > Forest: ace.local > Domains > ace.local > right-click **Group Policy Objects** > New > `Ace-Workstation-Policy` (no starter GPO).
2. Right-click the **Workstations** OU > **Link an Existing GPO** > `Ace-Workstation-Policy`.
3. Edit the GPO:

| Setting | Path | Value |
| --- | --- | --- |
| Turn off Microsoft consumer experiences | Computer Configuration > Policies > Administrative Templates > Windows Components > Cloud Content | Enabled |
| Interactive logon: Message title for users attempting to log on | Computer Configuration > Policies > Windows Settings > Security Settings > Local Policies > Security Options | `ACE CORP SECURITY NOTICE` |
| Interactive logon: Message text for users attempting to log on | same | `Authorized Ace Corporation Personnel Only. All activities are actively monitored.` |
| Accounts: Guest account status | same | Disabled |

4. Run `gpupdate /force` on the DC.

**Settings left "Not Defined"** change nothing. Windows applies policy in the order Local, Site, Domain, OU (LSDOU). An undefined setting falls back to the level above it, or to the Windows default if nothing sets it.

## Screenshots

- [ ] ADUC OU tree
- [ ] PowerShell showing the `>>` prompt, then the green "Successfully provisioned" lines
- [ ] Users inside each department OU
- [ ] `aceadmin` > Member Of > Domain Admins
- [ ] GPMC: `Ace-Workstation-Policy` linked to Workstations
- [ ] GPO editor showing the three settings
- [ ] `gpupdate /force` completed successfully
