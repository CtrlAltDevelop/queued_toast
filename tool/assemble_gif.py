"""Encodes the frames from generate_media.dart into screenshots/queue.gif.

    flutter test tool/generate_media.dart --update-goldens
    python3 tool/assemble_gif.py

Requires Pillow. The frames themselves are throwaway build output.
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FRAMES = ROOT / "build" / "gif_frames"
OUT = ROOT / "screenshots" / "queue.gif"

FRAME_MS = 80  # Matches the pump interval in generate_media.dart.
WIDTH = 330  # Wide enough to read on pub.dev, small enough to stay under 4 MiB.
COLORS = 128


def main() -> None:
    paths = sorted(FRAMES.glob("*.png"))
    if not paths:
        raise SystemExit(f"no frames in {FRAMES}; run the generator first")

    frames = []
    for path in paths:
        image = Image.open(path).convert("RGB")
        height = round(image.height * WIDTH / image.width)
        image = image.resize((WIDTH, height), Image.LANCZOS)
        frames.append(image.quantize(colors=COLORS, method=Image.MEDIANCUT))

    OUT.parent.mkdir(exist_ok=True)
    frames[0].save(
        OUT,
        save_all=True,
        append_images=frames[1:],
        duration=FRAME_MS,
        loop=0,
        optimize=True,
        disposal=2,
    )
    print(f"{OUT.relative_to(ROOT)}: {len(frames)} frames, {OUT.stat().st_size / 1024:.0f} KiB")


if __name__ == "__main__":
    main()
