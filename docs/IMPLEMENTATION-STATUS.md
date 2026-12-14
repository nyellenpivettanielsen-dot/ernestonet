# Estado de implementação — ErnestoNet

Atualizado em 14/12/2026.

## O que existe no código

- Portal Hotspot com cadastro, login, painel de cliente, consulta e gestão de dispositivos.
- Serviço local Go, preparado para `linux/arm/v5`.
- Mercado Pago Pix com confirmação server-side e validação de identidade/valor.
- InfinitePay Checkout com retorno do comprador e webhook HTTPS isolado; confirmação server-side via consulta ao provedor.
- Plano padrão de R$ 15,00 por 30 dias, preço editável e persistido.
- Até três dispositivos por conta e até três sessões simultâneas.
- Janela RouterOS de 10 minutos por MAC para acesso ao portal e pagamento.
- Painel administrativo, bloqueio/liberação, promoção/rebaixamento de administradores e acesso remoto planejado via WireGuard.
- Backup/restauração e workflows GitHub Actions.

## Verificação automatizada

O workflow `local-service-ci` mais recente consultado em 14/12/2026 terminou com conclusão `success`. Ele executa testes Go com race detector, `go vet`, verificações de JavaScript, cross-build ARMv5 e construção de arquivo Docker.

CI verde não é homologação do equipamento.

## Simplificação da instalação

- Criado `routeros/INSTALAR-ERNESTONET.rsc` como único ponto de entrada para o usuário.
- Esse instalador executa apenas diagnóstico de leitura; não altera a configuração. É seguro para mapear o roteador existente antes de preparar a instalação.
- Os scripts específicos continuam no repositório como módulos internos porque cada integração exige parâmetros e pré-condições próprias. Eles não devem ser executados manualmente em sequência.
- **A instalação completa em um único clique ainda não foi implementada.** Para fazê-la com segurança, falta transformar a saída do diagnóstico em configuração validada e parametrizada, sem presumir WAN/LAN, armazenamento ou regras atuais.

## Ainda não comprovado no E50UG físico

- Instalação do pacote Container e compatibilidade com a versão instalada do RouterOS.
- Device Mode e confirmação física.
- Adequação de NAND ou volume externo (espaço, I/O/IOPS, estabilidade e persistência).
- WAN, LAN, DHCP, bridge, rotas, NAT e firewall finais.
- Certificado IP Cloud/ACME e renovação real.
- TLS do Container para RouterOS REST.
- Captive portal e comportamento real em Android/iOS/Windows.
- Identificação correta de MAC/IP e limite de três dispositivos no ambiente real.
- Pagamentos com credenciais e confirmação real.
- Persistência após reboot/queda de energia e restauração independente.
- VPN/CGNAT e acesso remoto.

## Condição de produção

Não aceitar pagamentos reais até concluir a homologação física e todos os itens de `docs/ACCEPTANCE-TESTS.md`. Não formatar disco, apagar arquivos, resetar RouterOS ou mudar WAN/firewall sem diagnóstico, cópia verificada e autorização.
