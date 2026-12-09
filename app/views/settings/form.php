<?php /** The settings form (settings_save). Data: s, modeFixed. The horizontal col-lg-4 / col-lg-8 grid; no inline styles. */
$field = static fn (string $name, string $label, string $input, string $help = '', string $width = 'col-lg-8'): string =>
    '<div class="row mb-4 align-items-center" id="settings-form-field-' . $name . '-row"><div class="col-lg-4"><label for="settings-form-field-' . $name . '" class="fw-semibold">' . e($label) . '</label></div>'
    . '<div class="' . $width . '">' . $input . ($help !== '' ? '<div class="form-text">' . e($help) . '</div>' : '') . '</div></div>';
$tzo = ''; foreach (timezone_identifiers_list() as $tz) { $tzo .= '<option value="' . e($tz) . '"' . ($s['timezone'] === $tz ? ' selected' : '') . '>' . e($tz) . '</option>'; }
$mb = rtrim(rtrim(number_format((int) $s['attachment_max_bytes'] / 1048576, 2, '.', ''), '0'), '.');
$modes = ['consultant' => 'Consultant: many customer organizations', 'customer' => 'Customer: this company\'s own installation'];
$mo = ''; foreach ($modes as $k => $label) { $mo .= '<option value="' . e($k) . '"' . ($s['mode'] === $k ? ' selected' : '') . '>' . e($label) . '</option>'; }
?>
<form method="post" action="/settings/save.php" id="settings-form" hx-post="/settings/save.php" hx-target="#page-content" hx-swap="innerHTML">
    <?= csrf_field() ?>
    <?= $field('mode', 'Mode', '<select name="mode" id="settings-form-field-mode" class="form-select"' . ($modeFixed ? ' disabled' : '') . '>' . $mo . '</select>', $modeFixed ? 'Fixed: an organization exists.' : 'Chosen once, before the first organization is enrolled.') ?>
    <?= $field('display-name', 'Name', '<input type="text" name="display_name" id="settings-form-field-display-name" class="form-control" required maxlength="60" value="' . e((string) $s['display_name']) . '">', 'What this application is called here.') ?>
    <?= $field('timezone', 'Time zone', '<select name="timezone" id="settings-form-field-timezone" class="form-select">' . $tzo . '</select>', 'The default for a new project.') ?>
    <?= $field('iteration-length-days', 'Iteration length (days)', '<input type="number" name="iteration_length_days" id="settings-form-field-iteration-length-days" class="form-control" min="1" max="60" step="1" required value="' . (int) $s['iteration_length_days'] . '">', 'The default for a new project; one or two weeks is the starting cadence.') ?>
    <?= $field('attachment-max-mb', 'Attachment limit (MB)', '<input type="number" name="attachment_max_mb" id="settings-form-field-attachment-max-mb" class="form-control" min="0.1" step="0.1" required value="' . e($mb) . '">', 'The largest file that can be attached.') ?>
</form>
