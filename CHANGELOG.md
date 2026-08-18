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
