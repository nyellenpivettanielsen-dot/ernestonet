# ErnestoNet

> **Prévia de desenvolvimento — não é instalador de produção.** O projeto está sendo preparado para o MikroTik hEX Refresh E50UG / RouterOS 7.20.8. A GUI Windows ainda executa somente diagnóstico por HTTPS. Ela não instala nem altera o roteador.

O ErnestoNet é um portal cativo para comercialização e gestão de acesso Wi-Fi por pagamento. A arquitetura-alvo mantém o serviço, os dados operacionais e o portal no próprio MikroTik, sem VPS ou banco de dados de aplicação externo.

## Estado verificado

- Branch de integração: `integration/ernestonet-consolidation`.
- PR #12: aberta como Draft, não mesclada em `main`.
- Último commit desta atualização: `888debaba622e405c146dc10e2617a3bc6ac26bf`.
- CI #155 (`d80cdefe25e32162216aa68f2ea39ec234a16be9)): jobs de segurança, construção do payload Container ARMv5, build Windows com o payload embutido e testes .NET concluíram com sucesso.
- O commit seguinte adicionou `go test ./...` e `go vet ./...` ao build do serviço; essa execução precisa terminar antes de considerar essa nova verificação aprovada.
- CI verde valida somente as etapas executadas no pipeline; não substitui teste no E50UG físico.

## Requisitos comerciais

- Plano padrão de R$ 15,00 por 30 dias, com preço e duração configuráveis pelo owner.
- Até três dispositivos por conta.
- Janela inicial de 10 minutos por dispositivo para acessar o portal e concluir a compra.
- Liberação do acesso somente após confirmação server-side do pagamento.
- Mercado Pago Pix e InfinitePay, sujeitos a testes de integração e homologação.
- Owner pode promover administradores com permissões limitadas e acesso gratuito.
- Gerenciamento remoto protegido por WireGuard; não expor painel ou serviços de administração diretamente na WAN.

A presença de código no repositório não significa que o fluxo esteja instalado ou homologado no roteador.

## Instalador Windows — estado da versão 0.2.0

A aplicação em `installer/windows/` é uma GUI WinForms/.NET 8 para Windows 10/11.

O CI #155 comprovou que:
- A imagem do serviço pode ser construída para `linux/arm/v5`.
- O TAR Docker-archive e o manifesto JSON com SHA-256 são produzidos juntos.
- O build Windows recebe esses arquivos e os incorpora como recursos internos do EXE.
- O build do EXE e os testes .NET do avaliador de armazenamento e planejador passaram.

O código `ContainerBundle` valida plataforma, nome e SHA-256 e consegue extrair o payload para staging **no computador Windows**.

**Limite crítico:** a GUI ainda faz somente operações GET no RouterOS. Ela ainda não transfere o TAR, não importa o Container, não executa comandos de configuração, não faz backup/rollback e não ativa o HotSpot. O payload embutido não significa que o Container será instalado automaticamente no roteador.

### Prévia de diagnóstico já publicada

A única release publicada continua sendo a prévia 0.1.0, sem Container embutido e somente para diagnóstico:

- [ErnestoNet.Setup.exe — Release 0.1.0](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/setup-preview-0.1.0-122/ErnestoNet.Setup.exe)
- [SHA256SUMS.txt](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/setup-preview-0.1.0-122/SHA256SUMS.txt)
- [Notas da release](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/tag/setup-preview-0.1.0-122)

O EXE 0.2.0 ainda não foi publicado como release. O artefato de CI #155 é temporário e não é um instalador de produção. Não usar a release 0.1.0 para tentar instalar o ErnestoNet.

## Perfis de armazenamento

O armazenamento externo é opcional. A escolha entre interno e externo depende de medições reais, não de marca.

1. **Interno (sem USB):** só aprovar se capacidade, margem para atualizações, I/O, persistência, reboot e recuperação forem demonstrados.
2. **Externo (USB/SSD):** só aprovar após validar filesystem, espaço, desempenho, estabilidade, montagem no boot e recuperação.

Não formatar, migrar ou mover dados automaticamente. Toda operação que possa sobrescrever dados exige backup independente verificado e confirmação explícita. Consulte [docs/STORAGE-PROFILES.md](docs/STORAGE-PROFILES.md).

## O que ainda falta antes do teste de instalação física

### Implementação sem o MikroTik físico
1. Integrar o inventário RouterOS a modelos tipados e ao planejador; a GUI ainda não usa o planejador para gerar/aplicar plano real.
2. Implementar backup binário/export, cópia independente para o PC e verificação de restauração.
3. Implementar transporte autenticado do pacote embutido até o RouterOS e importação controlada do Container, sem substituir o Container existente por padrão.
4. Implementar máquina de estados, checkpoints, idempotência, logs sanitizados e rollback.
5. Integrar a avaliação de armazenamento à coleta real e à GUI; hoje a avaliação é lógica/offline, não mede o dispositivo.
6. Implementar configuração RouterOS segura e idempotente para recursos ausentes/compatíveis, com bloqueio de conflitos.
7. Testar serviço Go, API, autenticação, pagamentos sandbox e recuperação de falhas.
8. Publicar uma release de teste somente depois que os gates de build e segurança passarem.

### Homologação obrigatória no E50UG físico
1. Validar acesso HTTPS/REST com TLS normal.
2. Medir NAND e USB/SSD sem formatar nem mover dados.
3. Confirmar estado/saúde do Container existente e provar a estratégia de reutilização.
4. Testar backup e restauração, inclusive interrupção durante atualização.
5. Testar rede, HotSpot, DNS/DHCP, portal, sessões e reinicialização.
6. Homologar WireGuard e acesso remoto seguro.
7. Testar gateways em sandbox e fazer testes prolongados de CPU, RAM, armazenamento e sessões.

## Alvo inicial e limites

- Hardware inicial: MikroTik hEX Refresh E50UG.
- RouterOS alvo: 7.20.8 Long-term.
- CPU EN7562CT: usar imagem ARM32v5 para Container.
- Não presumir suporte a outros modelos/versões.
- O Container `ernestonet` já existente deve ser inspecionado e reutilizado se íntegro/compatível. Não recriar, sobrescrever ou apagar automaticamente.
- Não alterar bridges, VETH, NAT, certificados, serviços ou dados existentes sem diagnóstico, backup verificado e plano aprovado.

## Documentação

- [Instalação e estado atual](INSTALAR.md)
- [Perfis de armazenamento](docs/STORAGE-PROFILES.md)
- [Plano de execução sem hardware](docs/OFFLINE-IMPLEMENTATION-ROADMAP.md)
- [Requisitos do instalador](docs/ONE-CLICK-INSTALLER-REQUIREMENTS.md)
- [Máquina de estados](docs/INSTALLER-STATE-MACHINE.md)
- [Pré-diagnóstico físico](docs/PHYSICAL-PREFLIGHT-TEST.md)
- [Plano do pacote 0.2](docs/INSTALLER-V0.2-PLAN.md)
- [PR #12](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/pull/12)

## Política de segurança

- Nunca commitar senhas, tokens, chaves privadas, exports sensíveis ou dados de clientes.
- Não desativar validação TLS.
- Não expor RouterOS REST, WinBox, SSH ou painel administrativo diretamente na WAN.
- Não formatar unidades nem sobrescrever dados automaticamente.
- Não aceitar pagamentos reais antes da homologação física e dos provedores.
- Não tratar CI verde como prova de funcionamento no roteador.
