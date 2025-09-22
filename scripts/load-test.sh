#!/bin/bash

set -e

NAMESPACE="php-hpa-demo"
SERVICE_NAME="php-apache-service"
PORT="8080"

echo "🧪 Suite de Testes de Carga HPA"
echo "========================="

if ! kubectl get deployment php-apache-app -n $NAMESPACE &> /dev/null; then
    echo "❌ Aplicação não encontrada. Execute o deploy primeiro:"
    echo "   ./scripts/setup-kind.sh"
    exit 1
fi

if lsof -i :$PORT &> /dev/null; then
    echo "⚠️  Porta $PORT já está em uso. Parando port-forward existente..."
    pkill -f "kubectl port-forward.*$SERVICE_NAME" || true
    sleep 2
fi

echo "🔌 Configurando port-forward para serviço..."
kubectl port-forward -n $NAMESPACE svc/$SERVICE_NAME $PORT:80 &
PF_PID=$!
sleep 3

if ! curl -s http://localhost:$PORT/health.php > /dev/null; then
    echo "❌ Não é possível alcançar o serviço. Verifique o deployment."
    kill $PF_PID 2>/dev/null || true
    exit 1
fi

echo "✅ Serviço acessível em http://localhost:$PORT"
echo ""

check_hpa_status() {
    echo "📊 Status Atual do HPA:"
    kubectl get hpa php-apache-hpa -n $NAMESPACE --no-headers | awk '{printf "  Réplicas: %s, CPU: %s, Memória: %s\n", $6, $3, $4}'
    echo "  Pods: $(kubectl get pods -n $NAMESPACE -l app=php-apache-app --no-headers | wc -l)"
}

monitor_test() {
    local duration=$1
    local test_name=$2
    
    echo "🔍 Monitorando $test_name por ${duration}s..."
    
    for ((i=1; i<=duration; i++)); do
        if ((i % 10 == 0)); then
            printf "\n⏰ Tempo: ${i}s / ${duration}s\n"
            check_hpa_status
            echo ""
        else
            printf "."
        fi
        sleep 1
    done
    printf "\n"
}

light_cpu_test() {
    echo "🟢 Teste 1: Carga CPU Leve"
    echo "========================="
    echo "Duração: 60 segundos"
    echo "Requisições concorrentes: 3"
    echo "Carga CPU por requisição: 1 segundo"
    echo ""
    
    check_hpa_status
    echo ""
    
    for i in {1..3}; do
        (
            while true; do
                curl -s "http://localhost:$PORT/?cpu=1" > /dev/null
                sleep 2
            done
        ) &
        PIDS+=($!)
    done
    
    monitor_test 60 "Carga CPU Leve"
    
    for pid in "${PIDS[@]}"; do
        kill $pid 2>/dev/null || true
    done
    PIDS=()
    
    echo ""
    echo "📈 Status Final após Teste CPU Leve:"
    check_hpa_status
    echo ""
}

heavy_cpu_test() {
    echo "🔴 Teste 2: Carga CPU Pesada"
    echo "========================="
    echo "Duração: 90 segundos"
    echo "Requisições concorrentes: 6"
    echo "Carga CPU por requisição: 2 segundos"
    echo ""
    
    check_hpa_status
    echo ""
    
    for i in {1..6}; do
        (
            while true; do
                curl -s "http://localhost:$PORT/?cpu=2" > /dev/null
                sleep 1
            done
        ) &
        PIDS+=($!)
    done
    
    monitor_test 90 "Carga CPU Pesada"
    
    for pid in "${PIDS[@]}"; do
        kill $pid 2>/dev/null || true
    done
    PIDS=()
    
    echo ""
    echo "📈 Status Final após Teste CPU Pesada:"
    check_hpa_status
    echo ""
}

memory_test() {
    echo "🟡 Teste 3: Carga de Memória"
    echo "======================"
    echo "Duração: 75 segundos"
    echo "Requisições concorrentes: 4"
    echo "Carga memória por requisição: 100MB"
    echo ""
    
    check_hpa_status
    echo ""
    
    for i in {1..4}; do
        (
            while true; do
                curl -s "http://localhost:$PORT/?memory=100" > /dev/null
                sleep 3
            done
        ) &
        PIDS+=($!)
    done
    
    monitor_test 75 "Carga de Memória"
    
    for pid in "${PIDS[@]}"; do
        kill $pid 2>/dev/null || true
    done
    PIDS=()
    
    echo ""
    echo "📈 Status Final após Teste de Memória:"
    check_hpa_status
    echo ""
}

mixed_test() {
    echo "🟠 Teste 4: Carga Mista CPU + Memória"
    echo "=================================="
    echo "Duração: 120 segundos"
    echo "Requisições concorrentes: 5"
    echo "Carga por requisição: 1.5s CPU + 75MB Memória"
    echo ""
    
    check_hpa_status
    echo ""
    
    for i in {1..5}; do
        (
            while true; do
                curl -s "http://localhost:$PORT/?cpu=1&memory=75" > /dev/null
                sleep 2
            done
        ) &
        PIDS+=($!)
    done
    
    monitor_test 120 "Carga Mista"
    
    for pid in "${PIDS[@]}"; do
        kill $pid 2>/dev/null || true
    done
    PIDS=()
    
    echo ""
    echo "📈 Status Final após Teste de Carga Mista:"
    check_hpa_status
    echo ""
}

