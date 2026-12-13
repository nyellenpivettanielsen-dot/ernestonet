# Decisão de arquitetura — ErnestoNet

## Decisão vigente

Esta decisão substitui propostas anteriores de runtime na NAND e USB apenas para backup.

- Equipamento-alvo: MikroTik E50UG / hEX Refresh, RouterOS 7.20.8, imagem Container linux/arm/v5.
- Portal, backend Go, estado e certificados permanecem no MikroTik; não há VPS nem banco de aplicação externo. Mercado Pago, InfinitePay, DNS, NTP e emissão de certificado são serviços externos necessários.
- Runtime Container, root-dir, tmpdir, estado e certificados usam armazenamento externo ext4 aprovado. A NAND observada tinha cerca de 104 MiB livres e não tem margem segura para extração.
- O Kingston atualmente conectado é ext4, USB 2.0, com cerca de 3,51 GiB livres; portanto a documentação anterior que o chamava FAT32 estava incorreta. O desempenho/estabilidade ainda não foram homologados. Para produção, preferir SSD externo adequado; USB 2.0 só pode ser aprovado após medições reais.
- O USB usado como runtime também não é cópia de segurança independente. Manter backup adicional em outro dispositivo físico, desconectado após verificação.
- Plano inicial R$ 15,00 por 30 dias corridos, com preço editável pelo owner; cobranças existentes preservam o preço contratado.
- Até três dispositivos MAC persistentes por conta e até três sessões simultâneas; sem limite artificial de banda imposto pelo projeto.
- Cadastro por nome completo, telefone, e-mail e senha. Cadastro não libera internet.
- Janela temporária de 10 minutos por MAC exclusivamente para concluir o pagamento.
- Administradores promovidos têm acesso gratuito e permissões limitadas. Somente owner pode promover/rebaixar e alterar configurações críticas.
- Pagamento só libera acesso após confirmação server-side. Mercado Pago Pix valida ID, referência, valor e moeda. InfinitePay Checkout valida por payment_check; webhook sem assinatura nunca libera acesso sozinho.
- Painel remoto administrativo deve ser acessado por HTTPS/VPN e allowlist; nunca expor REST/WinBox/API administrativa na WAN. Webhook InfinitePay isolado na porta TCP/8444.
- Nenhuma credencial, token ou dado real de cliente deve ser versionado.

## Estado atual do E50UG

O Container local ernestonet já foi importado do TAR hotspot-pix-armv5.tar e está parado, com root-dir rootfs-v2. A rede br-pix/veth-pix e NAT de saída já existem. O Container ainda não tem envlists/mounts, não há servidor Hotspot, nem DNAT 8443/8444. O script 18 atual configura o Container local sem recriar root-dir. Não executar script 08, que duplicaria a rede existente.

## Limitações aceitas

- InfinitePay Checkout não oferece sandbox e mantém cartão disponível; primeiro teste exige transação real de baixo valor após homologação.
- CGNAT impede webhook de entrada; nesse caso, o retorno do comprador ao portal dispara confirmação server-side.
- Avisos unsigned de estorno InfinitePay exigem revisão administrativa; não são prova isolada para revogar acesso.
- CI e imagem publicada não substituem homologação física do E50UG.

## Critério de produção

Não usar NAND como root-dir. Não formatar nem apagar o USB. Não aceitar pagamentos reais até validar filesystem, desempenho, backup externo, instalação, WAN/LAN, device-mode, TLS, Hotspot, MAC/IP, pagamentos, reinicialização e restauração no aparelho físico.
