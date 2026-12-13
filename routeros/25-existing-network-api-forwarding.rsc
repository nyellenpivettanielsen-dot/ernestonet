# Completa o encaminhamento da API para a rede Container EXISTENTE.
# Não cria bridge, VETH, endereço, rota ou NAT de saída. Não abre API 8443 na WAN.
# Configura DNS local para que clientes LAN/VPN usem o hostname do certificado.
# Webhook WAN 8444 fica fechado por padrão.

:local wanList "WAN"
:local wgName "wg-admin"
:local dnsName [/ip cloud get dns-name]
:local lanAddress "192.168.88.1"
:local lanSubnet "192.168.88.0/24"
:local containerGateway "172.31.255.1"
:local containerIP "172.31.255.2"
:local containerVeth "veth-pix"
:local vpnSubnet "10.77.77.0/24"
:local enableInfinitePayWebhook false

:if ([:len [/interface list find where name=$wanList]] = 0) do={ :error "Interface list WAN ausente." }
:if ([:len [/interface veth find where name=$containerVeth]] = 0) do={ :error "veth-pix ausente; não recrie a rede." }
:if ([:len [/interface bridge find where name="br-pix"]] = 0) do={ :error "br-pix ausente." }
:if ([:len [/ip address find where address="172.31.255.1/29"]] = 0) do={ :error "Gateway 172.31.255.1/29 ausente." }
:if ([:len [/ip address find where address="172.31.255.2/29" and interface=$containerVeth]] = 0) do={ :error "IP 172.31.255.2/29 ausente em veth-pix." }
:if ([:len [/ip address find where address="192.168.88.1/24"]] = 0) do={ :error "LAN 192.168.88.1/24 não encontrada." }
:if ([:len $dnsName] = 0) do={ :error "IP Cloud dns-name vazio." }
:local cids [/container find where name="ernestonet"]
:if ([:len $cids] != 1) do={ :error "Esperado exatamente um Container ernestonet." }
:local cid [:pick $cids 0]
:if ([/container get $cid status] != "running") do={ :error "Container ernestonet precisa estar running." }
:if ([/container get $cid interface] != $containerVeth) do={ :error "Container não está associado a veth-pix." }

# DNS do roteador: atende LAN/VPN; firewall padrão continua bloqueando consultas vindas da WAN.
/ip dns set allow-remote-requests=yes
:if ([:len [/ip dns get servers]] = 0) do={ /ip dns set servers=1.1.1.1,1.0.0.1 }
:local dnsIDs [/ip dns static find where name=$dnsName]
:if ([:len $dnsIDs] = 0) do={
    /ip dns static add name=$dnsName address=$lanAddress ttl=1d comment="ErnestoNet local DNS"
} else={
    :foreach dnsID in=$dnsIDs do={ /ip dns static set $dnsID address=$lanAddress ttl=1d }
}
# DHCP entrega o DNS local para que o hostname do certificado resolva corretamente.
:local dhcpNetIDs [/ip dhcp-server network find where address=$lanSubnet]
:if ([:len $dhcpNetIDs] = 0) do={
    /ip dhcp-server network add address=$lanSubnet gateway=$lanAddress dns-server=$lanAddress comment="ErnestoNet LAN DNS"
} else={
    :foreach netID in=$dhcpNetIDs do={ /ip dhcp-server network set $netID gateway=$lanAddress dns-server=$lanAddress }
}

# API HTTPS 8443: LAN e VPN somente; nenhuma regra WAN é criada.
:local apiNat [/ip firewall nat find where chain=dstnat and protocol=tcp and dst-port=8443 and dst-address=$lanAddress]
:if ([:len $apiNat] = 0) do={
    /ip firewall nat add chain=dstnat action=dst-nat dst-address=$lanAddress protocol=tcp dst-port=8443 to-addresses=$containerIP to-ports=8443 comment="ErnestoNet: local API 8443"
} else={
    :local apiNatID [:pick $apiNat 0]
    :if ([/ip firewall nat get $apiNatID to-addresses] != $containerIP) do={ :error "Já existe regra 8443 para outro destino." }
}
:if ([:len [/ip firewall nat find where chain=dstnat and protocol=tcp and dst-port=8443 and in-interface-list=$wanList]] > 0) do={ :error "Existe regra 8443 de entrada WAN; remova/revise manualmente." }

