# ErnestoNet — auditoria somente leitura para RouterOS 7.20.x
# NAO altera configuracao, cria usuarios ou habilita servicos.
# Remova dados sensiveis da saida antes de compartilhar.

:put "ERNESTONET - AUDITORIA NATIVA ROUTEROS"
/system clock print
/system resource print
/system routerboard print
/system package print detail
/system license print detail
/ip service print detail where name="www"
/ip service print detail where name="www-ssl"
/ip service webserver print detail
/interface wireguard print detail
/interface wireguard peers print detail
/interface list print detail
/ip hotspot print detail
/ip hotspot profile print detail
/ip hotspot user profile print detail
/ip service print detail where disabled=no
/certificate print detail
/system script print detail where name~"ernesto"
/system scheduler print detail where name~"ernesto"
:put "FIM. Nenhuma configuracao foi modificada."
:put "Nao publique a saida integral: pode conter IPs, nomes e topologia."
