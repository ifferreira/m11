<?php
header('Content-Type: application/json');

$startTime = microtime(true);

$cpu_load = isset($_GET['cpu']) ? (int)$_GET['cpu'] : 0;
$memory_load = isset($_GET['memory']) ? (int)$_GET['memory'] : 0;

function simulateCpuLoad($duration) {
    $end = time() + $duration;
    while (time() < $end) {

        for ($i = 0; $i < 1000000; $i++) {
            sqrt($i);
        }
    }
}

function simulateMemoryLoad($megabytes) {
    $memory = [];
    for ($i = 0; $i < $megabytes; $i++) {

        $memory[] = str_repeat('x', 1024 * 1024);
    }
    return $memory;
}

$memory = [];
if ($cpu_load > 0) {
    simulateCpuLoad($cpu_load);
}

if ($memory_load > 0) {
    $memory = simulateMemoryLoad($memory_load);
}

$endTime = microtime(true);
$executionTime = ($endTime - $startTime) * 1000;

$memory_usage = memory_get_usage(true);
$memory_peak = memory_get_peak_usage(true);

$response = [
    'status' => 'saudavel',
    'hostname' => gethostname(),
    'timestamp' => date('Y-m-d H:i:s'),
    'tempo_execucao_ms' => round($executionTime, 2),
    'uso_memoria_mb' => round($memory_usage / 1024 / 1024, 2),
    'pico_memoria_mb' => round($memory_peak / 1024 / 1024, 2),
    'carga_cpu_simulada' => $cpu_load,
    'carga_memoria_simulada_mb' => $memory_load,
    'info_servidor' => [
        'versao_php' => phpversion(),
        'software_servidor' => $_SERVER['SERVER_SOFTWARE'] ?? 'Desconhecido'
    ]
];

echo json_encode($response, JSON_PRETTY_PRINT);
?>




