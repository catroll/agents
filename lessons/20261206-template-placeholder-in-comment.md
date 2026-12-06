# A sed template substitutes placeholders inside comments too

Trigger: a generated config file contains the generated secret twice — once in
the value, once inside a comment that happened to name the placeholder — and the
comment reads `# LRFx95… is generated per machine by the installer`.

Cause: the template documented the substitution:

```yaml
# @SESSION_SECRET@ is generated per machine and never committed.
session_secret: "@SESSION_SECRET@"
```

`sed -e "s|@SESSION_SECRET@|$secret|g"` replaces every occurrence, including
prose. The file is still valid, so nothing fails; the only symptom is a secret
copied into a place nobody expects, and reviewers reading the template cannot
tell where the real value sits.

Do:

- Never put a placeholder in template prose. Describe it instead ("the session
  secret below is generated per machine").
- When a template renders a secret, assert the result: the count of the secret
  must equal the number of intended fields (`grep -c "$secret"` → 1), and no
  `@[A-Z_]*@` token may remain (`grep -n '@[A-Z_]\+@'`).
- If the installed file already carries the duplicated comment, re-render it
  from the fixed template rather than editing it by hand.

Evidence (2026-12-06, GitPIM): the first `make service-install` rendered
`~/.local/share/gitpim/config.yaml` from `deploy/system.yaml.in`; the header
comment carried the 64-character secret in place of `@SESSION_SECRET@`. After
rewording the comment, `--force-config` re-rendered the file with exactly one
occurrence of the (new) secret and no remaining `@…@` tokens.
