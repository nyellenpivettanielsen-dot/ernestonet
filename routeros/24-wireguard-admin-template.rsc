# ErnestoNet — WireGuard para administracao remota
# RouterOS 7.20.x. Este template NAO cria backend, container, NAT ou DNS.
# Requisitos antes de executar:
# 1) Confirmar WAN e firewall atuais; backup/export manual antes de qualquer mudanca.
# 2) Ter IP publico/port-forward UDP 13231. CGNAT pode impedir conexao de entrada.
# 3) Gerar o par de chaves no celular e inserir SOMENTE a chave PUBLICA abaixo.
# 4) Escolher uma sub-rede VPN sem conflito com LAN, outras VPNs ou redes remotas.
# 5) Este script altera firewall e cria interface/peer. Revise cada variavel.

:local wgName "wg-admin"
:local wanList "WAN"
:local listenPort 13231
:local serverAddress "10.77.77.1/24"
:local vpnSubnet "10.77.77.0/24"
:local peerPublicKey "COLE_A_CHAVE_PUBLICA_DO_CELULAR"
:local peerAllowedAddress "10.77.77.2/32"

:if ([:len [/interface list find where name=$wanList]] = 0) do={ :error "Interface list WAN nao encontrada; revise o nome." }
:if ([:len [/interface list member find where list=$wanList]] = 0) do={ :error "Interface list WAN sem membros." }
:if ($peerPublicKey = "COLE_A_CHAVE_PUBLICA_DO_CELULAR") do={ :error "Insira a chave publica do peer; nunca use a chave privada." }
:if ([:len $peerPublicKey] < 40) do={ :error "Chave publica parece invalida." }
:if ([:len [/interface wireguard find where name=$wgName]] > 0) do={ :error "A interface wg-admin ja existe; revise manualmente." }
:if ([:len [/ip address find where address~"10.77.77."]] > 0) do={ :error "A sub-rede 10.77.77.0/24 ja aparece em enderecos IP." }

/interface wireguard add name=$wgName listen-port=$listenPort mtu=1420 comment="ErnestoNet admin VPN"
/ip address add address=$serverAddress interface=$wgName comment="ErnestoNet admin VPN gateway"
/interface wireguard peers add interface=$wgName public-key=$peerPublicKey allowed-address=$peerAllowedAddress comment="ErnestoNet admin phone"

# Handshake UDP pela WAN. As regras VPN abaixo permitem apenas HTTPS/WebFig e WinBox
# para o proprio roteador; nao criam encaminhamento para LAN nem para Container.
/ip firewall filter add chain=input action=accept in-interface-list=$wanList protocol=udp dst-port=$listenPort place-before=0 comment="ErnestoNet: WireGuard handshake"
/ip firewall filter add chain=input action=accept in-interface=$wgName src-address=$vpnSubnet protocol=tcp dst-port=443,8291 place-before=0 comment="ErnestoNet: administracao HTTPS e WinBox pela VPN"

:put "WireGuard criado. Confira: /interface wireguard print detail"
:put "Copie a public-key do servidor para o app WireGuard do celular."
:put "Celular: Address=10.77.77.2/32; Endpoint=<IP-PUBLICO-OU-DNS>:13231"
:put "Peer no celular: PublicKey=<CHAVE_PUBLICA_DO_SERVIDOR>; AllowedIPs=10.77.77.1/32; PersistentKeepalive=25"
:put "Nao exponha www, www-ssl, REST, WinBox, SSH ou API diretamente na WAN."
:put "Para HTTPS, configure certificado valido no www-ssl; nao desative validacao TLS."
:put "Se houver firewall customizado, confirme a ordem das regras e teste acesso local antes de encerrar a sessao."
