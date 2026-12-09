<?php
declare(strict_types=1);

/**
 * Who is asking, and what they may do — without a password anywhere.
 *
 * A person arrives with the kernel's hand-off token (html/sso.php) and holds a session listed in
 * member_sessions; an agent or the kernel's actions server arrives with the tenant's signed action
 * token. The verifiers are the kernel's own (app/auth.php there, A3/A7), copied so one key signs
 * everything across the estate. Gates mirror the SQL rules (db/001, db/005, db/006).
 */

// ---- session accessors --------------------------------------------------------------------
function is_logged_in(): bool
{
    return !empty($_SESSION['member_id']);
}

function current_member(): ?array
{
    static $member = null;
    if (!is_logged_in()) {
        return null;
    }
    if ($member === null) {
        $member = find_member_by_id(db(), (int) $_SESSION['member_id']);
    }
    return $member ?: null;
}

function current_member_id(): ?int
{
    return is_logged_in() ? (int) $_SESSION['member_id'] : null;
}

function find_member_by_id(PDO $pdo, int $id): ?array
{
    $st = $pdo->prepare('SELECT id, member_kind, display_name, email, business_role, is_external, status, capability, job_title, phone, timezone FROM members WHERE id = :id');
    $st->execute(['id' => $id]);
    $row = $st->fetch();
    return $row === false ? null : $row;
}

function member_timezone(): string
{
    return (string) (current_member()['timezone'] ?? 'UTC');
}

// ---- the session list (sign-on-and-directory.md §2) ---------------------------------------
function session_hash(string $sessionId): string
{
    return hash('sha256', $sessionId);
}

function session_open(PDO $pdo, int $memberId, string $sessionId): void
{
    $pdo->prepare('INSERT INTO member_sessions (session_hash, member_id) VALUES (:h, :m) ON CONFLICT (session_hash) DO UPDATE SET member_id = EXCLUDED.member_id, ended_at = NULL, ended_by = NULL, last_seen_at = now()')
        ->execute(['h' => session_hash($sessionId), 'm' => $memberId]);
}

function session_is_listed(PDO $pdo, string $sessionId): bool
{
    $st = $pdo->prepare('SELECT 1 FROM member_sessions WHERE session_hash = :h AND ended_at IS NULL');
    $st->execute(['h' => session_hash($sessionId)]);
    return $st->fetchColumn() !== false;
}

function session_touch(PDO $pdo, string $sessionId): void
{
    static $done = false;
    if ($done) {
        return;
    }
    $done = true;
    $pdo->prepare("UPDATE member_sessions SET last_seen_at = now() WHERE session_hash = :h AND last_seen_at < now() - interval '1 minute'")
        ->execute(['h' => session_hash($sessionId)]);
}

/** End this browser session (own sign-out, or a mirror row that no longer admits the person). */
function end_session(PDO $pdo, string $by): void
{
    if (session_status() === PHP_SESSION_ACTIVE) {
        $pdo->prepare('UPDATE member_sessions SET ended_at = now(), ended_by = :by WHERE session_hash = :h AND ended_at IS NULL')
            ->execute(['by' => $by, 'h' => session_hash(session_id())]);
        $_SESSION = [];
        session_regenerate_id(true);
        session_destroy();
    }
}

/** End every session Skilliks AI holds for a member (the kernel's sign-out notice). Returns how many. */
function end_member_sessions(PDO $pdo, int $memberId, string $by): int
{
    $st = $pdo->prepare('UPDATE member_sessions SET ended_at = now(), ended_by = :by WHERE member_id = :m AND ended_at IS NULL');
    $st->execute(['by' => $by, 'm' => $memberId]);
    return $st->rowCount();
}

// ---- gates (PHP mirrors of the SQL rules; the views still decide the rows) ------------------
function require_login(): void
{
    if (!is_logged_in()) {
        if (wants_json()) {
            json_error('unauthorized', 'Sign in required.', 401);
        }
        redirect(launcher_url('app=' . rawurlencode(app_key())));
    }
}

/** Looks after the installation: the super-admin, or a human holding installation.admin (db/005). Opens no project. */
function is_skilliks_admin(): bool
{
    static $v = null;
    return $v ??= db_bool(db(), 'SELECT skilliks_is_admin()');
}

