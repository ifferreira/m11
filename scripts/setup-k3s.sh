#!/bin/bash

set -e

NAMESPACE="php-hpa-demo"

echo "🚀 Configurando cluster k3s para demonstração HPA"
echo "==============================================="

if [[ $EUID -ne 0 ]]; then
    echo "❗ Este script precisa de privilégios sudo para instalar k3s"
    echo "   Executando novamente com sudo..."
    exec sudo "$0" "$@"
fi

if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl não está instalado. Instalando kubectl..."
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
    rm kubectl
fi

if ! docker info &> /dev/null; then
    echo "❌ Docker não está em execução. Por favor inicie o Docker primeiro."
    exit 1
fi

if systemctl is-active --quiet k3s; then
    echo "🗑️  Desinstalando k3s existente..."
    /usr/local/bin/k3s-uninstall.sh || true
fi

echo "🏗️  Instalando cluster k3s..."
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--write-kubeconfig-mode 644 --disable traefik" sh -

echo "⚙️  Configurando kubeconfig..."
mkdir -p ~/.kube
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown "$SUDO_USER":"$SUDO_USER" ~/.kube/config || chown "$(whoami)":"$(whoami)" ~/.kube/config

echo "⏳ Aguardando cluster k3s ficar pronto..."
kubectl wait --for=condition=ready nodes --all --timeout=300s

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

echo "🎯 Construindo imagem Docker..."
cd "$(dirname "$0")/.."
docker build -t php-hpa-demo:latest .

echo "📦 Importando imagem para k3s..."
docker save php-hpa-demo:latest -o /tmp/php-hpa-demo.tar
sudo k3s ctr images import /tmp/php-hpa-demo.tar
rm /tmp/php-hpa-demo.tar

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

NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')

echo ""
echo "✅ Configuração do cluster k3s concluída!"
echo ""
echo "📋 Próximos passos:"
echo "1. Acessar aplicação externamente: http://$NODE_IP:30080"
echo "2. Ou usar port-forward: kubectl port-forward -n $NAMESPACE svc/php-apache-service 8080:80"
echo "3. Testar endpoint: curl http://localhost:8080/health.php"
echo "4. Executar testes de carga: ./scripts/load-test.sh"
echo "5. Monitorar HPA: ./scripts/monitor-hpa.sh"
echo "6. Verificar cluster: kubectl get nodes"
echo "7. Limpeza: sudo /usr/local/bin/k3s-uninstall.sh"
echo ""
echo "🎉 Bons testes!"