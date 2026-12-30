## 1.6.0 - 2026-12-30

New:

- `actions` (`ToastAction`): more than one button on a toast.
- `ToastHandle.setProgress`: a determinate progress bar.
- `delay`: show a toast only if it is still wanted after a while.
- `replaceGroup`: a new toast replaces its group.
- `dedupeWindow`: keep dropping repeats after a toast has closed.
- `resumeRemaining`: paused timers continue instead of starting over.
- `copyOnLongPress`: copy the message.
- `Toast.events` (`ToastEvent`, `ToastEventType`): added, shown and closed.
- `Toast.pauseAll`, `resumeAll` and `isPaused`.
- `Toast.holdQueue`, `releaseQueue` and `isQueueHeld`.
- `Toast.setMaxVisible` and `maxVisibleAt`: a limit per position.
- `Toast.find`: the live toast for a `dedupeKey`.
- `Toast.dismissNewest`.
- `Toast.readingDuration`: a duration that fits the text.

Performance:

- The countdown bar repaints on its own layer; the card's content is no longer repainted on every frame it runs.

Fixed:

- A `dismissOnSwipe` toast swallowed taps beside its card.
- A message repeated while its swiped twin was collapsing was lost.
- Large text no longer raises overflow errors: a tall stack runs off the far edge, and a long action label wraps.
- The action button and `×N` badge spacing follows right-to-left layouts.
- `update`, or a counted repeat, from `build` or `initState` threw.
- Toasts that never time out kept their slots after the navigator was replaced, so nothing new appeared.
- `maxQueued` could drop toasts that had a free slot, when raised before the navigator mounted.
- Raising `maxVisible` through `init` now shows waiting toasts.
- Calling `init` without `pauseInBackground` while hidden left timers stopped.
- A toast made persistent by `update` while hovered could never time out again.
- `Toast.promise` left the loading toast up when the `error` message builder threw.
- `ToastHandle.update` with a new duration threw from `build` on a `showProgress` toast.
- On a `showProgress` toast, `update` from no timeout to a timed one no longer rebuilds a `builder`'s state from scratch.

## 1.5.1

No change to the package's API or behaviour.

- Search engines: canonical URL, clearer title, description and introduction on the published web page.
- CI: updated the GitHub Actions versions used by the workflows.

## 1.5.0

New:

- `showProgress`: a countdown bar.
- `showCloseButton`: a close button on the default card.
- `dedupeKey`: choose what counts as a duplicate.
- `group` and `Toast.dismissGroup`.
- `ToastHandle.dismissReason` (`ToastDismissReason`): why a toast went.
- `ToastHandle.pause`, `resume` and `isPaused`.
- `Toast.init(pauseInBackground: true)`: hold timers while the app is hidden.
- `transitionBuilder`: your own enter and exit animation.
- `alignment` (`ToastAlignment`): start, center or end.
- `Toast.init(defaults: ToastDefaults(...))`: app-wide option defaults.

Performance:

- A change to a stack now rebuilds only the toast that changed. A `builder` is therefore no longer re-run when other toasts come and go; watch your own state inside it.
- Stacked cards share one backdrop blur group.

Fixed (behaviour changes):

- Top and center stacks take their margin and offset from the oldest toast, not the newest.
- Tapping the action again while the toast animates out no longer reruns `onAction`.
- `Toast.undo` toasts are never de-duplicated, so each `onUndo` is kept.
- Each `Toast.promise` call gets its own toast, even with the same loading text.
- `semanticLabel` is announced for `builder` toasts too.

## 1.4.0

- `priority` (`ToastPriority`): a higher priority toast waiting for a slot is promoted before lower ones; equal priorities stay first come first served.
- `showRepeatCount` and `ToastHandle.repeatCount`: a de-duplicated message counts its repeats and can show a `×N` badge.
- `swipeDirection`: choose which drags dismiss a swipeable toast.
- `Toast.undo`: a toast with an Undo button; the callback runs only on press, never on timeout.
- `pauseOnTouch` (on by default): a finger or stylus held on an interactive toast holds its timer, alongside the existing hover pause.
- Faster and bounded: `Toast.maxQueued` (default 100) caps each waiting queue, dropping the lowest priority newest toast; hover and touch now share one hold counter, so a timer is only (re)started once every pointer has let go.
- `ToastHandle.update`: change a live toast in place.
- `Toast.promise`: follow a future with one loading, success or error toast.
- `builder`: draw a toast's content yourself.
- `onShow`: hook for haptics or sound when a toast appears.
- `semanticLabel`: set what a screen reader announces.
- Audited every timer, animation controller and ticker for leaks (dismiss, dismissAll, reset, update, hover pause, dedupe); none found, now covered by regression tests.

## 1.3.2

- Licensed under BSD-3-Clause. Requires a newer Dart SDK and Flutter; dependencies upgraded. No change to the public API.

## 1.3.1

- README: a visible link to the live demo under the introduction.

## 1.3.0

- `restartOnDuplicate` on `Toast.show`: raising a message that is already on
  screen restarts its `duration` timer, so a repeated message stays up through
  a burst instead of timing out underneath it.
- Faster: `ToastHandle.isActive` and `dismiss` resolve in constant time rather
  than scanning every queue, and each toast in a stack is keyed and isolated in
  a `RepaintBoundary`, so a change to the stack rebuilds and repaints only the
  toast that changed.
