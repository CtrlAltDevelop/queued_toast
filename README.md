# queued_toast

Overlay toasts for Flutter that **queue per screen position**, de-duplicate identical
messages, stack up to five at a time, and fade in and out — all without a
`BuildContext` at the call site.

## Features

- **Three positions** — `top`, `center` and `bottom`, each with its own independent queue.
- **Automatic queueing** — at most five toasts are visible per position; the rest wait their turn.
- **De-duplication** — a toast whose title and description match one already shown or queued is dropped.
- **Five styles** — `error`, `success`, `info`, `warning` and `minimal`, each with a default icon and colour.
- **Light/dark theming** — `ToastTheme` resolves background, text and icon colours from the ambient `Theme` brightness.
- **Fully overridable per call** — colours, icon, radius, elevation, padding, margin, and both durations.

## Install

```yaml
dependencies:
  queued_toast: ^1.0.0
```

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
| `duration` | 2 s | How long the toast stays before reversing out. |
| `animationDuration` | 300 ms | Fade in/out length. |
| `icon` | style default | Replaces the built-in icon entirely. |
| `iconSize` | 24 | Size of the default icon. |
| `bgColor` / `textColor` | theme | Per-call colour overrides. |
| `borderRadius` | 8 | Corner radius of the card. |
| `elevation` | 4 | Material elevation. |
| `padding` | `EdgeInsets.all(8)` | Inside the card. |
| `margin` | `EdgeInsets.all(12)` | Between the card and the screen edge. |

### Theming

Pass a `ToastTheme` to `Toast.init` to restyle every toast at once:

```dart
Toast.init(
  navigatorKey: navigatorKey,
  theme: ToastTheme(
    lightBackgroundColors: {ToastStyle.success: Colors.teal.shade400},
    darkBackgroundColors: {ToastStyle.success: Colors.teal.shade800},
    titleFontSize: 15,
    descriptionFontSize: 13,
  ),
);
```

`ToastTheme.copyWith` merges background-colour overrides into the existing maps
rather than replacing them, so you can tweak a single style and keep the rest.

## License

MIT — see [LICENSE](LICENSE).
