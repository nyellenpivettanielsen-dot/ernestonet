# ErnestoNet

**Venda de acesso Wi-Fi via Pix em MikroTik compatível.** O ErnestoNet reúne portal cativo, cadastro de clientes, pagamentos, controle de acesso e painel administrativo. O serviço e os dados da operação ficam no próprio MikroTik; o GitHub distribui versões e atualizações.

> **Status atual — 13/12/2026:** o código e o pipeline de build ARMv5 foram executados com sucesso e a Candidate 993 foi publicada como pré-release. A instalação completa de um comando ainda está em desenvolvimento. O E50UG físico ainda não foi homologado para produção. **Não utilize esta versão para receber pagamentos reais.**

## Comece aqui

- **[Quero instalar o ErnestoNet](INSTALAR.md)** — página principal para proprietários de MikroTik.
- **[Guia do painel administrativo](docs/GUIA-PAINEL-ADMIN.md)** — clientes, pagamentos, gateways, preços e administradores.
- **[Releases e downloads](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases)** — pacotes, checksums e notas de versão.
- **[Plano do instalador simples](docs/PLANO-INSTALADOR-SIMPLES.md)** — experiência de instalação e administração que estamos construindo.

## Experiência desejada para o proprietário

O objetivo do projeto é que uma pessoa sem conhecimento de RouterOS consiga:

1. Baixar um pacote oficial compatível com seu MikroTik.
2. Enviar o pacote pelo WinBox.
3. Executar um comando de instalação.
4. Abrir um assistente no painel para configurar o negócio.
5. Administrar clientes, pagamentos e planos sem editar scripts.

**Atenção:** esse fluxo de instalação com um único comando ainda não está disponível. A Candidate 993 é uma imagem do serviço para testes; não é um instalador final. Até a homologação, a implantação exige a sequência técnica descrita em [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md).

## O que o código já contempla

- Portal cativo, cadastro e painel do cliente.
- Plano inicial de R$ 15,00 por 30 dias corridos.
- Até três dispositivos persistentes por conta e três sessões simultâneas.
- Janela temporária de 10 minutos para abrir o portal e concluir o pagamento.
- Mercado Pago Pix e InfinitePay Checkout Integrado.
- Confirmação de pagamento no servidor antes de liberar acesso.
- Painel administrativo com visão geral, clientes, sessões conectadas e histórico de pagamentos.
- Configuração de credenciais dos gateways e seleção do provedor pelo painel.
- Alteração do preço pelo owner; novas cobranças usam o novo preço e pedidos existentes preservam o valor contratado.
- Promoção/rebaixamento de administradores pelo owner. Administradores promovidos têm acesso gratuito e permissões limitadas.
- Estado e credenciais protegidos no armazenamento local do serviço.

### Limites atuais do painel

A duração de 30 dias e o limite de três dispositivos/sessões são regras fixas nesta versão, não campos editáveis. A configuração inicial guiada, a instalação automatizada de um comando e a atualização pelo painel com rollback ainda precisam ser implementadas.

## Compatibilidade em desenvolvimento

Alvo inicial de homologação:
- MikroTik hEX Refresh (E50UG);
- RouterOS 7.20.8;
- arquitetura ARMv5 compatível com o Container gerado;
- armazenamento externo ext4 adequado para runtime e dados.

Não presuma compatibilidade com qualquer modelo MikroTik. A matriz de modelos e versões suportadas será publicada após testes físicos. Equipamentos sem suporte a Container ou armazenamento apropriado precisarão de outra solução.

## Release candidata atual

[ErnestoNet Candidate 993 (6bc5b0d)](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/tag/candidate-993-6bc5b0d)

- [hotspot-pix-armv5.tar](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/candidate-993-6bc5b0d/hotspot-pix-armv5.tar) — 6.794.240 bytes.
- [SHA256SUMS.txt](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/candidate-993-6bc5b0d/SHA256SUMS.txt).
- [INSTALL-RELEASE.md](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/candidate-993-6bc5b0d/INSTALL-RELEASE.md).
- SHA-256: `d1715fcb994c81e8d942ca3c92aa250c3f6cc0a5e247b677e8a32cbeb964769c`.
- [CI run #993](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/actions/runs/49174158788) — testes, vet, verificações JS/RouterOS, cross-build ARMv5, TAR, checksum e publicação concluídos.

A Candidate 993 é pré-release e não deve ser tratada como versão estável. Builds da branch de integração publicam novas pré-releases após o workflow concluir com sucesso. A promoção para estável é separada e depende da homologação física.

## Como o projeto está organizado

| Caminho | Conteúdo |
|---|---|
| `local-service/` | Backend Go, APIs, pagamentos, autenticação e painel administrativo |
| `hotspot/` | Portal e recursos da experiência do cliente |
| `routeros/` | Scripts de diagnóstico, certificados, Container, HotSpot, rede e VPN |
| `docs/` | Implantação, segurança, testes, backup e estado operacional |
| `.github/workflows/` | Testes, cross-build e publicação de Releases |

## Documentação

- [Instalação para proprietários](INSTALAR.md)
- [Guia do painel administrativo](docs/GUIA-PAINEL-ADMIN.md)
- [Implantação técnica E50UG](docs/DEPLOYMENT.md)
- [Estado atual do E50UG](docs/E50UG-CURRENT-STATE.md)
- [Testes de aceitação](docs/ACCEPTANCE-TESTS.md)
- [Segurança do serviço local](docs/LOCAL-SERVICE-SECURITY.md)
- [Backup e restauração](docs/USB-BACKUP-RESTORE.md)
- [Releases e versionamento](docs/GITHUB-RELEASES.md)
- [Plano do instalador simples](docs/PLANO-INSTALADOR-SIMPLES.md)
- [Auditoria de branches](docs/BRANCH-AUDIT.md)

## Segurança

- Nunca commite tokens, senhas, chaves privadas, exports sensíveis ou dados de clientes.
- Não exponha o painel administrativo, API REST, WinBox ou SSH diretamente na WAN.
- Use HTTPS e WireGuard para gerenciamento remoto.
- Faça backup externo verificado antes de instalar ou atualizar.
- O instalador deverá detectar recursos existentes e parar diante de conflitos; nunca deve formatar o USB, resetar o roteador ou apagar dados automaticamente.

## Homologação antes da produção

CI verde comprova testes automatizados e geração do pacote, não o funcionamento em hardware real. Antes de aceitar clientes e pagamentos, ainda é necessário validar no E50UG: instalação, armazenamento USB, certificados, Container, rede, HotSpot, Android/iOS/Windows, cadastro, sessões, gateways, confirmação de pagamento, reinicialização, backup e restauração.

**Não aceite pagamentos reais até concluir e aprovar os testes de aceitação.**
