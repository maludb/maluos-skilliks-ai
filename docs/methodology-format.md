# The methodology format

`methodology/methodology.yaml` is the index; each phase is a file under `methodology/phases/`.
Check every edit with `bin/skilliks validate`, and read the result with `bin/skilliks outline`
or `bin/skilliks outline <phase>`.

## The index

```yaml
version: 1
name: MaluOS implementation methodology
records:            # the kinds of record surveys produce
  person: A stakeholder, expert or owner
phases:             # in order; a phase's place here is its number
  - phases/01-stakeholders.yaml
```

## A phase

```yaml
key: topology                 # lower-case, never changed once projects use it
order: 2                      # must equal its place in the index
title: Network topology and inference
purpose: One paragraph, shown at the top of the phase.
depends_on: [stakeholders]    # earlier phases this one builds on
produces: [site, node]        # record kinds, from the index
repeats: true                 # optional: the phase's unit of work recurs (sprints)
exit:                         # the phase is finished when all of these hold
  - The hosting model is chosen and the project owner has agreed to it
survey:
  - section: Hosting
    questions: [...]
```

## A question

```yaml
- id: cloud_provider          # unique across the whole methodology; answers are stored under it
  type: multi
  prompt: Which cloud providers?
  required: true              # optional
  options: [AWS, Azure]       # choice and multi only
  when: {question: hosting_model, in: [cloud, hybrid]}   # optional
```

| Type | Answer |
|---|---|
| `text`, `longtext` | a line, or paragraphs |
| `number`, `date`, `boolean` | as named |
| `choice`, `multi` | one, or several, of `options` |
| `person` | someone from the project's people; `role:` gives them that role on the project |
| `list` | rows, each with the `fields` given; `record:` makes each row a record of that kind |

A `list`'s `fields` are questions of any type but `list`, with ids unique within the list.

`when` asks the question only if an **earlier** `boolean`, `choice` or `multi` question has the
value given by `is:` or one of those given by `in:`. For a `multi`, any chosen option counts.

In YAML, quote a prompt written inside `{ }` if it contains a comma or ends in a question mark.
The validator reports the first as an unknown key and the parser refuses the second.

## Changing the methodology

A question's `id` and a phase's `key` are what stored answers hang on: reword a prompt freely,
but do not reuse or rename an id. Raise `version` when a change would alter what a finished
phase means (a question added to a phase, an exit criterion changed).
