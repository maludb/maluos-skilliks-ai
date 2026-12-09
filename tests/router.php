<?php
// A router for `php -S`, standing in for deploy/apache-skilliks.conf in tests only. Keep the two in step.
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$root = dirname(__DIR__) . '/html';
$go = static function (string $script, array $query = []) use ($root): bool {
    foreach ($query as $k => $v) { $_GET[$k] = $v; $_REQUEST[$k] = $v; }
    $_SERVER['SCRIPT_NAME'] = $script;
    $_SERVER['SCRIPT_FILENAME'] = $root . $script;
    chdir(dirname($root . $script));
    require $root . $script;
    return true;
};
if ($path !== '/' && is_file($root . $path) && !str_ends_with($path, '.php')) { return false; }          // assets
if (preg_match('#^/api/v1/health/?$#', $path)) { return $go('/api/v1/health.php'); }
if (str_starts_with($path, '/api/')) { http_response_code(404); return true; }
if ($path === '/sso') { return $go('/sso.php'); }
if ($path === '/sso/logout') { return $go('/sso/logout.php'); }
$K = '([A-Z][A-Z0-9]{1,9})';
if (preg_match("#^/p/$K$#", $path, $m)) { return $go('/projects/view.php', ['project' => $m[1]]); }
if (preg_match("#^/p/$K/edit$#", $path, $m)) { return $go('/projects/form.php', ['project' => $m[1]]); }
if (preg_match("#^/p/$K/phase$#", $path, $m)) { return $go('/projects/phase.php', ['project' => $m[1]]); }
if (preg_match("#^/p/$K/(.+)/new$#", $path, $m) && is_file("$root/{$m[2]}/form.php")) { return $go("/{$m[2]}/form.php", ['project' => $m[1]]); }
if (preg_match("#^/p/$K/(.+)/([0-9]+)/edit$#", $path, $m) && is_file("$root/{$m[2]}/form.php")) { return $go("/{$m[2]}/form.php", ['project' => $m[1], 'id' => $m[3]]); }
if (preg_match("#^/p/$K/(.+)/([0-9]+)$#", $path, $m) && is_file("$root/{$m[2]}/view.php")) { return $go("/{$m[2]}/view.php", ['project' => $m[1], 'id' => $m[3]]); }
if (preg_match("#^/p/$K/(.+?)/?$#", $path, $m) && is_file("$root/{$m[2]}/index.php")) { return $go("/{$m[2]}/index.php", ['project' => $m[1]]); }
if (preg_match("#^/p/$K/(.+?)/?$#", $path, $m) && is_file("$root/{$m[2]}.php")) { return $go("/{$m[2]}.php", ['project' => $m[1]]); }
if (preg_match('#^/organizations/([0-9]+)/projects/new$#', $path, $m)) { return $go('/projects/form.php', ['organization' => $m[1]]); }
if (preg_match('#^/(.+)/new$#', $path, $m) && is_file("$root/{$m[1]}/form.php")) { return $go("/{$m[1]}/form.php"); }
if (preg_match('#^/(.+)/([0-9]+)/edit$#', $path, $m) && is_file("$root/{$m[1]}/form.php")) { return $go("/{$m[1]}/form.php", ['id' => $m[2]]); }
if (preg_match('#^/(.+)/([0-9]+)$#', $path, $m) && is_file("$root/{$m[1]}/view.php")) { return $go("/{$m[1]}/view.php", ['id' => $m[2]]); }
if (str_ends_with($path, '.php') && is_file($root . $path)) { return $go($path); }
$trim = rtrim($path, '/');
if ($trim !== '' && is_file("$root$trim.php")) { return $go("$trim.php"); }
if (is_file("$root$trim/index.php")) { return $go("$trim/index.php"); }
http_response_code(404);
echo 'Not found.';
return true;
