# Agenda a renovacao/exportacao diaria do certificado publico.
# Script e dados persistem no volume externo ext4; scheduler fica no RouterOS.
# Atualiza o scheduler existente em vez de criar duplicatas.

:local schedulerName "ernestonet-cert-refresh"
:local scriptPath "usb1-part1/ernestonet/refresh-api-cert.rsc"
:if ([:len [/file find where name=$scriptPath]] = 0) do={ :error ("Arquivo refresh nao encontrado: " . $scriptPath) }
:if ([:len [/disk find where mount-point="usb1-part1" and fs="ext4"]] = 0) do={ :error "Volume ext4 usb1-part1 nao encontrado." }
:local schedIDs [/system scheduler find where name=$schedulerName]
:if ([:len $schedIDs] = 0) do={
    /system scheduler add name=$schedulerName start-time=startup interval=1d on-event=("/import file-name=" . $scriptPath) policy=read,write,policy,test,sensitive
} else={
    /system scheduler set [:pick $schedIDs 0] start-time=startup interval=1d on-event=("/import file-name=" . $scriptPath) policy=read,write,policy,test,sensitive disabled=no
}
:put "Scheduler diario criado/atualizado. O Container so reinicia quando o fingerprint mudar e ele ja estiver running."
