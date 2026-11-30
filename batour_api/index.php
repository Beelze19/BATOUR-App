<?php
declare(strict_types=1);

// Pintu masuk API BATOUR. Alamat: http://localhost/batour_api/index.php/<rute>
// Contoh cek server: http://localhost/batour_api/index.php/ping

require_once __DIR__ . '/lib.php';
require_once __DIR__ . '/catalog.php';
require_once __DIR__ . '/booking.php';

// CORS: aplikasi Flutter (Chrome) berjalan di alamat/port berbeda dari API ini.
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Authorization, Content-Type, X-Requested-With, X-Token');
header('Access-Control-Max-Age: 86400');

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

function routePath(): string
{
    $uri = rawurldecode((string)parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH));
    $script = $_SERVER['SCRIPT_NAME'] ?? '/index.php';
    if (strpos($uri, $script) === 0) {
        $p = substr($uri, strlen($script));
    } else {
        $dir = rtrim(dirname($script), '/');
        $p = ($dir !== '' && strpos($uri, $dir) === 0) ? substr($uri, strlen($dir)) : $uri;
    }
    return trim($p, '/');
}

$routes = [
    ['GET',    'ping',                     fn() => out(['ok' => true, 'time' => iso(nowUtc())])],

    ['POST',   'auth/register',            'h_register'],
    ['POST',   'auth/login',               'h_login'],
    ['GET',    'auth/me',                  'h_me'],
    ['PUT',    'auth/me',                  'h_update_me'],
    ['POST',   'auth/password',            'h_change_password'],

    ['GET',    'branches',                 'h_branches'],
    ['PUT',    'branches/{id}',            'h_branch_update'],

    ['GET',    'destinations',             'h_destinations'],
    ['POST',   'destinations',             'h_destination_create'],
    ['GET',    'destinations/{id}',        'h_destination'],
    ['PUT',    'destinations/{id}',        'h_destination_update'],
    ['DELETE', 'destinations/{id}',        'h_destination_delete'],

    ['GET',    'homestays',                'h_homestays'],
    ['POST',   'homestays',                'h_homestay_create'],
    ['GET',    'homestays/{id}',           'h_homestay'],
    ['PUT',    'homestays/{id}',           'h_homestay_update'],
    ['DELETE', 'homestays/{id}',           'h_homestay_delete'],

    ['POST',   'photos/{id}/cover',        'h_photo_cover'],
    ['POST',   'photos/{type}/{id}',       'h_photos_add'],
    ['DELETE', 'photos/{id}',              'h_photo_delete'],
    ['GET',    'files/{dir}/{name}',       'h_file'],

    ['GET',    'availability',             'h_booked_dates'],
    ['GET',    'availability/day',         'h_locks_day'],
    ['POST',   'availability/block',       'h_block'],
    ['POST',   'availability/unblock',     'h_unblock'],

    ['GET',    'bookings',                 'h_bookings'],
    ['POST',   'bookings/homestay',        'h_booking_homestay'],
    ['POST',   'bookings/tour',            'h_booking_tour'],
    ['POST',   'bookings/sweep',           'h_sweep'],
    ['GET',    'bookings/{id}',            'h_booking'],
    ['POST',   'bookings/{id}/pay',        'h_booking_pay'],
    ['POST',   'bookings/{id}/cancel',     'h_booking_cancel'],
    ['POST',   'bookings/{id}/confirm',    'h_booking_confirm'],
    ['POST',   'bookings/{id}/reject',     'h_booking_reject'],
    ['POST',   'bookings/{id}/complete',   'h_booking_complete'],

    ['POST',   'admin/seed',               'h_seed'],
];

try {
    $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
    $path = routePath();

    foreach ($routes as [$m, $pattern, $handler]) {
        if ($m !== $method) {
            continue;
        }
        $regex = '#^' . preg_replace('#\{(\w+)\}#', '(?P<$1>[^/]+)', $pattern) . '$#';
        if (preg_match($regex, $path, $mt)) {
            $params = array_filter($mt, 'is_string', ARRAY_FILTER_USE_KEY);
            $handler($params);
            exit;
        }
    }
    throw new HttpError(404, 'Rute tidak ditemukan: ' . $method . ' /' . $path);
} catch (HttpError $e) {
    out(array_merge(['error' => $e->getMessage()], $e->extra), $e->status);
} catch (PDOException $e) {
    $hint = 'Kesalahan database. Pastikan MySQL di XAMPP aktif, database "batour" sudah diimpor (schema.sql), dan config.php benar.';
    out(['error' => $hint, 'detail' => $e->getMessage()], 500);
} catch (Throwable $e) {
    out(['error' => 'Kesalahan server: ' . $e->getMessage()], 500);
}
