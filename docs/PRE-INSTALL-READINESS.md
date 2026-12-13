# Preparação de implantação — ErnestoNet / E50UG

## Estado real confirmado em 13/12/2026

- E50UG / hEX Refresh, RouterOS 7.20.8 Long-term, ARM, 512 MB RAM.
- WAN ether1: 192.168.1.178/24, gateway upstream 192.168.1.1. IP Cloud DDNS está atualizado, mas RouterOS informa que está atrás de NAT.
- LAN bridge: 192.168.88.1/24; pool DHCP previamente observado 192.168.88.10–192.168.88.254.
- USB usb1-part1: ext4, USB 2.0, aproximadamente 3,51 GiB livres; não formatar. Desempenho/estabilidade ainda não homologados.
- Container local ernestonet importado do TAR hotspot-pix-armv5.tar, parado, root-dir usb1-part1/ernestonet/rootfs-v2.
- br-pix, veth-pix, rede 172.31.255.0/29 e NAT de saída já existem.
- /container mounts e /container envs vazios.
- Certificados Let's Encrypt com chave privada e common-name do IP Cloud já existem: Lets encrypt1797172845 e Lets encrypt1797173035.
- Diretório certs sem arquivos listados; portal sem arquivos listados.
- Hotspot server ainda não existe; perfil default existe. Perfil plano-30d e usuário REST ainda não existem.
- NAT não tem DNAT 8443/8444. API, API-SSL e WWW-SSL desativados; WWW HTTP limitado à LAN.
- WinBox limitado à LAN. FTP/SSH/Telnet desativados.

## O que o GitHub prepara

- Portal de cadastro/login, painel do cliente, QR Pix e checkout.
- Backend Go ARMv5; Mercado Pago e InfinitePay com confirmação server-side.
- Plano inicial R$ 15,00 / 30 dias, preço editável pelo owner.
- Três MACs persistentes e três sessões simultâneas por conta.
- Trial de 10 minutos por MAC.
- Painel administrativo, promoção/rebaixamento de admins e acesso gratuito de admins promovidos com permissões limitadas.
- Script 00 baixa os scripts de instalação para o USB; script 17 baixa automaticamente páginas, CSS e JS do portal.
- Script 18 configura o Container local existente, cria usuário REST e configura envlist/mounts sem trocar TAR/rootfs.
- Script 25 configura DNS/DHCP, API local e regras necessárias sem recriar br-pix/veth-pix.

## Ordem de implantação

Seguir exclusivamente docs/DEPLOYMENT.md. Não executar template 08. Não enviar tokens, senhas, chaves privadas, CPF ou dados de clientes para GitHub/chat.

## Acesso remoto

A WAN do MikroTik é privada. Para WireGuard inbound direto, o modem upstream precisa encaminhar UDP 13231 para 192.168.1.178. Se houver CGNAT, usar endpoint VPN público externo. Nunca publicar TCP 8443, REST, WinBox ou SSH na WAN.

## Pagamentos

- Mercado Pago: começar com credenciais de teste.
- InfinitePay: Checkout Integrado sem sandbox; teste real baixo somente após autorização e homologação.
- Webhook TCP 8444 fica fechado por padrão; só habilitar se houver IP público e encaminhamento no modem upstream.
- Nunca liberar acesso por retorno do navegador, QR ou webhook sem confirmação server-side.

## Critérios de aceite

1. /healthz e TLS válidos.
2. DNS local, DHCP, portal e login CHAP funcionais.
3. Trial de 10 minutos por MAC.
4. Cadastro, login, recuperação de cobrança e confirmação server-side.
5. Três dispositivos aceitos; quarto rejeitado.
6. Alteração de preço, renovação, expiração, bloqueio e reativação.
7. Administrador promovido com acesso gratuito; somente owner altera preço e gateways.
8. WireGuard, reboot, perda de energia, backup e restauração.
9. Testes Android, iOS e Windows; AP em Bridge somente depois do teste cabeado.

CI verde valida testes e build de código; não homologa RouterOS físico, USB, NAT/CGNAT, WireGuard, webhook ou pagamentos reais. Não aceitar clientes até concluir todos os testes.
