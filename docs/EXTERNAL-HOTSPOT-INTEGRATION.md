# Integração de referências externas — ErnestoNet

Esta integração mantém o ErnestoNet como produto e fonte de verdade para contas, pagamentos, créditos de 30 dias e permissões. Os projetos externos são referências técnicas; não são dependências de runtime.

## Referência Pikro

Repositório: https://github.com/digino/pikro  
Licença declarada no repositório: Apache-2.0.

Funcionalidades e padrões avaliados para reaproveitamento/adaptação:

- Consulta de usuários, perfis, sessões ativas e hosts HotSpot.
- Monitoramento de recursos do roteador e diagnóstico operacional.
- Separação entre validade comercial do plano e limites nativos de sessão/uptime.
- Tratamento de expiração no RouterOS v7: validade de calendário não deve ser confundida com `limit-uptime`.
- Exportação e rastreabilidade de eventos de HotSpot.

### Adaptação aplicada nesta branch

- Adicionado `routeros/25-pikro-inspired-diagnostics.rsc`: rotina somente leitura para coletar relógio, versão, recursos, interfaces, servidores/perfis HotSpot, sessões, hosts, leases DHCP, logs e schedulers relevantes.
- A rotina não instala scheduler, não apaga vouchers e não altera firewall, usuários ou certificados. Isso é intencional: o ErnestoNet já mantém o vencimento no ledger de créditos e aplica bloqueio/desconexão no serviço Go.
- O backend existente usa comentários com vencimento RFC3339 e também mantém `ExpiresAt` no estado persistente. Não se deve instalar sem adaptação um cleaner que espere `exp:<unix>` do Pikro: ele não reconheceria o formato atual e poderia deixar de aplicar a regra comercial corretamente.
- A coleta de sessões/hosts já possui implementação REST no ErnestoNet (`listActiveSessions`, enriquecimento via DHCP e verificação de MAC/IP). Não duplicar essa fonte de verdade com outro daemon.

### Próxima integração de código recomendada

Portar seletivamente os comportamentos de gestão do Pikro para os handlers administrativos existentes, usando o cliente REST seguro já implementado:
1. endpoint de saúde do roteador (resource/clock/interfaces);
2. listagem de hosts HotSpot e leases DHCP;
3. relatório de eventos de login/logout/falha e limpeza;
4. exportação CSV dos relatórios.

Qualquer ação destrutiva (desconectar, desabilitar, remover usuário, alterar perfil) deve continuar protegida por autorização owner/admin, validação de identificador RouterOS e auditoria.

## Terceira referência HotSpot

Commit fornecido: https://git.jf.eng.br/jfeng/HotSpot/commit/de9bd4ae0bda42c9a95756bb5b54e16374a2b877

O host Git não disponibilizou o diff/patch nesta execução. Nenhum código desse commit foi copiado nem atribuído a ele. A referência permanece pendente de leitura do diff para evitar inventar o conteúdo ou incorporar código não inspecionado.

## ErnestoNet como referência principal

Repositório: https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal

Regras preservadas:
- R$ 15,00 por 30 dias inicialmente, preço configurável pelo painel.
- Até três dispositivos/sessões por conta.
- Confirmação server-side do gateway antes de provisionar.
- Owner e administradores promovidos com acesso gratuito segundo as permissões já definidas.
- Sem limite artificial de banda.
- Não aceitar produção até homologar no E50UG físico e validar armazenamento, Container, certificados, conectividade e recuperação.

## Como executar o diagnóstico

Faça backup antes de qualquer manutenção. Envie o arquivo ao roteador e execute:

```routeros
/import file-name=25-pikro-inspired-diagnostics.rsc
```

A saída é diagnóstica e não modifica a configuração. Remova/mascare endereços públicos, MACs, nomes de clientes e demais dados antes de compartilhar logs.
