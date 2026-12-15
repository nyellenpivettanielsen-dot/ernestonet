# Correções pendentes identificadas no diagnóstico do E50UG

Atualizado em 15/12/2026. Este documento separa correções já feitas no repositório de verificações que ainda dependem do arquivo TAR e do roteador físico.

## Correções aplicadas ao repositório

1. `hotspot/trial.html` agora usa `$(link-login)`, variável oficial do HotSpot RouterOS. O link é substituído pelo roteador ao servir a página; não deve conter `https://$(hostname)/login`, pois o navegador não interpreta variáveis RouterOS.
2. `routeros/18-create-local-container-template.rsc` agora inclui a variável `TLS_KEY_PASSPHRASE`. O valor padrão do template é vazio: mantenha vazio se a chave PEM exportada não tiver senha; preencha somente na cópia local do script, antes de importá-lo, se a chave estiver criptografada. Nunca publique o valor, envie em chat, issue, log ou commit.
3. O template continua exigindo que o operador informe localmente o hostname HTTPS, telefone normalizado do proprietário e senha REST. Não existem credenciais padrão universais no repositório.

## Hostname e certificados

O hostname configurado em `PORTAL_ORIGIN` precisa ser exatamente o nome DNS presente no SAN do certificado servido pelo backend. O nome público IP Cloud/ACME deve ser descoberto no próprio roteador; não copiar um hostname observado em outro equipamento ou exemplo.

- Portal e certificado público: usar o mesmo FQDN IP Cloud/ACME.
- REST RouterOS interno: continuar usando `https://172.31.255.1/rest` e a CA interna exportada em `router-ca.crt`; esse certificado interno é distinto do certificado público do portal.
- Não usar `.local` com certificado público ACME, a menos que o certificado realmente contenha esse nome (não é o caso esperado).
- Antes de iniciar o Container, conferir SAN, validade, cadeia, correspondência entre chave e certificado e se o processo consegue ler a chave. Se a chave foi exposta, rotacioná-la no roteador e atualizar o certificado/arquivos locais.

## Credenciais obrigatórias do serviço

O serviço encerra a inicialização se `ADMIN_OWNER_PHONE` não for um telefone válido com código do país e DDD. O número deve corresponder à conta proprietária cadastrada no portal. A identidade `ernesto` é o nome de usuário solicitado para a conta owner, mas o mecanismo atual de autorização do owner continua vinculado a `ADMIN_OWNER_PHONE`; não remover essa variável nem alegar que username já substitui telefone.

O serviço também exige `ROUTEROS_REST_URL`, `ROUTEROS_USERNAME`, `ROUTEROS_PASSWORD` e uma CA válida para TLS. A senha REST deve ser criada localmente e não pode ser reutilizada como senha do administrador do roteador.

### Chave TLS e passphrase

`TLS_KEY_PASSPHRASE` é opcional somente quando `api.key` está sem criptografia. Se a chave PEM estiver criptografada, configurar a passphrase no envlist local. O repositório contém apenas campo vazio/placeholder, nunca o segredo. Não cole a passphrase no terminal se ele registrar histórico ou se a saída for compartilhada.

### Chave de cifragem dos dados

`DATA_ENCRYPTION_KEY` pode ficar vazia na primeira inicialização: o serviço gera `state.json.key` e persiste ao lado de `state.json`. Os dois arquivos devem permanecer juntos e ser incluídos no backup protegido. Se já houver `state.json` com dados e não houver chave correspondente, o serviço recusa gerar outra chave para evitar perda de acesso aos dados.

## Imagem Container local

O arquivo `usb1-part1/ernestonet/tmp/hotspot-pix-armv5.tar` foi encontrado no diagnóstico, mas a existência e o tamanho do TAR não comprovam que ele seja uma imagem OCI válida, completa ou compatível com ARMv5.

Antes de importar:
1. Copiar o TAR para um computador sem alterar o original no roteador.
2. Inspecionar o manifesto, a configuração da imagem, as camadas e a arquitetura `linux/arm/v5`.
3. Confirmar que o entrypoint contém o executável `/payment-service`.
4. Verificar checksum e comparar com o artefato publicado pelo projeto, se existir.
5. Só então escolher a importação local com `file=` ou o pull remoto com uma tag imutável publicada. Não misturar os dois fluxos.

O template `18-create-local-container-template.rsc` é um fluxo remoto GHCR, não uma importação offline do TAR local. Não executar esse template para tentar importar o TAR. O Container existente deve ser preservado até a inspeção e um plano de migração/rollback.

## Portal HotSpot e diretório

O perfil HotSpot deve apontar para a pasta que contém a versão atual e completa dos arquivos HTML/CSS/JS. O template 17 usa `usb1-part1/ernestonet/portal`; antes de aplicá-lo, conferir se essa pasta contém todos os arquivos da versão que será instalada e se os caminhos relativos dos scripts/CSS estão corretos. Não copiar por cima nem apagar as cópias antigas sem backup e comparação.

O arquivo `trial.html` agora aponta para `$(link-login)`, variável oficial do HotSpot. Essa variável só é substituída quando a página é servida pelo HotSpot; abrir o HTML diretamente no computador mostrará o texto literal.

## Estado físico após os últimos comandos informados

- `ether1` foi separada da bridge LAN; DHCP client da WAN foi criado, mas permanece desativado enquanto a WAN está desconectada.
- A regra de encaminhamento LAN para WAN foi adicionada.
- Serviços FTP, Telnet, HTTP, API, API-SSL e reverse-proxy foram desativados; WinBox, SSH e HTTPS REST foram preservados conforme o plano.
- Não há confirmação de lease WAN, DNS externo ou rota padrão enquanto o cabo WAN estiver desconectado. Isso é esperado no preparo offline.
- O Container continua parado; não iniciar até validar imagem, envlist, certificados, REST e armazenamento.
- O USB está identificado como ext4, mas desempenho, persistência após reboot e recuperação ainda não foram homologados.

## Próximas verificações físicas obrigatórias

- Validar o TAR e o checksum.
- Confirmar o nome DNS real e SAN do certificado público.
- Rotacionar qualquer chave/senha que tenha aparecido em logs ou saídas compartilhadas.
- Criar a senha REST e informar o telefone da conta owner localmente.
- Confirmar a CA REST e o teste TLS a partir do Container.
- Conferir a pasta portal ativa e o perfil HotSpot.
- Homologar armazenamento, backup/restauração, reinicialização e pagamentos antes de produção.

Nenhuma dessas verificações deve ser marcada como aprovada apenas por CI ou pela existência de arquivos.
