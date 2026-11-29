# ECharts chord cannot show flow direction; graph ignores `lineStyle.color: 'source'`

Two separate ECharts traps hit in one task (world grain import/export chart,
echarts 6.1.0):

1. **A chord ribbon has no direction.** `lib/chart/chord/chordLayout.js` gives
   both ends of a ribbon the same span (`|ratio * spanAngle|`) at the same
   radius `r0`, and `ChordEdge.js` has no `edgeSymbol`/arrow support. A ribbon
   therefore looks identical forwards and backwards. `lineStyle.color` options
   `'source'` / `'target'` / `'gradient'` all paint the whole ribbon, so they
   stay symmetric under reversal too. The only place direction exists is the
   tooltip (`ChordSeries.js` `formatTooltip` builds `source > target`).
   Consequence: if a chord chart must answer "who exports to whom", the chart
   form, not the option, is wrong — use a `graph` with arrows or a Sankey.

2. **`graph` silently drops `lineStyle.color: 'source'`.** Every edge comes out
   in one default colour (`stroke="#5070dd"`, the first palette colour), which
   reads as "my colour setting is wrong" rather than "unsupported". Graph edges
   are coloured by an explicit per-link `lineStyle.color`, or by series
   `itemStyle`/`categories`. Fix: assign each node a colour yourself (a
   golden-angle hue sequence gives 20+ distinguishable hues) and copy the
   source node's colour onto each link.

Checks that catch this without eyeballing the image:

- chord: sample an SVG ribbon path and confirm both end arcs use `r0` and the
  same sweep — no arrow marker exists anywhere in the file.
- graph: count unique `stroke` values in the rendered SVG; `1` means per-link
  colours were ignored. Also assert `paths == nodes + edges + edges(arrow)`.
- label clipping: estimate rotated label boxes from the `<text transform="matrix(...)">`
  anchors; at 8% margins the bottom label reached y=947 of a 950px canvas, at
  14% it sits at 893.
- always end a Node probe with `process.exit(0)` — echarts keeps an animation
  timer, so the job hangs otherwise.
