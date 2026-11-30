<?php
declare(strict_types=1);

// ================================================================== AUTH

function h_register(): void
{
    $b = body();
    $name = str($b, 'name', 100, true);
    $email = strtolower(str($b, 'email', 150, true));
    $phone = str($b, 'phone', 30) ?? '';
    $pass = (string)($b['password'] ?? '');

    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        throw new HttpError(422, 'Format email tidak valid');
    }
    if (strlen($pass) < 6) {
        throw new HttpError(422, 'Password terlalu lemah (minimal 6 karakter)');
    }
    if (row('SELECT id FROM users WHERE email = ?', [$email])) {
        throw new HttpError(409, 'Email sudah terdaftar');
    }
    // Akun pertama otomatis menjadi admin. Akun berikutnya selalu 'user'.
    $hasAdmin = (int)scalar("SELECT COUNT(*) FROM users WHERE role = 'admin'") > 0;
    $role = $hasAdmin ? 'user' : 'admin';

    q('INSERT INTO users (name, email, phone, password_hash, role, created_at) VALUES (?,?,?,?,?,?)',
        [$name, $email, $phone, password_hash($pass, PASSWORD_DEFAULT), $role, nowUtc()]);
    $id = (int)db()->lastInsertId();
    $u = row('SELECT id, name, email, phone, role FROM users WHERE id = ?', [$id]);
    out(['token' => jwtMake($id), 'user' => userOut($u)], 201);
}

function h_login(): void
{
    $b = body();
    $email = strtolower((string)($b['email'] ?? ''));
    $pass = (string)($b['password'] ?? '');
    $u = row('SELECT * FROM users WHERE email = ?', [$email]);
    if (!$u || !password_verify($pass, $u['password_hash'])) {
        throw new HttpError(401, 'Email atau password salah');
    }
    out(['token' => jwtMake((int)$u['id']), 'user' => userOut($u)]);
}

function h_me(): void
{
    out(['user' => userOut(currentUser())]);
}

function h_update_me(): void
{
    $u = currentUser();
    $b = body();
    $name = array_key_exists('name', $b) ? str($b, 'name', 100, true) : $u['name'];
    $phone = array_key_exists('phone', $b) ? (str($b, 'phone', 30) ?? '') : $u['phone'];
    q('UPDATE users SET name = ?, phone = ? WHERE id = ?', [$name, $phone, $u['id']]);
    out(['user' => userOut(row('SELECT id, name, email, phone, role FROM users WHERE id = ?', [$u['id']]))]);
}

function h_change_password(): void
{
    $u = currentUser();
    $b = body();
    $old = (string)($b['oldPassword'] ?? '');
    $new = (string)($b['newPassword'] ?? '');
    $full = row('SELECT password_hash FROM users WHERE id = ?', [$u['id']]);
    if (!password_verify($old, $full['password_hash'])) {
        throw new HttpError(422, 'Password lama salah');
    }
    if (strlen($new) < 6) {
        throw new HttpError(422, 'Password baru minimal 6 karakter');
    }
    q('UPDATE users SET password_hash = ? WHERE id = ?', [password_hash($new, PASSWORD_DEFAULT), $u['id']]);
    out(['ok' => true]);
}

// ============================================================== BRANCHES

function h_branches(): void
{
    currentUser();
    $list = rows('SELECT id, name, address FROM branches ORDER BY name');
    out($list);
}

function h_branch_update(array $p): void
{
    requireAdmin();
    $b = body();
    $name = str($b, 'name', 100, true);
    $addr = str($b, 'address', 255) ?? '';
    q('UPDATE branches SET name = ?, address = ? WHERE id = ?', [$name, $addr, $p['id']]);
    out(['ok' => true]);
}

// ================================================================ PHOTOS

/** Foto banyak pemilik sekaligus: [ownerId => [ {id,url}, ... ]]. */
function photosFor(string $type, array $ids): array
{
    if (!$ids) {
        return [];
    }
    $in = implode(',', array_fill(0, count($ids), '?'));
    $rs = rows("SELECT id, owner_id, file FROM photos WHERE owner_type = ? AND owner_id IN ($in) ORDER BY sort_order, id",
        array_merge([$type], array_values($ids)));
    $map = [];
    foreach ($rs as $r) {
        $map[$r['owner_id']][] = ['id' => (int)$r['id'], 'url' => fileUrl($r['file'])];
    }
    return $map;
}

