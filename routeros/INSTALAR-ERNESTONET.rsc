# ErnestoNet - INSTALADOR DE ENTRADA (FASE 1: DIAGNOSTICO SEGURO)
# Envie SOMENTE este arquivo pelo WinBox > Files e execute:
# /import file-name=INSTALAR-ERNESTONET.rsc
#
# Esta primeira fase e intencionalmente somente leitura.
# Nao altera WAN/LAN, DHCP, firewall, Hotspot, Container, certificados,
# usuarios, discos ou arquivos. Nao formata nem reinicia o roteador.
# A instalacao automatica completa so pode prosseguir apos analisar esta saida.

:put "============================================================"
:put " ERNESTONET - INSTALADOR ASSISTIDO"
:put " FASE 1/4 - DIAGNOSTICO (SOMENTE LEITURA)"
:put " Nenhuma configuracao sera modificada nesta fase."
:put "============================================================"

:put " "
:put " [1] HARDWARE / ROUTEROS / RECURSOS"
:do { /system identity print } on-error={ :put "Identity indisponivel" }
/system resource print
/system routerboard print
/system package print
/system device-mode print

:put " "
:put " [2] REDE EXISTENTE - NAO SERA ALTERADA"
/interface ethernet print
/interface list print
/interface list member print
/interface bridge print detail
/interface bridge port print detail
/interface veth print detail
/ip dhcp-client print detail
/ip address print detail
/ip route print detail
/ip dhcp-server print detail
/ip pool print
/ip dhcp-server network print
/ip dns print

:put " "
:put " [3] FIREWALL / SERVICOS - NAO SERAO ALTERADOS"
/ip firewall filter print detail
/ip firewall nat print detail
/ip service print detail

:put " "
:put " [4] HOTSPOT EXISTENTE - NAO SERA ALTERADO"
/ip hotspot print detail
/ip hotspot profile print detail
/ip hotspot user profile print detail
:put ("Quantidade de usuarios Hotspot: " . [/ip hotspot user print count-only])
/ip hotspot active print detail

:put " "
:put " [5] ARMAZENAMENTO / CONTAINER - NAO SERAO ALTERADOS"
/disk print detail
/file print detail
:do { /container print detail } on-error={ :put "Container nao instalado ou indisponivel" }

:put " "
:put " [6] RELOGIO / NTP"
/system clock print
/system ntp client print

:put " "
:put "============================================================"
:put " FASE 1 CONCLUIDA - NENHUMA ALTERACAO FOI FEITA."
:put " Salve a saida completa e envie para analise."
:put " O instalador so deve avancar apos validar WAN, LAN,"
:put " armazenamento, RouterOS, Device Mode e backup."
:put " Oculte MACs, serial, IP publico e dados de clientes."
:put "============================================================"
