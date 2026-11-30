<?php
declare(strict_types=1);

// Alur status:
//   awaiting_payment (tanggal terkunci, 30 menit, ada Virtual Account)
//     -> pending   (bukti bayar/DP diunggah, masuk antrian admin)
//     -> confirmed (admin, berurutan: yang pesan lebih dulu diproses dulu)
//     -> rejected  (admin)
//   awaiting_payment -> cancelled (user batal / waktu habis)
//
// Semua perubahan memakai transaksi MySQL. Primary key (homestay_id, date) di tabel
// availability membuat database sendiri menolak dua pesanan untuk kamar+malam yang sama.

function moneyOrNull($v): ?int
{
    return $v === null ? null : (int)$v;
}

function bookingOut(array $r): array
{
    $ids = json_decode((string)($r['destination_ids'] ?? ''), true);
    $names = json_decode((string)($r['destination_names'] ?? ''), true);
    return [
        'id' => $r['id'],
        'userId' => (int)$r['user_id'],
        'userName' => $r['user_name'],
        'type' => $r['type'],
        'homestayId' => $r['homestay_id'],
        'homestayName' => $r['homestay_name'],
        'branchName' => $r['branch_name'],
        'checkIn' => $r['check_in'],
        'checkOut' => $r['check_out'],
        'nights' => $r['nights'] === null ? null : (int)$r['nights'],
        'guests' => $r['guests'] === null ? null : (int)$r['guests'],
        'destinationIds' => is_array($ids) ? $ids : [],
        'destinationNames' => is_array($names) ? $names : [],
        'participants' => $r['participants'] === null ? null : (int)$r['participants'],
        'tourDate' => $r['tour_date'],
        'withGuide' => (bool)$r['with_guide'],
        'totalPrice' => (int)$r['total_price'],
        'vaNumber' => $r['va_number'],
        'status' => $r['status'],
        'statusReason' => $r['status_reason'],
        'paymentType' => $r['payment_type'],
        'paidAmount' => moneyOrNull($r['paid_amount']),
        'paymentProofUrl' => $r['payment_proof_file'] ? fileUrl($r['payment_proof_file']) : null,
        'paidAt' => iso($r['paid_at']),
        'confirmedAt' => iso($r['confirmed_at']),
        'createdAt' => iso($r['created_at']),
        'updatedAt' => iso($r['updated_at']),
        'expiresAt' => iso($r['expires_at']),
    ];
}

function generateVa(): string
{
    $d = '';
    for ($i = 0; $i < 14; $i++) {
        $d .= (string)random_int(0, 9);
    }
    return VA_PREFIX . $d;
}

/** Lepas semua pesanan belum bayar yang sudah lewat waktu, beserta kunci tanggalnya. */
function sweepExpired(): int
{
    $now = nowUtc();
    $n = 0;
    $ids = rows("SELECT id FROM bookings WHERE status = 'awaiting_payment' AND expires_at < ?", [$now]);
    foreach ($ids as $r) {
        try {
            releaseBooking($r['id'], 'cancelled', 'awaiting_payment', 'Waktu pembayaran habis');
            $n++;
        } catch (Throwable $e) {
            // sudah berubah oleh proses lain, lewati
        }
    }
    // Kunci sisa yang kedaluwarsa (bukan milik pesanan yang masih berjalan).
    q("DELETE FROM availability WHERE status = 'awaiting_payment' AND expires_at < ?", [$now]);
    return $n;
}

/** Ubah status dan lepas kunci tanggal milik pesanan ini. */
function releaseBooking(string $id, string $newStatus, string $onlyFrom, ?string $reason): void
{
    $pdo = db();
    $pdo->beginTransaction();
    try {
        $b = row('SELECT id, status FROM bookings WHERE id = ? FOR UPDATE', [$id]);
        if (!$b) {
            throw new HttpError(404, 'Pesanan tidak ditemukan');
        }
        if ($b['status'] !== $onlyFrom) {
            throw new HttpError(409, 'Status pesanan sudah berubah');
        }
        q('DELETE FROM availability WHERE booking_id = ?', [$id]);
        q('UPDATE bookings SET status = ?, status_reason = ?, updated_at = ? WHERE id = ?',
            [$newStatus, $reason, nowUtc(), $id]);
        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $e;
    }
}

