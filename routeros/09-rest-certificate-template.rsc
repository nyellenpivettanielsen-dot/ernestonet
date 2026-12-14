# CERTIFICADO INTERNO para o Container acessar RouterOS REST por HTTPS.
# CA publica exportada para usb1-part1/ernestonet/certs/router-ca.crt.
# Certifique-se de que o volume ext4 e o diretorio certs existem.

:local restIP "172.31.255.1"
:local caName "hotspot-pix-rest-ca"
:local serverName "hotspot-pix-rest-tls"
:local certDir "usb1-part1/ernestonet/certs"
:if ([:len [/file find where name=$certDir]] = 0) do={ :error "Diretorio certs externo ausente; execute script 16." }
:if ([:len [/ip address find where address="172.31.255.1/29"]] = 0) do={ :error "Gateway privado do Container nao encontrado." }
:if ([:len [/certificate find where name=$caName]] > 0 || [:len [/certificate find where name=$serverName]] > 0) do={
    :error "CA/certificado REST ja existe; nao sobrescreva. Inspecione /certificate print."
}
/certificate add name=$caName common-name=$caName key-usage=key-cert-sign,crl-sign days-valid=3650
/certificate sign $caName
:delay 3s
/certificate add name=$serverName common-name=$restIP subject-alt-name=("IP:" . $restIP) key-usage=digital-signature,key-encipherment,tls-server days-valid=365
/certificate sign $serverName ca=$caName
:delay 3s
/certificate export-certificate $caName file-name=($certDir . "/router-ca")
:delay 2s
:local caFile [/file find where name=($certDir . "/router-ca.crt")]
:if ([:len $caFile] = 0) do={ :error "CA publica nao foi exportada para o volume externo." }
:local caKey [/file find where name=($certDir . "/router-ca.key")]
:if ([:len $caKey] > 0) do={ /file remove $caKey }
:put ("CA publica exportada para " . $certDir . "/router-ca.crt; chave privada exportada removida.")
