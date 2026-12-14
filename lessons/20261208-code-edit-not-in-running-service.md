# A test suite passing does not prove the running service has the code

## Signal

After adding fields to a pydantic model, the new test passed and the live API
still answered:

```
422 {"detail":[{"type":"extra_forbidden","loc":["body","status"], ...}]}
```

for a field the model had accepted for minutes. The suite imports the modules
fresh; the uvicorn process had the previous version in memory.

## Why it is easy to miss

- `pytest` and the service are two different loads of the same package.
- The endpoint existed and answered, so nothing looked down. A listening port
  is not evidence that the code behind it is current.
- The failure surfaced as a validation error from the *caller's* side (a bulk
  import), which reads like a payload bug rather than a stale process.

## The check that catches it

After changing a schema, dependency, route or config default that a live
process holds:

```bash
systemctl --user restart <unit>
systemctl --user is-active <unit>
# then prove the new field is accepted, not just that the path exists
curl -s -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
     -d '{"new_field": "value"}' http://127.0.0.1:8000/api/v1/...
```

Restart before the first client call that depends on the change, not after it
fails.

## Related

`eqr-task project show WN` (a config edit that needed a reload; moved to the board) is the same shape for configuration;
`20261118-unit-runs-prebuilt-binary.md` is the same shape for a compiled
artefact. This one is the Python-module case.
