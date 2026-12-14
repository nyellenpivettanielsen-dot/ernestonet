#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

test -s routeros/30-native-capability-audit.rsc
test -s routeros/31-native-primitives-probe.rsc
test -s docs/NATIVE-HTTP-ENDPOINT-BLOCKER.md
test -s docs/CONSOLIDATION-DECISIONS.md
test -s docs/INSTALLER-STATE-MACHINE.md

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

print("PASS: consolidation assets and read-only safety guards.")
print("LIMIT: static checks do not parse RouterOS or replace E50UG validation.")
PY
