# ErnestoNet Setup for Windows

## Escopo da prévia 0.1.0

Aplicação WinForms/.NET 8 para Windows 10/11, com interface em português. Esta versão é exclusivamente de diagnóstico:

- Conexão RouterOS REST somente por HTTPS, com validação padrão de certificado e hostname.
- Inventário por GET, sem alterações no roteador.
- Relatório sanitizado com allow-list de campos e exportação local em TXT.
- Credenciais solicitadas durante a execução; senha removida do campo após a consulta.
- Preferência de armazenamento Automático / Interno / Externo registrada apenas para planejamento.

**Não é um instalador de produção.** Não gera bootstrap, não envia comandos, não transfere arquivos, não instala Container, não configura rede/HotSpot/WireGuard, não executa backup/rollback e não habilita pagamentos. A escolha de armazenamento nesta versão não mede nem provisiona mídia.

## Build local

Com .NET 8 SDK no Windows:

```powershell
dotnet publish installer/windows/ErnestoNet.Setup.csproj -c Release -r win-x64 --self-contained true
```

Executável em:
`installer/windows/bin/Release/net8.0-windows/win-x64/publish/`

## Requisitos de conexão

O serviço REST do RouterOS precisa estar previamente habilitado em HTTPS e acessível pelo computador. O certificado apresentado precisa ser confiável pelo Windows e corresponder ao nome DNS/IP utilizado. A prévia não ignora erros TLS. Não desative a validação de certificado nem exponha a administração do roteador na WAN para fazer o teste.

## Artefato CI para avaliação

- Execução validada: [GitHub Actions #49273813566](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/actions/runs/49273813566)
- Artefato: `ErnestoNet-Setup-preview-win-x64`
- Retenção informada pelo GitHub: até 28/12/2026.
- SHA-256 do ZIP do artefato: `0edf1706b1df5a45966f8be96fe850071cffcce4252afd0e7411484a5e43c253`.

O arquivo é uma prévia sem assinatura digital. Baixe somente do workflow oficial e confira o hash após obter o ZIP. Não use em ambiente de produção nem informe credenciais em computador não confiável. A publicação da prévia em GitHub Releases é controlada por uma etapa específica do CI, habilitada apenas enquanto a PR #12 recebe explicitamente a etiqueta de revisão `enhancement`; após publicar, o CI remove essa etiqueta para evitar novas publicações automáticas. A release inclui o executável e o manifesto SHA-256 e permanece marcada como diagnóstico, nunca como versão de produção.

## Meta do instalador completo

O produto final deverá minimizar a intervenção do cliente: abrir o assistente, conectar e autenticar, revisar diagnóstico/backup/plano e confirmar a instalação. No máximo um bootstrap autenticado poderá ser necessário quando o canal seguro ainda não estiver habilitado. Depois disso, as fases de instalação deverão ser automáticas, com preservação da configuração, checkpoints, validação e rollback.

A implementação ainda precisa cobrir descoberta da topologia, plano de mudanças, backup verificável, download imutável, integridade/assinatura, runtime aprovado, staging atômico, certificados, HotSpot, portal, backend, WireGuard, health checks e recuperação. Nenhuma etapa deverá contornar autenticação ou abrir serviços administrativos na WAN.

## Perfis de armazenamento

O produto terá:
- **Interno:** sem USB, permitido apenas se capacidade, margem para atualizações, I/O, persistência, reboot e recuperação forem aprovados no modelo/versão.
- **Externo:** USB ou SSD compatível, de qualquer fabricante/modelo que passe nos testes de filesystem, espaço, desempenho, estabilidade, montagem no boot e recuperação.

Não existe exigência de marca Kingston nem de outro fabricante. Capacidade nominal ou marca não substituem medições. O instalador não deve formatar, apagar ou mover dados sem plano, backup verificado e confirmação explícita.

Consulte [Perfis de armazenamento](../../docs/STORAGE-PROFILES.md) e [roteiro de implementação sem hardware](../../docs/OFFLINE-IMPLEMENTATION-ROADMAP.md).
