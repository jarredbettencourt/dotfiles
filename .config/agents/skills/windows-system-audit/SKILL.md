---
name: windows-system-audit
description: Perform a strictly read-only audit of a Windows desktop or laptop for correctness, stability, performance, debloating, and security. Use when asked to audit, health-check, or inspect Windows system configuration, startup bloat, event logs, drivers, storage, or power settings.
---

# Windows System Audit

Perform a comprehensive, **strictly read-only** audit of this Windows machine across five axes: **Correctness**, **Stability**, **Performance**, **Debloat**, and **Safety**.

## Hard Rules
- **READ-ONLY ONLY:** Do NOT modify the registry, disable services/tasks, uninstall apps, change power plans, edit PATH/environment variables, or clean temp files. The only file you are permitted to write is the final audit report.
- **Elevation Awareness:** Check whether the current session is elevated (Administrator). If not, run everything accessible as a standard user and explicitly list any checks that were skipped due to lack of elevation (e.g., BitLocker status, full Security log, certain SMART counters) rather than failing silently.
- **WSL Interop:** If you are running inside WSL, execute Windows inspections via `/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -NonInteractive -InputFormat None -Command '...' < /dev/null` (using the full path avoids failures when `appendWindowsPath=false`, and `-NonInteractive -InputFormat None < /dev/null` prevents stdin hangs). Also check WSL-side health (`.wslconfig`, `/etc/wsl.conf`, virtual disk `.vhdx` size vs. in-guest usage).
- **Evidence-Based:** Every finding must cite the exact service name, scheduled task, registry path, Appx package, event ID, or command output that proves it.
- **No Filler:** Skip generic Windows advice if the machine is already configured well. Focus on actual errors, bottlenecks, bloat, and drift.

## Audit Scope

### 1. System Profile & Hardware Context
- OS edition, version, build number, uptime, and pending reboot flags.
- CPU, RAM (total/used/commit), GPU(s) and driver versions.
- Detect form factor (Desktop vs. Laptop via `Win32_Battery` / `Win32_SystemEnclosure`):
  - **If Laptop:** Check battery design vs. full charge capacity (wear %), power plan, and Modern Standby / sleep state (`powercfg /a`).
  - **If Desktop:** Check active power plan, sleep/hibernation config, and PCIe/GPU power settings.

### 2. Stability & Event Logs
- `System` and `Application` Event Logs: summarize recurring `Critical` and `Error` events from the past 7 days (group by Provider + Event ID + count).
- Check `C:\Windows\Minidump` and `C:\Windows\MEMORY.DMP` for recent BSODs.
- Check Reliability History (`Get-CimInstance Win32_ReliabilityRecords` for recent app crashes or Windows failures).
- Check for WHEA hardware errors or disk/NTFS I/O errors in the System log.

### 3. Performance & Startup Bloat
- Startup entries: Registry `Run` / `RunOnce` (HKCU & HKLM), Startup folders, and non-Microsoft Scheduled Tasks triggered at logon/boot. Cross-check `StartupApproved\Run` and `StartupApproved\StartupFolder` so items already disabled in Task Manager are not flagged as active.
- Top CPU and memory consumers (`Get-Process`), plus non-Microsoft services set to `Automatic` (`Get-Service` / `Get-CimInstance Win32_Service`).
- Check Fast Startup state, pagefile configuration, and whether Game Mode / Hardware-Accelerated GPU Scheduling (HAGS) are configured sensibly.

### 4. Debloating & Software Hygiene
- Installed UWP/Appx packages (`Get-AppxPackage`) — flag common consumer bloat, unused OEM utilities, and background widgets.
- Installed Win32 apps (`winget list` or Uninstall registry keys) — flag duplicate runtimes, redundant updaters, or obvious leftovers.
- Orphaned Scheduled Tasks pointing to missing executables.
- Windows clutter/telemetry checks: Widgets, Copilot/Recall, Start Menu recommendations/ads, Consumer Features, and background app permissions.

### 5. Storage & Filesystem Health
- Volume usage (`Get-Volume`), disk/partition layout (`Get-Disk`, `Get-Partition` to account for unmounted or dual-boot drives), and physical disk health/SMART status (`Get-PhysicalDisk`, `Get-StorageReliabilityCounter`).
- Reclaimable space estimates (read-only): `%TEMP%`, `C:\Windows\Temp`, `C:\Windows\SoftwareDistribution\Download`, Recycle Bin, Delivery Optimization cache, and WSL `.vhdx` file sizes if present. Explicitly test read access on protected paths (`C:\Windows\Temp`, Delivery Optimization cache) so access-denied directories are reported under Skipped Checks rather than `0 MB`.

### 6. Correctness, Networking & Safety
- Windows Update state (pending updates, stuck updates, last install date).
- Windows Defender status (`Get-MpComputerStatus`), Firewall profiles (`Get-NetFirewallProfile`), BitLocker/Device Encryption status (`Get-BitLockerVolume` if elevated), and platform security state: Secure Boot / UEFI CA 2023 servicing (`HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing`), TPM readiness, and Core Isolation / Memory Integrity (`HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity`).
- Listening TCP/UDP ports (`Get-NetTCPConnection -State Listen`) mapped to process names — flag unexpected `0.0.0.0` / `::` listeners.
- Active DNS servers and network adapter config.
- Environment `PATH` hygiene (duplicate entries or paths pointing to non-existent directories).

## Report Format

Save the complete report to `~/windows-audit-<COMPUTERNAME>-YYYY-MM-DD.md` (using the machine's hostname and current date; if running in WSL, save to the Linux home directory or Windows user home as appropriate and state the exact path).

Structure the report as follows:

1. **Executive Summary**
   - 1 short paragraph summarizing overall health and machine role (Desktop/Laptop).
   - Severity count table (`Critical`, `High`, `Medium`, `Low / Info`).
   - Top 3–5 highest-impact actions to take first.
2. **Findings by Severity** (`Critical`, `High`, `Medium`, `Low / Info`)
   - Tag every finding with one or more axes: `[Correctness]`, `[Stability]`, `[Performance]`, `[Debloat]`, `[Safety]`.
   - Include: **Where**, **Evidence**, **Impact**, and **Recommended Fix** (exact command or setting path).
3. **Event Log & Crash Highlights**
   - Grouped recurring errors/warnings from the last 7 days and any crash dumps (or explicitly note if clean).
4. **Debloat & Cleanup Candidates**
   - Compact table of removable Appx packages, unnecessary startup items/tasks, and reclaimable storage with exact identifiers so the user can review before acting.
5. **Skipped Checks (if any)**
   - List anything that required Administrator privileges or was unavailable.
6. **Optional Admin Remediation Block (if non-elevated)**
   - When `IsAdmin` is false and findings require elevation, include a concise, reviewable elevated PowerShell snippet at the end of the report so the user can run approved fixes in one pass without modifying the system during the audit.

After saving the report, print only the **Executive Summary** and the **report file path** to the terminal.
