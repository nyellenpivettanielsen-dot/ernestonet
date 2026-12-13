# Implantacao controlada no E50UG — RouterOS 7.20.8

## Estado

O backend Go ARMv5 e o portal estao no repositorio. A integracao foi auditada contra o E50UG informado, mas ainda nao foi homologada no roteador fisico. Nao aceitar pagamentos reais antes dos testes de aceitacao.

## Estado real do appliance auditado

- Container existente: `ernestonet`, importado do TAR `usb1-part1/ernestonet/hotspot-pix-armv5.tar`, status stopped.
- Root directory existente: `usb1-part1/ernestonet/rootfs-v2`.
- Interface virtual `veth-pix` e bridge `br-pix` ja existem em `172.31.255.0/29`.
- Container esta sem mounts e sem envlist; portal/certs/data estao vazios ou sem arquivos visiveis.
- USB identificado como ext4, mas USB 2.0; desempenho e estabilidade precisam de homologacao.
- Ainda nao ha Hotspot server criado.

## Dependencias obrigatorias antes de iniciar

1. Verificar a origem/versao do TAR local e comparar com artefato CI da branch auditada.
2. Carregar os arquivos de `hotspot/` em `usb1-part1/ernestonet/portal` e `alogin.html` na mesma pasta. O diretorio portal ja existe, mas esta vazio.
3. Emitir/validar certificado ACME `hotspot-pix-public` e preparar os certificados REST internos.
4. Preparar `api.crt`, `api.key` e `router-ca.crt` no diretorio certs.
5. Configurar usuario REST dedicado, firewall interno e HTTPS com certificado correto.
6. Configurar mounts persistentes para `/var/lib/hotspot` e `/certs`, variaveis obrigatorias e envlist no container existente `ernestonet`; nao criar container duplicado.
7. Confirmar profile `plano-30d`, com `shared-users=3`; confirmar IP/DHCP antes de criar Hotspot server.
8. Confirmar rota do portal e conectividade container -> Internet -> provedores.
9. Validar WireGuard e alcance do endpoint de administracao. O IP WAN do MikroTik foi reportado privado, atras de NAT; inbound WG/webhook pode precisar port-forward no equipamento upstream ou alternativa se CGNAT.

## Sequencia operacional proposta (sem comandos destrutivos)

1. `/disk print detail` e `/file print detail where name~"usb1-part1/ernestonet"` para confirmar paths.
2. Copiar arquivos do portal do GitHub para USB; nao usar scripts antigos que assumem NAND.
3. Executar script 16 apenas depois de revisar diretorios existentes; preserva rootfs-v2.
4. Executar script 09 depois de confirmar certificados e certs path.
5. Executar script 14 apos ACME valido e depois de validar mounts/envlist. O script de renovacao reinicia o container se fingerprint mudar.
6. Configurar Hotspot profile HTML directory com script 17.
7. Preparar perfil `plano-30d` e regras de trial (script 21) apos criar Hotspot server.
8. Configurar listener da API :8443 e webhook isolado :8444, sem expor painel/REST a WAN.
9. Iniciar o container apenas depois de envs/mounts e healthcheck estarem validados.
10. Testar cadastro, login CHAP, registro de MAC, quatro dispositivos, pagamento pendente/aprovado, renovacao e vencimento.

## Regras de pagamento e acesso

- API Go principal: HTTPS :8443; listener isolado webhook InfinitePay: HTTPS :8444 apenas `POST /api/v1/webhooks/infinitepay`.
- Mercado Pago e chamado server-side. Nao liberar `api.mercadopago.com` para os clientes no Walled Garden.
- Checkout InfinitePay precisa de dominios oficiais liberados apos o fim do trial; validar host real do checkout antes de ampliar allowlist.
- A janela de 10 minutos usa RouterOS trial por MAC (reset 3650d). Nao e plano gratuito.
- Conta/renovacao: ledger de 30 dias, acesso so apos confirmacao server-side.
- A validade e aplicada pelo worker Go, com reconciliacao aproximada a cada 30 segundos; testar desconexao ao expirar.

## Limitacoes e pendencias de homologacao

- A versao do TAR atual nao foi confirmada contra main; pode estar desatualizada.
- Template 18 de pull remoto esta desativado para o appliance com TAR local.
- A sintaxe de mounts/envlists precisa de teste de importacao no RouterOS 7.20.8 antes de editar o container em producao.
- USB 2.0 e inferior a recomendacao sequencial de armazenamento; nao vender ate testes de estabilidade.
- Webhook/WireGuard precisam de conectividade externa; o MikroTik esta atras de NAT.
- Testar ACME, REST TLS, Hotspot HTTPS, pagamento sandbox, renovacao, expiracao, reboot, perda de energia e restauracao.

