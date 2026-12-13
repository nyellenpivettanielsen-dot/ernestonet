# Decisão de arquitetura — ErnestoNet

## Decisão vigente

Esta decisão substitui as propostas anteriores de runtime na NAND e USB apenas para backup.

- Equipamento-alvo: MikroTik E50UG / hEX Refresh, RouterOS 7.20.8, imagem Container linux/arm/v5.
- Portal, backend Go, estado e certificados permanecem no MikroTik; não há VPS nem banco de aplicação externo. Mercado Pago, InfinitePay, DNS, NTP e emissão de certificado são serviços externos necessários.
- **Runtime Container, root-dir, tmpdir, estado e certificados devem usar armazenamento externo ext4 aprovado.** A NAND observada tem cerca de 104 MiB livres e não tem margem segura para extração. O Kingston atual é USB 2.0/FAT32, portanto está bloqueado para runtime. Para produção, preferir SSD externo adequado; USB 2.0 só pode ser homologado experimentalmente se passar por medições reais.
- O USB usado como runtime também não pode ser considerado cópia de segurança independente. Manter backup adicional em outro dispositivo físico, desconectado após verificação.
- Plano inicial R$ 15,00 por 30 dias corridos (720 horas), com preço editável pelo administrador; cobranças existentes preservam o preço contratado.
- Até três dispositivos MAC persistentes por conta e até três sessões simultâneas; sem limite artificial de banda imposto pelo projeto.
- Cadastro por nome completo, telefone, e-mail e senha. Cadastro não libera internet.
- Janela temporária de 10 minutos por MAC exclusivamente para concluir o pagamento.
- Administradores promovidos têm acesso gratuito; permissões limitadas. Somente owner pode promover/rebaixar e alterar configurações críticas.
- Pagamento só libera acesso após confirmação server-side. Mercado Pago Pix valida ID, referência, valor e moeda. InfinitePay Checkout valida por payment_check; webhook sem assinatura nunca libera acesso sozinho.
- Painel remoto administrativo deve ser acessado por HTTPS/VPN e allowlist; nunca expor REST/Winbox/API administrativa na WAN. Webhook InfinitePay isolado na porta TCP/8444.
- Nenhuma credencial, token ou dado real de cliente deve ser versionado.

## Limitações aceitas

- InfinitePay Checkout não oferece sandbox e mantém cartão disponível; primeiro teste exige transação real de baixo valor após homologação.
- CGNAT impede webhook de entrada; nesse caso, o retorno do comprador ao portal dispara confirmação server-side.
- Avisos unsigned de estorno InfinitePay exigem revisão administrativa; não são prova isolada para revogar acesso.
- CI e imagem publicada não substituem homologação física do E50UG.

## Critério de produção

Não instalar no Kingston FAT32 nem usar NAND como root-dir. Não aceitar pagamentos reais até validar filesystem, desempenho, backup externo, instalação, WAN/LAN, device-mode, TLS, Hotspot, MAC/IP, pagamentos, reinicialização e restauração no aparelho físico.
