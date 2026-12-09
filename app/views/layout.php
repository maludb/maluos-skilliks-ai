<?php
/**
 * The app shell (design-system nxl skeleton). Wraps a screen's page HTML.
 * Data: title, content, activeNav?, screen?, entity?, recordId?
 * Load-bearing: nxl-* classes, #mobile-collapse, #menu-mini-button, asset order,
 * theme-customizer-init.min.js last. #page-content is the HTMX swap target.
 * SortableJS after htmx; bindSortables() on load and after every swap. Drag is an enhancement over buttons (NFR-06).
 */
$title     = $title     ?? app_name();
$content   = $content   ?? '';
$activeNav = $activeNav ?? '';
$screen    = $screen    ?? '';
$entity    = $entity    ?? '';
$recordId  = $recordId  ?? '';
$m         = current_member();
$admin     = is_skilliks_admin();
$roleBadge = '';
if ($m !== null) {
    $roleBadge = match (true) {
        ($m['business_role'] ?? '') === 'super_admin' => 'Super-admin',
        $admin => 'Administrator',
        has_right('project.create') => 'Consultant',
        default => '',
    };
}
$initials  = strtoupper(mb_substr((string) ($m['display_name'] ?? '?'), 0, 1));
$project   = $GLOBALS['__project'] ?? null;
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8" />
    <meta http-equiv="x-ua-compatible" content="IE=edge" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <meta name="description" content="<?= e(app_name()) ?>" />
    <!-- htmx 2 swaps nothing above 3xx by default; a refused write (422) re-renders its form or lands in #flash (HX-Retarget). -->    <meta name="htmx-config" content='{"responseHandling":[{"code":"204","swap":false},{"code":"[23]..","swap":true},{"code":"422","swap":true,"error":false},{"code":"[45]..","swap":false,"error":true}]}'>
    <meta name="csrf-token" id="csrf-token-meta" content="<?= e(csrf_token()) ?>" />
    <title><?= e($title) ?> · <?= e(app_name()) ?></title>
    <link rel="shortcut icon" type="image/png" href="/assets/images/favicon.png" />
    <link rel="stylesheet" type="text/css" href="/assets/css/bootstrap.min.css" />
    <link rel="stylesheet" type="text/css" href="/assets/vendors/css/vendors.min.css" />
    <link rel="stylesheet" type="text/css" href="/assets/css/theme.min.css" />
    <link rel="stylesheet" type="text/css" href="/assets/css/app-overrides.css" />
