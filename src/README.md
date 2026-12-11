# ЛР-7. IaC + CI/CD GitOps: Terraform и Argo CD

* **StudentID:** 230244
* **GitHub username:** toxiic-peach
* **Вариант:** 31
* **Slug:** 230244-v31
* **Дата:** 11.12.2026
* **Рабочий репозиторий:** https://github.com/toxiic-peach/rsiot_gitops_lab7
* **ОС:** Windows 10 22H2
* **Docker:** 29.10.1 (Docker Desktop 4.102.0)
* **kubectl:** v1.34.x
* **kind:** v0.33.0, кластер `kind-gitops-lab` (Kubernetes v1.37.0)
* **Terraform:** v1.17.3 (провайдер `hashicorp/kubernetes` ~> 2.30)
* **Argo CD:** v3.6.6

## Параметры варианта

Инструмент IaC — **Terraform**, приложение **telemetry**, namespace **gitops31**, порт **8111**, реплик **3**.

## Структура

```text
src/
├── README.md
├── terraform/          # HCL: namespace gitops31 + ConfigMap параметров варианта
│   ├── versions.tf
│   ├── main.tf
│   ├── .gitignore
│   └── *.txt           # plan/apply и drift-эксперимент
├── app/                # копия кода приложения из рабочего репозитория (app/)
├── infra/              # копия Deployment + Service (infra/)
├── argocd/
│   └── application.yaml
├── ci/
│   ├── ci.yml          # копия .github/workflows/ci.yml
│   └── gitops-evidence.yml  # workflow с воспроизведением self-heal/revert
└── logs/
    ├── selfheal.txt
    ├── revert.txt
    ├── fullpath.txt
    └── drift.txt
```

Рабочий репозиторий:

```text
app/                    # Python-сервис telemetry + тесты
infra/                  # Deployment (3 реплики) + Service
.github/workflows/ci.yml
.github/workflows/gitops-evidence.yml
demo-infra/             # манифесты демо-приложения для первого автосинка
demo-application.yaml
```

## Запуск

```powershell
kind create cluster --name gitops-lab
cd lab7/src/terraform
terraform init
terraform plan
terraform apply -auto-approve

kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts -f argo-install.yaml
kubectl apply -f ../argocd/application.yaml
kubectl -n argocd get application telemetry
```

Argo CD UI (port-forward):

```powershell
kubectl -n argocd port-forward svc/argocd-server 8080:80
# логин admin, пароль:
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}"
```

## CI

`.github/workflows/ci.yml`: тесты, сборка образа `ghcr.io/toxiic-peach/rsiot-telemetry:<github.sha>`, push в GHCR по `GITHUB_TOKEN`, коммит бота с бампом тега в `infra/deployment.yaml`. Фильтр `paths: app/**` не зацикливает конвейер. Образ приватный, поэтому в Deployment указан `imagePullSecrets: ghcr-pull`; сам секрет создаётся в namespace `gitops31` из `GITHUB_TOKEN`.

## Воспроизведение экспериментов

`.github/workflows/gitops-evidence.yml` (workflow_dispatch) поднимает kind, ставит Terraform и Argo CD, выполняет plan/apply/drift, ждёт `Synced / Healthy`, удаляет Deployment для проверки self-heal и переключает `targetRevision` на коммиты `bad change` и `git revert`, фиксируя состояние в логах.

## Артефакты (`logs/`)

| Файл | Что подтверждает |
| --- | --- |
| `selfheal.txt` | удаление Deployment руками — Argo CD вернул его |
| `revert.txt` | плохой коммит (`replicas: 0`) и откат через `git revert` |
| `fullpath.txt` | CI success → коммит бота → Argo sync → `release: 1.1.0` |
| `drift.txt` | Terraform увидел ручную правку ConfigMap и вернул её |
