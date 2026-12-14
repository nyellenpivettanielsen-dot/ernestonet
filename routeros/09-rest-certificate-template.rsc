# CERTIFICADO INTERNO para o Container acessar RouterOS REST por HTTPS.
# Este certificado é somente para tráfego interno VETH -> RouterOS, não para celulares.
# A CA publica fica em usb1-part1/ernestonet/certs, montada em /certs no Container.
# Execute depois do template 16 e confirme que a bridge do Container usa 172.31.255.1/29.

:local mountPoint "usb1-part1"
:global enMountPoint
:if ([:typeof $enMountPoint] != "nil") do={ :set mountPoint $enMountPoint }
:local appRoot ($mountPoint . "/ernestonet")
:local certDir ($appRoot . "/certs")
:local restIP "172.31.255.1"
:local caName "hotspot-pix-rest-ca"
:local serverName "hotspot-pix-rest-tls"

:local diskIDs [/disk find where mount-point=$mountPoint]
:if ([:len $diskIDs] = 0) do={ :error ("Disco nao montado: " . $mountPoint) }
:local diskID [:pick $diskIDs 0]
:if ([/disk get $diskID fs] != "ext4") do={ :error "Certificados exigem volume ext4; nenhuma alteracao feita." }
:if ([:len [/file find where name=$certDir]] = 0) do={ :error ("Diretorio ausente: " . $certDir . ". Execute template 16.") }
:if ([:len [/interface bridge find where name="br-pix"]] = 0) do={ :error "Bridge br-pix ausente; execute/revise template 08." }
:if ([:len [/certificate find where name=$caName]] > 0) do={ :error "A CA ja existe; revise antes de executar novamente." }
:if ([:len [/certificate find where name=$serverName]] > 0) do={ :error "O certificado REST ja existe; revise antes de executar novamente." }

/certificate add name=$caName common-name=$caName key-usage=key-cert-sign,crl-sign days-valid=3650
/certificate sign $caName
:delay 3s
/certificate add name=$serverName common-name=$restIP subject-alt-name=("IP:" . $restIP) key-usage=digital-signature,key-encipherment,tls-server days-valid=365
/certificate sign $serverName ca=$caName
:delay 3s
/certificate export-certificate $caName file-name=($certDir . "/router-ca")
:delay 2s
:local caFile ($certDir . "/router-ca.crt")
:if ([:len [/file find where name=$caFile]] = 0) do={ :error ("Exportacao da CA falhou: " . $caFile) }
:local privateCA ($certDir . "/router-ca.key")
:if ([:len [/file find where name=$privateCA]] > 0) do={ /file remove [/file find where name=$privateCA] }

:put ("CA publica exportada para " . $caFile)
