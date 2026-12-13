# BACKUP MANUAL — destino no volume externo montado.
# Copia config RouterOS, dados, certificados, portal, Hotspot original e TAR local do container.
# O rootfs expandido nao e copiado; preserve o TAR e valide versao/hash fora do roteador.
# Nao agendar antes de testar backup e restauracao. Nao incluir segredos neste arquivo.
# Edite backupLabel e backupPassword LOCALMENTE. Nao commitar o arquivo preenchido.
# O backup na mesma unidade do runtime NAO substitui uma segunda copia offline.

:local mountPoint "usb1-part1"
:local appRoot ($mountPoint . "/ernestonet")
:local backupLabel "backup-AAAA-MM-DD"
:local backupPassword "SUBSTITUA-POR-SENHA-FORTE-LOCAL"

:if ($backupLabel = "backup-AAAA-MM-DD") do={ :error "Edite backupLabel localmente." }
:if ($backupPassword = "SUBSTITUA-POR-SENHA-FORTE-LOCAL") do={ :error "Defina senha forte localmente." }
:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={ :error ("Disco nao montado em " . $mountPoint) }
:local diskId [:pick $diskIds 0]
:if ([/disk get $diskId fs] != "ext4") do={ :error "Backup/runtime combinado requer volume ext4." }
:foreach required in={"data";"certs";"portal"} do={
    :if ([:len [/file find where name=($appRoot . "/" . $required)]] = 0) do={ :error ("Diretorio ausente: " . $required) }
}
:if ([:len [/file find where name=($appRoot . "/hotspot-pix-armv5.tar")]] = 0) do={ :error "TAR local do container ausente." }

:local backupRoot ($mountPoint . "/backups")
:if ([:len [/file find where name=$backupRoot]] = 0) do={ /file add name=$backupRoot type=directory }
:local backupDir ($backupRoot . "/" . $backupLabel)
:if ([:len [/file find where name=$backupDir]] > 0) do={ :error ("Backup ja existe: " . $backupDir) }
/file add name=$backupDir type=directory

/system backup save name=($backupDir . "/router-config") password=$backupPassword
/file copy ($appRoot . "/data") name=($backupDir . "/data")
/file copy ($appRoot . "/certs") name=($backupDir . "/certs")
/file copy ($appRoot . "/portal") name=($backupDir . "/portal")
/file copy ($appRoot . "/hotspot-pix-armv5.tar") name=($backupDir . "/hotspot-pix-armv5.tar")
:if ([:len [/file find where name="hotspot"]] > 0) do={ /file copy "hotspot" name=($backupDir . "/hotspot-original") }

:put ("Backup local criado em " . $backupDir)
:put "Confira tamanhos e datas em /file print detail."
:put "Copie a pasta de backup para outro dispositivo fisico e teste a restauracao."
