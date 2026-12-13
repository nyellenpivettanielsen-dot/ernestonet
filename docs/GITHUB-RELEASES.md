# GitHub Releases — ErnestoNet ARMv5

## Última pré-release publicada

- Release: [ErnestoNet Candidate 993](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/tag/candidate-993-6bc5b0d).
- Commit de origem: `6bc5b0d08a356263d6e890d5e1b5684e49d9f5a7`.
- Execução CI: [#993 — concluída com sucesso](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/actions/runs/49174158788).
- TAR: 6.794.240 bytes; SHA-256: `d1715fcb994c81e8d942ca3c92aa250c3f6cc0a5e247b677e8a32cbeb964769c`.

## Publicação automática de candidatos

Cada push que conclui com sucesso o workflow `local-service-ci` na branch
`fix/e50ug-local-tar-routeros-7208` publica uma GitHub Pre-release.

Cada publicação recebe uma tag imutável no formato
`candidate-<run_number>-<short_sha>` e inclui:

- `hotspot-pix-armv5.tar`: Docker archive para linux/arm/v5;
- `SHA256SUMS.txt`: checksum SHA-256 do TAR;
- `INSTALL-RELEASE.md`: instruções e avisos de instalação.

Pull requests e pushes em outras branches não publicam Releases. A publicação
só ocorre depois de todos os testes e da geração do TAR concluírem com sucesso.

## Instalação e segurança

A release é sempre marcada como pré-lançamento. Não significa homologação
física nem autorização para aceitar pagamentos reais. Antes de instalar:

1. Baixe o TAR, o checksum e as instruções da mesma Release.
2. Execute `sha256sum -c SHA256SUMS.txt`.
3. Faça e verifique backup externo do RouterOS e dos dados no USB.
4. Leia `docs/DEPLOYMENT.md` e siga a sequência específica para o E50UG.
5. Não substitua o Container existente nem o diretório
   `usb1-part1/ernestonet/rootfs-v2` sem plano de rollback aprovado.

A Release estável deverá ser criada separadamente, após aprovação dos testes
em hardware descritos em `docs/ACCEPTANCE-TESTS.md`. Não há promoção
automática de candidatos para estável.