function ownerTable(string $type): string
{
    if ($type === 'destinations' || $type === 'homestays') {
        return $type;
    }
    throw new HttpError(404, 'Jenis tidak dikenal');
}

function h_photos_add(array $p): void
{
    requireAdmin();
    $type = ownerTable($p['type']);
    $id = $p['id'];
    if (!row("SELECT id FROM $type WHERE id = ?", [$id])) {
        throw new HttpError(404, 'Data tidak ditemukan');
    }
    $files = uploadedFiles('files');
    if (!$files) {
        throw new HttpError(422, 'Tidak ada file yang diunggah');
    }
    $saved = [];
    try {
        $next = (int)scalar('SELECT COALESCE(MAX(sort_order), 0) FROM photos WHERE owner_type = ? AND owner_id = ?', [$type, $id]);
        foreach ($files as $f) {
            $rel = saveImage($f, $type);
            $saved[] = $rel;
            q('INSERT INTO photos (owner_type, owner_id, file, sort_order) VALUES (?,?,?,?)', [$type, $id, $rel, ++$next]);
        }
    } catch (Throwable $e) {
        // Batalkan semua foto dari unggahan ini bila ada yang gagal.
        foreach ($saved as $rel) {
            q('DELETE FROM photos WHERE file = ?', [$rel]);
            deleteStored($rel);
        }
        throw $e;
    }
    out(['count' => count($saved)], 201);
}

function h_photo_delete(array $p): void
{
    requireAdmin();
    $r = row('SELECT id, file FROM photos WHERE id = ?', [(int)$p['id']]);
    if ($r) {
        q('DELETE FROM photos WHERE id = ?', [$r['id']]);
        deleteStored($r['file']);
    }
    out(['ok' => true]);
}

function h_photo_cover(array $p): void
{
    requireAdmin();
    $r = row('SELECT id, owner_type, owner_id FROM photos WHERE id = ?', [(int)$p['id']]);
    if (!$r) {
        throw new HttpError(404, 'Foto tidak ditemukan');
    }
    $min = (int)scalar('SELECT MIN(sort_order) FROM photos WHERE owner_type = ? AND owner_id = ?', [$r['owner_type'], $r['owner_id']]);
    q('UPDATE photos SET sort_order = ? WHERE id = ?', [$min - 1, $r['id']]);
    out(['ok' => true]);
}

function deletePhotosOf(string $type, string $id): void
{
    foreach (rows('SELECT file FROM photos WHERE owner_type = ? AND owner_id = ?', [$type, $id]) as $r) {
        deleteStored($r['file']);
    }
    q('DELETE FROM photos WHERE owner_type = ? AND owner_id = ?', [$type, $id]);
}

/** Sajikan file foto (dengan header CORS agar tampil di Chrome). */
function h_file(array $p): void
{
    $dir = $p['dir'];
    $name = $p['name'];
    if (!in_array($dir, ['destinations', 'homestays', 'proofs'], true)
        || !preg_match('/^[a-f0-9]{24}\.(jpg|png|webp|gif)$/', $name, $m)) {
        throw new HttpError(404, 'File tidak ditemukan');
    }
    $path = __DIR__ . '/storage/' . $dir . '/' . $name;
    if (!is_file($path)) {
        throw new HttpError(404, 'File tidak ditemukan');
    }
    $types = ['jpg' => 'image/jpeg', 'png' => 'image/png', 'webp' => 'image/webp', 'gif' => 'image/gif'];
    header('Content-Type: ' . $types[$m[1]]);
    header('Content-Length: ' . filesize($path));
    header('Cache-Control: public, max-age=31536000, immutable');
    readfile($path);
    exit;
}

// ============================================================ DESTINATIONS

function destOut(array $r, array $photos): array
{
    return [
        'id' => $r['id'],
        'name' => $r['name'],
        'category' => $r['category'],
        'description' => (string)$r['description'],
        'openHours' => $r['open_hours'],
        'price' => (int)$r['price'],
        'active' => (bool)$r['active'],
        'photos' => $photos[$r['id']] ?? [],
    ];
}

function h_destinations(): void
{
    $admin = isAdmin();
    $rs = rows('SELECT * FROM destinations' . ($admin ? '' : ' WHERE active = 1') . ' ORDER BY name');
    $ph = photosFor('destinations', array_column($rs, 'id'));
    out(array_map(fn($r) => destOut($r, $ph), $rs));
}

