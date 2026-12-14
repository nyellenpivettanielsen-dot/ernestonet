# Decisão de arquitetura — ErnestoNet

Atualizada em 14/12/2026. Esta decisão substitui a orientação anterior que exigia volume externo ext4 para runtime.

## Requisito do produto
- O ErnestoNet deve operar diretamente no MikroTik, sem exigir pendrive, microSD, SSD ou outro armazenamento externo.
- Runtime, root-dir, tmpdir, estado, certificados e portal têm como destino pretendido `flash/ernestonet` na NAND interna do E50UG.
- USB/microSD, quando conectado, é opcional e reservado a backup/exportação. A ausência ou remoção da mídia não pode interromper o serviço.

## Limite técnico
- O E50UG tem 128 MB de NAND e 512 MB de RAM. O diagnóstico anterior indicou aproximadamente 104 MiB livres, valor que deve ser medido novamente antes de qualquer tentativa.
- A documentação MikroTik recomenda disco anexado e desaconselha o uso de memória interna para Containers.
- O limite preliminar de 64 MiB livres dos templates não garante espaço para download, extração, atualização e operação estável.
- Portanto, Container na NAND é experimental e permanece bloqueado por padrão. Não habilitar `enableInternalRuntime=YES` antes de teste físico controlado, backup independente e aprovação de espaço, desempenho, desgaste, reboot e restauração.
- Se a NAND não suportar o runtime com segurança, redesenhar o backend para atender ao requisito sem impor armazenamento USB ao cliente.

## Segurança
- Não formatar nem alterar mídia removível automaticamente.
- Não substituir Containers existentes; migração deve ser manual, com backup e rollback.
- Não aceitar pagamentos reais antes da homologação física completa.
- Backup automático em mídia removível ainda não está validado; o script correspondente está bloqueado até que cópia recursiva e restauração sejam testadas.

## Referências
- `docs/LOCAL-CONTAINER-FEASIBILITY.md`
- `docs/USB-RUNTIME-AND-BACKUP-PLAN.md`
- [RouterOS Containers](https://manual.mikrotik.com/docs/containers/)
