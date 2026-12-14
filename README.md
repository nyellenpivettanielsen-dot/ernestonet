# ErnestoNet — Hotspot de pagamentos para MikroTik hEX Refresh (E50UG)

Projeto de portal cativo e gestão de acesso para MikroTik E50UG / RouterOS 7. O portal, backend, cadastro e estado ficam no próprio roteador; não usa VPS nem banco de aplicação externo. O armazenamento externo é opcional. O instalador deve avaliar dois perfis: interno, usando a NAND somente se capacidade, margem operacional, I/O e persistência forem aprovados; e externo, usando USB/SSD com filesystem ext4 aprovado. Sem unidade conectada, o sistema avalia o perfil interno e informa se ele é viável. Diagnóstico físico de 2026-12-14: o Kingston DataTraveler G3 está montado em `usb1-part1`, EXT4, USB 2.0, com aproximadamente 3,77 GB livres. EXT4 e espaço são apenas pré-requisitos iniciais: a unidade continua não aprovada para runtime até medir desempenho/IOPS, validar persistência após reboot e testar restauração a partir de backup independente. Isso não torna Kingston nem mídia externa uma exigência universal.

**Estado atual: código em integração e ainda não homologado no E50UG físico. Não aceitar pagamentos reais de clientes até concluir a homologação.**

## Requisitos

- Serviço local em Container ARMv5 no E50UG.
- Armazenamento do Container: perfil interno ou externo, selecionado após avaliação real. O externo exige filesystem ext4 aprovado. O diagnóstico atual encontrou cerca de 104 MiB livres na NAND, o que não permite presumir viabilidade interna; é preciso comparar com rootfs extraído, dados, temporários, atualizações e reserva operacional. O Kingston atual está em EXT4/USB 2.0, com cerca de 3,77 GB livres; ainda não está aprovado para runtime porque faltam medição de I/O, estabilidade, persistência e restauração independente.
- Plano inicial R$ 15,00 por 30 dias corridos, com preço editável e persistente no painel administrativo.
- Até três dispositivos persistentes por conta, identificados pelo MAC observado no RouterOS, e até três sessões simultâneas.
- Sem limite artificial de velocidade ou franquia de dados imposto pelo projeto.
- Cadastro obrigatório com nome completo, telefone, e-mail e senha.
- Janela temporária de 10 minutos por MAC para abrir o portal e concluir pagamento. Não é degustação, plano gratuito nem acesso pago.
- Acesso normal liberado somente após confirmação server-side do provedor de pagamento.
- Mercado Pago Pix e InfinitePay Checkout Integrado implementados como provedores selecionáveis no painel. Outros gateways precisam de adaptador próprio.

## Pagamentos e segurança

**Mercado Pago:** cria cobrança Pix, exibe QR/copia e cola e consulta o status diretamente no servidor, validando ID, referência, valor e moeda.

**InfinitePay:** cria link de Checkout, recebe retorno do comprador e webhook HTTPS isolado na porta 8444. Como o webhook não possui assinatura, o backend consulta o endpoint oficial `/payment_check` e valida a referência e o valor original antes de liberar. O Checkout Integrado não oferece sandbox e não permite desligar totalmente cartão; o primeiro teste exige transação real de baixo valor. Se a operadora estiver sob CGNAT, o webhook de entrada não alcança o roteador; nesse caso, o comprador precisa retornar ao portal após pagar para confirmar a transação.

Nenhum browser, QR ou webhook isolado pode declarar pagamento aprovado. Se o servidor não conseguir confirmar, o acesso permanece bloqueado. Notificações de estorno InfinitePay são sinalizadas para revisão administrativa porque o provedor não oferece consulta de estorno documentada que permita distinguir automaticamente estorno de pagamento pendente.

## Identificação de dispositivos

O painel administrativo relaciona sessão ativa com nome completo, telefone e e-mail da conta, MAC e IP observados no RouterOS, hostname DHCP quando fornecido e tempo conectado. O cliente pode escolher um nome para o aparelho. Se o RouterOS não fornecer hostname e o cliente não tiver nomeado o dispositivo, a interface mostra “Não identificado pelo roteador”; não inventa marca, modelo ou proprietário.

## Estado técnico

O serviço Go ARMv5 mantém ledger de créditos de 30 dias, renovações, vencimento e provisionamento via RouterOS REST HTTPS. Credenciais de pagamento e senhas ficam cifradas com AES-256-GCM no estado local. O painel administrativo usa login individual por telefone/senha da conta, sessão aleatória em cookie Secure/HttpOnly/SameSite=Strict (8 h), allowlist CIDR opcional, rate limit e VPN WireGuard recomendada para acesso remoto. O owner promove/rebaixa administradores; admins promovidos têm acesso gratuito e permissões limitadas. Somente owner altera preço e credenciais de gateways.

