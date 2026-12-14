# PREPARA somente diretorios de dados do ErnestoNet no volume ext4 existente.
# E50UG / RouterOS 7.20.8. Preserva rootfs-v2, TAR local e todos os arquivos existentes.
# Nao formata, apaga, move ou copia a pasta hotspot original (login.html antigo pode estar vazio).

:local mountPoint "usb1-part1"
:local appRoot ($mountPoint . "/ernestonet")
:local rootDir ($appRoot . "/rootfs-v2")
:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={ :error "usb1-part1 nao esta montado." }
:local diskId [:pick $diskIds 0]
:if ([/disk get $diskId fs] != "ext4") do={ :error "Filesystem diferente de ext4; nenhuma alteracao feita." }
:if ([/disk get $diskId free] < 1073741824) do={ :error "Menos de 1 GiB livre; nenhuma alteracao feita." }
:if ([:len [/file find where name=$rootDir]] = 0) do={ :error "rootfs-v2 existente nao encontrado. Nao crie outro root-dir automaticamente." }
:if ([:len [/file find where name=($appRoot . "/hotspot-pix-armv5.tar")]] = 0) do={ :error "TAR local hotspot-pix-armv5.tar nao encontrado; preservando o container atual." }

:foreach sub in={"tmp";"data";"certs";"portal"} do={
    :local path ($appRoot . "/" . $sub)
    :if ([:len [/file find where name=$path]] = 0) do={
        /file add name=$path type=directory
        :put ("Diretorio criado: " . $path)
    } else={
        :put ("Diretorio preservado: " . $path)
    }
}
:put ("root-dir preservado: " . $rootDir)
:put "Nenhum arquivo foi apagado, sobrescrito ou movido."
:put "Envie os arquivos do portal para usb1-part1/ernestonet/portal antes do script 17."
