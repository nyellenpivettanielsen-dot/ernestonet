# CERTIFICADO HTTPS público via MikroTik IP Cloud + Let's Encrypt.
# Reutiliza certificado já existente para o DNS atual (inclui Lets encrypt1797173035 do E50UG).
# Só solicita ACME se ainda não houver certificado com o common-name do IP Cloud.
# Requer NTP sincronizado e internet no RouterOS.

:local dnsName [/ip cloud get dns-name]
:if ([:len $dnsName] = 0) do={ :error "IP Cloud sem dns-name; confira /ip cloud print." }
/ip cloud set ddns-enabled=yes update-time=yes
:delay 5s
:set dnsName [/ip cloud get dns-name]
:local existing [/certificate find where common-name=$dnsName]
:if ([:len $existing] > 0) do={
    :local certID [:pick $existing ([:len $existing] - 1)]
    :put ("Certificado existente encontrado e será reutilizado: " . [/certificate get $certID name])
    :put "Não foi criado certificado duplicado."
} else={
    :local certName "hotspot-pix-public"
    /certificate add-acme name=$certName directory-url=https://acme-v02.api.letsencrypt.org/directory domain-names=$dnsName
    :delay 15s
    :put ("Solicitação ACME criada para " . $dnsName)
    :put "Aguarde acme-status=valid em /certificate print detail antes de executar 13 e 14."
}
