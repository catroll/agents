# Re-encoding YAML with yaml.Marshal re-indents the file to 4 spaces

Trigger: a tool edits one key in a hand-written YAML file and the diff touches
the whole document; list items that were `  - hook: x` become `    - hook: x`,
and nested keys gain two spaces while the untouched sections keep their old
style.

`yaml.Marshal` (gopkg.in/yaml.v3 and the go.yaml.in fork) encodes with an indent
of 4. A round-trip through a `yaml.Node` preserves comments and key order, but
not the original indentation: the encoder reformats everything it writes.

Use an encoder with an explicit indent that matches the file convention:

```go
var buf bytes.Buffer
enc := yaml.NewEncoder(&buf)
enc.SetIndent(2)
if err := enc.Encode(doc); err != nil { ... }
if err := enc.Close(); err != nil { ... }
```

Check that a save keeps the file's style: take a fixture with 2-space nesting and
a list, edit one scalar through the editor, and assert the output still contains
`  - ` and not `    - ` (a byte-exact test is too strict for YAML, but the indent
width is stable). Also assert mode and comment preservation in the same test, so
a formatting regression is caught with the behaviour.

Evidence (2026-12-05, acme-webui config editor): the first save wrote
`dns_providers:\n    - hook: ...` into a 2-space file. Switching to
`yaml.NewEncoder` with `SetIndent(2)` produced `  - hook: ...` and kept every
comment.
