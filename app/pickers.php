<?php
declare(strict_types=1);

/**
 * app/pickers.php — the registry of what a form can pick (app/picker.php has the contract). One entry per record kind.
 * `search` reuses the feature's own query, `label` names one record, `params` are the only filter keys the endpoint
 * forwards (integers). `gate` is the source's authorization — fn(PDO, array $params): bool — answered by the same helpers
 * the screens use (in_organization, in_project, can). A refused gate answers 403 as a fragment (html/pick/index.php).
 * Rows: id, label, detail (one muted line), badge + color — optional.
 *
 * Slice 0 ships the registry empty: each slice adds its sources (organizations: members; projects: organization members).
 */
return [
];
