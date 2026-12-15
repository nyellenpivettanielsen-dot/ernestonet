# ErnestoNet

Portal cativo com cadastro, cobrança e controle de acesso para MikroTik hEX Refresh E50UG (RouterOS 7.x).

O objetivo do projeto é oferecer uma instalação assistida por **um único comando**, com configuração automática por etapas, checkpoints e retomada após reinicialização. O portal e o serviço local são projetados para executar no próprio MikroTik, sem VPS ou banco de dados externo.

> **Estado atual — importante:** há um lançador SFTP `.auto.rsc` que inicia o download e o preflight sem copiar comandos no Terminal. Ele **ainda não instala sozinho toda a rede, Hotspot, Container, certificados, VPN e pagamentos**. A instalação completa e retomável continua em desenvolvimento.

## Conta proprietária e administração

As instruções para configurar ou alterar manualmente a conta principal estão em [docs/OWNER-ACCOUNT-CONFIG.md](docs/OWNER-ACCOUNT-CONFIG.md). Senhas, tokens e chaves privadas devem ser definidos diretamente no MikroTik ou no formulário protegido; não os grave no repositório.

## Recursos do sistema

- Cadastro, login por telefone ou nome de usuário (mesma senha) e painel do cliente.
- Mercado Pago Pix e InfinitePay Checkout.
- Confirmação de pagamento no servidor; retorno do navegador ou webhook isolado não libera acesso.
- Plano padrão de R$ 15,00 por 30 dias, com preço editável pelo proprietário.
- Até três aparelhos por conta.
- Janela temporária de 10 minutos por MAC para concluir o pagamento.
- Painel administrativo, bloqueio/liberação e promoção de administradores com permissões limitadas.
- Acesso remoto administrativo planejado por WireGuard e HTTPS.
- Backup e restauração documentados.

## Instalação no MikroTik

### Equipamento e pré-requisitos

- MikroTik hEX Refresh **E50UG**.
- RouterOS **7.x**.
- Acesso local ao equipamento pelo WinBox.
- USB conectado e montado como `usb1-part1`, com pelo menos 10 MiB livres **somente para baixar os arquivos de bootstrap**. Isso não aprova o dispositivo para `root-dir`/runtime do Container: o template de runtime exige no mínimo 1 GiB livre, ext4, backup independente e homologação de desempenho/persistência.
- Internet funcionando pela WAN.
- Data/hora corretas, DNS funcionando e certificados públicos confiáveis instalados no RouterOS.

Não execute em outro modelo ou versão sem adaptar e validar o instalador.

### Etapa 1A — executar pelo Terminal (um único bloco)

Este é o método indicado se você prefere usar o Terminal do WinBox:

1. Conecte o computador ao MikroTik pela rede local e abra o **WinBox**.
2. Entre em **New Terminal**.
3. Para baixar o bootstrap, confirme internet, DNS, relógio correto e USB montado como `usb1-part1`. A configuração de rede poderá ser preparada offline em uma etapa posterior; o download inicial do GitHub não é offline.
4. Copie o bloco abaixo inteiro, cole uma única vez no Terminal e pressione **Enter**:

```routeros
/tool fetch url="https://raw.githubusercontent.com/nyellenpivettanielsen-dot/ernestonet/main/routeros/BOOTSTRAP-ONLINE.rsc" dst-path="BOOTSTRAP-ERNESTONET.rsc" check-certificate=yes; /import file-name="BOOTSTRAP-ERNESTONET.rsc"
```

5. Aguarde o download e a execução terminarem. Não feche o WinBox durante o processo.
6. Confira as mensagens no Terminal e abra **Files** para localizar `usb1-part1/ernestonet-installer-01d891f/INSTALL-STATE.txt`.

**O que esperar:** este comando baixa os arquivos e executa somente o diagnóstico/preflight. Ele não instala toda a rede, Hotspot, Container, certificados, VPN ou pagamentos. Se o download falhar, não tente importar um arquivo incompleto; corrija primeiro internet, DNS, relógio/NTP ou certificados confiáveis. Mantenha `check-certificate=yes`.

### Etapa 1B — iniciar sem copiar comandos (SFTP)

Se preferir não usar o Terminal:

1. No WinBox, abra **IP > Services** e confirme que SSH está habilitado e restrito à LAN.
2. No computador, abra WinSCP e conecte por **SFTP**, porta 22, usando o IP LAN e suas credenciais do MikroTik.
3. Envie o arquivo [ERNESTONET-INSTALADOR.auto.rsc](routeros/ERNESTONET-INSTALADOR.auto.rsc) para a raiz de arquivos do MikroTik, mantendo o nome exato.
4. O RouterOS executará o arquivo automaticamente após o upload. Confira ERNESTONET-INSTALADOR.auto.log em **Files**.

O lançador automático baixa o bootstrap por HTTPS com validação de certificado. O bootstrap verifica o modelo, a versão, o USB e o espaço livre; depois baixa os arquivos de instalação e do portal para:

```text
usb1-part1/ernestonet-installer-01d891f/
```

### O que essa etapa faz automaticamente

- Confere se o equipamento é E50UG e se está usando RouterOS 7.x.
- Confere se o volume USB está montado e possui espaço mínimo.
- Baixa por HTTPS validado os scripts RouterOS e os arquivos estáticos do portal, incluindo `alogin.html`, `api.json` e o orquestrador.
- Importa o orquestrador automaticamente para executar o preflight sem alterar a rede ou os serviços.
- Salva `INSTALL-STATE.txt` com o resultado e as contagens de configuração.
- Organiza os arquivos em uma pasta de preparação própria.
- Protege arquivos fora dessa pasta e interrompe se encontrar uma pasta preexistente sem o marcador de propriedade do instalador.

