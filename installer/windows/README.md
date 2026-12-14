# ErnestoNet Setup for Windows

## Escopo da prévia de desenvolvimento 0.2.0

Aplicação WinForms/.NET 8 para Windows 10/11, com interface em português. Esta prévia faz diagnóstico e permite export opcional da configuração, sem instalar o produto:

- Conexão RouterOS REST somente por HTTPS, com validação padrão de certificado e hostname.
- Inventário por GET, sem alterar configurações.
- Relatório sanitizado com allow-list de campos e exportação local em TXT.
- Export opcional da configuração RouterOS em `.rsc` sem senhas/chaves privadas: cria arquivo temporário no roteador, lê em blocos pela REST HTTPS, calcula SHA-256, salva no PC e tenta remover o temporário.
- Credenciais solicitadas durante a execução; senha removida do campo após a consulta.
- Preferência de armazenamento Automático / Interno / Externo registrada apenas para planejamento.

**Ainda não é um instalador de produção.** Não instala nem atualiza Container, não transfere o pacote Container ao roteador, não configura rede/HotSpot/WireGuard, não executa backup binário nem rollback e não habilita pagamentos. O export `.rsc` é uma operação temporária que cria/lê/remove um arquivo no roteador; não é backup completo, não contém senhas/chaves privadas e não comprova restauração. O export `.rsc` é uma cópia de configuração não sensível; não é backup completo e não comprova restauração. A ação exige permissões REST de escrita/FTP/teste e deve ser executada somente por operador autorizado. A escolha de armazenamento nesta versão não mede nem provisiona mídia. Há uma primeira classe de domínio `StorageAssessment.cs`, com testes automatizados para resultados PASS/FAIL/INCONCLUSIVE, mas ela ainda não está conectada à coleta RouterOS nem à interface gráfica.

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

- **Release:** [ErnestoNet Setup 0.1.0 — diagnóstico](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/tag/setup-preview-0.1.0-122).
- **Executável:** [ErnestoNet.Setup.exe](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/setup-preview-0.1.0-122/ErnestoNet.Setup.exe).
- **Manifesto de integridade:** [SHA256SUMS.txt](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/setup-preview-0.1.0-122/SHA256SUMS.txt).
- **CI:** [execução #49276795983](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/actions/runs/49276795983).

O arquivo é uma prévia sem assinatura digital. Baixe somente do workflow oficial e confira o hash após obter o ZIP. Não use em ambiente de produção nem informe credenciais em computador não confiável. A publicação da prévia em GitHub Releases é controlada por uma etapa específica do CI e só ocorre em um push cujo título de commit contenha `[publish-preview]`. A release inclui o executável e o manifesto SHA-256 e permanece marcada como diagnóstico, nunca como versão de produção.

## Meta do instalador completo

O produto final deverá minimizar a intervenção do cliente: abrir o assistente, conectar e autenticar, revisar diagnóstico/backup/plano e confirmar a instalação. No máximo um bootstrap autenticado poderá ser necessário quando o canal seguro ainda não estiver habilitado. Depois disso, as fases de instalação deverão ser automáticas, com preservação da configuração, checkpoints, validação e rollback.

A implementação ainda precisa cobrir descoberta da topologia, plano de mudanças, backup verificável, download imutável, integridade/assinatura, runtime aprovado, staging atômico, certificados, HotSpot, portal, backend, WireGuard, health checks e recuperação. Nenhuma etapa deverá contornar autenticação ou abrir serviços administrativos na WAN.

## Perfis de armazenamento

O produto terá:
- **Interno:** sem USB, permitido apenas se capacidade, margem para atualizações, I/O, persistência, reboot e recuperação forem aprovados no modelo/versão.
- **Externo:** USB ou SSD compatível, de qualquer fabricante/modelo que passe nos testes de filesystem, espaço, desempenho, estabilidade, montagem no boot e recuperação.

Não existe exigência de marca Kingston nem de outro fabricante. Capacidade nominal ou marca não substituem medições. O instalador não deve formatar, apagar ou mover dados sem plano, backup verificado e confirmação explícita.

Consulte [Perfis de armazenamento](../../docs/STORAGE-PROFILES.md) e [roteiro de implementação sem hardware](../../docs/OFFLINE-IMPLEMENTATION-ROADMAP.md).
