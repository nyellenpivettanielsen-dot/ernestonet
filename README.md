# ErnestoNet

> **AVISO DA CONSOLIDAÇÃO:** esta branch é de integração e revisão, não é instalador liberado. A arquitetura do produto prevê dois perfis de runtime: interno (sem USB) e externo (USB/SSD opcional). Ambos exigem validação de capacidade, desempenho, persistência e recuperação no hardware. **Não execute templates de instalação nem aceite pagamentos reais antes da implementação e homologação física dos perfis.** Consulte docs/CONSOLIDATION-DECISIONS.md.

**Portal cativo para venda e gestão de acesso Wi-Fi em MikroTik.** O ErnestoNet reúne cadastro de clientes, pagamentos, provisionamento HotSpot, controle de dispositivos e painel administrativo. A arquitetura-alvo mantém o serviço, o estado da aplicação, o portal e os certificados no próprio MikroTik, sem VPS nem banco de dados de aplicação externo. O runtime local ainda depende de decisão e homologação; USB/microSD deve ser apenas backup opcional.

> **Estado em 13/12/2026:** a branch de integração passou pelo CI automatizado e gerou a pré-release **Candidate 1019**. O código está em fase avançada de integração para o hEX Refresh E50UG / RouterOS 7.20.8, mas o equipamento físico ainda não foi homologado. O Container existente estava parado e sem envlists/mounts no último diagnóstico. **Não utilizar para vender acesso nem receber pagamentos reais antes dos testes de aceitação no MikroTik.**

## Situação atual em resumo

| Área | Estado |
|---|---|
| Portal do cliente e páginas HotSpot | Implementados no repositório; precisam ser instalados e testados no roteador |
| Backend Go local | Implementado e compilado para ARMv5 no CI |
| Mercado Pago Pix | Integração de criação e confirmação server-side implementada; falta homologar com credenciais de teste no equipamento |
| InfinitePay | Checkout, webhook isolado e confirmação server-side implementados; exige teste controlado e conectividade pública para webhook |
| Provisionamento HotSpot | Fluxo implementado após aprovação do pagamento; depende de RouterOS REST, TLS, perfil e Container ativos |
| Plano comercial | Preço, duração e limite de dispositivos configuráveis pelo owner para novas cobranças |
| Administradores | Promoção/rebaixamento pelo owner; administradores promovidos têm acesso gratuito e permissões limitadas |
| Auditoria administrativa | Implementada no backend e no painel; consulta restrita ao owner |
| Backup/restauração | Scripts e procedimento documentados; restauração física ainda não testada |
| WireGuard | Template de configuração disponível; túnel e acesso remoto ainda precisam ser configurados e testados no equipamento |
| Instalador gráfico sem comandos no MikroTik | Ainda não implementado; requisito obrigatório |
| Homologação física | Pendente |

## Funcionalidades implementadas no código

### Portal e clientes
- Cadastro com nome, telefone, e-mail e senha.
- Login e painel do cliente com situação da conta, validade, tempo restante e dispositivos cadastrados.
- Páginas de login, status da conexão e acesso temporário.
- Janela de 10 minutos por dispositivo para abrir o portal e concluir a compra; não é um plano gratuito permanente.
- Até três dispositivos por conta, com controle baseado nas sessões/MACs observados no RouterOS.
- Identificação do aparelho pelo nome informado ou hostname DHCP quando disponível.
- Remoção de dispositivo com revogação de sessão/MAC-cookie no RouterOS.
- MAC-cookie para reconexão de aparelhos pagos, conforme perfil HotSpot configurado.

### Planos e pagamentos
- Plano inicial padrão: **R$ 15,00 por 30 dias**.
- O owner pode alterar no painel o preço, a duração do plano e o limite de dispositivos (até três).
- As novas condições valem para novas cobranças; pedidos existentes preservam o valor e a duração contratados.
- Mercado Pago Pix: criação de cobrança, QR Code/copia e cola e consulta server-side do pagamento.
- InfinitePay Checkout Integrado: criação de link, listener HTTPS separado para webhook e confirmação no endpoint oficial de consulta do provedor.
- O retorno do navegador e o conteúdo isolado de um webhook não são tratados como prova suficiente de pagamento.
- Reconciliação periódica e recuperação de pedidos em estado incerto.
- O backend provisiona/atualiza o usuário HotSpot somente após confirmação do pagamento pelo servidor.
- Expiração, bloqueio e desconexão de contas vencidas são tratados pelo serviço de reconciliação.
- Credenciais de gateway ficam cifradas no estado local do serviço.

**Limites dos provedores:** Mercado Pago deve ser homologado primeiro com credenciais de teste. O Checkout Integrado InfinitePay não oferece sandbox; uma transação real de baixo valor só deve ser feita após a homologação técnica e autorização do proprietário. O webhook InfinitePay usa TCP/8444 e pode não alcançar o MikroTik quando há CGNAT ou ausência de encaminhamento público; o retorno do cliente ao portal permite a confirmação alternativa prevista no código.

