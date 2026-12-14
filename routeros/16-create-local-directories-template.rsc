# PREPARA a estrutura local do ErnestoNet na NAND interna do E50UG.
# USB/microSD nao e requisito de execucao. Nenhum disco removivel e alterado.
:local appRoot "flash/ernestonet"
:local free [/system resource get free-hdd-space]
:if ([:len [/file find where name="flash"]] = 0) do={ :error "Diretorio flash interno nao encontrado; interrompendo sem alterar discos." }
:if ($free < 67108864) do={ :error ("Espaco interno insuficiente: " . $free . " bytes livres; minimo operacional 64 MiB.") }
:local dirs {"rootfs";"tmp";"data";"certs";"portal";"backups"}
:foreach sub in=$dirs do={
    :local path ($appRoot . "/" . $sub)
    :if ([:len [/file find where name=$path]] = 0) do={
        :if ([:len [/file find where name=$appRoot]] = 0) do={ /file add name=$appRoot type=directory }
        /file add name=$path type=directory
    }
}
:if ([:len [/file find where name=($appRoot . "/portal")]] = 0) do={ /file add name=($appRoot . "/portal") type=directory }
:put ("Estrutura local preparada em " . $appRoot)
:put ("root-dir=" . $appRoot . "/rootfs")
:put ("tmpdir=" . $appRoot . "/tmp")
:put "USB/microSD nao utilizado para runtime. Midia removivel sera apenas backup opcional."
