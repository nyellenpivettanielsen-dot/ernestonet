# ErnestoNet — assistente de configuração do provedor

## Objetivo do produto

O instalador deve configurar um provedor de internet pequeno de ponta a ponta, com um assistente guiado. O operador não deve precisar editar scripts RouterOS nem conhecer comandos. O fluxo coleta as escolhas, valida conflitos, apresenta um plano compreensível e só aplica depois da confirmação.

O assistente deve funcionar em duas etapas:
1. **Planejamento sem alterações:** coleta dados, faz inventário do MikroTik, valida e apresenta o plano.
2. **Aplicação assistida:** cria backup, pede confirmação por etapa crítica, aplica módulos e executa testes. Deve permitir parar e retomar com segurança.

## Dados que o operador pode configurar

### Identidade e marca
- Nome comercial do provedor (ex.: ErnestoNet).
- Nome da rede Wi-Fi/SSID e instruções para configurar o ponto de acesso externo em modo bridge.
- Nome do portal cativo, logotipo, cores, textos, contato e política de uso.
- Fuso horário, idioma, moeda e dados de suporte.

**Nota:** em uma arquitetura com MikroTik como gateway e AP externo em bridge, o SSID normalmente é configurado no ponto de acesso, não no RouterOS. O assistente deve identificar o AP/modelo e orientar ou integrar com ele somente se houver API suportada. Não prometer alterar o SSID de qualquer roteador/AP automaticamente.

### Rede e acesso
- Interface WAN e método de conexão (DHCP, PPPoE ou estático), com campos necessários conforme a escolha.
- Interface(s) LAN, bridge existente ou nova, sub-rede, DHCP, DNS e gateway.
- VLAN, faixa de endereços e isolamento entre clientes, administração e serviços.
- Identificação de APs e portas.
- Detecção de conflitos com a rede atual e opção de preservar ou ajustar, sempre com prévia.

Não substituir a topologia automaticamente. Se o equipamento já estiver configurado, o assistente deve oferecer reutilizar, ajustar ou preservar e explicar os impactos.

### Produto comercial
- Nome do plano, preço, moeda e duração (padrão inicial R$ 15,00 por 30 dias).
- Política de renovação, expiração, bloqueio e tolerância.
- Limite de dispositivos por conta (padrão 3).
- Velocidade por plano (padrão sem limitação, se suportado e explicitamente escolhido).
- Acesso temporário para concluir pagamento (padrão 10 minutos), com proteção contra abuso.
- Regras de teste grátis e elegibilidade.

### Contas e autenticação
- Nome de usuário do proprietário inicial: valor sugerido `ernestogm`, editável no assistente.
- Senha do proprietário: deve ser definida no primeiro provisionamento por canal seguro; nunca fixar senha universal, reutilizar a mesma senha em todos os serviços ou gravá-la no repositório.
- Criar credenciais distintas para painel, RouterOS REST, banco/serviço, VPN e integrações, sempre que cada componente exigir autenticação.
- Gerar segredos aleatórios fortes para serviços internos e chaves WireGuard. Mostrar uma vez quando apropriado e permitir rotação.
- Permitir contas de administrador com papéis e permissões mínimos.
- Exigir MFA quando suportado e oferecer recuperação segura.
- Não usar a senha do painel como senha do MikroTik, do Wi-Fi, do banco, do gateway ou do WireGuard.

O assistente pode oferecer um gerenciador de credenciais integrado, cifrado em repouso, com chaves fora do código-fonte e sem exibir segredos em logs. Nunca colocar senhas reais em exemplos, scripts versionados, issues, PRs, documentação pública ou arquivos de configuração compartilhados.

### Pagamentos
- Escolher Mercado Pago, InfinitePay ou ambos, conforme disponibilidade.
- Inserir credenciais no formulário protegido; validar no servidor.
- Usar sandbox quando oferecido; InfinitePay Checkout pode exigir transação real controlada, após autorização.
- Configurar URLs de retorno/webhook e testar conectividade.
- Definir preço, descrição, política de reembolso e contato de suporte.
- Nunca permitir que o browser declare um pagamento aprovado. A liberação depende de confirmação server-side.

### Segurança e administração
- HTTPS/certificados, domínio ou IP Cloud, renovação e alertas.
- WireGuard para acesso remoto, peers individuais, revogação e sub-redes permitidas.
- Permitir serviços administrativos somente na LAN e/ou VPN.
- Não expor WinBox, SSH, API, REST ou painel administrativo diretamente na WAN.
- Backup, destino, retenção e teste de restauração.
- Logs e auditoria com minimização de dados pessoais.

## Fluxo recomendado do assistente

1. Boas-vindas e seleção do perfil: novo provedor ou adaptar rede existente.
2. Identificação do MikroTik e diagnóstico somente leitura.
3. Nome/identidade do provedor e portal.
4. Topologia de internet: WAN, LAN, AP/SSID, DHCP, DNS e VLAN.
5. Planos, preços, tempo grátis e limite de aparelhos.
6. Contas, usuário proprietário e administradores.
7. Provedores de pagamento e credenciais seguras.
8. Certificados, domínio e acesso remoto VPN.
9. Backup e confirmação de restauração disponível.
10. Resumo em linguagem simples, incluindo o que será criado, reutilizado, ajustado e preservado.
11. Confirmação explícita do operador.
12. Aplicação faseada com progresso, testes e possibilidade de parar.
13. Relatório final, credenciais entregues com segurança e instruções de suporte.

## Regras de segurança para credenciais

- Não adotar `2512pcxm` nem qualquer outra senha universal como padrão do produto.
- Não replicar uma senha entre todos os logins. Uma senha comprometida não pode abrir todos os componentes.
- Não inserir credenciais reais em GitHub. A senha mencionada em conversa não será copiada para código, documentação ou scripts.
- Se essa senha já estiver em uso em algum sistema, trocá-la após a implantação por uma senha exclusiva.
- O nome de usuário `ernestogm` pode ser um valor inicial sugerido para o proprietário, mas deve ser editável e só ser provisionado após confirmação do operador.
- O primeiro acesso deve exigir definição de senha exclusiva e, idealmente, MFA.
- Tokens e chaves de pagamento devem ser inseridos em campos secretos, cifrados em repouso e mascarados após salvar.
- Segredos de serviço devem ser gerados automaticamente, com rotação e revogação; não pedir ao operador para inventar senhas técnicas.

## Critérios de aceite do configurador

- [ ] Um operador consegue completar o fluxo sem editar scripts ou terminal.
- [ ] Cada campo tem explicação simples, validação e valor padrão editável.
- [ ] É possível salvar rascunho e retomar sem perder respostas.
- [ ] A configuração pode ser exportada sem segredos para revisão.
- [ ] O plano de mudanças detecta conflito com a rede existente.
- [ ] Nenhuma alteração é aplicada antes do resumo e aprovação.
- [ ] Backup é criado e verificado antes das alterações.
- [ ] Falha de uma etapa não deixa o sistema em estado silencioso/inconsistente.
- [ ] Credenciais são únicas por serviço e nunca aparecem em logs/repositório.
- [ ] SSID é configurado no AP compatível ou explicado como etapa manual, não falsamente no MikroTik.
- [ ] Pagamentos, HotSpot, VPN e reboot passam pelos testes de aceitação físicos.

## Estado

Este documento é a especificação do produto/UX. Não significa que o configurador visual, a integração com todos os modelos de AP, a automação completa ou a homologação física já estejam implementados.
