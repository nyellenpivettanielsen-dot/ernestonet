# Preparação antes da instalação — ErnestoNet / E50UG

## Estado conhecido (13/12/2026)

- E50UG / hEX Refresh, RouterOS 7.20.8 Long-term, CPU ARM, 512 MB RAM e 128 MB NAND.
- WAN ether1: DHCP privado 192.168.1.178/24, gateway upstream 192.168.1.1. Ainda falta confirmar se o provedor usa CGNAT ou permite encaminhamento de portas.
- LAN bridge: 192.168.88.1/24; DHCP pool 192.168.88.10–192.168.88.254.
- USB usb1-part1: ext4, USB 2.0, aproximadamente 3,51 GiB livres. Documentos antigos que diziam FAT32 estavam errados; o filesystem observado é ext4. Ainda falta medir desempenho e estabilidade.
- Container local ernestonet já importado do TAR hotspot-pix-armv5.tar, parado, root-dir usb1-part1/ernestonet/rootfs-v2; sem envlists e mounts.
- br-pix, veth-pix, rede 172.31.255.0/29 e NAT de saída já existem.
- Hotspot server ainda não existe; perfil default existe. Perfil plano-30d precisa ser criado.
- Não há DNAT para 8443/8444. API, API-SSL e WWW-SSL estão desativados; WWW HTTP é limitado à LAN.
- A pasta hotspot/login.html existente foi observada vazia; não a copiar por cima do portal novo.

## Topologia pretendida

Internet do provedor → MikroTik (WAN, LAN, DHCP/DNS, firewall, Hotspot e Container) → roteador Wi-Fi em AP/Bridge → clientes.

O AP deve ter DHCP/NAT próprios desligados. Confirmar antes o método de WAN: DHCP, PPPoE, IP estático, VLAN ou vínculo MAC.

## Preservação e pré-requisitos

1. Não resetar nem formatar o roteador ou USB.
2. Obter backup externo verificado em outro dispositivo físico.
3. Confirmar ext4, espaço, integridade e desempenho do USB. USB 2.0 ainda não está homologado; preferir SSD externo se o teste não demonstrar estabilidade.
4. Não usar NAND como root-dir/tmpdir.
5. Não executar routeros/08-container-network-template.rsc: bridge/VETH/NAT já existem.
6. Não executar templates antigos que criem hotspot-pix-service, usem flash/hotspot-pix ou criem rootfs diferente de rootfs-v2.
7. Obter resultados dos comandos no docs/DEPLOYMENT.md: mounts, envs, certificados, arquivos, disco, IP Cloud, Hotspot e firewall.

## O que já está no GitHub

- Portal de cadastro/login, painel do cliente, QR Pix e checkout.
- Backend Go ARMv5; Mercado Pago e InfinitePay com confirmação server-side.
- Plano inicial R$ 15,00 / 30 dias, preço editável pelo owner.
- Três MACs persistentes e três sessões simultâneas por conta.
- Janela temporária de 10 minutos por MAC.
- Painel administrativo com clientes, pagamentos, sessões, bloqueio/liberação e papéis owner/admin.
- Admin promovido tem acesso gratuito e permissões limitadas.
- Scripts RouterOS de preflight, Hotspot, certificados, REST, Container, backup, WireGuard, encaminhamento API/webhook (25) e atualização. Scripts de instalação foram alinhados ao Container local ernestonet e rootfs-v2.

## O que falta no aparelho e nos serviços

1. Verificar certificados existentes e emitir/associar certificado público IP Cloud/ACME.
2. Criar CA REST interna, usuário REST dedicado e certificado API do serviço.
3. Copiar o portal atual para usb1-part1/ernestonet/portal e apontar o perfil default.
4. Configurar envlist/mounts no Container local já importado; iniciar e testar /healthz. Executar template 25 para API local, walled garden e webhook sem duplicar rede.
5. Configurar WireGuard administrativo. WAN privada exige encaminhamento no modem upstream; CGNAT exige endpoint VPN público externo.
6. Criar Hotspot server na bridge e ativar trial 10m por MAC.
7. Configurar Mercado Pago sandbox e, se escolhido, InfinitePay. O webhook requer TCP/8444 público; CGNAT impede inbound.
8. Homologar Android/iOS/Windows, MAC/IP/hostname, três aparelhos, pagamentos, preço, renovação, expiração, reboot, falha de energia e restauração.

## Pagamentos

- Mercado Pago: credencial de teste primeiro; backend consulta server-side.
- InfinitePay: Checkout Integrado, InfiniteTag e API Key; não há sandbox. Teste real baixo somente com autorização após homologação.
- Nunca liberar acesso por retorno do navegador, QR ou webhook sem confirmação server-side.

## Ordem de testes

1. Conectar notebook por cabo e confirmar DHCP/gateway/DNS.
2. Testar certificado e /healthz do Container.
3. Testar login/cadastro e painel do cliente.
4. Testar trial de 10 minutos por MAC.
5. Testar pagamento confirmado e não confirmado; apenas o confirmado libera 30 dias.
6. Testar três aparelhos e rejeição do quarto.
7. Testar preço alterado, renovação, vencimento, bloqueio e reativação.
8. Testar backup e restauração.
9. Conectar o AP em Bridge somente depois dos testes por cabo.

Status: código e scripts no GitHub; Container já importado no aparelho, mas ainda parado e sem envlists/mounts. Nenhuma homologação física completa. Não aceitar pagamentos reais.