O CI valida sintaxe JavaScript, testes Go com race detector, go vet, compilação linux/arm/v5 e construção da imagem Docker. **CI aprovado não equivale a teste físico.**

## Administração e acesso remoto

A conta owner é identificada por `ADMIN_OWNER_PHONE`, que deve corresponder ao telefone da conta principal cadastrada no portal. Cadastre essa conta antes de iniciar o serviço. O painel não usa Basic Auth nem uma senha administrativa global: cada administrador entra com a própria conta. O acesso remoto deve passar por WireGuard e HTTPS; não exponha REST, WinBox, SSH ou API RouterOS à WAN.

## Limites físicos

O E50UG usa CPU EN7562CT e aceita imagens Container arm32v5. A MikroTik recomenda armazenamento externo para volumes Container e desaconselha NAND interna, mas o ErnestoNet deve avaliar ambos os perfis e não exigir que todo usuário conecte uma unidade. O perfil interno só pode ser usado após comprovação de espaço, margem operacional, I/O e persistência. O Kingston atualmente conectado é USB 2.0/EXT4 e ainda não está aprovado para runtime: faltam testes de desempenho/IOPS, estabilidade, persistência e restauração independente. Nenhuma formatação ou implantação foi autorizada.

## Estrutura

- `local-service/`: backend Go, adaptadores Mercado Pago/InfinitePay, painel administrativo e imagem ARMv5.
- `hotspot/`: portal de cadastro/login, painel do cliente, janela temporária de pagamento e checkout.
- `routeros/`: diagnóstico, Hotspot, rede Container, certificados, webhook, preflight USB (`23-usb-storage-preflight.rsc`), diretórios externos, backup USB, VPN administrativa WireGuard (`24-wireguard-admin-template.rsc`), implantação e atualizador GHCR (`22-update-container-template.rsc`).
- `docs/DEPLOYMENT.md`: implantação controlada.
- `docs/UPDATES.md`: publicação de versões no GitHub Container Registry e atualização/rollback da imagem pelo RouterOS.
- `docs/ACCEPTANCE-TESTS.md`: testes de homologação física.
- `docs/LOCAL-HOMOLOGATION.md`: testes automatizados com serviços simulados, sem cobranças reais.
- `docs/LOCAL-SERVICE-SECURITY.md`: segredos, REST, TLS e painel.
- `docs/USB-BACKUP-RESTORE.md`: backup e restauração.
- `docs/USB-RUNTIME-AND-BACKUP-PLAN.md`: avaliação do armazenamento USB atual, requisitos de filesystem, separação de runtime e backup e sequência segura.

## Antes de executar

1. Não resetar o MikroTik.
2. Preservar o conteúdo existente do Kingston e manter cópia externa verificada antes de qualquer operação destrutiva. Seguir `docs/USB-RUNTIME-AND-BACKUP-PLAN.md`.
3. Executar somente `routeros/00-preflight.rsc`.
4. Conferir portas, bridge, DHCP, rotas, DNS, disco, device-mode e arquivos existentes.
5. Confirmar o tipo de WAN com o provedor (DHCP, PPPoE, IP estático, VLAN ou vínculo MAC).
6. Seguir `docs/DEPLOYMENT.md` e concluir todos os testes físicos antes de aceitar clientes.

Nunca comite tokens, senhas, CPF, dados de clientes ou exports sensíveis. Não compartilhe credenciais em chat.

## Links úteis

- [Decisão de arquitetura](docs/ARCHITECTURE-DECISION.md)
- [Plano de runtime e backup USB](docs/USB-RUNTIME-AND-BACKUP-PLAN.md)
- [Guia de implantação](docs/DEPLOYMENT.md)
- [Estado de implementação](docs/IMPLEMENTATION-STATUS.md)
- [Matriz de requisitos](docs/REQUIREMENTS-MATRIX.md)
- [Testes de aceitação](docs/ACCEPTANCE-TESTS.md)
- [Backup USB](docs/USB-BACKUP-RESTORE.md)
- [MikroTik Container docs](https://manual.mikrotik.com/docs/containers/)
- [E50UG / hEX Refresh](https://help.mikrotik.com/docs/spaces/UM/pages/279052324/hEX+refresh)
- [Documentação Checkout InfinitePay](https://www.infinitepay.io/checkout-documentacao)

A implementação está em integração e passou por verificações automatizadas, mas ainda não foi homologada no E50UG físico. Não aceitar pagamentos reais até concluir a homologação. O estado do painel deve refletir cadastros reais e sessões observadas no RouterOS; dados de teste não podem ser apresentados como dados reais.
