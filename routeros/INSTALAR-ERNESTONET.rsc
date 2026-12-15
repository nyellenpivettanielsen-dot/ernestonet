# ErnestoNet - ORQUESTRADOR DE INSTALACAO
# Fase atual: preflight, checkpoint e classificacao segura do equipamento.
# Este arquivo NAO aplica rede, Hotspot, Container, certificados ou VPN.
# A proxima fase so deve ser habilitada apos testes reais de sintaxe/execucao
# no E50UG e validacao de backup/rollback.
#
# Executado automaticamente pelo BOOTSTRAP-ONLINE.rsc apos o download.
# Tambem pode ser executado manualmente pelo WinBox:
# /import file-name=usb1-part1/ernestonet-installer-01d891f/routeros/INSTALAR-ERNESTONET.rsc

:local base "usb1-part1/ernestonet-installer-01d891f"
:local marker ($base . "/.ernestonet-bootstrap-owned")
:local statePath ($base . "/INSTALL-STATE.txt")

:put "============================================================"
:put " ERNESTONET - ORQUESTRADOR"
:put " FASE 1 - PREFLIGHT E CHECKPOINT"
:put " Esta fase nao altera a configuracao do roteador."
:put "============================================================"

:if ([:len [/file find where name=$marker]] = 0) do={
    :error "Pasta de staging nao validada. Execute primeiro o bootstrap oficial."
}
:local model [/system routerboard get model]
:local rosVersion [/system resource get version]
:local architecture [/system resource get architecture-name]
:local boardName [/system routerboard get board-name]
:local isTarget true
:if ($model != "E50UG") do={ :set isTarget false }
:if ([:pick $rosVersion 0 2] != "7.") do={ :set isTarget false }

:local ipCount [:len [/ip address find]]
:local bridgeCount [:len [/interface bridge find]]
:local dhcpServerCount [:len [/ip dhcp-server find]]
:local filterCount [:len [/ip firewall filter find]]
:local natCount [:len [/ip firewall nat find]]
:local dhcpClientCount [:len [/ip dhcp-client find]]
:local hotspotCount [:len [/ip hotspot find]]
:local containerCount 0
:do { :set containerCount [:len [/container find]] } on-error={ :set containerCount -1 }

:local diskState "USB usb1-part1 ausente"
:local diskIds [/disk find where mount-point="usb1-part1"]
:if ([:len $diskIds] > 0) do={
    :local diskId [:pick $diskIds 0]
    :local fs [/disk get $diskId fs]
    :local freeBytes [/disk get $diskId free]
    :set diskState ("filesystem=" . $fs . "; free-bytes=" . $freeBytes)
}

:local networkClass "EXISTING_CONFIG_REQUIRES_REVIEW"
:if ($ipCount = 0 && $bridgeCount = 0 && $dhcpServerCount = 0 && $dhcpClientCount = 0 && $filterCount = 0 && $natCount = 0 && $hotspotCount = 0 && $containerCount = 0) do={
    :set networkClass "CLEAN_BASE_CANDIDATE"
}

:local result "PREFLIGHT_REVIEW_REQUIRED"
:if (!$isTarget) do={ :set result "BLOCKED_UNSUPPORTED_TARGET" }
:if ([:len $diskIds] = 0) do={ :set result "BLOCKED_USB_MISSING" }
:if ($result = "PREFLIGHT_REVIEW_REQUIRED" && $networkClass = "CLEAN_BASE_CANDIDATE") do={
    :set result "PREFLIGHT_CLEAN_BASE_CANDIDATE"
}

:local report ("result=" . $result . "\r\nmodel=" . $model . "\r\nboard=" . $boardName . "\r\nrouteros=" . $rosVersion . "\r\narchitecture=" . $architecture . "\r\nnetwork=" . $networkClass . "\r\nip-addresses=" . $ipCount . "\r\nbridges=" . $bridgeCount . "\r\ndhcp-servers=" . $dhcpServerCount . "\r\ndhcp-clients=" . $dhcpClientCount . "\r\nfirewall-filter-rules=" . $filterCount . "\r\nfirewall-nat-rules=" . $natCount . "\r\nhotspot-servers=" . $hotspotCount . "\r\ncontainers=" . $containerCount . "\r\n" . $diskState)
:local stateIds [/file find where name=$statePath]
:if ([:len $stateIds] = 0) do={
    /file add name=$statePath type=file
    :set stateIds [/file find where name=$statePath]
}
:if ([:len $stateIds] > 0) do={ /file set [:pick $stateIds 0] contents=$report }

:put ("Resultado: " . $result)
:put ("Modelo: " . $model . " | RouterOS: " . $rosVersion . " | arquitetura: " . $architecture)
:put ("Rede: " . $networkClass)
:put ("IPs=" . $ipCount . " bridges=" . $bridgeCount . " DHCP servers=" . $dhcpServerCount . " DHCP clients=" . $dhcpClientCount)
:put ("Firewall filter=" . $filterCount . " NAT=" . $natCount . " Hotspot=" . $hotspotCount . " Containers=" . $containerCount)
:put ("Armazenamento: " . $diskState)
:put ("Checkpoint salvo em: " . $statePath)
:put "============================================================"
:put "IMPORTANTE: esta versao ainda nao aplica configuracoes."
:put "Se a rede existente foi detectada, nao execute o modulo de rede limpa."
:put "Nao formate o USB, nao resete o roteador e nao habilite pagamentos reais."
:put "Envie o resultado do preflight para liberar a proxima fase com seguranca."
:put "============================================================"
