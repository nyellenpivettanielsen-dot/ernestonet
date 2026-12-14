# CERTIFICADO INTERNO para Container -> RouterOS REST por HTTPS.
# Exporta somente a CA publica para o volume externo ext4 persistente.
# Reutiliza certificados existentes; nunca apaga ou recria uma CA/certificado existente.

:local restIP "172.31.255.1"
:local caName "hotspot-pix-rest-ca"
:local serverName "hotspot-pix-rest-tls"
:local appRoot "usb1-part1/ernestonet"
:local certDir ($appRoot . "/certs")
:local diskIds [/disk find where mount-point="usb1-part1"]
:if ([:len $diskIds] = 0) do={ :error "Volume usb1-part1 ausente." }
:local diskId [:pick $diskIds 0]
:if ([/disk get $diskId fs] != "ext4") do={ :error "Certificados persistentes exigem volume ext4 aprovado." }
:if ([:len [/file find where name=$certDir]] = 0) do={ :error ("Diretorio de certificados ausente: " . $certDir . ". Execute etapa de diretorios apos validar ext4.") }
:if ([:len [/ip address find where address~"172.31.255.1/"]] = 0) do={ :error "IP REST 172.31.255.1 nao encontrado; confira a rede privada existente." }

:if ([:len [/certificate find where name=$caName]] = 0) do={
    /certificate add name=$caName common-name=$caName key-usage=key-cert-sign,crl-sign days-valid=3650
    /certificate sign $caName
    :delay 3s
} else={ :put "CA existente detectada; sera reutilizada." }

:if ([:len [/certificate find where name=$serverName]] = 0) do={
    /certificate add name=$serverName common-name=$restIP subject-alt-name=("IP:" . $restIP) key-usage=digital-signature,key-encipherment,tls-server days-valid=365
    /certificate sign $serverName ca=$caName
    :delay 3s
} else={ :put "Certificado REST existente detectado; sera reutilizado." }

:if ([:len [/file find where name=($certDir . "/router-ca.crt")]] = 0) do={
    /certificate export-certificate $caName file-name=($certDir . "/router-ca")
    :delay 2s
    :if ([:len [/file find where name=($certDir . "/router-ca.crt")]] = 0) do={ :error "A exportacao da CA publica nao gerou router-ca.crt." }
    :foreach f in=[/file find where name=($certDir . "/router-ca.key")] do={ /file remove $f }
} else={ :put "router-ca.crt ja existe; nao sera sobrescrito." }

:put ("CA publica pronta em " . $certDir . "/router-ca.crt.")
:put "A chave privada da CA nao deve ser montada no Container nem enviada ao GitHub."
