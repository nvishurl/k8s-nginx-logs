# k8s-nginx-logs

Практична робота №6, варіант 5: перегляд логів пода nginx у Kubernetes (Minikube).

## Файли

- `deployment.yaml` - Deployment `myapp` з однією реплікою nginx
- `service.yaml` - Service типу NodePort
- `run_demo.bat` - завантаження Minikube і kubectl (якщо їх немає) та запуск усіх команд зі звіту
- `shot.ps1` - збереження скріншотів
- `screenshots/` - скріншоти виконання

## Запуск

Потрібен Docker Desktop. Запустити `run_demo.bat` або виконати команди вручну:

```
minikube start --driver=docker
kubectl apply -f deployment.yaml -f service.yaml
kubectl get pods
kubectl logs <ім'я-пода>
minikube service myapp --url
kubectl logs <ім'я-пода> --tail=6
minikube stop
```
