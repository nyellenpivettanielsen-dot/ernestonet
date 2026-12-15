#!/usr/bin/env python3
"""Static safety checks for the one-command RouterOS download bootstrap."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
bootstrap = ROOT / "routeros/BOOTSTRAP-ONLINE.rsc"
errors: list[str] = []
if not bootstrap.is_file():
    print("routeros/BOOTSTRAP-ONLINE.rsc ausente")
    sys.exit(1)

source = bootstrap.read_text(encoding="utf-8")
match = re.search(r":local paths\s*\{(.*?)\};", source, re.S)
if not match:
    errors.append("lista de arquivos nao encontrada")
    paths: list[str] = []
else:
    paths = re.findall(r'"([^"]+)"', match.group(1))

if len(paths) != 37:
    errors.append(f"esperados 37 arquivos, encontrados {len(paths)}")
if len(paths) != len(set(paths)):
    errors.append("lista contem caminhos duplicados")

for relative in paths:
    if not (ROOT / relative).is_file():
        errors.append(f"arquivo listado nao existe no repositorio: {relative}")

if not match or '"alogin.html"' not in match.group(1):
    errors.append("pagina alogin de registro de sessao paga nao esta incluida")
if not match or '"api.json"' not in match.group(1):
    errors.append("api.json de descoberta captive portal nao esta incluido")

if "check-certificate=yes" not in source:
    errors.append("download HTTPS sem validacao obrigatoria de certificado")
if "raw.githubusercontent.com/nyellenpivettanielsen-dot/ernestonet/ff33b4eb2f2ca50165a93cb64b3656125ffd6efb/" not in source:
    errors.append("origem nao esta fixada no commit esperado")
if ':import file-name=($base . "/routeros/INSTALAR-ERNESTONET.rsc")' not in source and '/import file-name=($base . "/routeros/INSTALAR-ERNESTONET.rsc")' not in source:
    errors.append("bootstrap deve iniciar somente o orquestrador de preflight apos os downloads")

for forbidden in ("/ip address add", "/ip firewall", "/interface bridge add",
                  "/container add", "/system device-mode update", "/certificate import",
                  "/system reboot", "/disk format"):
    if forbidden in source:
        errors.append(f"bootstrap nao pode aplicar configuracao: {forbidden}")

if '"usb1-part1/ernestonet-installer-01d891f/routeros"' not in source or '"usb1-part1/ernestonet-installer-01d891f/hotspot/css"' not in source:
    errors.append("diretorios de destino nao estao no USB usb1-part1")

if "ernestonet-bootstrap-owned" not in source or "/file remove $previous" not in source:
    errors.append("cache nao tem marcador de propriedade e limpeza restrita aos arquivos listados")

if errors:
    print("Falha na verificacao do bootstrap online:")
    print("\n".join(f"- {item}" for item in errors))
    sys.exit(1)

print(f"Bootstrap online: OK ({len(paths)} arquivos, commit fixo, HTTPS validado, staging + preflight seguro)")
print("ATENCAO: verificacao estatica; nao substitui execucao no RouterOS E50UG.")