:if ([:len [/ip firewall filter find where chain=input and src-address=$containerIP and dst-address=$containerGateway and protocol=tcp and dst-port=443]] = 0) do={
    /ip firewall filter add chain=input action=accept src-address=$containerIP dst-address=$containerGateway protocol=tcp dst-port=443 place-before=0 comment="ErnestoNet: REST HTTPS from Container"
}
:if ([:len [/ip firewall filter find where chain=forward and src-address=$lanSubnet and dst-address=$containerIP and protocol=tcp and dst-port=8443 and connection-nat-state=dstnat]] = 0) do={
    /ip firewall filter add chain=forward action=accept src-address=$lanSubnet dst-address=$containerIP protocol=tcp dst-port=8443 connection-nat-state=dstnat place-before=0 comment="ErnestoNet: LAN to local API"
}
:if ([:len [/ip hotspot walled-garden ip find where dst-address=$lanAddress and protocol=tcp and dst-port=8443]] = 0) do={
    /ip hotspot walled-garden ip add action=accept dst-address=$lanAddress protocol=tcp dst-port=8443 comment="ErnestoNet: local API before login"
}
# WireGuard client connects to router LAN address; dst-nat changes destination to Container.
:if ([:len [/interface wireguard find where name=$wgName]] > 0) do={
    :if ([:len [/ip firewall filter find where chain=forward and in-interface=$wgName and src-address=$vpnSubnet and dst-address=$containerIP and protocol=tcp and dst-port=8443 and connection-nat-state=dstnat]] = 0) do={
        /ip firewall filter add chain=forward action=accept in-interface=$wgName src-address=$vpnSubnet dst-address=$containerIP protocol=tcp dst-port=8443 connection-nat-state=dstnat place-before=0 comment="ErnestoNet: WireGuard to local API"
    }
} else={
    :put "wg-admin não existe; o acesso remoto ainda não está configurado."
}

# Webhook InfinitePay isolado. Habilitar somente após configurar port-forward UDP/TCP no upstream e confirmar IP público.
:if ($enableInfinitePayWebhook = true) do={
    :local webhookNat [/ip firewall nat find where chain=dstnat and protocol=tcp and dst-port=8444 and in-interface-list=$wanList]
    :if ([:len $webhookNat] = 0) do={
        /ip firewall nat add chain=dstnat action=dst-nat in-interface-list=$wanList protocol=tcp dst-port=8444 to-addresses=$containerIP to-ports=8444 comment="ErnestoNet: InfinitePay webhook only"
    } else={
        :local webhookNatID [:pick $webhookNat 0]
        :if ([/ip firewall nat get $webhookNatID to-addresses] != $containerIP) do={ :error "Regra 8444 WAN aponta para outro destino." }
    }
    :if ([:len [/ip firewall filter find where chain=forward and in-interface-list=$wanList and dst-address=$containerIP and protocol=tcp and dst-port=8444 and connection-nat-state=dstnat]] = 0) do={
        /ip firewall filter add chain=forward action=accept in-interface-list=$wanList dst-address=$containerIP protocol=tcp dst-port=8444 connection-nat-state=dstnat place-before=0 comment="ErnestoNet: InfinitePay webhook"
    }
} else={
    :put "Webhook WAN TCP/8444 permanece fechado."
}
:put "API local 8443, DNS, DHCP DNS, REST interno e Walled Garden configurados."
:put "Não foi criada regra WAN para 8443. Webhook 8444 está fechado por padrão."
