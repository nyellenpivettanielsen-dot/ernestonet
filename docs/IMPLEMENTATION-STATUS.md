# Estado de implementação — ErnestoNet
Atualizado em 14/12/2026 — branch `feat/resumable-install-orchestrator`, PR #11.

## Decisões de arquitetura
- Alvo inicial: MikroTik E50UG / RouterOS 7.20.8 / ARMv5.
- O usuário definiu que o runtime deve funcionar sem USB, microSD ou SSD externo. A arquitetura em desenvolvimento coloca portal, dados, certificados, root-dir e tmpdir em `flash/ernestonet`; mídia removível fica reservada a backup/exportação opcional.
- **Atenção:** o uso de Container na NAND interna não está homologado e é desaconselhado pela MikroTik. O E50UG tem 128 MB de NAND; o diagnóstico anterior registrou aproximadamente 104 MiB livres. A trava de 64 MiB é apenas um limite preliminar, não prova que exista espaço para pull, extração e operação segura. O Container permanece bloqueado por padrão.
- Plano comercial: R$ 15,00 por 30 dias inicialmente, preço editável pelo owner; até três dispositivos por conta; 10 minutos temporários por MAC para concluir o pagamento.
- Acesso pago somente após confirmação server-side do gateway. Mercado Pago e InfinitePay possuem adaptadores no backend; pagamentos reais ainda não foram homologados no roteador.

## Estado verificado no código/CI
- Portal, cadastro, login, painel do cliente e painel administrativo estão implementados no branch e passam nas verificações automatizadas disponíveis.
- Backend Go com alvo linux/arm/v5 e imagem Docker scratch.
- Mercado Pago Pix e InfinitePay Checkout: fluxos implementados com confirmação server-side; não equivalem a uma transação real testada.
- Dados de gateway cifrados com AES-256-GCM no state.json; pedidos preservam valor/credencial para reconciliação.
- Limite de até três MACs por conta e janela temporária de 10 minutos por MAC implementados no código; comportamento real depende de validar HotSpot/REST no E50UG.
- Instalador assistido com checkpoints não secretos para perfil, NTP e diretórios. A retomada é best-effort, não rollback transacional.
- Templates de diretórios internos, Container interno e detecção de mídia opcional estão no branch.
- A sintaxe de mountlists foi ajustada no template, mas ainda não foi importada/testada no RouterOS físico.
- CI do commit `a6e8fee8af39f849b9efa0556f26d1c36ea6fe6f` passou: validações JavaScript, guarda estática RouterOS, gofmt, testes Go, vet, cross-build ARMv5 e construção da imagem Docker. O workflow de branch não publicou release/tag no GHCR.

## Estado por etapa
| Etapa | Situação real |
|---|---|
| Runtime na flash interna | Estrutura e template preparados; viabilidade do Container na NAND não comprovada. Opt-in permanece NO. |
| USB/microSD para backup | Fluxo inicial documentado; cópia/restauração recursiva ainda não homologada. Não tratar como backup confiável até teste. |
| Instalador com retomada | Implementado no código; checkpoints não são transacionais e RouterOS físico ainda não testado. |
| Configuração mountlists | Ajustada no template e coberta por guarda estática; não validada no E50UG. |
| Testes Go, vet e JavaScript | Aprovados no CI do commit indicado. |
| Cross-build ARMv5 | Aprovado no CI. |
| Construção da imagem Docker | Aprovada no CI; build de branch não publica release GHCR versionada. |
| Instalação no E50UG físico | Pendente. |
| PIX e liberação automática em produção | Pendente de homologação com credenciais e pagamentos reais autorizados. |

## Pendências de homologação
- Medir espaço NAND antes/depois de pull e extração, RAM, CPU, I/O, desgaste, reboot e falha de energia. Se a NAND não suportar com segurança, redesenhar o backend sem tornar USB requisito.
- Confirmar pacote Container e device-mode correspondentes ao RouterOS.
- Validar WAN/LAN, DHCP/PPPoE/VLAN, bridge, NAT, firewall, VETH e REST.
- Confirmar cópia real de todos os arquivos do portal para `flash/ernestonet/portal`; o template 16 apenas cria diretórios.
- Emitir e renovar certificados; validar HotSpot HTTPS e API local.
- Validar WireGuard e isolamento administrativo.
- Testar criação, confirmação, renovação, expiração, reembolso e falhas de gateway.
- Testar backup e restauração integral em mídia separada antes de confiar no procedimento.

## Critério de produção
CI aprovado não significa instalação nem homologação física. A PR #11 permanece draft e não deve ser mesclada como versão de produção antes dos testes de aceitação. Não aceitar pagamentos reais de clientes antes da validação integral no E50UG.