/** A right one of the member's roles gives business-wide (db/005; roles from the kernel's claims and feed). */
function has_right(string $right): bool
{
    static $cache = [];
    return $cache[$right] ??= db_bool(db(), 'SELECT skilliks_has_right(:r)', ['r' => $right]);
}

function is_super_admin(): bool
{
    static $v = null;
    return $v ??= db_bool(db(), 'SELECT app_is_super_admin()');
}

function is_dept_admin(): bool
{
    static $v = null;
    return $v ??= db_bool(db(), 'SELECT app_is_dept_admin()');
}

function is_admin_of(int $departmentId): bool
{
    return db_bool(db(), 'SELECT app_is_admin_of(:d)', ['d' => $departmentId]);
}

function can_admin_member(int $memberId): bool
{
    return db_bool(db(), 'SELECT app_can_admin_member(:m)', ['m' => $memberId]);
}

// ---- the tenant boundary (db/006). An id alone never authorizes (specification invariant 2). ----
/** A live member of the customer organization. Being an administrator opens nothing here (IAM-03). */
function in_organization(int $organizationId): bool
{
    static $cache = [];
    return $cache[$organizationId] ??= db_bool(db(), 'SELECT skilliks_in_organization(:o)', ['o' => $organizationId]);
}

/** Holds a live role on the project, in an organization they still belong to. */
function in_project(int $projectId): bool
{
    static $cache = [];
    return $cache[$projectId] ??= db_bool(db(), 'SELECT skilliks_in_project(:p)', ['p' => $projectId]);
}

/** A capability on a project (optionally for one module): by a project role, or by a live delegation (IAM-02). */
function can(int $projectId, string $capability, ?int $moduleId = null): bool
{
    static $cache = [];
    return $cache[$projectId . '#' . $capability . '#' . ($moduleId ?? 0)]
        ??= db_bool(db(), 'SELECT skilliks_can(:p, :c, :m)', ['p' => $projectId, 'c' => $capability, 'm' => $moduleId]);
}

/** Only the authoritative copy of a project is written to (specification 11). */
function project_writable(int $projectId): bool
{
    return db_bool(db(), 'SELECT skilliks_project_writable(:p)', ['p' => $projectId]);
}

/** A human at the keyboard or an agent under a token — never an agent on a person-only screen. */
function require_human(): void
{
    if ((current_member()['member_kind'] ?? '') !== 'human') {
        refuse(403, 'This is for people; an agent uses the tools.');
    }
}

function require_admin(): void
{
    require_login();
    if (!is_skilliks_admin()) {
        refuse(403, 'This needs the Administrator role, or the super-admin.');
    }
}

function require_super(): void
{
    require_login();
    if (!is_super_admin()) {
        refuse(403, 'This needs the super-admin.');
    }
}

function require_admin_of(int $departmentId): void
{
    require_login();
    if (!is_skilliks_admin() && !is_admin_of($departmentId)) {
        refuse(403, 'This needs an administrator of that department, or a Skilliks AI admin.');
    }
}

/**
 * Every refused gate is logged (activity question 25: who tried to act beyond their role), then
 * answered. What the caller may not see is "not found", never "forbidden" (API-03).
 */
function refuse_logged(int $status, string $message, string $asked, array $context = []): never
{
    log_activity(db(), 'authorization.refuse', $context['entity_type'] ?? null, $context['entity_id'] ?? null, [
        'organization_id' => $context['organization_id'] ?? null, 'project_id' => $context['project_id'] ?? null,
        'after' => ['asked' => $asked, 'status' => $status],
    ]);
    refuse($status, $message);
}

function require_right(string $right): void
{
    require_login();
    if (!has_right($right)) {
        refuse_logged(403, 'You may not do that here.', $right);
    }
}

function require_in_organization(int $organizationId): void
{
    require_login();
    if (!in_organization($organizationId)) {
        refuse_logged(404, 'Not found.', 'organization', ['entity_type' => 'organization', 'entity_id' => $organizationId]);
    }
}

function require_in_project(int $projectId): void
{
    require_login();
    if (!in_project($projectId)) {
        refuse_logged(404, 'Not found.', 'project', ['entity_type' => 'project', 'entity_id' => $projectId]);
    }
}

