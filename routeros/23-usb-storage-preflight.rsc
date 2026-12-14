# DIAGNOSTICO SOMENTE LEITURA do armazenamento USB para ErnestoNet.
# Nao cria diretorios, nao grava, nao formata e nao altera configuracoes.
# Edite mountPoint apenas se /disk print detail mostrar outro mount-point.

:local mountPoint "usb1-part1"
:global enMountPoint
:if ([:typeof $enMountPoint] != "nil") do={ :set mountPoint $enMountPoint }
:put "=== DISCO USB: PREFLIGHT SOMENTE LEITURA ==="
:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={
    :put ("BLOQUEADO: nenhum disco montado em " . $mountPoint)
} else={
    :local diskId [:pick $diskIds 0]
    :local fs [/disk get $diskId fs]
    :local freeBytes [/disk get $diskId free]
    :local totalBytes [/disk get $diskId size]
    :put ("mount-point=" . $mountPoint)
    :put ("filesystem=" . $fs)
    :put ("free-bytes=" . $freeBytes)
    :put ("total-bytes=" . $totalBytes)
    :if ($fs != "ext4") do={
        :put "RESULTADO: NAO APROVADO para root-dir/tmpdir de Container. Requer filesystem Linux compativel; FAT32/exFAT nao aprovados."
    } else={
        :if ($freeBytes < 1073741824) do={
            :put "RESULTADO: ext4 reconhecido, mas menos de 1 GiB livre. Nao fazer pull."
        } else={
            :put "RESULTADO: filesystem e espaco preliminarmente aceitaveis; desempenho, integridade, backup externo e restore ainda precisam ser homologados."
        }
    }
}
:put "ATENCAO: este preflight nao mede velocidade nem IOPS e nao valida a saude fisica do pendrive."
:put "Nenhuma configuracao ou arquivo foi alterado."