### O que ainda NÃO é automático nesta versão

O bootstrap atual prepara os arquivos e executa o preflight/checkpoint. Ele **não aplica** as configurações abaixo:

- WAN DHCP em `ether1`, bridge LAN em `ether2`–`ether5`, DHCP, DNS, NAT e firewall.
- Device Mode e confirmação física exigida pelo RouterOS.
- Validação e preparação do armazenamento ext4 para o Container.
- Certificados, usuário REST e comunicação TLS entre RouterOS e serviço local.
- Pull e inicialização da imagem Container ARMv5.
- Instalação e ativação do Hotspot, portal, Walled Garden e teste de 10 minutos.
- WireGuard e acesso remoto administrativo.
- Cadastro/configuração das credenciais dos provedores de pagamento e testes de confirmação.

Essas etapas precisam ser integradas em um **instalador orquestrado e retomável**. Não importe todos os arquivos `.rsc` em lote: existem dependências, pré-condições e riscos de perda de acesso. O módulo de rede `routeros/modules/01-rede-base-limpa.rsc` exige uma configuração realmente limpa e ainda não é o instalador completo.

### Configuração de rede planejada

| Função | Configuração |
|---|---|
| WAN | `ether1`, cliente DHCP |
| LAN | `ether2` a `ether5`, bridge `bridge` |
| Gateway LAN | `192.168.88.1/24` |
| DHCP LAN | `192.168.88.10-192.168.88.254` |
| Access Point externo | Modo bridge, DHCP próprio desligado, conectado a uma porta LAN |

A configuração de rede só deve ser aplicada depois de verificar a configuração existente e confirmar que o endereço recebido na WAN não conflita com a sub-rede LAN.

### Etapa futura — instalação completa

A experiência final pretendida é manter **o mesmo comando de entrada**. Depois que o orquestrador estiver concluído e homologado, ele deverá executar automaticamente as etapas seguras, verificar cada resultado, registrar o checkpoint e retomar após reboot. Deve pausar apenas quando houver uma ação que dependa da pessoa, como confirmação física do Device Mode, decisão sobre reset/armazenamento ou fornecimento de credenciais privadas.

**Não faça reset agora apenas para testar o bootstrap.** Ele não reconstrói a configuração de rede e não conclui a instalação.

## Armazenamento e Container

- Arquitetura alvo: `linux/arm/v5` (EN7562CT).
- O pacote Container precisa ser compatível com a versão instalada do RouterOS.
- A NAND interna não deve ser presumida adequada para rootfs, temporários ou dados.
- O perfil de armazenamento externo para runtime exige ext4, espaço, desempenho, estabilidade, persistência após reboot e restauração a partir de cópia independente.
- O USB observado anteriormente como FAT32 pode servir para staging de arquivos, mas **não está aprovado como armazenamento de runtime do Container**.
- O instalador nunca deve formatar, particionar ou apagar mídia automaticamente.

## Pagamentos e segurança

- Não coloque tokens, senhas, chaves privadas, CPF ou dados reais no Git, no README ou em mensagens.
- Credenciais de Mercado Pago e InfinitePay devem ser configuradas localmente em área protegida.
- Não exponha REST, WinBox ou SSH na WAN. Administração remota deve ocorrer por VPN e HTTPS.
- Preserve juntos `state.json` e `state.json.key`; ambos são necessários para recuperar os dados cifrados.
- Não aceite pagamentos reais antes da homologação física e dos testes de aceitação.

## Desenvolvimento e testes

No diretório `local-service`:

```sh
go test -race -count=1 ./...
go vet ./...
CGO_ENABLED=0 GOOS=linux GOARCH=arm GOARM=5 go build -trimpath -o /tmp/ernestonet .
```

Os workflows também verificam os scripts, compilam para ARMv5 e preparam o arquivo Docker de distribuição. CI verde não comprova funcionamento no E50UG físico.

## Documentação

- [Guia de instalação com um comando](docs/ONE-COMMAND-INSTALL.md)
- [Instalação controlada](docs/DEPLOYMENT.md)
- [Estado de implementação](docs/IMPLEMENTATION-STATUS.md)
- [Matriz de requisitos](docs/REQUIREMENTS-MATRIX.md)
- [Testes de aceitação física](docs/ACCEPTANCE-TESTS.md)
- [Homologação local](docs/LOCAL-HOMOLOGATION.md)
- [Segurança do serviço](docs/LOCAL-SERVICE-SECURITY.md)
- [Backup e restauração](docs/USB-BACKUP-RESTORE.md)
- [Avaliação do armazenamento](docs/USB-RUNTIME-AND-BACKUP-PLAN.md)
- [Correções do diagnóstico físico e pendências locais](docs/KNOWN-ISSUES-AND-LOCAL-REPAIR.md)

## Situação de produção

**Ainda não homologado no E50UG físico e ainda não é uma instalação completa de um comando.** Antes de produção, é obrigatório aprovar WAN/ISP, Device Mode, armazenamento, certificados, Hotspot em Android/iOS/Windows, persistência após reboot/queda de energia, VPN, pagamentos e restauração. Consulte [Testes de aceitação](docs/ACCEPTANCE-TESTS.md).