</head>
<body>
    <!--! [Start] Navigation !-->
    <nav class="nxl-navigation" id="left-sidenav">
        <div class="navbar-wrapper">
            <div class="m-header">
                <a href="/" class="b-brand" hx-get="/" hx-target="#page-content" hx-swap="innerHTML" hx-push-url="/">
                    <img src="/assets/images/logo-full.png" alt="<?= e(app_name()) ?>" class="logo logo-lg" />
                    <img src="/assets/images/logo-abbr.png" alt="" class="logo logo-sm" />
                </a>
            </div>
            <div class="navbar-content">
                <ul class="nxl-navbar" id="left-sidenav-list">
                    <?= view('shared/nav.php', ['activeNav' => $activeNav]) ?>
                </ul>
            </div>
        </div>
    </nav>
    <!--! [End] Navigation !-->

    <!--! [Start] Header !-->
    <header class="nxl-header" id="top-header">
        <div class="header-wrapper">
            <div class="header-left d-flex align-items-center gap-4">
                <a href="javascript:void(0);" class="nxl-head-mobile-toggler" id="mobile-collapse">
                    <div class="hamburger hamburger--arrowturn">
                        <div class="hamburger-box"><div class="hamburger-inner"></div></div>
                    </div>
                </a>
                <div class="nxl-navigation-toggle">
                    <a href="javascript:void(0);" id="menu-mini-button"><i class="feather-align-left"></i></a>
                    <a href="javascript:void(0);" id="menu-expend-button" style="display: none"><i class="feather-arrow-right"></i></a>
                </div>
            </div>
            <div class="header-right ms-auto">
                <div class="d-flex align-items-center">
                    <?= view('shared/app-switcher.php') ?>
                    <div class="nxl-h-item dark-light-theme">
                        <a href="javascript:void(0);" class="nxl-head-link me-0 dark-button"><i class="feather-moon"></i></a>
                        <a href="javascript:void(0);" class="nxl-head-link me-0 light-button" style="display:none"><i class="feather-sun"></i></a>
                    </div>
                    <div class="dropdown nxl-h-item">
                        <a href="javascript:void(0);" data-bs-toggle="dropdown" role="button" data-bs-auto-close="outside" id="header-user-menu">
                            <span class="avatar-text avatar-md user-avtar me-0"><?= e($initials) ?></span>
                        </a>
                        <div class="dropdown-menu dropdown-menu-end nxl-h-dropdown nxl-user-dropdown">
                            <div class="dropdown-header">
                                <div class="d-flex align-items-center">
                                    <span class="avatar-text avatar-md user-avtar"><?= e($initials) ?></span>
                                    <div>
                                        <h6 class="text-dark mb-0"><?= e($m['display_name'] ?? 'Member') ?>
                                            <?php if ($roleBadge !== ''): ?><span class="badge bg-soft-primary text-primary ms-1"><?= e($roleBadge) ?></span><?php endif; ?>
                                        </h6>
                                        <span class="fs-12 fw-medium text-muted"><?= e($m['email'] ?? '') ?></span>
                                    </div>
                                </div>
                            </div>
                            <div class="dropdown-divider"></div>
                            <a href="/" class="dropdown-item" hx-get="/" hx-target="#page-content" hx-push-url="/" id="header-me-link">
                                <i class="feather-check-square"></i><span>My Work</span>
                            </a>
                            <a href="<?= e(launcher_url()) ?>" class="dropdown-item" id="header-launcher-item">
                                <i class="feather-grid"></i><span>All applications</span>
                            </a>
                            <div class="dropdown-divider"></div>
                            <form method="post" action="/logout.php" class="px-2">
                                <?= csrf_field() ?>
                                <button type="submit" id="header-logout-btn" class="dropdown-item border-0 bg-transparent w-100 text-start">
                                    <i class="feather-log-out"></i><span>Sign out</span>
                                </button>
                            </form>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </header>
    <!--! [End] Header !-->

    <!--! [Start] Main Content !-->
    <main class="nxl-container app-has-assistant-bar">
        <div id="flash"></div>
        <div class="nxl-content" id="page-content"
             data-screen="<?= e($screen) ?>" data-entity="<?= e($entity) ?>" data-record-id="<?= e($recordId) ?>" data-project="<?= e((string) ($project['project_key'] ?? '')) ?>">
            <?= $content ?>
        </div>
        <footer class="footer" id="page-footer">
            <p class="fs-11 text-muted fw-medium text-uppercase mb-0 copyright">
                <span>© <?= date('Y') ?> <?= e(app_name()) ?> · an application for the Business OS</span>
            </p>
            <div class="d-flex align-items-center gap-4">
                <a href="<?= e(launcher_url()) ?>" class="fs-11 fw-semibold text-uppercase">Applications</a>
            </div>
        </footer>
    </main>
    <!--! [End] Main Content !-->
    <?php /* The record picker (app/picker.php, assets/js/record-picker.js): the ONE modal that chooses a record for any picker field on the
             screen — outside #page-content so swaps keep it. The second exemption to the no-modal rule, beside hx-confirm (design-system). */ ?>
    <div class="modal fade" id="record-picker" tabindex="-1" aria-labelledby="record-picker-title" aria-hidden="true">
        <div class="modal-dialog modal-dialog-scrollable modal-fullscreen-md-down">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title" id="record-picker-title">Choose</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close" id="record-picker-close"></button>
                </div>
                <div class="modal-body p-0">
                    <div class="record-picker-search p-3 border-bottom">
                        <div class="input-group">
                            <span class="input-group-text"><i class="feather-search"></i></span>
                            <input type="search" class="form-control" id="record-picker-search" placeholder="Search…" autocomplete="off" aria-controls="record-picker-results"
                                   hx-get="/pick/" hx-trigger="input changed delay:300ms, search, pickerload" hx-target="#record-picker-results" hx-swap="innerHTML"
                                   hx-sync="this:replace" hx-vals="js:{...recordPickerValues()}" />
                        </div>
                    </div>
                    <div id="record-picker-results" aria-live="polite"></div>
                </div>
                <div class="modal-footer d-none" id="record-picker-footer">
                    <button type="button" class="btn btn-light-brand" id="record-picker-create-btn"><i class="feather-plus me-1"></i>New</button>
                </div>
            </div>
        </div>
    </div>

    <?= view('shared/assistant-bar.php') ?>

    <script src="/assets/vendors/js/vendors.min.js"></script>
    <script src="/assets/vendors/js/htmx.min.js"></script>
    <script src="/assets/vendors/sortablejs/Sortable.min.js"></script>
    <script>
        // Drag-and-drop is an enhancement over the buttons (docs/build-specs/sso-shell.md): a list or a
        // column with data-sortable posts the same action the buttons post — the moved item's data-id,
        // its neighbours as after/before, the destination's data-sortable-value as value.
        function bindSortables() {
            if (!window.Sortable) return;
            document.querySelectorAll('[data-sortable]').forEach(function (el) {
                if (el.__sortable) return;
                el.__sortable = Sortable.create(el, {
                    group: el.dataset.sortableGroup || undefined,
                    handle: el.dataset.sortableHandle || undefined,
                    animation: 120,
                    onEnd: function (evt) {
                        var to = evt.to, item = evt.item;
                        var url = to.dataset.sortableAction || el.dataset.sortableAction;
                        if (!url) return;
                        var prev = item.previousElementSibling, next = item.nextElementSibling;
                        var values = { id: item.dataset.id || '' };
                        if (prev && prev.dataset.id) values.after = prev.dataset.id;
                        if (next && next.dataset.id) values.before = next.dataset.id;
                        if (to.dataset.sortableValue !== undefined) values.value = to.dataset.sortableValue;
                        htmx.ajax('POST', url, { target: to.dataset.sortableTarget || el.dataset.sortableTarget || '#page-content', swap: 'innerHTML', values: values });
                    }
                });
            });
        }
        document.addEventListener('DOMContentLoaded', bindSortables);
        document.body.addEventListener('htmx:configRequest', function (e) {
            if (e.detail.verb && e.detail.verb.toLowerCase() !== 'get') {
                var meta = document.querySelector('#csrf-token-meta');
                if (meta) { e.detail.headers['X-CSRF-Token'] = meta.content; }
            }
        });
        // A swapped screen: the title, the screen's stamp on #page-content (the server sends it in X-Screen:
        // the command bar resolves "this" against it), and the theme widgets that bind on ready. The sidebar
        // arrives with the response, out of band (shared/nav.php), so it always matches where the person is.
        document.body.addEventListener('htmx:afterSwap', function (e) {
            var pc = document.getElementById('page-content');
            if (!pc || !e.detail || e.detail.target !== pc) return;
            var xhr = e.detail.xhr;
            var xt = xhr ? xhr.getResponseHeader('HX-Title') : null;
            if (xt) { document.title = decodeURIComponent(xt); }
            var xs = xhr ? xhr.getResponseHeader('X-Screen') : null;
            if (xs) {
                try {
                    var st = JSON.parse(decodeURIComponent(xs));
                    pc.dataset.screen = st.screen || ''; pc.dataset.entity = st.entity || '';
                    pc.dataset.recordId = st.recordId || ''; pc.dataset.project = st.project || '';
                } catch (err) {}
            }
            if (window.bootstrap) { pc.querySelectorAll('[data-bs-toggle="tooltip"]').forEach(function (el) { new bootstrap.Tooltip(el); }); }
            var nav = document.querySelector('nav.nxl-navigation');
            if (nav && nav.classList.contains('mob-navigation-active')) { nav.classList.remove('mob-navigation-active'); var ov = document.querySelector('.nxl-menu-overlay'); if (ov) ov.remove(); }
            window.scrollTo(0, 0);
            var h = pc.querySelector('h5'); if (h) { h.setAttribute('tabindex', '-1'); h.focus({ preventScroll: true }); }   // focus follows the swap (UX-06)
            bindSortables();
        });
        // A refused request (4xx) is retargeted to #flash by the server; a network failure says so.
        document.body.addEventListener('htmx:responseError', function (e) {
            var f = document.getElementById('flash');
            if (f && e.detail.xhr && e.detail.xhr.status >= 500) { f.innerHTML = '<div class="alert alert-danger m-3">Something went wrong. Try again.</div>'; }
        });
    </script>
    <script>
        // FORM GUARD (design-system: "Form headers"). A form page's header is .page-header-form with
        // data-form = the form's id. Editing that form adds .is-dirty to the header; leaving the page asks first.
        // A successful save clears the flag before its HX-Location navigation; a 422 re-render keeps it.
        (function () {
            function header() { return document.querySelector("#page-content .page-header-form"); }
            function dirty() { var h = header(); return !!(h && h.classList.contains("is-dirty")); }
            function ownsForm(elt, h) {
                if (!elt || !h) return false;
                var form = elt.tagName === "FORM" ? elt : (elt.form || (elt.closest && elt.closest("form")));
                return (form && form.getAttribute("id") === h.dataset.form)
                    || (elt.getAttribute && elt.getAttribute("form") === h.dataset.form);
            }
            function mark(evt) {
                var h = header(), t = evt.target;
                if (h && t && (t.type !== "hidden" || t.hasAttribute("data-picker-value")) && t.form && t.form.getAttribute("id") === h.dataset.form) h.classList.add("is-dirty");
            }
            document.addEventListener("input", mark);
            document.addEventListener("change", mark);
            document.body.addEventListener("htmx:confirm", function (evt) {
                var h = header();
                if (!dirty() || evt.detail.target !== document.getElementById("page-content") || ownsForm(evt.detail.elt, h)) return;
                evt.preventDefault();
                if (window.confirm("You have unsaved changes. Leave this page without saving?")) {
                    h.classList.remove("is-dirty");
                    evt.detail.issueRequest();
                }
            });
            document.body.addEventListener("htmx:beforeOnLoad", function (evt) {
                var h = header(), xhr = evt.detail.xhr;
                if (h && xhr && xhr.status < 400 && ownsForm(evt.detail.elt, h)) h.classList.remove("is-dirty");
            });
            document.body.addEventListener("htmx:afterSettle", function (evt) {
                if (evt.detail.target.id === "page-content" && evt.detail.xhr && evt.detail.xhr.status === 422) {
                    var h = header(); if (h) h.classList.add("is-dirty");
                }
            });
            window.addEventListener("beforeunload", function (e) {
                if (dirty()) { e.preventDefault(); e.returnValue = ""; }
            });
        })();
    </script>
    <script src="/assets/js/common-init.min.js"></script>
    <script src="/assets/js/record-picker.js?v=20261009a"></script>
    <script src="/assets/js/theme-customizer-init.min.js"></script>
</body>
</html>
