# Aponta o perfil Hotspot para o portal do volume externo ext4.
# Execute depois de carregar os arquivos do diretorio hotspot e o alogin.html da raiz.
# Confirme o perfil Hotspot atual antes de executar.

:local hsProfile "default"
:local appRoot "usb1-part1/ernestonet"
:local portalDir ($appRoot . "/portal")
:local pids [/ip hotspot profile find where name=$hsProfile]
:if ([:len $pids] = 0) do={ :error ("Perfil Hotspot nao encontrado: " . $hsProfile) }
:if ([:len [/file find where name=$portalDir]] = 0) do={ :error ("Diretorio do portal nao encontrado: " . $portalDir) }
:if ([:len [/file find where name=($portalDir . "/login.html")]] = 0) do={ :error "login.html ausente; copie o portal antes." }
:if ([:len [/file find where name=($portalDir . "/alogin.html")]] = 0) do={ :error "alogin.html ausente; copie o callback de registro do aparelho." }
:local pid [:pick $pids 0]
/ip hotspot profile set $pid html-directory=$portalDir
:put ("Portal Hotspot configurado em " . $portalDir)
