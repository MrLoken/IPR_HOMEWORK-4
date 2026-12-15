# Запуск ДЗ-4

Вся инфраструктура создаётся через Terraform: сеть, подсеть, административная ВМ, две ВМ с HTTP-сервером, группы безопасности и Application Load Balancer.

## Развёртывание

Нужны Terraform, настроенный Yandex Cloud CLI и SSH-ключ.

Из корня репозитория:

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

Вместо `id_ed25519.pub` можно указать свой публичный SSH-ключ. После запуска Terraform выводит IP административной ВМ, внутренних ВМ и балансировщика.

## Проверка

```bash
terraform output
LB_IP=$(terraform output -raw lb_public_ip)
for i in {1..10}; do curl -fsS "http://$LB_IP/"; done
curl -fsS "http://$LB_IP/health"
```

На `/` серверы возвращают свои имена, а на `/health` — ответ с кодом 200. Балансировщик принимает запросы на порту 80, а backend-серверы работают на 8080. У них нет публичных IP. Прямой доступ к порту 8080 закрыт правилами безопасности.

Для проверки SSH нужно использовать приватный ключ, соответствующий публичному ключу при развёртывании, и разрешённый внешний IP. На административной ВМ выполняются `hostname`, `ip -brief address` и попытки прямого подключения к backend на порт 8080. Для проверки отказоустойчивости на одной backend-ВМ останавливается `hw4-web.service`, проверяются ответы балансировщика, затем сервис запускается обратно.

## Удаление

```bash
terraform destroy
```

Приватные ключи, файлы состояния Terraform и планы в репозиторий не добавляются.
