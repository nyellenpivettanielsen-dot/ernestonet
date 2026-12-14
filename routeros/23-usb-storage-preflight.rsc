# DETECCAO SOMENTE LEITURA de USB/microSD para BACKUP OPCIONAL.
# Nunca e requisito para executar o ErnestoNet. Nao formata, grava ou altera o dispositivo.
:put "=== MIDIA REMOVIVEL OPCIONAL — BACKUP ==="
:local disks [/disk find]
:if ([:len $disks] = 0) do={
    :put "Nenhuma midia removivel detectada. ErnestoNet continua operando na NAND interna."
} else={
    :foreach id in=$disks do={
        :put ("mount-point=" . [/disk get $id mount-point] . " filesystem=" . [/disk get $id fs] . " livre=" . [/disk get $id free] . " total=" . [/disk get $id size])
    }
    :put "Midia detectada. Uso permitido somente para backup/exportacao apos verificacao de espaco e gravabilidade."
}
:put "Nenhuma configuracao ou arquivo foi alterado."
