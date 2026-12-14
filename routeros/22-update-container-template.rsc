# Atualiza somente a imagem do servico ErnestoNet pelo GHCR.
# hEX Refresh: usa remote-image e /container update; confirme compatibilidade com a versao instalada.
# Nao altera mounts, envlists, state.json, certificados ou configuracao Hotspot.
# Execute apenas depois da instalacao inicial via GHCR e de backup verificado.

:local containerName "hotspot-pix-service"
:local expectedImage "ghcr.io/nyellenpivettanielsen-dot/ernestonet:stable"
:global enUpdateImage
:if ([:typeof $enUpdateImage] != "nil") do={ :set expectedImage $enUpdateImage }

:local ids [/container find where name=$containerName]
:if ([:len $ids] = 0) do={ :error "Container ErnestoNet nao encontrado." }
:local cid [:pick $ids 0]
:local configuredImage [/container get $cid remote-image]

:if ($configuredImage = "") do={
    :error "Este Container foi criado por TAR local e nao possui remote-image. E necessaria migracao controlada para GHCR antes de usar o atualizador."
}
:if ([:find $configuredImage "ghcr.io/"] != 0) do={
    :error ("Container nao parece usar imagem remota GHCR: " . $configuredImage . ". Migracao inicial necessaria.")
}
:if ([:find $expectedImage "ghcr.io/nyellenpivettanielsen-dot/ernestonet:"] != 0) do={
    :error "A imagem alvo deve ser a imagem oficial ErnestoNet no GHCR."
}

:local status [/container get $cid status]
:if ($status = "running") do={
    /container stop $cid
    :delay 5s
    :set status [/container get $cid status]
}
:if ($status != "stopped") do={
    :error ("Container nao esta parado; status atual: " . $status . ". Nenhuma atualizacao iniciada.")
}

:put ("Atualizando imagem remota: " . $expectedImage)
/container set $cid remote-image=$expectedImage
/container update $cid

# /container update pode demorar durante download/extracao. Se ainda estiver processando,
# aguarde ate status=stopped e execute routeros/19-start-local-container-template.rsc.
:delay 5s
:set status [/container get $cid status]
:if ($status = "stopped") do={
    /container start $cid
} else={
    :if ($status != "running") do={
        :error ("Imagem ainda nao esta pronta. Status: " . $status . ". Aguarde e confira /container print detail antes de iniciar.")
    }
}
:delay 5s
/container print detail where name=$containerName
:put "Confirme status=running e teste /healthz e o painel antes de aceitar novos pagamentos."
