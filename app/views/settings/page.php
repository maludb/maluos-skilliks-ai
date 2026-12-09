<?php /** The settings screen: the pinned form header + the form. Data: s (the app_settings row), errors, modeFixed */ ?>
<?= view('shared/page-header.php', [
    'id' => 'settings', 'title' => 'Settings', 'crumbs' => [['Settings', null]],
    'form' => 'settings-form', 'cancel' => '/', 'save' => 'Save Settings',
    'actions' => '<a href="/settings/health" id="settings-health-btn" class="btn btn-light-brand" hx-get="/settings/health" hx-target="#page-content" hx-swap="innerHTML" hx-push-url="/settings/health"><i class="feather-activity me-2"></i><span>Health</span></a>',
]) ?>
<div class="main-content" id="settings-content">
    <div class="row"><div class="col-lg-8"><div class="card" id="settings-form-container"><div class="card-body">
        <?= view('shared/validation-errors.php', ['errors' => $errors]) ?>
        <?= view('settings/form.php', ['s' => $s, 'modeFixed' => $modeFixed ?? false]) ?>
    </div></div></div></div>
</div>
