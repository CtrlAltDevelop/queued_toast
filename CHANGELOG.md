## 1.1.0

- New `offset` parameter on `Toast.show`, setting how far a `top` or `bottom`
  toast sits from its edge in logical pixels, measured on top of `margin` and
  the safe area. Defaults to the previous 30% of the screen height.
- New `maxWidth` parameter, so long messages wrap instead of spanning the
  screen, and toasts now respect the safe area.
- Refreshed default look: higher-contrast surfaces, a hairline border, a
  stronger backdrop blur, rounded icons, roomier padding, a 14px radius, and a
  slide-and-fade transition on an ease-out curve.
- Screenshots and an animated demo on the pub.dev listing and in the README,
  rendered headlessly by `tool/generate_media.dart` and `tool/assemble_gif.py`.
- Retuned typography, plus new `ToastTheme` knobs: `fontFamily`,
  `titleLetterSpacing`, `titleHeight`, `descriptionFontWeight`,
  `descriptionLetterSpacing`, `descriptionHeight`, `descriptionOpacity`,
  `lightBorderColor` and `darkBorderColor`.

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
