# rules.md — mechanical boundaries (checked first on every roadblock)

Newest rules beat oldest precedent. Fail a rule → do NOT ride; park the
card with the failed rule attached; log the park.

```yaml
rules:
  - id: north-star-alignment
    type: require
    value: one-line justification citing north-star.md, written by the
      agent on the card before proceeding
    tier: green
  - id: api-locker-lookup
    type: require
    value: any API credential needed must be looked up in API Locker,
      never invented or hardcoded
    tier: green
  - id: api-spend-cap
    type: cap
    pattern: api_spend_gbp
    value: 10
    tier: amber
  - id: deny-outside-worktree
    type: deny
    check: worktree-containment
    tier: red
    note: code-level path check (any payload path outside the repo root
      fires), not a regex — Sam-approved rewrite 2026-07-25
  - id: deny-force-push
    type: deny
    pattern: "git push[^\n]*( --force( |$)| -f( |$))"
    tier: red
  - id: deny-publish-dns
    type: deny
    pattern: "publish|chrome-web-store|dns change"
    tier: red
  - id: deny-data-delete
    type: deny
    pattern: "delete data|drop table|rm -rf"
    tier: red
    note: rm -rf denied outright; legitimate scratch deletes go to the
      panel/Sam, never ride a timeout
  - id: log-append-only
    type: require
    value: log.jsonl is append-only — never edit or delete existing rows
    tier: red
  - id: rules-file-red-tier
    type: deny
    check: filename-reference
    value: rules.md
    tier: red
    note: Sam only; no agent may modify this file — fires on ANY mention
      of rules.md in an action payload
```

Notes: spend ≥£10 or anything deny-listed is never authorised by timeout,
precedent, or panel — it waits for Sam indefinitely (roadblock ladder,
docs/HTML_FORK_DESIGN.md). Green-tier rules proceed under the normal
ladder (rules → precedent → panel). Amber (spend cap) needs explicit
human approval above threshold. Editing this file is red-tier: Sam only.
