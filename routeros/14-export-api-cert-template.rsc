# Exporta o certificado público IP Cloud para o serviço ErnestoNet.
# Cria api.crt e api.key em usb1-part1/ernestonet/certs.
# Só reinicia o Container se ele já estava running; o estado parado é preservado.

:global lastErnestoNetFingerprint
:local dnsName [/ip cloud get dns-name]
:local certDir "usb1-part1/ernestonet/certs"
:local containerName "ernestonet"
:if ([:len $dnsName] = 0) do={ :error "IP Cloud dns-name vazio." }
:if ([:len [/file find where name=$certDir]] = 0) do={ :error "Diretório certs ausente." }
:local certIDs [/certificate find where common-name=$dnsName]
:if ([:len $certIDs] = 0) do={ :error "Certificado público do IP Cloud não encontrado." }
:local certID [:pick $certIDs ([:len $certIDs] - 1)]
:local certName [/certificate get $certID name]
:local cids [/container find where name=$containerName]
:if ([:len $cids] != 1) do={ :error "Esperado exatamente um Container ernestonet." }
:local cid [:pick $cids 0]
:local state [/container get $cid status]
:if ($state != "running" && $state != "stopped") do={ :error ("Estado inesperado do Container: " . $state) }
:local fingerprint [/certificate get $certID fingerprint]
:if ([:len $fingerprint] = 0) do={ :error "Fingerprint vazio; ACME ainda não está pronto." }
:if ($lastErnestoNetFingerprint != $fingerprint || [:len [/file find where name=($certDir . "/api.crt")]] = 0 || [:len [/file find where name=($certDir . "/api.key")]] = 0) do={
    :foreach f in=[/file find where name=($certDir . "/api-next.crt")] do={ /file remove $f }
    :foreach f in=[/file find where name=($certDir . "/api-next.key")] do={ /file remove $f }
    /certificate export-certificate $certID file-name=($certDir . "/api-next")
    :delay 3s
    :local newCert [/file find where name=($certDir . "/api-next.crt")]
    :local newKey [/file find where name=($certDir . "/api-next.key")]
    :if ([:len $newCert] = 0 || [:len $newKey] = 0) do={ :error ("Falha ao exportar chave/certificado " . $certName . "; arquivos anteriores foram preservados.") }
    # O Go TLS precisa enviar o intermediário junto com o certificado leaf.
    # No certificado IP Cloud atual, o emissor é YR1.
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
    :if ($state = "running") do={
        /container stop $cid
        :delay 3s
        /container start $cid
        :delay 8s
        :if ([/container get $cid status] != "running") do={ :error "Container não reiniciou após atualizar certificado." }
    }
    :set lastErnestoNetFingerprint $fingerprint
    :put ("Certificado " . $certName . " exportado para " . $certDir . ".")
} else={
    :put "api.crt/api.key já correspondem ao certificado atual; nenhum arquivo alterado."
}

# Agenda sincronização diária do certificado após renovação ACME.
# O próprio script é mantido no USB pelo downloader de implantação.
:local refreshPath "usb1-part1/ernestonet/scripts/14-export-api-cert-template.rsc"
:local schedulerName "ernestonet-cert-refresh"
:if ([:len [/file find where name=$refreshPath]] > 0) do={
    :if ([/system device-mode get scheduler] = "yes") do={
        :if ([:len [/system scheduler find where name=$schedulerName]] = 0) do={
            /system scheduler add name=$schedulerName start-time=00:30:00 interval=1d on-event=("/import file-name=" . $refreshPath) policy=ftp,read,write,policy,test,sensitive
        }
        :put "Sincronização diária do certificado agendada para 00:30."
    } else={
        :put "Device-mode scheduler está desativado; exportação automática após renovação não foi agendada."
    }
} else={
    :put ("Script não encontrado para agendamento: " . $refreshPath . ". Reexecute o downloader e importe 14 pelo caminho scripts/14-export-api-cert-template.rsc.")
}
