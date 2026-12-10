# A control that exists in the DOM can still be invisible to every user

Trigger: a user reports that a page has no start/stop (or delete, or submit)
control. The handler works, the template emits the button, `curl | grep`
finds `class="svc-btn"`, and a test asserting the markup passes — yet the user
is right, the page shows nothing.

Cause: the element is rendered but hidden by CSS. Here `.svc-btn` had
`opacity: 0`, and only `.site:hover .svc-btn { opacity: 1 }` brought it back,
so the affordance appeared only while the pointer sat on that exact row. The
status badge was always visible, which made the page look complete. `opacity: 0`
also keeps the element focusable and clickable at its normal box, so neither
the markup nor an accessibility-tree dump flags it. `@media (hover: none)`
compensated on touch devices, which is why a headless or phone check passed
while the desktop user saw nothing.

Check, in this order, before concluding the feature is missing:

1. Grep the template for the control and the route for its handler; if both
   exist, the bug is presentation, not logic.
2. Read the base rule for `opacity`, `visibility`, `display`, `height: 0`,
   `clip-path` and any `:hover`/`:focus-visible` rule that restores it. A
   primary action gated behind `:hover` is a defect even when it technically
   renders.
3. Assert computed style, not markup: in a real browser evaluate
   `getComputedStyle(el).opacity` / `visibility` and count elements with
   `parseFloat(opacity) > 0`. A Go/JS test that only does
   `strings.Contains(body, `class="…"`)` cannot catch this — it is exactly the
   test that passed while the feature was invisible.
4. Prefer a stylesheet guard test for the default state (extract the selector's
   rule block and fail if it sets `opacity: 0`), so the regression cannot come
   back silently.

Watch for the same shape in `visibility: hidden`, `aria-hidden` left on after a
toggle, and a `max-height: 0` collapse. A screenshot is the strongest evidence,
but when the tooling cannot display images, DOM geometry plus computed style
(answer: 21 buttons, all `opacity: 1`, inside the viewport) is enough.

Seen in `tools/homepage`: the service start/stop buttons were invisible until
row hover from 2026-11-17 (commit 9fc6b462a) until 2026-12-09, while
`docs/operations.md` already described them as visible and `server_test.go`
asserted their markup.
