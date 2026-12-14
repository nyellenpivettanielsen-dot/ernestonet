# Atualizações do ErnestoNet pelo GitHub

## Estado real da publicação

**Ainda não existe imagem versionada do ErnestoNet publicada no GHCR.** O workflow de publicação está preparado, mas só executa quando uma tag Git no formato `vMAJOR.MINOR.PATCH` é enviada. Não use a release antiga `ErnestoNetARMv5` como pacote de instalação do RouterOS: ela contém um TAR experimental e não representa imagem GHCR versionada nem homologação no E50UG.

A branch integrada atual contém o código e os templates, e o CI de código passou. Isso não equivale à publicação da imagem nem ao teste físico.

## Publicação versionada

O workflow `.github/workflows/release-container.yml`:
1. valida a tag semver;
2. executa testes Go, `go vet` e cross-build ARMv5;
3. constrói a imagem `linux/arm/v5`;
4. publica `ghcr.io/nyellenpivettanielsen-dot/ernestonet:<versão>`;
5. cria uma GitHub Release com manifesto, digest, plataforma e commit.

A primeira versão deve ser tratada como candidata de homologação, não como produção. Antes de publicar, confirmar que o HEAD da branch de integração está aprovado e que os testes automatizados passaram. Depois da publicação, configurar o pacote GHCR como **Public** para permitir pull pelo RouterOS sem armazenar token GitHub no roteador.

## Arquitetura de armazenamento para instalação

O template `routeros/18-create-local-container-template.rsc` usa `remote-image` e exige:
- armazenamento externo ext4 aprovado para `root-dir`, `tmpdir`, dados e certificados;
- pelo menos 1 GiB livre no volume;
- backup externo verificado;
- tag versionada real publicada no GHCR;
- preenchimento local de variáveis e segredos.

A NAND do E50UG tinha aproximadamente 104 MiB livres, sem margem segura. O Kingston atual está em EXT4 e USB 2.0, com aproximadamente 3,77 GB livres; filesystem e espaço atendem aos pré-requisitos iniciais, mas a unidade não está aprovada para runtime por falta de medições de desempenho/IOPS, estabilidade, persistência e restauração independente. Não formatar nem apagar. Para produção, preferir SSD externo adequado, ext4 e desempenho medido. Uma unidade usada para runtime e backup continua sendo ponto único de falha; manter segunda cópia em outro dispositivo físico.

## Instalação e atualização

1. Publicar a imagem versionada após revisão do código e CI.
2. Configurar GHCR como Public.
3. Validar armazenamento, espaço, certificados, VETH/REST e device-mode no E50UG.
4. Ajustar localmente o template 18 para a tag publicada e segredos locais.
5. Criar o Container pelo RouterOS usando a imagem remota; não importar o TAR experimental antigo.
6. Homologar portal, persistência, pagamentos de teste, reinicialização e restauração antes de produção.
7. Para atualizações futuras, publicar nova tag versionada e executar manualmente `routeros/22-update-container-template.rsc` depois de backup verificado.

O workflow `.github/workflows/promote-stable.yml` só promove uma versão já homologada para `stable`, por acionamento manual. Não promova antes dos testes físicos.

## Rollback

As tags versionadas devem ser tratadas como imutáveis. Para voltar, ajuste localmente `expectedImage` no template 22 para a tag anterior, execute a atualização e valide o serviço. Rollback de imagem não reverte migrações de dados; mudanças de schema devem ser retrocompatíveis e manter backup antes de alterar o estado.

## Dados e segredos

- `state.json` e certificados ficam nos mounts persistentes do volume externo aprovado.
- Credenciais de gateway são configuradas no painel /admin e cifradas no estado local.
- Não colocar tokens, senhas, chaves privadas, `DATA_ENCRYPTION_KEY` ou dados de clientes no GitHub.
- Atualização interrompe temporariamente o serviço; não atualizar durante pagamentos em andamento.
- RouterOS e pacote Container não são atualizados por esse mecanismo.

## Critério de produção

A publicação da imagem não equivale à homologação. Não aceitar pagamentos reais antes de validar instalação física, filesystem/desempenho, HTTPS, WAN/LAN, Hotspot, limite de dispositivos, gateways, reboot, backup independente e restauração no E50UG.
