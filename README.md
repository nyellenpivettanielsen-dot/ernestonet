# ErnestoNet

**Portal cativo para venda e gerenciamento de acesso à internet por Wi‑Fi, com pagamento via Pix/checkout e operação local em um roteador MikroTik.**

O ErnestoNet transforma um MikroTik compatível em uma plataforma de hotspot: o cliente se conecta ao Wi‑Fi, faz seu cadastro, escolhe um plano, paga e recebe acesso após a confirmação do pagamento pelo servidor. O proprietário administra clientes, dispositivos, pagamentos, planos e permissões em um painel próprio.

> **Status do projeto:** em desenvolvimento e integração. O código ainda precisa ser instalado e homologado no MikroTik E50UG físico. Não use para cobrar clientes nem coloque em produção antes de concluir os testes de aceitação.

## O que o projeto faz

- Exibe um portal cativo para cadastro, login e compra de acesso.
- Mantém contas de clientes e associa dispositivos à conta.
- Permite até **3 dispositivos cadastrados por conta** e até **3 sessões simultâneas**.
- Oferece um plano inicial de **R$ 15,00 por 30 dias**, com preço configurável pelo proprietário no painel.
- Concede uma janela temporária de **10 minutos por dispositivo** para acessar o portal e concluir o pagamento. Essa janela não é um plano gratuito.
- Integra **Mercado Pago Pix** e **InfinitePay Checkout** como provedores selecionáveis.
- Confirma pagamentos no backend consultando o provedor; o retorno do navegador ou um webhook isolado não libera acesso.
- Controla a liberação, renovação e vencimento do acesso por 30 dias.
- Oferece painel administrativo com consulta de clientes, dispositivos, sessões e pagamentos.
- Permite ao proprietário promover ou rebaixar administradores. Administradores promovidos recebem acesso sem cobrança e têm permissões limitadas.
- Prevê administração remota pelo celular através de VPN WireGuard e HTTPS.

## Como funciona

```text
Cliente conecta ao Wi-Fi
        |
        v
Hotspot MikroTik abre o portal ErnestoNet
        |
        v
Cliente cria conta ou entra
        |
        v
Escolhe o plano e inicia o pagamento
        |
        v
Backend local consulta o provedor de pagamento
        |
        +---- pagamento não confirmado ---> acesso continua bloqueado
        |
        v
Pagamento confirmado pelo servidor
        |
        v
MikroTik libera o acesso pelo período contratado
```

O RouterOS controla a rede, o Hotspot e as sessões. Um serviço local em Go, executado em Container ARMv5, atende o portal e o painel, mantém os dados e conversa com o RouterOS pela API REST protegida.

## Arquitetura e onde os dados ficam

O objetivo é manter o serviço e os dados da aplicação dentro do próprio MikroTik, sem VPS ou banco de dados de aplicação externo.

- **MikroTik / RouterOS:** WAN e LAN, DHCP/DNS, firewall, Hotspot, sessões e aplicação das regras de acesso.
- **Container local (Go ARMv5):** API, contas, painel administrativo, integração com pagamentos, confirmação de pedidos e controle de validade.
- **Portal web:** páginas de cadastro, login, conta do cliente e checkout.
- **Armazenamento persistente:** estado local, dados e certificados em volume externo compatível, separado da NAND interna.
- **Serviços externos necessários:** provedores de pagamento, DNS/IP Cloud, emissão/renovação de certificado e serviços de horário. Não são um backend ou banco de dados do ErnestoNet.

### Equipamento-alvo

O alvo atual é o **MikroTik hEX Refresh E50UG**, com RouterOS 7.20.8 e CPU EN7562CT. A imagem do Container deve ser compatível com Linux ARMv5 (`linux/arm/v5`).

**Atenção ao armazenamento:** o pendrive Kingston atualmente conectado foi identificado como USB 2.0/FAT32 e não está aprovado para executar o Container. O runtime requer volume externo com filesystem ext4 e desempenho/estabilidade adequados. Não formate nem apague o pendrive sem backup externo verificado e autorização explícita.

## Pagamentos

### Mercado Pago Pix
O backend cria o pedido Pix, apresenta QR Code/copia e cola e consulta o pedido diretamente no Mercado Pago. Antes de liberar o acesso, valida os dados relevantes do pedido, incluindo referência, valor e moeda.

### InfinitePay
O backend cria o checkout e confirma o resultado consultando o endpoint oficial de verificação da InfinitePay. O webhook não é considerado prova suficiente por si só. A InfinitePay não oferece sandbox para esse fluxo; um teste ponta a ponta exige transação real de baixo valor e autorização explícita.

