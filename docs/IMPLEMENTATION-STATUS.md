# Estado de implementação — ErnestoNet

Atualizado em 14/12/2026 — branch `feat/resumable-install-orchestrator`, PR #11.

## Decisões de arquitetura
- Alvo inicial: MikroTik E50UG / RouterOS 7.20.8 / ARMv5.
- Requisito do produto: runtime no próprio MikroTik, sem dependência de USB/microSD/SSD externo. Portal, dados, certificados, root-dir e tmpdir estão planejados em `flash/ernestonet`; mídia removível é apenas backup/exportação opcional.
- **Atenção:** Container na NAND interna não está homologado e é desaconselhado pela MikroTik. O E50UG tem 128 MB de NAND; diagnóstico anterior registrou aproximadamente 104 MiB livres. A trava de 64 MiB é apenas preliminar, não garante espaço para pull, extração, logs, atualizações ou operação segura. Opt-in permanece `NO`.
- Plano comercial: R$ 15,00 por 30 dias inicialmente, preço editável pelo owner; até três dispositivos por conta; 10 minutos temporários por MAC para concluir pagamento.
- Acesso pago somente após confirmação server-side do gateway. Mercado Pago e InfinitePay têm adaptadores no backend; pagamentos reais ainda não foram homologados no roteador.

## Validação automatizada no HEAD da PR
- Commit verificado: `f88630ab272c4559a14008b2941a669a5f357feb`.
- GitHub Actions run `49184898498`: **success**.
- Etapas aprovadas: verificação de arquivos/sintaxe JavaScript, guarda estática RouterOS, gofmt, testes Go, análise estática/go vet, cross-build ARMv5, configuração Buildx e build/conversão da imagem ARMv5.
- O workflow de CI constrói e anexa artefato ao run; isso não equivale a publicar uma release versionada no GHCR.

## Estado por etapa
| Etapa | Situação real |
|---|---|
| Runtime na flash interna | Estrutura e template preparados; viabilidade do Container na NAND não comprovada. Opt-in permanece NO. |
| USB/microSD para backup | Detecção somente leitura; script de backup automático está bloqueado. Cópia/restauração recursiva não homologadas. |
| Instalador com retomada | Checkpoints não secretos para perfil, NTP e diretórios; best-effort, não rollback transacional; não testado no RouterOS físico. |
| Cópia automática do portal via Terminal | Pendente; hoje o instalador não transfere todos os arquivos do portal para a flash. |
| Configuração mountlists | Ajustada no template e coberta por guarda estática; ainda não importada/testada no E50UG. |
| Testes Go, vet e JavaScript | Aprovados no CI do HEAD `f88630a`. |
| Cross-build ARMv5 e Docker build | Aprovados no CI do HEAD `f88630a`. |
| Instalação no E50UG físico | Pendente. |
| PIX e liberação automática em produção | Pendente de homologação com credenciais e pagamentos reais autorizados. |

## Pendências de homologação
- Medir espaço NAND antes/depois de pull e extração, RAM, CPU, I/O, desgaste, reboot, perda de energia e recuperação. Se a NAND não suportar com segurança, redesenhar o backend sem tornar USB requisito.
- Confirmar pacote Container e device-mode correspondentes ao RouterOS.
- Validar WAN/LAN, DHCP/PPPoE/VLAN, bridge, NAT, firewall, VETH e REST.
- Automatizar transferência do portal via `/tool fetch` no Terminal, com verificação de integridade e sem sobrescrever páginas existentes.
- Emitir e renovar certificados; validar HotSpot HTTPS e API local.
- Validar WireGuard e isolamento administrativo.
- Testar criação, confirmação, renovação, expiração, reembolso e falhas de gateway.
- Homologar backup/restauração integral em mídia separada antes de confiar no procedimento.

## Critério de produção
CI aprovado não significa instalação nem homologação física. A PR #11 permanece Draft e não deve ser tratada como versão de produção antes dos testes de aceitação. Não aceitar pagamentos reais de clientes antes da validação integral no E50UG.
