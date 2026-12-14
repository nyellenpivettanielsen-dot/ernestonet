# EXPORTA o certificado publico para o Container e reinicia somente quando mudar.
# O instalador principal salva este script em <mountPoint>/ernestonet/refresh-api-cert.rsc.
# Se executado isoladamente, salve-o manualmente nesse caminho antes do template 15.
# O certificado e a chave exportados ficam no volume ext4, montado em /certs.
# A chave api.key nao tem senha; proteja o volume e os backups.

:global lastPixFingerprint
:local mountPoint "usb1-part1"
:global enMountPoint
:if ([:typeof $enMountPoint] != "nil") do={ :set mountPoint $enMountPoint }
:local appRoot ($mountPoint . "/ernestonet")
:local certDir ($appRoot . "/certs")
:local certName "hotspot-pix-public"
:local containerName "hotspot-pix-service"
:local diskIDs [/disk find where mount-point=$mountPoint]
:if ([:len $diskIDs] = 0) do={ :error ("Disco nao montado: " . $mountPoint) }
:local diskID [:pick $diskIDs 0]
:if ([/disk get $diskID fs] != "ext4") do={ :error "Exportacao bloqueada: volume precisa ser ext4." }
:if ([:len [/file find where name=$certDir]] = 0) do={ :error ("Diretorio ausente: " . $certDir . ". Execute template 16.") }
:local certIDs [/certificate find where name=$certName]
:if ([:len $certIDs] = 0) do={ :error "Certificado publico nao encontrado." }
:local certID [:pick $certIDs 0]
:local fingerprint [/certificate get $certID fingerprint]
:if ([:len $fingerprint] = 0) do={ :error "Fingerprint vazio; ACME ainda nao emitiu certificado." }
:if ($lastPixFingerprint != $fingerprint) do={
    :foreach f in=[/file find where name=($certDir . "/api-next.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api-next.key")] do={ /file remove $f }
    /certificate export-certificate $certName file-name=($certDir . "/api-next")
    :delay 3s
    :local newCert [/file find where name=($certDir . "/api-next.crt")]
    :local newKey [/file find where name=($certDir . "/api-next.key")]
    :if ([:len $newCert] = 0 || [:len $newKey] = 0) do={ :error "Exportacao do certificado nao gerou CRT e KEY." }
    :local oldCert [/file find where name=($certDir . "/api.crt")]
    :local oldKey [/file find where name=($certDir . "/api.key")]
    :if ([:len $oldCert] > 0) do={ /file remove $oldCert }
    :if ([:len $oldKey] > 0) do={ /file remove $oldKey }
    /file set $newCert name=($certDir . "/api.crt")
    /file set $newKey name=($certDir . "/api.key")
    :local cids [/container find where name=$containerName]
    :if ([:len $cids] > 0) do={
        :local cid [:pick $cids 0]
        :do { /container stop $cid } on-error={}
        :delay 3s
        /container start $cid
        :delay 5s
        :if ([/container get $cid status] != "running") do={ :error "Container nao iniciou; o scheduler tentara novamente." }
    }
    :set lastPixFingerprint $fingerprint
    :put "Certificado exportado; Container reiniciado se ja existia."
} else={
    :put "Certificado sem alteracao; nenhum restart necessario."
}
