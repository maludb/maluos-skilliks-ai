<?php
/**
 * The sidebar's items. Rendered into ul#left-sidenav-list by the layout, and again out of band with every
 * HTMX screen (render_screen), so the highlight and the project's own group always match the screen shown.
 * Outside a project: the installation's navigation. Inside one: the specification's (UX-02).
 * Data: activeNav
 */
$activeNav = $activeNav ?? '';
$admin = is_skilliks_admin();
$project = $GLOBALS['__project'] ?? null;
$groups = [
    'Home' => [
        ['my-work', '/', 'feather-check-square', 'My Work', true],
        ['notification-list', '/notifications', 'feather-bell', 'Notifications', true],
        ['organization-list', '/organizations', 'feather-briefcase', 'Organizations', true],
    ],
];
if ($project !== null) {
    $base = '/p/' . rawurlencode((string) $project['project_key']);
    $groups[(string) $project['name']] = [
        ['project-view', $base, 'feather-compass', 'Overview', true],
        ['discovery', $base . '/discovery', 'feather-help-circle', 'Discovery and Blueprint', true],
        ['item-list', $base . '/backlog', 'feather-list', 'Backlog', true],
        ['iteration-list', $base . '/iterations', 'feather-repeat', 'Iterations', true],
        ['validation', $base . '/validation', 'feather-check-circle', 'Validation and Releases', true],
        ['module-list', $base . '/modules', 'feather-grid', 'Applications and Agents', true],
        ['guide-view', $base . '/knowledge', 'feather-book-open', 'Knowledge', true],
        ['project-people', $base . '/people', 'feather-users', 'People', true],
    ];
}
$groups['Installation'] = [
    ['catalog-list', '/catalog', 'feather-package', 'Catalog', has_right('catalog.write')],
    ['settings', '/settings/', 'feather-settings', 'Settings', $admin],
    ['health', '/settings/health', 'feather-activity', 'Health', $admin],
    ['tokens', '/settings/tokens/', 'feather-key', 'Tokens', true],
];
foreach ($groups as $groupLabel => $items):
    $shown = array_filter($items, static fn (array $i): bool => $i[4]);
    if ($shown === []) { continue; } ?>
    <li class="nxl-item nxl-caption"><label><?= e($groupLabel) ?></label></li>
    <?php foreach ($shown as [$id, $url, $icon, $label]): $active = $activeNav === $id; ?>
        <li class="nxl-item<?= $active ? ' active' : '' ?>" id="nav-<?= e($id) ?>">
            <a class="nxl-link<?= $active ? ' active' : '' ?>" href="<?= e($url) ?>"<?= $active ? ' aria-current="page"' : '' ?>
               hx-get="<?= e($url) ?>" hx-target="#page-content" hx-swap="innerHTML" hx-push-url="<?= e($url) ?>">
                <span class="nxl-micon"><i class="<?= e($icon) ?>"></i></span>
                <span class="nxl-mtext"><?= e($label) ?></span>
            </a>
        </li>
    <?php endforeach; ?>
<?php endforeach; ?>
