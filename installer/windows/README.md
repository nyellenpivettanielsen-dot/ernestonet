# ErnestoNet Setup for Windows

This folder contains the first executable Windows GUI foundation for the ErnestoNet installer.

## Current scope: diagnostic-only preview (0.1.0)

- Windows 10/11 WinForms application targeting .NET 8.
- Portuguese interface.
- Connects to RouterOS REST over HTTPS only.
- Uses the operating system's normal TLS certificate and hostname validation. No insecure certificate bypass.
- Performs GET-only inventory requests for identity, resources, routerboard, packages, device-mode, disks, container configuration, addresses, bridges, containers, HotSpot and management services.
- Displays only allow-listed inventory fields and permits exporting the sanitized diagnostic report as a local text file.
- Prompts for credentials locally, keeps them only in process memory for the diagnostic, and clears the password field afterward.
- Does not save credentials, change RouterOS settings, transfer portal files, install a container, alter firewall/network configuration, or enable payment processing.
- Explicitly reports that installation is blocked until a local runtime without mandatory USB storage is approved and physically validated on the E50UG.

## Build

On Windows with the .NET 8 SDK:

```powershell
dotnet publish installer/windows/ErnestoNet.Setup.csproj -c Release -r win-x64 --self-contained true
```

The self-contained single-file executable is emitted under:
`installer/windows/bin/Release/net8.0-windows/win-x64/publish/`

## Connection requirements

The RouterOS REST service must already be enabled over HTTPS and reachable from the PC. The DNS name entered in the app must match a certificate trusted by Windows. The application intentionally refuses invalid, expired, self-signed-untrusted, or hostname-mismatched certificates. If secure management is not enabled, the production installer may provide at most one authenticated bootstrap command to establish the secure channel. Preview 0.1.0 does not generate or execute that command and does not weaken router security.

## Important limitations

This is not yet the one-click production installer. It is a GUI shell and safe read-only connection/audit implementation. Installation phases, external backup verification, immutable release download/signature verification, runtime provisioning, atomic portal staging, checkpoints, rollback, health checks, and E50UG physical acceptance tests remain unimplemented. Do not distribute this preview as a production installer.


## CI artifact

The `ernestonet-consolidation` workflow uploads `ErnestoNet.Setup.exe` as the short-lived artifact `ErnestoNet-Setup-preview-win-x64` (14-day retention). This is an unsigned diagnostic preview, not a production installer or stable release. Download it from the successful workflow run's Artifacts section.

## Target installation experience: one-command bootstrap

The product target permits at most one manually copied bootstrap command in RouterOS Terminal, only when needed to establish the authenticated installation channel. The command must be generated for an immutable release, validate HTTPS and bootstrap authenticity, contain no secrets, and perform no destructive or broad configuration changes itself. After it succeeds, ErnestoNet Setup must automatically inventory, back up, plan, configure the complete required MikroTik network/service stack, deploy only the minimum production package, validate, and offer rollback. No further manual commands or imports are allowed. This target is specified but not implemented in preview 0.1.0.

The installer must plan and configure required WAN/LAN, bridge, addressing, DHCP, DNS, NTP, routes, NAT, firewall, management access, approved runtime, certificates, HotSpot, Walled Garden, portal, backend, and WireGuard according to the actual router topology. It must preserve existing settings, show a create/reuse/adjust/preserve plan, and stop on ambiguous conflicts. Administrative services must never be exposed to the WAN.

## Current limitation

This is not yet the one-command-assisted production installer. Bootstrap generation/execution, full router configuration, external backup verification, immutable release download/signature verification, runtime provisioning, minimal package staging, checkpoints, rollback, health checks, and E50UG physical acceptance tests remain unimplemented. Do not distribute preview 0.1.0 as a production installer.

## Storage selection target

The product supports two runtime storage profiles: internal storage without USB, and optional external USB/SSD. The setup assistant will detect and measure both, offer Automatic / Internal / External, and only enable a profile after validating usable capacity, update headroom, I/O, persistence, reboot and restore. External storage is not a universal prerequisite. This diagnostic preview exposes a preference selector for planning only; it does not provision or alter storage. See [STORAGE-PROFILES.md](../../docs/STORAGE-PROFILES.md).