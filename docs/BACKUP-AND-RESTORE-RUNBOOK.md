# ErnestoNet — procedimento de backup e restauração

**Uso:** preparação e janela de manutenção. Este procedimento não é executado automaticamente pelo bootstrap atual.

## Antes de começar

- Conectar localmente pelo WinBox.
- Confirmar que o USB correto está montado e que há espaço suficiente.
- Conferir data/hora, modelo e versão do RouterOS.
- Não sobrescrever arquivos de backup existentes.
- Avisar que o backup binário contém informações sensíveis. Guardar em local criptografado e com acesso restrito.

## Captura manual inicial

No Terminal do WinBox, execute os comandos individualmente e confira cada resposta:

```routeros
/system resource print
/system routerboard print
/disk print detail
/file print detail
```

Escolha um nome novo e exclusivo para esta sessão de backup. Não reutilize um nome que já apareça em `/file print`.

Exemplo de nomes (substitua o identificador por data/hora real e confirme que não existem):

```routeros
/system backup save name=usb1-part1/ernestonet-backup-IDENTIFICADOR
/export show-sensitive=no file=usb1-part1/ernestonet-export-IDENTIFICADOR
```

Se o RouterOS rejeitar o caminho com diretório, use um nome simples na raiz de Files e mova o arquivo pelo WinBox para o USB somente depois de confirmar o comportamento da versão instalada. Não continue após erro.

## Verificação obrigatória

1. Execute `/file print detail` e confirme que os dois arquivos foram criados e têm tamanho diferente de zero.
2. No WinBox > Files, confira os nomes, tamanhos e datas.
3. Baixe os dois arquivos para um computador seguro.
4. Registre versão RouterOS, modelo, data, responsável e local da cópia externa.
5. Não envie os arquivos para issues, PRs, chats públicos ou repositório Git.

## Restauração

A restauração de backup binário pode substituir a configuração atual e reiniciar o roteador. **Não execute em produção como teste.**

- Faça o ensaio em um E50UG de laboratório ou equipamento equivalente, com acesso físico e janela de manutenção.
- Confirme compatibilidade da versão RouterOS.
- Restaure conforme a documentação oficial da versão instalada.
- Verifique acesso local, WAN, LAN, DHCP, firewall, HotSpot e serviços essenciais após reinicialização.
- Guarde evidências do resultado e registre qualquer diferença.

O export textual é útil para auditoria e reconstrução seletiva, mas não substitui o backup binário e não prova que a restauração funcionará.

## Critério de aceite

O item “Backup e restauração comprovados” só muda para concluído quando houver:
- backup binário criado;
- export textual criado;
- cópia externa verificada;
- ensaio de restauração bem-sucedido;
- checklist de serviços pós-restauração aprovado.

Até lá, classifique como **preparado, ainda não comprovado**.
