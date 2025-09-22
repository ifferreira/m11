#!/bin/bash

set -e

NAMESPACE="php-hpa-demo"

echo "📊 Dashboard de Monitoramento HPA"
echo "=========================="

if ! kubectl get deployment php-apache-app -n $NAMESPACE &> /dev/null; then
    echo "❌ Aplicação não encontrada. Por favor faça o deploy primeiro."
    exit 1
fi

show_comprehensive_status() {
    clear
    echo "📊 Dashboard de Monitoramento HPA - $(date)"
    echo "========================================"
    echo ""
    
    echo "🏗️  STATUS DO DEPLOYMENT:"
    kubectl get deployment php-apache-app -n $NAMESPACE -o wide
    echo ""
    
    echo "🔄 STATUS DO HPA:"
    kubectl get hpa php-apache-hpa -n $NAMESPACE -o wide
    echo ""
    
    echo "🏠 STATUS DOS PODS:"
    kubectl get pods -n $NAMESPACE -o wide
    echo ""
    
    echo "📈 USO DE RECURSOS (se disponível):"
    kubectl top pods -n $NAMESPACE 2>/dev/null || echo "Métricas ainda não disponíveis (servidor de métricas pode ainda estar iniciando)"
    echo ""
    
    echo "📊 DESCRIÇÃO DO HPA:"
    kubectl describe hpa php-apache-hpa -n $NAMESPACE | grep -A 10 "Conditions\|Events" || true
    echo ""
    
    echo "🔧 COMANDOS ÚTEIS:"
    echo "- Port forward: kubectl port-forward -n $NAMESPACE svc/php-apache-service 8080:80"
    echo "- Testar endpoint: curl http://localhost:8080/?cpu=2"
    echo "- Escalar manualmente: kubectl scale deployment php-apache-app --replicas=5 -n $NAMESPACE"
    echo ""
    echo "Pressione Ctrl+C para sair do monitoramento"
}

continuous_monitor() {
    while true; do
        show_comprehensive_status
        sleep 10
    done
}

show_hpa_events() {
    echo "📋 Eventos Recentes do HPA:"
    echo "===================="
    kubectl get events -n $NAMESPACE --field-selector involvedObject.name=php-apache-hpa --sort-by='.lastTimestamp' | tail -20
}

show_metrics() {
    echo "📊 Métricas Atuais:"
    echo "=================="
    echo ""
    echo "Métricas dos nodes:"
    kubectl top nodes 2>/dev/null || echo "Métricas dos nodes não disponíveis"
    echo ""
    echo "Métricas dos pods:"
    kubectl top pods -n $NAMESPACE 2>/dev/null || echo "Métricas dos pods não disponíveis"
    echo ""
    echo "Métricas do HPA:"
    kubectl get hpa -n $NAMESPACE -o yaml | grep -A 20 "currentMetrics" || echo "Métricas do HPA não disponíveis"
}

while true; do
    echo ""
    echo "📊 Opções de Monitoramento HPA:"
    echo "========================="
    echo "1. Mostrar status atual"
    echo "2. Monitoramento contínuo (atualização automática a cada 10s)"
    echo "3. Mostrar eventos do HPA"
    echo "4. Mostrar métricas de recursos"
    echo "5. Testar responsividade da aplicação"
    echo "6. Teste de escalonamento manual"
    echo "7. Sair"
    echo ""
    
    read -p "Selecione a opção (1-7): " choice
    
    case $choice in
        1)
            show_comprehensive_status
            ;;
        2)
            echo "Iniciando monitoramento contínuo..."
            echo "Pressione Ctrl+C para parar"
            continuous_monitor
            ;;
        3)
            show_hpa_events
            ;;
        4)
            show_metrics
            ;;
        5)
            echo "🧪 Testando responsividade da aplicação..."
            kubectl port-forward -n $NAMESPACE svc/php-apache-service 8080:80 &
            PF_PID=$!
            sleep 3
            
            echo "Testando endpoint básico..."
            curl -s http://localhost:8080/health.php | jq . 2>/dev/null || curl -s http://localhost:8080/health.php
            echo ""
            
            echo "Testando com carga leve..."
            curl -s "http://localhost:8080/?cpu=1" | jq . 2>/dev/null || curl -s "http://localhost:8080/?cpu=1"
            echo ""
            
            kill $PF_PID 2>/dev/null || true
            echo "✅ Teste da aplicação concluído"
            ;;
        6)
            echo "🔧 Teste de escalonamento manual..."
            echo "Réplicas atuais:"
            kubectl get deployment php-apache-app -n $NAMESPACE -o jsonpath='{.spec.replicas}'
            echo ""
            
            read -p "Digite a quantidade desejada de réplicas (1-10): " replicas
            if [[ $replicas =~ ^[1-9]$|^10$ ]]; then
                kubectl scale deployment php-apache-app --replicas=$replicas -n $NAMESPACE
                echo "Escalonando para $replicas réplicas..."
                kubectl wait --for=condition=available --timeout=120s deployment/php-apache-app -n $NAMESPACE
                show_comprehensive_status
            else
                echo "❌ Quantidade de réplicas inválida. Por favor digite 1-10."
            fi
            ;;
        7)
            echo "👋 Saindo do monitoramento"
            exit 0
            ;;
        *)
            echo "❌ Opção inválida. Por favor selecione 1-7."
            ;;
    esac
    
    echo ""
    echo "Pressione Enter para continuar..."
    read
done