scale_down_test() {
    echo "⬇️  Teste 5: Observação de Scale-Down"
    echo "=================================="
    echo "Duração: 300 segundos (5 minutos)"
    echo "Carga: Nenhuma (observando comportamento de redução)"
    echo ""
    
    check_hpa_status
    echo ""
    
    monitor_test 300 "Scale-Down"
    
    echo ""
    echo "📈 Status Final após Teste Scale-Down:"
    check_hpa_status
    echo ""
}

custom_test() {
    echo "⚙️  Teste Personalizado"
    echo "===================="
    
    read -p "Carga CPU por requisição (segundos, 0-10): " cpu_load
    read -p "Carga memória por requisição (MB, 0-500): " memory_load
    read -p "Requisições concorrentes (1-10): " concurrent
    read -p "Duração do teste (segundos, 10-300): " duration
    
    if [[ ! $cpu_load =~ ^[0-9]$|^10$ ]] || [[ ! $memory_load =~ ^[0-9]+$ ]] || [[ $memory_load -gt 500 ]] ||
       [[ ! $concurrent =~ ^[1-9]$|^10$ ]] || [[ ! $duration =~ ^[0-9]+$ ]] || [[ $duration -lt 10 ]] || [[ $duration -gt 300 ]]; then
        echo "❌ Parâmetros de entrada inválidos"
        return 1
    fi
    
    echo ""
    echo "🎯 Iniciando teste personalizado:"
    echo "  Carga CPU: ${cpu_load}s por requisição"
    echo "  Carga memória: ${memory_load}MB por requisição" 
    echo "  Requisições concorrentes: $concurrent"
    echo "  Duração: ${duration}s"
    echo ""
    
    check_hpa_status
    echo ""
    
    url_params=""
    [[ $cpu_load -gt 0 ]] && url_params+="cpu=$cpu_load"
    [[ $memory_load -gt 0 ]] && [[ -n $url_params ]] && url_params+="&"
    [[ $memory_load -gt 0 ]] && url_params+="memory=$memory_load"
    
    for ((i=1; i<=concurrent; i++)); do
        (
            while true; do
                if [[ -n $url_params ]]; then
                    curl -s "http://localhost:$PORT/?$url_params" > /dev/null
                else
                    curl -s "http://localhost:$PORT/" > /dev/null
                fi
                sleep 2
            done
        ) &
        PIDS+=($!)
    done
    
    monitor_test $duration "Carga Personalizada"
    
    for pid in "${PIDS[@]}"; do
        kill $pid 2>/dev/null || true
    done
    PIDS=()
    
    echo ""
    echo "📈 Status Final após Teste Personalizado:"
    check_hpa_status
    echo ""
}

full_test_suite() {
    echo "🎯 Executando Suite Completa de Testes"
    echo "==============================="
    echo "Isto executará todos os testes sequencialmente com períodos de descanso."
    echo "Tempo total estimado: ~15 minutos"
    echo ""
    
    read -p "Continuar? (y/N): " confirm
    [[ $confirm != [yY] ]] && return
    
    echo ""
    echo "🚀 Iniciando suite completa de testes..."
    
    light_cpu_test
    echo "😴 Período de descanso: 30 segundos..."
    sleep 30
    
    heavy_cpu_test
    echo "😴 Período de descanso: 60 segundos..."
    sleep 60
    
    memory_test
    echo "😴 Período de descanso: 60 segundos..."
    sleep 60
    
    mixed_test
    echo "😴 Período de descanso: 60 segundos..."
    sleep 60
    
    scale_down_test
    
    echo ""
    echo "🎉 Suite completa de testes concluída!"
    echo ""
    echo "📊 Resumo do Teste:"
    echo "=================="
    kubectl get events -n $NAMESPACE --field-selector involvedObject.name=php-apache-hpa --sort-by='.lastTimestamp' | tail -20
}

cleanup() {
    echo ""
    echo "🧹 Limpando..."
    
    for pid in "${PIDS[@]}"; do
        kill $pid 2>/dev/null || true
    done
    
    kill $PF_PID 2>/dev/null || true
    
    echo "✅ Limpeza concluída"
    exit 0
}

trap cleanup EXIT INT TERM

declare -a PIDS=()

while true; do
    echo ""
    echo "🧪 Opções de Teste de Carga HPA:"
    echo "============================"
    echo "1. Teste de Carga CPU Leve (60s)"
    echo "2. Teste de Carga CPU Pesada (90s)" 
    echo "3. Teste de Carga de Memória (75s)"
    echo "4. Teste de Carga Mista CPU + Memória (120s)"
    echo "5. Observação de Scale-Down (300s)"
    echo "6. Teste de Carga Personalizado"
    echo "7. Suite Completa de Testes (~15min)"
    echo "8. Mostrar status atual do HPA"
    echo "9. Testar conectividade da aplicação"
    echo "10. Sair"
    echo ""
    
    read -p "Selecione a opção (1-10): " choice
    
    case $choice in
        1) light_cpu_test ;;
        2) heavy_cpu_test ;;
        3) memory_test ;;
        4) mixed_test ;;
        5) scale_down_test ;;
        6) custom_test ;;
        7) full_test_suite ;;
        8) check_hpa_status ;;
        9) 
            echo "🔍 Testando conectividade da aplicação..."
            curl -s http://localhost:$PORT/health.php | jq . 2>/dev/null || curl -s http://localhost:$PORT/health.php
            echo ""
            ;;
        10) 
            echo "👋 Saindo do testador de carga"
            exit 0
            ;;
        *)
            echo "❌ Opção inválida. Por favor selecione 1-10."
            ;;
    esac
    
    echo ""
    echo "Pressione Enter para continuar..."
    read
done