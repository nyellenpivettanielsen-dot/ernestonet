#!/usr/bin/env bash
set -euxo pipefail
cd "$(dirname "$0")/.."
bootstrap="routeros/98-ernestonet-bootstrap.rsc"
installer="routeros/99-ernestonet-installer.rsc"
test -s "$bootstrap"
test -s "$installer"
grep -q 'check-certificate=yes' "$bootstrap"
grep -q 'check-certificate=yes' "$installer"
grep -q 'E50UG' "$installer"
grep -q '7.20.8' "$installer"
grep -q 'br-pix' "$installer"
grep -q 'veth-pix' "$installer"
grep -q 'flash/ernestonet' routeros/16-create-local-directories-template.rsc
grep -q 'free-hdd-space' "$installer"
grep -q 'internalReady' "$installer"
grep -q 'local appRoot "flash/ernestonet"' routeros/18-create-local-container-template.rsc
grep -q 'mountlists=' routeros/18-create-local-container-template.rsc
grep -q '/container mounts add list=' routeros/18-create-local-container-template.rsc
grep -q 'restart-policy=always' routeros/18-create-local-container-template.rsc
! grep -q 'auto-restart-interval' routeros/18-create-local-container-template.rsc
grep -q 'Nenhuma midia removivel detectada' routeros/23-usb-storage-preflight.rsc
grep -q 'BACKUP AUTOMATICO AINDA NAO HOMOLOGADO' routeros/06-usb-backup-template.rsc
! grep -q '/file copy' routeros/06-usb-backup-template.rsc
grep -q 'flash/ernestonet' docs/IMPLEMENTATION-STATUS.md
grep -q 'viabilidade do Container na NAND não comprovada' docs/IMPLEMENTATION-STATUS.md
! grep -q 'volume externo ext4 aprovado' README.md docs/FEASIBILITY.md docs/IMPLEMENTATION-STATUS.md
! grep -q 'usb1-part1' routeros/16-create-local-directories-template.rsc
! grep -q 'usb1-part1' routeros/18-create-local-container-template.rsc
grep -q '01-hotspot-profile.rsc' "$installer"
grep -q '11-time-sync-template.rsc' "$installer"
grep -q '16-create-local-directories-template.rsc' "$installer"
grep -q 'state.txt' "$installer"
grep -q 'profile=done' "$installer"
grep -q 'storage=done' "$installer"
grep -q 'ready-for-manual-homologation' "$installer"
# The first-stage installer must never perform destructive or network-exposure actions.
if grep -Eiq '/disk[[:space:]]+(format|partition|eject)|/container[[:space:]]+(add|remove|import)|/interface[[:space:]]+(bridge|veth)[[:space:]]+add|/ip firewall[[:space:]]+(filter|nat)[[:space:]]+add|/ip service[[:space:]]+set|/file[[:space:]]+remove' "$bootstrap" "$installer"; then
  echo "Unsafe command found in first-stage installer."
  exit 1
fi
# All templates referenced by the installer must exist in the repository.
while IFS= read -r name; do
  test -s "routeros/$name" || { echo "Missing referenced template: $name"; exit 1; }
done < <(grep -oE '"[0-9]{2}-[^"]+\.rsc"' "$installer" | tr -d '"' | sort -u)
# Runtime, portal, certificates and persistence must remain on internal flash.
! grep -R -n 'usb1-part1/ernestonet' routeros/09-rest-certificate-template.rsc routeros/12-public-acme-certificate-template.rsc routeros/14-export-api-cert-template.rsc routeros/15-schedule-cert-refresh-template.rsc routeros/17-hotspot-html-directory-template.rsc
# Certificate paths must use internal flash.
grep -q 'appRoot "flash/ernestonet"' routeros/09-rest-certificate-template.rsc
grep -q 'certDir (\$appRoot . "/certs")' routeros/09-rest-certificate-template.rsc
grep -q 'appRoot "flash/ernestonet"' routeros/14-export-api-cert-template.rsc
grep -q 'certDir (\$appRoot . "/certs")' routeros/14-export-api-cert-template.rsc
grep -q 'flash/ernestonet/refresh-api-cert.rsc' routeros/15-schedule-cert-refresh-template.rsc
echo "RouterOS installer safety checks passed."

# Retired documentation must not retain executable legacy procedures.
grep -q '^# Documento substituído' docs/INTERNAL-NAND-DEPLOYMENT.md
! grep -Eq '/container/mounts add name=|mounts=|usb1-part1/hotspot-pix' docs/INTERNAL-NAND-DEPLOYMENT.md
# Terminal bootstrap instructions must point to the active integration branch.
grep -q 'feat/resumable-install-orchestrator/routeros/98-ernestonet-bootstrap.rsc' docs/ONE-CLICK-INSTALLER.md
! grep -q 'feat/one-click-installer' docs/ONE-CLICK-INSTALLER.md
grep -q 'não transfere automaticamente todos os arquivos do portal' docs/ONE-CLICK-INSTALLER.md
# Plan duration in comments must match the 30-day product.
grep -q 'vencimento absoluto de 30 dias' routeros/11-time-sync-template.rsc
echo "Documentation regression checks passed."

grep -q 'PENDENTE — não execute a troca do html-directory ainda' docs/DEPLOYMENT.md
grep -q 'mantenha o `html-directory` atual' docs/DEPLOYMENT.md
