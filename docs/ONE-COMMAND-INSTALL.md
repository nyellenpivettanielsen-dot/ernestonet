# Instalação com um único comando

## Objetivo

A pessoa não precisa baixar vários arquivos no computador nem enviá-los um por um pelo WinBox. O RouterOS busca o bootstrap por HTTPS e o bootstrap baixa os scripts RouterOS e os arquivos estáticos do portal diretamente para o USB e inicia o preflight seguro ao final.

## Antes de executar

- MikroTik hEX Refresh **E50UG** com RouterOS 7.x.
- Acesso local ao terminal pelo WinBox.
- USB conectado e montado como `usb1-part1`, com pelo menos 10 MiB livres.
- Internet funcionando e relógio do MikroTik correto.
- Certificados públicos confiáveis disponíveis no RouterOS.

O comando exige validação TLS (`check-certificate=yes`). **Não troque por `no` para contornar erro de certificado.** Se falhar, corrija primeiro relógio/NTP, DNS ou trust store.

## Comando único

Cole esta linha inteira no Terminal do WinBox:

```routeros
/tool fetch url="https://raw.githubusercontent.com/nyellenpivettanielsen-dot/ernestonet/main/routeros/BOOTSTRAP-ONLINE.rsc" dst-path="BOOTSTRAP-ERNESTONET.rsc" check-certificate=yes; /import file-name="BOOTSTRAP-ERNESTONET.rsc"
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

O bootstrap está em `routeros/BOOTSTRAP-ONLINE.rsc`. Os arquivos de suporte são buscados do commit fixo `6915ed16cfd7f67f77cefdba606027fbb21e6aab`, evitando que uma alteração posterior na branch `main` mude silenciosamente o conteúdo de um download já iniciado.

Consulte também [Estado de implementação](IMPLEMENTATION-STATUS.md) e [Testes de aceitação](ACCEPTANCE-TESTS.md). CI verde não substitui teste físico no E50UG.
