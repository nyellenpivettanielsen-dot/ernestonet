# INICIA o Container local ernestonet depois da configuracao do template 18.
# Nao cria, importa, atualiza nem remove imagem/container.

:local containerName "ernestonet"
:local cids [/container find where name=$containerName]
:if ([:len $cids] != 1) do={ :error "Esperado exatamente um Container ernestonet." }
:local cid [:pick $cids 0]
:local state [/container get $cid status]
:if ($state != "stopped") do={ :error ("Container precisa estar stopped; status atual: " . $state) }
/container start $cid
:delay 8s
:local stateAfter [/container get $cid status]
/container print detail where name=$containerName
:if ($stateAfter != "running") do={ :error ("Container nao confirmou running. Confira /log print where topics~container. Status: " . $stateAfter) }
:put "Container iniciado. Teste /healthz e /admin/login pela LAN/VPN antes de ativar o Hotspot."
