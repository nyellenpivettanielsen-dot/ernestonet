# Matriz de paridade funcional — ErnestoNet nativo

Esta matriz é o checklist obrigatório para substituir o backend Go/Container. Nenhuma linha pode ser removida para facilitar a migração. "Pendente" significa que a versão nativa ainda não implementa ou não provou o requisito.

| ID | Funcionalidade | Comportamento exigido | Estado nativo |
|---|---|---|---|
| F01 | Portal | HTML/CSS/JS servido localmente pelo Hotspot | Parcial — arquivos existentes, integração a revisar |
| F02 | Cadastro | Nome, telefone, e-mail e senha; sem liberar internet ao cadastrar | Pendente |
| F03 | Autenticação | Login individual, senha protegida, sessão segura e logout | Pendente |
| F04 | Conta cliente | Exibir dados, plano, status e vencimento | Pendente |
| F05 | Preço | R$ 15,00 inicial; owner altera para novas cobranças | Pendente |
| F06 | Histórico de preço | Pedido criado mantém o preço contratado | Pendente |
| F07 | Validade | 30 dias corridos/720 horas; renovação antes/depois do vencimento | Pendente |
| F08 | Dispositivos | Até 3 MACs persistentes por conta | Pendente |
| F09 | Sessões | Até 3 sessões simultâneas; quarto aparelho negado/desconectado | Pendente |
| F10 | Gestão de aparelhos | Nome, listar e remover dispositivo | Pendente |
| F11 | Acesso temporário | 10 minutos por MAC apenas para concluir pagamento | Parcial — existe template Hotspot, ainda não integrado ao fluxo nativo |
| F12 | Mercado Pago | Criar Pix, mostrar QR/copia e cola, recuperar cobrança | Pendente |
| F13 | Confirmação Mercado Pago | Consultar diretamente o provedor e validar ID, referência, BRL e valor | Pendente |
| F14 | InfinitePay | Criar checkout e reconciliar pagamento | Pendente |
| F15 | Confirmação InfinitePay | Consulta independente payment_check; webhook não aprova sozinho | Pendente |
| F16 | Idempotência | Retry/reboot/retorno duplicado não duplica cobrança nem crédito | Pendente |
| F17 | Expiração | Desativar e desconectar plano vencido | Pendente |
| F18 | Bloqueio | Owner/admin autorizado bloqueia e libera cliente | Pendente |
| F19 | Painel admin | Clientes, aparelhos, sessões, pagamentos e preço | Pendente |
| F20 | Papéis | Owner e admin limitado | Pendente |
| F21 | Acesso gratuito admin | Admin promovido acessa sem pagamento; sem pedido fictício | Pendente |
| F22 | Governança | Só owner promove/rebaixa e altera configurações críticas | Pendente |
| F23 | Segurança | Nenhum segredo no browser; autenticação/autorização no lado confiável | Pendente |
| F24 | Acesso remoto | WireGuard, firewall e painel só na rede administrativa | Parcial — template existente, homologação pendente |
| F25 | Persistência | Estado sobrevive reboot e recuperação de energia sem corrupção | Pendente |
| F26 | Backup | Exportar/restaurar contas, pedidos, configurações e segredos com segurança | Pendente |
| F27 | Auditoria | Registrar operações críticas sem vazar credenciais/dados sensíveis | Pendente |

## Critério de conclusão

Todos os itens devem ter implementação e evidência de teste no E50UG físico. Um recurso de interface sem operação real no roteador não conta como concluído. Não declarar compatibilidade funcional enquanto houver itens pendentes.
