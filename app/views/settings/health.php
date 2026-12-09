<?php /** The health screen. Data: h (find_health), tz */
$row = static fn (string $id, string $label, string $value, string $color = 'secondary'): string =>
    '<tr id="health-row-' . $id . '"><td class="text-muted">' . e($label) . '</td><td class="text-end"><span class="badge bg-soft-' . $color . ' text-' . $color . '">' . e($value) . '</span></td></tr>';
$count = static fn (int $n, bool $bad = false): array => [(string) $n, $n === 0 ? 'success' : ($bad ? 'danger' : 'warning')];
?>
<?= view('shared/page-header.php', ['id' => 'health', 'title' => 'Health', 'crumbs' => [['Settings', '/settings/'], ['Health', null]]]) ?>
<div class="main-content" id="health-content">
    <div class="row"><div class="col-lg-8"><div class="card" id="health-card"><div class="card-body p-0">
        <div class="table-responsive"><table class="table mb-0" id="health-table"><tbody>
            <?= $row('methodology', 'Methodology version loaded', $h['methodology_version'] === null ? 'not seeded' : (string) $h['methodology_version'], $h['methodology_version'] === null ? 'danger' : 'success') ?>
            <?= $row('migration', 'Latest migration applied', $h['migration'] !== '' ? $h['migration'] : 'unknown', $h['migration'] !== '' ? 'success' : 'warning') ?>
            <?= $row('instance', 'Installation identity', substr($h['instance_uuid'], 0, 8) . '… ' . ($h['instance_has_key'] ? 'with a key' : 'no key yet'), $h['instance_has_key'] ? 'success' : 'warning') ?>
            <?= $row('directory', 'Directory sync', $h['directory']['error'] !== null ? 'error' : ($h['directory']['synced'] ? 'last run ' . format_ts($h['directory']['last_run_at'], $tz) : 'never run'), $h['directory']['error'] !== null ? 'danger' : ($h['directory']['synced'] ? 'success' : 'warning')) ?>
            <?= $row('ingest', 'Activity rows waiting for the memory', ...$count($h['ingest_lag'])) ?>
            <?= $row('email-queued', 'Email queued', ...$count($h['email_queued'])) ?>
            <?= $row('email-failed', 'Email failed', ...$count($h['email_failed'], true)) ?>
            <?= $row('events-queued', 'Events queued', ...$count($h['events_queued'])) ?>
            <?= $row('events-failed', 'Events failed', ...$count($h['events_failed'], true)) ?>
            <?= $row('runs-failed', 'Agent runs failed, last 7 days', ...$count($h['agent_runs_failed'], true)) ?>
            <?= $row('sessions', 'Open sessions', (string) $h['sessions_open']) ?>
        </tbody></table></div>
    </div></div>
    <?php if ($h['directory']['error'] !== null): ?><div class="alert alert-danger" id="health-directory-error"><?= e((string) $h['directory']['error']) ?></div><?php endif; ?>
    </div></div>
</div>
