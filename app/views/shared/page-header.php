<?php
/**
 * The page header every screen starts with (design-system components.md).
 * Data: id (the screen's id prefix), title, crumbs ([[label, url|null], …] after "My Work"),
 *       actions (HTML of buttons for a list, detail or report header), and for an add/edit form:
 *       form (the form's id), cancel (the URL Cancel goes to), save (the Save label — it names the record).
 * A header with `form` is the pinned, guarded form header (page-header-form + data-form): Save lives
 * here and nowhere else, and the shell's form guard shows "Unsaved changes" (layout.php).
 */
$id      = (string) $id;
$crumbs  = $crumbs ?? [];
$actions = (string) ($actions ?? '');
$form    = $form ?? null;
$link = static fn (string $url, string $label, string $linkId): string =>
    '<a href="' . e($url) . '" id="' . e($linkId) . '" hx-get="' . e($url) . '" hx-target="#page-content" hx-swap="innerHTML" hx-push-url="' . e($url) . '">' . e($label) . '</a>';
?>
<div class="page-header<?= $form !== null ? ' page-header-form' : '' ?>" id="<?= e($id) ?>-header"<?= $form !== null ? ' data-form="' . e((string) $form) . '"' : '' ?>>
    <div class="page-header-left d-flex align-items-center">
        <div class="page-header-title"><h5 class="m-b-10"><?= e((string) $title) ?></h5></div>
        <ul class="breadcrumb">
            <li class="breadcrumb-item"><?= $link('/', 'My Work', $id . '-breadcrumb-home') ?></li>
            <?php foreach ($crumbs as $i => [$label, $url]): ?>
                <li class="breadcrumb-item"><?= $url === null ? e((string) $label) : $link((string) $url, (string) $label, $id . '-breadcrumb-' . $i) ?></li>
            <?php endforeach; ?>
        </ul>
    </div>
    <?php if ($form !== null || $actions !== ''): ?>
    <div class="page-header-right ms-auto">
        <div class="page-header-right-items">
            <div class="d-flex d-md-none">
                <a href="javascript:void(0)" class="page-header-right-close-toggle"><i class="feather-arrow-left me-2"></i><span>Back</span></a>
            </div>
            <div class="d-flex align-items-center gap-2 page-header-right-items-wrapper">
                <?php if ($form !== null): ?>
                    <span class="badge bg-soft-warning text-warning page-header-unsaved" id="<?= e((string) $form) ?>-unsaved"><i class="feather-alert-circle me-1"></i>Unsaved changes</span>
                    <?= $actions ?>
                    <a id="<?= e((string) $form) ?>-cancel-btn" href="<?= e((string) $cancel) ?>" class="btn btn-light-brand" hx-get="<?= e((string) $cancel) ?>" hx-target="#page-content" hx-swap="innerHTML" hx-push-url="<?= e((string) $cancel) ?>"><i class="feather-x me-2"></i><span>Cancel</span></a>
                    <button type="submit" form="<?= e((string) $form) ?>" id="<?= e((string) $form) ?>-save-btn" class="btn btn-primary"><i class="feather-check me-2"></i><span><?= e((string) $save) ?></span></button>
                <?php else: ?>
                    <?= $actions ?>
                <?php endif; ?>
            </div>
        </div>
        <div class="d-md-none d-flex align-items-center">
            <a href="javascript:void(0)" class="page-header-right-open-toggle"><i class="feather-align-right fs-20"></i></a>
        </div>
    </div>
    <?php endif; ?>
</div>