function h_destination(array $p): void
{
    $admin = isAdmin();
    $r = row('SELECT * FROM destinations WHERE id = ?', [$p['id']]);
    if (!$r || (!$admin && !$r['active'])) {
        throw new HttpError(404, 'Destinasi tidak ditemukan');
    }
    out(destOut($r, photosFor('destinations', [$r['id']])));
}

function h_destination_create(): void
{
    requireAdmin();
    $b = body();
    $id = newId();
    q('INSERT INTO destinations (id, name, category, description, open_hours, price, active, created_at) VALUES (?,?,?,?,?,?,?,?)', [
        $id,
        str($b, 'name', 150, true),
        str($b, 'category', 50) ?? '',
        str($b, 'description', 5000) ?? '',
        str($b, 'openHours', 50) ?? '',
        max(0, (int)($b['price'] ?? 0)),
        isset($b['active']) && !$b['active'] ? 0 : 1,
        nowUtc(),
    ]);
    out(['id' => $id], 201);
}

function h_destination_update(array $p): void
{
    requireAdmin();
    $b = body();
    $set = [];
    $val = [];
    $map = ['name' => 'name', 'category' => 'category', 'description' => 'description', 'openHours' => 'open_hours'];
    foreach ($map as $k => $col) {
        if (array_key_exists($k, $b)) {
            $set[] = "$col = ?";
            $val[] = $k === 'name' ? str($b, $k, 150, true) : (str($b, $k, 5000) ?? '');
        }
    }
    if (array_key_exists('price', $b)) {
        $set[] = 'price = ?';
        $val[] = max(0, (int)$b['price']);
    }
    if (array_key_exists('active', $b)) {
        $set[] = 'active = ?';
        $val[] = $b['active'] ? 1 : 0;
    }
    if ($set) {
        $set[] = 'updated_at = ?';
        $val[] = nowUtc();
        $val[] = $p['id'];
        q('UPDATE destinations SET ' . implode(', ', $set) . ' WHERE id = ?', $val);
    }
    out(['ok' => true]);
}

function h_destination_delete(array $p): void
{
    requireAdmin();
    deletePhotosOf('destinations', $p['id']);
    q('DELETE FROM destinations WHERE id = ?', [$p['id']]);
    out(['ok' => true]);
}

// ============================================================== HOMESTAYS

function homestayOut(array $r, array $photos): array
{
    $fac = json_decode((string)$r['facilities'], true);
    return [
        'id' => $r['id'],
        'branchId' => $r['branch_id'],
        'name' => $r['name'],
        'pricePerNight' => (int)$r['price_per_night'],
        'capacity' => (int)$r['capacity'],
        'facilities' => is_array($fac) ? $fac : [],
        'active' => (bool)$r['active'],
        'photos' => $photos[$r['id']] ?? [],
    ];
}

function h_homestays(): void
{
    $admin = isAdmin();
    $where = [];
    $par = [];
    if (!$admin) {
        $where[] = 'active = 1';
    }
    if (!empty($_GET['branchId'])) {
        $where[] = 'branch_id = ?';
        $par[] = (string)$_GET['branchId'];
    }
    $rs = rows('SELECT * FROM homestays' . ($where ? ' WHERE ' . implode(' AND ', $where) : '') . ' ORDER BY name', $par);
    $ph = photosFor('homestays', array_column($rs, 'id'));
    out(array_map(fn($r) => homestayOut($r, $ph), $rs));
}

function h_homestay(array $p): void
{
    $admin = isAdmin();
    $r = row('SELECT * FROM homestays WHERE id = ?', [$p['id']]);
    if (!$r || (!$admin && !$r['active'])) {
        throw new HttpError(404, 'Kamar tidak ditemukan');
    }
    out(homestayOut($r, photosFor('homestays', [$r['id']])));
}

function facilitiesJson(array $b): string
{
    $f = $b['facilities'] ?? [];
    if (!is_array($f)) {
        $f = [];
    }
    $f = array_values(array_filter(array_map(fn($x) => trim((string)$x), $f), fn($x) => $x !== ''));
    return json_encode($f, JSON_UNESCAPED_UNICODE);
}

