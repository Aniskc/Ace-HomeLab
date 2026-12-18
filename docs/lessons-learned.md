# Lessons learned

**Hypervisor**

- Match the hypervisor to the guest. Hyper-V ran Windows Server 2025 first time after VirtualBox failed repeatedly.
- Gen 2 VMs need the Secure Boot template changed to "Microsoft UEFI Certificate Authority" for Linux.
- Hyper-V Enhanced Session is RDP underneath, so RDP rules apply to it. Basic Session behaves like a physical screen and keyboard.
- One adapter with two IP addresses needs MAC address spoofing turned on.

**Active Directory and Group Policy**

- A DC needs a static IP and points DNS at itself; clients point DNS at the DC.
- After promotion, local accounts and local password policy stop applying. Use `DOMAIN\user` and domain GPOs.
- Keep the built-in Administrator for emergencies and work from a separate admin account.
- GPOs reach only objects in OUs, so new computers must be moved out of the default Computers container.
- `gpresult /r` reports on whoever runs it. Run it as the user you want to check.

**Networking**

- With two default routes, the one with the lowest metric wins, even if it leads nowhere. Check `ip route show` before guessing.
- Windows ICS takes over the shared adapter's IP settings. Re-add any address you still need.
- Host-side software such as a VPN client (Tailscale here) can silently break Hyper-V networking.
- Never take an interface down over the SSH session that uses it.
- A server that needs a fixed address (like a SIEM) should not depend on DHCP.

**Wazuh and detection**

- Check downloaded scripts with `head` before running them. A wrong URL can save an error page under the script's name.
- Wazuh shows only alerts at Level 3 and above, so a lot of activity is invisible unless a rule rates it. Collecting logs is not the same as detecting.
- Process parent, process and command line (from Sysmon) are what turn an alert into an explanation.
- Custom rules can build on built-in ones (`if_sid`) and raise their severity.
