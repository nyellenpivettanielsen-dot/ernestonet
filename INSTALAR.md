# Instalar o ErnestoNet

> **Ainda não há instalador liberado para o usuário final.** O instalador gráfico automático está em desenvolvimento. Não é necessário — nem será exigido — que o cliente abra o Terminal do MikroTik, digite comandos ou importe arquivos RSC para instalar o produto final.

## Como será a instalação

A experiência final será feita por um assistente gráfico no computador (primeiro alvo: Windows 10/11):

1. Baixar e abrir o instalador oficial do ErnestoNet.
2. Conectar o computador ao MikroTik pela rede local.
3. Selecionar o roteador detectado ou informar seu endereço.
4. Informar as credenciais de administração no próprio assistente.
5. Revisar o diagnóstico, o backup e as alterações planejadas.
6. Confirmar a instalação e acompanhar o progresso.
7. Ao concluir, abrir o painel ErnestoNet para configurar o negócio.

O assistente executará automaticamente as etapas suportadas: verificação de compatibilidade, backup, download autenticado, preparação, configuração, transferência integral do portal, certificados, serviço, HotSpot, validações e recuperação. O usuário não deverá colar comandos no MikroTik.

Se o serviço de gerenciamento seguro necessário estiver desativado, o assistente explicará uma ação gráfica mínima no WinBox. Nunca usará Telnet, desativará validação TLS ou contornará autenticação.

## Bloqueio atual do E50UG

O produto oferecerá dois perfis: armazenamento interno (sem USB) e armazenamento externo (USB/SSD opcional). O assistente detectará e medirá ambos, apresentará Automático / Interno / Externo e validará espaço, margem de atualização, I/O, persistência, reboot e restauração. A recomendação de disco externo da MikroTik orienta desempenho e homologação, mas não torna o disco obrigatório para todos. O modo interno deve ser implementado e qualificado no E50UG; o modo externo também exige qualificação do dispositivo escolhido.

A branch de consolidação ainda é de revisão e os scripts técnicos existentes não são um instalador final. A versão atual do assistente é somente diagnóstico e não aplica a seleção de armazenamento.

## Requisitos do produto

- MikroTik hEX Refresh E50UG / RouterOS 7.20.8 é o primeiro alvo de homologação.
- Plano padrão: R$ 15,00 por 30 dias.
- Preço e duração configuráveis pelo owner no painel.
- Até três dispositivos por conta.
- Acesso temporário de 10 minutos para abrir o portal e concluir a compra.
- Liberação somente após confirmação server-side do pagamento.
- Administradores promovidos pelo owner têm acesso gratuito e permissões limitadas.
- Gerenciamento remoto por WireGuard, sem expor administração diretamente na WAN.
- Serviço e dados do negócio permanecem no MikroTik; sem VPS ou banco de dados de aplicação externo.

## Segurança

- Nunca formatar mídia, resetar o roteador ou apagar configurações existentes.
- Não substituir Container, rootfs, bridge, VETH, NAT, certificados ou dados sem backup verificado e rollback.
- Releases imutáveis, assinatura/checksum e validação HTTPS.
- Senhas, tokens e chaves privadas ficam localmente e nunca são publicados no GitHub ou escritos em logs.
- Se houver incompatibilidade ou estado desconhecido, o assistente para e explica.

## Documentação técnica

- [Requisitos do instalador gráfico automático](docs/ONE-CLICK-INSTALLER-REQUIREMENTS.md)
- [Plano do instalador automático](docs/PLANO-INSTALADOR-SIMPLES.md)
- [Estado atual do E50UG](docs/E50UG-CURRENT-STATE.md)
- [Decisões da consolidação](docs/CONSOLIDATION-DECISIONS.md)
- [Testes de aceitação](docs/ACCEPTANCE-TESTS.md)
- [Releases](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases)

**Não use Candidate ou pré-release para vender acesso ou receber pagamentos reais.** A instalação e os pagamentos só serão liberados após homologação física completa.

## Assistente gráfico — versão inicial

O repositório contém uma primeira aplicação Windows em `installer/windows/`, limitada a diagnóstico somente leitura via REST/HTTPS. Ela não instala nem altera o MikroTik. Para construir em Windows com .NET 8, consulte `installer/windows/README.md`. A instalação automática completa permanece em desenvolvimento até implementar e homologar os perfis interno e externo.
