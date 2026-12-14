# Verifica o Hotspot existente do E50UG; nao cria um segundo servidor.
# A topologia real usa hotspot-pix na ether3 / 192.168.89.1/24.
:local hsName "hotspot-pix"
:local hsInterface "ether3"
:local hsProfile "default"
:local ids [/ip hotspot find where name=$hsName]
:if ([:len $ids] != 1) do={ :error "Esperado exatamente um Hotspot hotspot-pix." }
:local id [:pick $ids 0]
:if ([/ip hotspot get $id interface] != $hsInterface) do={ :error "Hotspot existente nao esta na ether3; nenhuma alteracao feita." }
:if ([/ip hotspot get $id profile] != $hsProfile) do={ :error "Hotspot existente nao usa perfil default; nenhuma alteracao feita." }
:if ([/ip hotspot get $id disabled] = true) do={ :error "Hotspot existente esta desativado; nao habilite automaticamente." }
:if ([:len [/ip dhcp-server find where interface=$hsInterface and disabled=no]] != 1) do={ :error "DHCP ativo na ether3 nao confirmado." }
:if ([:len [/ip address find where address="192.168.89.1/24" and interface=$hsInterface]] != 1) do={ :error "IP 192.168.89.1/24 na ether3 nao confirmado." }
:put "Hotspot existente validado: hotspot-pix na ether3."
:put "Nenhum servidor foi criado, movido, habilitado ou removido."
