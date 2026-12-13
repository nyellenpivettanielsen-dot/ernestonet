# Preparacao antes da instalacao — ErnestoNet / E50UG

## Estado

Codigo e fluxos de pagamento implementados, mas o E50UG fisico ainda nao foi homologado. Nao aceitar pagamentos reais.

## Diagnostico atual do equipamento

- RouterOS 7.20.8 long-term; CPU ARM, container linux/arm/v5.
- 512 MiB RAM, aproximadamente 439 MiB livres; NAND com aproximadamente 102,7 MiB livres.
- USB Kingston DataTraveler G3 em ext4, mount-point usb1-part1, cerca de 3,51 GiB livres.
- USB 2.0 abaixo da recomendacao sequencial de 100 MB/s; nao considerar producao sem teste.
- Container local `ernestonet` parado, TAR local importado, root-dir `rootfs-v2`, sem envlist/mounts.
- Bridge/VETH de container 172.31.255.0/29 ja existem.
- Hotspot server ainda nao existe; bridge LAN 192.168.88.1/24 e DHCP ativo.
- IP WAN 192.168.1.178 e gateway 192.168.1.1; IP Cloud reporta NAT. Verificar router upstream/CGNAT antes de WG/webhook.

## Bloqueios para iniciar o serviço

1. Auditar hash/versao do TAR local contra artefato CI ARMv5 da branch.
2. Carregar portal completo, incluindo `login.html`, `alogin.html`, CSS e scripts.
3. Gerar certificado ACME publico e exportar certificado/key para o container; gerar CA interna para RouterOS REST.
4. Ativar RouterOS WWW-SSL com certificado REST interno e conta REST dedicada, restringida ao IP VETH.
5. Configurar mounts persistentes para data e certs e variaveis obrigatorias sem expor segredos no GitHub/chat.
6. Revisar o role owner: `ADMIN_OWNER_PHONE` deve corresponder ao telefone em formato normalizado; registrar essa conta pelo portal apos o serviço estar online.
7. Confirmar perfil Hotspot `plano-30d` com limite compartilhado de tres sessoes e worker de expiracao.
8. Testar rede, pagamento sandbox e restauracao antes da producao.

## Fluxo do owner

O owner e criado no primeiro cadastro com telefone igual ao `ADMIN_OWNER_PHONE`. Startup nao cria conta sem senha. O primeiro cadastro precisa ocorrer depois de container/API/TLS/REST estarem funcionais. Se telefone ja pertence a conta nao-owner, o servico aborta para evitar promover a pessoa errada.

