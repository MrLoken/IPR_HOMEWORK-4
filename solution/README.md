# ДЗ-4 — облака (уровень 8)

Конфигурация рассчитана на Yandex Cloud и создаёт собственную сеть `10.44.0.0/24`, админскую Linux VM, две backend VM без публичных IP и внешний Application Load Balancer

## Запуск

```bash
export YC_TOKEN="$(yc iam create-token)"
export TF_VAR_cloud_id="..."
export TF_VAR_folder_id="..."
export TF_VAR_ssh_public_key="$(cat ~/.ssh/hw4-admin.pub)"
export TF_VAR_admin_cidr="$(curl -4fsS https://checkip.amazonaws.com)/32"
terraform init
terraform plan -out hw4.tfplan
terraform apply hw4.tfplan
```

После демонстрации удалить ресурсы командой `terraform destroy`. Приватный SSH-ключ, `terraform.tfstate` и планы не включать в архив

Сервис отвечает на `/health` кодом 200, а на `/` — уникальным hostname backend VM. Backend порт 8080 разрешён только security group балансировщика; SSH разрешён только из admin security group. Поэтому приложение доступно извне только через ALB
