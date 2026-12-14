# Cria/atualiza o perfil de usuários do plano.
# NÃO cria usuários, NÃO habilita servidor Hotspot nem altera firewall.
# Faça backup: /export file=before-hotspot-pix
# Sem rate-limit = sem limite de banda imposto por este perfil.

:local profileName "plano-30d"

:if ([:len [/ip hotspot user profile find where name=$profileName]] = 0) do={
    /ip hotspot user profile add name=$profileName shared-users=3 session-timeout=0s add-mac-cookie=yes mac-cookie-timeout=30d comment="Hotspot Pix - 3 sessoes - MAC-cookie persistente 30d"
    :put ("Perfil " . $profileName . " criado.")
} else={
    /ip hotspot user profile set [/ip hotspot user profile find where name=$profileName] shared-users=3 session-timeout=0s rate-limit="" add-mac-cookie=yes mac-cookie-timeout=30d comment="Hotspot Pix - 3 sessoes - MAC-cookie persistente 30d"
    :put ("Perfil " . $profileName . " atualizado.")
}

:put "ATENCAO: session-timeout=0s nao aplica limite por sessao, nao e validade absoluta desde o pagamento."
:put "NAO use session-timeout ou limit-uptime como substituto do vencimento absoluto mantido pelo servico."
:put "MAC-cookie habilitado: após o primeiro login válido, o mesmo aparelho reconecta sem digitar telefone/senha por até 30 dias."
:put "O serviço local revoga a sessão/cookie quando o plano vence, a conta é bloqueada ou o aparelho é removido."
:put "Perfil pronto. O provisionamento Pix do projeto ainda depende da instalação e homologação do serviço local."
