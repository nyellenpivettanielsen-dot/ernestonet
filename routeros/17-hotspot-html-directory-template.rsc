# Aponta o perfil Hotspot para a cópia preservada e atualizada do portal.
# Execute depois de routeros/16-create-local-directories-template.rsc e upload dos arquivos.
# Descobre o perfil efetivamente usado pelo servidor Hotspot da interface LAN.

 :local hsInterface "bridge"
:local hsServers [/ip hotspot find where interface=$hsInterface]
:if ([:len $hsServers] != 1) do={ :error ("Esperado exatamente um servidor Hotspot em " . $hsInterface . "; encontrados: " . [:len $hsServers] . ". Nenhuma alteracao feita.") }
:local hsProfile [/ip hotspot get [:pick $hsServers 0] profile]
:local appRoot "usb1-part1/ernestonet"
:local portalDir ($appRoot . "/portal")
:local diskIds [/disk find where mount-point="usb1-part1"]
:if ([:len $diskIds] = 0) do={ :error "Volume usb1-part1 nao esta montado; nao altere o html-directory." }
:local diskId [:pick $diskIds 0]
:local fs [/disk get $diskId fs]
:if ($fs != "ext4") do={ :error ("Filesystem do usb1-part1 e " . $fs . "; necessario ext4. html-directory nao foi alterado.") }
:local pids [/ip hotspot profile find where name=$hsProfile]
:if ([:len $pids] = 0) do={ :error ("Perfil Hotspot nao encontrado: " . $hsProfile) }
:if ([:len [/file find where name=$portalDir]] = 0) do={ :error ("Diretorio do portal nao encontrado: " . $portalDir) }
:local pid [:pick $pids 0]
/ip hotspot profile set $pid html-directory=$portalDir
:put ("Portal Hotspot configurado em " . $portalDir)
