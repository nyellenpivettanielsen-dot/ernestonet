# Exporta o certificado público IP Cloud para o serviço ErnestoNet.
# Cria api.crt e api.key em usb1-part1/ernestonet/certs.
# Não consulta nem altera o estado do Container: compatível com RouterOS 7.20.x.

:global lastErnestoNetFingerprint
:local dnsName [/ip cloud get dns-name]
:local certDir "usb1-part1/ernestonet/certs"
:local tlsKeyPassphrase "PREENCHER_LOCALMENTE"
:if ($tlsKeyPassphrase = "PREENCHER_LOCALMENTE" || [:len $tlsKeyPassphrase] < 8) do={ :error "Defina localmente TLS_KEY_PASSPHRASE (mínimo 8 caracteres)." }
:if ([:len $dnsName] = 0) do={ :error "IP Cloud dns-name vazio." }
:if ([:len [/file find where name=$certDir]] = 0) do={ :error "Diretório certs ausente." }
:local certIDs [/certificate find where common-name=$dnsName]
:if ([:len $certIDs] = 0) do={ :error "Certificado público do IP Cloud não encontrado." }
:local certID [:pick $certIDs ([:len $certIDs] - 1)]
:local certName [/certificate get $certID name]
:local fingerprint [/certificate get $certID fingerprint]
:if ([:len $fingerprint] = 0) do={ :error "Fingerprint vazio; ACME ainda não está pronto." }
:if ($lastErnestoNetFingerprint != $fingerprint || [:len [/file find where name=($certDir . "/api.crt")]] = 0 || [:len [/file find where name=($certDir . "/api.key")]] = 0) do={
    :foreach f in=[/file find where name=($certDir . "/api-next.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api-next.key")] do={ /file remove $f }
    /certificate export-certificate $certID file-name=($certDir . "/api-next") export-passphrase=$tlsKeyPassphrase
    :delay 3s
    :local newCert [/file find where name=($certDir . "/api-next.crt")]
    :local newKey [/file find where name=($certDir . "/api-next.key")]
    :if ([:len $newCert] = 0 || [:len $newKey] = 0) do={ :error ("Falha ao exportar chave/certificado " . $certName . "; arquivos anteriores foram preservados.") }
    # O Go TLS precisa enviar o intermediário junto com o certificado leaf.
    :local intermediateIDs [/certificate find where common-name="YR1"]
    :if ([:len $intermediateIDs] = 0) do={ :error "Certificado intermediário YR1 ausente; não substitua api.crt/api.key." }
    :local intermediateID [:pick $intermediateIDs ([:len $intermediateIDs] - 1)]
    :foreach f in=[/file find where name=($certDir . "/api-chain.crt")] do={ /file remove $f }
    /certificate export-certificate $intermediateID file-name=($certDir . "/api-chain")
    :delay 2s
    :local chainFile [/file find where name=($certDir . "/api-chain.crt")]
    :if ([:len $chainFile] = 0) do={ :error "Falha ao exportar o intermediário YR1; certificados anteriores preservados." }
    :local leafPEM [/file get $newCert contents as-string]
    :local intermediatePEM [/file get $chainFile contents as-string]
    /file set $newCert contents=($leafPEM . "\r\n" . $intermediatePEM)
    /file remove $chainFile
    :foreach f in=[/file find where name=($certDir . "/api.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api.key")] do={ /file remove $f }
    /file set $newCert name=($certDir . "/api.crt")
    /file set $newKey name=($certDir . "/api.key")
    :set lastErnestoNetFingerprint $fingerprint
    :put ("Certificado " . $certName . " exportado para " . $certDir . ".")
    :put "Se o Container já estiver em execução durante uma futura renovação, reinicie-o manualmente para carregar o novo certificado."
} else={
    :put "api.crt/api.key já correspondem ao certificado atual; nenhum arquivo alterado."
}
