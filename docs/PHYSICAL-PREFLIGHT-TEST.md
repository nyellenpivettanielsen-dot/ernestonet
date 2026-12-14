# Teste físico seguro — ErnestoNet Setup (pré-diagnóstico)

## Objetivo

Coletar no E50UG real um inventário de leitura antes de autorizar qualquer instalação. Este procedimento **não instala o ErnestoNet** e não altera o RouterOS. Ele permite conferir conectividade HTTPS/REST, arquitetura, memória, armazenamento, topologia e recursos que já existem.

## Pré-requisitos

- MikroTik E50UG / hEX Refresh ligado e acessível pela LAN.
- Windows 10/11 com a prévia ErnestoNet Setup.
- RouterOS REST habilitado sobre HTTPS e acessível pelo computador.
- Certificado HTTPS confiável pelo Windows e cujo nome corresponda exatamente ao DNS informado no assistente.
- Usuário RouterOS com permissão somente de leitura suficiente para os endpoints consultados. Não usar a conta principal com privilégios amplos se uma conta de diagnóstico restrita puder ser criada pela interface gráfica.

Se REST/HTTPS ainda não estiver disponível, **não improvise com HTTP, Telnet ou desativação da validação TLS**. Pare e registre essa condição.

## Procedimento

1. Baixe o artefato de diagnóstico Windows da execução de CI indicada na PR #12. Ele é temporário e não é Release de produção.
2. Abra ErnestoNet Setup no Windows.
3. Informe o DNS/IP coberto pelo certificado, o usuário de diagnóstico e a senha.
4. Clique em **Conectar e diagnosticar**.
5. Aguarde a consulta. A aplicação usa somente requisições HTTP GET e validação TLS padrão.
6. Salve o relatório TXT no computador.
7. Para gerar um **export de configuração não sensível**, informe novamente as credenciais e use **Exportar configuração (sem senhas)**. Essa ação cria um arquivo temporário .rsc no roteador, lê em blocos de até 32 KiB por HTTPS, calcula SHA-256, salva no PC e tenta remover o temporário.
8. O export .rsc não é backup binário, não contém senhas/chaves privadas e não comprova restauração. Para executar essa etapa, a conta REST precisa das políticas necessárias de leitura, escrita, FTP e teste. Se a remoção falhar, o assistente informa que o arquivo temporário precisa ser removido manualmente.
9. Revise o arquivo antes de compartilhar. Ele contém endereços e nomes da rede; remova informações que não queira divulgar. Não envie senha, chave privada, tokens, QR Pix ou dados pessoais.

## O que o assistente consulta

Identidade, RouterOS, hardware, pacotes, device-mode, relógio/NTP, discos, Container/configuração, interfaces, bridges/portas, endereços, rotas, DHCP client/server/redes, DNS, NAT, firewall, HotSpot/perfis, metadados de certificados, WireGuard/peers, IP Cloud e serviços de gerenciamento.

Endpoints que não existam ou não estejam habilitados podem retornar indisponível. Isso não significa automaticamente falha do roteador; deve ser interpretado junto à versão e aos recursos instalados.

## Resultado esperado

- O relatório identifica o modelo e a arquitetura ARM.
- Mostra RAM e discos detectados, inclusive espaço livre.
- Mostra quais recursos de rede já existem, sem alterá-los.
- Não exibe senha, tokens, variáveis de ambiente, chaves privadas ou conteúdo de certificados.
- Declara explicitamente que a instalação de produção está bloqueada até a aprovação do runtime sem USB obrigatório.

## O que NÃO fazer

- Não importar scripts RSC de instalação.
- Não iniciar, recriar ou remover Container.
- Não mover root-dir para NAND.
- Não formatar nem alterar USB/microSD.
- Não alterar bridge, VETH, NAT, DHCP, firewall, HotSpot, certificados ou serviços.
- Não abrir administração na WAN.
- Não inserir credenciais de gateways ou dados de clientes.

## O que enviar para análise

Compartilhe o relatório TXT revisado, informando também se o computador estava ligado à LAN ou acessando por VPN. Se o relatório indicar erro de certificado, não contorne a validação: informe o nome DNS usado e o código/mensagem sanitizada. Com esses dados será possível fechar a matriz de compatibilidade e preparar um plano de implantação específico para o equipamento.

**Este teste físico é pré-diagnóstico, não homologação de instalação.** A instalação real somente será liberada depois de decidir e demonstrar um runtime que funcione no E50UG com USB/microSD ausente, backup/restauração, reboot e health checks.