**Nenhum pagamento real foi validado neste projeto até a homologação.** Configure tokens e chaves somente no painel local; nunca os grave no GitHub, no código do navegador ou em mensagens.

## Painel e permissões

- **Owner (proprietário):** controla o preço do plano, credenciais dos provedores e gestão de administradores.
- **Admin promovido:** tem acesso gratuito, mas somente às funções administrativas permitidas; não pode alterar preço, credenciais de pagamento ou papéis.
- **Cliente:** gerencia sua conta e os dispositivos associados, conforme as funções disponíveis no portal.

O acesso administrativo remoto deve ser feito por WireGuard e HTTPS. Não exponha REST, WinBox, SSH ou API do RouterOS diretamente à internet.

## Estrutura do repositório

| Diretório/arquivo | Conteúdo |
|---|---|
| `hotspot/` | Portal cativo, cadastro, login, conta do cliente e checkout |
| `local-service/` | Backend Go, APIs, painel administrativo e integrações de pagamento |
| `routeros/` | Scripts e templates para diagnóstico, Hotspot, rede, certificados, Container, VPN e backup |
| `docs/` | Arquitetura, implantação, segurança, requisitos, testes e recuperação |
| `.github/workflows/` | Verificações automatizadas e fluxos de build/publicação |

## Documentação importante

- [Guia de implantação](docs/DEPLOYMENT.md)
- [Estado da implementação](docs/IMPLEMENTATION-STATUS.md)
- [Matriz de requisitos](docs/REQUIREMENTS-MATRIX.md)
- [Testes de aceitação no equipamento](docs/ACCEPTANCE-TESTS.md)
- [Homologação local com serviços simulados](docs/LOCAL-HOMOLOGATION.md)
- [Segurança do serviço](docs/LOCAL-SERVICE-SECURITY.md)
- [Arquitetura e decisões técnicas](docs/ARCHITECTURE-DECISION.md)
- [Plano de armazenamento e backup](docs/USB-RUNTIME-AND-BACKUP-PLAN.md)
- [Backup e restauração](docs/USB-BACKUP-RESTORE.md)
- [Atualização do Container](docs/UPDATES.md)

## Desenvolvimento e validação

O pipeline de CI verifica, entre outros itens:

- sintaxe dos arquivos JavaScript do portal;
- testes Go, incluindo detector de condições de corrida;
- `go vet`;
- compilação cruzada para Linux ARMv5;
- construção da imagem do Container.

Essas verificações validam o código e o processo de build. **Elas não substituem a instalação e os testes no roteador físico.**

Antes de produção ainda é necessário homologar, no E50UG:

1. armazenamento externo, espaço, desempenho e persistência após reinicialização;
2. compatibilidade e inicialização do Container;
3. importação e execução dos scripts RouterOS;
4. Hotspot, cadastro, identificação de dispositivos e limite de sessões;
5. janela temporária de 10 minutos e expiração/renovação de 30 dias;
6. certificados, firewall, API REST e acesso WireGuard;
7. backup e restauração;
8. Mercado Pago em ambiente de teste e, com autorização, fluxo real de pagamento;
9. InfinitePay com transação real autorizada e confirmação do webhook/retorno.

Consulte o [guia de implantação](docs/DEPLOYMENT.md) e os [testes de aceitação](docs/ACCEPTANCE-TESTS.md) antes de executar qualquer script. Não resete o roteador nem faça operações destrutivas de armazenamento como parte de uma tentativa de instalação sem backup verificado e autorização.

## Segurança

- Não publique Access Tokens, API Keys, senhas, chaves privadas, CPF, dados de clientes ou exports de configuração.
- Não use credenciais reais em arquivos versionados.
- Proteja o volume externo e mantenha uma cópia de backup em outro dispositivo físico.
- Mantenha os serviços administrativos restritos à rede de administração/VPN.
- Não aceite pagamento como confirmado apenas por informação enviada pelo navegador.

## Objetivo

Entregar uma solução local e administrável para comercializar acesso Wi‑Fi por períodos de 30 dias, com pagamento confirmado no servidor, gestão de clientes e dispositivos e administração remota segura — respeitando os limites de hardware e armazenamento do MikroTik.

---

**Projeto em desenvolvimento.** A existência de scripts, testes automatizados ou builds bem-sucedidos não significa que o sistema esteja pronto para produção. A liberação comercial depende da homologação completa no equipamento físico.
