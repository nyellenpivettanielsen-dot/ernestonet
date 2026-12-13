# Implantação ErnestoNet — aviso de migração nativa

> **Este documento descreve a implantação antiga baseada em Container Go. Está obsoleto para o requisito atual e NÃO deve ser seguido para instalar a versão nativa.** Foi mantido como referência histórica para a branch principal.

## Requisito vigente

A versão final deve executar diretamente no MikroTik E50UG / RouterOS 7.20.x, sem Container, VPS ou armazenamento USB/SSD para runtime. O portal pode usar arquivos estáticos no Hotspot; a lógica, persistência, pagamentos e painel ainda precisam ser reimplementados e homologados com segurança.

## Não executar

- Não habilitar Container/device-mode para esta migração.
- Não configurar root-dir/tmpdir de Container.
- Não formatar o Kingston nem qualquer outro disco.
- Não apagar ou substituir arquivos do Hotspot existente.
- Não colar scripts antigos de implantação Container como se fossem compatíveis com a arquitetura nativa.
- Não configurar gateway com credenciais reais antes de existir fluxo server-side seguro e testado.

## Caminho atual

1. Fazer backup/export seguro da configuração e dos arquivos existentes.
2. Medir RouterOS, CPU, RAM e espaço livre da NAND; não assumir que medições antigas continuam válidas.
3. Executar provas de conceito não destrutivas para HTTPS/TLS, JSON, persistência, criptografia e limites de script.
4. Implementar e testar o núcleo nativo de contas, Hotspot e validade.
5. Implementar pagamentos com consulta independente ao gateway e idempotência.
6. Implementar painéis, papéis owner/admin e WireGuard.
7. Rodar a matriz completa de aceitação no E50UG físico.
8. Só então preparar pacote de instalação e procedimento de rollback.

## Estado

Não existe atualmente uma versão nativa completa pronta para instalação. A versão antiga Go/Container permanece preservada na branch principal. Não aceitar pagamentos reais até a migração passar em todos os testes.
