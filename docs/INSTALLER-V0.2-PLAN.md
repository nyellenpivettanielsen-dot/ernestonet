# ErnestoNet Setup 0.2 — pacote Windows com Container ARMv5

## Regra de distribuição

Toda compilação distribuída do ErnestoNet Setup deve conter o executável Windows e, dentro dele, o arquivo Docker-archive TAR do serviço correspondente à mesma versão, para `linux/arm/v5`, mais o manifesto JSON com SHA-256 e commit de origem. O usuário final recebe um único `ErnestoNet.Setup.exe`; não precisa procurar nem baixar o Container separadamente.

O pipeline gera o TAR a partir de `local-service/Dockerfile` usando Buildx para ARMv5, converte OCI para Docker archive compatível com a importação Container do RouterOS, calcula SHA-256 e injeta o TAR e o manifesto como EmbeddedResource no EXE. A compilação falha se os arquivos não estiverem presentes. O código `ContainerBundle` confere plataforma, nome e hash antes de extrair o pacote para staging.

## O que o instalador completo deverá fazer

1. Conectar ao RouterOS por HTTPS com TLS validado e credenciais fornecidas pelo proprietário.
2. Coletar inventário allowlist de hardware, versão, armazenamento, Container, mounts, interfaces, bridges, endereços, rotas, DHCP, DNS, firewall, NAT, HotSpot, certificados e WireGuard.
3. Detectar e preservar o Container existente. Se estiver íntegro e corresponder à versão/pacote, reutilizar. Se estiver ausente, desatualizado ou inconsistente, mostrar o plano e exigir confirmação e backup restaurável antes de qualquer substituição. Nunca sobrescrever root-dir ou dados persistentes silenciosamente.
4. Avaliar armazenamento interno e externo. USB/SSD é opcional; nenhuma unidade será formatada/migrada automaticamente. Só continuar com um perfil aprovado por espaço, filesystem, I/O, persistência, reboot e recuperação.
5. Fazer backup export + binário e uma cópia independente no computador; conferir hash e legibilidade.
6. Mostrar plano CREATE/REUSE/ADJUST/PRESERVE/BLOCK e pedir confirmação.
7. Extrair o Container embutido para staging local, verificar SHA-256 e transferi-lo por canal autenticado e seguro para o roteador. A importação do TAR só ocorre quando realmente necessária e após aprovação.
8. Aplicar configuração RouterOS idempotente: rede apenas se ausente/compatível, usuário REST de escopo restrito, certificados, mounts, envlists, Container, DNS, HotSpot, Walled Garden, regras firewall e WireGuard.
9. Fazer health checks, testar reinício/persistência e gerar relatório sanitizado.
10. Abrir o painel owner para configurar credenciais de gateways e concluir homologação sandbox.

## Container que já existe no E50UG

O Container `ernestonet` é considerado recurso preexistente. O instalador não deve importá-lo por cima, apagá-lo ou recriá-lo automaticamente. Primeiro compara versão/imagem, root-dir, interface, mounts, envlists, status e health endpoint. Se estiver correto, REUSE. Atualização exige backup independente, confirmação, staging e plano de retorno.

## Limite desta entrega

Esta alteração prepara o empacotamento: pipeline constrói o TAR ARMv5, calcula manifesto/hash e embute ambos no EXE Windows; o código de verificação/extracção foi adicionado. Isso **não significa que o EXE já instala no MikroTik**. A GUI atual continua somente GET. Ainda faltam integrar o inventário tipado, backup/restore, transferência autenticada do TAR, comandos REST/RSC controlados, checkpoints/rollback, ligação do avaliador à GUI e homologação física. O artefato só deve ser rotulado como prévia até essas etapas passarem.
