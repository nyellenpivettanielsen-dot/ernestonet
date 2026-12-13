# Testes de aceitação — arquitetura nativa ErnestoNet

## Regra

Todos os testes devem ocorrer em ambiente de laboratório, com backup. A arquitetura final precisa funcionar no E50UG / RouterOS 7.20.x sem Container, VPS ou armazenamento USB/SSD para runtime. Não aceitar pagamentos reais antes da homologação.

## A. Plataforma
- [ ] Confirmar modelo E50UG, versão RouterOS 7.20.x, arquitetura, RAM e NAND livre.
- [ ] Confirmar que portal, lógica e persistência funcionam sem Container.
- [ ] Confirmar que nenhum arquivo de runtime é necessário em USB/SSD.
- [ ] Medir uso de CPU, RAM, NAND, latência e gravações.
- [ ] Testar reboot, queda de energia, backup e restauração.
- [ ] Confirmar que o funcionamento diário não depende do GitHub.

## B. Cadastro e autenticação
- [ ] Cadastro de nome completo, telefone, e-mail e senha.
- [ ] Recusar duplicidade de telefone/e-mail conforme regra definida.
- [ ] Senhas protegidas por mecanismo criptográfico forte e verificável; nunca texto puro.
- [ ] Cadastro não concede internet paga.
- [ ] Login, logout, rate limit e recuperação de sessão.
- [ ] Painel do cliente exibe plano, vencimento, tempo restante e dispositivos.

## C. Plano e dispositivos
- [ ] Preço inicial R$ 15,00 por 30 dias.
- [ ] Owner altera preço; novos pedidos usam o preço novo e pedidos existentes preservam o original.
- [ ] Renovação antes do vencimento soma 30 dias; depois do vencimento inicia novo período.
- [ ] No máximo três MACs persistentes por conta.
- [ ] No máximo três sessões simultâneas.
- [ ] Quarto dispositivo bloqueado/desconectado até remoção de um aparelho antigo.
- [ ] Cliente pode renomear e remover dispositivo.
- [ ] Janela de 10 minutos por MAC apenas para concluir pagamento; sem plano gratuito.
- [ ] Confirmar no E50UG `trial-uptime-limit=10m`, `trial-uptime-reset=3650d` e `trial-user-profile=ernestonet-trial-10m`.
- [ ] Confirmar que `login-by` preserva todos os métodos anteriores e apenas acrescenta `trial`.
- [ ] Confirmar que o mesmo MAC não consegue reutilizar a janela antes do reset.

## D. Pagamentos
- [ ] Mercado Pago Pix: criar cobrança, QR/copia e cola e recuperar cobrança.
- [ ] InfinitePay: criar checkout e reconciliar retorno.
- [ ] Credenciais ficam somente em armazenamento protegido do roteador; nunca no browser, HTML, JS ou Git.
- [ ] RouterOS consulta o gateway diretamente e valida ID, referência, valor, moeda e estado.
- [ ] Browser, QR, query string e webhook isolado nunca aprovam pagamento.
- [ ] Repetição de chamada, timeout e retorno tardio não criam crédito duplicado.
- [ ] Pagamento pendente/recusado/expirado não libera acesso.
- [ ] Estorno/cancelamento segue regra de reconciliação confiável.
- [ ] Preço original de cada pedido permanece imutável.
- [ ] Testes de gateway em sandbox quando disponível; InfinitePay exige teste real de baixo valor somente após autorização.

## E. Painéis e papéis
- [ ] Painel cliente: cadastro, login, plano, vencimento, pagamentos e dispositivos.
- [ ] Painel admin: clientes, sessões, MAC/IP/hostname real, pagamentos, preço, gateway e bloqueios.
- [ ] Owner pode promover/rebaixar administradores.
- [ ] Admin promovido tem acesso gratuito e permissões limitadas.
- [ ] Admin não altera preço, credenciais ou papéis de outros administradores.
- [ ] Nenhuma credencial RouterOS ou gateway é enviada ao JavaScript.
- [ ] Todas as operações administrativas exigem autenticação e autorização no lado confiável.

## F. Acesso remoto e segurança
- [ ] WireGuard funciona pelo celular fora da LAN.
- [ ] Firewall bloqueia administração pela WAN pública.
- [ ] Winbox, SSH, API e REST não são expostos à rede de clientes nem à WAN.
- [ ] HTTPS valida certificado e hostname.
- [ ] Proteção contra CSRF, replay, brute force e enumeração de contas.
- [ ] Logs não contêm senhas, tokens, API Keys ou dados pessoais desnecessários.

## Critério final

Todos os itens devem passar no equipamento físico. Testes de sintaxe ou CI não substituem homologação. Se um requisito não puder ser implementado nativamente com segurança, registrar o bloqueio e não declarar o ErnestoNet funcional.