### Painel administrativo
- Visão geral de clientes, sessões, pagamentos e estado dos provedores.
- Consulta e bloqueio/liberação de clientes.
- Consulta de dispositivos conectados.
- Histórico e estado de pagamentos.
- Configuração dos gateways e seleção do provedor ativo.
- Configuração de preço, duração e limite de dispositivos.
- Promoção/rebaixamento de administradores pelo owner.
- Administradores promovidos usam sua própria conta, têm acesso gratuito e permissões limitadas; não podem executar ações exclusivas do owner, como alterar gateways e plano.
- Auditoria administrativa local: horário UTC, operador, papel, método, rota, resultado HTTP e IP de origem. O arquivo não registra corpo de requisição, senha, token ou payload de pagamento. A consulta é exclusiva do owner.

### Segurança e operação
- Sessões administrativas individuais com cookie seguro, proteção contra CSRF e rate limit.
- Decoder JSON com limite de tamanho e rejeição de campos inesperados.
- Restrição do serviço REST do RouterOS ao endereço do Container, via HTTPS.
- Revogação de sessões/MAC-cookies quando o acesso é bloqueado ou removido.
- Recomendação operacional: não expor painel, RouterOS REST, WinBox ou SSH diretamente na WAN; usar HTTPS e WireGuard.
- Scripts de preflight, diagnóstico somente leitura, implantação e backup/restauração documentados.

## Arquitetura e alvo de implantação

Alvo inicial:
- **Equipamento:** MikroTik hEX Refresh (E50UG).
- **RouterOS:** 7.20.8 Long-term.
- **Container:** imagem Linux ARMv5, serviço Go.
- **Armazenamento:** arquitetura ainda bloqueada; USB/microSD deve ser somente backup opcional, nunca runtime obrigatório. NAND não homologada.
- **Portas da aplicação:** API/portal em TCP 8443 e listener de webhook InfinitePay em TCP 8444.
- **Rede:** Container conectado à rede local já existente no E50UG; os scripts desta linha foram preparados para preservar a bridge/VETH/NAT existentes, sem recriá-los.

O suporte a outros modelos e versões do RouterOS não deve ser presumido. Cada arquitetura exige build e homologação próprios.

## Diagnóstico mais recente do MikroTik

O último checkpoint compartilhado para o E50UG em 13/12/2026 registrou:

- RouterOS 7.20.8, arquitetura ARM, 512 MB de RAM.
- WAN ether1 com endereço privado 192.168.1.178/24 e gateway upstream 192.168.1.1; IP Cloud atualizado, mas com aviso de NAT.
- LAN bridge em 192.168.88.1/24.
- USB usb1-part1 em ext4, USB 2.0, aproximadamente 3,51 GiB livres no diagnóstico; desempenho e estabilidade ainda não homologados.
- Container `ernestonet` já importado, porém parado, com root-dir `usb1-part1/ernestonet/rootfs-v2`.
- Bridge `br-pix`, VETH `veth-pix`, rede 172.31.255.0/29 e NAT de saída já existentes.
- No último diagnóstico, envlists e mounts do Container estavam vazios; os diretórios de certificados e portal ainda precisavam receber os arquivos.
- Servidor HotSpot ainda não estava ativo; o perfil `plano-30d` e o usuário REST dedicado ainda precisavam ser criados.
- Não havia encaminhamento externo para 8443/8444; serviços API, API-SSL e WWW-SSL estavam desativados.

**Preservação:** não formatar o USB, não apagar o diretório `rootfs-v2`, não recriar `br-pix`/`veth-pix` e não executar o antigo template de rede que duplicaria os recursos existentes. Nenhuma alteração desta etapa foi aplicada fisicamente ao roteador.

Consulte [docs/E50UG-CURRENT-STATE.md](docs/E50UG-CURRENT-STATE.md) e [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) antes de executar qualquer comando no MikroTik.

## Branch, PR e versão candidata

- **Branch de integração:** `fix/e50ug-local-tar-routeros-7208`.
- **PR #7:** aberta como draft contra `main`; ainda não foi mesclada em `main`.
- **PR #9:** auditoria administrativa e preparação para produção, mesclada na branch de integração.
- **Commit atual desta atualização:** será registrado no histórico da branch.

### Candidate 1019

**Pré-release — não utilizar em produção.**

- [Release Candidate 1019](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/tag/candidate-1019-afc8f88)
- [Pacote TAR ARMv5](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/candidate-1019-afc8f88/hotspot-pix-armv5.tar)
- [Checksum SHA-256](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/candidate-1019-afc8f88/SHA256SUMS.txt)
- [Execução CI 1019](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/actions/runs/49180401968)

SHA-256 do TAR publicado:

`9631c72541a6c37f0f6cf9afc7bef7f4c82ddb185e97f0423925a8b374446af3`

