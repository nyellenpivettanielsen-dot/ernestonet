# Exporta o certificado publico para o Container e reinicia somente quando mudar.
# Salvar como usb1-part1/ernestonet/refresh-api-cert.rsc.
# A chave privada API fica no volume externo montado em /certs no Container.
# Container existente deste appliance: ernestonet.

:global lastPixFingerprint
:local certName "hotspot-pix-public"
:local certDir "usb1-part1/ernestonet/certs"
:local containerName "ernestonet"
:local certIDs [/certificate find where name=$certName]
:if ([:len $certIDs] = 0) do={ :error "Certificado hotspot-pix-public ausente; execute 12 e aguarde ACME valid." }
:if ([:len [/file find where name=$certDir]] = 0) do={ :error ("Diretorio certs ausente: " . $certDir) }
:local cids [/container find where name=$containerName]
:if ([:len $cids] = 0) do={ :error "Container ernestonet nao encontrado." }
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

    # Preserva o certificado anterior ate que a nova versao consiga iniciar.
    :foreach f in=[/file find where name=($certDir . "/api-old.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api-old.key")] do={ /file remove $f }
    :local oldCert [/file find where name=($certDir . "/api.crt")]
    :local oldKey [/file find where name=($certDir . "/api.key")]
    :if ([:len $oldCert] > 0) do={ /file set $oldCert name=($certDir . "/api-old.crt") }
    :if ([:len $oldKey] > 0) do={ /file set $oldKey name=($certDir . "/api-old.key") }
    /file set $newCert name=($certDir . "/api.crt")
    /file set $newKey name=($certDir . "/api.key")

    :local cid [:pick $cids 0]
    :local priorStatus [/container get $cid status]
    :if ($priorStatus = "running") do={ /container stop $cid; :delay 3s }
    :if ([/container get $cid status] != "stopped") do={ :error "Container nao parou; api-old.crt/key preservados para rollback." }
    /container start $cid
    :delay 5s
    :if ([/container get $cid status] != "running") do={ :error "Container nao iniciou; api-old.crt/key preservados para rollback." }
    :set lastPixFingerprint $fingerprint
    :foreach f in=[/file find where name=($certDir . "/api-old.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api-old.key")] do={ /file remove $f }
    :put "Certificado API exportado e Container reiniciado."
} else={
    :put "Certificado sem alteracao; nenhum restart necessario."
}
