#!/usr/bin/env python3
"""Ensure stable release assets can only be replaced by pushes to main."""
from pathlib import Path
import re
import sys

workflow = Path(__file__).resolve().parents[1] / ".github/workflows/local-service.yml"
text = workflow.read_text(encoding="utf-8")
errors = []

step = re.search(
    r"(?ms)^      - name: Update ErnestoNetARMv5 release asset\n(?P<body>.*?)(?=^      - |^  [a-zA-Z0-9_-]+:|\Z)",
    text,
)
if not step:
    errors.append("etapa de publicacao do asset estavel nao encontrada")
else:
    condition = re.search(r"(?m)^        if: (.+)$", step.group("body"))
    expected = "github.event_name == 'push' && github.ref == 'refs/heads/main'"
    if not condition or condition.group(1).strip() != expected:
        errors.append("publicacao deve exigir push na branch main")

if not re.search(r'(?m)^    branches: \[main, "feature/\\*\\*", "refactor/\\*\\*"\]

if errors:
    print("Falha na protecao de publicacao:")
    print("\n".join(f"- {error}" for error in errors))
    sys.exit(1)

print("Protecao de publicacao: OK (somente push em main pode substituir o asset estavel).")
, text):
    errors.append("CI de push deve cobrir main, feature/** e refactor/**")

if errors:
    print("Falha na protecao de publicacao:")
    print("\n".join(f"- {error}" for error in errors))
    sys.exit(1)

print("Protecao de publicacao: OK (somente push em main pode substituir o asset estavel).")
