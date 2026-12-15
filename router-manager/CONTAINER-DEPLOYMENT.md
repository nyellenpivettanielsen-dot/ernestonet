# Imagem Container — Router Manager

## Compatibilidade

A imagem é construída como Linux ARM32/v5 (`linux/arm/v5`) para o limite de Container documentado para CPUs EN7562CT, incluindo o hEX Refresh E50UG. O binário Go é compilado com `GOARCH=arm GOARM=5`.

O Container no RouterOS exige habilitação prévia do Device Mode com acesso físico. O instalador ainda não faz essa etapa nem cria veth/bridge/firewall automaticamente.

## Variáveis de ambiente

Configure via RouterOS envlist, sem colocar segredos em scripts públicos:

- `LISTEN_ADDR=:8443`
- `TLS_CERT_FILE=/run/secrets/panel.crt`
- `TLS_KEY_FILE=/run/secrets/panel.key`
- `ADMIN_USERNAME=<usuário definido no primeiro provisionamento>`
- `ADMIN_PASSWORD=<segredo aleatório com pelo menos 16 caracteres>`
- `ADMIN_ALLOWED_CIDRS=<CIDRs privados LAN/VPN aprovados>`
- `ROUTEROS_REST_URL=https://<nome-ou-ip-com-certificado>/rest`
- `ROUTEROS_USERNAME=<usuário REST somente leitura>`
- `ROUTEROS_PASSWORD=<segredo exclusivo do usuário REST>`
- `ROUTEROS_CA_FILE=/run/secrets/router-ca.crt` (quando a CA não estiver no bundle do sistema)

Monte o certificado e a chave do painel como volumes somente leitura. A imagem roda como UID/GID 65532, não grava configuração em disco e mantém sessões apenas em memória.

## Rede

- Coloque o Container em rede/veth isolada com rota até o IP de gerenciamento do RouterOS.
- Permita TCP 8443 somente da LAN/VPN.
- Permita o Container alcançar `www-ssl` do RouterOS pela porta configurada para REST.
- Não habilite `www` HTTP e não exponha painel ou REST na WAN.
- Certifique-se de que o certificado do RouterOS tenha SAN correspondente ao host usado em `ROUTEROS_REST_URL`.

## Limitações

Esta imagem contém somente o MVP de diagnóstico read-only. Ela não configura RouterOS, não cria backup, não altera firewall/interface/DHCP e não instala Container. O provisionamento e o instalador ainda precisam de implementação e homologação física.
