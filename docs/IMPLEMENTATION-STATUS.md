# Estado de implementação — ErnestoNet

## Requisitos de produto

- MikroTik E50UG / RouterOS 7.20.8 Long-term.
- Portal, backend, cadastro, estado e certificados no próprio MikroTik; sem VPS nem banco de aplicação externo.
- Plano inicial R$ 15,00 por 30 dias corridos, preço persistente e editável pelo owner.
- Até 3 dispositivos persistentes por conta e até 3 sessões simultâneas.
- Sem limite artificial de banda ou franquia de dados.
- Cadastro com nome de usuário único, nome completo, telefone, e-mail e senha; username, telefone e e-mail duplicados são recusados. Login por telefone ou nome de usuário com a mesma senha, inclusive para contas que já migraram para username.
- Janela temporária de 10 minutos por MAC para concluir pagamento; não é plano gratuito.
- Acesso pago somente após confirmação server-side do gateway.
- Mercado Pago e InfinitePay implementados como provedores distintos.
- Owner pode promover/rebaixar admins; admins promovidos têm acesso gratuito e permissões limitadas.

## Implementado no código

- Portal em português com cadastro, login, painel do cliente, renovação, QR Pix e checkout hospedado.
- Backend Go para linux/arm/v5 e imagem Docker scratch.
- Mercado Pago: criação Pix, recuperação por referência, consulta server-side e validação de ID, referência, BRL e valor.
- InfinitePay: criação de checkout, retorno do comprador, listener HTTPS isolado na porta 8444 e confirmação via payment_check server-side.
- Credenciais de gateways e senhas cifradas com AES-256-GCM no state.json; pedidos preservam o valor contratado.
- Pagamento pendente, não identificado, com valor divergente ou não confirmado nunca libera acesso.
- Ledger de créditos de 30 dias, renovação, expiração automática, bloqueio/liberação e reconciliação do Mercado Pago.
- Até três MACs persistentes por conta; backend valida usuário, IP e MAC contra sessão ativa RouterOS e desconecta o quarto dispositivo.
- Login persistente: MAC-cookie do RouterOS após o primeiro login válido; reconexões ao mesmo Wi-Fi autenticam sem redigitar nome de usuário/senha. Cookie limitado a 30 dias e revogado ao vencer/bloquear a conta ou remover o aparelho. Aparelhos que já estavam conectados precisam de um login normal único após ativar o recurso.
- Painel administrativo com clientes, pagamentos, sessões, hostname DHCP quando disponível, bloqueio/liberação, alteração de preço e gestão de papéis.
- Conta owner identificada tecnicamente por ADMIN_OWNER_PHONE e, para autenticação humana, por ADMIN_OWNER_USERNAME; admin promovido tem acesso gratuito, mas não altera preço nem credenciais.
- CI automatiza sintaxe JS, testes Go com race detector, go vet, cross-build ARMv5 e construção do TAR Docker.
- Hardening HTTP: limites explícitos de 16 KiB para headers nos listeners HTTPS 8443 e 8444.
- Cadastro: unicidade de e-mail implementada no armazenamento local, com teste automatizado de duplicidade case-insensitive.

## Bloqueador de identidade ainda aberto

- O login humano já aceita username e o telefone foi mantido como compatibilidade para registros antigos.
- **Telefone e e-mail ainda são obrigatórios no cadastro atual**, e o telefone continua sendo a chave técnica do usuário Hotspot/RouterOS e de parte do fluxo de cobrança. O login por telefone ou username está coberto por teste automatizado; isso não equivale a tornar telefone/e-mail opcionais.
- Portanto, esta etapa ainda não atende integralmente ao requisito de contato opcional. Antes de produção, a identidade interna/Hotspot precisa ser desacoplada do telefone, mantendo migração segura de contas e pedidos antigos. A cobrança deverá solicitar os dados de contato exigidos pelo provedor apenas no checkout, quando necessários.

## Bootstrap local de contas

- No primeiro início, o serviço cria a conta owner usando `ADMIN_OWNER_PHONE`, `ADMIN_OWNER_USERNAME` e `BOOTSTRAP_OWNER_PASSWORD`; provisiona o usuário técnico do Hotspot e dá acesso gratuito permanente.
- O bootstrap é idempotente: reinícios não substituem senhas já salvas.
- `Ernestoteste` é criada como cliente, sem plano, bloqueada e com `ProtectedFromPromotion`; não pode receber promoção nem liberação administrativa gratuita. O acesso exige pagamento aprovado.
- Telefone e e-mail da conta de teste são dados de contato configurados localmente. O telefone deve ser distinto do owner.
- As senhas de bootstrap são cifradas no banco local. Após confirmar as contas, executar `routeros/28-remove-bootstrap-secrets.rsc` para remover os valores temporários do envlist.
- O bootstrap ainda precisa de teste físico no E50UG e validação de reboot/restauração; não declarar produção com base somente no CI.

## Estado real do E50UG conhecido em 13/12/2026

- RouterOS 7.20.8 Long-term, CPU ARM, 512 MB RAM, 128 MB NAND.
- WAN ether1 privada 192.168.1.178/24 atrás do gateway upstream 192.168.1.1; alcance público/CGNAT não confirmado.
- LAN bridge 192.168.88.1/24; DHCP pool 192.168.88.10–192.168.88.254.
- USB usb1-part1 é ext4, USB 2.0, cerca de 3,51 GiB livres no último diagnóstico. Não é FAT32; documentos antigos foram corrigidos. Desempenho/estabilidade ainda não homologados.
- Container local ernestonet importado do TAR hotspot-pix-armv5.tar, parado, root-dir existente rootfs-v2; sem envlists/mounts configurados.
- br-pix, veth-pix, endereçamento 172.31.255.0/29 e NAT de saída já existem. Não executar template 08, pois duplicaria a rede.
- Não há servidor Hotspot ativo. O perfil default existe; perfil de usuário plano-30d deve ser criado.
- Não há DNAT de 8443/8444. O novo template 25 adiciona essas regras de forma separada, sem recriar a rede. WWW HTTP está limitado à LAN; WWW-SSL, API e API-SSL estão desativados.
- O arquivo hotspot/login.html no armazenamento local foi observado vazio; o portal do projeto precisa ser copiado para usb1-part1/ernestonet/portal.

## Ainda não homologado — bloqueios físicos e externos

1. Confirmar certificados, mounts, arquivos e IP Cloud com os comandos somente leitura no guia de implantação.
2. Confirmar backup externo, integridade, desempenho e estabilidade do USB ext4/USB 2.0; o fato de ser ext4 não prova desempenho suficiente.
3. Confirmar pacote Container/device-mode, usuário REST, certificados e mounts no RouterOS real.
4. Confirmar IP público ou CGNAT e encaminhamento upstream para WireGuard UDP/13231 e webhook InfinitePay TCP/8444.
5. Confirmar o Hotspot real, captive portal, DHCP hostname, MAC/IP e três dispositivos.
6. Testar Mercado Pago sandbox; InfinitePay não tem sandbox e exige autorização para transação real.
7. Testar preço editado, pagamento, renovação, expiração, bloqueio, reativação, estorno/reembolso, reboot, perda de energia e restauração USB.
8. Confirmar funcionamento com Android/iOS/Windows e AP em Bridge.

## Critério de produção

CI aprovado significa que os testes automatizados e builds passaram; não significa homologação física. Não aceitar pagamentos reais nem marcar o projeto como produção até concluir a lista de aceitação e comprovar restauração independente. Nenhuma alteração foi aplicada ao MikroTik por este repositório.
