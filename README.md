# ErnestoNet — Hotspot de pagamentos para MikroTik hEX Refresh (E50UG)

Portal cativo e gestão de acesso para MikroTik E50UG / RouterOS 7.20.8. Portal, backend, cadastro e estado ficam no próprio roteador; não há VPS nem banco de aplicação externo. Provedores de pagamento, DNS/IP Cloud, certificados públicos e NTP continuam sendo serviços externos necessários.

**Estado em 13/12/2026: código e pipeline ARMv5 compilados; primeira pré-release automática publicada (Candidate 993). O Container já importado no E50UG permanece parado e não foi homologado no roteador físico. Não aceitar pagamentos reais.**

## Configuração real conhecida do aparelho

- RouterOS 7.20.8 Long-term; CPU ARM; 512 MB RAM; 128 MB NAND.
- WAN ether1 privada 192.168.1.178/24 atrás de gateway 192.168.1.1; confirmar CGNAT/port-forward.
- LAN bridge 192.168.88.1/24; DHCP 192.168.88.10–192.168.88.254.
- USB usb1-part1 em ext4, USB 2.0, cerca de 3,51 GiB livres. Documentos antigos que diziam FAT32 foram corrigidos. Ainda precisa teste de desempenho/estabilidade.
- Container local ernestonet importado de usb1-part1/ernestonet/hotspot-pix-armv5.tar; parado; root-dir usb1-part1/ernestonet/rootfs-v2.
- br-pix, veth-pix, rede 172.31.255.0/29 e NAT de saída já existem. **Não execute routeros/08-container-network-template.rsc**: duplicaria recursos existentes.
- Ainda não há servidor Hotspot; perfil default existe. O perfil de usuário plano-30d será criado pelo script 01.
- Container ainda sem envlists e mounts. Não há DNAT 8443/8444; API, API-SSL e WWW-SSL estão desativados. WWW HTTP está limitado à LAN.

## Requisitos e funcionalidades

- Plano inicial R$ 15,00 por 30 dias corridos; owner pode alterar o preço no painel. Novas cobranças usam o valor atualizado; pedidos existentes preservam o valor contratado.
- Cadastro com nome completo, telefone, e-mail e senha; telefone e e-mail únicos (comparação de e-mail sem diferenciar maiúsculas/minúsculas).
- Até três dispositivos persistentes por conta e três sessões simultâneas; o MAC/IP são validados contra a sessão ativa RouterOS.
- Janela temporária de 10 minutos por MAC para abrir o portal e concluir pagamento. Não é plano gratuito.
- Sem limite artificial de velocidade/franquia imposto pelo projeto.
- Painel do cliente com validade, tempo restante e aparelhos.
- Painel administrativo com clientes, pagamentos, sessões, bloqueio/liberação e preço.
- Owner promove/rebaixa administradores. Admin promovido tem acesso gratuito e permissões limitadas; somente owner altera preço e credenciais de gateway.
- Nome do aparelho é escolhido pelo cliente ou hostname DHCP real. Se indisponível, o painel informa “Não identificado pelo roteador”.

## Pagamentos e segurança

**Mercado Pago:** cria cobrança Pix, apresenta QR/copia e cola e consulta status diretamente no servidor, validando ID, referência, BRL e valor.

**InfinitePay:** cria Checkout, recebe retorno do comprador e webhook HTTPS isolado TCP/8444. Como webhook não tem assinatura, o backend confirma no endpoint oficial /payment_check e valida pedido/valor. O Checkout Integrado não oferece sandbox; teste real exige autorização. Sob CGNAT, o webhook de entrada não chega; o comprador pode retornar ao portal para disparar confirmação server-side.

Nenhum browser, QR ou webhook isolado declara pagamento aprovado. Se o backend não consegue confirmar, acesso continua bloqueado. Avisos de estorno InfinitePay ficam para revisão administrativa, pois não há consulta documentada que permita reversão automática segura.

Credenciais e senhas ficam cifradas com AES-256-GCM no state.json. Tokens nunca ficam no repositório/envlist; configurar no painel owner.

## Inventário de branches

