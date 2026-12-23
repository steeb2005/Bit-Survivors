"""Encodes the external 8-bit music pack into one looping OGG per map.

The source pack lives outside the repository, the encoded tracks do not:
  audio/music/<map>.ogg

Source tracks (from "10 8 Bit Music Loops"):
  Track 1 -> dungeon.ogg         (Dungeon)
  Track 2 -> frozen_wastes.ogg   (Snow)
  Track 3 -> crystal_caves.ogg   (CrystalCaves)
  Track 4 -> grasslands.ogg      (Grass)
  Track 5 -> scorched_sands.ogg  (Sand)
  Track 6 -> the_pyre.ogg        (Hell)

Run:  py -3.13 tools/import_music.py
      py -3.13 tools/import_music.py --source "D:/somewhere/10 8 Bit Music Loops"

Needs ffmpeg on PATH, or the copy bundled with imageio-ffmpeg:
  py -3.13 -m pip install imageio-ffmpeg
"""
import argparse
import os
import shutil
import subprocess
import sys

DEFAULT_SOURCE = r"E:\godot\Assets\10 8 Bit Music Loops"
ROOT = os.path.join(os.path.dirname(__file__), "..")
MUSIC_DIR = os.path.join(ROOT, "audio", "music")

# output name -> (source file, map id it plays on)
TRACKS = {
    "dungeon": ("Track 1.wav", "Dungeon"),
    "frozen_wastes": ("Track 2.wav", "Snow"),
    "crystal_caves": ("Track 3.wav", "CrystalCaves"),
    "grasslands": ("Track 4.wav", "Grass"),
    "scorched_sands": ("Track 5.wav", "Sand"),
    "the_pyre": ("Track 6.wav", "Hell"),
}


def ffmpeg_exe() -> str:
    exe = shutil.which("ffmpeg")
    if exe:
        return exe
    try:
        import imageio_ffmpeg
    except ImportError:
        raise SystemExit("ffmpeg not found: install it or `pip install imageio-ffmpeg`.")
    return imageio_ffmpeg.get_ffmpeg_exe()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", default=DEFAULT_SOURCE, help="folder containing Track N.wav")
    parser.add_argument("--quality", type=int, default=4, help="libvorbis VBR quality (0-10)")
    args = parser.parse_args()

    ffmpeg = ffmpeg_exe()
    os.makedirs(MUSIC_DIR, exist_ok=True)
    missing = 0
    for name, (track, map_id) in TRACKS.items():
        src = os.path.join(args.source, track)
        if not os.path.isfile(src):
            print(f"missing: {src}")
            missing += 1
            continue
        dst = os.path.join(MUSIC_DIR, name + ".ogg")
        cmd = [
            ffmpeg, "-y", "-hide_banner", "-loglevel", "error",
            "-i", src,
            "-af", "areverse,silenceremove=start_periods=1:start_silence=0.1:start_threshold=-40dB,areverse",
            "-map_metadata", "-1",
            "-c:a", "libvorbis", "-q:a", str(args.quality),
            dst,
        ]
        subprocess.run(cmd, check=True)
        size = os.path.getsize(dst) / (1024.0 * 1024.0)
        rel = os.path.relpath(dst, ROOT).replace(os.sep, "/")
        print(f"{track:11s} -> {rel:28s} {size:5.1f} MB  ({map_id})")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
