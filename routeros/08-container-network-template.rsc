# Rede privada do Container ErnestoNet para o E50UG.
# Topologia confirmada: WAN ether1; LAN bridge 192.168.88.1/24;
# clientes Hotspot ether3 / 192.168.89.1/24; Container 172.31.255.2/29.
# Nao abre webhook nem API na WAN. Executar somente se br-pix/veth-pix estiverem ausentes.

:local wanList "WAN"
:local clientAddress "192.168.89.1"
:local clientSubnet "192.168.89.0/24"
:local pixNet "172.31.255.0/29"
:local routerPixIP "172.31.255.1/29"
:local containerPixIP "172.31.255.2/29"
:local containerIP "172.31.255.2"
:local bridgeName "br-pix"
:local vethName "veth-pix"

:if ([:len [/interface list find where name=$wanList]] = 0) do={ :error "Interface list WAN ausente." }
:if ([:len [/interface list member find where list=$wanList and interface=ether1]] = 0) do={ :error "ether1 nao esta na lista WAN." }
:if ([:len [/ip address find where address="192.168.88.1/24" and interface=bridge]] = 0) do={ :error "LAN bridge 192.168.88.1/24 nao encontrada." }
:if ([:len [/ip address find where address="192.168.89.1/24" and interface=ether3]] = 0) do={ :error "Rede de clientes 192.168.89.1/24 na ether3 nao encontrada." }
:if ([:len [/ip hotspot find where name="hotspot-pix" and interface=ether3 and disabled=no]] != 1) do={ :error "Hotspot hotspot-pix ativo na ether3 nao confirmado." }
:if ([:len [/ip address find where address~"172.31.255."]] > 0) do={ :error "Endereco 172.31.255.x ja existe; nao duplicar rede." }
:if ([:len [/ip route find where dst-address=$pixNet]] > 0) do={ :error "Rota 172.31.255.0/29 ja existe." }
:if ([:len [/interface bridge find where name=$bridgeName]] > 0) do={ :error "br-pix ja existe; interrompido para evitar duplicacao." }
:if ([:len [/interface veth find where name=$vethName]] > 0) do={ :error "veth-pix ja existe; interrompido para evitar duplicacao." }

/interface bridge add name=$bridgeName protocol-mode=none comment="ErnestoNet private container network"
/interface veth add name=$vethName address=$containerPixIP gateway=172.31.255.1
/interface bridge port add bridge=$bridgeName interface=$vethName
/ip address add address=$routerPixIP interface=$bridgeName comment="ErnestoNet container gateway"

# REST HTTPS do Container para o RouterOS.
 /ip firewall filter add chain=input action=accept src-address=$containerIP dst-address=172.31.255.1 protocol=tcp dst-port=443 place-before=0 comment="ErnestoNet REST from container"

# Saida do Container para provedores de pagamento.
 /ip firewall nat add chain=srcnat action=masquerade src-address=$pixNet out-interface-list=$wanList comment="ErnestoNet container outbound NAT"

# API HTTPS do portal: hostname IP Cloud resolve localmente para 192.168.89.1.
# O script 25 adiciona DNS/DHCP e verifica este encaminhamento.
 /ip firewall nat add chain=dstnat action=dst-nat dst-address=$clientAddress protocol=tcp dst-port=8443 to-addresses=$containerIP to-ports=8443 comment="ErnestoNet local API for Hotspot"
 /ip firewall filter add chain=forward action=accept src-address=$clientSubnet dst-address=$containerIP protocol=tcp dst-port=8443 connection-nat-state=dstnat place-before=0 comment="ErnestoNet Hotspot clients to API"
 /ip firewall filter add chain=forward action=accept src-address=192.168.88.0/24 dst-address=$containerIP protocol=tcp dst-port=8443 connection-nat-state=dstnat place-before=0 comment="ErnestoNet LAN to API"

/ip hotspot walled-garden ip add action=accept dst-address=$clientAddress protocol=tcp dst-port=8443 comment="ErnestoNet local API before login"

:put "Rede privada br-pix/veth-pix criada; API encaminhada pelo IP da rede Hotspot 192.168.89.1."
:put "Nenhuma porta de administracao ou webhook foi aberta na WAN."
:put "Ainda faltam certificados, Container, DNS/DHCP e validacao de conectividade."
