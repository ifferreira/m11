#!/bin/bash

set -e

echo "🧹 Script de Limpeza para Demonstração HPA"
echo "======================================="

cleanup_kind() {
    CLUSTER_NAME="php-hpa-cluster"
    echo "🗑️  Limpando cluster Kind: $CLUSTER_NAME"
    
    if kind get clusters | grep -q $CLUSTER_NAME; then
        kind delete cluster --name $CLUSTER_NAME
        echo "✅ Cluster Kind '$CLUSTER_NAME' deletado"
    else
        echo "ℹ️  Cluster Kind '$CLUSTER_NAME' não encontrado"
    fi
}

cleanup_minikube() {
    echo "🗑️  Limpando cluster Minikube"
    
    if minikube status &> /dev/null; then
        minikube delete
        echo "✅ Cluster Minikube deletado"
    else
        echo "ℹ️  Cluster Minikube não encontrado"
    fi
}

cleanup_docker() {
    echo "🐳 Limpando imagens Docker..."
    
    if docker images | grep -q "php-hpa-demo"; then
        docker rmi php-hpa-demo:latest 2>/dev/null || true
        echo "✅ Imagem Docker php-hpa-demo removida"
    else
        echo "ℹ️  Imagem Docker php-hpa-demo não encontrada"
    fi
    
    if docker images -f "dangling=true" -q | grep -q .; then
        docker image prune -f
        echo "✅ Imagens Docker órfãs limpas"
    else
        echo "ℹ️  Nenhuma imagem Docker órfã encontrada"
    fi
}

cleanup_kubectl() {
    echo "☸️  Limpando contextos kubectl..."
    
    if kubectl config get-contexts | grep -q "kind-php-hpa-cluster"; then
        kubectl config delete-context kind-php-hpa-cluster 2>/dev/null || true
        echo "✅ Contexto kubectl do Kind removido"
    fi
    
    if kubectl config get-contexts | grep -q "minikube"; then
        kubectl config delete-context minikube 2>/dev/null || true
        echo "✅ Contexto kubectl do Minikube removido"
    fi
}

echo ""
echo "O que você gostaria de limpar?"
echo "1. Apenas cluster Kind"
echo "2. Apenas cluster Minikube"
echo "3. Apenas imagens Docker"
echo "4. Apenas contextos kubectl"
echo "5. Tudo (Kind + Docker + contextos kubectl)"
echo "6. Tudo (Minikube + Docker + contextos kubectl)"
echo "7. Cancelar"
echo ""

read -p "Selecione a opção (1-7): " choice

case $choice in
    1)
        cleanup_kind
        ;;
    2)
        cleanup_minikube
        ;;
    3)
        cleanup_docker
        ;;
    4)
        cleanup_kubectl
        ;;
    5)
        cleanup_kind
        cleanup_docker
        cleanup_kubectl
        ;;
    6)
        cleanup_minikube
        cleanup_docker
        cleanup_kubectl
        ;;
    7)
        echo "👋 Limpeza cancelada"
        exit 0
        ;;
    *)
        echo "❌ Opção inválida"
        exit 1
        ;;
esac

echo ""
echo "✅ Limpeza concluída!"