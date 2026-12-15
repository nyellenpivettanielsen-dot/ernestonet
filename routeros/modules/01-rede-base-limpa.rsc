# ErnestoNet - MODULO INTERNO 01: REDE BASE PARA INSTALACAO LIMPA
# Alvo: MikroTik hEX Refresh E50UG / RouterOS v7.
# PRE-CONDICAO: reset com "No Default Configuration" e acesso local pelo WinBox.
# WAN: ether1 por DHCP. LAN: ether2-ether5 em bridge. AP externo em modo bridge.
# Este modulo NAO configura Hotspot, Container, certificados ou pagamentos.
# Nao formata discos nem altera firmware.
#
# LAN padrao: 192.168.88.1/24. Se a WAN receber endereco nessa mesma sub-rede,
# interrompa a instalacao e altere a LAN antes de conectar clientes.
# Acesso administrativo: WinBox apenas pela LAN; demais servicos IP desativados.

:put "ERNESTONET - configurando rede base (WAN DHCP + LAN bridge)"

# Exigir RouterOS v7 e uma configuracao realmente limpa.
:local rosVersion [/system resource get version]
:if ([:pick $rosVersion 0 2] != "7.") do={
    :error ("RouterOS 7.x necessario. Versao detectada: " . $rosVersion)
}
:if ([:len [/ip address find]] > 0 || [:len [/interface bridge find]] > 0 || [:len [/ip dhcp-server find]] > 0 || [:len [/ip firewall filter find]] > 0 || [:len [/ip firewall nat find]] > 0) do={
    :error "Configuracao nao esta limpa. Modulo cancelado para evitar sobrescrever rede existente."
}
:if ([:len [/interface ethernet find where name="ether1"]] = 0 || [:len [/interface ethernet find where name="ether5"]] = 0) do={
    :error "Portas ether1-ether5 nao encontradas. Este modulo foi preparado para o E50UG."
}

# Interface lists usadas pelas regras de firewall.
:if ([:len [/interface list find where name="WAN"]] = 0) do={ /interface list add name=WAN comment="ErnestoNet WAN" }
:if ([:len [/interface list find where name="LAN"]] = 0) do={ /interface list add name=LAN comment="ErnestoNet LAN" }

# WAN: DHCP do modem/ONT na ether1.
:if ([:len [/ip dhcp-client find where interface="ether1"]] = 0) do={
    /ip dhcp-client add interface=ether1 add-default-route=yes use-peer-dns=no disabled=no comment="ErnestoNet WAN DHCP"
}
:if ([:len [/interface list member find where list="WAN" and interface="ether1"]] = 0) do={
    /interface list member add list=WAN interface=ether1
}

# Aguarda a concessao DHCP e impede conflito entre a WAN e a LAN fixa.
# Se o modem/ONT entregar 192.168.88.0/24, a configuracao para antes de criar a LAN.
:delay 10s
:local wanClient [/ip dhcp-client find where interface="ether1"]
:if ([:len $wanClient] = 0) do={ :error "Cliente DHCP da WAN nao foi criado; nenhuma LAN foi configurada." }
:local wanStatus [/ip dhcp-client get $wanClient status]
:if ($wanStatus = "bound") do={
    :local wanAddress [/ip dhcp-client get $wanClient address]
    :if ([:pick $wanAddress 0 11] = "192.168.88.") do={
        :error ("Conflito: WAN recebeu " . $wanAddress . ", dentro da LAN 192.168.88.0/24. Altere o endereco LAN antes de continuar.")
    }
} else={
    :put ("WAN sem lease DHCP (status: " . $wanStatus . "). Continuando a preparacao offline da LAN; a WAN obterá lease quando o modem/cabo estiver conectado.")
}

# LAN: ether2-ether5 agrupadas em uma bridge.
:if ([:len [/interface bridge find where name="bridge"]] = 0) do={
    /interface bridge add name=bridge protocol-mode=rstp comment="ErnestoNet LAN bridge"
}
:foreach port in={"ether2";"ether3";"ether4";"ether5"} do={
    :if ([:len [/interface bridge port find where bridge="bridge" and interface=$port]] = 0) do={
        /interface bridge port add bridge=bridge interface=$port
    }
}
:if ([:len [/interface list member find where list="LAN" and interface="bridge"]] = 0) do={
    /interface list member add list=LAN interface=bridge
}
:if ([:len [/ip address find where interface="bridge"]] = 0) do={
    /ip address add address=192.168.88.1/24 interface=bridge comment="ErnestoNet LAN gateway"
}

