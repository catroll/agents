# Calling urlopen twice for status and body sends the request twice

Trigger: a conditional write (PUT with an `If-Match`-style hash) returns
`409 file changed on disk` immediately after a GET of the same file in the same
script, and the server is otherwise healthy.

Cause: `print(urllib.request.urlopen(req).status, urllib.request.urlopen(req).read())`
builds and sends the request twice. The first call performed the write; the
second saw the new content and correctly rejected the stale hash.

Fix and check:

- Read the response once: `with urlopen(req) as r: status, body = r.status, r.read()`.
- Treat a 409/412 that appears only in a scripted verification as a suspect
  script first; confirm by re-reading server state and the file hash, then
  replay with a single request.
- Grep verification scripts for two `urlopen(` calls on the same `Request`
  object, or for `.status` and `.read()` on separate calls.

Seen while end-to-end testing the GitPIM anniversaries API; the "failure" cost
ten minutes and a false suspicion of the write lock.
