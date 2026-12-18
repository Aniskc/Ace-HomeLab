# 2. Active Directory and DNS

**Result:** `Ace-DC01` is the domain controller for a new forest, `ace.local` (NetBIOS name `ACE`), running DNS and Global Catalog.

## Install the AD DS role

1. Server Manager > **Manage** > **Add Roles and Features**.
2. Role-based or feature-based installation > select `Ace-DC01` (10.0.0.10).
3. Tick **Active Directory Domain Services** > **Add Features**.
4. Leave Features as they are. On Confirmation, tick **Restart the destination server automatically if required** > **Install** (about 2 to 3 minutes).

## Promote to a domain controller

Click **Promote this server to a domain controller** on the finish screen (or from the yellow notification flag).

| Wizard page | Setting |
| --- | --- |
| Deployment Configuration | **Add a new forest**, root domain `ace.local` |
| Domain Controller Options | Functional levels left at default; **DNS server** and **Global Catalog** ticked; DSRM password set |
| DNS Options | Warning "A delegation for this DNS server cannot be created" ignored. The lab has no parent DNS zone. |
| Additional Options | NetBIOS name filled in as `ACE` |
| Paths | Database, logs and SYSVOL left on `C:` |
| Prerequisites | "All prerequisites checks passed successfully" > **Install** |

The server reboots on its own.

**DSRM password:** this is the recovery password for booting the DC into Directory Services Restore Mode. In the lab it was set the same as the admin password. In production it should be different, because it is the way back in if Active Directory is damaged.

## Sign in after promotion

The sign-in screen showed **Other User**. The account to use is `ACE\Administrator` with the normal admin password, not the DSRM password. `.\administrator` no longer works: `.\` means "local account", and a domain controller has no local account database. Its accounts live in the AD database (`ntds.dit`).

Server Manager > Tools now shows Active Directory Users and Computers, Active Directory Administrative Center and DNS. ADUC shows `ace.local`.

## Domain password policy (lab only)

Once the server is a DC, the domain policy overrides the local policy from step 1.

1. Win+R > `gpmc.msc`.
2. Forest: ace.local > Domains > ace.local > right-click **Default Domain Policy** > Edit.
3. Computer Configuration > Policies > Windows Settings > Security Settings > Account Policies > Password Policy:
    - **Password must meet complexity requirements:** Disabled
    - **Minimum password length:** 0
4. Apply it and set a simple lab password:

```
gpupdate /force
net user Administrator <lab-password>
```

## Screenshots

- [ ] Add Roles and Features: AD DS installing
- [ ] Promotion wizard: Add a new forest, `ace.local`
- [ ] Default Domain Policy: complexity Disabled, minimum length 0
- [ ] `net user Administrator` completed successfully (password hidden)
