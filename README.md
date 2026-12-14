# ErnestoNet

> **Prévia de desenvolvimento — não é instalador de produção.** O projeto está sendo preparado para o MikroTik hEX Refresh E50UG / RouterOS 7.20.8. A interface Windows atualmente faz diagnóstico somente leitura por HTTPS. Ela não instala, não altera o roteador e não habilita pagamentos.

O ErnestoNet é um portal cativo para comercialização e gestão de acesso Wi-Fi por pagamento. A arquitetura-alvo mantém o serviço, os dados operacionais e o portal no próprio MikroTik, sem VPS ou banco de dados de aplicação externo.

## Estado verificado

- Branch de integração: `integration/ernestonet-consolidation`.
- PR #12: aberta como Draft, não mesclada em `main`.
- Commit validado: `5db1f3dbff0fcd759c73a7f589164b3d1d9e4bdd`.
- CI de consolidação: compilação Windows x64 e verificações estáticas concluídas com sucesso.
- CI do serviço: testes, análise estática, cross-build ARMv5 e construção da imagem concluídos com sucesso.
- Esses resultados validam etapas automatizadas de build; não substituem testes no E50UG físico.

## Funcionalidades do produto previstas/implementadas no código

O repositório contém o portal e o backend para evoluir o fluxo de cadastro, autenticação, sessão HotSpot, planos, cobrança e administração. A presença de código não significa que o fluxo esteja instalado ou homologado no roteador.

Requisitos comerciais:
- Plano padrão de R$ 15,00 por 30 dias, com preço e duração configuráveis pelo owner.
- Até três dispositivos por conta.
- Janela inicial de 10 minutos por dispositivo para acessar o portal e concluir a compra.
- Liberação do acesso somente após confirmação server-side do pagamento.
- Mercado Pago Pix e InfinitePay, sujeitos a testes de integração e homologação.
- Owner pode promover administradores com permissões limitadas e acesso gratuito.
- Gerenciamento remoto protegido por WireGuard; não expor painel ou serviços de administração diretamente na WAN.

## Instalador Windows — prévia 0.1.0

A aplicação em `installer/windows/` é uma GUI WinForms/.NET 8 para Windows 10/11.

O que ela faz:
- Conecta ao RouterOS REST exclusivamente por HTTPS, com validação normal de certificado e hostname.
- Consulta inventário por operações GET, sem alterar configurações.
- Exibe relatório sanitizado e permite salvá-lo como TXT.
- Solicita credenciais localmente e limpa o campo de senha após o diagnóstico.
- Permite registrar uma preferência de planejamento: Automático, Interno ou Externo.

O que ela **não** faz:
- Não executa bootstrap, instalação, transferência de arquivos ou configuração do RouterOS.
- Não provisiona Container, armazenamento, rede, HotSpot, certificados ou WireGuard.
- Não executa backup nem rollback.
- Não ativa portal, gateways ou pagamentos.
- A preferência de armazenamento é apenas registrada no relatório; não mede nem provisiona os dispositivos nesta prévia.

### Baixar a prévia de diagnóstico

O build Windows mais recente validado pelo CI está disponível como artefato temporário do GitHub Actions:

- [Baixar ErnestoNet.Setup.exe — Release 0.1.0 (diagnóstico)](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/setup-preview-0.1.0-122/ErnestoNet.Setup.exe)
- [Baixar SHA256SUMS.txt](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/setup-preview-0.1.0-122/SHA256SUMS.txt)
- [Ver release e notas](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/tag/setup-preview-0.1.0-122)
- [Execução CI que gerou o pacote](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/actions/runs/49276795983)
- SHA-256 do ZIP do artefato: `0edf1706b1df5a45966f8be96fe850071cffcce4252afd0e7411484a5e43c253`
- Validade do artefato: até 28/12/2026, conforme retenção do GitHub Actions.

É uma prévia sem assinatura digital, apenas para avaliação do diagnóstico. Não inserir credenciais em computadores não confiáveis. O serviço REST/HTTPS do roteador precisa estar previamente habilitado e acessível; não desative a validação TLS.

## Perfis de armazenamento

O produto terá dois perfis, ambos condicionados a testes objetivos:

