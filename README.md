# ErnestoNet — Gerenciador do MikroTik

O ErnestoNet é um **gerenciador local do próprio roteador MikroTik**: instalar no equipamento, abrir um painel pela rede local e administrar o RouterOS. Não é provedor, portal de assinantes nem sistema de cobrança.

Pix, Mercado Pago, InfinitePay, planos comerciais, cadastro de clientes e venda de acesso estão fora do escopo.

## Implementação nova

O módulo independente `router-manager/` é a nova base do produto e não depende do runtime antigo:

- Painel HTTPS local com sessões seguras, cookies protegidos, CSRF e limitação de tentativas de login.
- Restrição obrigatória por CIDRs LAN/VPN.
- Cliente RouterOS REST HTTPS com validação de certificado, prefixo `/rest` obrigatório e sem redirecionamentos.
- Diagnóstico somente leitura de recursos, RouterBOARD, interfaces, IPs, rotas, DHCP, firewall/NAT, serviços e discos.
- Campos de resposta filtrados; nenhum terminal ou comando arbitrário exposto.
- Testes de sessão, CSRF, limitação de login, REST/TLS e build ARMv5 no CI.
- Script de preflight RouterOS somente leitura, validado automaticamente.
- Dockerfile mínimo para ARM32/v5, construído no CI como artefato (ainda não é instalador RouterOS).

**Estado atual: MVP de diagnóstico com exportação textual opcional.** Não altera a configuração de rede nem oferece backup binário/restauração; a exportação `.rsc` usa uma conta RouterOS temporária de permissão elevada, apaga o arquivo temporário ao concluir e não persiste a senha no app. Não instala Container e não deve ser implantado em produção. O runtime legado continua no repositório durante a migração e não é o produto final.

Consulte [guia do Container](router-manager/CONTAINER-DEPLOYMENT.md), [router-manager/README.md](router-manager/README.md), [segurança](docs/ROUTER-MANAGER-SECURITY.md), [plano seguro do instalador](docs/INSTALLER-SAFETY-PLAN.md), [preflight somente leitura](routeros/ROUTER-MANAGER-PREFLIGHT-READONLY.rsc) e [escopo/aceite](docs/PRODUCT-SCOPE-ROUTER-MANAGER.md).

## Próximas etapas

1. Validar o MVP com mocks e CI; testar REST contra RouterOS real.
2. Integrar e homologar o cliente REST com versões RouterOS suportadas; provisionar credenciais com privilégio mínimo.
3. Ampliar diagnóstico sem expor dados sensíveis.
4. Implementar backup binário seguro, verificação, restauração e rollback testados.
5. Implementar ações tipadas, cada uma com confirmação, auditoria e rollback.
6. Criar instalador que detecte hardware, RouterOS, Device Mode, portas e armazenamento, preservando a rede existente.
7. Remover/depreciar o runtime de pagamentos/assinantes e atualizar releases.
8. Homologar no MikroTik hEX Refresh E50UG físico.

## Alvo inicial e segurança

- MikroTik hEX Refresh E50UG, RouterOS v7; versão exata ainda precisa ser homologada.
- ARMv5 quando Container for usado.
- Painel inicialmente LAN-only; acesso remoto somente por VPN.
- Nenhuma senha padrão no código ou no repositório.
- Não presumir WAN DHCP, bridge, endereços IP ou portas livres.
- Não formatar armazenamento, resetar o roteador nem substituir regras de firewall automaticamente.
- USB FAT32 anteriormente observado não está aprovado como runtime de Container.

## Testes do módulo novo

```sh
cd router-manager
go test -race -count=1 ./...
go vet ./...
CGO_ENABLED=0 GOOS=linux GOARCH=arm GOARM=5 go build -trimpath -o /tmp/ernestonet-router-manager .
```

O CI comprova compilação e testes de software, não substitui homologação física. **Não instalar esta versão no roteador até a entrega do instalador, backup/rollback e validação real.**
