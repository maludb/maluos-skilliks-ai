<?php
declare(strict_types=1);
/** /catalog — a stub until its slice is built (docs/build-specs/). */
require_once dirname(__DIR__, 2) . '/app/bootstrap.php';
require_login();
render_module_stub('Catalog', 'catalog-list', 'The library of applications is built in slice 9.');