- License changed from MIT to AGPL-3.0-only.

## 1.2.0

- `ToastHandle.closed`, a `Future` that completes once the toast is gone —
  dismissed, timed out, swiped, dropped from the queue or torn down by
  `Toast.reset()`.
- `pauseOnHover` (on by default): a mouse resting on an interactive toast holds
  its `duration` timer, so its action button can be reached.
- Fixed: `Toast.show` from `initState` or `build` threw "markNeedsBuild called
  during build"; the toast now waits for the end of the frame.
- Fixed: a bottom toast with a small `offset` was hidden behind the on-screen
  keyboard.
- Fixed: every rebuild of a stack added a status listener to each toast's
  animation controller that was never removed.
- Fixed: a throwing `onDismissed` callback left that position's queue stuck,
  and a toast that arrived while others waited for the navigator could jump
  ahead of them.
- Fixed: a toast raised before the navigator mounted was never retried if the
  first frame still had no overlay.
- Material widgets and icons now come from the `material_ui` package
  (`>=1.0.0 <2.0.0`) instead of `package:flutter/material.dart`.
- Publishing to pub.dev is automated: pushing a `vX.Y.Z` tag on main publishes
  that version through GitHub Actions, after checking it against the pubspec
  and the changelog.

## 1.1.1

- Fixed: a toast raised while an identical one was animating out was dropped
  and handed back the dying toast's handle; leaving toasts no longer count as
  duplicates.
- Fixed: dismissing a queued toast more than once ran its `onDismissed`
  callback more than once.
- Fixed: `ToastTheme.hashCode` depended on the insertion order of its colour
  maps, so equal themes could hash differently.
- CI moved to the shared reusable workflow in
  CtrlAltDevelop/ci-workflows: formatting, `analyze --fatal-infos`, the tests,
  the example, a changelog entry per version, and a pana score with no points
  lost — the same gate across every package here.
- Dependency bounds are explicit ranges rather than carets — a floor that
  resolves on the supported SDK, the next major as the ceiling — so a consumer
  already on an older version in the same major is not forced to move.
- The README carries the pub, pub points, CI and licence badges the other
  packages here carry.

## 1.1.0

- `Toast.show` returns a `ToastHandle`, so a single toast can be dismissed
  (`handle.dismiss()`) or checked (`handle.isActive`) without touching the
  whole stack.
- Interaction: `onTap`, `dismissOnTap`, `dismissOnSwipe`, and an optional
  trailing action button via `actionLabel` + `onAction`. A toast with none of
  these is wrapped in an `IgnorePointer`, so it never steals a tap from the
  screen underneath.
- `onDismissed`, called once the card has left the screen, however it went.
- `duration: Duration.zero` keeps a toast up until something dismisses it.
- `maxLines`, capping how far the description wraps before it ellipsizes.
- `Toast.dismissAll({position})` animates everything out, `Toast.reset()`
  removes it all without animating, and `Toast.visibleCount` /
  `Toast.queuedCount` report the state of a stack.
- `Toast.maxVisible` makes the five-toast cap configurable.
- Toasts are announced to screen readers, and honour the platform's
  "reduce motion" setting by skipping the slide and fade.
- `ToastTheme` is now `const`-constructible and exposes `blurSigma`,
  `borderWidth`, `backgroundOpacity` and `spacing`.
- Dropped the `equatable` dependency; the package now has no third-party
  dependencies at all.
- Fixed toasts raised in the same frame replacing each other instead of
  stacking, and timers outliving a dismissed toast.
- Test suite covering queueing, de-duplication, dismissal, interaction,
  theming and reduced motion.

## 1.0.0

- Initial release, extracted from an internal application module.
- Dartdoc across the public API, and a runnable example app under `example/`
  covering positions, styles, queueing, de-duplication and per-call overrides.
- `Toast.init` / `Toast.show` static API backed by navigator overlay entries.
- Per-position queues (`top`, `center`, `bottom`) with a five-toast visible cap
  and de-duplication of identical pending or active toasts.
- Five styles (`error`, `success`, `info`, `warning`, `minimal`) with default
  icons and colours.
- `ToastTheme` with light/dark background, text and icon colours, title and
  description text styles, and a merging `copyWith`.
- `offset` on `Toast.show`, setting how far a `top` or `bottom` toast sits from
  its edge in logical pixels, measured on top of `margin` and the safe area.
  Left null it falls back to 30% of the screen height.
- `maxWidth`, so long messages wrap instead of spanning the screen, and a stack
  that stays inside the safe area.
- Default look: higher-contrast surfaces, a hairline border, a
  stronger backdrop blur, rounded icons, roomier padding, a 14px radius, and a
  slide-and-fade transition on an ease-out curve.
- Screenshots and an animated demo on the pub.dev listing and in the README,
  rendered headlessly by `tool/generate_media.dart` and `tool/assemble_gif.py`.
- Typography tuned for small overlay text, with `ToastTheme` knobs for `fontFamily`,
  `titleLetterSpacing`, `titleHeight`, `descriptionFontWeight`,
  `descriptionLetterSpacing`, `descriptionHeight`, `descriptionOpacity`,
  `lightBorderColor` and `darkBorderColor`.
