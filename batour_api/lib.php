<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

date_default_timezone_set('UTC');

// ------------------------------------------------------------------ error
class HttpError extends Exception
{
    public int $status;
    public array $extra;

    public function __construct(int $status, string $message, array $extra = [])
    {
        parent::__construct($message);
        $this->status = $status;
        $this->extra = $extra;
    }
}

// --------------------------------------------------------------- database
function db(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $dsn = 'mysql:host=' . DB_HOST . ';port=' . DB_PORT . ';dbname=' . DB_NAME . ';charset=utf8mb4';
        $pdo = new PDO($dsn, DB_USER, DB_PASS, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]);
        $pdo->exec("SET time_zone = '+00:00'");
    }
    return $pdo;
}

function q(string $sql, array $params = []): PDOStatement
{
    $st = db()->prepare($sql);
    $st->execute($params);
    return $st;
}

function rows(string $sql, array $params = []): array
{
    return q($sql, $params)->fetchAll();
}

function row(string $sql, array $params = []): ?array
{
    $r = q($sql, $params)->fetch();
    return $r === false ? null : $r;
}

function scalar(string $sql, array $params = [])
{
    $r = q($sql, $params)->fetch(PDO::FETCH_NUM);
    return $r === false ? null : $r[0];
}

// ------------------------------------------------------------ waktu & id
/** Waktu sekarang (UTC) untuk disimpan ke DATETIME. */
function nowUtc(): string
{
    return gmdate('Y-m-d H:i:s');
}

function plusMinutesUtc(int $min): string
{
    return gmdate('Y-m-d H:i:s', time() + $min * 60);
}

/** DATETIME UTC dari database menjadi teks ISO 8601 ("...Z"). */
function iso(?string $dt): ?string
{
    return $dt === null ? null : str_replace(' ', 'T', $dt) . 'Z';
}

/** Tanggal hari ini menurut zona waktu Batam, format Y-m-d. */
function todayLocal(): string
{
    return (new DateTime('now', new DateTimeZone(TIMEZONE)))->format('Y-m-d');
}

function newId(): string
{
    return bin2hex(random_bytes(8));
}

function parseDate(mixed $v, string $label = 'Tanggal'): string
{
    $s = is_string($v) ? trim($v) : '';
    $d = DateTime::createFromFormat('Y-m-d', $s);
    if (!$d || $d->format('Y-m-d') !== $s) {
        throw new HttpError(422, "$label tidak valid");
    }
    return $s;
}

function addDays(string $ymd, int $n): string
{
    return (new DateTime($ymd . ' 00:00:00', new DateTimeZone('UTC')))
        ->modify(($n >= 0 ? '+' : '') . $n . ' day')->format('Y-m-d');
}

function daysBetween(string $from, string $to): int
{
    $a = new DateTime($from, new DateTimeZone('UTC'));
    $b = new DateTime($to, new DateTimeZone('UTC'));
    return (int)$a->diff($b)->format('%r%a');
}

function tanggalId(string $ymd): string
{
    $bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    $d = new DateTime($ymd);
    return $d->format('j') . ' ' . $bulan[(int)$d->format('n') - 1] . ' ' . $d->format('Y');
}

// ------------------------------------------------------------ request
function body(): array
{
    $ct = $_SERVER['CONTENT_TYPE'] ?? '';
    if (stripos($ct, 'application/json') !== false) {
        $raw = file_get_contents('php://input');
        $j = json_decode($raw ?: '', true);
        return is_array($j) ? $j : [];
    }
    return $_POST;
}

function str(array $b, string $key, int $max = 255, bool $required = false): ?string
{
    if (!array_key_exists($key, $b) || $b[$key] === null) {
        if ($required) {
            throw new HttpError(422, "Field $key wajib diisi");
        }
        return null;
    }
    $v = trim((string)$b[$key]);
    if ($required && $v === '') {
        throw new HttpError(422, "Field $key wajib diisi");
    }
    return mb_substr($v, 0, $max);
}

function out(mixed $data, int $status = 200): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PARTIAL_OUTPUT_ON_ERROR);
    exit;
}

function baseUrl(): string
{
    if (BASE_URL !== '') {
        return rtrim(BASE_URL, '/');
    }
    $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off');
    $host = $_SERVER['HTTP_HOST'] ?? 'localhost';
    $dir = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'] ?? '/')), '/');
    return ($https ? 'https' : 'http') . '://' . $host . $dir;
}

function fileUrl(string $relative): string
{
    return baseUrl() . '/index.php/files/' . $relative;
}

// -------------------------------------------------------------- token
function b64u(string $s): string
{
    return rtrim(strtr(base64_encode($s), '+/', '-_'), '=');
}

function b64ud(string $s): string
{
    return (string)base64_decode(strtr($s, '-_', '+/'));
}

function jwtMake(int $uid): string
{
    $h = b64u(json_encode(['alg' => 'HS256', 'typ' => 'JWT']));
    $p = b64u(json_encode(['uid' => $uid, 'exp' => time() + TOKEN_DAYS * 86400]));
    $s = b64u(hash_hmac('sha256', "$h.$p", JWT_SECRET, true));
    return "$h.$p.$s";
}

