<?php
declare(strict_types=1);

/**
 * Seed the installation (INS-02): idempotent, needs no inference provider, changes nothing on a second run.
 *   - loads methodology/ into methodology_versions, once per version (the seed every new project starts from)
 *   - creates this installation's keypair for handoffs, once (docs/m0-platform-inventory.md, decision E)
 *   - sets the mode from SKILLIKS_MODE, only while no organization exists
 * The installer runs it after the migrations (maludb-os.json, database.provision → deploy/os-provision.sh).
 *   php bin/seed.php [--methodology <dir>]
 */
if (PHP_SAPI !== 'cli') { fwrite(STDERR, "CLI only.\n"); exit(1); }
require_once dirname(__DIR__) . '/app/bootstrap.php';

$at = array_search('--methodology', $argv, true);
$dir = $at !== false ? (string) ($argv[$at + 1] ?? '') : APP_ROOT . '/methodology';
$pdo = db();
$did = [];

// 1. The methodology. bin/skilliks is the one reader and validator of the format; it exports JSON.
$cmd = escapeshellarg(APP_ROOT . '/bin/skilliks') . ' --methodology ' . escapeshellarg($dir) . ' export';
exec($cmd . ' 2>&1', $lines, $code);
$json = implode("\n", $lines);
$doc = $code === 0 ? json_decode($json, true) : null;
if (!is_array($doc) || !is_int($doc['version'] ?? null)) {
    fwrite(STDERR, "seed: the methodology did not validate:\n" . $json . "\n");
    exit(1);
}
$canonical = json_encode($doc, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
$digest = hash('sha256', $canonical);
$have = $pdo->prepare('SELECT digest FROM methodology_versions WHERE version = :v');
$have->execute(['v' => $doc['version']]);
$existing = $have->fetchColumn();
if ($existing === false) {
    $pdo->prepare('INSERT INTO methodology_versions (version, name, document, digest) VALUES (:v, :n, :d, :h)')
        ->execute(['v' => $doc['version'], 'n' => (string) $doc['name'], 'd' => $canonical, 'h' => $digest]);
    $did[] = 'loaded methodology version ' . $doc['version'];
} elseif ($existing !== $digest) {
    // A project keeps the version it started with (NFR-07): a changed methodology needs a new version number.
    fwrite(STDERR, "seed: methodology version {$doc['version']} is already loaded with different content. Raise `version` in methodology.yaml.\n");
    exit(1);
}

// 2. The installation's keypair. The private key is a file, never a row (NFR-01).
$identity = $pdo->query('SELECT instance_uuid, public_key FROM instance_identity WHERE id = 1')->fetch();
if ($identity['public_key'] === null) {
    $path = (string) env('INSTANCE_KEY_PATH', APP_ROOT . '/config/instance.key');
    if (!function_exists('sodium_crypto_sign_keypair')) {
        fwrite(STDERR, "seed: the sodium extension is missing; the installation has no key yet (handoffs will not work).\n");
    } else {
        $pair = sodium_crypto_sign_keypair();
        $old = umask(0077);
        $ok = @file_put_contents($path, base64_encode(sodium_crypto_sign_secretkey($pair)) . "\n") !== false;
        umask($old);
        if (!$ok) {
            fwrite(STDERR, "seed: cannot write {$path}; the installation has no key yet.\n");
        } else {
            $pdo->prepare('UPDATE instance_identity SET public_key = :k, private_key_ref = :p, updated_at = now() WHERE id = 1 AND public_key IS NULL')
                ->execute(['k' => base64_encode(sodium_crypto_sign_publickey($pair)), 'p' => $path]);
            $did[] = 'created the installation key';
        }
    }
}

// 3. The mode, while it can still be chosen.
$mode = (string) env('SKILLIKS_MODE', '');
if (in_array($mode, ['consultant', 'customer'], true)) {
    $st = $pdo->prepare('UPDATE app_settings SET mode = :m WHERE id = 1 AND mode <> :m AND NOT EXISTS (SELECT 1 FROM customer_organizations)');
    $st->execute(['m' => $mode]);
    if ($st->rowCount() === 1) {
        $did[] = 'set the mode to ' . $mode;
    }
}

if ($did !== []) {
    log_activity($pdo, 'installation.seed', null, null, ['actor_member_id' => null, 'after' => ['did' => $did]]);
}
echo $did === [] ? "seed: nothing to do.\n" : 'seed: ' . implode('; ', $did) . ".\n";
