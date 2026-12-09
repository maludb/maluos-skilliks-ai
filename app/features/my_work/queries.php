<?php
declare(strict_types=1);
/**
 * My Work (UX-01): what is waiting for the caller across projects. Slice 0 knows the caller's
 * projects; slice 4 adds review requests and the registry later slices add their sources to.
 */

/** The projects the member holds a live role on, with the organization and where each is authoritative. */
function find_my_projects(PDO $pdo, int $memberId): array
{
    $st = $pdo->prepare(<<<'SQL'
        SELECT p.id, p.project_key, p.name, p.phase, p.authority, o.name AS organization_name,
               array_agg(DISTINCT pm.project_role ORDER BY pm.project_role) AS roles
          FROM project_memberships pm
          JOIN projects p ON p.id = pm.project_id
          JOIN customer_organizations o ON o.id = p.organization_id
          JOIN organization_members om ON om.organization_id = o.id AND om.member_id = pm.member_id AND om.removed_at IS NULL
         WHERE pm.member_id = :m AND pm.revoked_at IS NULL AND p.authority <> 'staged'
         GROUP BY p.id, o.name
         ORDER BY o.name, p.name
    SQL);
    $st->execute(['m' => $memberId]);
    return $st->fetchAll();
}

/** Grouped rows of what waits for the member. Empty until slice 4. */
function find_my_work(PDO $pdo, int $memberId, ?int $projectId = null): array
{
    return [];
}