function h_homestay_create(): void
{
    requireAdmin();
    $b = body();
    $branch = str($b, 'branchId', 40, true);
    if (!row('SELECT id FROM branches WHERE id = ?', [$branch])) {
        throw new HttpError(422, 'Cabang tidak ditemukan');
    }
    $id = newId();
    q('INSERT INTO homestays (id, branch_id, name, price_per_night, capacity, facilities, active, created_at) VALUES (?,?,?,?,?,?,?,?)', [
        $id, $branch,
        str($b, 'name', 100, true),
        max(0, (int)($b['pricePerNight'] ?? 0)),
        max(1, (int)($b['capacity'] ?? 1)),
        facilitiesJson($b),
        isset($b['active']) && !$b['active'] ? 0 : 1,
        nowUtc(),
    ]);
    out(['id' => $id], 201);
}

function h_homestay_update(array $p): void
{
    requireAdmin();
    $b = body();
    $set = [];
    $val = [];
    if (array_key_exists('branchId', $b)) {
        $set[] = 'branch_id = ?';
        $val[] = str($b, 'branchId', 40, true);
    }
    if (array_key_exists('name', $b)) {
        $set[] = 'name = ?';
        $val[] = str($b, 'name', 100, true);
    }
    if (array_key_exists('pricePerNight', $b)) {
        $set[] = 'price_per_night = ?';
        $val[] = max(0, (int)$b['pricePerNight']);
    }
    if (array_key_exists('capacity', $b)) {
        $set[] = 'capacity = ?';
        $val[] = max(1, (int)$b['capacity']);
    }
    if (array_key_exists('facilities', $b)) {
        $set[] = 'facilities = ?';
        $val[] = facilitiesJson($b);
    }
    if (array_key_exists('active', $b)) {
        $set[] = 'active = ?';
        $val[] = $b['active'] ? 1 : 0;
    }
    if ($set) {
        $set[] = 'updated_at = ?';
        $val[] = nowUtc();
        $val[] = $p['id'];
        q('UPDATE homestays SET ' . implode(', ', $set) . ' WHERE id = ?', $val);
    }
    out(['ok' => true]);
}

function h_homestay_delete(array $p): void
{
    requireAdmin();
    deletePhotosOf('homestays', $p['id']);
    q("DELETE FROM availability WHERE homestay_id = ? AND status = 'blocked'", [$p['id']]);
    q('DELETE FROM homestays WHERE id = ?', [$p['id']]);
    out(['ok' => true]);
}

// ================================================================== SEED

function h_seed(): void
{
    requireAdmin();
    if ((int)scalar('SELECT COUNT(*) FROM branches') > 0) {
        throw new HttpError(409, 'Data contoh sudah ada');
    }
    $pdo = db();
    $pdo->beginTransaction();
    try {
        $now = nowUtc();
        for ($i = 1; $i <= 3; $i++) {
            $bid = "cabang$i";
            q('INSERT INTO branches (id, name, address) VALUES (?,?,?)', [$bid, "Cabang $i", "[Alamat cabang $i]"]);
            q('INSERT INTO homestays (id, branch_id, name, price_per_night, capacity, facilities, active, created_at) VALUES (?,?,?,?,?,?,1,?)',
                ["{$bid}_std", $bid, 'Kamar Standar', 250000, 2, json_encode(['WiFi', 'AC', 'Air panas']), $now]);
            q('INSERT INTO homestays (id, branch_id, name, price_per_night, capacity, facilities, active, created_at) VALUES (?,?,?,?,?,?,1,?)',
                ["{$bid}_fam", $bid, 'Kamar Keluarga', 400000, 4, json_encode(['WiFi', 'AC', 'Air panas', 'Parkir']), $now]);
        }
        $dest = [
            ['barelang', 'Jembatan Barelang', 'Sejarah', 25000],
            ['pulau-abang', 'Pulau Abang', 'Pantai', 50000],
            ['ocarina', 'Mega Wisata Ocarina', 'Alam', 30000],
            ['nongsa', 'Pantai Nongsa', 'Pantai', 20000],
        ];
        foreach ($dest as $d) {
            q('INSERT INTO destinations (id, name, category, description, open_hours, price, active, created_at) VALUES (?,?,?,?,?,?,1,?)',
                [$d[0], $d[1], $d[2], 'Contoh deskripsi. Ubah dari panel admin.', '08.00 - 17.00', $d[3], $now]);
        }
        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack();
        throw $e;
    }
    out(['ok' => true], 201);
}
