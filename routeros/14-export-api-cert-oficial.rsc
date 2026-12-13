# EXPORTA certificado TLS publico para o Container.
# O script operacional fica no RouterOS; certificados e chave ficam no volume ext4.
# A chave api.key e exportada SEM senha porque o servico Go carrega PEM padrao.
# Proteja o volume ext4 e os backups; nunca envie api.key ao GitHub/chat.
# Execute depois de ACME status=valid e depois do template 16.
# Destino final: usb1-part1/ernestonet/certs/api.crt e api.key (mount /certs no Container).

:global lastPixFingerprint
:local mountPoint "usb1-part1"
:local appRoot ($mountPoint . "/ernestonet")
:local certDir ($appRoot . "/certs")
:local certName "hotspot-pix-public"
:local containerName "hotspot-pix-service"

:local diskIDs [/disk find where mount-point=$mountPoint]
:if ([:len $diskIDs] = 0) do={ :error ("Disco nao montado: " . $mountPoint) }
:local diskID [:pick $diskIDs 0]
:if ([/disk get $diskID fs] != "ext4") do={ :error "Exportacao bloqueada: volume de certificados precisa ser ext4; nenhuma alteracao feita." }
:if ([:len [/file find where name=$certDir]] = 0) do={ :error ("Diretorio ausente: " . $certDir . ". Execute template 16.") }

:local certIDs [/certificate find where name=$certName]
:if ([:len $certIDs] = 0) do={ :error "Certificado publico nao encontrado." }
:local certID [:pick $certIDs 0]
:local fingerprint [/certificate get $certID fingerprint]
:if ([:len $fingerprint] = 0) do={ :error "Fingerprint vazio; ACME ainda nao emitiu certificado." }
:if ([/certificate get $certID trusted] != true) do={ :error "Certificado ainda nao esta trusted/valid; aguarde ACME." }

:if ($lastPixFingerprint != $fingerprint) do={
    :foreach f in=[/file find where name=($certDir . "/api-next.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api-next.key")] do={ /file remove $f }
    /certificate export-certificate $certName file-name=($certDir . "/api-next")
    :delay 3s
    :local newCert [/file find where name=($certDir . "/api-next.crt")]
    :local newKey [/file find where name=($certDir . "/api-next.key")]
    :if ([:len $newCert] = 0 || [:len $newKey] = 0) do={ :error "Exportacao nao gerou api-next.crt e api-next.key; arquivos atuais preservados." }

    # Confirma ambos os arquivos novos antes de substituir os ativos.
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
        :if ([/container get $cid status] != "running") do={ :error "Container nao iniciou apos renovacao; scheduler tentara novamente." }
    }
    :set lastPixFingerprint $fingerprint
    :put "Certificado TLS exportado para volume ext4; Container reiniciado se ja existia."
} else={
    :put "Fingerprint sem alteracao; nenhum arquivo substituido e nenhum restart executado."
}
