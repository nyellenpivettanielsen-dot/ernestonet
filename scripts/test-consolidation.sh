#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

test -s routeros/30-native-capability-audit.rsc
test -s routeros/31-native-primitives-probe.rsc
test -s docs/NATIVE-HTTP-ENDPOINT-BLOCKER.md
test -s docs/CONSOLIDATION-DECISIONS.md
test -s docs/INSTALLER-STATE-MACHINE.md
test -s docs/ONE-CLICK-INSTALLER-REQUIREMENTS.md
test -s docs/PLANO-INSTALADOR-SIMPLES.md
test -s INSTALAR.md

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
combined = installer + "\\n" + requirements
for phrase in ("terminal/cli do mikrotik", "assistente gráfico", "usb/microsd seja apenas backup opcional"):
    if phrase not in combined:
        raise SystemExit(f"FAIL: installer requirement missing: {phrase}")
if "executar um único comando de instalação" in installer:
    raise SystemExit("FAIL: user-facing install guide still requires a RouterOS command")

print("PASS: consolidation assets, read-only guards, and zero-CLI product requirements.")
print("LIMIT: static checks do not parse RouterOS or replace E50UG validation.")
PY
