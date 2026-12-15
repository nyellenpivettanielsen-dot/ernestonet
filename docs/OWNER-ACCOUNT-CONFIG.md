# Conta proprietária e credenciais — ErnestoNet

Este documento concentra as configurações da conta principal para facilitar alterações manuais futuras.

## Valores configuráveis

| Campo | Valor inicial / orientação |
|---|---|
| Nome de usuário da proprietária | `ernestogm` |
| Nome exibido | `Administradora` |
| Telefone | Preencher no MikroTik; deve ser exatamente o mesmo valor normalizado em `ADMIN_OWNER_PHONE` |
| E-mail | Preencher no formulário de cadastro |
| Senha | Definir diretamente no formulário de cadastro; usar uma senha forte e exclusiva |

**Não grave senhas reais, tokens, chaves privadas, certificados ou chaves de criptografia neste repositório.** O Git mantém o histórico de commits, então apagar um segredo de um arquivo depois não garante que ele deixe de estar acessível. Este arquivo usa campos orientativos intencionalmente.

## Como a conta recebe o papel de proprietária

O serviço lê a variável de ambiente `ADMIN_OWNER_PHONE`. No primeiro cadastro, o telefone informado precisa corresponder a esse valor após normalização. Se corresponder, o backend atribui o papel `owner`, provisiona o usuário Hotspot gratuito no RouterOS e salva a conta no arquivo persistente `state.json`.

O nome de usuário é o identificador de login escolhido no formulário. Ele não é uma variável de ambiente nem substitui a validação do telefone proprietário.

## Configuração no MikroTik

1. Abra WinBox e acesse **Containers → Environment** (ou a lista de ambiente usada pelo container).
2. Localize a lista `ERNESTONET_V2_ENV`.
3. Confira a variável `ADMIN_OWNER_PHONE` e configure o telefone da proprietária com DDI, DDD e número, somente dígitos.
4. Preserve as demais variáveis existentes. Não copie valores de senha ou chaves para o GitHub.
5. Se alterar variáveis de ambiente, planeje a aplicação da alteração em janela de manutenção e reinicie o serviço somente depois de confirmar backup e rollback.
6. Acesse o portal de cadastro, informe nome `Administradora`, usuário `ernestogm`, o mesmo telefone configurado, e-mail válido e uma senha nova.
7. Confirme que o cadastro retornou sucesso HTTP `201`; depois entre em `/admin/login` com usuário e senha.

> Não tente cadastrar a conta antes de confirmar que o serviço está usando a variável `ADMIN_OWNER_PHONE` correta e que a API REST do RouterOS está acessível. A primeira conta não se torna proprietária apenas por usar o nome `ernestogm`.

## Persistência e backup

A conta é armazenada no arquivo definido por `DATA_FILE` (no ambiente atual, `/var/lib/hotspot/state.json`). A chave de criptografia persistente `state.json.key` deve ser preservada junto com o estado. Faça backup protegido dos dois arquivos. Perder a chave pode tornar senhas e credenciais cifradas irrecuperáveis.

## Segurança antes de produção

- As credenciais administrativas anteriormente compartilhadas em conversas/saídas de terminal devem ser consideradas expostas e trocadas.
- Use senha exclusiva com pelo menos 12 caracteres, preferencialmente gerada por gerenciador de senhas.
- Não envie senhas, tokens, chaves privadas nem conteúdo de `env-current` em prints ou mensagens.
- Restrinja `ADMIN_ALLOWED_CIDRS` somente às redes administrativas necessárias.
- Não exponha a porta administrativa diretamente à internet.
- Teste login, reinicialização, persistência e recuperação de backup antes de liberar clientes.

## Estado atual da implantação

A documentação não significa que a conta já foi criada no roteador. A criação só estará confirmada após o cadastro retornar HTTP `201`, o login administrativo funcionar e a conta continuar presente após reinício controlado do serviço.