function loadBooking(string $id): array
{
    $b = row('SELECT * FROM bookings WHERE id = ?', [$id]);
    if (!$b) {
        throw new HttpError(404, 'Pesanan tidak ditemukan');
    }
    $u = currentUser();
    if ($u['role'] !== 'admin' && (int)$b['user_id'] !== (int)$u['id']) {
        throw new HttpError(403, 'Pesanan ini bukan milik Anda');
    }
    return $b;
}

// ----------------------------------------------------------- ketersediaan

/** Tanggal terisi satu kamar (untuk kalender pengguna). */
function h_booked_dates(): void
{
    currentUser();
    $hid = (string)($_GET['homestayId'] ?? '');
    if ($hid === '') {
        throw new HttpError(422, 'homestayId wajib diisi');
    }
    sweepExpired();
    $rs = rows('SELECT date FROM availability WHERE homestay_id = ? AND date >= ? ORDER BY date', [$hid, todayLocal()]);
    out(['dates' => array_column($rs, 'date')]);
}

function lockOut(array $r): array
{
    return [
        'homestayId' => $r['homestay_id'],
        'date' => $r['date'],
        'bookingId' => $r['booking_id'],
        'userName' => $r['user_name'],
        'status' => $r['status'],
        'note' => $r['note'],
        'expiresAt' => iso($r['expires_at']),
    ];
}

/** Semua kunci pada satu tanggal (admin: kalender dan dashboard). */
function h_locks_day(): void
{
    requireAdmin();
    $date = parseDate($_GET['date'] ?? '');
    sweepExpired();
    $rs = rows('SELECT * FROM availability WHERE date = ?', [$date]);
    out(array_map('lockOut', $rs));
}

function h_block(): void
{
    requireAdmin();
    $b = body();
    $hid = str($b, 'homestayId', 40, true);
    $from = parseDate($b['from'] ?? '', 'Tanggal mulai');
    $to = parseDate($b['to'] ?? '', 'Tanggal akhir'); // tidak ikut diblokir
    $note = str($b, 'note', 255) ?? '';
    $n = daysBetween($from, $to);
    if ($n < 1 || $n > 366) {
        throw new HttpError(422, 'Rentang tanggal tidak valid');
    }
    sweepExpired();
    $pdo = db();
    $pdo->beginTransaction();
    try {
        for ($i = 0; $i < $n; $i++) {
            $d = addDays($from, $i);
            try {
                q("INSERT INTO availability (homestay_id, date, booking_id, user_id, user_name, status, expires_at, note)
                   VALUES (?, ?, 'blocked', NULL, 'Diblokir admin', 'blocked', NULL, ?)", [$hid, $d, $note]);
            } catch (PDOException $e) {
                if ($e->getCode() === '23000') {
                    throw new HttpError(409, 'Tanggal ' . tanggalId($d) . ' sudah dipesan', ['date' => $d]);
                }
                throw $e;
            }
        }
        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $e;
    }
    out(['ok' => true], 201);
}

function h_unblock(): void
{
    requireAdmin();
    $b = body();
    q("DELETE FROM availability WHERE homestay_id = ? AND date = ? AND status = 'blocked'",
        [str($b, 'homestayId', 40, true), parseDate($b['date'] ?? '')]);
    out(['ok' => true]);
}

// ------------------------------------------------------------- pemesanan

function h_booking_homestay(): void
{
    $u = currentUser();
    $b = body();
    $hid = str($b, 'homestayId', 40, true);
    $in = parseDate($b['checkIn'] ?? '', 'Tanggal check-in');
    $outD = parseDate($b['checkOut'] ?? '', 'Tanggal check-out');
    $guests = max(1, (int)($b['guests'] ?? 1));
    $nights = daysBetween($in, $outD);

    if ($nights < 1) {
        throw new HttpError(422, 'Check-out harus setelah check-in');
    }
    if ($nights > 60) {
        throw new HttpError(422, 'Maksimal 60 malam per pesanan');
    }
    if ($in < todayLocal()) {
        throw new HttpError(422, 'Check-in tidak boleh di masa lalu');
    }
    $h = row('SELECT h.*, b.name AS branch_name FROM homestays h LEFT JOIN branches b ON b.id = h.branch_id WHERE h.id = ?', [$hid]);
    if (!$h || !$h['active']) {
        throw new HttpError(404, 'Kamar tidak tersedia');
    }
    if ($guests > (int)$h['capacity']) {
        throw new HttpError(422, 'Jumlah tamu melebihi kapasitas kamar');
    }
    $total = (int)$h['price_per_night'] * $nights;
    $bid = newId();
    $now = nowUtc();
    $exp = plusMinutesUtc(PAYMENT_WINDOW_MINUTES);

    sweepExpired();
    $pdo = db();
    $pdo->beginTransaction();
    try {
        q('INSERT INTO bookings (id, user_id, user_name, type, homestay_id, homestay_name, branch_name, check_in, check_out,
              nights, guests, total_price, va_number, status, created_at, expires_at)
           VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)', [
            $bid, $u['id'], $u['name'], 'homestay', $hid, $h['name'], $h['branch_name'] ?? '', $in, $outD,
            $nights, $guests, $total, generateVa(), 'awaiting_payment', $now, $exp,
        ]);
        for ($i = 0; $i < $nights; $i++) {
            $d = addDays($in, $i);
            try {
                q("INSERT INTO availability (homestay_id, date, booking_id, user_id, user_name, status, expires_at)
                   VALUES (?,?,?,?,?,'awaiting_payment',?)", [$hid, $d, $bid, $u['id'], $u['name'], $exp]);
            } catch (PDOException $e) {
                if ($e->getCode() === '23000') {
                    throw new HttpError(409, 'Tanggal ' . tanggalId($d) . ' sudah dipesan', ['date' => $d]);
                }
                throw $e;
            }
        }
        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $e;
    }
    out(['id' => $bid], 201);
}

