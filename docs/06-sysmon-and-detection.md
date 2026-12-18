# 6. Sysmon and a custom detection rule

**Result:** Sysmon logs from both Windows machines reach Wazuh, and a custom rule raises a Level 12 alert when a command line contains `mimikatz`.

## Install Sysmon

Sysmon records which program started which (parent and child process) with the full command line. Default Windows logs don't give this detail.

1. On the host, download Sysmon from Microsoft Sysinternals and SwiftOnSecurity's `sysmonconfig-export.xml` from GitHub.
2. Copy both into `C:\Tools\` on `ACE-DC01` and the Windows 11 client. Enhanced Session copy and paste works for this when signed in as `aceadmin`.
3. In an elevated PowerShell on each machine:

```powershell
cd C:\Tools\
.\Sysmon64.exe -i sysmonconfig-export.xml -accepteula
```

4. Check in Event Viewer: Applications and Services Logs > Microsoft > Windows > Sysmon > Operational shows Event ID 1 (process creation).

## Send Sysmon logs to Wazuh

1. Open Notepad as Administrator > `C:\Program Files (x86)\ossec-agent\ossec.conf` (set the file type to All Files).
2. Keep the existing `<localfile>` blocks and add the Sysmon block after them. The full section is in [`configs/wazuh-agent/ossec-localfile-sysmon.xml`](../configs/wazuh-agent/ossec-localfile-sysmon.xml):

```xml
<localfile>
  <location>Microsoft-Windows-Sysmon/Operational</location>
  <log_format>eventchannel</log_format>
</localfile>
```

3. Restart the agent: `Restart-Service -Name Wazuh`. `Get-Service -Name Wazuh` shows `WazuhSvc` Running.

Searching the dashboard for `win.system.providerName: "Microsoft-Windows-Sysmon"` or `data.source: ...` found nothing. A plain search for `Sysmon` did find the events. Other checks on the way:

- The live agent log is `C:\Program Files (x86)\ossec-agent\ossec.log` (Windows may hide the `.log` extension); the `logs\` folder holds old zipped logs. It showed no errors.
- `agent-control.exe` is a manager tool and does not exist on Windows agents.

## Finding events in Wazuh 4.14

- There is no "Security Events" menu in this version. Events are at **☰ > Threat Intelligence > Threat Hunting > Events**.
- A field filter on `win.system.providerName` gave "No fields found". Fix: **Stack Management > Index Patterns** > `wazuh-alerts-*` > **Refresh field list**.
- Check the time picker; it defaults to the last 15 minutes.
- **Wazuh only shows alerts at Level 3 or higher.** Test commands like `whoami`, `net user administrator` and a `schtasks /create` task produced no results, because no rule rated them that high.

## The test

To produce an event that a built-in rule does flag, this was run in PowerShell on the client:

```
cmd.exe /c "mimikatz.exe"
```

Mimikatz isn't installed, so nothing actually runs. But the process start is logged, and Wazuh raised:

| Field | Value |
| --- | --- |
| Agent | Ace-Workstation-01 |
| Description | Powershell process spawned Windows command shell instance |
| Level | 4 |
| Rule ID | 92004 |

### Reading the alert

Open the event's details and switch to the **JSON** tab:

- `win.eventdata.parentImage`: the program that started it (PowerShell)
- `win.eventdata.image`: the program that ran (`cmd.exe`)
- `win.eventdata.commandLine`: the exact command: `"C:\WINDOWS\system32\cmd.exe" /c mimikatz.exe`

Ctrl+F for the whole command didn't match, because JSON escapes backslashes and quotes (`\\`, `\"`). Searching for the single word `mimikatz` found it.

## Custom rule 100002

Level 4 is easy to miss among normal alerts. A rule was added to raise this case to Level 12:

1. Dashboard > ☰ > **Server Management** > **Rules** > search `local_rules.xml` > open it.
2. Paste the rule above the last `</group>` (full file: [`configs/wazuh-manager/local_rules.xml`](../configs/wazuh-manager/local_rules.xml)):

```xml
<rule id="100002" level="12">
  <if_sid>92004</if_sid>
  <field name="win.eventdata.commandLine">mimikatz</field>
  <description>CRITICAL THREAT: Credential Dumping Utility Mimikatz Detected on Endpoint</description>
  <mitre>
    <id>T1003.001</id>
  </mitre>
</rule>
```

3. **Save** > **Restart Manager**, wait about 30 to 45 seconds.

What each part does:

- `id="100002"`: custom rules use IDs from 100000 up, so they don't clash with built-in rules.
- `if_sid 92004`: only checked when built-in rule 92004 has already matched.
- `field ... mimikatz`: looks for "mimikatz" in the command line.
- `level="12"`: high severity.
- `T1003.001`: MITRE ATT&CK, OS Credential Dumping: LSASS Memory.

Running the test command again raised the custom alert (rule 100002, Level 12, with the custom description) on **both** the client and the DC.

## Screenshots

- [ ] Figure 6.1: `ossec.conf` with the Sysmon block
- [ ] Figure 6.2: Index pattern "Refresh field list"
- [ ] Figure 6.3: Rule 100002 in the rules editor
- [ ] Figure 6.4: Level 12 alert in Threat Hunting > Events
