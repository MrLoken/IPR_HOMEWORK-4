# как запустить

через Terraform создаётся сеть, подсеть, админская ВМ, две ВМ с сервером, группы безопасности и балансировщик

## запуск

нужны Terraform, настроенный yc и SSH ключ

из корня проекта:

```bash
cd solution
export YC_TOKEN="$(yc iam create-token)"
export TF_VAR_cloud_id="..."
export TF_VAR_folder_id="..."
export TF_VAR_ssh_public_key="$(cat ~/.ssh/id_ed25519.pub)"
export TF_VAR_admin_cidr="$(curl -4fsS https://checkip.amazonaws.com)/32"

terraform init
terraform plan -out hw4.tfplan
terraform apply hw4.tfplan
```

вместо id_ed25519.pub можно указать свой публичный ключ

после запуска Terraform выводит IP машин и балансировщика

## проверка

```bash
terraform output
LB_IP=$(terraform output -raw lb_public_ip)
for i in {1..10}; do curl -fsS "http://$LB_IP/"; done
curl -fsS "http://$LB_IP/health"
```

на / сервер возвращает имя ВМ, на /health возвращает 200

балансировщик принимает запросы на 80 порту, а сами серверы работают на 8080. у них нет публичных IP и напрямую на 8080 попасть нельзя

для SSH нужен приватный ключ от того публичного ключа который указали при запуске. ещё надо чтобы текущий IP был разрешён в группе безопасности

на админской ВМ проверяем hostname и ip -brief address, потом пробуем обратиться напрямую к обеим ВМ на 8080

для проверки балансировщика останавливаем hw4-web.service на одной ВМ, делаем несколько запросов и потом запускаем сервис обратно

## удаление

```bash
terraform destroy
```

ключи, tfstate и планы в репозиторий не добавляю
