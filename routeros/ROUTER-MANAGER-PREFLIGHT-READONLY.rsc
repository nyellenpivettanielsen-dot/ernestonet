# ErnestoNet Router Manager — diagnóstico seguro
# Este arquivo SOMENTE consulta e imprime estado. Não altera configurações,
# não cria arquivos, não reinicia serviços e não habilita Container.

:put "===== ERNESTONET / PREFLIGHT READ-ONLY ====="
:put "===== SYSTEM RESOURCE ====="
/system/resource/print
:put "===== ROUTERBOARD ====="
/system/routerboard/print
:put "===== DEVICE MODE ====="
/system/device-mode/print
:put "===== PACKAGES ====="
/system/package/print
:put "===== DISKS ====="
/disk/print detail
:put "===== INTERFACES ====="
/interface/print detail
:put "===== BRIDGES ====="
/interface/bridge/print detail
:put "===== IP ADDRESSES ====="
/ip/address/print detail
:put "===== ROUTES ====="
/ip/route/print detail
:put "===== DHCP CLIENT ====="
/ip/dhcp-client/print detail
:put "===== DHCP SERVER ====="
/ip/dhcp-server/print detail
:put "===== IP SERVICES ====="
/ip/service/print detail
:put "===== FIREWALL FILTER SUMMARY ====="
/ip/firewall/filter/print without-paging
:put "===== FIREWALL NAT SUMMARY ====="
/ip/firewall/nat/print without-paging
:put "===== CONTAINER STATUS (IF AVAILABLE) ====="
:do { /container/print detail } on-error={ :put "Container menu indisponivel ou pacote ausente." }
:put "===== PREFLIGHT COMPLETE — NO CHANGES MADE ====="
