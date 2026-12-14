# Backup e restauração do ErnestoNet no E50UG

## Estado atual e pré-requisitos

O E50UG usa RouterOS 7.20.8. O USB observado é ext4, montado em usb1-part1, com USB 2.0 e cerca de 3,51 GiB livres. Documentos antigos que diziam FAT32 estavam incorretos. Ext4 atende melhor aos requisitos de rootfs Linux, mas desempenho/estabilidade do USB 2.0 ainda não foram homologados.

O Container local ernestonet já foi importado do TAR hotspot-pix-armv5.tar e usa root-dir rootfs-v2. Não remover o Container, rootfs-v2 ou TAR durante backup/ajuste.

Antes de qualquer operação destrutiva, copie todos os arquivos existentes para outro dispositivo e verifique tamanhos/hashes. Não formatar nem apagar sem autorização explícita.

## Conteúdo do backup

O template routeros/06-usb-backup-template.rsc cria <mount-point>/backups/<backupLabel>/ com:
- router-config.backup: backup binário criptografado e específico deste E50UG;
- data/: inclui state.json, ledger, contas e tokens cifrados;
- certs/: certificados, chave privada TLS e CA REST;
- portal/: arquivos do portal ErnestoNet;
- hotspot-pix-armv5.tar: TAR local usado para reimportar a imagem;
- hotspot-original/: cópia da pasta Hotspot original, se existir.

O rootfs-v2 não é copiado: ele pode ser reconstruído/reimportado a partir do TAR local preservado. A cópia do TAR no backup é essencial para não depender de GHCR na restauração deste Container local.

## Criar backup

1. Confirmar mount-point com /disk print detail.
2. Confirmar filesystem ext4 e espaço com routeros/23-usb-storage-preflight.rsc.
3. Confirmar que ernestonet/data, ernestonet/certs, ernestonet/portal e ernestonet/hotspot-pix-armv5.tar existem.
4. Editar localmente no template 06 mountPoint, backupLabel exclusivo e backupPassword forte. Nunca commitar valores reais.
5. Executar manualmente com permissões RouterOS adequadas, incluindo sensitive para o backup binário.
6. Conferir no /file print detail a existência e os tamanhos de router-config.backup, data, certs, portal e TAR.
7. Copiar a pasta inteira para outro dispositivo/computador. Verificar hashes e tamanhos fora do roteador. A cópia no mesmo pendrive não protege contra defeito/perda dele.
8. Guardar DATA_ENCRYPTION_KEY e senha do backup em gerenciador seguro/local separado. Sem a chave de cifragem, os dados do state não podem ser decifrados.
9. Apagar do RouterOS as cópias editadas dos templates 06, 10 e 18 após uso, pois podem conter segredos.

Não agendar backups automáticos até validar criação, cópia externa, integridade e restauração.

## Restaurar no mesmo E50UG

1. Desconectar o roteador Wi-Fi e manter um computador conectado por cabo ao MikroTik.
2. Conectar o volume ext4 e confirmar que o backup contém todos os arquivos listados acima.
3. Restaurar o backup binário pelo WinBox (System → Backup → Load), informando a senha. O roteador reiniciará.
4. Reconectar e conferir RouterOS, device-mode, pacote Container, discos, VETH, bridge, IPs, firewall e Hotspot.
5. Restaurar data/, certs/, portal/ e hotspot-pix-armv5.tar para usb1-part1/ernestonet/, sem sobrescrever arquivos sem confirmar.
6. Se necessário, reimportar o TAR local usando o procedimento de importação de imagem validado para RouterOS 7.20.8; não criar um Container remoto GHCR por engano.
7. Reconfigurar envlists/mounts do Container local com routeros/18-create-local-container-template.rsc, mantendo DATA_ENCRYPTION_KEY original. Não gerar nova chave para um state.json antigo.
8. Confirmar certificados IP Cloud/ACME e CA REST. Se necessário, reexportar certificados com o script 14 e validar a renovação.
9. Confirmar scheduler de renovação e caminhos dos arquivos.
10. Iniciar o Container com script 19 e verificar /healthz, /admin/login, portal, autenticação, sessões e consulta de pagamento.
11. Manter clientes sem acesso pago até concluir testes e confirmar dados persistidos.

## Restaurar em outro roteador

Não carregar backup binário de um E50UG em outro modelo/dispositivo sem procedimento de migração validado. Certificados, identidade, endereços, interface lists, MAC binding, VETH, DHCP e WAN podem divergir. Reconfigurar a topologia, emitir certificados apropriados e restaurar somente dados de aplicação após revisão.

## Limitações e segurança

- Este procedimento e os templates ainda não foram testados em uma restauração física.
- O backup contém dados pessoais, tokens cifrados e chave privada TLS; proteja fisicamente o dispositivo.
- A unidade que hospeda runtime e backup é um ponto único de falha; mantenha segunda cópia desconectada.
- O backup binário é específico deste roteador.
- Não desligar o roteador imediatamente após transações; aguardar persistência e gravações pendentes.
