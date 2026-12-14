# ErnestoNet — decisões da consolidação

Branch de trabalho: integration/ernestonet-consolidation.
Base: HEAD da PR #7 (17d74eeab92bb00dc07d6b469a16156c9f103a2a).
Objetivo: integrar componentes compatíveis, preservar as PRs de origem e não mesclar branches inteiras às cegas.

## Matriz de aproveitamento

| Origem | Aproveitado nesta branch | Não portado / motivo |
|---|---|---|
| PR #7 | Base operacional E50UG, Container existente ernestonet, scripts que preservam bridge/VETH/rootfs e rede existente | Runtime USB ext4 não cobre perfil interno sem USB; manter os dois perfis (interno e externo opcional) na arquitetura final. |
| PR #8 | Auditoria somente leitura, prova JSON/HTTPS outbound e análise do limite de endpoints HTTP nativos | Migração integral para RouterOS nativo não resolve endpoints dinâmicos de cadastro/pagamento. |
| PR #10 | Projeto do instalador assistido, validação de pré-requisitos, geração local de segredos e guardas de segurança foram revisados | Bootstrap referencia branch mutável e runtime USB; PowerShell altera placeholders incompatíveis com a PR #7. Não copiar sem reescrita. |
| PR #11 | Checkpoints retomáveis foram analisados; semântica de estado não secreto documentada como padrão futuro | Instalador prepara NAND com limiar de 64 MiB que não comprova viabilidade; altera armazenamento e não transfere portal completo. Não portar seu runtime. |

## Invariantes de segurança

- Não apagar, recriar, importar por cima ou reiniciar automaticamente o Container existente.
- Não substituir rootfs-v2, bridge br-pix, VETH veth-pix, NAT, certificados ou diretório HotSpot ativo.
- Não formatar discos nem mover dados.
- Não expor REST, WinBox, SSH ou painel diretamente na WAN.
- Não versionar tokens, senhas, chaves privadas ou arquivos locais de configuração.
- Não liberar acesso pago sem confirmação server-side do provedor.
- Não mudar html-directory antes de transferir e validar integralmente todos os arquivos do portal.
- Não habilitar runtime NAND nem impor USB como runtime sem decisão arquitetural e homologação.

## Checkpoints: regra de integração

O futuro instalador deve manter estado não secreto e granular, por etapa: preflight, perfil HotSpot, NTP, armazenamento aprovado, certificados, portal staged, backend preparado, rede validada e aceitação. Cada etapa só pode ser marcada como concluída depois de verificar o resultado no equipamento. Reexecução deve ser idempotente; checkpoint não é rollback. Erro interrompe etapas dependentes, preserva o estado anterior e permite retomada. Nenhum segredo entra no arquivo de checkpoint.

A implementação atual da PR #11 cobre apenas perfil, NTP e diretórios; não representa instalação completa nem rollback transacional.

## Estado desta branch

Esta branch incorpora os dois scripts não destrutivos da PR #8 e a documentação de decisão. Não declara que o instalador one-click está pronto. Os dois perfis de armazenamento foram definidos. A implementação do provisionamento e a homologação física de cada perfil continuam pendentes.
