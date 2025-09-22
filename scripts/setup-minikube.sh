#!/bin/bash

set -e

NAMESPACE="php-hpa-demo"

echo "🚀 Configurando cluster Minikube para demonstração HPA"
echo "====================================================="

if ! command -v minikube &> /dev/null; then
    echo "❌ Minikube não está instalado. Por favor instale primeiro:"
    echo "   macOS: brew install minikube"
    echo "   Linux: curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64"
    exit 1
fi

if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl não está instalado. Por favor instale primeiro:"
    echo "   macOS: brew install kubectl"
    echo "   Linux: https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/"
    exit 1
fi

if ! docker info &> /dev/null; then
    echo "❌ Docker não está em execução. Por favor inicie o Docker primeiro."
    exit 1
fi

if minikube status &> /dev/null; then
    echo "🗑️  Deletando cluster Minikube existente..."
    minikube delete
fi

echo "🏗️  Iniciando cluster Minikube com configurações otimizadas para HPA..."
minikube start \
    --driver=docker \
    --nodes=3 \
    --memory=4096 \
    --cpus=4 \
    --disk-size=10g \
    --kubernetes-version=stable

echo "🔌 Habilitando addons necessários..."
minikube addons enable metrics-server
minikube addons enable ingress

echo "⏳ Aguardando cluster ficar pronto..."
kubectl wait --for=condition=ready nodes --all --timeout=300s

echo "📊 Verificando servidor de métricas..."
kubectl wait --for=condition=available --timeout=300s deployment/metrics-server -n kube-system

echo "🎯 Construindo imagem Docker no daemon Docker do Minikube..."
cd "$(dirname "$0")/.."
eval $(minikube docker-env)
docker build -t php-hpa-demo:latest .

echo "☸️  Aplicando manifestos Kubernetes..."
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl apply -f k8s/hpa.yaml

echo "⏳ Aguardando deployment da aplicação ficar pronto..."
kubectl wait --for=condition=available --timeout=300s deployment/php-apache-app -n $NAMESPACE

echo "🔍 Obtendo informações do serviço..."
SERVICE_URL=$(minikube service php-apache-nodeport -n $NAMESPACE --url)

echo "🔍 Verificando deployment..."
kubectl get all -n $NAMESPACE
echo ""
kubectl get hpa -n $NAMESPACE

echo ""
echo "✅ Configuração do cluster Minikube concluída!"
echo ""
echo "📋 Próximos passos:"
echo "1. Acessar aplicação externamente: $SERVICE_URL"
echo "2. Ou usar port-forward: kubectl port-forward -n $NAMESPACE svc/php-apache-service 8080:80"
echo "3. Testar endpoint: curl http://localhost:8080/health.php"
echo "4. Executar testes de carga: ./scripts/load-test.sh"
echo "5. Monitorar HPA: ./scripts/monitor-hpa.sh" 
echo "6. Dashboard do Minikube: minikube dashboard"
echo "7. Limpeza: ./scripts/cleanup.sh"
echo ""
echo "🎉 Bons testes!"