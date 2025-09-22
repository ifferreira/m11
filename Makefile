.PHONY: help setup-kind setup-minikube setup-k3s load-test monitor clean docker-build docker-run

help: 
	@echo "Projeto de Demonstração HPA Kubernetes"
	@echo "======================================"
	@echo ""
	@echo "Alvos disponíveis:"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-20s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

setup-kind: 
	@echo "🚀 Configurando cluster Kind..."
	@chmod +x scripts/setup-kind.sh
	@./scripts/setup-kind.sh

setup-minikube: 
	@echo "🚀 Configurando cluster Minikube..."
	@chmod +x scripts/setup-minikube.sh
	@./scripts/setup-minikube.sh

setup-k3s: 
	@echo "🚀 Configurando cluster k3s..."
	@chmod +x scripts/setup-k3s.sh
	@./scripts/setup-k3s.sh

deploy-kind: 
	@echo "🔨 Fazendo deploy no cluster Kind..."
	@chmod +x scripts/build-and-deploy.sh
	@./scripts/build-and-deploy.sh

deploy-minikube: 
	@echo "🔨 Fazendo deploy no cluster Minikube..."
	@chmod +x scripts/deploy-to-minikube.sh
	@./scripts/deploy-to-minikube.sh

test: load-test 

load-test: 
	@echo "🧪 Iniciando testes de carga..."
	@chmod +x scripts/load-test.sh
	@./scripts/load-test.sh

monitor: 
	@echo "📊 Iniciando monitoramento HPA..."
	@chmod +x scripts/monitor-hpa.sh
	@./scripts/monitor-hpa.sh

status: 
	@echo "📊 Status atual do cluster:"
	@echo "=========================="
	@kubectl get pods -n php-hpa-demo 2>/dev/null || echo "Nenhum pod encontrado (aplicação não foi feita deploy?)"
	@echo ""
	@kubectl get hpa -n php-hpa-demo 2>/dev/null || echo "Nenhum HPA encontrado (aplicação não foi feita deploy?)"
	@echo ""
	@kubectl get svc -n php-hpa-demo 2>/dev/null || echo "Nenhum serviço encontrado (aplicação não foi feita deploy?)"

logs: 
	@echo "📋 Logs da aplicação:"
	@kubectl logs -l app=php-apache-app -n php-hpa-demo --tail=50

docker-build: 
	@echo "🐳 Construindo imagem Docker..."
	@docker build -t php-hpa-demo:latest .

docker-run: 
	@echo "🐳 Iniciando aplicação com Docker Compose..."
	@docker-compose up -d
	@echo "Aplicação disponível em http://localhost:8080"

docker-stop: 
	@echo "🛑 Parando Docker Compose..."
	@docker-compose down

docker-test: 
	@echo "🧪 Testando configuração Docker local..."
	@curl -s http://localhost:8080/health.php | jq . || curl -s http://localhost:8080/health.php
	@echo ""
	@curl -s "http://localhost:8080/?cpu=1&memory=25" | jq . || curl -s "http://localhost:8080/?cpu=1&memory=25"

clean: 
	@echo "🧹 Limpando recursos..."
	@chmod +x scripts/cleanup.sh
	@./scripts/cleanup.sh

clean-namespace: 
	@echo "🗑️  Deletando namespace da aplicação..."
	@kubectl delete namespace php-hpa-demo --ignore-not-found=true

kind-all: setup-kind deploy-kind 
	@echo "✅ Configuração e deploy do cluster Kind concluídos!"
	@echo "🔧 Próximos passos:"
	@echo "  - Executar testes: make test"
	@echo "  - Monitorar HPA: make monitor"
	@echo "  - Verificar status: make status"

minikube-all: setup-minikube deploy-minikube 
	@echo "✅ Configuração e deploy do cluster Minikube concluídos!"
	@echo "🔧 Próximos passos:"
	@echo "  - Executar testes: make test"
	@echo "  - Monitorar HPA: make monitor"
	@echo "  - Verificar status: make status"

verify-requirements: 
	@echo "🔍 Verificando pré-requisitos..."
	@command -v docker >/dev/null 2>&1 || (echo "❌ Docker não encontrado" && exit 1)
	@command -v kubectl >/dev/null 2>&1 || (echo "❌ kubectl não encontrado" && exit 1)
	@command -v kind >/dev/null 2>&1 && echo "✅ Kind encontrado" || echo "⚠️  Kind não encontrado (opcional)"
	@command -v minikube >/dev/null 2>&1 && echo "✅ Minikube encontrado" || echo "⚠️  Minikube não encontrado (opcional)"
	@echo "✅ Verificação de pré-requisitos concluída"

dev: docker-build docker-run 

port-forward: 
	@echo "🔗 Fazendo port-forward para aplicação..."
	@kubectl port-forward -n php-hpa-demo svc/php-apache-service 8080:80

examples: 
	@echo "📚 Comandos de exemplo:"
	@echo "======================"
	@echo ""
	@echo "Verificação básica de saúde:"
	@echo "  curl http://localhost:8080/health.php"
	@echo ""
	@echo "Carga leve de CPU:"
	@echo "  curl 'http://localhost:8080/?cpu=1'"
	@echo ""
	@echo "Carga de memória:"
	@echo "  curl 'http://localhost:8080/?memory=100'"
	@echo ""
	@echo "Carga combinada:"
	@echo "  curl 'http://localhost:8080/?cpu=2&memory=50'"
	@echo ""
	@echo "Observar HPA:"
	@echo "  kubectl get hpa -n php-hpa-demo --watch"
	@echo ""
	@echo "Observar pods:"
	@echo "  kubectl get pods -n php-hpa-demo --watch"

fix-permissions: 
	@echo "🔧 Tornando scripts executáveis..."
	@chmod +x scripts/*.sh
	@echo "✅ Permissões corrigidas"