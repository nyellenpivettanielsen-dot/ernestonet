#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

test -s routeros/30-native-capability-audit.rsc
test -s routeros/31-native-primitives-probe.rsc
test -s routeros/28-remove-bootstrap-secrets.rsc
test -s local-service/bootstrap.go
test -s local-service/bootstrap_test.go
test -s docs/NATIVE-HTTP-ENDPOINT-BLOCKER.md
test -s docs/CONSOLIDATION-DECISIONS.md
test -s docs/INSTALLER-STATE-MACHINE.md
test -s docs/ONE-CLICK-INSTALLER-REQUIREMENTS.md
test -s docs/ARCHITECTURE-DECISION-USB-OPTIONAL.md
test -s docs/PLANO-INSTALADOR-SIMPLES.md
test -s INSTALAR.md
test -s installer/windows/ErnestoNet.Setup.csproj
test -s installer/windows/Program.cs
test -s installer/windows/README.md
test -s installer/windows/StorageAssessment.cs
test -s installer/windows/RouterOsBackupService.cs
test -s installer/windows.tests/ErnestoNet.Setup.Tests.csproj
test -s installer/windows.tests/Program.cs
test -s docs/PHYSICAL-PREFLIGHT-TEST.md
test -s docs/STORAGE-PROFILES.md
test -s docs/OFFLINE-IMPLEMENTATION-ROADMAP.md

# Parse the browser scripts in CI so a successful Go build cannot hide a portal syntax error.
if command -v node >/dev/null 2>&1; then
  node --check hotspot/account-portal.js
  node --check hotspot/pix-checkout.js
else
  echo "WARN: node not installed; browser script syntax checks skipped."
fi

# Username authentication and first-boot account bootstrap must stay wired end to end.
grep -q 'POST /api/v1/accounts/username' local-service/main.go
grep -q 'getAccountByUsername' local-service/store.go
grep -q 'legacy-username-form' hotspot/login.html
grep -q 'register-username' hotspot/login.html
grep -q 'BOOTSTRAP_OWNER_PASSWORD' local-service/main.go
grep -q 'BOOTSTRAP_TEST_PASSWORD' local-service/main.go
for key in BOOTSTRAP_OWNER_PASSWORD BOOTSTRAP_TEST_PASSWORD; do
  grep -q "$key" routeros/28-remove-bootstrap-secrets.rsc
done

python3 - <<'PY'
from pathlib import Path

def executable(source):
    return "\n".join(line.split("#", 1)[0] for line in source.splitlines()).lower()

for name in ("routeros/30-native-capability-audit.rsc", "routeros/31-native-primitives-probe.rsc"):
    body = executable(Path(name).read_text(encoding="utf-8"))
    forbidden = (
        "/ip service set", "/ip firewall filter add", "/ip firewall nat add",
        "/system script add", "/system scheduler add", "/file add",
        "/file remove", "/container add", "/container remove",
        "/ip hotspot user add", "/interface bridge add", "/interface veth add",
    )
    for token in forbidden:
        if token in body:
            raise SystemExit(f"FAIL: {name} contains mutating command: {token}")

probe = Path("routeros/31-native-primitives-probe.rsc").read_text(encoding="utf-8").lower()
for token in (":serialize", ":deserialize", "check-certificate=yes", "https://api.github.com/zen"):
    if token not in probe:
        raise SystemExit(f"FAIL: probe missing {token}")


# Product guard: the end-user flow must not require RouterOS CLI commands.
installer = Path("INSTALAR.md").read_text(encoding="utf-8").lower()
requirements = Path("docs/ONE-CLICK-INSTALLER-REQUIREMENTS.md").read_text(encoding="utf-8").lower()
storage_doc = Path("docs/STORAGE-PROFILES.md").read_text(encoding="utf-8").lower()
roadmap = Path("docs/OFFLINE-IMPLEMENTATION-ROADMAP.md").read_text(encoding="utf-8").lower()
readme = Path("README.md").read_text(encoding="utf-8").lower()
installer_readme = Path("installer/windows/README.md").read_text(encoding="utf-8").lower()
combined = installer + "\\n" + requirements + "\\n" + storage_doc
for phrase in ("assistente gráfico", "armazenamento externo é opcional"):
    if phrase not in combined:
        raise SystemExit(f"FAIL: installer requirement missing: {phrase}")
if "um único comando bootstrap" not in requirements:
    raise SystemExit("FAIL: one-command bootstrap limit is not documented")
