# An unknown series type renders an empty chart without failing

## Signal

`chart.setOption({series: [{type: 'chord', ...}]})` against ECharts 5.6.0:

```
[ECharts] Unknown series chord
```

The call returns normally, no exception is thrown, `renderToSVGString()` returns a
valid SVG of 233 bytes: the `<svg>` wrapper and background `<rect>` only, **0 `<path>`**.
Any "it ran without errors" check passes; the chart the user opens is blank.

## Why it matters

Chart libraries dispatch on `series[i].type` with a string lookup table. A version that
lacks the type logs one warning (easily lost among thousands of lines) and drops the
series. Nothing in the option is validated against the installed build, so a config
written against the docs of a newer release silently produces nothing on an older one.

The same shape exists elsewhere: an unknown mark type in a plotting library, an unknown
`kind` in a serializer, an unknown `component` name in a form builder — accepted, ignored,
empty output.

## Check that catches it next time

1. Confirm the series type exists in the **installed** version before trusting the render:
   `node -e "require('<pkg>/package.json').version"` and look for
   `<pkg>/lib/chart/<type>/<type>.js` (ECharts ships one directory per series).
2. Assert on rendered element counts, not on "no exception":
   `(svg.match(/<path/g) || []).length > 0`.
3. Capture the warning: route `console.error` into a list around `setOption` and fail the
   check when it contains `Unknown series`.
4. Install the version the feature needs for verification in a scratch prefix
   (`npm install echarts@6.1.0 --prefix /tmp/echarts6`), not into the project.

## Negative results (2026-11-29)

- echarts 5.6.0: `type: 'chord'` → warning only, 0 paths.
- echarts 6.1.0 (npm `latest` then): `lib/chart/chord/chord.js` present; SSR SVG renders
  16 paths for a 4-node sample; a self-link (`Others -> Others`) also renders (7 paths).
- Chord works headless with `echarts.init(null, null, {renderer: 'svg', ssr: true})`, so a
  server-side render is enough to prove the option shape.
