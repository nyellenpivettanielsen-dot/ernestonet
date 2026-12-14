# Backup e restauração — ErnestoNet com mídia removível opcional

## Arquitetura

O ErnestoNet executa em `flash/ernestonet` na NAND interna. Pendrive ou microSD é opcional e usado somente para backup/exportação. Remover a mídia não deve interromper o portal, o backend ou os pagamentos. A NAND do E50UG tem capacidade limitada; uso de Container nela exige homologação porque a MikroTik recomenda disco anexado e desaconselha flash interna para volumes de Container.

## Estado do backup automático

O template `routeros/06-usb-backup-template.rsc` está deliberadamente bloqueado: a cópia recursiva de diretórios e a restauração ainda não foram testadas no E50UG/RouterOS 7.20.8. Não o execute nem considere que existe backup automatizado. O preflight `routeros/23-usb-storage-preflight.rsc` é somente leitura e apenas identifica mídia removível.

Até a publicação de uma versão homologada, mantenha uma cópia independente da configuração e dos dados por procedimento manual verificado, incluindo a chave necessária para descriptografar o estado. Não confie em uma cópia única no mesmo roteador.

## Sem mídia removível

O runtime deve continuar funcionando sem mídia removível. A ausência de USB/microSD não desativa portal nem pagamentos. O backup automático opcional ainda está pendente de implementação e homologação.

## Restaurar

1. Conectar mídia e executar preflight somente leitura.
2. Conferir label, tamanhos e integridade.
3. Restaurar backup binário somente no mesmo E50UG e após planejar janela de manutenção.
4. Restaurar diretórios `data`, `certs` e `portal` para `flash/ernestonet`, sem sobrescrever dados existentes sem conferência.
5. Recriar rootfs usando imagem/tag imutável do GHCR.
6. Manter a mesma DATA_ENCRYPTION_KEY para abrir dados cifrados existentes.
7. Validar certificados, REST, /healthz, painel, portal, sessões e ledger antes de liberar clientes.

## Limitações

A restauração real ainda não foi homologada. Não aceitar pagamentos reais antes de validar persistência, backup e recuperação.
