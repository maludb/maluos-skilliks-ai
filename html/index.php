<?php
declare(strict_types=1);
/** / — My Work, the landing page (screen my-work; UX-01). Never waits on an agent (NFR-03). */
require_once dirname(__DIR__) . '/app/bootstrap.php';
require_once dirname(__DIR__) . '/app/features/my_work/queries.php';
require_login();
$pdo = db();
log_screen_view($pdo, 'my-work');
$id = (int) current_member_id();
render_screen('My Work', view('my_work/page.php', [
    'me' => current_member(), 'groups' => find_my_work($pdo, $id), 'projects' => find_my_projects($pdo, $id),
]), ['activeNav' => 'my-work', 'screen' => 'my-work']);
