# A page class named after a domain kind silently overrides the shared chip style

Trigger: a global stylesheet has `.chip.anniversary` for calendar chips, and a
new page styles its row with a bare `.anniversary { display: grid; padding: … }`.
The row looks right, but every `.chip.anniversary` on other pages changes
layout, padding or hover colour.

Cause: an element with `class="chip anniversary"` matches both selectors.
`.chip.anniversary` only sets background/colour, so the row rule's `display`
and `padding` apply to the chip; for properties the chip rule does set, equal
specificity (0,2,0 vs 0,1,0 — or 0,2,0 for `:hover`) means the later rule in
file order wins. Nothing errors, and the page you are working on looks fine.

Fix and check:

- Prefix page-local classes with the page or role (`anniversary-row`,
  `anniversary-when`), never with the bare domain kind when `.chip.<kind>`
  exists. Same rule for state classes (`today`, `soon`) — scope them to the row.
- In a single global stylesheet, add a test that scans the CSS for selectors on
  bare kind classes: `^\.(event|todo|anniversary|holiday|festival|routine)(?=[\s,{:.])`.
  Vitest returns an empty string for CSS imports by default; `?raw` works after
  setting `test.css: true`.
- When a user comments out a rule to "fix" a visual bug, check the sibling
  selectors (`:hover`, `:last-child`, modifier rules) — they keep matching.

Seen in GitPIM's `/anniversaries` page (`.anniversary` vs `.chip.anniversary`);
the layout rule was commented out during diagnosis, but
`.anniversary:hover` still repainted chips on hover.
