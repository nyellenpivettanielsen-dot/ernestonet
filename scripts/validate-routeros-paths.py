#!/usr/bin/env python3
"""Static contract checks for RouterOS persistent paths; not a RouterOS parser."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
FILES = {
    "09": ROOT / "routeros/09-rest-certificate-template.rsc",
    "14": ROOT / "routeros/14-export-api-cert-template.rsc",
    "15": ROOT / "routeros/15-schedule-cert-refresh-template.rsc",
    "16": ROOT / "routeros/16-create-local-directories-template.rsc",
    "17": ROOT / "routeros/17-hotspot-html-directory-template.rsc",
    "18": ROOT / "routeros/18-create-local-container-template.rsc",
    "network": ROOT / "routeros/modules/01-rede-base-limpa.rsc",
}
errors = []
for key, path in FILES.items():
    if not path.is_file():
        errors.append(f"{path.relative_to(ROOT)} ausente")
        continue
    text = path.read_text(encoding="utf-8")
    if key in {"09", "14", "15", "17", "18"} and "usb1-part1/ernestonet" not in text:
        errors.append(f"{path.relative_to(ROOT)} nao referencia o volume persistente aprovado")
    if "flash/hotspot-pix" in text or 'local appRoot "hotspot-pix"' in text:
        errors.append(f"{path.relative_to(ROOT)} ainda usa o caminho legado hotspot-pix/NAND")

checks = {
    "09": "router-ca",
    "14": "api-next",
    "15": "refresh-api-cert.rsc",
    "16": '"rootfs"',
    "17": '"/portal"',
    "18": '"/rootfs"',
    "network": 'WAN recebeu',
}
for key, token in checks.items():
    path = FILES[key]
    if path.is_file() and token not in path.read_text(encoding="utf-8"):
        errors.append(f"{path.relative_to(ROOT)} nao contem o item esperado: {token}")

# RouterOS find filters should not assume disk exposes fs as a searchable property.
hotspot_dir = FILES["17"]
if hotspot_dir.is_file():
    hotspot_text = hotspot_dir.read_text(encoding="utf-8")
    if 'find where mount-point="usb1-part1" and fs="ext4"' in hotspot_text:
        errors.append("routeros/17-hotspot-html-directory-template.rsc filtra /disk por fs; use /disk get")
    if ':local fs [/disk get $diskId fs]' not in hotspot_text:
        errors.append("routeros/17-hotspot-html-directory-template.rsc nao valida filesystem via /disk get")

network = FILES["network"]
if network.is_file():
    network_text = network.read_text(encoding="utf-8")
    if "192.168.88." not in network_text or 'get $wanClient status' not in network_text:
        errors.append("modulo de rede nao protege contra conflito WAN/LAN ou lease DHCP ausente")

# Hotspot server profile and user plan are separate RouterOS objects.
hotspot_server = ROOT / "routeros/20-hotspot-server-template.rsc"
if hotspot_server.is_file():
    hotspot_text = hotspot_server.read_text(encoding="utf-8")
    for token in ('"ernestonet-server-profile"', 'hotspot-address=$hotspotAddress',
                  'profile=$hsProfile', 'find where interface=$hsInterface and disabled=no'):
        if token not in hotspot_text:
            errors.append(f"routeros/20-hotspot-server-template.rsc nao contem o contrato esperado: {token}")
    if 'local hsProfile "default"' in hotspot_text:
        errors.append("routeros/20-hotspot-server-template.rsc nao pode presumir o perfil default")
    if 'find where interface=$hsInterface and disabled=no' not in hotspot_text:
        errors.append("routeros/20-hotspot-server-template.rsc deve validar DHCP ativo na LAN")

if errors:
    print("Falha na verificacao estatica de caminhos RouterOS:")
    print("\n".join(f"- {item}" for item in errors))
    sys.exit(1)
print("Contrato estatico de caminhos RouterOS: OK")
print("ATENCAO: isto nao valida sintaxe RouterOS nem substitui homologacao no E50UG.")
