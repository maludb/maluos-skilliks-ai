# The methodology format

`methodology/` holds what the application seeds into a new project: the discovery
questionnaire, the decisions its answers lead to, the project phases with their readiness
checks, and the Definition of Done. The source is
[the methodology](maluos-implementation-methodology.md); the requirement is DIS-01 of
[the specification](maluos-implementation-manager.md).

`methodology/methodology.yaml` is the index; each discovery area is a file under
`methodology/discovery/`. Check every edit with `bin/skilliks validate`, and read the result
with `bin/skilliks outline` or `bin/skilliks outline <area>`.

What is **not** here, because it is fixed behaviour and not seed data: the backlog item states
and their guards (BLG-05), the release states (REL-02), the approval rules (APR-01 to 04) and
the authority-transfer protocol (section 11). Those are code, with tests.

## The index

```yaml
version: 2
name: MaluOS implementation methodology
roles:              # the human roles of the methodology
  system_owner: Owns goals, funding, scope ...
records:            # the kinds of record answers produce
  person: Someone at the customer or on the consulting team
areas:              # in order; an area's place here is its number
  - discovery/01-goals.yaml
project_phases:     # in order; the last needs no ready_when
  - key: discovery
    title: Discovery
    steps: [1, 2, 3]            # the methodology's steps it covers
    ready_when:                 # checks shown before a person moves the project on
      - The Implementation Charter is approved by the System Owner
definition_of_done: # seeded into each project (VAL-02)
  - Acceptance criteria have been demonstrated
```

## An area

```yaml
key: hosting                  # lower-case, never changed once projects use it
order: 3                      # must equal its place in the index
title: Hosting
purpose: One paragraph, shown at the top of the area.
produces: [site]              # optional: record kinds, from the index
decisions: [...]              # at least one
survey:
  - section: Profile
    questions: [...]
```

## A decision

Answering is not deciding (DIS-03). Each area names the decisions its answers inform; the
application opens them in every new project, and each is approved, as an exact revision, by
whoever holds the owning role.

```yaml
- id: deployment_profile      # unique across the methodology
  question: Which deployment profile does the customer adopt?
  owner: system_owner         # a role from the index
  record: blueprint           # charter or blueprint: the record the decision is written into
  informed_by: [deployment_profile, offline_needs]   # question ids, from any area
```

## A question

```yaml
- id: cloud_provider          # unique across the whole methodology; answers are stored under it
  type: multi
  prompt: Which cloud providers?
  required: true              # optional
  options: [AWS, Azure]       # choice and multi only
  unit: hours                 # number only
  when: {question: deployment_profile, is: cloud}   # optional
```

| Type | Answer |
|---|---|
| `text`, `longtext` | a line, or paragraphs |
| `number`, `date`, `boolean` | as named; a `number` may carry a `unit` |
| `choice`, `multi` | one, or several, of `options` |
| `attachment` | a file |
| `person` | someone from the project's people; `role:` gives them that role on the project |
| `list` | rows, each with the `fields` given; `record:` makes each row a record of that kind |

A `list`'s `fields` are questions of any type but `list`, with ids unique within the list.

`when` asks the question only if an **earlier** `boolean`, `choice` or `multi` question has the
value given by `is:` or one of those given by `in:`. For a `multi`, any chosen option counts.

Some things belong to every answer and so are not written per question: who responded, the
source, the confidence or assumptions, the consultant's review, the revision history, and
"not applicable" with a reason from a permitted person in place of a required answer
(DIS-01, DIS-02).

In YAML, quote a prompt written inside `{ }` if it contains a comma or ends in a question mark,
and quote any value that contains a colon followed by a space.

## Changing the methodology

A question's `id`, a decision's `id` and an area's `key` are what stored answers hang on:
reword freely, but do not reuse or rename an id. Raise `version` when a change would alter
what an approved decision rests on (a question added or removed, a decision's `informed_by`
changed, a readiness check changed). A project keeps the version it started with until it is
moved forward deliberately.
