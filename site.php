<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Client-Id, Client-Uuid');
header('Access-Control-Expose-Headers: X-Client-Id');

function sendSavingsJson(int $statusCode, array $payload): void
{
    $body = json_encode($payload, JSON_THROW_ON_ERROR | JSON_INVALID_UTF8_SUBSTITUTE | JSON_UNESCAPED_SLASHES);
    http_response_code($statusCode);
    echo $body;
    exit;
}

function identifySavingsClient(): array
{
    foreach (['HTTP_CLIENT_ID', 'HTTP_CLIENT_UUID'] as $field) {
        $candidate = trim($_SERVER[$field] ?? '');
        if (preg_match('/\A[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z/i', $candidate)) {
            return ['clientId' => strtolower($candidate), 'clientIdGenerated' => false];
        }
    }
    $entropy = random_bytes(16);
    $entropy[6] = chr((ord($entropy[6]) & 15) | 64);
    $entropy[8] = chr((ord($entropy[8]) & 63) | 128);
    $identifier = vsprintf('%s%s-%s-%s-%s-%s%s%s', str_split(bin2hex($entropy), 4));
    return ['clientId' => $identifier, 'clientIdGenerated' => true];
}

function readMinorUnits(string $field): int
{
    $amount = $_GET[$field] ?? null;
    if (!is_string($amount) || !preg_match('/\A[0-9]{1,15}\z/', $amount)) {
        throw new InvalidArgumentException("$field must contain 1 to 15 digits in minor currency units");
    }
    $units = (int) $amount;
    if ((string) $units !== (ltrim($amount, '0') ?: '0')) {
        throw new InvalidArgumentException("$field exceeds the supported amount");
    }
    return $units;
}

$context = ['app' => 'golden-horizon-savings', 'packageName' => 'com.goldenhorizonsavings.app', 'version' => 1];
set_exception_handler(static function (Throwable $failure) use (&$context): void {
    $badInput = $failure instanceof InvalidArgumentException;
    sendSavingsJson($badInput ? 400 : 500, $context + [
        'success' => false,
        'error' => $badInput ? $failure->getMessage() : 'Unable to load savings data',
    ]);
});

$verb = $_SERVER['REQUEST_METHOD'] ?? 'GET';
if ($verb === 'OPTIONS') {
    http_response_code(204);
    exit;
}
if ($verb !== 'GET') {
    header('Allow: GET, OPTIONS');
    sendSavingsJson(405, $context + ['success' => false, 'error' => 'Method not allowed']);
}
$context += identifySavingsClient();
header('X-Client-Id: ' . $context['clientId']);

$operations = [
    'savings_index' => [],
    'goal_categories' => [],
    'currencies' => [],
    'entry_types' => [],
    'forecast' => ['targetMinor', 'savedMinor', 'monthlyMinor'],
];
$operation = $_GET['action'] ?? 'savings_index';
if (!is_string($operation) || !isset($operations[$operation])) {
    throw new InvalidArgumentException('Unknown savings action');
}
foreach (array_keys($_GET) as $field) {
    if ($field !== 'action' && !in_array($field, $operations[$operation], true)) {
        throw new InvalidArgumentException("Unexpected parameter: $field");
    }
}

$result = ['action' => $operation];
switch ($operation) {
    case 'savings_index':
        $result += [
            'title' => 'Golden Horizon Savings',
            'requiredParametersByAction' => $operations,
            'forecastExample' => '?action=forecast&targetMinor=100000&savedMinor=25000&monthlyMinor=20000',
        ];
        break;
    case 'goal_categories':
        $result['categories'] = ['Emergency Fund', 'Travel', 'Education', 'Home', 'Vehicle',
            'Technology', 'Family', 'Lifestyle', 'Business', 'Other'];
        break;
    case 'currencies':
        $codes = explode(' ', 'USD EUR GBP CAD AUD NZD CHF INR BRL MXN PLN SEK NOK DKK CZK TRY RUB UAH KZT CNY HKD SGD AED ZAR JPY KRW IDR PHP THB');
        foreach ($codes as $code) {
            $result['currencies'][] = ['code' => $code, 'fractionDigits' => in_array($code, ['JPY', 'KRW'], true) ? 0 : 2];
        }
        break;
    case 'entry_types':
        $result['entryTypes'] = ['Deposit', 'Withdrawal', 'Opening balance'];
        break;
    case 'forecast':
        $target = readMinorUnits('targetMinor');
        $saved = readMinorUnits('savedMinor');
        $monthly = readMinorUnits('monthlyMinor');
        if ($target === 0) {
            throw new InvalidArgumentException('targetMinor must be positive');
        }
        $remaining = max(0, $target - $saved);
        $months = null;
        if ($remaining === 0) {
            $months = 0;
        } elseif ($monthly > 0) {
            $months = intdiv($remaining - 1, $monthly) + 1;
        }
        $result += ['remainingMinor' => $remaining, 'monthsToGoal' => $months, 'targetMet' => $remaining === 0];
        break;
}
sendSavingsJson(200, $context + ['success' => true, 'data' => $result]);
