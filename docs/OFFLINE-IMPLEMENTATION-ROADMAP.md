# Roteiro de implementação que pode avançar sem o MikroTik físico

**Objetivo:** reduzir ao máximo o trabalho que depende de acesso ao E50UG, sem declarar homologação que ainda não ocorreu.

## Regras de segurança

- Desenvolver em branch de integração e manter PR aberta; não mesclar sem revisão/autorização.
- Não executar alterações no MikroTik físico durante esta fase.
- Não incluir credenciais, tokens, chaves privadas ou dados pessoais em commits, logs ou artefatos.
- Testes simulados e CI não são equivalentes a testes RouterOS reais.
- Não formatar, mover, sobrescrever ou limpar armazenamento automaticamente.
- Toda operação futura de instalação deverá ter pré-condições, plano legível, backup verificado, checkpoint e caminho de recuperação.

## Pacotes de trabalho offline

### A. Contratos e inventário tipado
- Definir modelos tipados para identidade, RouterOS, arquitetura, pacotes, device-mode, discos, filesystem, espaço livre, Container, interfaces, endereços, rotas, DHCP, DNS, firewall, certificados, HotSpot e WireGuard.
- Separar claramente dado ausente, endpoint não suportado, permissão negada, timeout e valor efetivamente medido.
- Sanitizar relatórios por allow-list e nunca registrar headers de autenticação, segredos ou conteúdo arbitrário.
- Testar JSON válido, truncado, campos desconhecidos, listas grandes e respostas de erro.

### B. Avaliação de armazenamento

**Primeira implementação offline adicionada:** `installer/windows/StorageAssessment.cs` é um avaliador determinístico puro. Calcula o espaço livre exigido pelo pacote expandido, dados persistentes, orçamento de logs, temporários, staging de atualização e reserva do RouterOS. Avalia filesystem, teste de leitura/escrita, persistência, reboot, estabilidade e métricas mínimas configuráveis. Retorna PASS / FAIL / INCONCLUSIVE e só permite prosseguir em PASS. O harness `installer/windows.tests/` cobre capacidade insuficiente, evidência de reboot ausente, filesystem não suportado e métricas ausentes/abaixo do limite.

**Limite atual:** o avaliador ainda não recebe medições reais do RouterOS, não está ligado à GUI e não provisiona mídia. Os limites de desempenho são parâmetros do perfil; não há seleção por marca/fabricante.
- Definir requisitos de capacidade: pacote comprimido/descompactado, dados, logs, temporários, cópia A/B e margem de atualização.
- Definir critérios independentes para interno e externo: filesystem, espaço, leitura/escrita controlada, I/O, persistência, reboot, montagem no boot e recuperação.
- Tratar velocidade/IOPS como medições, não como atributo presumido da marca.
- Aceitar USB e SSD de diferentes fabricantes/modelos; Kingston não é dependência.
- Nunca usar apenas capacidade nominal para aprovar um perfil.
- Produzir resultado PASS / FAIL / INCONCLUSIVE com motivo, medição e versão do equipamento.
- Automático apenas recomenda perfil aprovado; nunca faz fallback silencioso.
- Não declarar o perfil interno do E50UG aprovado antes do teste físico.

### C. Planejador de instalação
- Transformar inventário em plano explícito de CREATE / REUSE / ADJUST / PRESERVE / BLOCK.
- Detectar conflitos de endereços, DHCP, bridge, VETH, NAT, firewall, portas, certificados, nomes e diretórios.
- Bloquear conflitos ambíguos em vez de adivinhar.
- Gerar prévia legível de todas as mudanças antes da confirmação.
- Fazer o planejamento ser idempotente e determinístico.

### D. Integridade e distribuição
- Fixar releases por tag/commit imutável, nunca por branch mutável.
- Verificar SHA-256 e, quando implantado, assinatura digital com chave pública embutida no instalador.
- Separar pacote mínimo de produção de documentação, testes, fontes e ferramentas de desenvolvimento.
- Validar tamanho, arquitetura ARMv5 e manifesto antes de transferir.
- Não incluir segredos em pacote, release ou log.