function h_booking_tour(): void
{
    $u = currentUser();
    $b = body();
    $ids = $b['destinationIds'] ?? [];
    if (!is_array($ids) || !$ids) {
        throw new HttpError(422, 'Pilih minimal 1 destinasi');
    }
    $ids = array_values(array_unique(array_map('strval', $ids)));
    $in = implode(',', array_fill(0, count($ids), '?'));
    $dests = rows("SELECT id, name, price FROM destinations WHERE active = 1 AND id IN ($in)", $ids);
    if (count($dests) !== count($ids)) {
        throw new HttpError(422, 'Ada destinasi yang tidak tersedia');
    }
    $participants = min(50, max(1, (int)($b['participants'] ?? 1)));
    $date = parseDate($b['tourDate'] ?? '', 'Tanggal tour');
    if ($date <= todayLocal()) {
        throw new HttpError(422, 'Tanggal tour harus setelah hari ini');
    }
    $guide = !empty($b['withGuide']);
    $tickets = 0;
    foreach ($dests as $d) {
        $tickets += (int)$d['price'];
    }
    $total = $tickets * $participants + TRANSPORT_FEE + ($guide ? GUIDE_FEE : 0);
    $names = array_column($dests, 'name');
    $bid = newId();

    sweepExpired();
    q('INSERT INTO bookings (id, user_id, user_name, type, destination_ids, destination_names, participants, tour_date,
          with_guide, total_price, va_number, status, created_at, expires_at)
       VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)', [
        $bid, $u['id'], $u['name'], 'tour',
        json_encode(array_column($dests, 'id')), json_encode($names, JSON_UNESCAPED_UNICODE),
        $participants, $date, $guide ? 1 : 0, $total, generateVa(), 'awaiting_payment',
        nowUtc(), plusMinutesUtc(PAYMENT_WINDOW_MINUTES),
    ]);
    out(['id' => $bid], 201);
}

function h_bookings(): void
{
    $u = currentUser();
    sweepExpired();
    if ($u['role'] === 'admin') {
        $rs = rows('SELECT * FROM bookings ORDER BY created_at DESC');
    } else {
        $rs = rows('SELECT * FROM bookings WHERE user_id = ? ORDER BY created_at DESC', [$u['id']]);
    }
    out(array_map('bookingOut', $rs));
}

function h_booking(array $p): void
{
    out(bookingOut(loadBooking($p['id'])));
}

