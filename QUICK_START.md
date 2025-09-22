# Guia Rápido - HPA

## 🚀 Uso Rápido

### Kind
```bash
./scripts/setup-kind.sh
./scripts/load-test.sh
./scripts/monitor-hpa.sh
```

### Minikube
```bash
./scripts/setup-minikube.sh
./scripts/load-test.sh
./scripts/monitor-hpa.sh
```

### k3s
```bash
./scripts/setup-k3s.sh
./scripts/load-test.sh
./scripts/monitor-hpa.sh
```

## 🧪 Testes

```bash
kubectl port-forward -n php-hpa-demo svc/php-apache-service 8080:80
curl http://localhost:8080/health.php
curl "http://localhost:8080/?cpu=1"
curl "http://localhost:8080/?memory=50"
curl "http://localhost:8080/?cpu=2&memory=100"
```

## 📊 Monitoramento

```bash
kubectl get hpa -n php-hpa-demo --watch
kubectl get pods -n php-hpa-demo --watch
kubectl top pods -n php-hpa-demo
```

## 🧹 Limpeza

```bash
./scripts/cleanup.sh
```




