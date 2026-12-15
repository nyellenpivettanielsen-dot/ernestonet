#!/usr/bin/env python3
"""Fail if the Router Manager preflight RSC contains a mutating command."""
from pathlib import Path
import re
import sys

script = Path(__file__).resolve().parents[1] / "routeros/ROUTER-MANAGER-PREFLIGHT-READONLY.rsc"
allowed = re.compile(
    r'^(?:'
    r':put\s+"[^"]*"|'
    r'/(?:system/resource|system/routerboard|system/device-mode|system/package|disk|interface|interface/bridge|ip/address|ip/route|ip/dhcp-client|ip/dhcp-server|ip/service|ip/firewall/filter|ip/firewall/nat)/print(?:\s+(?:detail|without-paging))?|'
    r':do\s+\{\s*/container/print\s+detail\s*\}\s+on-error=\{\s*:put\s+"[^"]*"\s*\}'
    r')$'
)
errors = []
for number, raw in enumerate(script.read_text(encoding="utf-8").splitlines(), 1):
    line = raw.strip()
    if not line or line.startswith("#"):
        continue
    if not allowed.fullmatch(line):
        errors.append(f"linha {number}: comando fora da allowlist: {line}")

if errors:
    print("Preflight não é estritamente somente leitura:")
    print("\n".join(errors))
    sys.exit(1)
print("Preflight RouterOS: somente consultas e mensagens.")
