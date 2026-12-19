# githubtoy.py crashes or returns unrelated repos when the query carries qualifiers

Symptom (2026-12-16, evaluating "relationship graph" libraries):

```
python ~/Projects/StdEnv/scripts/githubtoy.py "contact relationship graph visualization language:typescript stars:>500" --without-shields
# -> only the DeprecationWarning + "use .../private.json", no results at all
```

Three differently-worded queries (`language:typescript stars:>500`,
`pushed:>2025-09-01 stars:>300`, `language:python stars:>2000`) each printed
nothing. `--help` was worse: it searched for the word "help" and grouped results
under bogus languages (`## \`1C Enterprise\``, `## \`Apex\``), then died:

```
Traceback (most recent call last):
  File ".../githubtoy.py", line 208, in <module>
    + f"\n    {repo.description.strip()}"
AttributeError: 'NoneType' object has no attribute 'strip'
```

Two defects, both in the script, not in the query: it does not treat unknown
arguments as flags (`--help` becomes part of the search text), and it assumes
every repo has a `description`.

Consequences for the adopt-vs-write step: silence is **not** evidence of "no
existing project". Treat an empty result or a traceback as "search unavailable",
fall back to `web_search` for prior art, and say in the write-up which tool
produced the evidence. Do not spend more than one retry on it; a second
retry with a simpler query is still cheap, but a third is not.

Fix belongs in `~/Projects/StdEnv/scripts/githubtoy.py`: reject unknown
`--`-prefixed args with a usage line, and guard `repo.description or ""`.
