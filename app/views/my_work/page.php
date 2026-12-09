<?php /** My Work. Data: me, groups (what waits, grouped), projects (the caller's) */
const PHASE_COLORS = ['discovery' => 'info', 'foundation' => 'warning', 'implementation' => 'success', 'operation' => 'dark', 'archived' => 'secondary'];
$roleName = static fn (string $r): string => ucwords(str_replace('_', ' ', $r));
?>
<?= view('shared/page-header.php', ['id' => 'my-work', 'title' => 'My Work', 'crumbs' => [[(string) ($me['display_name'] ?? ''), null]]]) ?>
<div class="main-content" id="my-work-content">
    <div class="row">
        <div class="col-lg-8">
            <div class="card" id="my-work-waiting-card">
                <div class="card-header"><h5 class="card-title mb-0">Waiting for you</h5></div>
                <div class="card-body" id="my-work-waiting">
                    <?php if ($groups === []): ?>
                        <div class="text-center py-4" id="my-work-empty">
                            <div class="avatar-text avatar-lg rounded mx-auto mb-3"><i class="feather-check"></i></div>
                            <p class="text-muted mb-0">Nothing is waiting for you.</p>
                        </div>
                    <?php endif; ?>
                </div>
            </div>
        </div>
        <div class="col-lg-4">
            <div class="card" id="my-work-projects-card">
                <div class="card-header"><h5 class="card-title mb-0">Your projects</h5></div>
                <div class="card-body p-0" id="my-work-projects">
                    <?php if ($projects === []): ?>
                        <p class="text-muted p-3 mb-0" id="my-work-projects-empty">You are not on a project yet. A consultant or the System Owner adds you to one.</p>
                    <?php else: ?>
                        <ul class="list-group list-group-flush">
                            <?php foreach ($projects as $p): $url = '/p/' . rawurlencode((string) $p['project_key']); ?>
                                <li class="list-group-item" id="my-work-project-<?= (int) $p['id'] ?>">
                                    <a href="<?= e($url) ?>" hx-get="<?= e($url) ?>" hx-target="#page-content" hx-push-url="<?= e($url) ?>" class="fw-semibold"><?= e((string) $p['name']) ?></a>
                                    <span class="badge bg-soft-<?= e(PHASE_COLORS[$p['phase']] ?? 'secondary') ?> text-<?= e(PHASE_COLORS[$p['phase']] ?? 'secondary') ?> ms-1"><?= e(ucfirst((string) $p['phase'])) ?></span>
                                    <div class="fs-12 text-muted"><?= e((string) $p['organization_name']) ?> · <?= e(implode(', ', array_map($roleName, explode(',', trim((string) $p['roles'], '{}'))))) ?></div>
                                </li>
                            <?php endforeach; ?>
                        </ul>
                    <?php endif; ?>
                </div>
            </div>
        </div>
    </div>
</div>
