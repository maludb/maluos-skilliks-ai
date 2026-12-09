<?php
declare(strict_types=1);
/** /organizations — a stub until its slice is built (docs/build-specs/). */
require_once dirname(__DIR__, 2) . '/app/bootstrap.php';
require_login();
render_module_stub('Organizations', 'organization-list', 'Customer organizations and their people are built in slice 1.');
