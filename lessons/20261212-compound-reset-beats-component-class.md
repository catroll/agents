# A compound reset selector silently beats the component class

**Signal**: a component's `margin-left`/`padding-left` are in the stylesheet
but the rendered indentation is 0px (or far smaller than the declared value),
and editing the component rule changes nothing visible.

**Check**: compare the component rule's specificity with every earlier reset
that can match the same element. A descendant reset such as

```css
.root ul { margin: 0; padding: 0; }
```

is (0,1,1), while a component class `.child` is only (0,1,0); the reset wins
regardless of source order. Apply a full shorthand on the component
(`margin: 0 0 0 0.85rem; padding: 0 0 0 0.65rem;`) or raise the component
selector to `.root .child`; do not rely on "later rule wins".

**Verify with geometry, not the file**: make the nested element's
`getBoundingClientRect()` visible, or screenshot and compare the text x per
depth. Reading the CSS text back only proves the declaration exists.

**Negative result to avoid**: the indentation looked "almost right" in the
screenshot because each level's chevron/dot shifts the text by a couple of
pixels, and the faint rail line was the only depth cue. Measuring the
computed style exposed the real delta: every level had the same
`margin-left` and `padding-left` after the cascade.

Seen in markdocs' sidebar tree: `.tree-root ul { margin: 0; padding: 0; }`
zeroed `.t-kids { margin-left: 0.85rem; padding-left: 0.4rem; }`, so files
under an expanded directory aligned with the directory's own siblings.
