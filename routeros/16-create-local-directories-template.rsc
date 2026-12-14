# PREPARA a estrutura do ErnestoNet no armazenamento externo aprovado.
# hEX Refresh. Nao formata, apaga ou sobrescreve arquivos.
# O volume precisa estar montado em usb1-part1 e formatado em ext4.
# O Kingston observado esta em EXT4/USB 2.0, mas ainda nao foi aprovado para runtime.
# Antes de executar: backup externo verificado e autorizacao para criar diretorios no volume.

:local mountPoint "usb1-part1"
:global enMountPoint
:if ([:typeof $enMountPoint] != "nil") do={ :set mountPoint $enMountPoint }
:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={ :error ("Disco nao montado em " . $mountPoint) }
:local diskId [:pick $diskIds 0]
:local fs [/disk get $diskId fs]
:if ($fs != "ext4") do={ :error ("Filesystem incompatível para rootfs de Container: " . $fs . ". Necessario ext4; nenhuma alteracao feita.") }
:local freeBytes [/disk get $diskId free]
:if ($freeBytes < 1073741824) do={ :error "Menos de 1 GiB livre. Preserve margem; nenhuma alteracao feita." }

:local appRoot ($mountPoint . "/ernestonet")
:local dirs {"rootfs";"tmp";"data";"certs"}
:if ([:len [/file find where name=$appRoot]] = 0) do={ /file add name=$appRoot type=directory }
:foreach sub in=$dirs do={
    :local path ($appRoot . "/" . $sub)
    :if ([:len [/file find where name=$path]] = 0) do={ /file add name=$path type=directory }
}

# Copia a pasta Hotspot existente somente se portal ainda nao existir.
# /file copy copia diretorios recursivamente; nunca altera a origem.
:if ([:len [/file find where name=($appRoot . "/portal")]] = 0) do={
    :if ([:len [/file find where name="hotspot"]] > 0) do={
        /file copy "hotspot" name=($appRoot . "/portal")
    } else={
        /file add name=($appRoot . "/portal") type=directory
    }
}

:put ("Estrutura criada/verificada em " . $appRoot)
:put ("root-dir: " . $appRoot . "/rootfs")
:put ("tmpdir: " . $appRoot . "/tmp")
:put ("dados: " . $appRoot . "/data")
:put ("certificados: " . $appRoot . "/certs")
:put ("portal: " . $appRoot . "/portal")
:put "Nenhum arquivo de origem foi apagado. Confira /file print detail antes de prosseguir."
