# tuantuan-rails

## Agent skills

### Issue tracker

Issues live in GitHub Issues on AlexDWu/tuantuan-rails, managed with the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default vocabulary: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root, created lazily. See `docs/agents/domain.md`.

### Verification

Work that changes what a Hauler or Customer sees or does isn't done until the `verify-tuantuan` skill has driven it in the running app. Extend or add a journey and its feature file in `.claude/skills/verify-tuantuan/` when the behaviour is new, and put the evidence (screenshots, PASS and WARN lines) in the PR. `/maintain-verification-skill` keeps the feature map in step with the app.
