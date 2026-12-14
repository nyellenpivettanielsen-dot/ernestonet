# ErnestoNet — prova nao destrutiva de primitivas RouterOS 7.20.x
# JSON e HTTPS outbound com TLS validado. Nao altera configuracao,
# nao cria arquivos, usuarios ou servicos, e nao envia credenciais.
# PASS nao prova endpoints HTTP inbound, persistencia transacional ou pagamentos.

:put "ERNESTONET - PROVA DE PRIMITIVAS ROUTEROS"
:put ("Versao instalada: " . [/system resource get version])
:local sample {"schema"="ernestonet-probe-v1";"amount_cents"=1500;"enabled"=true}
:local encoded ""
:local decoded
:onerror jsonError in={
    :set encoded [:serialize to=json value=$sample options=json.no-string-conversion]
    :set decoded [:deserialize from=json value=$encoded options=json.no-string-conversion]
} do={
    :put ("JSON FAIL: " . $jsonError)
    :error "Falha na prova JSON."
}
:if (($decoded->"schema") != "ernestonet-probe-v1") do={ :error "JSON FAIL: schema divergente." }
:if (($decoded->"amount_cents") != 1500) do={ :error "JSON FAIL: amount_cents divergente." }
:if (($decoded->"enabled") != true) do={ :error "JSON FAIL: boolean divergente." }
:put "JSON serialize/deserialize: PASS"
:local response
:local fetchOK true
:onerror fetchError in={
    :set response [/tool fetch url="https://api.github.com/zen" output=user check-certificate=yes as-value]
} do={
    :set fetchOK false
    :put ("HTTPS outbound FAIL: " . $fetchError)
}
:if ($fetchOK = false) do={ :error "Falha HTTPS; confira DNS, rota, horario/NTP e CA." }
:if (($response->"code") != 200) do={ :error ("HTTP status inesperado: " . ($response->"code")) }
:if ([:len ($response->"data")] = 0) do={ :error "Resposta HTTPS vazia." }
:put "HTTPS outbound com check-certificate=yes: PASS"
:put "IMPORTANTE: isto NAO cria API HTTP customizada nem libera cadastro/pagamento."
