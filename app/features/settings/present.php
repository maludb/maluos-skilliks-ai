<?php
declare(strict_types=1);
/** JSON shapes: the settings row, a token (never its value or hash). */

function present_settings(array $s): array
{
    return [
        'mode' => (string) $s['mode'], 'display_name' => (string) $s['display_name'], 'timezone' => (string) $s['timezone'],
        'iteration_length_days' => (int) $s['iteration_length_days'], 'attachment_max_bytes' => (int) $s['attachment_max_bytes'],
        'updated_at' => json_ts($s['updated_at'] ?? null),
    ];
}

function present_token(array $t): array
{
    return [
        'id' => (int) $t['id'], 'label' => (string) $t['label'], 'scope' => (string) $t['scope'],
        'created_at' => json_ts($t['created_at'] ?? null), 'last_used_at' => json_ts($t['last_used_at'] ?? null),
        'revoked_at' => json_ts($t['revoked_at'] ?? null), 'expires_at' => json_ts($t['expires_at'] ?? null), 'live' => ($t['revoked_at'] ?? null) === null,
    ];
}
