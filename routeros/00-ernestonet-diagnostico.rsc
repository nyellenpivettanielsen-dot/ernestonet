# ErnestoNet - DIAGNOSTICO INICIAL (SOMENTE LEITURA)
# Compatível como coleta inicial no RouterOS v7.
# NAO configura WAN/LAN, DHCP, firewall, Hotspot, Container ou armazenamento.
# Antes de compartilhar a saída, oculte MACs, números de série, IP público e clientes.

:put "=============================================="
:put " ERNESTONET - DIAGNOSTICO SEGURO"
:put " NENHUMA CONFIGURACAO SERA ALTERADA"
:put "=============================================="

:put "--- MODELO / ROUTEROS / CPU / MEMORIA ---"
/system resource print
/system routerboard print
/system package print
/system device-mode print

:put "--- PORTAS / BRIDGES / WAN ---"
/interface ethernet print
/interface list print
/interface list member print
/interface bridge print
/interface bridge port print
/ip dhcp-client print detail
/ip address print detail
/ip route print detail

:put "--- DHCP / DNS ---"
/ip dhcp-server print detail
/ip pool print
/ip dhcp-server network print
/ip dns print

:put "--- FIREWALL E SERVICOS ---"
/ip firewall filter print detail
/ip firewall nat print detail
/ip service print detail

:put "--- HOTSPOT EXISTENTE ---"
/ip hotspot print detail
/ip hotspot profile print detail
/ip hotspot user profile print detail
:put ("Usuarios Hotspot cadastrados: " . [/ip hotspot user print count-only])
/ip hotspot active print detail

:put "--- DISCOS / ARQUIVOS / CONTAINERS ---"
/disk print detail
/file print detail
:do { /container print detail } on-error={ :put "Container indisponivel ou pacote nao instalado" }

:put "--- DATA / HORA / NTP ---"
/system clock print
/system ntp client print

:put "=============================================="
:put " FIM DO DIAGNOSTICO - NENHUMA ALTERACAO FEITA"
:put " Envie a saida com dados sensiveis ocultados."
:put "=============================================="
