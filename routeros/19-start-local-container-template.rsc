# Inicia o Container local depois de configurar e revisar mounts/envlist.
# Execute somente quando /container print mostrar status=stopped.

:local containerName "ernestonet"
:local cids [/container find where name=$containerName]
:if ([:len $cids] = 0) do={ :error "Container ernestonet nao encontrado." }
:local cid [:pick $cids 0]
:local state [/container get $cid status]
:if ($state != "stopped") do={ :error ("Container nao esta stopped; status atual: " . $state) }
/container start $cid
:delay 5s
/container print detail where name=$containerName
:put "Se nao iniciar, consulte /container print detail e /log print; nao repita start em loop."
