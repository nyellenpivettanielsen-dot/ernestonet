# ErnestoNet — Hotspot de pagamentos para MikroTik hEX Refresh (E50UG)

Projeto de portal cativo e gestão de acesso para MikroTik E50UG / RouterOS 7. **Diretriz de arquitetura aprovada em 13/12/2026: executar todo o ErnestoNet diretamente no MikroTik, usando recursos nativos do RouterOS, sem Container, VPS, servidor de aplicação externo ou armazenamento USB para runtime.**

O GitHub serve apenas para versionamento, distribuição e backup do código; não é dependência de execução. Mercado Pago/InfinitePay, DNS/IP Cloud, NTP e emissão de certificados continuam sendo serviços externos de infraestrutura/integração, mas não hospedam a aplicação.

**Atenção: esta é a arquitetura-alvo da migração, não uma implementação concluída.** A versão existente na branch principal ainda usa backend Go em Container e armazenamento externo ext4. Não instalar essa versão esperando operação 100% nativa. A migração deve ser desenvolvida e homologada em branch separada.

## Requisitos funcionais a preservar

- Plano inicial de R$ 15,00 por 30 dias corridos; owner pode alterar o preço e pedidos já criados preservam o valor original.
- Até três dispositivos MAC registrados por conta e até três sessões simultâneas.
- Sem limite artificial de velocidade ou franquia de dados imposto pelo projeto.
- Cadastro com nome completo, telefone, e-mail e senha; cadastro não libera internet.
- Janela temporária de 10 minutos por MAC exclusivamente para concluir pagamento.
- Acesso pago somente após confirmação server-side do gateway, com validação de referência, identificador, moeda e valor.
- Mercado Pago Pix e InfinitePay, condicionados à prova de viabilidade segura no RouterOS.
- Painel cliente e painel administrativo.
- Owner pode promover/rebaixar administradores; admins promovidos têm acesso gratuito e permissões limitadas.
- Acesso remoto administrativo via WireGuard e firewall restritivo; não expor interfaces administrativas à WAN.

## Arquitetura-alvo

- Portal: arquivos estáticos servidos pelo Hotspot.
- Lógica e automação: scripts e recursos nativos do RouterOS.
- Autenticação e controle de sessões: Hotspot/RouterOS.
- Persistência: armazenamento interno, após dimensionamento e validação de consistência, capacidade e recuperação.
- Administração remota: WireGuard.
- Nenhum Container, runtime Linux, backend Go ativo ou volume USB de runtime.

RouterOS scripting tem limitações. A viabilidade de HTTPS/TLS, JSON, criptografia, persistência atômica, concorrência e painel administrativo precisa ser demonstrada antes de prometer paridade com a versão Go. Não usar criptografia própria nem armazenar senhas em texto puro.

## Estado

- [x] Requisito de arquitetura 100% nativa aprovado.
- [x] Branch separada de migração criada.
- [ ] Prova de conceito RouterOS 7.20.x para HTTPS, JSON e persistência.
- [ ] Modelo seguro de autenticação e armazenamento.
- [ ] Integração de pagamentos com confirmação independente.
- [ ] Painéis, papéis e administração remota.
- [ ] Testes de carga, reboot, recuperação e homologação física.

Consulte:
- [docs/ARCHITECTURE-DECISION.md](docs/ARCHITECTURE-DECISION.md)
- [docs/NATIVE-ROUTEROS-MIGRATION.md](docs/NATIVE-ROUTEROS-MIGRATION.md)
- [docs/IMPLEMENTATION-STATUS.md](docs/IMPLEMENTATION-STATUS.md)

**Não aceitar pagamentos reais nem instalar scripts de migração no roteador antes de todos os testes de aceitação.**
