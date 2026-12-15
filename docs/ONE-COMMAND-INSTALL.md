# Guia de instalação do ErnestoNet no MikroTik

## Método 1 — Terminal do WinBox (um único bloco)

Este método baixa o bootstrap oficial por HTTPS e inicia o preflight. Ele não exige WinSCP nem upload manual de arquivos.

1. Conecte-se ao MikroTik pela rede local e abra o WinBox.
2. Abra **New Terminal**.
3. Antes de executar, confirme que:
   - o equipamento é o hEX Refresh E50UG com RouterOS 7.x;
   - o USB está conectado e montado como `usb1-part1`, com pelo menos 10 MiB livres;
   - a internet e o DNS funcionam;
   - a data/hora do roteador estão corretas e os certificados confiáveis estão disponíveis.
4. Copie o bloco inteiro abaixo, cole uma vez no Terminal e pressione Enter:

```routeros
:do { /tool fetch url="https://raw.githubusercontent.com/nyellenpivettanielsen-dot/ernestonet/main/routeros/BOOTSTRAP-ONLINE.rsc" dst-path="BOOTSTRAP-ERNESTONET.rsc" check-certificate=yes } on-error={ :error "Falha ao baixar bootstrap com TLS validado; nao importe arquivo antigo." }; :if ([:len [/file find where name="BOOTSTRAP-ERNESTONET.rsc"]] = 0) do={ :error "Bootstrap ausente; nenhuma importacao executada." }; /import file-name="BOOTSTRAP-ERNESTONET.rsc"
```

5. Aguarde o processo terminar. Leia as mensagens apresentadas no Terminal.
6. No WinBox, abra **Files** e confira `usb1-part1/ernestonet-installer-01d891f/INSTALL-STATE.txt`.

**Atenção:** o comando executa somente download, preparação dos arquivos e diagnóstico/preflight. Não aplica a configuração de rede, firewall, Hotspot, Container, certificados, usuários ou VPN. Não é ainda a instalação completa. Se o download falhar, não importe um arquivo incompleto. Corrija internet, DNS, relógio/NTP ou certificados confiáveis; nunca desative `check-certificate=yes`.

## Método 2 — Auto Import por SFTP (sem usar Terminal)

O RouterOS possui Auto Import: um arquivo com extensão `.auto.rsc`, enviado por FTP ou SFTP, é executado automaticamente após o upload. Para evitar FTP, use SFTP (SSH) pela rede local.

1. Confirme no WinBox, em **IP > Services**, que **SSH** está habilitado. Restrinja o acesso à sua rede local; não exponha SSH na WAN.
2. No computador, abra WinSCP e crie uma conexão com protocolo **SFTP**, endereço IP LAN do MikroTik, porta **22**, usuário e senha do roteador.
3. Abra a pasta raiz de arquivos do MikroTik.
4. Envie o arquivo [ERNESTONET-INSTALADOR.auto.rsc](../routeros/ERNESTONET-INSTALADOR.auto.rsc) sem mudar o nome. O nome no roteador deve ser exatamente `ERNESTONET-INSTALADOR.auto.rsc`.
5. O RouterOS executa o arquivo automaticamente. Confira `ERNESTONET-INSTALADOR.auto.log` na lista Files para ver o resultado.
6. Se o download/preflight terminar, consulte `usb1-part1/ernestonet-installer-01d891f/INSTALL-STATE.txt`.

**Importante:** enviar o arquivo pelo WinBox Files ou baixá-lo com `/tool fetch` não dispara Auto Import. O gatilho automático documentado é o upload por FTP/SFTP. Não habilite FTP para contornar isso; use SFTP na LAN.

## O que esta versão executa

O arquivo automático verifica modelo E50UG e RouterOS 7.x, baixa o bootstrap oficial por HTTPS com validação de certificado, prepara os arquivos no USB e executa o preflight/checkpoint. Não aplica configuração de rede, firewall, Hotspot, Container, certificados, usuários ou VPN.

## Antes de executar

