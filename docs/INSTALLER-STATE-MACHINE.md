# Especificação do instalador retomável ErnestoNet

## Objetivo

Transformar a instalação assistida em fluxo verificável, retomável e seguro. Esta especificação não é script para importar no MikroTik e não autoriza alterações físicas.

## Estados

1. preflight: identificar modelo, RouterOS, arquitetura, recursos, serviços e topologia; somente leitura.
2. architecture-approved: confirmar que a estratégia de runtime foi aprovada para este hardware. Não inferir aprovação apenas pelo espaço livre.
3. backup-verified: confirmar backup independente e restauração demonstrada.
4. hotspot-profile: criar/validar perfil comercial sem sobrescrever métodos de login existentes.
5. time-sync: validar NTP e relógio.
6. storage-approved: comprovar espaço, I/O, persistência e recuperação no armazenamento aprovado.
7. certificates: emitir/reutilizar certificados, validar cadeia e preservar chaves anteriores até validar as novas.
8. portal-staged: transferir todos os arquivos para diretório temporário; validar presença e SHA-256 antes de alterar html-directory.
9. backend-prepared: configurar segredos localmente, mounts e serviço sem substituir Container/rootfs existentes.
10. network-validated: validar LAN/WAN, NAT, firewall, DNS, HotSpot e VPN sem recriar recursos existentes.
11. service-healthy: confirmar health check, TLS e comunicação RouterOS REST restrita.
12. acceptance-passed: executar testes de cadastro, pagamento sandbox, provisionamento, expiração, recuperação e backup.

## Regras de checkpoint

- O arquivo de estado contém apenas versão do esquema, nomes das etapas, estado e timestamps; nunca credenciais, tokens, telefone, chaves ou payloads.
- Um checkpoint só muda para done depois de verificar o estado real após a operação.
- Valores permitidos: pending, running, done, blocked, failed.
- Cada etapa deve ser idempotente ou detectar divergência e parar. Não sobrescrever divergências automaticamente.
- Falha não autoriza rollback destrutivo automático. Preservar a última configuração válida.
- Reexecução retoma a primeira etapa não concluída e revalida etapas anteriores críticas.
- Assets devem ser fixados por release/tag imutável e SHA-256; nunca baixar scripts operacionais de branch mutável.
- Portal só muda para produção depois de staging integral e verificação de todos os arquivos.
- O instalador imprime o que foi feito, preservado, bloqueado e o próximo passo.

## Bloqueadores conhecidos

- A NAND do E50UG ainda não foi comprovada como adequada para Container/runtime.
- O runtime USB ext4 da PR #7 viola a condição USB opcional para backup.
- O serviço nativo RouterOS não oferece, conforme documentação consultada, endpoints de aplicação dinâmicos para substituir o backend.
- A transferência completa e atômica do portal ainda precisa ser implementada e testada.
- Certificados, WireGuard, WAN/CGNAT e gateways exigem homologação no equipamento.

Nenhum bloqueador pode ser removido por checkpoint ou teste estático de CI.

## Seleção de armazenamento (obrigatória)

Antes de storage-approved, executar storage-discovery e storage-profile-selected:
- Detectar armazenamento interno e todos os discos externos montados.
- Oferecer auto, internal e external; armazenar somente a escolha e medições não sensíveis.
- Internal exige margem para rootfs descompactado, dados, staging A/B, logs e reserva do RouterOS, além de persistência/reboot/restore aprovados.
- External exige filesystem suportado, espaço, throughput/IOPS, estabilidade e montagem no boot aprovados.
- Auto escolhe somente entre perfis que passaram todos os critérios e mostra a justificativa; nunca faz fallback silencioso.
- Se o perfil escolhido falhar, oferecer o outro perfil detectado. Se nenhum passar, encerrar preflight sem alterações destrutivas; o produto continua suportando ambos em hardware compatível.
- Registrar perfil, paths, versão do pacote e medições; nunca armazenar credenciais ou segredos no checkpoint.
