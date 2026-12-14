# Decisão de arquitetura — ErnestoNet

## Decisão vigente

- Equipamento-alvo: MikroTik E50UG / hEX Refresh, RouterOS 7.24.8 observado, imagem Container linux/arm/v5.
- Portal, backend Go, estado e certificados permanecem no MikroTik; não há VPS nem banco de aplicação externo. Mercado Pago, InfinitePay, DNS, NTP e emissão de certificado são serviços externos necessários.
- A arquitetura permite avaliar armazenamento interno ou externo, mas **os templates atuais implementam apenas runtime externo em ext4**; perfil interno e instalador de avaliação ainda não existem no `main`. O diagnóstico encontrou cerca de 104 MiB livres na NAND. O Kingston está em EXT4/USB 2.0, mas segue bloqueado até aprovação por medições de desempenho, estabilidade, persistência e restauração independente.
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

Não instalar em perfil interno ou externo sem avaliação PASS, backup verificável e homologação física. Se nenhum perfil passar, bloquear a instalação e explicar o motivo; nunca fazer fallback silencioso. Não aceitar pagamentos reais até validar armazenamento escolhido, instalação, WAN/LAN, device-mode, TLS, HotSpot, MAC/IP, pagamentos, reboot e restauração.
