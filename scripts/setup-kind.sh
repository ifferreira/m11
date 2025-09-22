#!/bin/bash

set -e

CLUSTER_NAME="php-hpa-cluster"
NAMESPACE="php-hpa-demo"

echo "🚀 Configurando cluster Kind para demonstração HPA"
echo "================================================="

if ! command -v kind &> /dev/null; then
    echo "❌ Kind não está instalado. Por favor instale primeiro:"
    echo "   macOS: brew install kind"
    echo "   Linux: https://kind.sigs.k8s.io/docs/user/quick-start/#installation"
    exit 1
fi

if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl não está instalado. Por favor instale primeiro:"
    echo "   macOS: brew install kubectl"
    echo "   Linux: https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/"
    exit 1
fi

if kind get clusters | grep -q $CLUSTER_NAME; then
    echo "🗑️  Deletando cluster existente: $CLUSTER_NAME"
    kind delete cluster --name $CLUSTER_NAME
fi

echo "📝 Criando configuração do cluster Kind..."
cat << EOF > /tmp/kind-config.yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: $CLUSTER_NAME
nodes:
- role: control-plane
  kubeadmConfigPatches:
  - |
    kind: InitConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        node-labels: "ingress-ready=true"
  extraPortMappings:
  - containerPort: 30080
    hostPort: 30080
    protocol: TCP
- role: worker
- role: worker
EOF

echo "🏗️  Criando cluster Kind com 3 nodes..."
kind create cluster --config /tmp/kind-config.yaml --wait 300s

echo "🔍 Verificando se o cluster está pronto..."
kubectl cluster-info --context kind-$CLUSTER_NAME
kubectl get nodes

echo "📊 Instalando servidor de métricas..."
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

echo "🔧 Configurando servidor de métricas para desenvolvimento local..."
kubectl patch deployment metrics-server -n kube-system --type='json' -p='[
  {
    "op": "add",
    "path": "/spec/template/spec/containers/0/args/-",
    "value": "--kubelet-insecure-tls"
  },
  {
    "op": "add", 
    "path": "/spec/template/spec/containers/0/args/-",
    "value": "--kubelet-preferred-address-types=InternalIP,ExternalIP,Hostname"
  }
]'

echo "⏳ Aguardando servidor de métricas ficar pronto..."
kubectl wait --for=condition=available --timeout=300s deployment/metrics-server -n kube-system

echo "🎯 Construindo e carregando imagem Docker..."
cd "$(dirname "$0")/.."
docker build -t php-hpa-demo:latest .
kind load docker-image php-hpa-demo:latest --name $CLUSTER_NAME

echo "☸️  Aplicando manifestos Kubernetes..."
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl apply -f k8s/hpa.yaml

echo "⏳ Aguardando deployment da aplicação ficar pronto..."
kubectl wait --for=condition=available --timeout=300s deployment/php-apache-app -n $NAMESPACE

echo "🔍 Verificando deployment..."
kubectl get all -n $NAMESPACE
echo ""
kubectl get hpa -n $NAMESPACE

echo ""
echo "✅ Configuração do cluster Kind concluída!"
echo ""
echo "📋 Próximos passos:"
echo "1. Executar testes de carga: ./scripts/load-test.sh"
echo "2. Monitorar HPA: ./scripts/monitor-hpa.sh"
echo "3. Acessar aplicação: kubectl port-forward -n $NAMESPACE svc/php-apache-service 8080:80"
echo "4. Testar endpoint: curl http://localhost:8080/health.php"
echo "5. Limpeza: ./scripts/cleanup.sh"
echo ""
echo "🎉 Bons testes!"

rm -f /tmp/kind-config.yaml