# Execute somente depois de confirmar no painel que owner e Ernestoteste foram criados.
# Remove senhas temporárias do envlist do RouterOS; não altera o banco local.
:local envList "ERNESTONET_ENV"
:local bootstrapKeys {"BOOTSTRAP_OWNER_PASSWORD";"BOOTSTRAP_TEST_USERNAME";"BOOTSTRAP_TEST_PHONE";"BOOTSTRAP_TEST_EMAIL";"BOOTSTRAP_TEST_PASSWORD"}
:foreach key in=$bootstrapKeys do={
    :local ids [/container envs find where list=$envList and key=$key]
    :foreach id in=$ids do={ /container envs remove $id }
}
:put "Segredos temporários de bootstrap removidos do envlist. As contas e senhas cifradas permanecem no banco local."