if "executar um único comando de instalação" in installer:
    raise SystemExit("FAIL: user-facing install guide still requires a RouterOS command")

# The initial Windows app must remain a secure, read-only diagnostic until runtime approval.
app = Path("installer/windows/Program.cs").read_text(encoding="utf-8").lower()
for token in ("automático — escolher após medir o roteador", "somente armazenamento interno — sem usb", "armazenamento externo — usb/ssd", "preferência de armazenamento", "https", "getasync(", "authenticationheadervalue", "usesystempasswordchar", "password.clear()", "system/device-mode", "system/clock", "system/ntp/client", "disk", "container/config", "ip/dhcp-server", "ip/dns", "ip/firewall/nat", "ip/firewall/filter", "ip/hotspot/profile", "interface/wireguard", "savereport", "writealltext", "unauthorizedaccessexception"):
    if token not in app:
        raise SystemExit(f"FAIL: Windows setup assistant missing safety feature: {token}")
for token in ("dangerousacceptanyservercertificatevalidator", "servercertificatecustomvalidationcallback", ".postasync(", ".putasync(", ".deleteasync("):
    if token in app:
        raise SystemExit(f"FAIL: diagnostic preview contains unsafe TLS override or write operation: {token}")

# The only RouterOS write allowed in this diagnostic build is a temporary,
# non-sensitive config export file which is read back and deleted. No settings
# or Container state may be changed by the backup helper.
backup_code = Path("installer/windows/RouterOsBackupService.cs").read_text(encoding="utf-8").lower()
for token in ('https', 'new uri(restbaseuri, "export")', 'new uri(restbaseuri, "file/read")',
              'httpmethod.delete', 'maximumbackupbytes', 'chunksize'):
    if token not in backup_code:
        raise SystemExit(f"FAIL: bounded export backup guard missing: {token}")
for token in ('httpmethod.put', 'httpmethod.patch', 'new uri(restbaseuri, "execute")',
              '/container', '/ip/firewall', 'show-sensitive'):
    if token in backup_code:
        raise SystemExit(f"FAIL: backup helper contains an unauthorized RouterOS mutation: {token}")

preflight = Path("docs/PHYSICAL-PREFLIGHT-TEST.md").read_text(encoding="utf-8").lower()
for phrase in ("somente de leitura", "não instala o ernestonet", "não contorne a validação"):
    if phrase not in preflight:
        raise SystemExit("FAIL: physical preflight safety instruction missing: " + phrase)

architecture = Path("docs/ARCHITECTURE-DECISION-USB-OPTIONAL.md").read_text(encoding="utf-8").lower()
storage = Path("docs/STORAGE-PROFILES.md").read_text(encoding="utf-8").lower()
for phrase in ("status: diretriz de produto aprovada", "interno (sem usb)", "externo (usb/ssd)", "não formatar automaticamente"):
    if phrase not in architecture:
        raise SystemExit("FAIL: dual storage architecture decision missing: " + phrase)
for phrase in ("automático", "interno", "externo", "reboot", "restauração"):
    if phrase not in storage:
        raise SystemExit("FAIL: storage profile qualification missing: " + phrase)

storage_code = Path("installer/windows/StorageAssessment.cs").read_text(encoding="utf-8").lower()
for token in ("storageassessmentstatus", "inconclusive", "caninstall", "requiredfreebytes", "rebootpersistenceverified", "stabilityprobepassed", "minimumiops"):
    if token not in storage_code:
        raise SystemExit(f"FAIL: storage evaluator missing safety criterion: {token}")

storage_tests = Path("installer/windows.tests/Program.cs").read_text(encoding="utf-8").lower()
for token in ("insufficient free space", "missing reboot evidence", "unsupported filesystem", "configured performance minimum", "missing required benchmark"):
    if token not in storage_tests:
        raise SystemExit(f"FAIL: storage evaluator test missing: {token}")

workflow = Path(".github/workflows/ernestonet-consolidation.yml").read_text(encoding="utf-8").lower()
for phrase in ("publish-diagnostic-prerelease", "github.event_name == 'push'", "contains(github.event.head_commit.message, '[publish-preview]')", "--prerelease", "not a production installer", "sha256sum"):
    if phrase not in workflow:
        raise SystemExit(f"FAIL: diagnostic prerelease safety gate missing: {phrase}")

print("PASS: consolidation assets, diagnostic safety, bounded non-sensitive export backup, vendor-neutral storage, offline roadmap, and dual storage profiles.")
print("LIMIT: static checks do not parse RouterOS or replace E50UG validation.")
PY
