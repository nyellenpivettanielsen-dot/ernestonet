# Atualizações do ErnestoNet pelo GitHub

## Modelo de distribuição

As versões de produção são publicadas por tags Git anotadas no formato `vMAJOR.MINOR.PATCH`, por exemplo `v1.0.0`. O workflow `.github/workflows/release-container.yml` executa testes Go, `go vet`, cross-build ARMv5 e publica a imagem OCI versionada no GitHub Container Registry (GHCR). A tag `stable` não é atualizada automaticamente: ela só é promovida pelo workflow manual `.github/workflows/promote-stable.yml`, depois da homologação física.

Imagem versionada usada na instalação inicial (ajuste para a primeira Release publicada):

`ghcr.io/nyellenpivettanielsen-dot/ernestonet:v0.1.0`

Cada versão também recebe uma tag imutável, por exemplo:

`ghcr.io/nyellenpivettanielsen-dot/ernestonet:v1.0.0`

O workflow gera o manifesto `ernestonet-release.json` na GitHub Release com versão, plataforma, commit e digest da imagem.

## Preparação única do GitHub

Depois da primeira publicação, abra a página Packages do repositório/conta e configure o pacote `ernestonet` como **Public**. Isso permite que o RouterOS baixe a imagem sem armazenar credenciais do GitHub no roteador. Não coloque tokens de GitHub no RouterOS.

A publicação versionada só ocorre quando uma tag `v*` é enviada. Commits em branches de desenvolvimento não alteram a tag `stable`. Instale inicialmente usando uma tag versionada candidata. Após testar a versão no E50UG, execute manualmente a ação **promote-ernestonet-stable**, informando a versão aprovada. Isso impede que um build experimental seja promovido automaticamente.

## Instalação inicial

O Container deve ser criado com `remote-image` apontando para uma tag versionada já publicada, não com um TAR experimental. Antes da primeira instalação, ajuste a variável `image` no template `routeros/18-create-local-container-template.rsc` para a tag realmente publicada. Depois da homologação, promova a versão testada para `stable` pelo workflow manual. O template configura o registry e cria o Container com:

- imagem remota versionada `ghcr.io/nyellenpivettanielsen-dot/ernestonet:v0.1.0` (ajuste para a versão candidata realmente publicada);
- interface VETH e diretório root próprios;
- mounts de dados e certificados separados;
- envlist persistente com as configurações e segredos locais.

O primeiro pull precisa de espaço temporário e livre suficiente na NAND. O hEX Refresh informado tem cerca de 104,4 MB livres; isso não comprova que a extração cabe. Faça a checagem de espaço e interrompa se a margem for insuficiente. O fabricante recomenda armazenamento externo para Containers; o uso da NAND é uma exceção específica deste projeto.

## Atualização no MikroTik

Depois que a imagem estiver instalada a partir do GHCR, a atualização normal não exige reenviar arquivos pelo WinBox:

1. Publique uma nova tag, por exemplo `v1.0.1`, depois de validar CI e testes.
2. Confirme que a Release foi criada e que o pacote GHCR contém a tag versionada. Depois de homologar fisicamente essa versão, execute o workflow manual `promote-ernestonet-stable` para promover a imagem à tag `stable`.
3. No MikroTik, baixe `routeros/22-update-container-template.rsc` da branch/release aprovada e importe o arquivo pelo Terminal. A execução é manual e controlada; ainda não há botão de atualização no painel.
4. Aguarde o pull/extract terminar e confirme que o Container voltou a `running`.
5. Teste `https://SEU-HOSTNAME:8443/healthz`, login do painel, cadastro e operações sem pagamento real.

O comando RouterOS `/container update` atualiza a imagem remota configurada no Container. O template não altera os mounts, o envlist, o diretório de dados nem as configurações do Hotspot.

## Rollback

As tags versionadas devem ser tratadas como imutáveis e não sobrescritas. Para voltar, edite localmente a variável `expectedImage` em `routeros/22-update-container-template.rsc` para a tag anterior, por exemplo `ghcr.io/nyellenpivettanielsen-dot/ernestonet:v1.0.0`, execute o script e valide o serviço.

O rollback da imagem não reverte migrações de dados. Por isso, toda mudança futura de schema deve ser retrocompatível e migrar o estado de forma atômica, mantendo cópia de segurança antes de alterar o formato.

## Proteção de dados e limites

- `/var/lib/hotspot/state.json` fica no mount persistente `HOTSPOT_PIX_DATA`; a imagem nova não deve sobrescrevê-lo.
- Certificados e chaves ficam no mount `HOTSPOT_PIX_CERTS`.
- Senhas, chaves PIX e tokens são configuração local cifrada; não são publicados no GHCR.
- O pendrive continua reservado a backups e recuperação; não é usado como volume de runtime.
- O RouterOS e o pacote Container não são atualizados por este mecanismo. Ele atualiza somente a aplicação ErnestoNet.
- A atualização interrompe temporariamente o serviço. Não atualize durante pagamentos em andamento.
- A tag `stable` só deve avançar após testes. A publicação da imagem não equivale à homologação física.

## Estado de homologação

O workflow automatiza build e publicação; o administrador inicia a atualização executando o template no RouterOS. Não há ainda verificação periódica automática nem botão de atualização no painel. A atualização pelo MikroTik depende de primeiro instalar o Container a partir do GHCR e validar no E50UG/RouterOS 7.20.8. Não aceitar pagamentos reais até completar os testes físicos, inclusive reboot, persistência dos dados, recuperação e confirmação server-side dos provedores.
