# BACKUP OPCIONAL do runtime local flash/ernestonet para USB/microSD detectado.
# Nao requer ext4; o destino precisa estar montado e gravavel pelo RouterOS.
# Edite backupLabel e backupPassword localmente. Nunca commitar valores reais.
:local appRoot "flash/ernestonet"
:local backupLabel "backup-AAAA-MM-DD"
:local backupPassword "SUBSTITUA-POR-SENHA-FORTE-LOCAL"
:if ($backupLabel = "backup-AAAA-MM-DD" || $backupPassword = "SUBSTITUA-POR-SENHA-FORTE-LOCAL") do={ :error "Defina label exclusivo e senha forte localmente." }
:if ([:len [/file find where name=($appRoot . "/data")]] = 0 || [:len [/file find where name=($appRoot . "/certs")]] = 0 || [:len [/file find where name=($appRoot . "/portal")]] = 0) do={ :error "Dados locais incompletos; backup interrompido." }
:local diskIds [/disk find]
:if ([:len $diskIds] = 0) do={ :error "Nenhuma midia removivel detectada. Runtime continua local; backup nao executado." }
:local selected [:pick $diskIds 0]
:local mountPoint [/disk get $selected mount-point]
:local backupRoot ($mountPoint . "/ernestonet-backups")
:if ([:len [/file find where name=$backupRoot]] = 0) do={ /file add name=$backupRoot type=directory }
:local backupDir ($backupRoot . "/" . $backupLabel)
:if ([:len [/file find where name=$backupDir]] > 0) do={ :error ("Backup ja existe: " . $backupDir) }
/file add name=$backupDir type=directory
/system backup save name=($backupDir . "/router-config") password=$backupPassword
/file copy ($appRoot . "/data") name=($backupDir . "/data")
/file copy ($appRoot . "/certs") name=($backupDir . "/certs")
/file copy ($appRoot . "/portal") name=($backupDir . "/portal")
:if ([:len [/file find where name="hotspot"]] > 0) do={ /file copy "hotspot" name=($backupDir . "/hotspot-original") }
:put ("Backup opcional gravado em " . $backupDir)
:put "Copie tambem para outro local fisico e valide integridade. Midia removivel nao e runtime."
