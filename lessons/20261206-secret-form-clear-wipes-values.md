# A settings form with a "clear" switch deletes secrets when field names do not match

Trigger: after scripting a POST to a settings form that has a "clear existing
values" checkbox, the stored credentials disappear even though the request
returned 200/303 and contained the values.

A provider form was posted with `clear=on` and the values under `CF_Token` /
`CF_Account_ID`. The form actually names its inputs `cred_CF_Token` /
`cred_CF_Account_ID`; the handler saw a clear request with no recognised
credential fields and replaced the credential map with an empty one. The
response was a redirect to the page (200 after following), so nothing looked
wrong until the config was re-read.

Checks that catch it:

1. Read the rendered form and use its exact `name` attributes - do not infer
   them. `curl -s .../dns?hook=dns_cf | grep -o 'name="cred_[^"]*"'`.
2. Treat a request that sets "clear"/"reset" as destructive: back up the values
   first (or read them and rebuild the wanted set), then POST, then re-read the
   target and assert the expected keys exist with unchanged values.
3. Prefer an explicit per-item delete over a clear-all switch when scripting;
   clear-all plus one typo is a silent wipe.

Same class: "reset to defaults" buttons, import forms that replace a list, and
PUT endpoints that treat a missing field as null.

Evidence (2026-12-06, acme-webui DNS providers): the first scripted POST used
`CF_Token` without the `cred_` prefix and `clear=on`; the provider block came
back with no credentials (200 after the 303). Re-posting with the rendered field
names restored `CF_Token` and `CF_Account_ID`.
