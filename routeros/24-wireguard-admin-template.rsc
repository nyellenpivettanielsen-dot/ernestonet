# VPN ADMINISTRATIVA WireGuard — acesso remoto ao painel ErnestoNet.
# RouterOS 7.20.8. Modelo de um celular/peer; ajuste enderecos se houver conflito.
# NAO execute antes de confirmar WAN, LAN e firewall. Requer IP publico alcançavel
# ou encaminhamento UDP no modem upstream. CGNAT bloqueia conexao inbound direta.
# Gere o par de chaves no app WireGuard do celular; cole SOMENTE a chave publica abaixo.
# A chave privada do celular nunca deve entrar no MikroTik, GitHub ou chat.

:local wgName "wg-admin"
:local wanList "WAN"
:local listenPort 13231
:local serverAddress "10.77.77.1/24"
:local vpnSubnet "10.77.77.0/24"
:local peerPublicKey "COLE_A_CHAVE_PUBLICA_DO_CELULAR"
:local peerAllowedAddress "10.77.77.2/32"
:local lanAddress "192.168.88.1"
:local containerIP "172.31.255.2"
:local dnsName [/ip cloud get dns-name]

:if ([:len [/interface list find where name=$wanList]] = 0) do={ :error "Interface list WAN nao encontrada; revise a WAN." }
:if ([:len [/interface list member find where list=$wanList]] = 0) do={ :error "Interface list WAN sem membros; configure a WAN." }
:if ($peerPublicKey = "COLE_A_CHAVE_PUBLICA_DO_CELULAR") do={ :error "Cole a chave publica do celular. Nunca cole a chave privada." }
:if ([:len $peerPublicKey] < 40) do={ :error "Chave publica WireGuard parece invalida." }
:if ([:len $dnsName] = 0) do={ :error "IP Cloud dns-name vazio; configure IP Cloud antes." }
:if ([:len [/interface wireguard find where name=$wgName]] > 0) do={ :error "wg-admin ja existe; revise manualmente antes de repetir." }
:if ([:len [/ip address find where address~"10.77.77."]] > 0) do={ :error "Sub-rede VPN 10.77.77.0/24 ja esta em uso; escolha outra." }
:if ([:len [/ip firewall nat find where comment="ErnestoNet: local admin API"]] > 0) do={ :error "Regra de API administrativa ja existe; revise antes de repetir." }

# Interface e peer. RouterOS gera a chave privada/publica do servidor.
/interface wireguard add name=$wgName listen-port=$listenPort mtu=1420 comment="ErnestoNet admin VPN"
/ip address add address=$serverAddress interface=$wgName comment="ErnestoNet admin VPN gateway"
/interface wireguard peers add interface=$wgName public-key=$peerPublicKey allowed-address=$peerAllowedAddress comment="ErnestoNet admin phone"

# Permitir apenas o handshake WireGuard na WAN; o painel nunca e publicado diretamente.
/ip firewall filter add chain=input action=accept in-interface-list=$wanList protocol=udp dst-port=$listenPort place-before=0 comment="ErnestoNet: WireGuard handshake"
/ip firewall filter add chain=input action=accept in-interface=$wgName src-address=$vpnSubnet protocol=udp dst-port=53 place-before=0 comment="ErnestoNet: VPN DNS UDP"
/ip firewall filter add chain=input action=accept in-interface=$wgName src-address=$vpnSubnet protocol=tcp dst-port=53 place-before=0 comment="ErnestoNet: VPN DNS TCP"

# O hostname HTTPS do portal resolve para o IP LAN quando consultado pela VPN.
# Assim o cliente usa o hostname/certificado publico sem hairpin NAT.
:local dnsIds [/ip dns static find where name=$dnsName]
:if ([:len $dnsIds] = 0) do={
    /ip dns static add name=$dnsName address=$lanAddress ttl=1d comment="ErnestoNet: IP Cloud local DNS"
} else={
    :foreach dnsId in=$dnsIds do={ /ip dns static set $dnsId address=$lanAddress }
}

# O celular acessa somente a API local na porta 8443 pelo IP LAN/hostname.
# O dst-nat da API ja deve existir no template 08.
/ip firewall filter add chain=forward action=accept in-interface=$wgName src-address=$vpnSubnet dst-address=$containerIP protocol=tcp dst-port=8443 connection-nat-state=dstnat place-before=0 comment="ErnestoNet: VPN to local admin/customer API"

:put "WireGuard administrativo criado. Confira /interface wireguard print detail e copie a public-key do servidor."
:put "No celular: Address=10.77.77.2/32; DNS=192.168.88.1; Endpoint=<IP-PUBLICO-OU-DNS>:13231."
:put "Peer do celular: AllowedIPs=192.168.88.1/32; PersistentKeepalive=25."
:put "No template 18, ADMIN_ALLOWED_CIDRS deve incluir 10.77.77.0/24."
:put "Nao exponha TCP/8443, REST, WinBox, SSH ou API RouterOS na WAN."
