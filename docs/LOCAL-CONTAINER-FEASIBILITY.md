# Viabilidade do serviço local no E50UG

## Plataforma

- MikroTik E50UG / hEX Refresh.
- CPU EN7562CT, dois núcleos a 950 MHz.
- RAM 512 MB; NAND interna 128 MB.
- RouterOS **7.24.8**, conforme coleta física enviada em 15/12/2026.
- Imagem Container exigida: linux/arm/v5.
- USB 2.0 tipo A.

Fontes: [manual hEX Refresh](https://help.mikrotik.com/docs/spaces/UM/pages/279052324/hEX+refresh) e [manual RouterOS Containers](https://manual.mikrotik.com/docs/containers/).

## Decisão vigente de armazenamento

A proposta inicial de usar NAND para runtime foi substituída após o preflight registrar aproximadamente 104,4 MB livres. A margem não foi considerada segura para pull, extração, dados e atualização.

A arquitetura exige volume externo ext4 aprovado para root-dir, tmpdir, dados persistentes e certificados. **Atualização da coleta física de 15/12/2026:** o Kingston DataTraveler G3 aparece como `usb1-part1`, rótulo `ERNESTONET`, filesystem `ext4`, montado em modo gravável, com aproximadamente 3,93 GB totais e 3,77 GB livres. Isso corrige a identificação anterior como FAT32.

A mídia está formatada e montada corretamente para os diretórios observados, mas ainda **não está aprovada como runtime de produção**: falta medir I/O, estabilidade sob carga, persistência após reinicialização/queda de energia e testar restauração a partir de uma segunda cópia física. USB 2.0 e pendrive não devem ser tratados como equivalentes a SSD externo. Não formatar, particionar ou apagar o Kingston durante o diagnóstico. O volume de runtime não substitui backup independente em outro dispositivo físico.

## Estado observado no MikroTik em 15/12/2026

A coleta fornecida pelo operador mostra:

- Pacote RouterOS `container` instalado na versão 7.24.8.
- Container `hotspot-pix-service` parado; `start-on-boot=no`, `restart-policy=no`, `remote-image` vazio e `image-id` vazio.
- Arquivo local `hotspot-pix-armv5.tar` presente no USB (aprox. 6,5 MiB). A existência do TAR, isoladamente, não prova que a imagem foi importada corretamente nem que o rootfs é inicializável.
- `root-dir=/usb1-part1/ernestonet/rootfs`, `tmpdir=/usb1-part1/ernestonet/tmp` e volumes nomeados para certificados e dados.
- `veth-pix` configurada como `172.31.255.2/29`, gateway `172.31.255.1`; bridge privada `br-pix` possui o endereço `172.31.255.1/29`.
- O certificado REST do servidor contém SAN IP `172.31.255.1` e foi emitido pela CA interna `ernestonet-rest-ca`, que aparece como confiável. O certificado de servidor aparece `trusted=no`; isso, por si só, não indica falha, pois a confiança deve ser estabelecida pela CA. Ainda falta validar a configuração efetiva de `www-ssl` e a confiança do cliente no arquivo CA.
- O certificado público ACME cobre `hme0b2p34as.sn.mynetname.net`; a variável `PORTAL_ORIGIN` observada no Container usa `https://login.ernestonet.local`. Esses nomes não correspondem; alinhar hostname, SAN e origem antes de ativar o portal HTTPS.
- O DNS do RouterOS não apresenta servidores estáticos ou dinâmicos na coleta; a tabela de rotas apresentada contém somente a rota conectada de `br-pix`, sem rota padrão visível. A saída de DHCP client ainda é necessária para concluir se existe WAN DHCP ativo.
- `ether1` aparece como porta da bridge `bridge`, junto com `ether2`–`ether5`, enquanto a topologia planejada exige `ether1` como WAN separada. Não remover a porta remotamente sem confirmar o caminho de administração e o acesso WinBox.
- `veth-pix` aparece como porta inativa da bridge privada enquanto o Container está parado.
- `DATA_ENCRYPTION_KEY` está vazio. Conforme `docs/LOCAL-HOMOLOGATION.md`, o serviço gera uma chave aleatória e a persiste em `state.json.key` quando a variável não é fornecida. Portanto, vazio não comprova falha por si só; preservar `state.json` e `state.json.key` juntos e validar a inicialização/criptografia.
- A variável `TLS_KEY_PASSPHRASE` foi exposta em texto na saída compartilhada. Tratar o segredo como comprometido e rotacioná-lo localmente; nunca registrar seu valor em documentação ou Git.

Esta seção registra apenas a saída observada em 15/12/2026; não afirma que os testes de conectividade, autenticação REST, importação da imagem ou desempenho já foram aprovados.

## Imagem do projeto

- Go estático, compilado com GOOS=linux GOARCH=arm GOARM=5 CGO_ENABLED=0.
- Dockerfile usa scratch, sem shell nem package manager.
- O painel administrativo HTML é embutido no binário.
- CI testa Go, JavaScript, vet, cross-build ARMv5 e construção da imagem Docker.
- O GHCR só recebe imagem versionada quando uma tag semver é publicada; build CI de branch não significa imagem publicada.

## Regra de segurança

Não habilitar Container se:
- o pacote Container não corresponder exatamente ao RouterOS instalado e arquitetura;
- o volume externo não for ext4 ou não tiver espaço livre suficiente;
- desempenho, estabilidade, backup independente e restauração não estiverem aprovados;
- VETH, firewall, certificados e usuário REST não estiverem revisados.

## Confirmação física

Container é desabilitado por padrão. É necessário instalar o pacote correspondente, habilitar device-mode e confirmar fisicamente conforme o RouterOS solicitar. Testar o serviço no aparelho; CI não substitui homologação real.

## Fontes

- [E50UG / hEX Refresh](https://help.mikrotik.com/docs/spaces/UM/pages/279052324/hEX+refresh)
- [RouterOS Containers](https://manual.mikrotik.com/docs/containers/)
