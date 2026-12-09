<?php
declare(strict_types=1);
/** /notifications — a stub until its slice is built (docs/build-specs/). */
require_once dirname(__DIR__, 2) . '/app/bootstrap.php';
require_login();
render_module_stub('Notifications', 'notification-list', 'The inbox is built in slice 4.');