function jwtUid(string $token): ?int
{
    $parts = explode('.', $token);
    if (count($parts) !== 3) {
        return null;
    }
    [$h, $p, $s] = $parts;
    $calc = b64u(hash_hmac('sha256', "$h.$p", JWT_SECRET, true));
    if (!hash_equals($calc, $s)) {
        return null;
    }
    $data = json_decode(b64ud($p), true);
    if (!is_array($data) || ($data['exp'] ?? 0) < time()) {
        return null;
    }
    return (int)($data['uid'] ?? 0);
}

function bearerToken(): ?string
{
    $h = $_SERVER['HTTP_AUTHORIZATION']
        ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION']
        ?? null;
    if ($h === null && function_exists('getallheaders')) {
        foreach (getallheaders() as $k => $v) {
            if (strcasecmp($k, 'Authorization') === 0) {
                $h = $v;
            }
        }
    }
    if ($h !== null && stripos($h, 'Bearer ') === 0) {
        return trim(substr($h, 7));
    }
    // Cadangan bila server membuang header Authorization.
    return $_SERVER['HTTP_X_TOKEN'] ?? null;
}

function userOut(array $u): array
{
    return [
        'id' => (int)$u['id'],
        'name' => $u['name'],
        'email' => $u['email'],
        'phone' => $u['phone'],
        'role' => $u['role'],
    ];
}

/** Pengguna yang sedang login. Role dibaca dari database tiap permintaan. */
function currentUser(): array
{
    static $cached = null;
    if ($cached !== null) {
        return $cached;
    }
    $t = bearerToken();
    $uid = $t ? jwtUid($t) : null;
    if (!$uid) {
        throw new HttpError(401, 'Silakan login dulu');
    }
    $u = row('SELECT id, name, email, phone, role FROM users WHERE id = ?', [$uid]);
    if (!$u) {
        throw new HttpError(401, 'Akun tidak ditemukan, silakan login lagi');
    }
    $cached = $u;
    return $u;
}

function requireAdmin(): array
{
    $u = currentUser();
    if ($u['role'] !== 'admin') {
        throw new HttpError(403, 'Hanya admin yang boleh melakukan ini');
    }
    return $u;
}

function isAdmin(): bool
{
    return currentUser()['role'] === 'admin';
}

// --------------------------------------------------------------- upload
/**
 * Simpan satu file gambar unggahan ke storage/<folder>/.
 * Mengembalikan path relatif ("folder/nama.jpg"). Isi file diperiksa sebagai gambar.
 */
function saveImage(array $f, string $folder): string
{
    if (($f['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
        throw new HttpError(422, 'Unggah file gagal (kode ' . ($f['error'] ?? '?') . '). Cek batas upload_max_filesize di php.ini');
    }
    if ($f['size'] > MAX_UPLOAD_MB * 1024 * 1024) {
        throw new HttpError(413, 'Ukuran foto maksimal ' . MAX_UPLOAD_MB . ' MB');
    }
    $info = @getimagesize($f['tmp_name']);
    $ext = match ($info[2] ?? 0) {
        IMAGETYPE_JPEG => 'jpg',
        IMAGETYPE_PNG => 'png',
        IMAGETYPE_WEBP => 'webp',
        IMAGETYPE_GIF => 'gif',
        default => null,
    };
    if ($ext === null) {
        throw new HttpError(422, 'File harus berupa gambar (JPG, PNG, WEBP, atau GIF)');
    }
    $dir = __DIR__ . '/storage/' . $folder;
    if (!is_dir($dir) && !mkdir($dir, 0775, true)) {
        throw new HttpError(500, 'Folder storage tidak bisa dibuat');
    }
    $name = bin2hex(random_bytes(12)) . '.' . $ext;
    if (!move_uploaded_file($f['tmp_name'], $dir . '/' . $name)) {
        throw new HttpError(500, 'Gagal menyimpan file. Pastikan folder storage bisa ditulis');
    }
    return $folder . '/' . $name;
}

function deleteStored(?string $relative): void
{
    if (!$relative || !preg_match('#^(destinations|homestays|proofs)/[a-f0-9]{24}\.(jpg|png|webp|gif)$#', $relative)) {
        return;
    }
    $p = __DIR__ . '/storage/' . $relative;
    if (is_file($p)) {
        @unlink($p);
    }
}

/** Ubah $_FILES['files'] (satu atau banyak) menjadi daftar file. */
function uploadedFiles(string $field): array
{
    if (empty($_FILES[$field])) {
        return [];
    }
    $f = $_FILES[$field];
    if (!is_array($f['name'])) {
        return [$f];
    }
    $list = [];
    foreach ($f['name'] as $i => $_) {
        $list[] = [
            'name' => $f['name'][$i],
            'type' => $f['type'][$i],
            'tmp_name' => $f['tmp_name'][$i],
            'error' => $f['error'][$i],
            'size' => $f['size'][$i],
        ];
    }
    return $list;
}
