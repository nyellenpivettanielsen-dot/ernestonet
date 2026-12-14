# Instalar o ErnestoNet

> **BLOQUEIO ATUAL:** não há pacote/instalador autorizado para instalação no E50UG. A base PR #7 usa USB ext4 como runtime, enquanto o requisito do produto exige USB apenas para backup. A alternativa NAND da PR #11 continua experimental e sem homologação. Não execute os comandos ou templates deste repositório no MikroTik até a publicação de uma versão aprovada. A branch integration/ernestonet-consolidation é apenas para revisão e testes estáticos.

> **Atenção — versão candidata:** a Candidate 993 é uma pré-release de testes, não uma versão estável para produção. O instalador de um único comando ainda está em desenvolvimento e o E50UG físico ainda precisa passar pela homologação. Não aceite pagamentos reais com esta versão.

O ErnestoNet transforma um MikroTik compatível em um sistema de acesso Wi-Fi pago. O cliente conecta ao Wi-Fi, cria uma conta, paga pelo meio habilitado e recebe acesso após a confirmação do pagamento pelo servidor.

## Quero instalar

### 1. Verifique se seu MikroTik é compatível

A primeira versão está sendo preparada e homologada para:

- MikroTik hEX Refresh (E50UG);
- RouterOS 7.20.8;
- arquitetura ARM de 32 bits compatível com ARMv5;
- armazenamento USB externo ext4, com espaço e desempenho adequados;
- suporte a Container habilitado no equipamento.

**Não presuma que qualquer MikroTik é compatível.** Modelos sem suporte a Container, com arquitetura diferente ou sem armazenamento adequado precisam de uma versão específica.

### 2. Baixe a versão disponível

- [Abrir as Releases do ErnestoNet](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases)
- [Candidate 993 — pacote de testes](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/tag/candidate-993-6bc5b0d)

A Candidate 993 contém:
- `hotspot-pix-armv5.tar`: imagem do serviço para Container ARMv5;
- `SHA256SUMS.txt`: checksum para verificar integridade;
- `INSTALL-RELEASE.md`: notas da versão.

A pré-release não é um instalador completo de um comando. Não use em um roteador de produção.

### 3. Instalação simplificada — objetivo do projeto

A experiência que estamos preparando é:

1. Baixar um único pacote oficial.
2. Enviar o pacote ao MikroTik pelo WinBox.
3. Executar um único comando de instalação.
4. O instalador verificar modelo, RouterOS, arquitetura, armazenamento, rede e recursos existentes.
5. O instalador preparar o serviço, preservar configurações existentes e apresentar o endereço do painel.
6. O proprietário abrir o painel, criar sua conta principal e concluir a configuração guiada.

**Este fluxo ainda não está liberado.** Até a homologação do instalador, siga somente o procedimento técnico controlado em [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md), que é destinado a testes e exige conhecimento de RouterOS.

### 4. Configure o negócio pelo painel

Após a instalação homologada, o proprietário deverá configurar pelo painel:
- nome do serviço;
- preço e condições do plano;
- credenciais do provedor de pagamento;
- administradores e permissões;
- rede e acesso remoto, quando aplicável.

O painel atual já possui gerenciamento de clientes, sessões, pagamentos, credenciais de Mercado Pago e InfinitePay, preço do plano e administradores. A duração de 30 dias e o limite de três dispositivos ainda são regras fixas do projeto, não opções livremente editáveis no painel.

Consulte [docs/GUIA-PAINEL-ADMIN.md](docs/GUIA-PAINEL-ADMIN.md).

## Regras comerciais atuais do projeto

- Plano padrão: R$ 15,00 por 30 dias.
- Até três dispositivos persistentes por conta e três sessões simultâneas.
- Acesso temporário de 10 minutos para abrir o portal e concluir o pagamento.
- O acesso só é liberado após confirmação server-side do pagamento.
- Administradores promovidos pelo owner têm acesso gratuito e permissões limitadas.
- Alterações de preço afetam novas cobranças; pedidos já criados preservam o valor contratado.

## Ajuda e documentação

- [Painel administrativo](docs/GUIA-PAINEL-ADMIN.md)
- [Estado atual e bloqueios](docs/E50UG-CURRENT-STATE.md)
- [Implantação técnica E50UG](docs/DEPLOYMENT.md)
- [Testes de aceitação](docs/ACCEPTANCE-TESTS.md)
- [Backup e restauração](docs/USB-BACKUP-RESTORE.md)
- [Plano do instalador simplificado](docs/PLANO-INSTALADOR-SIMPLES.md)
- [Releases](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases)

## Segurança

- Nunca publique tokens, senhas, chaves privadas, exports completos do RouterOS ou dados pessoais de clientes.
- Não exponha o painel administrativo, API REST, WinBox ou SSH diretamente à internet.
- O gerenciamento remoto deve usar VPN (WireGuard) e HTTPS.
- Faça backup externo verificado antes de qualquer instalação ou atualização.
- Não substitua Container, rootfs ou diretórios de dados sem backup e plano de rollback.

## Estado de homologação

Build ARMv5 e pipeline CI foram executados com sucesso. Isso comprova a compilação e os testes automatizados, não a instalação real em todos os modelos MikroTik. A Candidate 993 ainda depende de homologação física de rede, certificados, HotSpot, pagamentos, reinicialização, persistência e restauração.
