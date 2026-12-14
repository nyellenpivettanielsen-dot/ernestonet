# Backup e restauração — ErnestoNet com mídia removível opcional

## Arquitetura

O ErnestoNet executa em `flash/ernestonet` na NAND interna. Pendrive ou microSD é opcional e usado somente para backup/exportação. Remover a mídia não deve interromper o portal, o backend ou os pagamentos. A NAND do E50UG tem capacidade limitada; uso de Container nela exige homologação porque a MikroTik recomenda disco anexado e desaconselha flash interna para volumes de Container.

## Criar backup opcional

1. Executar `routeros/23-usb-storage-preflight.rsc` para detectar mídia sem gravar nela.
2. Confirmar filesystem, espaço livre e que o dispositivo está gravável.
3. Editar localmente `routeros/06-usb-backup-template.rsc` com label exclusivo e senha forte.
4. Executar o script com permissões RouterOS adequadas, incluindo `sensitive` para backup binário.
5. Conferir os arquivos em `<mount-point>/ernestonet-backups/<label>/`.
6. Copiar o backup para outro local físico e validar integridade. Uma única mídia não é redundância.
7. Guardar senha do backup e DATA_ENCRYPTION_KEY em gerenciador seguro separado.

O backup inclui configuração RouterOS criptografada, data, certificados/chaves e portal. Não inclui rootfs; o Container deve ser recuperado da tag GHCR versionada, após registrar digest e configuração.

## Sem mídia removível

O sistema continua funcionando. Backups podem ser exportados posteriormente quando uma mídia compatível estiver conectada. Não declarar proteção de backup atualizada enquanto não houver cópia externa verificada.

## Restaurar

1. Conectar mídia e executar preflight somente leitura.
2. Conferir label, tamanhos e integridade.
3. Restaurar backup binário somente no mesmo E50UG e após planejar janela de manutenção.
4. Restaurar diretórios `data`, `certs` e `portal` para `flash/ernestonet`, sem sobrescrever dados existentes sem conferência.
5. Recriar rootfs usando imagem/tag imutável do GHCR.
6. Manter a mesma DATA_ENCRYPTION_KEY para abrir dados cifrados existentes.
7. Validar certificados, REST, /healthz, painel, portal, sessões e ledger antes de liberar clientes.

## Limitações

Este procedimento ainda exige homologação física em RouterOS 7.20.8. Não foi testado um restore real. Não aceitar pagamentos reais antes de validar persistência, backup e recuperação.
