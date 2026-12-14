# ErnestoNet — viabilidade técnica e limites atuais

## Plataforma e armazenamento

- MikroTik E50UG / hEX Refresh, RouterOS 7.20.8 conforme diagnóstico anterior.
- CPU EN7562CT; imagem Container linux/arm/v5.
- Portal, backend Go e dados de aplicação ficam no MikroTik; não há VPS nem banco externo de aplicação.
- **Arquitetura solicitada: runtime no próprio MikroTik, sem dependência de USB.** Os templates apontam para `flash/ernestonet`, mas Container na NAND é experimental, desaconselhado pelo fabricante e não homologado. O diagnóstico anterior indicou aproximadamente 104 MiB livres.
- Kingston atual: USB 2.0, FAT32. Não aprovado para root-dir/tmpdir; não formatar nem apagar. USB 2.0 fica abaixo da recomendação sequencial de armazenamento da MikroTik. Preferir SSD externo com ext4 e desempenho medido.
- Backups devem ter segunda cópia em outro dispositivo físico. Backup na mesma unidade não protege contra falha física da unidade.

## Produto

- Plano inicial R$ 15,00 por 30 dias corridos (720 horas), editável no painel administrativo. Pedidos já criados preservam o preço original.
- Cadastro obrigatório por nome completo, telefone, e-mail e senha; cadastro não libera acesso.
- Até três MACs persistentes por conta e até três sessões simultâneas.
- Sem limite artificial de banda/franquia imposto pelo projeto.
- Janela temporária de 10 minutos por MAC para concluir pagamento; não é degustação nem plano gratuito.
- Painel do cliente com vencimento, tempo restante e dispositivos.
- Painel administrativo com cadastro, sessões, MAC/IP/hostname real, pagamento, gateway, bloqueio/liberação e preço.
- Owner pode promover/rebaixar administradores. Administradores promovidos têm acesso gratuito, mas permissões limitadas.

## Provedores implementados

### Mercado Pago
- Criação de Pix, QR/copia e cola e recuperação de cobrança.
- Consulta server-side e validação de ID, referência externa, valor e moeda.
- Reconciliação periódica de status.

### InfinitePay Checkout Integrado
- Criação de link, order_nsu e pagamento único; exige Checkout Integrado habilitado.
- Retorno ao portal e webhook HTTPS isolado na porta 8444.
- Webhook não possui assinatura; o backend confirma cada pagamento em /payment_check.
- Checkout não oferece sandbox; o primeiro teste exige compra real de baixo valor após homologação.
- Cartão permanece disponível no checkout mesmo quando Pix está habilitado.
- CGNAT impede webhook de entrada; nesse cenário o comprador precisa retornar ao portal.
- Avisos de estorno/cancelamento exigem revisão quando não há confirmação confiável do provedor.

## Identificação de dispositivos

O backend consulta sessões Hotspot ativas e correlaciona IP, MAC, usuário e DHCP lease/hostname. Nome escolhido pelo cliente prevalece. Se não houver hostname ou nome, o painel informa “Não identificado pelo roteador”; não inventa fabricante ou modelo.

## Bloqueios para produção

- Medir espaço antes/depois do pull/extract, desempenho, desgaste e estabilidade na NAND; se inviável, redesenhar backend sem tornar USB obrigatório.
- Instalar pacote Container compatível e confirmar device-mode.
- Confirmar WAN/LAN, DHCP/PPPoE/VLAN, bridge, firewall e DNS.
- Emitir e testar certificados HTTPS e comunicação REST/VETH.
- Confirmar porta 8444 ou caminho alternativo sob CGNAT.
- Testar cadastro, três MACs, trial, pagamentos, renovação, expiração, bloqueio, reboot, queda de energia, backup e restauração.
- Validar permissões de owner e administradores limitados.

**CI aprovado e imagem ARMv5 construída não comprovam operação física. Runtime na NAND, backup/restauração e pagamentos ainda não estão homologados; o sistema não está aprovado para produção.**
