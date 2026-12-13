# ErnestoNet - diagnostico HotSpot inspirado nas rotinas de observabilidade do Pikro
# Somente leitura: nao cria, remove, habilita ou desabilita usuarios/regras.
# Compatibilidade pretendida: RouterOS v7. Execute no terminal ou importe este arquivo.
:put "===== ERNESTONET / HOTSPOT DIAGNOSTICS ====="
:put "--- Relogio e versao ---"
/system clock print
/system resource print
:put "--- Interfaces e estado ---"
/interface print terse
:put "--- HotSpot servers e profiles ---"
/ip hotspot print detail
/ip hotspot profile print detail
/ip hotspot user profile print detail
:put "--- Sessoes ativas ---"
/ip hotspot active print detail
:put "--- Hosts conhecidos pelo HotSpot ---"
/ip hotspot host print detail
:put "--- DHCP leases ---"
/ip dhcp-server lease print detail
:put "--- Ultimos eventos HotSpot ---"
/log print where topics~"hotspot"
:put "--- Agendadores relacionados ao ErnestoNet/Pikro ---"
/system scheduler print detail where name~"ernestonet|pikro|cleanup"
:put "--- Fim do diagnostico (nenhuma alteracao aplicada) ---"
