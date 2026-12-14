# Armazenamento interno e backup removível opcional — ErnestoNet

## Decisão arquitetural

O ErnestoNet deve funcionar sem pendrive, microSD, SSD ou qualquer armazenamento externo. O runtime, rootfs, tmpdir, dados, certificados e portal ficam em `flash/ernestonet` na NAND interna do E50UG. Mídia removível, quando detectada, serve somente para backup/exportação e pode ser retirada sem interromper o serviço.

## Limitação técnica importante

O E50UG possui 128 MB NAND e 512 MB RAM. O preflight anterior do equipamento indicou aproximadamente 104 MiB livres, valor que precisa ser confirmado no próprio RouterOS antes de qualquer pull. A MikroTik recomenda disco anexado com pelo menos 100 MB/s sequenciais e 10 mil IOPS e diz para evitar volumes de Container na memória interna. Portanto, a arquitetura interna é a meta solicitada, mas ainda não está homologada: o teste precisa medir espaço antes/depois da extração, I/O, uso de CPU/RAM, persistência após reboot e comportamento sob carga. O limite inicial de 64 MiB livres é apenas uma trava de segurança, não garantia de viabilidade.

Fontes oficiais: https://manual.mikrotik.com/docs/containers/ e https://manual.mikrotik.com/hardware/hex-refresh/.

## Layout local

```text
flash/ernestonet/
  rootfs/     # root-dir do Container
  tmp/        # pull/extracao
  data/       # estado e ledger persistentes
  certs/      # certificados/chaves
  portal/     # arquivos do HotSpot
  backups/    # staging local curto, se necessário
```

## Mídia removível opcional

O script `routeros/23-usb-storage-preflight.rsc` apenas detecta discos montados e informa filesystem/espaço. Não grava, formata ou altera nada. O script `routeros/06-usb-backup-template.rsc` copia backup RouterOS protegido e diretórios de dados/certificados/portal para uma mídia detectada. A mídia deve estar gravável e ter espaço suficiente; FAT32 pode servir para arquivos de backup pequenos, mas o tamanho máximo por arquivo e as características do filesystem devem ser respeitados. O script não escolhe ou formata mídia automaticamente.

Sem USB/microSD, nenhuma funcionalidade do portal ou Pix deve ser desativada. Backup local na mesma NAND não substitui cópia externa desconectada.

## Segurança

- Nunca formatar, particionar, limpar ou mover arquivos de mídia automaticamente.
- Nunca usar mídia removível como root-dir/tmpdir.
- Nunca depender dela para iniciar o Container.
- Validar backup e restauração antes de produção.
- Não armazenar segredos no GitHub/chat.
- Se a mídia for removida, manter o serviço operando e registrar que o último backup externo não está disponível.

## Status

Templates e documentação atualizados para o modelo interno + backup opcional. A execução do Container na NAND ainda depende de homologação física do E50UG; a recomendação oficial da MikroTik é evitar Container na memória interna.
