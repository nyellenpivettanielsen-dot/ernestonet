# ErnestoNet - baixa o pacote de implantacao para pastas de staging.
# Compatibilidade alvo: E50UG / RouterOS 7.20.8 / USB ext4.
# SOMENTE DOWNLOADS. Nao importa scripts, nao altera Hotspot/rede/firewall/certificados/Container.
# Preserva os arquivos atuais do portal, TAR, rootfs, dados e certificados.

:local mountPoint "usb1-part1"
:local appRoot ($mountPoint . "/ernestonet")
:local scriptsDir ($appRoot . "/scripts-github-20261214")
:local portalDir ($appRoot . "/portal-github-20261214")
:local base "https://raw.githubusercontent.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/fix/e50ug-local-tar-routeros-7208"

:local diskIDs [/disk find where mount-point=$mountPoint]
:if ([:len $diskIDs] != 1) do={ :error "USB usb1-part1 nao esta montado de forma unica." }
:local diskID [:pick $diskIDs 0]
:if ([/disk get $diskID fs] != "ext4") do={ :error "Filesystem diferente de ext4. Nada foi baixado." }
:if ([/disk get $diskID free] < 1073741824) do={ :error "Menos de 1 GiB livre. Nada foi baixado." }
:if ([:len [/file find where name=$appRoot]] = 0) do={ :error "Diretorio ErnestoNet ausente." }
:if ([:len [/file find where name=$scriptsDir]] = 0) do={ /file add name=$scriptsDir type=directory }
:if ([:len [/file find where name=$portalDir]] = 0) do={ /file add name=$portalDir type=directory }
:if ([:len [/file find where name=($portalDir . "/css")]] = 0) do={ /file add name=($portalDir . "/css") type=directory }
:if ([:len [/file find where name=($portalDir . "/img")]] = 0) do={ /file add name=($portalDir . "/img") type=directory }

:local scripts {"00-download-e50ug-scripts.rsc";"00-preflight.rsc";"01-hotspot-profile.rsc";"03-walled-garden-mercadopago.rsc";"04-admin-security-template.rsc";"06-usb-backup-template.rsc";"07-enable-required-device-mode.rsc";"08-container-network-template.rsc";"09-rest-certificate-template.rsc";"10-rest-user-template.rsc";"11-time-sync-template.rsc";"12-public-acme-certificate-template.rsc";"13-hotspot-https-profile-template.rsc";"14-export-api-cert-template.rsc";"15-schedule-cert-refresh-template.rsc";"16-create-local-directories-template.rsc";"17-hotspot-html-directory-template.rsc";"18-import-container.rsc";"18-create-local-container-template.rsc";"19-start-local-container-template.rsc";"20-hotspot-server-template.rsc";"21-trial-10min-template.rsc";"22-update-container-template.rsc";"23-usb-storage-preflight.rsc";"24-wireguard-admin-template.rsc";"25-existing-network-api-forwarding.rsc";"26-readonly-operational-diagnostics.rsc"}
:foreach file in=$scripts do={
    /tool fetch url=($base . "/routeros/" . $file) dst-path=($scriptsDir . "/" . $file) check-certificate=yes
    :if ([:len [/file find where name=($scriptsDir . "/" . $file)]] = 0) do={ :error ("Falha no download do script " . $file) }
    :put ("SCRIPT OK: " . $file)
}

# Paginas e recursos que o Hotspot realmente utiliza.
 /tool fetch url=($base . "/hotspot/login.html") dst-path=($portalDir . "/login.html") check-certificate=yes
/tool fetch url=($base . "/alogin.html") dst-path=($portalDir . "/alogin.html") check-certificate=yes
/tool fetch url=($base . "/hotspot/status.html") dst-path=($portalDir . "/status.html") check-certificate=yes
/tool fetch url=($base . "/error.html") dst-path=($portalDir . "/error.html") check-certificate=yes
/tool fetch url=($base . "/logout.html") dst-path=($portalDir . "/logout.html") check-certificate=yes
/tool fetch url=($base . "/rlogin.html") dst-path=($portalDir . "/rlogin.html") check-certificate=yes
/tool fetch url=($base . "/redirect.html") dst-path=($portalDir . "/redirect.html") check-certificate=yes
/tool fetch url=($base . "/hotspot/trial.html") dst-path=($portalDir . "/trial.html") check-certificate=yes
/tool fetch url=($base . "/hotspot/css/style.css") dst-path=($portalDir . "/css/style.css") check-certificate=yes
/tool fetch url=($base . "/hotspot/md5.js") dst-path=($portalDir . "/md5.js") check-certificate=yes
/tool fetch url=($base . "/hotspot/pix-config.js") dst-path=($portalDir . "/pix-config.js") check-certificate=yes
/tool fetch url=($base . "/hotspot/pix-checkout.js") dst-path=($portalDir . "/pix-checkout.js") check-certificate=yes
/tool fetch url=($base . "/hotspot/account-portal.js") dst-path=($portalDir . "/account-portal.js") check-certificate=yes
/tool fetch url=($base . "/hotspot/device-registry.js") dst-path=($portalDir . "/device-registry.js") check-certificate=yes
/tool fetch url=($base . "/favicon.ico") dst-path=($portalDir . "/favicon.ico") check-certificate=yes
/tool fetch url=($base . "/img/user.svg") dst-path=($portalDir . "/img/user.svg") check-certificate=yes
/tool fetch url=($base . "/img/password.svg") dst-path=($portalDir . "/img/password.svg") check-certificate=yes

:foreach required in={"login.html";"alogin.html";"status.html";"error.html";"logout.html";"rlogin.html";"redirect.html";"trial.html";"css/style.css";"md5.js";"pix-config.js";"pix-checkout.js";"account-portal.js";"device-registry.js"} do={
    :if ([:len [/file find where name=($portalDir . "/" . $required)]] = 0) do={ :error ("Portal incompleto: " . $required) }
}

:put "DOWNLOAD CONCLUIDO."
:put ("Scripts de staging: " . $scriptsDir)
:put ("Portal de staging: " . $portalDir)
:put "Os arquivos atuais do portal e o TAR original foram preservados."
:put "ATENCAO: nenhum script de configuracao foi importado ou executado."
