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

## Instalação

**Agora existe um comando único para baixar os arquivos diretamente no MikroTik**, sem enviar scripts individualmente pelo WinBox. Consulte [Instalação com um único comando](docs/ONE-COMMAND-INSTALL.md).

Esse comando baixa o bootstrap e 34 scripts/arquivos estáticos do portal para o USB por HTTPS com validação de certificado. **Ele apenas prepara os arquivos; ainda não aplica a configuração completa.** O arquivo `routeros/INSTALAR-ERNESTONET.rsc` continua sendo diagnóstico somente leitura.

O alvo da próxima etapa é transformar essa preparação em um instalador orquestrado, com checkpoints, retomada e confirmação física, para uma instalação limpa no E50UG:
- WAN em `ether1`, cliente DHCP;
- LAN em `ether2`–`ether5`, bridge `bridge`;
- gateway LAN `192.168.88.1/24`, DHCP e NAT;
- Access Point externo em modo bridge ligado a uma porta LAN;
- Hotspot e Container adicionados somente depois de validar Device Mode, pacote, armazenamento e certificados.

O módulo interno inicial de rede está em `routeros/modules/01-rede-base-limpa.rsc`. Ele ainda não está integrado ao arquivo de entrada e **não deve ser executado isoladamente como se fosse o instalador completo**. Ele exige uma configuração realmente limpa e foi preparado para o E50UG.

### Reset e instalação limpa

Se optar por resetar:
1. Salve qualquer arquivo ou configuração que ainda queira conservar. O reset apaga a configuração do RouterOS.
2. Selecione **No Default Configuration** somente se estiver preparada para reconstruir WAN, LAN, DHCP, firewall e acesso administrativo.
3. Acesse localmente pelo WinBox/MAC WinBox e confirme as credenciais de acesso.
4. Não conecte clientes nem o Access Point até validar primeiro a WAN e a LAN.
5. Não formate o USB automaticamente. O instalador deve verificar filesystem, espaço, desempenho e persistência antes de usar o disco como armazenamento de Container.

O RouterOS pode exigir confirmação física para habilitar Container/Hotspot no Device Mode; o instalador deverá pausar nessa etapa e explicar como confirmar com segurança.

## Plataforma e armazenamento

- Alvo de compilação: `linux/arm/v5` (EN7562CT).
- Use pacote Container compatível com a versão instalada do RouterOS.
- Não presumir que a NAND interna ou qualquer pendrive/SSD seja adequado.
- Para o perfil externo, exigir filesystem ext4, espaço, desempenho, estabilidade, persistência após reboot e restauração a partir de cópia independente.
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

- [Instalação com um único comando](docs/ONE-COMMAND-INSTALL.md)
- [Instalação controlada](docs/DEPLOYMENT.md)
- [Estado de implementação](docs/IMPLEMENTATION-STATUS.md)
- [Matriz de requisitos](docs/REQUIREMENTS-MATRIX.md)
- [Testes de aceitação física](docs/ACCEPTANCE-TESTS.md)
- [Homologação local](docs/LOCAL-HOMOLOGATION.md)
- [Segurança do serviço](docs/LOCAL-SERVICE-SECURITY.md)
- [Backup e restauração](docs/USB-BACKUP-RESTORE.md)
- [Avaliação do armazenamento](docs/USB-RUNTIME-AND-BACKUP-PLAN.md)

## Situação de produção

**Ainda não homologado no E50UG físico.** CI verde não comprova WAN/ISP, Device Mode, certificados reais, Hotspot, persistência após queda de energia, gateway de pagamento ou restauração real. Mantenha o serviço fora de produção até aprovar todos os itens de `docs/ACCEPTANCE-TESTS.md`.
