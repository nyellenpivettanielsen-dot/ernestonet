# PREPARA a estrutura do ErnestoNet no armazenamento externo aprovado.
# RouterOS 7.20.8 / hEX Refresh. Nao formata, apaga ou sobrescreve arquivos.
# O volume precisa estar montado em usb1-part1 e formatado em ext4.
# O Kingston atualmente observado esta em FAT32: este script DEVE PARAR nele.
# Antes de executar: backup externo verificado e autorizacao para criar diretorios no volume.

:local mountPoint "usb1-part1"
:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={ :error ("Disco nao montado em " . $mountPoint) }
:local diskId [:pick $diskIds 0]
:local fs [/disk get $diskId fs]
:if ($fs != "ext4") do={ :error ("Filesystem incompatível para rootfs de Container: " . $fs . ". Necessario ext4; nenhuma alteracao feita.") }
:local freeBytes [/disk get $diskId free]
:if ($freeBytes < 1073741824) do={ :error "Menos de 1 GiB livre. Preserve margem; nenhuma alteracao feita." }

:local appRoot ($mountPoint . "/ernestonet")
:local dirs {"rootfs";"tmp";"data";"certs";"portal"}
:if ([:len [/file find where name=$appRoot]] = 0) do={ /file add name=$appRoot type=directory }
:foreach sub in=$dirs do={
    :local path ($appRoot . "/" . $sub)
    :if ([:len [/file find where name=$path]] = 0) do={ /file add name=$path type=directory }
}

# Copia a pasta Hotspot existente somente se portal ainda estiver vazio.
# /file copy copia diretorios recursivamente no RouterOS; nunca substitui a origem.
:if ([:len [/file find where name="hotspot"]] > 0) do={
    :local portalEntries [/file find where name~("^" . $appRoot . "/portal/")]
    :if ([:len $portalEntries] = 0) do={
        /file remove [find where name=($appRoot . "/portal")]
        /file copy "hotspot" name=($appRoot . "/portal")
    }
}

:put ("Estrutura criada/verificada em " . $appRoot)
:put ("root-dir: " . $appRoot . "/rootfs")
:put ("tmpdir: " . $appRoot . "/tmp")
:put ("dados: " . $appRoot . "/data")
:put ("certificados: " . $appRoot . "/certs")
:put ("portal: " . $appRoot . "/portal")
:put "Nenhum arquivo de origem foi apagado. Confira /file print detail antes de prosseguir."