1. **Interno (sem USB):** runtime e dados persistentes no armazenamento interno, somente se capacidade, margem para atualizações, I/O, persistência e recuperação forem aprovados para o modelo/versão.
2. **Externo (USB/SSD):** runtime e dados em unidade externa compatível, após validar filesystem, espaço, desempenho, estabilidade, montagem no boot e recuperação.

O armazenamento externo é opcional. **Não há exigência de marca: Kingston não é requisito.** Podem ser avaliados dispositivos USB ou SSD de diferentes fabricantes e modelos. A compatibilidade é determinada pelas características medidas e pelos testes, não pelo nome comercial. Não formatar automaticamente nem mover dados sem backup verificado e confirmação explícita.

A documentação oficial da MikroTik recomenda armazenamento externo de bom desempenho para Containers. Essa recomendação é um critério técnico importante, não uma regra para exigir uma marca específica nem uma comprovação de que todo dispositivo externo será compatível. O perfil interno também não deve ser considerado aprovado antes dos testes.

Consulte [docs/STORAGE-PROFILES.md](docs/STORAGE-PROFILES.md).

## O que ainda falta

### Pode avançar sem o MikroTik físico
1. **Primeira base implementada:** `installer/windows/StorageAssessment.cs` calcula espaço requerido e classifica medições como PASS / FAIL / INCONCLUSIVE, incluindo filesystem, leitura/escrita, persistência, reboot, estabilidade e limites de desempenho configuráveis. O teste automatizado está em `installer/windows.tests/`. Ainda não está conectado ao coletor RouterOS nem à interface; portanto, não mede o roteador nem libera instalação.
2. Implementar planejamento de instalação, inventário tipado, validação de pré-requisitos e relatórios de conflito.
3. Implementar download imutável, verificação de hash/assinatura e staging local do pacote.
4. Implementar máquina de estados, checkpoints, idempotência, logs sanitizados e recuperação de falhas.
5. Desenvolver backup/restore e rollback com testes automatizados em ambiente simulado.
6. Ampliar testes unitários, integração, segurança, build Windows e cross-build ARMv5.
7. Corrigir documentação, instruções de teste e processo de release.

### Exige o MikroTik E50UG físico
1. Medir e homologar os perfis interno e externo, incluindo reboot, power-cycle, espaço e I/O.
2. Validar Container ARMv5, rede, TLS e comunicação REST.
3. Instalar e testar HotSpot, DNS/DHCP, portal e sessões.
4. Testar backup e restauração em situação real, incluindo interrupção durante atualização.
5. Homologar WireGuard e acesso remoto seguro.
6. Testar Mercado Pago em sandbox e InfinitePay conforme as condições do provedor.
7. Fazer testes prolongados de CPU, RAM, armazenamento, sessões e reconciliação de pagamentos.

## Alvo inicial e limites

- Hardware inicial: MikroTik hEX Refresh E50UG.
- RouterOS alvo: 7.20.8 Long-term.
- CPU EN7562CT: usar imagem ARM32v5 para Container.
- O suporte a outros modelos e versões não deve ser presumido.
- Não executar scripts antigos nem substituir Container/rootfs, bridges, VETH, NAT, certificados ou dados existentes sem diagnóstico, backup verificado e plano aprovado.

## Documentação

- [Instalação e estado atual](INSTALAR.md)
- [Perfis de armazenamento](docs/STORAGE-PROFILES.md)
- [Plano de execução sem hardware e critérios de homologação](docs/OFFLINE-IMPLEMENTATION-ROADMAP.md)
- [Requisitos do instalador gráfico](docs/ONE-CLICK-INSTALLER-REQUIREMENTS.md)
- [Máquina de estados do instalador](docs/INSTALLER-STATE-MACHINE.md)
- [Pré-diagnóstico físico](docs/PHYSICAL-PREFLIGHT-TEST.md)
- [Decisões de consolidação](docs/CONSOLIDATION-DECISIONS.md)
- [PR #12](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/pull/12)

## Política de segurança

- Nunca commitar senhas, tokens, chaves privadas, exports sensíveis ou dados de clientes.
- Não desativar validação TLS para facilitar conexão.
- Não expor RouterOS REST, WinBox, SSH ou painel administrativo diretamente na WAN.
- Não formatar unidades nem sobrescrever dados automaticamente.
- Não aceitar pagamentos reais antes da homologação física e dos provedores.
- Não tratar CI verde como prova de funcionamento no roteador.
