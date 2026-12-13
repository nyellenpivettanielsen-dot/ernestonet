# EXPORTA certificado publico do IP Cloud/ACME para o Container local.
# Grava api.crt/api.key em usb1-part1/ernestonet/certs.
# Se Container estiver parado, permanece parado; se estiver running, reinicia para recarregar TLS.

:global lastErnestoNetFingerprint
:local certName "hotspot-pix-public"
:local certDir "usb1-part1/ernestonet/certs"
:local containerName "ernestonet"
:local certIDs [/certificate find where name=$certName]
:if ([:len $certIDs] = 0) do={ :error "Certificado publico hotspot-pix-public nao encontrado." }
:if ([:len [/file find where name=$certDir]] = 0) do={ :error "Diretorio certs externo ausente." }
:local certID [:pick $certIDs 0]
:local fingerprint [/certificate get $certID fingerprint]
:if ([:len $fingerprint] = 0) do={ :error "Fingerprint vazio; ACME ainda nao emitiu certificado." }
:if ($lastErnestoNetFingerprint != $fingerprint) do={
    :foreach f in=[/file find where name=($certDir . "/api-next.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api-next.key")] do={ /file remove $f }
    /certificate export-certificate $certName file-name=($certDir . "/api-next")
    :delay 3s
    :local newCert [/file find where name=($certDir . "/api-next.crt")]
    :local newKey [/file find where name=($certDir . "/api-next.key")]
    :if ([:len $newCert] = 0 || [:len $newKey] = 0) do={ :error "Exportacao nao gerou api-next.crt e api-next.key." }
    :foreach f in=[/file find where name=($certDir . "/api.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api.key")] do={ /file remove $f }
    /file set $newCert name=($certDir . "/api.crt")
    /file set $newKey name=($certDir . "/api.key")
    :local cids [/container find where name=$containerName]
    :if ([:len $cids] = 0) do={ :error "Container ernestonet nao encontrado." }
    :local cid [:pick $cids 0]
    :local state [/container get $cid status]
    :if ($state = "running") do={
        /container stop $cid
        :delay 3s
        /container start $cid
        :delay 8s
        :if ([/container get $cid status] != "running") do={ :error "Container nao reiniciou apos atualizar certificado." }
    } else={
        :if ($state != "stopped") do={ :error ("Estado do Container inesperado: " . $state) }
    }
    :set lastErnestoNetFingerprint $fingerprint
    :put "Certificado API exportado; Container reiniciado somente se ja estava ativo."
} else={
    :put "Certificado sem alteracao; nenhum restart necessario."
}
