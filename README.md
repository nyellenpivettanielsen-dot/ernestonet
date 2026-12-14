# ErnestoNet

Portal cativo com cadastro, cobrança e controle de acesso para MikroTik hEX Refresh E50UG (RouterOS v7).

O portal e o serviço de pagamento são executados localmente no MikroTik. Não exige VPS ou banco de dados externo. Mercado Pago/InfinitePay, DNS, NTP e emissão de certificado continuam sendo serviços externos.

## Recursos

- Cadastro, login e painel do cliente.
- Mercado Pago Pix e InfinitePay Checkout.
- Confirmação de pagamento no servidor; retorno do navegador ou webhook isolado nunca libera acesso sozinho.
- Plano padrão de R$ 15,00 por 30 dias, preço editável pelo proprietário.
- Até três aparelhos por conta.
- Janela temporária de 10 minutos por MAC para concluir o pagamento.
- Painel administrativo, bloqueio/liberação e promoção de administradores com permissões limitadas.
- Acesso remoto administrativo por WireGuard e HTTPS.
- Backup e restauração documentados.

## Instalação — começar aqui

**Não rode todos os scripts em sequência sem analisar o diagnóstico.** O MikroTik pode já ter WAN, bridge, DHCP, firewall, Hotspot e arquivos em uso.

1. No WinBox, abra **Files** e envie somente [`routeros/INSTALAR-ERNESTONET.rsc`](routeros/INSTALAR-ERNESTONET.rsc) do repositório.
2. Abra **New Terminal** e execute:

   ```routeros
   /import file-name=00-ernestonet-diagnostico.rsc
   ```

3. Salve a saída completa. Antes de enviar para terceiros, oculte MACs, números de série, IP público, nomes de clientes e dados sensíveis.
4. Use `docs/DEPLOYMENT.md` para seguir as etapas conforme a rede real. Não execute scripts de rede, certificados, Container ou Hotspot antes de conferir as pré-condições.

**Esse é o único arquivo que você precisa enviar nesta primeira etapa.** Os demais scripts em `routeros/` são módulos internos/avançados usados na implantação controlada; não os execute em sequência nem os envie todos ao roteador. O instalador de entrada é somente leitura. Não reseta o roteador, não formata discos e não altera a configuração.

## Plataforma e armazenamento

- Alvo de compilação: `linux/arm/v5` (EN7562CT).
- Use pacote Container compatível com a versão instalada do RouterOS.
- Não presumir que a NAND interna ou qualquer pendrive/SSD seja adequado.
- Para o perfil externo, exigir filesystem ext4, espaço, desempenho, estabilidade, persistência após reboot e restauração a partir de cópia independente.
- A unidade Kingston observada em 14/12/2026 está em `usb1-part1`, EXT4, USB 2.0, com aproximadamente 3,77 GB livres. Isso não é aprovação para runtime: faltam medições de I/O/IOPS, estabilidade e recuperação independente.
- Nunca formatar ou apagar mídias automaticamente. Faça cópia externa verificada e obtenha autorização explícita antes de qualquer operação destrutiva.

## Segurança

- Nunca armazene tokens, senhas, chaves privadas, CPF ou dados reais no Git.
- Configure as credenciais do gateway no painel protegido, não em HTML/JavaScript.
- Mantenha REST/WinBox/SSH fora da WAN. Use HTTPS e VPN para administração.
- Preserve juntos `state.json` e `state.json.key`; ambos são necessários para recuperar os dados cifrados.
- Não aceite pagamentos reais até concluir os testes físicos e de aceitação.

## Desenvolvimento e testes

No diretório `local-service`:

```sh
go test -race -count=1 ./...
go vet ./...
CGO_ENABLED=0 GOOS=linux GOARCH=arm GOARM=5 go build -trimpath -o /tmp/ernestonet .
```

Valide também os scripts JS do portal com Node.js, conforme `docs/LOCAL-HOMOLOGATION.md`.

O CI publica/verifica build ARMv5, mas CI verde não equivale a homologação no E50UG físico.

## Documentação

- [Instalação controlada](docs/DEPLOYMENT.md)
- [Estado de implementação](docs/IMPLEMENTATION-STATUS.md)
- [Matriz de requisitos](docs/REQUIREMENTS-MATRIX.md)
- [Testes de aceitação física](docs/ACCEPTANCE-TESTS.md)
- [Homologação local](docs/LOCAL-HOMOLOGATION.md)
- [Segurança do serviço](docs/LOCAL-SERVICE-SECURITY.md)
- [Backup e restauração](docs/USB-BACKUP-RESTORE.md)
- [Avaliação do armazenamento](docs/USB-RUNTIME-AND-BACKUP-PLAN.md)

## Situação de produção

**Ainda não homologado no E50UG físico.** O CI automatizado não testa WAN/ISP, Device Mode, certificados reais, Hotspot, persistência após queda de energia, gateway de pagamento ou restauração real. Mantenha o serviço fora de produção até aprovar todos os itens de `docs/ACCEPTANCE-TESTS.md`.
