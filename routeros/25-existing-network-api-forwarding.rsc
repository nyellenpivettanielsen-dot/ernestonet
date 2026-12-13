# Completa SOMENTE encaminhamentos da API para a rede Container que ja existe.
# Nao cria bridge, VETH, endereco, rota ou NAT de saida. Nao abre API 8443 na WAN.
# RouterOS 7.20.8. Revise LAN/WAN e backup antes de executar.
# Webhook 8444 fica FECHADO por padrao; habilite somente com InfinitePay ativa e IP publico alcançavel.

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
:if ([:len [/interface veth find where name=$containerVeth]] = 0) do={ :error "veth-pix ausente; nao crie rede automaticamente." }
:if ([:len [/interface bridge find where name="br-pix"]] = 0) do={ :error "br-pix ausente." }
:if ([:len [/ip address find where address="172.31.255.1/29"]] = 0) do={ :error "Gateway 172.31.255.1/29 ausente." }
:if ([:len [/ip address find where address="172.31.255.2/29" and interface=$containerVeth]] = 0) do={ :error "IP 172.31.255.2/29 ausente da veth-pix." }
:if ([:len [/ip address find where address="192.168.88.1/24"]] = 0) do={ :error "LAN 192.168.88.1/24 nao encontrada; ajuste o script." }
:if ([:len $dnsName] = 0) do={ :error "IP Cloud dns-name vazio; configure IP Cloud antes." }
:local cids [/container find where name="ernestonet"]
:if ([:len $cids] != 1) do={ :error "Esperado exatamente um Container ernestonet." }
:local cid [:pick $cids 0]
:if ([/container get $cid status] != "running") do={ :error "Container ernestonet precisa estar running antes de habilitar encaminhamentos." }
:if ([/container get $cid interface] != $containerVeth) do={ :error "Container nao esta associado a veth-pix." }

# DNS local faz o hostname/certificado publico resolver para o IP LAN dentro da rede.
:local dnsIds [/ip dns static find where name=$dnsName]
:if ([:len $dnsIds] = 0) do={
    /ip dns static add name=$dnsName address=$lanAddress ttl=1d comment="ErnestoNet local API DNS"
} else={
    :foreach dnsId in=$dnsIds do={ /ip dns static set $dnsId address=$lanAddress ttl=1d }
}

# API HTTPS 8443: acessivel pela LAN e VPN; nunca publicada na WAN.
:local apiNat [/ip firewall nat find where chain=dstnat and protocol=tcp and dst-port=8443 and dst-address=$lanAddress]
:if ([:len $apiNat] = 0) do={
    /ip firewall nat add chain=dstnat action=dst-nat dst-address=$lanAddress protocol=tcp dst-port=8443 to-addresses=$containerIP to-ports=8443 comment="ErnestoNet: local API 8443"
} else={
    :local apiNatId [:pick $apiNat 0]
    :if ([/ip firewall nat get $apiNatId to-addresses] != $containerIP) do={ :error "Existe regra 8443 para outro destino; revise manualmente." }
}
:if ([:len [/ip firewall nat find where chain=dstnat and protocol=tcp and dst-port=8443 and in-interface-list=$wanList]] > 0) do={
    :error "Foi encontrada regra 8443 de entrada WAN; revise antes de prosseguir."
}

:if ([:len [/ip firewall filter find where chain=input and src-address=$containerIP and dst-address=$containerGateway and protocol=tcp and dst-port=443]] = 0) do={
    /ip firewall filter add chain=input action=accept src-address=$containerIP dst-address=$containerGateway protocol=tcp dst-port=443 place-before=0 comment="ErnestoNet: REST HTTPS from local Container"
}
:if ([:len [/ip firewall filter find where chain=forward and src-address=$lanSubnet and dst-address=$containerIP and protocol=tcp and dst-port=8443 and connection-nat-state=dstnat]] = 0) do={
    /ip firewall filter add chain=forward action=accept src-address=$lanSubnet dst-address=$containerIP protocol=tcp dst-port=8443 connection-nat-state=dstnat place-before=0 comment="ErnestoNet: LAN to local API"
}
:if ([:len [/ip hotspot walled-garden ip find where dst-address=$lanAddress and protocol=tcp and dst-port=8443]] = 0) do={
    /ip hotspot walled-garden ip add action=accept dst-address=$lanAddress protocol=tcp dst-port=8443 comment="ErnestoNet: allow local payment API before login"
}

# Se WireGuard ja existir, permite o acesso remoto ao mesmo endpoint HTTPS.
:if ([:len [/interface wireguard find where name=$wgName]] > 0) do={
    :if ([:len [/ip firewall filter find where chain=forward and in-interface=$wgName and src-address=$vpnSubnet and dst-address=$containerIP and protocol=tcp and dst-port=8443 and connection-nat-state=dstnat]] = 0) do={
        /ip firewall filter add chain=forward action=accept in-interface=$wgName src-address=$vpnSubnet dst-address=$containerIP protocol=tcp dst-port=8443 connection-nat-state=dstnat place-before=0 comment="ErnestoNet: WireGuard to local API"
    }
} else={
    :put "WireGuard wg-admin ainda nao existe; o acesso remoto sera liberado quando o template 24 for executado."
}

# Webhook InfinitePay isolado em TCP/8444. Habilite apenas apos ativar InfinitePay
# e confirmar IP publico/port-forward no modem upstream. Sob CGNAT, mantenha false.
:if ($enableInfinitePayWebhook = true) do={
    :local webhookNat [/ip firewall nat find where chain=dstnat and protocol=tcp and dst-port=8444 and in-interface-list=$wanList]
    :if ([:len $webhookNat] = 0) do={
        /ip firewall nat add chain=dstnat action=dst-nat in-interface-list=$wanList protocol=tcp dst-port=8444 to-addresses=$containerIP to-ports=8444 comment="ErnestoNet: InfinitePay webhook only"
    } else={
        :local webhookNatId [:pick $webhookNat 0]
        :if ([/ip firewall nat get $webhookNatId to-addresses] != $containerIP) do={ :error "Existe regra 8444 WAN para outro destino; revise manualmente." }
    }
    :if ([:len [/ip firewall filter find where chain=forward and in-interface-list=$wanList and dst-address=$containerIP and protocol=tcp and dst-port=8444 and connection-nat-state=dstnat]] = 0) do={
        /ip firewall filter add chain=forward action=accept in-interface-list=$wanList dst-address=$containerIP protocol=tcp dst-port=8444 connection-nat-state=dstnat place-before=0 comment="ErnestoNet: allow isolated InfinitePay webhook"
    }
} else={
    :put "Webhook WAN 8444 permanece fechado. Altere enableInfinitePayWebhook=true somente se necessario."
}

:put "Encaminhamento local 8443, walled garden e REST interno configurados."
:put "TCP/8443 NAO foi aberto na WAN. Webhook 8444 segue fechado por padrao."
:put "Confirme /ip firewall nat print detail e /ip firewall filter print detail antes de ativar o Hotspot."
