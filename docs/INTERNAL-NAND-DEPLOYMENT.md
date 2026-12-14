# Documento substituído

Este guia contém procedimentos antigos e contraditórios (incluindo caminhos, montagem de volumes e cópia do portal). **Não execute nenhum comando deste arquivo.**

Use exclusivamente a documentação atual:
- `docs/ARCHITECTURE-DECISION.md`: decisão de arquitetura e limites da NAND.
- `docs/DEPLOYMENT.md`: sequência de implantação controlada.
- `docs/ONE-CLICK-INSTALLER.md`: bootstrap pelo Terminal do RouterOS.
- `docs/USB-RUNTIME-AND-BACKUP-PLAN.md`: runtime interno experimental e mídia removível opcional.

Regra vigente: o runtime pretendido fica na flash interna do MikroTik; USB/microSD não é requisito de funcionamento. Container na NAND permanece bloqueado por padrão até homologação física de espaço, desempenho, desgaste, persistência e recuperação. O backup automático também permanece bloqueado até teste real de cópia e restauração.

A instalação completa em uma única importação ainda não está pronta: configuração de rede, confirmação física do device-mode, segredos, certificados, publicação da imagem e homologação continuam sendo etapas explícitas. Não aceite pagamentos reais antes dos testes de aceitação.
