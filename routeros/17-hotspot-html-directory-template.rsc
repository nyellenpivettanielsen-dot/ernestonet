# Aponta o perfil Hotspot default para o portal externo do ErnestoNet.
# Execute somente depois de enviar os arquivos do diretorio hotspot do repositorio.

:local hsProfile "default"
:local portalDir "usb1-part1/ernestonet/portal"
:local pids [/ip hotspot profile find where name=$hsProfile]
:if ([:len $pids] = 0) do={ :error "Perfil Hotspot default nao encontrado." }
:foreach required in={"login.html";"alogin.html";"status.html";"error.html"} do={
    :if ([:len [/file find where name=($portalDir . "/" . $required)]] = 0) do={
        :error ("Arquivo obrigatorio ausente: " . $portalDir . "/" . $required)
    }
}
:local pid [:pick $pids 0]
/ip hotspot profile set $pid html-directory=$portalDir
:put ("Perfil default apontado para " . $portalDir)
:put "Confirme os arquivos CSS/JS e imagens antes de criar o servidor Hotspot."