# DHCP e DNS para os clientes da LAN.
:if ([:len [/ip pool find where name="ernestonet-lan-pool"]] = 0) do={
    /ip pool add name=ernestonet-lan-pool ranges=192.168.88.10-192.168.88.254
}
:if ([:len [/ip dhcp-server network find where address="192.168.88.0/24"]] = 0) do={
    /ip dhcp-server network add address=192.168.88.0/24 gateway=192.168.88.1 dns-server=192.168.88.1 comment="ErnestoNet LAN"
}
:if ([:len [/ip dhcp-server find where name="ernestonet-lan"]] = 0) do={
    /ip dhcp-server add name=ernestonet-lan interface=bridge address-pool=ernestonet-lan-pool lease-time=1d disabled=no
}
/ip dns set allow-remote-requests=yes

# NAT de saida para clientes LAN.
:if ([:len [/ip firewall nat find where comment="ErnestoNet LAN masquerade"]] = 0) do={
    /ip firewall nat add chain=srcnat action=masquerade out-interface-list=WAN comment="ErnestoNet LAN masquerade"
}

# Firewall minimo: administrar pela LAN, nunca pela WAN.
:if ([:len [/ip firewall filter find where comment="ErnestoNet input established"]] = 0) do={
    /ip firewall filter add chain=input action=accept connection-state=established,related comment="ErnestoNet input established"
}
:if ([:len [/ip firewall filter find where comment="ErnestoNet input invalid"]] = 0) do={
    /ip firewall filter add chain=input action=drop connection-state=invalid comment="ErnestoNet input invalid"
}
:if ([:len [/ip firewall filter find where comment="ErnestoNet input ICMP"]] = 0) do={
    /ip firewall filter add chain=input action=accept protocol=icmp comment="ErnestoNet input ICMP"
}
:if ([:len [/ip firewall filter find where comment="ErnestoNet input LAN"]] = 0) do={
    /ip firewall filter add chain=input action=accept in-interface-list=LAN comment="ErnestoNet input LAN"
}
:if ([:len [/ip firewall filter find where comment="ErnestoNet input drop WAN"]] = 0) do={
    /ip firewall filter add chain=input action=drop in-interface-list=WAN comment="ErnestoNet input drop WAN"
}
:if ([:len [/ip firewall filter find where comment="ErnestoNet forward established"]] = 0) do={
    /ip firewall filter add chain=forward action=accept connection-state=established,related comment="ErnestoNet forward established"
}
:if ([:len [/ip firewall filter find where comment="ErnestoNet forward invalid"]] = 0) do={
    /ip firewall filter add chain=forward action=drop connection-state=invalid comment="ErnestoNet forward invalid"
}
:if ([:len [/ip firewall filter find where comment="ErnestoNet LAN to WAN"]] = 0) do={
    /ip firewall filter add chain=forward action=accept in-interface-list=LAN out-interface-list=WAN comment="ErnestoNet LAN to WAN"
}
:if ([:len [/ip firewall filter find where comment="ErnestoNet drop unsolicited WAN"]] = 0) do={
    /ip firewall filter add chain=forward action=drop in-interface-list=WAN connection-state=new connection-nat-state=!dstnat comment="ErnestoNet drop unsolicited WAN"
}

# Reduzir superficie de administracao. WinBox permanece disponivel pela LAN.
:do { /ip service set [find where name="telnet"] disabled=yes } on-error={}
:do { /ip service set [find where name="ftp"] disabled=yes } on-error={}
:do { /ip service set [find where name="www"] disabled=yes } on-error={}
:do { /ip service set [find where name="www-ssl"] disabled=yes } on-error={}
:do { /ip service set [find where name="api"] disabled=yes } on-error={}
:do { /ip service set [find where name="api-ssl"] disabled=yes } on-error={}
:do { /ip service set [find where name="ssh"] disabled=yes } on-error={}
:do { /ip service set [find where name="winbox"] address=192.168.88.0/24 disabled=no } on-error={}
:do { /tool mac-server set allowed-interface-list=LAN } on-error={}
:do { /tool mac-server mac-winbox set allowed-interface-list=LAN } on-error={}
:do { /ip neighbor discovery-settings set discover-interface-list=LAN } on-error={}

:delay 5s
:put "REDE BASE CONFIGURADA."
:put "WAN: ether1 (DHCP). Verifique /ip dhcp-client print detail e /ip route print."
:put "LAN: ether2-ether5 em bridge, gateway 192.168.88.1/24, DHCP ativo."
:put "WinBox: conecte pela LAN em 192.168.88.1 ou via MAC WinBox."
:put "AP externo: modo bridge, DHCP server desligado, conecte uma porta LAN a ether2-ether5."
:put "Se a WAN estava desconectada, conecte-a depois e confira o lease DHCP e conflito de sub-rede."
:put "Este modulo ainda NAO instala Hotspot, Container ou gateways de pagamento.";
