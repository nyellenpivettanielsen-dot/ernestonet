# VPN administrativa WireGuard — um peer (celular).
# O IP WAN do E50UG é privado atrás de NAT. É necessário encaminhar UDP/13231
# no modem upstream para 192.168.1.178; sob CGNAT, use endpoint VPN público externo.
# Cole somente a chave PÚBLICA do celular. Nunca cole a chave privada.

:local wgName "wg-admin"
:local wanList "WAN"
:local listenPort 13231
:local serverAddress "10.77.77.1/24"
:local vpnSubnet "10.77.77.0/24"
:local peerPublicKey "COLE_A_CHAVE_PUBLICA_DO_CELULAR"
:local peerAllowedAddress "10.77.77.2/32"
:local lanAddress "192.168.88.1"
:local dnsName [/ip cloud get dns-name]

:if ([:len [/interface list find where name=$wanList]] = 0) do={ :error "Interface list WAN não encontrada." }
:if ([:len [/interface list member find where list=$wanList]] = 0) do={ :error "Interface list WAN sem membros." }
:if ($peerPublicKey = "COLE_A_CHAVE_PUBLICA_DO_CELULAR" || [:len $peerPublicKey] < 40) do={ :error "Cole a chave pública do celular no campo peerPublicKey." }
:if ([:len $dnsName] = 0) do={ :error "IP Cloud dns-name vazio." }
:if ([:len [/interface wireguard find where name=$wgName]] > 0) do={ :error "wg-admin já existe; não duplique. Revise a configuração existente." }
:if ([:len [/ip address find where address~"10.77.77."]] > 0) do={ :error "Sub-rede 10.77.77.0/24 já está em uso." }

/interface wireguard add name=$wgName listen-port=$listenPort mtu=1420 comment="ErnestoNet admin VPN"
/ip address add address=$serverAddress interface=$wgName comment="ErnestoNet admin VPN gateway"
/interface wireguard peers add interface=$wgName public-key=$peerPublicKey allowed-address=$peerAllowedAddress comment="ErnestoNet admin phone"
/ip firewall filter add chain=input action=accept in-interface-list=$wanList protocol=udp dst-port=$listenPort place-before=0 comment="ErnestoNet: WireGuard handshake"
/ip firewall filter add chain=input action=accept in-interface=$wgName src-address=$vpnSubnet protocol=udp dst-port=53 place-before=0 comment="ErnestoNet: VPN DNS UDP"
/ip firewall filter add chain=input action=accept in-interface=$wgName src-address=$vpnSubnet protocol=tcp dst-port=53 place-before=0 comment="ErnestoNet: VPN DNS TCP"

# Hostname do certificado resolve para o IP LAN pelo DNS do próprio MikroTik.
:local dnsIDs [/ip dns static find where name=$dnsName]
:if ([:len $dnsIDs] = 0) do={
    /ip dns static add name=$dnsName address=$lanAddress ttl=1d comment="ErnestoNet: IP Cloud local DNS"
} else={
    :foreach dnsID in=$dnsIDs do={ /ip dns static set $dnsID address=$lanAddress ttl=1d }
}
:put "WireGuard criado. Copie a public-key do servidor para o app do celular."
:put "Cliente: Address=10.77.77.2/32; DNS=192.168.88.1; Endpoint=<IP-PUBLICO>:13231."
:put "Peer do celular: AllowedIPs=192.168.88.1/32; PersistentKeepalive=25."
:put "ADMIN_ALLOWED_CIDRS no template 18 deve conter 10.77.77.0/24."