O CI desta revisão terminou com sucesso: verificação de JavaScript, guarda de compatibilidade RouterOS, formatação Go, testes unitários, análise estática, compilação ARMv5, construção do arquivo Docker/TAR e publicação da pré-release. Isso comprova os testes automatizados e a geração do pacote, não a instalação ou funcionamento no E50UG físico.

## Documentação

- [Instalação — ponto de entrada](INSTALAR.md)
- [Implantação técnica E50UG](docs/DEPLOYMENT.md)
- [Estado físico do E50UG](docs/E50UG-CURRENT-STATE.md)
- [Preparação para produção e matriz de homologação](docs/PRODUCTION-READINESS.md)
- [Guia do painel administrativo](docs/GUIA-PAINEL-ADMIN.md)
- [Testes de aceitação](docs/ACCEPTANCE-TESTS.md)
- [Backup e restauração USB](docs/USB-BACKUP-RESTORE.md)
- [Requisitos do instalador gráfico automático](docs/ONE-CLICK-INSTALLER-REQUIREMENTS.md)\n- [Plano do instalador automático](docs/PLANO-INSTALADOR-SIMPLES.md)
- [Inventário de branches e decisões](docs/BRANCH-AUDIT.md)
- [Releases](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases)

**Nota:** alguns guias auxiliares ainda estão sendo reconciliados com as alterações mais recentes. Em caso de divergência, confira o código da branch e o documento de estado físico antes de executar instruções no roteador.

## O que falta antes de produção

1. Fazer e verificar backup externo do roteador e dos dados do serviço.
2. Completar os certificados, envlists e mounts do Container local sem substituir o rootfs existente.
3. Iniciar o Container e validar `/healthz`, TLS e RouterOS REST via HTTPS.
4. Configurar e validar HotSpot, DNS/DHCP, portal e perfil `plano-30d`.
5. Testar cadastro, login, trial, MAC-cookie e limite de dispositivos em Android, iOS e Windows.
6. Homologar Mercado Pago com credenciais de teste e confirmar aprovação, pendência, recusa e recuperação.
7. Se InfinitePay for usada, testar o checkout e a confirmação; só depois avaliar webhook externo/CGNAT.
8. Testar provisionamento, renovação, expiração, bloqueio, estorno e recuperação após falha de rede/reboot.
9. Configurar WireGuard e comprovar que a gestão remota não está exposta diretamente à WAN.
10. Fazer backup externo e demonstrar restauração em mídia/ambiente separado.
11. Observar CPU, RAM, USB e logs em teste prolongado.

## Política de segurança

- Não commitar tokens, senhas, chaves privadas, arquivos `.env`, exports sensíveis ou dados de clientes.
- Segredos devem ser configurados localmente no MikroTik/Container ou pelo painel protegido.
- Não publicar TCP 8443, RouterOS REST, WinBox ou SSH na WAN.
- Usar WireGuard para administração remota e limitar as regras de firewall.
- Nunca apagar o último backup válido para liberar espaço.
- Não substituir Container/rootfs ou formatar USB sem backup verificado e plano de rollback.
- Não aceitar pagamentos reais até concluir os testes físicos e a homologação dos provedores.

---

**Objetivo do projeto:** entregar uma solução de hotspot pago que possa ser operada pelo painel, com confirmação de pagamento no servidor e liberação automática pelo MikroTik, mantendo a operação local e protegendo a configuração existente do E50UG.

### Assistente gráfico Windows

Existe agora uma primeira aplicação WinForms/.NET 8 em `installer/windows/`. Ela oferece conexão REST/HTTPS com validação TLS e diagnóstico somente leitura. **Ainda não é o instalador de produção:** não faz alterações no MikroTik e não instala o ErnestoNet. A CI compila a versão Windows x64; a liberação depende dos bloqueadores arquiteturais e dos testes físicos descritos em `docs/ONE-CLICK-INSTALLER-REQUIREMENTS.md`.

### Decisão de runtime e instalador Windows

O assistente gráfico Windows inicial está em `installer/windows/` e permanece em modo de diagnóstico somente leitura. A instalação de produção está bloqueada: o runtime Container existente depende de armazenamento USB, mas o requisito final exige USB apenas como backup opcional; a NAND do E50UG não foi aprovada como volume Container. A decisão e as opções estão em `docs/ARCHITECTURE-DECISION-USB-OPTIONAL.md`. A CI compila o executável Windows x64 e publica um artefato de prévia, não um instalador de produção.

## Perfis de armazenamento

O ErnestoNet foi definido para oferecer **dois perfis de runtime**: interno (sem USB) e externo (USB/SSD opcional). O usuário escolhe Automático, Interno ou Externo; o assistente mede capacidade útil, margem de atualização, I/O, persistência, reboot e recuperação antes de instalar. A recomendação da MikroTik por disco externo orienta a avaliação de desempenho, mas não torna o disco externo obrigatório para todos. Nenhum perfil deve ser presumido compatível sem homologação no modelo/versão. Consulte [docs/STORAGE-PROFILES.md](docs/STORAGE-PROFILES.md).