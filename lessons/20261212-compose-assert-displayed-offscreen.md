# Compose UI test: `assertIsDisplayed` fails for a field below the fold

## Symptom

In a Robolectric Compose test of a scrollable form:

```
Assert failed: The component with Text + InputText + EditableText contains
'端口' (ignoreCase: false) is not displayed!
```

The screen did render the field. It sat below the visible viewport in a
`verticalScroll` column, and `assertIsDisplayed()` checks that the node is
actually on screen, not merely composed.

## What to do

- Assert existence when the test is about the wizard step, not layout:
  `compose.onNodeWithText("端口").assertExists()`.
- When visibility is genuinely under test, scroll first and then assert:
  `compose.onNodeWithText("端口").performScrollTo().assertIsDisplayed()`.
- Do not change the screen or the test screen size to make this message go
  away; the field is reachable and the navigation itself is fine.

## Negative result to keep

The failing assertion was the only failure: compile, `下一步` enablement and
the step transition had already passed in the same test run. Treat "is not
displayed" on a long form as a test-viewport issue first, not a product bug.

Command used (markdocs):

```sh
cd ~/Projects/Mine/markdocs/android
ANDROID_HOME=... MARKDOCS_TEST_HOME=... ./gradlew :app:testDebugUnitTest
```