/** The gate of every action inside a project: a member, holding the capability, on the writable copy. */
function require_capability(int $projectId, string $capability, ?int $moduleId = null, bool $write = true): void
{
    require_in_project($projectId);
    if (!can($projectId, $capability, $moduleId)) {
        refuse_logged(403, 'Your role on this project does not allow that.', $capability, ['project_id' => $projectId]);
    }
    if ($write && !project_writable($projectId)) {
        refuse(409, 'This project is read-only here: it is frozen, archived, or has moved to another installation.');
    }
}

/** A person, never an agent: approvals, grants, data boundaries, release authorization (IAM-04). */
function require_human_actor(string $asked): void
{
    if ((current_member()['member_kind'] ?? '') !== 'human' || current_agent_run_id() !== null) {
        refuse_logged(403, 'Only a person can do that.', $asked . ' (agent)');
    }
}

// ---- the tenant's keys and the token shapes (copied from the kernel, A3/A7) -----------------
function action_token_key(): string
{
    $k = (string) env('ACTION_TOKEN_KEY', '');
    if (strlen($k) < 32) {
        throw new RuntimeException('ACTION_TOKEN_KEY is not configured.');
    }
    return $k;
}

function base64url_decode(string $text): string|false
{
    return base64_decode(strtr($text, '-_', '+/') . str_repeat('=', (4 - strlen($text) % 4) % 4), true);
}

/** [member_id, nonce] for a valid hand-off token bound to THIS application, else null. */
function verify_sso_token(string $token, string $expectedAppKey): ?array
{
    $parts = explode('.', $token);
    if (count($parts) !== 5) {
        return null;
    }
    [$mid, $exp, $app, $nonce, $mac] = $parts;
    if (!ctype_digit($mid) || !ctype_digit($exp) || (int) $exp < time() || $app !== $expectedAppKey
        || !preg_match('/^[a-f0-9]{32}$/', $nonce)) {
        return null;
    }
    $expected = hash_hmac('sha256', 'sso:' . $mid . '.' . $exp . '.' . $app . '.' . $nonce, action_token_key());
    return hash_equals($expected, $mac) ? [(int) $mid, $nonce] : null;
}

function verify_sso_claims(string $signed): ?array
{
    $dot = strrpos($signed, '.');
    if ($dot === false) {
        return null;
    }
    $text = substr($signed, 0, $dot);
    $mac = substr($signed, $dot + 1);
    if (!hash_equals(hash_hmac('sha256', $text, action_token_key()), $mac)) {
        return null;
    }
    $json = base64url_decode($text);
    $claims = $json === false ? null : json_decode($json, true);
    return is_array($claims) ? $claims : null;
}

function verify_sso_logout_notice(string $notice, string $expectedAppKey, int $ttlSeconds = 120): ?int
{
    $parts = explode('.', $notice);
    if (count($parts) !== 4) {
        return null;
    }
    [$mid, $issued, $app, $mac] = $parts;
    if (!ctype_digit($mid) || !ctype_digit($issued) || $app !== $expectedAppKey || abs(time() - (int) $issued) > $ttlSeconds) {
        return null;
    }
    $expected = hash_hmac('sha256', 'sso-logout:' . $mid . '.' . $issued . '.' . $app, action_token_key());
    return hash_equals($expected, $mac) ? (int) $mid : null;
}

/** [member_id, run_id|null] from a token's signature alone (no relay) — what a replay carries. */
function verify_token_signature(string $token): ?array
{
    $parts = explode('.', $token);
    if (count($parts) === 4) {
        [$mid, $exp, $run, $sig] = $parts;
        if (!ctype_digit($mid) || !ctype_digit($exp) || !ctype_digit($run) || time() > (int) $exp) {
            return null;
        }
        $expected = hash_hmac('sha256', 'run:' . $mid . '.' . $exp . '.' . $run, action_token_key());
        return hash_equals($expected, (string) $sig) ? [(int) $mid, (int) $run] : null;
    }
    if (count($parts) !== 3) {
        return null;
    }
    [$mid, $exp, $sig] = $parts;
    if (!ctype_digit($mid) || !ctype_digit($exp) || time() > (int) $exp) {
        return null;
    }
    return hash_equals(hash_hmac('sha256', $mid . '.' . $exp, action_token_key()), (string) $sig) ? [(int) $mid, null] : null;
}

