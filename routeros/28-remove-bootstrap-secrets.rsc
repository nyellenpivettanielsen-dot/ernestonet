# Execute somente depois de confirmar no painel que owner e Ernestoteste foram criados.
# Remove senhas temporárias do envlist do RouterOS; não altera o banco local.
:local envList "ERNESTONET_ENV"
:local bootstrapKeys {"BOOTSTRAP_OWNER_PASSWORD";"BOOTSTRAP_TEST_USERNAME";"BOOTSTRAP_TEST_PHONE";"BOOTSTRAP_TEST_EMAIL";"BOOTSTRAP_TEST_PASSWORD"}
:foreach key in=$bootstrapKeys do={
    :local ids [/container envs find where list=$envList and key=$key]
    :foreach id in=$ids do={ /container envs remove $id }
}
# Os dois templates podem conter chaves/senhas digitadas localmente; apague as cópias editadas.
:local secretFiles {"usb1-part1/ernestonet/scripts/18-create-local-container-template.rsc";"usb1-part1/ernestonet/scripts/14-export-api-cert-template.rsc"}
:foreach path in=$secretFiles do={
    :local ids [/file find where name=$path]
    :foreach id in=$ids do={ /file remove $id }
}
:put "Segredos temporários removidos do envlist e os templates locais com segredos foram apagados. As contas e senhas cifradas permanecem no banco local."
