# ECharts custom series renders nothing usable: `params.data` is undefined and geometry is NaN

## Signal

`renderItem(params, api)` in an ECharts 5.6.0 `type: 'custom'` series:

```
Uncaught TypeError: Cannot read properties of undefined (reading 'raw')   # params.data is undefined
z / z2 / zlevel of displayable is invalid, which may cause unexpected errors.
```

The second line is the tell that the element was created with `NaN` coordinates:
`el.getBoundingRect()` returns `x/y/width/height` of `NaN` (or `null` after JSON),
the element is stored in the display list, and nothing is painted.

Root causes found in 5.6.0:

1. `params.data` is **undefined** in `renderItem`; the raw data item is not passed.
   Only `params.dataIndex` and `api.value(dim)` are available. Keep the metadata
   array in the enclosing closure and index it by `params.dataIndex`.
2. `api.size([0, 1])` returns `NaN` unless the series declares `encode`. Without
   `encode` there are no dimensions to size, so `api.size(...)[1]` is `NaN`, and
   every y derived from it (band height, box top/bottom) becomes `NaN`.
3. With `encode: { y: 0 }`, `api.value(0)` returns the **ordinal index** of the
   category, not the raw name stored in `value[0]` — so a name read back from
   `api.value(0)` and fed to `api.coord([x, name])` fails. Store the index in the
   data and use it, or read non-encoded dimensions with `api.value(i)`.
4. Returning `{type: 'group', children: [...]}` from `renderItem` triggers the
   `z / z2 / zlevel` warning and the children are not reliably painted. Return
   one element per data item instead — split fill / border / label into separate
   custom series (`z: 1`, `3`, `4`) that share the same `data`.

## Check that catches it next time

1. Never trust "the element is in the display list". For every custom-series
   element assert the geometry:
   `var r = el.getBoundingRect(); isFinite(r.x) && r.width > 0`.
2. Capture `console.error` around `setOption` and fail on
   `z / z2 / zlevel of displayable is invalid` and on `Uncaught TypeError`
   (register `window.onerror` in the headless run too — a renderItem exception
   does not surface as a failed exit code).
3. Read the raw value back through `api.value(dim)` in a probe before relying on
   it: a one-item series that logs `api.value(0..4)`, `api.size([0,1])` and
   `api.coord(...)` answers "what does encode give me" in seconds.
4. Verify the data index → category row mapping by sampling the rendered pixels
   at the computed row centre and comparing to the assigned colour, not by
   eyeballing a screenshot.

## Negative results (2026-12-06)

- echarts 5.6.0, custom series **without** `encode`: `api.size([0,1])` → `[0, NaN]`,
  frame rect drawn with `height: NaN`, invisible, no exception.
- Same series with `encode: {x:[2,3], y:0}`: `api.value(0)` → `0` (ordinal) for a
  `value[0]` of `'甲'`; `api.value(1..4)` return the raw values.
- `params.data` → `undefined` in both cases; `params.dataIndex` works.
