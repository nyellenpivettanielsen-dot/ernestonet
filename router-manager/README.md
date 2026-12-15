# ErnestoNet Router Manager (MVP de consulta)

Este módulo é uma implementação independente do legado de captive portal. Não usa contas de assinantes, Hotspot para cobrança, Pix, Mercado Pago ou InfinitePay.

## Estado desta entrega

- Painel HTTPS local com autenticação administrativa HTTP Basic.
- Restrição obrigatória por CIDRs LAN/VPN.
- Cliente RouterOS REST exclusivamente HTTPS, com validação da CA.
- Consultas GET em uma lista fechada: recursos, RouterBOARD, interfaces, endereços, rotas, DHCP, firewall/NAT, serviços e discos.
- Resposta filtrada por campos permitidos; não retorna senhas, tokens ou conteúdo arbitrário.
- Nenhuma operação de escrita está implementada nesta etapa.

## Variáveis obrigatórias

`LISTEN_ADDR` (padrão `:8443`; restrinja por firewall e `ADMIN_ALLOWED_CIDRS`), `TLS_CERT_FILE`, `TLS_KEY_FILE`, `ADMIN_USERNAME`, `ADMIN_PASSWORD` (mínimo 16 caracteres), `ADMIN_ALLOWED_CIDRS`, `ROUTEROS_REST_URL` (HTTPS), `ROUTEROS_USERNAME`, `ROUTEROS_PASSWORD`. `ROUTEROS_CA_FILE` é opcional quando a CA já é confiável no sistema.

Use um usuário RouterOS exclusivo, com política de leitura mínima e acesso REST limitado à rede do serviço. Não reutilize a senha do administrador principal do roteador. Não exponha REST nem painel na WAN.

## Testes

```sh
go test -race -count=1 ./...
go vet ./...
CGO_ENABLED=0 GOOS=linux GOARCH=arm GOARM=5 go build -trimpath -o /tmp/ernestonet-router-manager .
```

## Limitações

Este MVP ainda não é um instalador, não configura certificados, firewall, usuários RouterOS ou Container. Também não executa mudanças no roteador. Antes de qualquer operação de escrita serão adicionados backup, confirmação, auditoria e verificação pós-ação. Ainda exige homologação física no E50UG e compatibilidade com a versão RouterOS efetivamente instalada.
