# A dialog's autofocus steals the control the user already clicked

Symptom: a `<select>` inside a modal opens and snaps shut immediately, roughly
when the user clicks it right after the dialog appears. It looked like a bug in
the select itself; the select was never at fault.

## The mechanism

`ui.tsx` had this:

```tsx
useEffect(() => {
  const timer = window.setTimeout(() => {
    boxRef.current?.querySelector<HTMLElement>('input, select, textarea, button')?.focus();
  }, 40);
  return () => window.clearTimeout(timer);
}, [open, onClose]); // <- onClose is an inline arrow from the parent
```

Two separate defects, both real:

1. **The timer races the user.** It fires 40 ms after the dialog mounts and calls
   `focus()` unconditionally. A fast click on the select lands in that window, the
   timer then moves focus to the first focusable element (the close button), and
   the browser closes the open dropdown on blur. Measured with
   `Emulation.setCPUThrottlingRate {rate: 8}`: clicks at +0/+15/+30 ms lose the
   select, +60 ms and later survive. On a phone that window is wide.
2. **The effect re-runs on every parent render.** `onClose` is passed as an
   inline arrow (`onClose={() => setSheet(...)}`), so its identity changes on
   every `App` render — route change, month change, reload, toast — and each one
   restarted the cleanup + timer, yanking focus out of whatever was focused
   inside the dialog. Reproduce by focusing the select, then setting
   `location.hash` and dispatching `hashchange`: focus moves to `BUTTON.icon-btn`
   while the dialog stays open.

A native `<select>` dropdown lives outside the DOM; any `focus()` elsewhere
closes it. Same for the mobile picker. So the visible symptom — "the category
dropdown closes by itself" — is really "something called `focus()`".

## The fix

```tsx
const onCloseRef = useRef(onClose);
onCloseRef.current = onClose; // Escape reads this; not an effect dependency

useEffect(() => {
  // ...
  const timer = window.setTimeout(() => {
    const box = boxRef.current;
    if (!box || box.contains(document.activeElement)) return; // user already picked
    box.querySelector<HTMLElement>('input, select, textarea, button')?.focus();
  }, 40);
  // ...
}, [open]);
```

Two rules generalise:

- **An autofocus timer must check `dialog.contains(document.activeElement)`
  before moving focus.** Focus moved by the user wins over focus moved by the
  component; a timer cannot tell "nothing focused" from "the user is already
  working".
- **Never put a parent-supplied callback in an effect's dependency list if the
  effect does something once-per-opening.** Use a ref, or the effect becomes a
  per-render effect.

## Verifying it without a visible native popup

Headless Chromium never paints the dropdown, so assert on focus instead — losing
focus is the exact event that closes it:

```js
await page.mouse.click(openButton);              // same burst
await page.mouse.click(categorySelect);
await page.waitForTimeout(400);
expect(await page.evaluate(() => document.activeElement?.tagName)).toBe('SELECT');
```

Run it at +0/+15/+30 ms under CPU throttling 8x, plus the route-change
re-render case, plus a keyboard pick (`ArrowDown`, `Enter`) that must still
change the value. All six in `money/.cache/verify-focus-fix.mjs` pass now.
