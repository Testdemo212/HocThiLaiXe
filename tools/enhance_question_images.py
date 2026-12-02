#!/usr/bin/env python3
"""Make the illustrations of the 600-question bank sharper for phone screens.

The pictures extracted from the official PDF are small (about 150-690 px wide),
so the phone has to enlarge them 2-3x and they look soft. This script enlarges
them 2x with Lanczos resampling, applies a mild unsharp mask, and turns the
almost-white scanning noise to pure white. It does not crop, recolour or redraw
anything, so the content of every picture stays exactly as published.

Usage:  python3 tools/enhance_question_images.py --src DIR_WITH_ORIGINALS --out assets/questions
DIR_WITH_ORIGINALS must hold the untouched extractor output (q_*.webp); running
on already enhanced files would enlarge them a second time, so --src and --out
must differ.
"""
import argparse
import pathlib
import sys

from PIL import Image, ImageChops, ImageFilter

# Pictures at least this wide are already big enough and are not enlarged.
KEEP_WIDTH = 800
SCALE = 2
# Pixels whose three channels are all at least this bright are scanning noise.
WHITE_FLOOR = 242


def enhance(image: Image.Image) -> Image.Image:
    image = image.convert("RGB")
    if image.width < KEEP_WIDTH:
        image = image.resize((image.width * SCALE, image.height * SCALE), Image.LANCZOS)
        image = image.filter(ImageFilter.UnsharpMask(radius=1.2, percent=70, threshold=2))
    # Snap near-white to white; every other pixel is left untouched.
    bright = [image.getchannel(c).point(lambda v: 255 if v >= WHITE_FLOOR else 0) for c in range(3)]
    all_bright = ImageChops.darker(bright[0], ImageChops.darker(bright[1], bright[2]))
    return Image.composite(Image.new("RGB", image.size, (255, 255, 255)), image, all_bright)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--src", required=True, type=pathlib.Path)
    parser.add_argument("--out", required=True, type=pathlib.Path)
    args = parser.parse_args()
    if args.src.resolve() == args.out.resolve():
        print("--src and --out must differ", file=sys.stderr)
        return 2
    args.out.mkdir(parents=True, exist_ok=True)
    files = sorted(args.src.glob("q_*.webp"))
    if not files:
        print("no q_*.webp found in --src", file=sys.stderr)
        return 1
    for path in files:
        with Image.open(path) as image:
            enhance(image).save(args.out / path.name, "WEBP", quality=88, method=6)
    print(f"enhanced {len(files)} images")
    return 0


if __name__ == "__main__":
    sys.exit(main())
