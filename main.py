"""Astral Age Sprint entrypoint (Python 3.13, stdlib only).

Copies keyframes.jpg (the 8-still sheet made from video.mp4 with the
exact commands in the competition's RULES.txt) to /output/entry.png
and prints that path. The video itself (video.mp4, 53 s, 1080x1920,
H.264 + AAC) was made before entry by make_video.sh in this repo from
8 original AI-generated stills (frames/shot1..8.webp, prompts in
frames/PROMPTS.md) joined with slow zooms and crossfades over an
original synthesized pad soundtrack.
"""

import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "keyframes.jpg")
OUT_DIR = os.environ.get("MAKEFUN_OUTPUT_DIR") or "/output"


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    dst = os.path.join(OUT_DIR, "entry.png")
    shutil.copyfile(SRC, dst)
    print(dst)
    return 0


if __name__ == "__main__":
    sys.exit(main())
