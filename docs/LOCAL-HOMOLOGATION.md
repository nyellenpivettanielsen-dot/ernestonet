# Homologação local sem pagamentos reais

Este procedimento valida o código sem conectar ao MikroTik físico e sem cobrar clientes. Os testes automatizados usam servidores HTTP de teste (httptest) para simular respostas do RouterOS REST, Mercado Pago e InfinitePay.

## O que é validado sem dinheiro real

- Cadastro, armazenamento local e criptografia.
- Autenticação administrativa por usuário/senha e allowlist.
- Alteração autenticada do preço e persistência após reabrir o state.json.
- Validade dos novos créditos de 30 dias e preservação de créditos legados de 24 horas.
- Preço reservado em cada pedido e rejeição de valor divergente na recuperação.
- Criação/validação de cobranças simuladas Mercado Pago.
- Criação e confirmação simuladas InfinitePay, incluindo webhook não confiável.
- Integração simulada com RouterOS REST, bloqueio e desconexão.
- Sintaxe JavaScript, análise estática, compilação ARMv5 e construção da imagem Container.

## Executar no computador

Requisitos: Go 1.23, Node.js e Docker Buildx para executar todos os estágios localmente.

```sh
cd local-service
go test -race -count=1 ./...
go vet ./...
```

Verificar os scripts do portal:

```sh
node --check hotspot/pix-checkout.js
node --check hotspot/pix-config.js
node --check hotspot/device-registry.js
node --check hotspot/account-portal.js
```

Para compilar a imagem ARMv5, use Docker Buildx conforme o comando de build documentado em local-service/README.md.

## Limites importantes

- Esses testes usam respostas simuladas; não criam cobrança, não confirmam dinheiro recebido e não liberam acesso em roteador real.
- O modo normal do backend continua exigindo HTTPS, certificados, credenciais REST e RouterOS configurado. Se `DATA_ENCRYPTION_KEY` não for fornecida, o serviço gera uma chave aleatória e a persiste em `state.json.key` no volume de dados; esse arquivo deve ser preservado junto de `state.json`. Não existe um modo de produção que ignore essas verificações.
- A InfinitePay Checkout não oferece sandbox documentado para esse fluxo; sua primeira validação real exige transação de baixo valor, somente depois da homologação do ambiente.
- A homologação local não substitui os testes físicos do E50UG listados em docs/ACCEPTANCE-TESTS.md.

**Regra:** nunca use credenciais reais de cliente nos testes automatizados e nunca interprete um teste simulado como confirmação de pagamento.
