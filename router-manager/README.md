# ErnestoNet Router Manager (MVP de consulta)

Este módulo é uma implementação independente do legado de captive portal. Não usa contas de assinantes, Hotspot para cobrança, Pix, Mercado Pago ou InfinitePay.

## Estado desta entrega

- Painel HTTPS local com login administrativo por sessão.
- Cookies `Secure`, `HttpOnly` e `SameSite=Strict`; token CSRF em memória para operações POST autenticadas.
- Bloqueio temporário após cinco falhas de login por IP (janela de cinco minutos).
- Restrição obrigatória por CIDRs privados LAN/VPN.
- Cliente RouterOS REST exclusivamente HTTPS, com validação da CA e sem seguir redirecionamentos.
- A URL REST deve ser completa, por exemplo `https://192.168.88.1/rest`.
- Consultas GET em uma lista fechada: recursos, RouterBOARD, interfaces, endereços, rotas, DHCP, firewall/NAT, serviços e discos.
- Resposta filtrada por campos permitidos e limitada a 1 MiB; não retorna senhas, tokens ou conteúdo arbitrário.
- Nenhuma alteração de configuração RouterOS está implementada. Há uma exportação textual opcional: cria e apaga um arquivo `.rsc` temporário, usando credenciais temporárias fornecidas pelo operador; não é backup binário nem restauração.

## Variáveis obrigatórias

- `LISTEN_ADDR` (padrão `:8443`; firewall do RouterOS deve liberar apenas LAN/VPN).
- `TLS_CERT_FILE` e `TLS_KEY_FILE`.
- `ADMIN_USERNAME` e `ADMIN_PASSWORD` (mínimo 16 caracteres).
- `ADMIN_ALLOWED_CIDRS` (somente redes privadas LAN/VPN; exemplo: `192.168.88.0/24,10.10.0.0/24`).
- `ROUTEROS_REST_URL` (HTTPS terminando em `/rest`, sem query ou credenciais na URL).
- `ROUTEROS_USERNAME` e `ROUTEROS_PASSWORD`.
- `ROUTEROS_CA_FILE` é opcional quando a CA já é confiável no sistema.

Use um usuário RouterOS exclusivo, com política de leitura mínima e acesso REST limitado à rede do serviço. Não reutilize a senha do administrador principal do roteador. Não exponha REST nem painel na WAN.

## Testes

```sh
go test -race -count=1 ./...
go vet ./...
CGO_ENABLED=0 GOOS=linux GOARCH=arm GOARM=5 go build -trimpath -o /tmp/ernestonet-router-manager .
```

## Limitações

Este MVP ainda não é um instalador, não configura certificados, firewall, usuários RouterOS ou Container. Também não executa mudanças no roteador. Ainda faltam backup binário, restauração, confirmação/auditoria para alterações de configuração e verificação pós-ação. Ainda exige teste com RouterOS real e homologação física no E50UG.
