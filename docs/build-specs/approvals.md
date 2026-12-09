# Build spec: revisions, approvals and reviews, on the Definition of Done (slice 3)

Built by the planning-class model: this is the mechanism every later approvable record
uses, proven on the smallest one. Specification: APR-01 to APR-04, VAL-02, UX-05. Proves
the approval half of AT-07 and AT-08.

Schema tables: `content_revisions`, `approvals`, `approval_conditions`, `review_requests`
(db/007); `definition_of_done` (db/012). Never modify them.

## The shared mechanism (app/features/revisions/, app/features/approvals/)
- `revise(PDO, string $subjectType, int $subjectId, array $content, ?int $expectedRevisionId, ?string $changeNote, array $sources, int $actorId): array`
  — canonical JSON (sorted keys), sha256 digest; refuses when `$expectedRevisionId` is not
  the subject's current one (`StaleRevision`, with the current revision); writes the
  revision, moves `current_revision_id`, marks open review requests on the old revision
  `stale`, notifies their recipients (`approval_stale`); one transaction.
- `record_approval(PDO, string $subjectType, int $subjectId, string $approvalType, int $revisionId, string $outcome, ?string $comment, array $conditions, int $actorId): array`
  — the capability for the approval type is checked now; a revision that is not current is
  refused; an agent is refused; on `approved` with no conditions it moves
  `approved_revision_id`.
- `approval_state(PDO, string $subjectType, int $subjectId, string $approvalType): array`
  — `approved` (the current revision has a satisfied approval), `conditional` (approved
  with open conditions), `stale` (an earlier revision was approved, the current one is
  not), `none`, `rejected`, `changes_requested`. Derived every time; stored nowhere.
- `diff_revisions(array $from, array $to): array` — a concise field-by-field diff for the
  review screen (UX-05).
- The approval type → capability map, in one place:
  `definition_of_done → dod.approve`, `charter → charter.approve`,
  `decision → decision.approve`, `architecture`/`inference_boundary`/`installation_plan →
  architecture.approve`, `technical_readiness → readiness.attest`,
  `business_acceptance → business.accept`, `release_authorization → release.authorize`,
  `knowledge_business → knowledge.approve_business`,
  `knowledge_technical → knowledge.approve_technical`, `scope_change → scope.authorize`,
  `backlog_order → backlog.order`.

## Screens

| Screen id | Canonical URL | Purpose |
|---|---|---|
| `dod-view` | `/p/{project}/definition-of-done` | The approved checks; the draft beside them when it differs; the approval state |
| `dod-edit` | `/p/{project}/definition-of-done/edit` | Edit the list of checks |
| `review-view` | `/p/{project}/reviews/{review}` | The exact revision, the diff from the last approved one, why it matters; Approve, Request changes, Reject |
| `approval-history` | `/p/{project}/approvals` | Every decision, newest first, with stale ones marked |

On project creation the Definition of Done is seeded from the methodology's
`definition_of_done` as revision 1, unapproved.

## Definition of Done form
| Field | Input | Required | Rule | id |
|---|---|---|---|---|
| checks[i][key] | hidden | new rows empty; a key is kept for the life of the check | | `dod-form-field-check-key-{i}` |
| checks[i][text] | text | yes | 1 to 300 | `dod-form-field-check-text-{i}` |
| checks[i][order] | number | yes | | `dod-form-field-check-order-{i}` |
| change_note | textarea | yes when checks differ | | `dod-form-field-change-note` |
| expected_revision | hidden | yes | | `dod-form-field-expected-revision` |

## Review screen
| Field | Input | Required | Rule | id |
|---|---|---|---|---|
| revision | hidden | yes | the revision shown | `review-form-field-revision` |
| outcome | three submit buttons | yes | approved / changes_requested / rejected | `review-form-action-{outcome}` |
| comment | textarea | for changes_requested and rejected | | `review-form-field-comment` |
| conditions[] | repeated text | no | approving with conditions | `review-form-field-condition-{i}` |

## Files (exactly these)
- `html/definition-of-done/index.php` · `form.php` · `save.php`
- `html/reviews/view.php` · `request.php` · `withdraw.php`
- `html/approvals/index.php` · `save.php` · `condition.php`
- `app/features/revisions/queries.php` · `app/features/approvals/queries.php` ·
  `app/features/approvals/types.php` · `app/features/definition_of_done/queries.php`
- `app/views/definition_of_done/…`, `app/views/reviews/…`, `app/views/approvals/…`

## Handlers
`dod_save`, `review_request`, `review_withdraw`, `approval_record`, `condition_complete`,
as the manifest has them.

## Activity log events
`definition_of_done.revise`, `review.request`, `review.withdraw`, `approval.record`
(`after`: type, outcome, revision id and digest, capability, delegation id),
`approval_condition.complete`, `authorization.refuse`.

## Status vocabulary mapping
approved → success; conditional → warning; stale → warning; changes_requested → info;
rejected → danger; none → secondary.

## Proof (tests/phase3/approvals.sh)
- The System Owner approves revision 1: state `approved`. The lead edits a check: state
  `stale`, the owner is notified, the old review request is stale (AT-08's rule).
- The lead, an SME and an agent each try `approval_record` for the Definition of Done:
  refused, three `authorization.refuse` rows, no approval row (AT-07's rule).
- Approving a revision that is no longer current is refused with the current one.
- Approve with a condition: `conditional`; complete it without evidence: refused; with
  evidence: `approved`.
- Two saves from one `expected_revision`: the second gets `StaleRevision`.
- Granting a delegation of `dod.approve` is refused: it is not a delegable capability.

## Out of scope for this slice
- Any other approvable record. `done_checks` on items (slice 14).

## Open Questions
- (none)
