# ErnestoNet — prova nao destrutiva de primitivas RouterOS 7.20.x
# Verifica serializacao/desserializacao JSON e HTTPS outbound com TLS validado.
# NAO altera configuracao, NAO cria arquivos, NAO cria usuarios e NAO usa credenciais.
# Faz um GET publico pequeno para https://api.github.com/zen.
#
# Execucao:
# /import file-name=usb1-part1/ernestonet/routeros/31-native-primitives-probe.rsc
# Ajuste o caminho conforme onde o arquivo foi copiado.
#
# IMPORTANTE:
# PASS aqui prova somente essas primitivas. NAO prova endpoints HTTP inbound,
# persistencia transacional, criptografia de segredos, concorrencia ou pagamentos.

:put "============================================================"
:put "ERNESTONET - PROVA DE PRIMITIVAS ROUTEROS"
:put ("Versao instalada: " . [/system resource get version])
:put "============================================================"

# 1) JSON: dicionario -> JSON -> dicionario.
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

:if (($decoded->"schema") != "ernestonet-probe-v1") do={
    :error "JSON FAIL: campo schema divergente."
}
:if (($decoded->"amount_cents") != 1500) do={
    :error "JSON FAIL: amount_cents nao preservou o tipo/valor."
}
:if (($decoded->"enabled") != true) do={
    :error "JSON FAIL: campo booleano nao preservado."
}
:put "JSON serialize/deserialize: PASS"
:put ("JSON de teste: " . $encoded)

# 2) HTTPS outbound: GET publico, sem enviar dados ou credenciais.
:local response
:local fetchOK true
:onerror fetchError in={
    :set response [/tool fetch url="https://api.github.com/zen" output=user check-certificate=yes as-value]
} do={
    :set fetchOK false
    :put ("HTTPS outbound FAIL: " . $fetchError)
}

:if ($fetchOK = false) do={
    :error "Falha na prova HTTPS outbound; confira DNS, rota, horario/NTP e CA."
}
:if (($response->"code") != 200) do={
    :error ("HTTPS outbound FAIL: HTTP status " . ($response->"code"))
}
:if ([:len ($response->"data")] = 0) do={
    :error "HTTPS outbound FAIL: resposta vazia."
}
:put "HTTPS outbound com check-certificate=yes: PASS"
:put ("HTTP status: " . ($response->"code"))
:put ("Resposta curta: " . ($response->"data"))

:put "============================================================"
:put "RESULTADO: primitivas JSON e HTTPS outbound aprovadas."
:put "Isto NAO cria API HTTP customizada nem libera cadastro/pagamento."
:put "============================================================"
