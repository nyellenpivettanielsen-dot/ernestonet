# Implantação — ErnestoNet (plano de instalador automático)

**Alvo:** MikroTik hEX Refresh E50UG, RouterOS v7, imagem Linux `arm/v5`.

**Topologia escolhida:** WAN DHCP em `ether1`; LAN em bridge com `ether2`–`ether5`; Access Point externo em modo bridge conectado à LAN.

## Estado atual — importante

Existe um bootstrap de um comando em `routeros/BOOTSTRAP-ONLINE.rsc`, documentado em [ONE-COMMAND-INSTALL.md](ONE-COMMAND-INSTALL.md). Ele baixa os scripts RouterOS e os arquivos estáticos do portal para o USB usando HTTPS com validação de certificado. Esse fluxo elimina o envio manual de dezenas de arquivos pelo WinBox, mas **não executa a instalação nem altera a configuração do roteador**.

O arquivo `routeros/INSTALAR-ERNESTONET.rsc` ainda é diagnóstico somente leitura. O módulo `routeros/modules/01-rede-base-limpa.rsc` foi adicionado como primeiro bloco interno de configuração de rede, mas ainda não está integrado ao instalador de entrada. **Não execute o módulo manualmente como instalação completa.**

O objetivo é integrar os módulos em um único arquivo de entrada e um pacote versionado, com verificações, checkpoints e relatório. O fluxo abaixo define o comportamento esperado; não é uma lista de comandos para executar manualmente.

## Topologia de rede planejada

| Elemento | Configuração |
|---|---|
| WAN | `ether1`, DHCP client |
| LAN | `ether2` a `ether5` |
| Bridge LAN | `bridge` |
| Gateway LAN | `192.168.88.1/24` |
| Pool DHCP | `192.168.88.10-192.168.88.254` |
| DNS para clientes | MikroTik, com encaminhamento DNS |
| NAT | Masquerade da LAN pela lista WAN |
| Access Point | Bridge, DHCP server desligado, conectado à LAN |
| Container | Rede privada separada, sem administração exposta na WAN |

A sub-rede LAN deverá ser verificada contra a rede entregue pelo modem/ONT. Se a WAN também usar `192.168.88.0/24`, o instalador deverá interromper e escolher uma LAN sem conflito antes de prosseguir.

## Contrato de diretórios persistentes

Os templates de certificado REST, exportação do certificado público, scheduler de renovação, portal e Container devem usar o mesmo volume: `usb1-part1/ernestonet`. Os diretórios esperados são `rootfs`, `tmp`, `data`, `certs` e `portal`. Os arquivos `router-ca.crt`, `api.crt` e `api.key` ficam em `certs`; `refresh-api-cert.rsc` deve ficar na raiz `ernestonet`, para que o scheduler 15 consiga importá-lo. Os templates 09/14/15/16/17/18 foram alinhados a esse contrato, mas ainda não foram executados no roteador.

## Etapas que o instalador deverá executar

1. **Preflight:** confirmar modelo E50UG, arquitetura, versão RouterOS, Device Mode, portas, estado de rede e internet.
2. **Rede base:** aplicar WAN DHCP, bridge LAN, DHCP server, DNS, NAT e firewall mínimo. WinBox permitido somente pela LAN.
3. **Checkpoint físico:** solicitar habilitação de Hotspot/Container no Device Mode quando necessário. Essa etapa pode exigir botão físico ou ciclo de energia e reinicializa o equipamento.
4. **Pacote Container:** obter o pacote correspondente à versão exata do RouterOS e arquitetura; não instalar NPK de versão diferente.
5. **Armazenamento:** verificar filesystem, espaço, desempenho, integridade, persistência após reboot e recuperação. Não formatar nem apagar USB/NAND automaticamente.
6. **Certificados e relógio:** sincronizar NTP, obter hostname IP Cloud, emitir certificado público e preparar TLS interno RouterOS REST.
7. **Serviço local:** instalar imagem imutável `linux/arm/v5`, configurar volumes persistentes, variáveis necessárias e inicialização automática.
8. **Portal:** instalar arquivos HTML/CSS/JS, criar perfil Hotspot, servidor na bridge, Walled Garden e trial de 10 minutos por MAC.
9. **Pagamentos:** preparar Mercado Pago e InfinitePay; credenciais devem ser inseridas no painel protegido, nunca gravadas no script público.
10. **Administração:** configurar WireGuard e allowlist. Se houver CGNAT, informar que acesso inbound direto pode não funcionar e exigir alternativa.
11. **Validação:** testar DNS, navegação, Hotspot, API REST, healthcheck, portal, persistência e backup/restore; exibir relatório final.

## Regras de segurança

- A configuração de rede só deve ser aplicada em instalação limpa explicitamente confirmada.
- Antes de alterar, gerar export e backup quando houver configuração a preservar. Se o usuário escolheu reset sem configuração padrão, avisar que o reset já apagou a configuração.
- Não habilitar Container sem confirmação do Device Mode e pacote compatível.
- Não formatar ou particionar discos.
- Não expor WinBox, REST, SSH ou painel administrativo na WAN.
- Não habilitar gateway real nem aceitar pagamentos reais antes dos testes.
- Não declarar sucesso se pull do Container, healthcheck, Hotspot ou persistência falhar.
- Cada fase deve ser idempotente ou detectar estado parcial e parar com instrução de recuperação.

## Limitações e homologação

A instalação ainda não está concluída nem homologada no E50UG físico. Device Mode requer confirmação local; o AP em bridge também precisa ser configurado separadamente (DHCP do AP desligado e endereço de gerenciamento fora do pool DHCP). O instalador do MikroTik não pode alterar automaticamente a configuração interna de um AP de terceiro.

Antes de produção, executar todos os testes de `docs/ACCEPTANCE-TESTS.md`, incluindo pagamentos de teste, reinicialização, queda de energia e restauração independente.

**CI verde não comprova instalação física nem pagamento real.**