/** Unggah bukti bayar atau DP. Status jadi pending dan timer berhenti. */
function h_booking_pay(array $p): void
{
    $b = loadBooking($p['id']);
    $u = currentUser();
    if ((int)$b['user_id'] !== (int)$u['id']) {
        throw new HttpError(403, 'Pesanan ini bukan milik Anda');
    }
    $type = (string)(body()['type'] ?? '');
    if (!in_array($type, ['full', 'dp'], true)) {
        throw new HttpError(422, 'Jenis pembayaran harus full atau dp');
    }
    $files = uploadedFiles('proof');
    if (!$files) {
        throw new HttpError(422, 'Bukti pembayaran belum dipilih');
    }
    $total = (int)$b['total_price'];
    $amount = $type === 'full' ? $total : (int)round($total * DP_PERCENT / 100);

    $rel = saveImage($files[0], 'proofs');
    $pdo = db();
    $pdo->beginTransaction();
    try {
        $cur = row('SELECT status, expires_at FROM bookings WHERE id = ? FOR UPDATE', [$p['id']]);
        if (!$cur || $cur['status'] !== 'awaiting_payment' || $cur['expires_at'] < nowUtc()) {
            throw new HttpError(410, 'Waktu pembayaran sudah habis');
        }
        if ($b['type'] === 'homestay') {
            $own = (int)scalar('SELECT COUNT(*) FROM availability WHERE booking_id = ?', [$p['id']]);
            if ($own < (int)$b['nights']) {
                throw new HttpError(409, 'Tanggal sudah tidak tersedia');
            }
        }
        q("UPDATE availability SET status = 'pending' WHERE booking_id = ?", [$p['id']]);
        q("UPDATE bookings SET status = 'pending', payment_type = ?, paid_amount = ?, payment_proof_file = ?,
              paid_at = ?, updated_at = ? WHERE id = ?",
            [$type, $amount, $rel, nowUtc(), nowUtc(), $p['id']]);
        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        deleteStored($rel);
        throw $e;
    }
    out(['ok' => true, 'paidAmount' => $amount]);
}

function h_booking_cancel(array $p): void
{
    $b = loadBooking($p['id']);
    $reason = str(body(), 'reason', 255) ?? 'Dibatalkan oleh pengguna';
    releaseBooking($b['id'], 'cancelled', 'awaiting_payment', $reason);
    out(['ok' => true]);
}

// ----------------------------------------------------------------- admin

/** Konfirmasi hanya untuk antrian pending paling lama. */
function h_booking_confirm(array $p): void
{
    requireAdmin();
    $pdo = db();
    $pdo->beginTransaction();
    try {
        $first = row("SELECT id FROM bookings WHERE status = 'pending' ORDER BY created_at ASC, id ASC LIMIT 1 FOR UPDATE");
        if (!$first) {
            throw new HttpError(409, 'Tidak ada pesanan yang menunggu konfirmasi');
        }
        if ($first['id'] !== $p['id']) {
            throw new HttpError(409, 'Selesaikan pesanan dengan antrian lebih awal dulu');
        }
        q("UPDATE availability SET status = 'confirmed' WHERE booking_id = ?", [$p['id']]);
        q("UPDATE bookings SET status = 'confirmed', confirmed_at = ?, updated_at = ? WHERE id = ?",
            [nowUtc(), nowUtc(), $p['id']]);
        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $e;
    }
    out(['ok' => true]);
}

function h_booking_reject(array $p): void
{
    requireAdmin();
    $reason = str(body(), 'reason', 255);
    releaseBooking($p['id'], 'rejected', 'pending', $reason === '' ? null : $reason);
    out(['ok' => true]);
}

function h_booking_complete(array $p): void
{
    requireAdmin();
    $n = q("UPDATE bookings SET status = 'completed', updated_at = ? WHERE id = ? AND status = 'confirmed'",
        [nowUtc(), $p['id']])->rowCount();
    if ($n === 0) {
        throw new HttpError(409, 'Hanya pesanan terkonfirmasi yang bisa diselesaikan');
    }
    out(['ok' => true]);
}

function h_sweep(): void
{
    requireAdmin();
    out(['released' => sweepExpired()]);
}
