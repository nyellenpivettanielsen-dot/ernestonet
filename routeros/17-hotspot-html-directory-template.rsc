# Baixa e instala automaticamente o portal ErnestoNet no USB do E50UG.
# Não depende de upload manual pelo WinBox. Baixa somente arquivos do repositório.
# Execute após routeros/16-create-local-directories-template.rsc e com fetch habilitado.
# Branch de implantação: fix/e50ug-local-tar-routeros-7208

:local portalDir "usb1-part1/ernestonet/portal"
:local base "https://raw.githubusercontent.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/fix/e50ug-local-tar-routeros-7208"
:local pidList [/ip hotspot profile find where name="default"]
:if ([:len $pidList] != 1) do={ :error "Perfil Hotspot default não encontrado." }
:if ([:len [/file find where name=$portalDir]] = 0) do={ :error "Diretório portal ausente; execute o template 16." }
:if ([:len [/file find where name=($portalDir . "/css")]] = 0) do={ /file add name=($portalDir . "/css") type=directory }

# Páginas principais e arquivos RouterOS.
 /tool fetch url=($base . "/hotspot/login.html") dst-path=($portalDir . "/login.html") check-certificate=yes
/tool fetch url=($base . "/alogin.html") dst-path=($portalDir . "/alogin.html") check-certificate=yes
/tool fetch url=($base . "/hotspot/status.html") dst-path=($portalDir . "/status.html") check-certificate=yes
/tool fetch url=($base . "/error.html") dst-path=($portalDir . "/error.html") check-certificate=yes
/tool fetch url=($base . "/logout.html") dst-path=($portalDir . "/logout.html") check-certificate=yes
/tool fetch url=($base . "/rlogin.html") dst-path=($portalDir . "/rlogin.html") check-certificate=yes
/tool fetch url=($base . "/redirect.html") dst-path=($portalDir . "/redirect.html") check-certificate=yes
/tool fetch url=($base . "/hotspot/trial.html") dst-path=($portalDir . "/trial.html") check-certificate=yes

# CSS, CHAP/MD5 e scripts do portal.
 /tool fetch url=($base . "/hotspot/css/style.css") dst-path=($portalDir . "/css/style.css") check-certificate=yes
/tool fetch url=($base . "/hotspot/md5.js") dst-path=($portalDir . "/md5.js") check-certificate=yes
/tool fetch url=($base . "/hotspot/pix-config.js") dst-path=($portalDir . "/pix-config.js") check-certificate=yes
/tool fetch url=($base . "/hotspot/pix-checkout.js") dst-path=($portalDir . "/pix-checkout.js") check-certificate=yes
/tool fetch url=($base . "/hotspot/account-portal.js") dst-path=($portalDir . "/account-portal.js") check-certificate=yes
/tool fetch url=($base . "/hotspot/device-registry.js") dst-path=($portalDir . "/device-registry.js") check-certificate=yes

:foreach required in={"login.html";"alogin.html";"status.html";"error.html";"logout.html";"rlogin.html";"redirect.html";"trial.html";"md5.js";"pix-config.js";"pix-checkout.js";"account-portal.js";"device-registry.js";"css/style.css"} do={
    :local path ($portalDir . "/" . $required)
    :if ([:len [/file find where name=$path]] = 0) do={ :error ("Download incompleto; arquivo ausente: " . $path) }
}
:local pid [:pick $pidList 0]
/ip hotspot profile set $pid html-directory=$portalDir
:put ("Portal ErnestoNet instalado em " . $portalDir)
:put "As páginas login, alogin, status, erro, logout, trial, CSS e JavaScript foram baixadas e verificadas."
