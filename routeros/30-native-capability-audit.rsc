# ErnestoNet — auditoria somente leitura para RouterOS 7.20.x
# Este arquivo NAO altera configuracao, nao cria usuarios e nao habilita servicos.
# Execute no terminal: /import file-name=routeros/30-native-capability-audit.rsc
# Guarde a saida para a etapa de homologacao. Remova dados sensiveis antes de compartilhar.

:put "============================================================"
:put "ERNESTONET - AUDITORIA NATIVA ROUTEROS"
:put "============================================================"
:put "1) IDENTIFICACAO DO EQUIPAMENTO E SISTEMA"
:put ("Data: " . [/system clock get date] . " " . [/system clock get time])
:put ("Versao: " . [/system resource get version])
:put ("Board: " . [/system resource get board-name])
:put ("Arquitetura: " . [/system resource get architecture-name])
:put ("CPU: " . [/system resource get cpu])
:put ("RAM total: " . [/system resource get total-memory])
:put ("RAM livre: " . [/system resource get free-memory])
:put ("Armazenamento livre: " . [/system resource get free-hdd-space])
:put ""
:put "2) PACOTES INSTALADOS E LICENCA (somente leitura)"
/system package print detail
/system license print detail
:put ""
:put "3) SERVICOS WEB E API REST (somente leitura)"
/ip service print detail where name="www"
/ip service print detail where name="www-ssl"
/ip service webserver print detail
:put ""
:put "4) VPN E INTERFACES"
/interface wireguard print detail
/interface wireguard peers print detail
/interface list print detail
:put ""
:put "5) HOTSPOT E PERFIS"
/ip hotspot print detail
/ip hotspot profile print detail
/ip hotspot user profile print detail
:put ""
:put "6) SERVICOS ADMINISTRATIVOS EXPOSTOS"
/ip service print detail where disabled=no
:put ""
:put "7) CERTIFICADOS (nao exporta chaves privadas)"
/certificate print detail
:put ""
:put "8) SCRIPTS E AGENDADORES ERNESTONET"
/system script print detail where name~"ernesto"
/system scheduler print detail where name~"ernesto"
:put ""
:put "============================================================"
:put "FIM DA AUDITORIA. Nenhuma configuracao foi modificada."
:put "Nao publique a saida integral: ela pode conter IPs, nomes e topologia."
:put "============================================================"
