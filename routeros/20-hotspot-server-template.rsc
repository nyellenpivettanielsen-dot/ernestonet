# Cria o servidor Hotspot na interface LAN escolhida, sem presumir o perfil "default".
# O perfil de servidor (hotspot profile) e o perfil de usuarios (plano-30d) sao objetos distintos.
# Execute somente depois de confirmar IP LAN, DHCP server e interface AP/Bridge.
# Os templates 13/17/21 descobrem dinamicamente o perfil associado ao servidor.

:local hsName "ernestonet-hotspot"
:local hsInterface "bridge"
:local hsProfile "ernestonet-server-profile"

:if ([:len [/interface find where name=$hsInterface]] != 1) do={ :error ("Interface LAN nao encontrada ou ambigua: " . $hsInterface) }
:local ipIds [/ip address find where interface=$hsInterface and disabled=no]
:if ([:len $ipIds] != 1) do={ :error ("Esperado exatamente um endereco IP ativo em " . $hsInterface . "; encontrados: " . [:len $ipIds] . ". Nenhuma alteracao feita.") }
:local lanAddress [/ip address get [:pick $ipIds 0] address]
:local slashPos [:find $lanAddress "/"]
:if ($slashPos = nil) do={ :error ("Endereco LAN invalido: " . $lanAddress) }
:local hotspotAddress [:pick $lanAddress 0 $slashPos]

:local dhcpIds [/ip dhcp-server find where interface=$hsInterface and disabled=no]
:if ([:len $dhcpIds] != 1) do={ :error ("Esperado exatamente um DHCP server ativo em " . $hsInterface . "; encontrados: " . [:len $dhcpIds] . ". Configure DHCP antes do Hotspot.") }
:if ([:len [/ip hotspot find where interface=$hsInterface]] > 0) do={ :error ("Ja existe servidor Hotspot na interface " . $hsInterface . "; revise manualmente.") }
:if ([:len [/ip hotspot find where name=$hsName]] > 0) do={ :error ("Ja existe servidor com nome " . $hsName) }
:if ([:len [/ip hotspot profile find where name=$hsProfile]] > 0) do={ :error ("Perfil " . $hsProfile . " ja existe; nao sera sobrescrito automaticamente.") }

# Perfil de servidor dedicado; plano-30d continua sendo perfil de usuarios.
:local newProfile [/ip hotspot profile add name=$hsProfile hotspot-address=$hotspotAddress html-directory=hotspot login-by=http-chap,cookie use-radius=no comment="ErnestoNet server profile"]
:if ([:len $newProfile] = 0) do={ :error "Falha ao criar perfil de servidor Hotspot." }

/ip hotspot add name=$hsName interface=$hsInterface address-pool=none profile=$hsProfile disabled=no
:put ("Hotspot criado em " . $hsInterface . " com IP " . $hotspotAddress . " e perfil " . $hsProfile . ".")
:put "O perfil de usuarios do plano (plano-30d) e independente deste perfil de servidor."
:put "Teste primeiro com notebook conectado por cabo a LAN; nao conecte o AP ainda."
