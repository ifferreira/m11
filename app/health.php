<?php
header('Content-Type: application/json');
http_response_code(200);

echo json_encode([
    'status' => 'saudavel',
    'timestamp' => date('Y-m-d H:i:s'),
    'hostname' => gethostname()
]);
?>

