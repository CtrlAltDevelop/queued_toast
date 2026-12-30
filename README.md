# queued_toast

<p align="center">
  <a href="https://ctrlaltdev.me/queued_toast/">
    <img src="https://img.shields.io/badge/%E2%96%B6_LIVE_DEMO-Try_it_in_your_browser-0175C2?style=for-the-badge&logo=flutter&logoColor=white&labelColor=0F172A" alt="Live demo: try it in your browser" height="44">
  </a>
</p>

[![pub package](https://img.shields.io/pub/v/queued_toast.svg)](https://pub.dev/packages/queued_toast)
[![pub points](https://img.shields.io/pub/points/queued_toast)](https://pub.dev/packages/queued_toast/score)
[![pub likes](https://img.shields.io/pub/likes/queued_toast)](https://pub.dev/packages/queued_toast/score)
[![CI](https://github.com/CtrlAltDevelop/queued_toast/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/CtrlAltDevelop/queued_toast/actions/workflows/ci.yml?query=branch%3Amain)
[![license: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/CtrlAltDevelop/queued_toast/blob/main/LICENSE)
[![live demo](https://img.shields.io/badge/demo-live-brightgreen)](https://ctrlaltdev.me/queued_toast/)
[![Dart](https://img.shields.io/badge/Dart-%5E3.12-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Flutter](https://img.shields.io/badge/Flutter-%E2%89%A53.44-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![last commit](https://img.shields.io/github/last-commit/CtrlAltDevelop/queued_toast/main)](https://github.com/CtrlAltDevelop/queued_toast/commits/main)

Overlay toasts for Flutter that **queue per screen position**, de-duplicate identical
messages, stack up to five at a time, and slide/fade in and out — all without a
`BuildContext` at the call site.

<p align="center">
  <img src="screenshots/queue.gif" alt="Seven toasts raised at once: five stack up, two wait in the queue" width="300">
</p>

<p align="center">
  <img src="screenshots/styles.png" alt="The five toast styles stacked at the centre of the screen" width="240">
  <img src="screenshots/positions.png" alt="One toast at each of the top, center and bottom positions" width="240">
  <img src="screenshots/dark.png" alt="A stack of toasts on a dark-themed screen" width="240">
</p>

<p align="center">
  <em>Queueing · the five styles · the three positions · dark mode</em>
</p>

## Features

- **Three positions** — `top`, `center` and `bottom`, each with its own independent queue.
- **Adjustable edge offset** — `offset` sets how far a `top` or `bottom` toast sits from its edge, on top of the margin and safe area.
- **Automatic queueing** — at most five toasts are visible per position (`Toast.maxVisible`); the rest wait their turn.
- **De-duplication** — a toast whose title and description match one already shown or queued is dropped.
- **Five styles** — `error`, `success`, `info`, `warning` and `minimal`, each with a default icon and colour.
- **Light/dark theming** — `ToastTheme` resolves background, text and icon colours from the ambient `Theme` brightness.
- **Fully overridable per call** — colours, icon, radius, elevation, padding, margin, max width, offset, and both durations.
- **Readable by default** — high-contrast surfaces, a hairline border, a blurred backdrop, and tuned type sizing, weight, tracking and line height.
- **Interactive when you want it** — tap and swipe to dismiss, plus an optional action button. A toast with no callbacks never steals a tap from the screen underneath.
- **Priorities** — `priority: ToastPriority.urgent` jumps ahead of waiting toasts; ties stay in order.
- **Repeat counter** — `showRepeatCount` turns duplicates into a `×N` badge instead of silence.
- **Undo** — `Toast.undo(description: ..., onUndo: ...)` for the delete-then-undo pattern.
- **Touch-friendly** — the timer pauses while a finger or mouse is on the toast; `swipeDirection` limits which swipes dismiss.
- **Bounded queue** — `Toast.maxQueued` keeps a runaway producer from growing memory.
- **Countdown and close button** — `showProgress` draws the time left; `showCloseButton` adds an explicit way out.
- **Groups and dedupe keys** — `group` with `Toast.dismissGroup`, and `dedupeKey` to choose what counts as a repeat.
- **Pause and resume** — `handle.pause()` / `resume()`, or `pauseInBackground` for the whole app.
- **Dismiss reason** — `handle.dismissReason` says whether it timed out, was swiped, tapped and so on.
- **Your own look** — `alignment` for corner toasts, `transitionBuilder` for the animation, `ToastDefaults` for app-wide settings.
- **Dismissible by handle** — `Toast.show` returns a `ToastHandle` for closing or inspecting that one toast.
- **Accessible** — every toast is announced to screen readers, and the slide and fade are skipped when the platform asks to reduce motion.
- **Extra actions** — `actions` adds more than one button.
- **Determinate progress** — `handle.setProgress(0.4)` for uploads and downloads.
- **Queue control** — `Toast.holdQueue()`, `pauseAll()`, `setMaxVisible` per position, `find` by key and `dismissNewest`.
- **Calmer bursts** — `delay`, `replaceGroup` and `dedupeWindow`.
- **Events** — `Toast.events` for logging and analytics.
- **Kind to readers** — `Toast.readingDuration`, `resumeRemaining` and `copyOnLongPress`.
- **Light on dependencies** — Flutter and its `material_ui` package, nothing else.

## Install

```yaml
dependencies:
  queued_toast: ">=1.5.1 <2.0.0"
```

Requires Flutter 3.44.0 or newer — Dart 3.12.0 or newer.

## Usage

Toasts are rendered into the navigator's overlay, so the package needs your root
navigator key once at startup:

```dart
import 'package:queued_toast/queued_toast.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() {
  Toast.init(navigatorKey: navigatorKey);
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      MaterialApp(navigatorKey: navigatorKey, home: const HomePage());
}
```

Then show a toast from anywhere — a bloc, a repository, a callback:

```dart
Toast.show(
  title: 'Order filled',
  description: '0.5 BTC at 64,120 USDT',
  style: ToastStyle.success,
  position: ToastPosition.top,
);
```

`Toast.show` throws if `Toast.init` has not been called.

### Options

| Parameter | Default | Description |
| --- | --- | --- |
| `description` | required | Body text. |
| `title` | `null` | Optional bold line above the description. |
| `style` | `ToastStyle.minimal` | Picks the default background colour and icon. |
| `position` | `ToastPosition.bottom` | Which queue the toast joins. |
| `duration` | 2 s | How long the toast stays before reversing out. `Duration.zero` keeps it up until it is dismissed. |
| `animationDuration` | 300 ms | Slide + fade in/out length. |
| `offset` | 30% of screen height | Extra distance from the top or bottom edge, in logical pixels. Ignored at `center`. |
| `icon` | style default | Replaces the built-in icon entirely. |
| `iconSize` | 20 | Size of the default icon. |
| `bgColor` / `textColor` | theme | Per-call colour overrides. |
| `borderRadius` | 14 | Corner radius of the card. |
| `elevation` | 6 | Material elevation. |
| `maxWidth` | 420 | Widest the card grows before text wraps. |
| `maxLines` | `null` | Lines the description may wrap onto before it ellipsizes. |
| `onTap` | `null` | Called when the card is tapped. |
| `dismissOnTap` | `false` | Whether a tap also dismisses the card. |
| `dismissOnSwipe` | `false` | Whether a horizontal drag dismisses the card. |
| `actionLabel` / `onAction` | `null` | Trailing button and its callback. The button dismisses the toast after running it. |
| `onDismissed` | `null` | Called once the card has left the screen, however it went. |
| `pauseOnHover` | `true` | Holds the `duration` timer while a mouse rests on an interactive toast. |
| `pauseOnTouch` | `true` | Holds the `duration` timer while a finger is down on an interactive toast. |
| `priority` | `ToastPriority.normal` | Order among waiting toasts: `low`, `normal`, `high`, `urgent`. |
| `showRepeatCount` | `false` | Shows `×N` when the same message is raised again. |
| `swipeDirection` | `DismissDirection.horizontal` | Which drags dismiss when `dismissOnSwipe` is on. |
| `restartOnDuplicate` | `false` | A repeat of a toast already on screen restarts its `duration` timer. |
| `semanticLabel` | `null` | What a screen reader announces instead of the title and description. |
| `padding` | `EdgeInsets.symmetric(horizontal: 16, vertical: 12)` | Inside the card. |
| `margin` | `EdgeInsets.all(12)` | Between the card and the screen edge. |
| `showProgress` | `false` | A bar that empties as `duration` runs out. |
| `showCloseButton` | `false` | A trailing close button on the default card (not with `builder`). |
| `alignment` | `ToastAlignment.center` | `start`, `center` or `end` across the stack. |
| `group` | `null` | Tag for `Toast.dismissGroup`. |
| `dedupeKey` | `null` | Replaces title and description as what marks a repeat. |
| `transitionBuilder` | slide + fade | Your own enter and exit animation. Skipped under reduced motion. |
| `actions` | `null` | Extra `ToastAction` buttons, laid out under the message. |
| `copyOnLongPress` | `false` | A long press copies the title and description. |
| `delay` | zero | Waits before joining the queue; dismiss it first and it is never seen. |
| `replaceGroup` | `false` | Dismisses the other toasts of `group`. |
| `dedupeWindow` | zero | Keeps dropping repeats this long after the toast closed. |
| `resumeRemaining` | `false` | A held or paused timer continues instead of starting over. |

The offset is measured on top of `margin` and the safe area, and only the
offset of the oldest toast still on screen at a position is applied — one
position is one stack:

```dart
Toast.show(
  description: 'Pinned 24px above the bottom edge',
  position: ToastPosition.bottom,
  offset: 24,
);
```

### Dismissing and interaction

`Toast.show` returns a `ToastHandle` for the toast it raised:

```dart
final handle = Toast.show(
  description: 'Uploading…',
  duration: Duration.zero, // stays until something dismisses it
);

await upload();
handle.dismiss();
```

`handle.closed` is a `Future` that completes once the toast is gone, however it
went, so a caller can wait for one:

```dart
await Toast.show(description: 'Signed out').closed;
navigator.pushReplacementNamed('/login');
```

Toasts can also be tapped, swiped away, or carry an action button:

```dart
Toast.show(
  title: 'Message archived',
  description: 'Moved to All Mail',
  actionLabel: 'Undo',
  onAction: restore,
  dismissOnSwipe: true,
  onDismissed: () => log('gone'),
);
```

A toast with none of `onTap`, `dismissOnTap`, `dismissOnSwipe` or `onAction` is
wrapped in an `IgnorePointer`, so it never blocks the screen underneath.

To control the stacks themselves:

```dart
Toast.maxVisible = 3;                              // cap per position
Toast.maxQueued = 50;                              // cap waiting per position (default 100)
Toast.dismissAll(position: ToastPosition.top);     // animate a stack out
Toast.reset();                                     // clear everything at once
Toast.dismissGroup('sync');                        // animate out one group
Toast.visibleCount(), Toast.queuedCount();         // inspect a stack
```

A handle can also hold the timer and report why the toast went:

```dart
final handle = Toast.show(description: 'Review me', showProgress: true);
handle.pause();
handle.resume(); // the full duration starts over

if (await handle.dismissReason == ToastDismissReason.swipe) log('swiped');
```

### Buttons, progress and timing

```dart
Toast.show(
  description: 'Incoming call',
  duration: Duration.zero,
  actions: [
    ToastAction(label: 'Answer', onPressed: answer),
    ToastAction(label: 'Mute', onPressed: mute, dismisses: false),
  ],
);

final upload = Toast.show(description: 'Uploading', duration: Duration.zero);
api.upload(file, onProgress: upload.setProgress); // 0 to 1

// Only seen if the save takes longer than half a second.
final saving = Toast.show(
  description: 'Saving',
  duration: Duration.zero,
  delay: const Duration(milliseconds: 500),
);
await save();
saving.dismiss();

const message = 'Your changes will sync when you are back online.';
Toast.show(
  description: message,
  duration: Toast.readingDuration(message),
  dedupeWindow: const Duration(minutes: 1), // one reminder a minute at most
  resumeRemaining: true,
  copyOnLongPress: true,
);

// The newer state replaces the older one.
Toast.show(description: 'Back online', group: 'network', replaceGroup: true);
```

### Controlling the queue

```dart
Toast.holdQueue();    // do not disturb: new toasts wait
Toast.releaseQueue();
Toast.pauseAll();     // freeze every timer
Toast.resumeAll();
Toast.setMaxVisible(ToastPosition.top, 1);      // null restores maxVisible
Toast.find('upload')?.dismiss();                // by dedupeKey
Toast.dismissNewest();                          // for Escape or a back button

Toast.events.listen((e) => log('${e.type.name} ${e.description} ${e.reason}'));
```

`Toast.reset` also ends `holdQueue` and `pauseAll`.

### App-wide defaults

```dart
Toast.init(
  navigatorKey: navigatorKey,
  pauseInBackground: true, // hold timers while the app is hidden
  defaults: const ToastDefaults(
    position: ToastPosition.top,
    alignment: ToastAlignment.end,
    showCloseButton: true,
  ),
);
```

An argument passed to a call always wins over its default.

### Theming

Pass a `ToastTheme` to `Toast.init` to restyle every toast at once:

```dart
Toast.init(
  navigatorKey: navigatorKey,
  theme: ToastTheme(
    lightBackgroundColors: {ToastStyle.success: Colors.teal.shade700},
    darkBackgroundColors: {ToastStyle.success: Colors.teal.shade900},
    fontFamily: 'Inter',
    titleFontSize: 15,
    titleFontWeight: FontWeight.w600,
    descriptionFontSize: 13.5,
    descriptionOpacity: 0.88,
  ),
);
```

Typography is tunable beyond size: `titleFontWeight`, `titleLetterSpacing`,
`titleHeight`, `descriptionFontWeight`, `descriptionLetterSpacing`,
`descriptionHeight` and `descriptionOpacity` all have defaults tuned for small
overlay text, and `fontFamily` swaps the face for both lines. `lightBorderColor`
and `darkBorderColor` control the hairline around the card.

`ToastTheme.copyWith` merges background-colour overrides into the existing maps
rather than replacing them, so you can tweak a single style and keep the rest.

## Regenerating the screenshots

The images above are rendered headlessly, so they stay in step with the code:

```bash
flutter test tool/generate_media.dart --update-goldens && python3 tool/assemble_gif.py
```

The first command writes the stills into `screenshots/` and the GIF's frames
into `build/gif_frames/`; the second encodes those frames into
`screenshots/queue.gif` (needs Pillow). Neither `tool/` nor `build/` ships with
the package.

## License

BSD-3-Clause — see [LICENSE](LICENSE).
