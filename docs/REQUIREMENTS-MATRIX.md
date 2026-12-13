# Matriz de requisitos — ErnestoNet / E50UG

| Requisito | Meta | Estado do código/aparelho | Validação ainda necessária |
|---|---|---|---|
| Hospedagem | Serviço local no E50UG | Backend Go e portal preparados para Container ARMv5; TAR já importado no aparelho | Iniciar e homologar Container no roteador |
| Armazenamento | Volume externo ext4 | USB usb1-part1 ext4/USB 2.0, cerca de 3,51 GiB livres | Desempenho, estabilidade, backup independente e restore |
| Backup | Cópia recuperável fora do runtime | Template 06 inclui state, certs, portal e TAR local | Segunda cópia física, hashes e restauração |
| WAN/LAN | Provedor → MikroTik → AP | WAN ether1 privada; bridge LAN; br-pix/veth-pix/NAT de saída já existem | Confirmar CGNAT/port-forward, DHCP/PPPoE/VLAN e firewall |
| Portal | Português, CHAP/HTTPS | Implementado no repositório | Copiar arquivos para volume e testar Hotspot real |
| Cadastro | Nome, telefone, e-mail e senha | API local e painel do cliente | Testar cadastro e recuperação |
| Preço | R$ 15,00 inicial, editável | Persistido no state.json e aplicado a novas cobranças | Testar alteração, reinício e pedidos existentes |
| Validade | 30 dias corridos | Ledger soma 720 horas por aprovação | NTP, reboot, renovação e concorrência |
| Velocidade | Sem limite do projeto | Perfil sem rate-limit | Verificar filas/limites globais |
| Aparelhos | 3 MACs por conta e até 3 sessões | MAC observado pelo RouterOS; hostname DHCP; nome do cliente | Testar 1/2/3/4 MACs, MAC privado e remoção |
| Janela de pagamento | 10 min por MAC | Trial RouterOS de 10 minutos | Validar limite e retorno ao portal |
| Mercado Pago | Pix | Criação, QR, consulta server-side e validação | Credenciais sandbox e produção |
| InfinitePay | Checkout Pix/link | Checkout, retorno, webhook isolado e payment_check | Sem sandbox; compra real baixa, webhook e CGNAT |
| Confirmação | Nunca confiar no browser/webhook sozinho | Validação server-side | Testes adversos e pagamentos reais autorizados |
| Provisionamento | Só após pagamento confirmado | RouterOS REST HTTPS | Certificado e usuário REST no E50UG |
| Reembolso | Não manter acesso indevido | Mercado Pago reconcilia; InfinitePay pode exigir revisão | Testar estorno em cada gateway |
| Painel cliente | Conta, validade, dispositivos | Implementado | Testar Android/iOS/Windows |
| Painel administrativo | Clientes, sessões, pagamentos, bloqueio/liberação e preço | Proteção por autenticação, allowlist e rate limit | Validar ações reais no roteador |
| Papéis | Owner e admins limitados | Promoção provisiona Hotspot gratuito no RouterOS; rebaixamento revoga/desconecta ou restaura plano pago preservado | Testar permissões, acesso gratuito, revogação e preservação de créditos |
| Acesso remoto | Administração segura | HTTPS, WireGuard e allowlist documentados | Configurar VPN, firewall, IP público/CGNAT e certificado |
| Produção | Seguro e repetível | Ainda não homologado | Homologação física completa |

## Templates RouterOS

- routeros/00-preflight.rsc
- routeros/01-hotspot-profile.rsc
- routeros/03-walled-garden-mercadopago.rsc
- routeros/04-admin-security-template.rsc
- routeros/06-usb-backup-template.rsc
- routeros/07-enable-required-device-mode.rsc
- routeros/08-container-network-template.rsc (não executar no E50UG atual; rede já existe)
- routeros/09-rest-certificate-template.rsc
- routeros/10-rest-user-template.rsc
- routeros/11-time-sync-template.rsc
- routeros/12-public-acme-certificate-template.rsc
- routeros/13-hotspot-https-profile-template.rsc
- routeros/14-export-api-cert-template.rsc
- routeros/15-schedule-cert-refresh-template.rsc
- routeros/16-create-local-directories-template.rsc
- routeros/17-hotspot-html-directory-template.rsc
- routeros/18-create-local-container-template.rsc (configura Container local ernestonet/rootfs-v2)
- routeros/19-start-local-container-template.rsc
- routeros/20-hotspot-server-template.rsc
- routeros/21-trial-10min-template.rsc
- routeros/22-update-container-template.rsc (somente futura migração GHCR)
- routeros/23-usb-storage-preflight.rsc
- routeros/24-wireguard-admin-template.rsc
- routeros/25-existing-network-api-forwarding.rsc (encaminhamentos ausentes sem recriar a rede)

## Critério de liberação

A instalação só pode avançar com armazenamento externo aprovado, backup independente verificado, topologia conhecida, pacote/device-mode corretos e testes físicos aprovados. Não aceitar pagamentos reais antes da homologação.
