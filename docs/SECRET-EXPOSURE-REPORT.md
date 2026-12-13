# Relatório de exposição de credenciais — ErnestoNet

## Escopo e data

Auditoria pontual da árvore atual da branch `main` e dos arquivos adicionados à branch `architecture/native-routeros-only`, em 13/12/2026. Foram verificados arquivos de configuração de exemplo e buscas por padrões comuns de credenciais no código indexado do repositório.

Este relatório não é uma auditoria forense de todo o histórico Git, forks, caches, releases, issues, logs ou cópias locais. Uma busca sem resultados não prova ausência absoluta de segredos.

## Resultado observado

Não foi encontrado valor real de Access Token Mercado Pago, chave `inchk_` InfinitePay, senha RouterOS ou chave privada PEM nos arquivos de configuração de exemplo examinados. Os campos encontrados estão explicitamente como placeholders.

Arquivos examinados:
- `local-service/config.example.env`
- `local-service/env.example`
- `config/config.example.rsc`
- trechos de implementação em `local-service/crypto.go`, `admin.go`, `payment.go`, `infinitepay.go` e `store.go`
- busca no código indexado por `access_token`, `inchk_`, `DATA_ENCRYPTION_KEY`, `password =` e `PRIVATE KEY` (sem resultados retornados pela busca para esses termos).

## Campos expostos como placeholders

| Arquivo | Campo | Finalidade | Valor observado | Ação antes da produção |
|---|---|---|---|---|
| `local-service/config.example.env` | `DATA_ENCRYPTION_KEY` | Chave mestra AES-256-GCM | `GERE_32_BYTES_ALEATORIOS_BASE64` | Gerar 32 bytes aleatórios e guardar backup offline |
| `local-service/config.example.env` | `ROUTEROS_USERNAME` | Usuário REST dedicado | `hotspot-pix-service` | Criar usuário mínimo e revisar policies |
| `local-service/config.example.env` | `ROUTEROS_PASSWORD` | Senha REST | `DEFINA_SENHA_FORTE_NO_WINBOX` | Definir senha aleatória exclusiva |
| `local-service/config.example.env` | `ADMIN_OWNER_PHONE` | Identificar conta owner | `55DDDNXXXXXXXX` | Substituir pelo telefone correto no ambiente privado |
| `local-service/env.example` | mesmos campos | Exemplo histórico/local | placeholders | Não usar sem revisar o arquivo atual |
| `config/config.example.rsc` | `hotspotPixPrice`, duração, limite e trial | Parâmetros comerciais | R$ 15,00, 30d, 3, 10m | Conferir com as regras aprovadas |
| `hotspot/pix-config.js` | configuração da API do portal | URL base da API | configuração pública de URL, não token | Adaptar endpoint; nunca colocar token de gateway aqui |

## Onde os segredos são tratados na implementação anterior

- `local-service/crypto.go`: AES-256-GCM com nonce aleatório para cifrar credenciais que precisam ser recuperadas.
- `local-service/admin.go`: valida credenciais no provedor e cifra Access Token/InfinitePay API Key antes de persistir; o código evita escrever token no log.
- `local-service/store.go`: persiste campos cifrados de token e senha; o arquivo de estado contém dados pessoais e metadados de pedidos, portanto também é sensível.
- `local-service/payment.go` e `infinitepay.go`: usam credenciais no lado do servidor para criar e consultar cobranças.

A senha da conta de cliente é cifrada reversivelmente na implementação atual porque o serviço precisa provisionar a senha no Hotspot RouterOS. Isso é diferente de armazenar apenas um hash de senha; exige proteção forte da chave mestra e do arquivo de estado. Não copiar essa estratégia para JavaScript ou arquivo público.

## Arquivos que não devem receber segredos reais

- HTML, JS, CSS, imagens e qualquer arquivo dentro do diretório público Hotspot.
- `config.example.env`, `env.example`, `config.example.rsc` e documentação.
- Scripts RouterOS versionados no GitHub.
- Issues, comentários, releases, screenshots e logs compartilhados.

## Relatório de exposição solicitado

Nenhum segredo real foi deliberadamente inserido ou publicado por esta alteração. A configuração está preparada com placeholders. Antes da instalação, será necessário preencher no ambiente privado:
1. Chave de cifragem de 32 bytes (se o runtime Go antigo for usado).
2. Credencial REST dedicada do RouterOS (se esse runtime for usado).
3. Telefone da conta owner.
4. Access Token Mercado Pago, configurado pelo painel owner.
5. InfiniteTag e API Key InfinitePay, configuradas pelo painel owner.
6. Certificado TLS e chave privada correspondentes.

## Limitações e próximos passos da auditoria

- Fazer secret scanning do histórico completo e de todas as branches/releases.
- Se algum segredo real for encontrado, revogar/rotacionar imediatamente; apagar do último commit não remove cópias do histórico.
- Revisar GitHub Actions secrets, artefatos, releases e eventuais backups fora do repositório.
- Não publicar chaves privadas, tokens ou senhas no relatório; registrar apenas arquivo/campo/tipo e ação necessária.
