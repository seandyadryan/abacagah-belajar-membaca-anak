"""Validate the file counts, dimensions, formats, sizes and copy limits for Play Store."""
from pathlib import Path
from contextlib import closing
import subprocess

from PIL import Image
import imageio_ffmpeg

ROOT = Path(__file__).resolve().parents[1] / "play-store"
SPECS = {
    "telepon": (6, 320, 3840, [(16, 9)]),
    "tablet-7-inci": (4, 320, 3840, [(16, 9)]),
    "tablet-10-inci": (4, 1080, 7680, [(16, 9)]),
    "desktop": (4, 1080, 7680, [(16, 9)]),
    "foldable": (3, 960, 3840, [(1, 1), (4, 3), (10, 16)]),
}


def details(path, limit, formats):
    assert path.stat().st_size <= limit, f"{path} terlalu besar"
    with Image.open(path) as asset:
        assert asset.format in formats, f"{path} formatnya salah"
        size = asset.size
        asset.verify()
    return size


assert details(ROOT / "gambar-fitur-1024x500.png", 15_000_000, {"PNG"}) == (1024, 500)
assert details(ROOT / "ikon-aplikasi-512.png", 1_000_000, {"PNG"}) == (512, 512)
with Image.open(ROOT / "gambar-fitur-1024x500.png") as graphic:
    assert graphic.mode == "RGB"
with Image.open(ROOT / "ikon-aplikasi-512.png") as icon:
    assert icon.mode == "RGBA"

for folder, (count, min_side, max_side, required_ratios) in SPECS.items():
    images = sorted((ROOT / folder).glob("*"))
    assert len(images) == count, f"Jumlah gambar berbeda di {folder}"
    identified = []
    for image in images:
        width, height = details(image, 8_000_000, {"JPEG", "PNG"})
        assert min(width, height) >= min_side and max(width, height) <= max_side, image
        found = [(a, b) for a, b in required_ratios if width * b == height * a]
        assert found, f"Rasio {width}:{height} salah untuk {image}"
        identified += found
    assert set(required_ratios) == set(identified), folder

text = (ROOT / "listing-id.md").read_text(encoding="utf-8")
title = text.split("## Nama aplikasi di Play Store", 1)[1].split("##", 1)[0].strip()
short = text.split("## Deskripsi singkat", 1)[1].split("##", 1)[0].strip()
long = text.split("## Deskripsi lengkap", 1)[1].strip()
assert 0 < len(title) <= 30 and 0 < len(short) <= 80 and 0 < len(long) <= 4000
notes = text.split("<id-ID>", 1)[1].split("</id-ID>", 1)[0].strip()
assert 0 < len(notes) <= 500, "Catatan rilis terlalu panjang"

video = ROOT / "abacagah-video-promosi.mp4"
with closing(imageio_ffmpeg.read_frames(video)) as frames:
    metadata = next(frames)
    assert metadata["size"] == (1920, 1080) and metadata["duration"] >= 20
    assert metadata["codec"] == "h264"
    assert len(next(frames)) == 1920 * 1080 * 3
subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-hide_banner", "-loglevel", "error", "-i",
                str(video), "-f", "null", "-"], check=True)
print(f"21 tangkapan layar, ikon, gambar fitur, dan video {metadata['duration']:.1f} detik lulus.")
print(f"Judul {len(title)}, deskripsi singkat {len(short)}, deskripsi lengkap {len(long)}, catatan rilis {len(notes)} karakter.")