- MikroTik hEX Refresh **E50UG** com RouterOS 7.x.
- Acesso ao MikroTik pela rede local e serviço SSH/SFTP habilitado.
- USB conectado e montado como `usb1-part1`, com pelo menos 10 MiB livres.
- Internet funcionando e relógio do MikroTik correto.
- Certificados públicos confiáveis disponíveis no RouterOS.

O comando exige validação TLS (`check-certificate=yes`). **Não troque por `no` para contornar erro de certificado.** Se falhar, corrija primeiro relógio/NTP, DNS ou trust store.

## Comando único

Cole esta linha inteira no Terminal do WinBox:

```routeros
:do { /tool fetch url="https://raw.githubusercontent.com/nyellenpivettanielsen-dot/ernestonet/main/routeros/BOOTSTRAP-ONLINE.rsc" dst-path="BOOTSTRAP-ERNESTONET.rsc" check-certificate=yes } on-error={ :error "Falha ao baixar bootstrap com TLS validado; nao importe arquivo antigo." }; :if ([:len [/file find where name="BOOTSTRAP-ERNESTONET.rsc"]] = 0) do={ :error "Bootstrap ausente; nenhuma importacao executada." }; /import file-name="BOOTSTRAP-ERNESTONET.rsc"
```

## O que acontece

1. Baixa o bootstrap por HTTPS com validação de certificado.
2. Confere modelo E50UG, RouterOS 7.x, USB montado e espaço livre.
3. Baixa 37 arquivos RouterOS e do portal, incluindo `alogin.html` e `api.json` para descoberta captive portal, de um commit fixo do repositório.
4. Organiza os arquivos em `usb1-part1/ernestonet-installer-01d891f/`.
5. Importa automaticamente `routeros/INSTALAR-ERNESTONET.rsc`, que executa o preflight, classifica a configuração e grava `INSTALL-STATE.txt` na pasta de staging.

A pasta contém os scripts e arquivos estáticos necessários para as próximas fases. O computador não precisa fazer upload individual pelo WinBox.

## Limites importantes

**Este comando prepara os arquivos e executa somente o preflight/checkpoint; ainda não aplica a configuração completa.** O orquestrador verifica o alvo, classifica se a rede parece limpa ou já configurada e grava `INSTALL-STATE.txt`. Ele não altera WAN/LAN, DHCP, firewall, Hotspot, Container, certificados, usuários ou Device Mode. Não particiona, formata nem apaga o USB; grava somente na pasta de staging identificada.

A instalação efetiva ainda precisa das fases de configuração e validação física. Algumas etapas exigem confirmação física no Device Mode, pacote Container compatível com a versão exata do RouterOS, certificados e dados do proprietário. Não é seguro importar todos os scripts em lote.

O serviço Container ARMv5 também não é baixado por este bootstrap: o RouterOS deverá puxar uma imagem versionada do GHCR depois que a publicação e a homologação forem aprovadas. Não existe ainda uma imagem de produção homologada para autorizar essa etapa.

## Se ocorrer erro

- **USB não montado:** confira `/disk print detail`; não formate o disco.
- **Pouco espaço:** libere espaço manualmente após conferir o conteúdo; o bootstrap não apaga arquivos.
- **Falha TLS/certificado:** confira `/system clock print`, NTP, DNS e certificados confiáveis. Não desative a validação TLS.
- **Download interrompido:** veja a pasta `ernestonet-installer-01d891f` no WinBox > Files e a mensagem de erro. Não execute módulos incompletos.
- **Modelo/RouterOS diferente:** pare; não tente forçar a instalação.

## Fonte e reprodutibilidade

O bootstrap está em `routeros/BOOTSTRAP-ONLINE.rsc`. Os arquivos de suporte são buscados do commit fixo `ff33b4eb2f2ca50165a93cb64b3656125ffd6efb`, evitando que uma alteração posterior na branch `main` mude silenciosamente o conteúdo de um download já iniciado.

Consulte também [Estado de implementação](IMPLEMENTATION-STATUS.md) e [Testes de aceitação](ACCEPTANCE-TESTS.md). CI verde não substitui teste físico no E50UG.
