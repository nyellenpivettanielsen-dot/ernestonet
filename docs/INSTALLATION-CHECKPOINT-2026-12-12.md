# CHECKPOINT HISTÓRICO — 2026-12-12 (não usar como instrução atual)

Este arquivo registra o estado anterior à integração de administração por papéis e à revisão do armazenamento. Ele é mantido apenas como histórico. Para decisões e instalação atuais, consulte:
- README.md
- docs/ARCHITECTURE-DECISION.md
- docs/PRE-INSTALL-READINESS.md
- docs/DEPLOYMENT.md
- docs/USB-RUNTIME-AND-BACKUP-PLAN.md

## Correções posteriores importantes

- O plano passou de 24 horas para **R$ 15,00 por 30 dias corridos**.
- Foram integrados os papéis owner/admin/customer e administradores promovidos com permissões limitadas e acesso gratuito.
- A arquitetura de runtime NAND + USB backup foi substituída por volume externo ext4 aprovado; o Kingston FAT32/USB 2.0 atual não está aprovado para runtime.
- PRs #3, #4 e #5 integraram papéis administrativos, plano de armazenamento externo e templates de implantação.
- O estado mais recente e a validação devem ser consultados diretamente na branch de integração; este checkpoint não representa o HEAD atual.
- CI aprovado não equivale a instalação nem homologação no E50UG físico.

Não execute comandos copiados deste checkpoint.
