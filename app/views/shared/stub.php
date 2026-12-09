<?php /** A screen a later slice builds. Data: title, what, screen */ ?>
<?= view('shared/page-header.php', ['id' => $screen ?? 'stub', 'title' => $title, 'crumbs' => [[$title, null]]]) ?>
<div class="main-content">
    <div class="row">
        <div class="col-lg-12">
            <div class="card">
                <div class="card-body text-center py-5">
                    <div class="avatar-text avatar-xl rounded mx-auto mb-3"><i class="feather-tool"></i></div>
                    <h5 class="mb-2"><?= e($title) ?> is not built yet</h5>
                    <p class="text-muted mb-0"><?= e($what) ?></p>
                </div>
            </div>
        </div>
    </div>
</div>
