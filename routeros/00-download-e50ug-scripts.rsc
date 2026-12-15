# Baixa os scripts de implantação E50UG para o USB existente.
# Somente downloads; não altera Hotspot, firewall, rede, Container ou certificados.
# Não baixa/substitui o TAR nem executa nenhum script de configuração.

:local mountPoint "usb1-part1"
:local appRoot ($mountPoint . "/ernestonet")
:local scriptsDir ($appRoot . "/scripts")
:local base "https://raw.githubusercontent.com/nyellenpivettanielsen-dot/ernestonet/integration/ernestonet-consolidation"
:local diskIDs [/disk find where mount-point=$mountPoint]
:if ([:len $diskIDs] = 0) do={ :error "usb1-part1 não está montado." }
:local diskID [:pick $diskIDs 0]
:if ([/disk get $diskID fs] != "ext4") do={ :error "O volume precisa ser ext4." }
:if ([:len [/file find where name=$appRoot]] = 0) do={ :error "Diretório usb1-part1/ernestonet ausente." }
:if ([:len [/file find where name=$scriptsDir]] = 0) do={ /file add name=$scriptsDir type=directory }

:foreach file in={"00-preflight.rsc";"01-hotspot-profile.rsc";"03-walled-garden-mercadopago.rsc";"06-usb-backup-template.rsc";"09-rest-certificate-template.rsc";"12-public-acme-certificate-template.rsc";"13-hotspot-https-profile-template.rsc";"14-export-api-cert-template.rsc";"16-create-local-directories-template.rsc";"17-hotspot-html-directory-template.rsc";"18-create-local-container-template.rsc";"19-start-local-container-template.rsc";"20-hotspot-server-template.rsc";"21-trial-10min-template.rsc";"24-wireguard-admin-template.rsc";"25-existing-network-api-forwarding.rsc";"28-remove-bootstrap-secrets.rsc"} do={
    /tool fetch url=($base . "/routeros/" . $file) dst-path=($scriptsDir . "/" . $file) check-certificate=yes
    :if ([:len [/file find where name=($scriptsDir . "/" . $file)]] = 0) do={ :error ("Falha no download: " . $file) }
}
:put ("Scripts baixados em " . $scriptsDir)
:put "O template 08 foi omitido intencionalmente: br-pix/veth-pix já existem neste E50UG."
:put "O template 22 foi omitido: é para futura migração GHCR, não para o TAR local."