### E. Backup, staging e transações
- Projetar backup consistente com manifesto, hash, versão, data e teste de leitura.
- Verificar backup antes de qualquer alteração.
- Fazer staging em diretório temporário, validar todos os arquivos e só então ativar.
- Implementar checkpoints persistentes e retomada após queda do PC/rede.
- Usar troca atômica de versão quando suportada; preservar a versão anterior até health checks passarem.
- Rollback precisa restaurar configuração e versão de aplicação sem destruir dados novos ou o último backup válido.
- Simular falha em cada etapa e provar que o estado final é seguro.

### F. Motor de instalação e segurança
- Separar transporte REST autenticado, plano, executor e verificador.
- Usar HTTPS com validação normal de certificado/hostname; não aceitar bypass TLS.
- Respeitar permissões mínimas e device-mode; não contornar autenticação.
- No máximo um bootstrap explícito e auditável, apenas quando necessário para habilitar canal seguro.
- Nunca abrir REST, WinBox, SSH ou painel na WAN.
- Fazer operações destrutivas exigirem confirmação separada e backup verificado; preferir não oferecer formatação automática.

### G. Testes automatizados
- Testes unitários dos modelos, avaliador de armazenamento, planejador, manifesto, hash, checkpoints e rollback.
- Testes de integração com RouterOS simulado e respostas REST gravadas, marcadas como simulação.
- Testes de falha de rede, timeout, resposta parcial, disco cheio, arquivo corrompido, reinício do instalador e cancelamento.
- Testes de segurança para logs, segredos, validação TLS e campos inesperados.
- Build Windows x64 self-contained e cross-build ARMv5 em CI.
- Testar artefatos de CI por hash e verificar conteúdo sem publicar credenciais.

## Matriz do que não pode ser concluído offline

| Item | Pode preparar offline | Precisa do E50UG físico |
|---|---|---|
| Descoberta e modelos REST | Contratos, mocks, parsers e testes | Confirmar endpoints/permissões reais |
| Armazenamento interno | Regras, avaliador, simulações | Espaço real, I/O, persistência, reboot e recuperação |
| USB/SSD | Testes com arquivos/dispositivos de laboratório | Comportamento no RouterOS e no E50UG |
| Container ARMv5 | Build, manifesto, integridade e tamanho | Importação, montagem, execução e consumo real |
| Rede/HotSpot | Planejador e testes simulados | Topologia, DNS/DHCP, portal e sessões reais |
| TLS/certificados | Validação de cadeia e testes de cliente | Certificado e acesso real ao roteador |
| WireGuard | Configuração gerada e testes de parser | Túnel, rotas, firewall e acesso remoto |
| Pagamentos | Testes unitários e sandbox disponível | Callback, reconciliação, liberação HotSpot e teste real autorizado |
| Backup/rollback | Algoritmos, mocks e fault injection | Restauração real e power-cycle |

## Critérios para disponibilizar instalador de produção

Todos os itens abaixo são bloqueadores:
1. Instalador Windows assinado e release imutável com hash/assinatura verificáveis.
2. Plano de mudanças completo, com conflitos e backup verificado.
3. Runtime interno e/ou externo qualificado para o equipamento; nenhum perfil é habilitado sem aprovação.
4. Instalação, atualização, interrupção, reboot e rollback demonstrados no E50UG.
5. HotSpot, portal, sessões, TLS e acesso administrativo seguro testados.
6. WireGuard homologado sem administração exposta à WAN.
7. Mercado Pago sandbox aprovado e InfinitePay validada conforme disponibilidade do provedor.
8. Testes de aceitação e documentação atualizados com evidências.

## Ordem de execução sugerida

1. Corrigir documentação e contratos de inventário.
2. Construir avaliador de armazenamento e planejador sem efeitos colaterais.
3. Construir manifesto, verificação criptográfica, staging e backup.
4. Implementar máquina de estados/checkpoints/rollback com falhas simuladas.
5. Integrar o executor REST somente após plano e mocks passarem.
6. Gerar artefatos de teste claramente rotulados como diagnóstico.
7. Reservar a instalação real para uma sessão física com backup e autorização.

**Estado atual:** a prévia Windows 0.1.0 permanece somente leitura. Este roteiro é planejamento e critério de execução; não declara que os componentes acima já estejam implementados.
