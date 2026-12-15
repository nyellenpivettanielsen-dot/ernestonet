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

Monte o certificado e a chave do painel como volumes somente leitura e garanta que sejam legíveis pelo UID/GID 65532. A imagem não grava configuração em disco e mantém sessões apenas em memória.

## Usuário REST somente leitura

O usuário de integração deve ter apenas as políticas `read,api,rest-api`; não use os grupos padrão `full` ou `write` e não conceda `sensitive`. Exemplo conceitual (substitua os nomes e o IP de origem pelo IP real do veth do Container, e crie uma senha exclusiva fora do repositório):

```routeros
/user/group/add name=ernestonet-read policy=read,api,rest-api
/user/add name=ernestonet-ro group=ernestonet-read password="SENHA_UNICA_FORTE" address=IP_DO_CONTAINER/32
```

Antes de executar, confira se o grupo/usuário já existem e se o RouterOS aceita a sintaxe na versão instalada. Restrinja também o serviço `www-ssl` para a origem do Container e mantenha TLS com certificado confiável. Não habilite `www` HTTP.

## Exportação textual opcional\n\nA função de exportação textual exige credenciais temporárias de uma conta RouterOS separada com `read,write,ftp,test,api,rest-api`. A política `write` é ampla no RouterOS; não use essa conta para o funcionamento normal do painel, não a grave no envlist e restrinja seu campo `address` ao IP do Container. O operador informa a credencial no momento da exportação; o app não a persiste. O arquivo `.rsc` é lido em blocos e apagado do roteador ao final. Essa função não cria backup binário nem restaura configuração.\n\n## Rede

- Coloque o Container em rede/veth isolada com rota até o IP de gerenciamento do RouterOS.
- Permita TCP 8443 somente da LAN/VPN.
- Permita o Container alcançar `www-ssl` do RouterOS pela porta configurada para REST.
- Não habilite `www` HTTP e não exponha painel ou REST na WAN.
- Certifique-se de que o certificado do RouterOS tenha SAN correspondente ao host usado em `ROUTEROS_REST_URL`.

## Limitações

Esta imagem contém somente o MVP de diagnóstico read-only. Ela não configura RouterOS, não cria backup, não altera firewall/interface/DHCP e não instala Container. O provisionamento e o instalador ainda precisam de implementação e homologação física.