O inventário de branches, PRs mescladas e decisões de integração está em [docs/BRANCH-AUDIT.md](docs/BRANCH-AUDIT.md). A linha recomendada para concluir o deployment do E50UG é `fix/e50ug-local-tar-routeros-7208`; as branches antigas e de pesquisa permanecem preservadas.

## Estrutura

- local-service/: backend Go, adaptadores de pagamento, painel administrativo e Dockerfile ARMv5.
- hotspot/: portal de cadastro/login, painel do cliente, checkout e recursos.
- routeros/: scripts de diagnóstico, Hotspot, certificados, REST, Container, backup, WireGuard e encaminhamento. O `00-download-e50ug-scripts.rsc` baixa os scripts pequenos para o USB; o `17` baixa automaticamente o portal. O `18` configura o Container local e cria o usuário REST. O `25` completa DNS/API/Walled Garden sem recriar a rede existente.
- docs/DEPLOYMENT.md: implantação controlada baseada no estado real do E50UG.
- docs/E50UG-CURRENT-STATE.md: checkpoint e bloqueios conhecidos.
- docs/ACCEPTANCE-TESTS.md: homologação física.
- docs/LOCAL-SERVICE-SECURITY.md: segurança, TLS, REST e painel.
- docs/USB-BACKUP-RESTORE.md: backup e restauração.
- docs/USB-RUNTIME-AND-BACKUP-PLAN.md: avaliação de armazenamento e redundância.

## Antes de executar

1. Não resetar nem formatar o roteador/USB.
2. Obter backup externo verificado.
3. Ler docs/E50UG-CURRENT-STATE.md e docs/DEPLOYMENT.md.
4. Baixar os scripts com `routeros/00-download-e50ug-scripts.rsc`; executar a sequência exata de `docs/DEPLOYMENT.md`.
5. Não executar template 08 (rede já existe); usar template 25 para completar apenas encaminhamentos da API/webhook.
6. Não executar templates que criem hotspot-pix-service, usem NAND/flash ou substituam rootfs-v2.
7. Nunca enviar tokens, senhas, CPF, dados de clientes ou export sensível para GitHub/chat.

## GitHub Releases

Builds aprovados na branch `fix/e50ug-local-tar-routeros-7208` publicam automaticamente uma pré-release com o TAR ARMv5, checksum SHA-256 e instruções. Pull requests e outras branches não publicam Releases.

**Pré-release atual:** [ErnestoNet Candidate 993 (6bc5b0d)](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/tag/candidate-993-6bc5b0d)

- TAR: [hotspot-pix-armv5.tar](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/candidate-993-6bc5b0d/hotspot-pix-armv5.tar) (6.794.240 bytes).
- Verificação: [SHA256SUMS.txt](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/candidate-993-6bc5b0d/SHA256SUMS.txt).
- Instruções: [INSTALL-RELEASE.md](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/candidate-993-6bc5b0d/INSTALL-RELEASE.md).
- SHA-256 do TAR: `d1715fcb994c81e8d942ca3c92aa250c3f6cc0a5e247b677e8a32cbeb964769c`.
- CI da execução [#993](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/actions/runs/49174158788): testes Go, vet, verificações JS/RouterOS, cross-build ARMv5, geração do TAR e publicação da Release concluídos com sucesso.

O workflow gera tags candidatas únicas e nunca promove automaticamente para versão estável. Consulte [docs/GITHUB-RELEASES.md](docs/GITHUB-RELEASES.md) e [todas as Releases](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases). A Candidate 993 não é homologada para produção; ainda faltam instalação e testes físicos no E50UG.

## CI e limite de homologação

O workflow valida sintaxe JavaScript, testes Go com race detector, go vet, cross-build linux/arm/v5 e criação do TAR Docker. CI verde não comprova funcionamento do RouterOS real, certificado, rede do provedor, pagamento, webhook, reboot ou restauração. O E50UG ainda precisa homologação completa antes de aceitar clientes.

Links: [Implantação](docs/DEPLOYMENT.md) · [Estado atual](docs/E50UG-CURRENT-STATE.md) · [Testes de aceitação](docs/ACCEPTANCE-TESTS.md) · [Backup/restauração](docs/USB-BACKUP-RESTORE.md) · [MikroTik Containers](https://manual.mikrotik.com/docs/containers/).
