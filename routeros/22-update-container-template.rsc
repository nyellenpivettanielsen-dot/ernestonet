# Atualiza somente a imagem do servico ErnestoNet pelo GHCR.
# RouterOS 7.20.8: usa remote-image e /container update.
# Nao altera mounts, envlists, state.json, certificados ou configuracao Hotspot.
# Execute apenas depois da instalacao inicial via GHCR e de backup verificado.

:local containerName "hotspot-pix-service"
:local expectedImage "ghcr.io/nyellenpivettanielsen-dot/ernestonet:stable"

:local ids [/container find where name=$containerName]
:if ([:len $ids] = 0) do={ :error "Container ErnestoNet nao encontrado." }
:local cid [:pick $ids 0]
:local configuredImage [/container get $cid remote-image]

:if ($configuredImage = "") do={
    :error "Este Container foi criado por TAR local e nao possui remote-image. E necessaria migracao controlada para GHCR antes de usar o atualizador."
}
:if ($configuredImage != $expectedImage) do={
    :error ("Imagem configurada diferente da esperada: " . $configuredImage . ". Revise o script antes de atualizar.")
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
/container update $cid

:local completed false
:for i from=1 to=90 do={
    :delay 2s
    :set status [/container get $cid status]
    :if ($status = "stopped") do={
        :set completed true
        :break
    }
    :if ($status = "failed") do={
        :error "Falha ao baixar/extrair a imagem. Consulte /log/print e /container/print detail."
    }
}
:if (!$completed) do={
    :error ("Tempo limite aguardando importacao. Status: " . $status . ". Nao remova dados nem mounts.")
}

/container start $cid
:delay 5s
/container print detail where name=$containerName
:put "Atualizacao solicitada. Confirme status=running e teste /healthz e o painel antes de aceitar novos pagamentos."
