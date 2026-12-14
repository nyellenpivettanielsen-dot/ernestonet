# Armazenamento e backup — ErnestoNet / E50UG

> **Decisão atual:** o USB descrito abaixo é somente o estado físico histórico da instalação anterior. Ele não está aprovado como runtime e não pode ser obrigatório no produto final. O root-dir atual no USB é uma dependência que precisa ser removida por uma arquitetura aprovada, não por migração automática para NAND. Consulte [ARCHITECTURE-DECISION-USB-OPTIONAL.md](ARCHITECTURE-DECISION-USB-OPTIONAL.md).

## Diagnóstico físico mais recente

- Kingston DataTraveler G3, USB 2.0.
- Partição usb1-part1, filesystem **ext4** (documentos antigos que diziam FAT32 estavam incorretos).
- Aproximadamente 3,51 GiB livres no último diagnóstico; montada em leitura/escrita.
- Bad blocks reportados: 0,1%.
- Diretórios existentes: usb1-part1/ernestonet/{certs,portal,rootfs-v2,tmp,data}.
- TAR local usb1-part1/ernestonet/hotspot-pix-armv5.tar, aproximadamente 6,4 MiB.
- Container ernestonet já importado, parado, root-dir rootfs-v2, sem mounts/envlists.
- Backups preexistentes no USB devem ser preservados; não apagar nem sobrescrever.

## Avaliação

O filesystem ext4 é compatível com os requisitos Linux de rootfs melhor que FAT32. Contudo, o barramento USB 2.0 limita a velocidade teórica a 480 Mbit/s (60 MB/s, antes de overhead), abaixo da recomendação de desempenho da MikroTik para armazenamento de Containers. O estado atual é **ext4 reconhecido, mas desempenho/estabilidade ainda não homologados**. Não classificar a unidade como aprovada para produção sem medir leitura/escrita, IOPS, estabilidade sob carga, reboot e recuperação.

A NAND de 128 MB tem cerca de 104 MiB livres no diagnóstico; não usar NAND como root-dir, tmpdir ou volume de dados.

## Layout já existente / esperado

~~~text
usb1-part1/
  ernestonet/
    certs/
    portal/
    rootfs-v2/                # root-dir existente; preservar
    tmp/
    data/
    hotspot-pix-armv5.tar     # imagem local já importada
    refresh-api-cert.rsc      # script de renovação após configurar
  backups/
    <data>/
      router-config.backup
      data/
      certs/
      portal/
      hotspot-pix-armv5.tar
~~~

Não criar um novo diretório rootfs nem substituir rootfs-v2. Os templates 16/18 foram adaptados para a estrutura existente.

## Backup

Backup na mesma unidade protege contra alguns erros lógicos, mas não contra perda/defeito físico do próprio USB. Portanto:
1. manter cópia local se houver espaço;
2. copiar backup completo para outro dispositivo físico/computador;
3. verificar tamanhos e hashes fora do MikroTik;
4. guardar DATA_ENCRYPTION_KEY, senha do backup e credenciais de recuperação em gerenciador seguro separado;
5. testar restauração em procedimento controlado;
6. nunca versionar state.json, certificados privados, tokens, senha REST ou export sensível.

O script routeros/06-usb-backup-template.rsc inclui estado, certificados, portal, TAR local e backup binário RouterOS protegido. Não copia rootfs-v2; a imagem pode ser reimportada a partir do TAR preservado. Confirmar restauração antes de produção.

## Scripts

- routeros/23-usb-storage-preflight.rsc: leitura somente; verifica filesystem/espaço, não mede desempenho.
- routeros/16-create-local-directories-template.rsc: preserva rootfs-v2/TAR e cria somente diretórios de dados ausentes.
- routeros/18-create-local-container-template.rsc: configura o Container local existente; não faz pull, não recria root-dir.
- routeros/06-usb-backup-template.rsc: backup local e instrução de cópia externa.

## Restrições

- Não formatar, particionar, limpar ou apagar o USB.
- Não executar teste de escrita destrutivo sem cópia externa verificada e autorização explícita.
- Não puxar outra imagem nem substituir rootfs-v2.
- Não tratar backup na mesma unidade como redundância.
- Se o pendrive falhar em desempenho/estabilidade, usar SSD externo adequado e migrar com backup/rollback testados.

**Status: ext4 e TAR/container local confirmados; unidade ainda sem homologação de desempenho/estabilidade e sem cópia independente confirmada.**

## Atualização da política de produto — dois perfis

O armazenamento externo é **opcional**, não obrigatório. O ErnestoNet terá os perfis:
- Interno (sem USB): runtime e dados persistentes no armazenamento interno, se o perfil passar dimensionamento, margem de atualização, I/O, persistência, reboot e restauração.
- Externo (USB/SSD): runtime e dados na unidade escolhida, se filesystem, espaço, throughput/IOPS, estabilidade e montagem no boot forem aprovados.

O estado físico listado acima é histórico e não deve ser usado como requisito para todos os clientes. Não usar automaticamente o Kingston existente nem presumir que NAND está aprovada. O assistente detecta as duas opções, mostra medições e permite escolher. Nunca formata ou move root-dir automaticamente. Consulte [STORAGE-PROFILES.md](STORAGE-PROFILES.md).