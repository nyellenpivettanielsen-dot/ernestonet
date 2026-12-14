# API local ErnestoNet para a topologia real do E50UG.
# LAN administrativa: 192.168.88.0/24. Clientes Hotspot: ether3 / 192.168.89.0/24.
# Container: 172.31.255.2/29. API 8443 nunca e publicada na WAN.
# Webhook InfinitePay permanece fechado por padrao.

:local wanList "WAN"
:local wgName "wg-admin"
:local dnsName [/ip cloud get dns-name]
:local lanAddress "192.168.88.1"
:local lanSubnet "192.168.88.0/24"
:local clientAddress "192.168.89.1"
:local clientSubnet "192.168.89.0/24"
:local containerGateway "172.31.255.1"
:local containerIP "172.31.255.2"
:local containerVeth "veth-pix"
:local vpnSubnet "10.77.77.0/24"

:if ([:len [/interface list find where name=$wanList]] = 0) do={ :error "Lista WAN ausente." }
:if ([:len [/interface veth find where name=$containerVeth]] = 0) do={ :error "veth-pix ausente; execute 08 primeiro." }
:if ([:len [/interface bridge find where name="br-pix"]] = 0) do={ :error "br-pix ausente; execute 08 primeiro." }
:if ([:len [/ip address find where address="172.31.255.1/29"]] = 0) do={ :error "Gateway do Container ausente." }
:if ([:len [/ip address find where address="172.31.255.2/29" and interface=$containerVeth]] = 0) do={ :error "IP da VETH ausente." }
:if ([:len [/ip address find where address=$clientAddress . "/24" and interface=ether3]] = 0) do={ :error "Gateway dos clientes 192.168.89.1/24 ausente." }
:if ([:len [/ip hotspot find where name="hotspot-pix" and interface=ether3 and disabled=no]] != 1) do={ :error "Hotspot existente na ether3 nao confirmado." }
:if ([:len $dnsName] = 0) do={ :error "IP Cloud dns-name vazio." }
:local cids [/container find where name="ernestonet"]
:if ([:len $cids] != 1) do={ :error "Container ernestonet nao encontrado." }
:local cid [:pick $cids 0]
:if ([/container get $cid status] != "running") do={ :error "Container precisa estar running." }
:if ([/container get $cid interface] != $containerVeth) do={ :error "Container nao esta associado a veth-pix." }

# O hostname publico do certificado resolve para o IP do roteador na rede Hotspot.
# Esse mesmo IP e roteavel a partir da LAN e da VPN.
 /ip dns set allow-remote-requests=yes
:if ([:len [/ip dns get servers]] = 0) do={ /ip dns set servers=1.1.1.1,1.0.0.1 }
:local dnsIDs [/ip dns static find where name=$dnsName]
:if ([:len $dnsIDs] = 0) do={
    /ip dns static add name=$dnsName address=$clientAddress ttl=1d comment="ErnestoNet local API and portal DNS"
} else={
    :foreach dnsID in=$dnsIDs do={ /ip dns static set $dnsID address=$clientAddress ttl=1d }
}

# DHCP clientes recebe o DNS do proprio MikroTik na interface ether3.
:local clientDhcp [/ip dhcp-server network find where address=$clientSubnet]
:if ([:len $clientDhcp] = 0) do={
    /ip dhcp-server network add address=$clientSubnet gateway=$clientAddress dns-server=$clientAddress comment="ErnestoNet Hotspot DNS"
} else={
    :foreach netID in=$clientDhcp do={ /ip dhcp-server network set $netID gateway=$clientAddress dns-server=$clientAddress }
}
# A LAN administrativa continua usando seu gateway/DNS atual; o DNS estatico acima atende o hostname.
:local lanDhcp [/ip dhcp-server network find where address=$lanSubnet]
:if ([:len $lanDhcp] = 0) do={
    /ip dhcp-server network add address=$lanSubnet gateway=$lanAddress dns-server=$lanAddress comment="ErnestoNet LAN DNS"
} else={
    :foreach netID in=$lanDhcp do={ /ip dhcp-server network set $netID gateway=$lanAddress dns-server=$lanAddress }
}

# API local: cliente acessa https://<dns-name>:8443, resolvido para 192.168.89.1.
:local apiNat [/ip firewall nat find where chain=dstnat and protocol=tcp and dst-port=8443 and dst-address=$clientAddress]
:if ([:len $apiNat] = 0) do={
    /ip firewall nat add chain=dstnat action=dst-nat dst-address=$clientAddress protocol=tcp dst-port=8443 to-addresses=$containerIP to-ports=8443 comment="ErnestoNet local API 8443"
} else={
    :local apiNatID [:pick $apiNat 0]
    :if ([/ip firewall nat get $apiNatID to-addresses] != $containerIP) do={ :error "Regra 8443 existente aponta para outro destino." }
}
:if ([:len [/ip firewall nat find where chain=dstnat and protocol=tcp and dst-port=8443 and in-interface-list=$wanList]] > 0) do={ :error "Regra WAN 8443 detectada; nao abrir API na internet." }

:if ([:len [/ip firewall filter find where chain=input and src-address=$containerIP and dst-address=$containerGateway and protocol=tcp and dst-port=443]] = 0) do={
    /ip firewall filter add chain=input action=accept src-address=$containerIP dst-address=$containerGateway protocol=tcp dst-port=443 place-before=0 comment="ErnestoNet REST HTTPS from Container"
}
:if ([:len [/ip firewall filter find where chain=forward and src-address=$lanSubnet and dst-address=$containerIP and protocol=tcp and dst-port=8443 and connection-nat-state=dstnat]] = 0) do={
    /ip firewall filter add chain=forward action=accept src-address=$lanSubnet dst-address=$containerIP protocol=tcp dst-port=8443 connection-nat-state=dstnat place-before=0 comment="ErnestoNet LAN to API"
}
:if ([:len [/ip firewall filter find where chain=forward and src-address=$clientSubnet and dst-address=$containerIP and protocol=tcp and dst-port=8443 and connection-nat-state=dstnat]] = 0) do={
    /ip firewall filter add chain=forward action=accept src-address=$clientSubnet dst-address=$containerIP protocol=tcp dst-port=8443 connection-nat-state=dstnat place-before=0 comment="ErnestoNet Hotspot clients to API"
}
:if ([:len [/ip hotspot walled-garden ip find where dst-address=$clientAddress and protocol=tcp and dst-port=8443]] = 0) do={
    /ip hotspot walled-garden ip add action=accept dst-address=$clientAddress protocol=tcp dst-port=8443 comment="ErnestoNet API before login"
}

# VPN administrativa: libera somente o encaminhamento para API do Container.
:if ([:len [/interface wireguard find where name=$wgName]] > 0) do={
    :if ([:len [/ip firewall filter find where chain=forward and in-interface=$wgName and src-address=$vpnSubnet and dst-address=$containerIP and protocol=tcp and dst-port=8443 and connection-nat-state=dstnat]] = 0) do={
        /ip firewall filter add chain=forward action=accept in-interface=$wgName src-address=$vpnSubnet dst-address=$containerIP protocol=tcp dst-port=8443 connection-nat-state=dstnat place-before=0 comment="ErnestoNet WireGuard to API"
    }
} else={
    :put "wg-admin ainda nao existe; acesso remoto continua pendente."
}
:put "DNS, DHCP, API local 8443, REST interno e Walled Garden configurados."
:put "Nenhuma regra WAN 8443/8444 foi criada. InfinitePay webhook segue fechado."
