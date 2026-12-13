# Exporta o certificado publico IP Cloud para o volume externo ext4.
# O Container so e reiniciado se existir e estiver running; Container parado permanece parado.
# Exporta para arquivo temporario e valida ambos os arquivos antes de substituir os atuais.

:global lastErnestoNetFingerprint
:local certName "hotspot-pix-public"
:local appRoot "usb1-part1/ernestonet"
:local certDir ($appRoot . "/certs")
:local containerName "hotspot-pix-service"
:local diskIds [/disk find where mount-point="usb1-part1"]
:if ([:len $diskIds] = 0) do={ :error "Volume usb1-part1 ausente." }
:local diskId [:pick $diskIds 0]
:if ([/disk get $diskId fs] != "ext4") do={ :error "api.crt/api.key exigem volume ext4 aprovado." }
:if ([:len [/file find where name=$certDir]] = 0) do={ :error ("Diretorio ausente: " . $certDir) }
:local certIDs [/certificate find where name=$certName]
:if ([:len $certIDs] = 0) do={ :error "Certificado hotspot-pix-public ausente; aguarde ACME." }
:local certID [:pick $certIDs 0]
:local fingerprint [/certificate get $certID fingerprint]
:if ([:len $fingerprint] = 0) do={ :error "Fingerprint vazio; ACME ainda nao emitiu certificado." }

:if ($lastErnestoNetFingerprint != $fingerprint || [:len [/file find where name=($certDir . "/api.crt")]] = 0 || [:len [/file find where name=($certDir . "/api.key")]] = 0) do={
    :foreach f in=[/file find where name=($certDir . "/api-next.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api-next.key")] do={ /file remove $f }
    /certificate export-certificate $certName file-name=($certDir . "/api-next")
    :delay 3s
    :local newCert [/file find where name=($certDir . "/api-next.crt")]
    :local newKey [/file find where name=($certDir . "/api-next.key")]
    :if ([:len $newCert] = 0 || [:len $newKey] = 0) do={ :error "Exportacao incompleta; certificados atuais preservados." }

    :foreach f in=[/file find where name=($certDir . "/api.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api.key")] do={ /file remove $f }
    /file set $newCert name=($certDir . "/api.crt")
    /file set $newKey name=($certDir . "/api.key")

    :local cids [/container find where name=$containerName]
    :if ([:len $cids] > 0) do={
        :local cid [:pick $cids 0]
        :if ([/container get $cid status] = "running") do={
            /container stop $cid
            :delay 3s
            /container start $cid
            :delay 5s
            :if ([/container get $cid status] != "running") do={ :error "Certificado atualizado, mas Container nao voltou a running. Revise logs antes de repetir." }
        }
    }
    :set lastErnestoNetFingerprint $fingerprint
    :put "api.crt/api.key exportados para o volume externo."
} else={
    :put "Fingerprint sem alteracao e certificados presentes; nenhum restart necessario."
}
