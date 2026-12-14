# Aponta o perfil Hotspot para a cópia preservada e atualizada do portal.
# Execute depois de routeros/16-create-local-directories-template.rsc e upload dos arquivos.
# Confirme o perfil Hotspot atual antes de executar.

:local hsProfile "default"
:local appRoot "usb1-part1/ernestonet"
:local portalDir ($appRoot . "/portal")
:if ([:len [/disk find where mount-point="usb1-part1" and fs="ext4"]] = 0) do={ :error "Volume usb1-part1 ext4 nao esta montado; nao altere o html-directory." }
:local pids [/ip hotspot profile find where name=$hsProfile]
:if ([:len $pids] = 0) do={ :error ("Perfil Hotspot nao encontrado: " . $hsProfile) }
:if ([:len [/file find where name=$portalDir]] = 0) do={ :error ("Diretorio do portal nao encontrado: " . $portalDir) }
:local pid [:pick $pids 0]
/ip hotspot profile set $pid html-directory=$portalDir
:put ("Portal Hotspot configurado em " . $portalDir)
