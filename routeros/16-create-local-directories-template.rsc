# Prepara a estrutura do ErnestoNet no armazenamento externo ext4.
# RouterOS 7.20.8 / hEX Refresh. Nao formata, apaga ou sobrescreve arquivos.
# O appliance auditado ja tem root-dir em rootfs-v2. Este script nao recria nem renomeia esse root-dir.
# O volume Kingston e USB 2.0; desempenho e estabilidade exigem homologacao.

:local mountPoint "usb1-part1"
:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={ :error ("Disco nao montado em " . $mountPoint) }
:local diskId [:pick $diskIds 0]
:local fs [/disk get $diskId fs]
:if ($fs != "ext4") do={ :error ("Filesystem incompativel: " . $fs . ". Necessario ext4; nenhuma alteracao feita.") }
:local freeBytes [/disk get $diskId free]
:if ($freeBytes < 1073741824) do={ :error "Menos de 1 GiB livre. Preserve margem; nenhuma alteracao feita." }

:local appRoot ($mountPoint . "/ernestonet")
:local dirs {"tmp";"data";"certs"}
:if ([:len [/file find where name=$appRoot]] = 0) do={ /file add name=$appRoot type=directory }
:foreach sub in=$dirs do={
    :local path ($appRoot . "/" . $sub)
    :if ([:len [/file find where name=$path]] = 0) do={ /file add name=$path type=directory }
}
# rootfs-v2 already exists on the appliance; fail closed if absent rather than create an empty replacement.
:if ([:len [/file find where name=($appRoot . "/rootfs-v2")]] = 0) do={ :error "rootfs-v2 ausente; nao crie um novo root-dir sem revisar o Container." }
:if ([:len [/file find where name=($appRoot . "/portal")]] = 0) do={ /file add name=($appRoot . "/portal") type=directory }

:put ("Estrutura verificada em " . $appRoot)
:put ("root-dir existente: " . $appRoot . "/rootfs-v2")
:put ("tmpdir: " . $appRoot . "/tmp")
:put ("dados: " . $appRoot . "/data")
:put ("certificados: " . $appRoot . "/certs")
:put ("portal: " . $appRoot . "/portal")
:put "Carregue os arquivos do portal e valide /file print detail. Nenhum arquivo foi apagado."
