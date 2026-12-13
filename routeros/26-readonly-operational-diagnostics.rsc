# ErnestoNet — diagnostico operacional somente leitura.
# Compatibilidade pretendida: RouterOS 7.20.8.
# Nao executa add/remove/set/enable/disable, nao cria arquivos e nao altera configuracao.
# A saida pode conter IPs, MACs, nomes de clientes e topologia. Nao publique sem redacao.

:put "============================================================"
:put "ERNESTONET - DIAGNOSTICO SOMENTE LEITURA"
:put ("Data/hora: " . [/system clock get date] . " " . [/system clock get time])
:put ("RouterOS: " . [/system resource get version])
:put ("Board: " . [/system resource get board-name])
:put ("Arquitetura: " . [/system resource get architecture-name])
:put ("RAM livre: " . [/system resource get free-memory])
:put ("Espaco NAND/armazenamento: " . [/system resource get free-hdd-space])

:put "--- Discos e mounts ---"
/disk print detail
:put "--- Containers existentes (nao iniciar/parar) ---"
/container print detail
/container mounts print detail
:put "--- Interfaces, enderecos e rota padrao ---"
/interface print terse
/ip address print
/ip route print where dst-address=0.0.0.0/0
:put "--- Servicos administrativos ativos ---"
/ip service print detail where disabled=no
:put "--- HotSpot e perfis ---"
/ip hotspot print detail
/ip hotspot profile print detail
/ip hotspot user profile print detail
:put "--- Sessoes e hosts HotSpot ---"
/ip hotspot active print detail
/ip hotspot host print detail
:put "--- Leases DHCP ---"
/ip dhcp-server lease print detail
:put "--- WireGuard ---"
/interface wireguard print detail
/interface wireguard peers print detail
:put "--- Regras de firewall relevantes ---"
/ip firewall filter print detail
/ip firewall nat print detail
:put "--- DNS e IP Cloud ---"
/ip dns print
/ip dns static print
/ip cloud print
:put "============================================================"
:put "Fim. Nenhuma configuracao foi modificada."
:put "Antes de compartilhar a saida, mascare IPs publicos, MACs, nomes e dados de clientes."
