# Inventário de branches e decisão de integração — ErnestoNet

Revisão em 13/12/2026. Base de comparação: `main`. Esta revisão não mescla PRs e não apaga branches.

## Situação encontrada

| Branch | Relação com main | Conclusão |
|---|---:|---|
| `main` | base | Referência publicada; preservada. |
| `fix/e50ug-local-tar-routeros-7208` | 116 commits à frente, 0 atrás | Linha principal recomendada para finalizar Container/TAR local no E50UG. Contém os hardenings de API, MAC-cookie e checkpoint do hardware. |
| `feature/admin-roles-remote-access` | divergente, histórico legado | PR #3 foi mesclada na cadeia da PR #2/#5. Não mesclar novamente; manter como referência histórica. |
| `feature/ernestonet-device-registry` | divergente, histórico legado | PR #2 foi mesclada. Funcionalidades de portal/dispositivos já estão na base. |
| `feature/usb-runtime-backup-plan` | divergente, histórico legado | PR #4 foi mesclada. Seu plano antigo de NAND/FAT32 não corresponde ao estado corrigido do E50UG; não reutilizar essa implantação. |
| `feature/routeros-native-pix-foundation` | divergente, PR #1 aberta/draft | Base antiga de fundação Pix, com decisões antigas de runtime e trial. Não mesclar em bloco. |
| `integration/pikro-hotspot-ops` | 58 commits à frente, 0 atrás | Tem diagnóstico somente leitura e protótipos de Orders API/webhook assinado do Mercado Pago. Reaproveitar só após validação compatível com o gateway já configurado. |
| `architecture/native-routeros-only` | 43 commits à frente, 0 atrás | Contém auditoria e prova não destrutiva úteis; a migração 100% nativa está bloqueada pela ausência documentada de endpoints HTTP dinâmicos. Não substituir o backend local. |
| `audit/fix-e50ug-routeros-7208` | 3 commits à frente, 0 atrás, sem diff de arquivo | Checkpoint/auditoria histórica; suas conclusões relevantes já foram incorporadas nos docs da linha principal. |

## PRs

- PR #2: mesclada. Integração central do portal/serviço.
- PR #3: mesclada na branch de integração anterior; papéis administrativos preservados.
- PR #4: mesclada na branch de integração anterior; plano USB antigo deve ser lido como histórico.
- PR #5: mesclada; papéis administrativos reaproveitados na base final.
- PR #6: fechada sem merge; auditoria do E50UG foi usada para corrigir os documentos atuais.
- PR #7: aberta/draft; é a candidata para concluir o deployment atual do TAR/Container local. As proteções novas de API/CSRF/JSON/rate-limit estão nesta branch.
- PR #8: aberta/draft; pesquisa de migração nativa. Manter como documento técnico, sem mesclar como runtime.

## Regras de integração adotadas

1. Não fazer merge automático de branches divergentes ou de PRs antigas já mescladas.
2. Manter `fix/e50ug-local-tar-routeros-7208` como branch de implantação, preservando `main`.
3. Não voltar ao runtime NAND nem ao plano USB antigo. O estado observado é Container local já importado, root-dir `rootfs-v2`, volume USB ext4 e rede `br-pix/veth-pix` existente. Não recriar a rede.
4. Manter a política de confirmação server-side de pagamentos; o navegador e webhooks não verificados nunca liberam acesso.
5. Não trocar Mercado Pago `/v1/payments` por `/v1/orders` sem feature flag, credenciais habilitadas, testes reais de sandbox e migração de dados. O protótipo da branch de integração não foi integrado.
6. A auditoria RouterOS nativo permanece um estudo de viabilidade; scripts 30/31 são provas somente leitura/outbound e não substituem a API do Container.
7. Não copiar código de projetos externos sem revisar licença, diff e compatibilidade; a contribuição HotSpot externa ainda não teve seu diff verificado.

## Diagnóstico operacional

Foi adicionado `routeros/26-readonly-operational-diagnostics.rsc`, um relatório somente leitura para reunir versão, recursos, disco, Container/mounts, interfaces, HotSpot, DHCP, WireGuard, firewall, DNS e IP Cloud. A saída pode conter topologia e identificadores de clientes; revisar e mascarar antes de compartilhar. O workflow verifica estaticamente a presença do script e uma guarda básica contra comandos de alteração.

## Melhorias verificadas na branch de implantação

- Mesmo-Origin central para POST/PUT/PATCH/DELETE administrativos autenticados (proteção CSRF).
- Decoder JSON comum com limite de bytes, rejeição de campos desconhecidos e de valores JSON adicionais.
- Rate-limit com tabela limitada a 4096 identidades, limpeza de entradas expiradas e recusa segura quando saturada.
- Revogação de sessão e MAC-cookie ao remover dispositivo, bloquear ou vencer conta.
- Guardas de CI para RouterOS 7.20.8 e para o perfil trial não persistente.

## Validação automatizada mais recente observada

No commit `4a3ed56ad8b0b4e9df7419b071fe6f32c763573a`, workflow `local-service-ci` terminou com sucesso: JavaScript, compatibilidade estática RouterOS, testes Go com race detector, go vet, cross-build ARMv5 e conversão TAR Docker. Artifact `hotspot-pix-armv5-docker-archive` gerado (5.558.570 bytes; SHA-256 `651485f81076c094cfc4f6a43922deee8b8e9f3598b5a47000f9d09ac31e56c6`).

Esse artefato é um build de CI de branch; não se deve instalá-lo no roteador sem concluir revisão de configuração, backup, compatibilidade física e homologação. O E50UG não foi alterado por esta revisão.

## O que permanece pendente

- Teste físico de Container/HTTPS/REST, persistência do MAC-cookie e reboot no RouterOS 7.20.8.
- Confirmação dos certificados/mounts e firewall do E50UG.
- Homologação Mercado Pago sandbox e InfinitePay (sem sandbox; exige autorização para compra real de baixo valor).
- Testes de renovação, estorno, bloqueio, três aparelhos, quarto aparelho, restauração USB e perda de energia.
- Revisão final da automação de release: build de PR deve continuar sem publicar release/tag/GHCR. Publicação somente com tag/release aprovada.

## Decisão

A linha de trabalho é a branch `fix/e50ug-local-tar-routeros-7208`. As outras branches ficam preservadas como histórico ou pesquisa. O objetivo não é acumular funcionalidades, mas concluir uma única versão estável e instalável.