/**
 * The member an action token speaks for, or null. A run token (four parts) is honoured only with
 * the relay signature the kernel's actions server adds — the agent never holds the relay key.
 */
function verify_action_token(string $token, string $relay = ''): ?int
{
    $parts = explode('.', $token);
    if (count($parts) === 4) {
        $signed = verify_token_signature($token);
        if ($signed === null) {
            return null;
        }
        $relayKey = (string) env('ACTIONS_RELAY_KEY', '');
        if (strlen($relayKey) < 32 || $relay === '' || !hash_equals(hash_hmac('sha256', $token, $relayKey), $relay)) {
            return null;
        }
        return $signed[0];
    }
    if (count($parts) !== 3) {
        return null;
    }
    $signed = verify_token_signature($token);
    return $signed === null ? null : $signed[0];
}

function action_token_run_id(string $token): ?int
{
    $parts = explode('.', $token);
    return count($parts) === 4 && ctype_digit($parts[2]) ? (int) $parts[2] : null;
}

function current_agent_run_id(): ?int
{
    return $GLOBALS['__agent_run_id'] ?? null;
}

function is_action_authed(): bool
{
    return !empty($GLOBALS['__action_authed']);
}

// ---- the kernel's run-facts call (agents.md, A7 b) ------------------------------------------
/**
 * What the kernel says about the token a caller presented: {valid, is_agent, member_id, run_id,
 * request_id, trigger, is_eval, run_status, endpoints[]}. Null when the kernel cannot be reached —
 * callers fail closed on null exactly as on valid:false.
 */
function run_facts(string $token): ?array
{
    static $cache = [];
    if ($token === '') {
        return null;
    }
    if (array_key_exists($token, $cache)) {
        return $cache[$token];
    }
    $answer = kernel_call('POST', '/api/v1/runs/facts.php', ['token' => $token]);
    $cache[$token] = ($answer !== null && $answer['status'] === 200 && is_array($answer['body'])) ? $answer['body'] : null;
    return $cache[$token];
}

/**
 * One call to the kernel's internal API with the application token. Returns
 * ['status' => int, 'body' => array|null, 'request_id' => ?string], or null when unreachable.
 */
function kernel_call(string $method, string $path, ?array $body = null, array $headers = [], int $timeout = 15): ?array
{
    $base = rtrim((string) env('OS_INTERNAL_URL', 'http://127.0.0.1:8080'), '/');
    $token = (string) env('OS_APPLICATION_TOKEN', '');
    if ($token === '') {
        error_log('kernel_call: OS_APPLICATION_TOKEN is not configured');
        return null;
    }
    $ch = curl_init($base . $path);
    $hdrs = array_merge([
        'Authorization: Bearer ' . $token,
        'Accept: application/json',
        'X-Request-Id: ' . request_id(),
    ], $headers);
    $opts = [CURLOPT_RETURNTRANSFER => true, CURLOPT_HEADER => true, CURLOPT_CONNECTTIMEOUT => 3,
             CURLOPT_TIMEOUT => $timeout, CURLOPT_CUSTOMREQUEST => $method];
    if ($body !== null) {
        $hdrs[] = 'Content-Type: application/json';
        $opts[CURLOPT_POSTFIELDS] = json_encode($body, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
    }
    $opts[CURLOPT_HTTPHEADER] = $hdrs;
    curl_setopt_array($ch, $opts);
    $raw = curl_exec($ch);
    if ($raw === false) {
        error_log('kernel_call ' . $method . ' ' . $path . ': ' . curl_error($ch));
        return null;
    }
    $status = (int) curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
    $headerSize = (int) curl_getinfo($ch, CURLINFO_HEADER_SIZE);
    $headerText = substr((string) $raw, 0, $headerSize);
    $bodyText = substr((string) $raw, $headerSize);
    $requestId = null;
    if (preg_match('/^X-Request-Id:\s*(\S+)/mi', $headerText, $m)) {
        $requestId = $m[1];
    }
    $decoded = json_decode($bodyText, true);
    return ['status' => $status, 'body' => is_array($decoded) ? $decoded : null, 'request_id' => $requestId];
}
