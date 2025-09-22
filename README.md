# Demonstração do HPA (Horizontal Pod Autoscaler) do Kubernetes

Projeto demonstrando o Horizontal Pod Autoscaler (HPA) do Kubernetes com aplicação PHP/Apache e escalonamento automático baseado em métricas de CPU e memória.

## 📋 Visão Geral

- Aplicação PHP/Apache com consumo configurável de recursos
- Horizontal Pod Autoscaler com escalonamento baseado em CPU e memória
- Ferramentas de teste de carga para demonstrar autoescalamento
- Monitoramento e análise de métricas
- Suporte para Kind, Minikube e k3s

## 🏗️ Arquitetura

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│ Testador Carga  │───▶│  Service (LB)   │───▶│   Pods PHP      │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                │                        ▲
                                ▼                        │
┌─────────────────┐    ┌─────────────────┐               │
│ Servidor Métr.  │◀───│      HPA        │───────────────┘
└─────────────────┘    └─────────────────┘
```

## 📁 Estrutura

```
horizontal-pod-autoscaling/
├── app/
│   ├── index.php
│   └── health.php
├── k8s/
│   ├── namespace.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   └── hpa.yaml
├── scripts/
│   ├── setup-kind.sh
│   ├── setup-minikube.sh
│   ├── setup-k3s.sh
│   ├── load-test.sh
│   ├── monitor-hpa.sh
│   └── cleanup.sh
├── Dockerfile
├── Makefile
├── QUICK_START.md
├── METRICS_ANALYSIS.md
└── README.md
```

## 🚀 Uso

### Kind (Recomendado)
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

### Comandos Make
```bash
make setup-kind
make load-test
make monitor
make clean
```

## 📋 Pré-requisitos

- Docker
- kubectl
- Kind, Minikube ou k3s

### Instalação

**macOS:**
```bash
brew install kubectl kind minikube
```

**Linux:**
```bash
curl -fsSL https://get.docker.com | sh
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install kubectl /usr/local/bin/kubectl
curl -Lo kind https://kind.sigs.k8s.io/dl/v0.20.0/kind-linux-amd64
chmod +x kind && sudo mv kind /usr/local/bin/
```

## 🧪 Testes

### Teste Manual
```bash
kubectl port-forward -n php-hpa-demo svc/php-apache-service 8080:80
curl http://localhost:8080/health.php
curl "http://localhost:8080/?cpu=2&memory=50"
```

### Monitoramento
```bash
kubectl get hpa -n php-hpa-demo --watch
kubectl top pods -n php-hpa-demo
```

## 📊 Configuração HPA

- Min réplicas: 2
- Max réplicas: 10
- CPU target: 50%
- Memória target: 70%
- Estabilização up: 60s
- Estabilização down: 300s

## 🧹 Limpeza

```bash
./scripts/cleanup.sh
```

