# CERTIFICADO INTERNO para o Container acessar RouterOS REST por HTTPS.
# Este certificado é somente para tráfego interno VETH -> RouterOS, não para celulares.
# Confirme que a bridge do Container usa 172.31.255.1/29 antes de executar.
# A CA publica e exportada para usb1-part1/ernestonet/certs/router-ca.crt (volume ext4 aprovado).

:local restIP "172.31.255.1"
:local caName "hotspot-pix-rest-ca"
:local serverName "hotspot-pix-rest-tls"
:local appRoot "usb1-part1/ernestonet"
:local certDir ($appRoot . "/certs")
:if ([:len [/file find where name=$certDir]] = 0) do={ :error ("Diretorio de certificados ausente: " . $certDir . ". Execute o preflight/estrutura antes.") }

:if ([:len [/certificate find where name=$caName]] > 0) do={ :error "A CA ja existe; revise antes de executar novamente." }
:if ([:len [/certificate find where name=$serverName]] > 0) do={ :error "O certificado REST ja existe; revise antes de executar novamente." }

/certificate add name=$caName common-name=$caName key-usage=key-cert-sign,crl-sign days-valid=3650
/certificate sign $caName
:delay 3s
/certificate add name=$serverName common-name=$restIP subject-alt-name=("IP:" . $restIP) key-usage=digital-signature,key-encipherment,tls-server days-valid=365
/certificate sign $serverName ca=$caName
:delay 3s
/certificate export-certificate $caName file-name=($certDir . "/router-ca")
# O Container precisa somente do certificado publico da CA; remova a chave privada exportada.
/file remove [find where name=($certDir . "/router-ca.key")]

:put ("CA exportada diretamente para " . $appRoot . "/certs/router-ca.crt.")
