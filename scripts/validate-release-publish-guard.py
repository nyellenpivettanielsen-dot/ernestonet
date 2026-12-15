#!/usr/bin/env python3
"""Ensure stable release assets can only be replaced by pushes to main."""
from pathlib import Path
import sys

workflow = Path(__file__).resolve().parents[1] / ".github/workflows/local-service.yml"
text = workflow.read_text(encoding="utf-8")
errors = []

required_release_guard = "      - name: Update ErnestoNetARMv5 release asset\n        if: github.event_name == 'push' && github.ref == 'refs/heads/main'"
if required_release_guard not in text:
    errors.append("publicacao deve exigir push na branch main")

expected_branches = '    branches: [main, "feature/**", "refactor/**"]'
if expected_branches not in text:
    errors.append("CI de push deve cobrir main, feature/** e refactor/**")

if errors:
    print("Falha na protecao de publicacao:")
    print("\n".join(f"- {error}" for error in errors))
    sys.exit(1)

print("Protecao de publicacao: OK (somente push em main pode substituir o asset estavel).")
