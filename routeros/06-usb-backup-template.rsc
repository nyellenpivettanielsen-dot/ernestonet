# BACKUP MANUAL do estado ErnestoNet no volume ext4 externo.
# Inclui state, certs, portal, TAR local e backup binario RouterOS.
# A copia no mesmo disco NAO substitui uma segunda copia offline.
# Defina backupLabel e backupPassword localmente. Nunca commitar este arquivo preenchido.

:local mountPoint "usb1-part1"
:local appRoot ($mountPoint . "/ernestonet")
:local backupLabel "backup-AAAA-MM-DD"
:local backupPassword "SUBSTITUA-POR-SENHA-FORTE-LOCAL"
:if ($backupLabel = "backup-AAAA-MM-DD") do={ :error "Edite backupLabel localmente." }
:if ($backupPassword = "SUBSTITUA-POR-SENHA-FORTE-LOCAL") do={ :error "Defina senha forte localmente." }
:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={ :error "Volume externo nao montado." }
:local diskId [:pick $diskIds 0]
:if ([/disk get $diskId fs] != "ext4") do={ :error "Backup requer volume ext4." }
:foreach sub in={"data";"certs";"portal"} do={
    :if ([:len [/file find where name=($appRoot . "/" . $sub)]] = 0) do={ :error ("Diretorio ausente: " . $sub) }
}
:if ([:len [/file find where name=($appRoot . "/hotspot-pix-armv5.tar")]] = 0) do={ :error "TAR local ausente." }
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
:put "Copie a pasta para outro dispositivo fisico e verifique tamanho/hash fora do MikroTik."
:put "Guarde DATA_ENCRYPTION_KEY e senha do backup em gerenciador seguro separado."
