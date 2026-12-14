# ErnestoNet - DOWNLOAD DE TODOS OS ARQUIVOS DO INSTALADOR
# Alvo: MikroTik hEX Refresh E50UG / RouterOS 7.x.
# Este bootstrap SOMENTE prepara uma pasta de staging no USB e baixa arquivos.
# Nao altera rede, firewall, Hotspot, Container, certificados ou usuarios;
# nao formata o USB nem remove arquivos fora da pasta de staging gerenciada.
# Fonte imutavel: commit 6915ed16cfd7f67f77cefdba606027fbb21e6aab.
# HTTPS com verificacao de certificado obrigatoria. Nunca desative check-certificate.

:local model [/system routerboard get model]
:if ($model != "E50UG") do={ :error ("Modelo esperado E50UG; detectado: " . $model . ". Nenhum arquivo foi baixado.") }
:local rosVersion [/system resource get version]
:if ([:pick $rosVersion 0 2] != "7.") do={ :error ("RouterOS 7.x necessario; detectado: " . $rosVersion) }

:local diskIds [/disk find where mount-point="usb1-part1"]
:if ([:len $diskIds] = 0) do={ :error "USB usb1-part1 nao esta montado. Conecte o USB e confira /disk print detail." }
:local diskId [:pick $diskIds 0]
:local freeBytes [/disk get $diskId free]
:if ($freeBytes < 10485760) do={ :error "Menos de 10 MiB livres no USB. Libere espaco antes de baixar." }

:local base "usb1-part1/ernestonet-installer-01d891f"
:local marker ($base . "/.ernestonet-bootstrap-owned")
:local baseExists [/file find where name=$base]
:local markerExists [/file find where name=$marker]
:if ([:len $baseExists] > 0 && [:len $markerExists] = 0) do={
    :error ("A pasta " . $base . " ja existe e nao foi criada por este bootstrap. Confira manualmente; nada sera sobrescrito.")
}
:local dirs {"usb1-part1/ernestonet-installer-01d891f";"usb1-part1/ernestonet-installer-01d891f/routeros";"usb1-part1/ernestonet-installer-01d891f/routeros/modules";"usb1-part1/ernestonet-installer-01d891f/hotspot";"usb1-part1/ernestonet-installer-01d891f/hotspot/css"};
:foreach dir in=$dirs do={
    :if ([:len [/file find where name=$dir]] = 0) do={
        /file add name=$dir type=directory
    }
}
:if ([:len [/file find where name=$marker]] = 0) do={
    /file add name=$marker type=file
    /file set [find where name=$marker] contents="ErnestoNet bootstrap cache; managed files only."
}
:local paths {"routeros/00-ernestonet-diagnostico.rsc";"routeros/INSTALAR-ERNESTONET.rsc";"routeros/00-preflight.rsc";"routeros/01-hotspot-profile.rsc";"routeros/03-walled-garden-mercadopago.rsc";"routeros/04-admin-security-template.rsc";"routeros/06-usb-backup-template.rsc";"routeros/07-enable-required-device-mode.rsc";"routeros/08-container-network-template.rsc";"routeros/09-rest-certificate-template.rsc";"routeros/10-rest-user-template.rsc";"routeros/11-time-sync-template.rsc";"routeros/12-public-acme-certificate-template.rsc";"routeros/13-hotspot-https-profile-template.rsc";"routeros/14-export-api-cert-template.rsc";"routeros/15-schedule-cert-refresh-template.rsc";"routeros/16-create-local-directories-template.rsc";"routeros/17-hotspot-html-directory-template.rsc";"routeros/18-create-local-container-template.rsc";"routeros/19-start-local-container-template.rsc";"routeros/20-hotspot-server-template.rsc";"routeros/21-trial-10min-template.rsc";"routeros/22-update-container-template.rsc";"routeros/23-usb-storage-preflight.rsc";"routeros/24-wireguard-admin-template.rsc";"routeros/modules/01-rede-base-limpa.rsc";"alogin.html";"api.json";"hotspot/account-portal.js";"hotspot/css/style.css";"hotspot/device-registry.js";"hotspot/login.html";"hotspot/md5.js";"hotspot/pix-checkout.js";"hotspot/pix-config.js";"hotspot/status.html";"hotspot/trial.html"};
:local total 0
:foreach path in=$paths do={
    :local url ("https://raw.githubusercontent.com/nyellenpivettanielsen-dot/ernestonet/6915ed16cfd7f67f77cefdba606027fbb21e6aab/" . $path)
    :local destination ($base . "/" . $path)
    :put ("Baixando " . $path)
    :local previous [/file find where name=$destination]
    :if ([:len $previous] > 0) do={ /file remove $previous }
    /tool fetch url=$url dst-path=$destination check-certificate=yes
    :if ([:len [/file find where name=$destination]] = 0) do={
        :error ("Download nao encontrado apos fetch: " . $destination)
    }
    :set total ($total + 1)
}
:put "============================================================"
:put ("ERNESTONET: " . $total . " arquivos baixados.")
:put ("Pasta: " . $base)
:put "Download concluido. NENHUMA configuracao foi aplicada."
:put "Consulte docs/ONE-COMMAND-INSTALL.md no repositorio antes de executar qualquer modulo."
:put "Nao importe todos os .rsc em lote: Device Mode, rede, certificados e Container exigem etapas e confirmacoes."
:put "============================================================"
