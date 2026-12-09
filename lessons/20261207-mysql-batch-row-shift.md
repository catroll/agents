# `mysql --batch --raw` 的列值里带换行，整行解析会错位

## Symptom

A script read rows through SSH + `mysql --batch --raw --skip-column-names` and
split each output line on `\t`. It worked on numeric tables, then crashed with
`ValueError: not enough values to unpack (expected 2, got 1)` on
`SELECT key,value FROM new-api.options`. Some option values are JSON with
embedded newlines, so one logical row printed as several physical lines; every
later row shifted and the split produced the wrong column count.

## Cause

`--batch` escapes nothing for newlines and tabs inside values; `--raw` disables
the escaping `mysql` would otherwise do. A `LONGTEXT` column holding a newline
therefore breaks the one-line-per-row premise the parser assumes. Tab inside a
value is worse than a crash: it silently adds a column in the middle of a row.

## Fix

Sanitize the text columns in SQL before they reach the line parser:

```sql
SELECT `key`, REPLACE(REPLACE(value,'\t',' '),'\n',' ') FROM `new-api`.options
```

Do the same for every `text`/`longtext` column the script selects (log content,
JSON `other`, error bodies), and keep numeric columns as-is so the delimiter
cannot appear. Alternative: `SELECT JSON_ARRAYAGG(JSON_OBJECT(...))` returns one
JSON line — but not inside a `GROUP BY` (MySQL answers
`ERROR 1111 Invalid use of group function`); wrap it in a subquery, or sanitize.

## Check

Run the query against the table with the longest free-text column and assert the
row count equals the physical line count:

```sh
python3 - <<'PY'
from cli import newapidb as db
t = db.resolve_target('token')
sql = "SELECT id,user_id,type,created_at,quota,REPLACE(REPLACE(content,'\\t',' '),'\\n',' ') FROM `new-api-logs`.logs WHERE type IN (1,4,6)"
rows = [l for l in db.run_sql(t, sql).split('\n') if l.strip()]
assert all(len(r.split('\t')) == 6 for r in rows), "column shift"
PY
```

The same check catches the silent tab case, which a length-only assertion misses.
