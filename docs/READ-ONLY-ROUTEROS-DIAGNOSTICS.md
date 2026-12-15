# Diagnóstico RouterOS somente leitura

Esta entrega adiciona um endpoint autenticado ao serviço local:

- `GET /admin/api/supervisor/diagnostics`
- Acesso limitado às sessões administrativas já autenticadas (owner/admin).
- Consultas RouterOS por uma lista fechada de caminhos REST e método HTTP GET.
- Resumo inclui recursos, interfaces, endereços, rotas, DHCP, HotSpot, sessões ativas em contagem, firewall/NAT, serviços, certificados, Containers, VETH e discos.
- Campos de identidade de clientes, MACs, números de série, comentários, segredos e chaves privadas não são devolvidos.

## Limites

Este endpoint não altera o RouterOS, não oferece terminal, não aceita caminhos fornecidos pelo cliente e não habilita acesso remoto. A integração MCP, aprovações e qualquer operação de escrita ficam fora desta entrega.

A consulta exige que a conexão REST HTTPS já configurada no serviço esteja funcional. Validar com testes automatizados e, depois, com diagnóstico real do E50UG antes de usar o resultado para qualquer alteração de configuração.
