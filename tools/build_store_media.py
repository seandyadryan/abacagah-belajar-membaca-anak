"""Compose the verified Android store artwork and captioned gameplay preview."""
from pathlib import Path
from argparse import ArgumentParser
import subprocess

import imageio_ffmpeg
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
VISUALS = ROOT / "play-store"
PROJECT = ROOT / "game" / "assets"
FONT = PROJECT / "fonts" / "AtkinsonHyperlegibleNext.ttf"
INK = "#20364A"
GREEN = "#174D46"
CREAM = "#FFF4DC"
WHITE = "#FFFFFF"
VILLAGE = [
    ("01-home", "Mulai bersama Giga", "Satu ketukan untuk mulai bermain bunyi.", "#CDE9D8"),
    ("02-map", "Jelajahi lima dunia", "30 pelajaran dari bunyi huruf sampai cerita.", "#FFDE9E"),
    ("03-listen", "Dengar dan sentuh", "Ulangi bunyi, lalu pilih huruf yang kamu dengar.", "#CDE9F1"),
    ("04-train", "Rangkai suku kata", "Sambungkan bu dan ku untuk membentuk buku.", "#E5D9F6"),
    ("06-read", "Baca bersama Giga", "Ketuk setiap kata untuk mendengar ulang.", "#D7E5FE"),
    ("07-story", "Tebak isi cerita", "Dengarkan enam cerita dan pilih jawaban bergambar.", "#F6D4C8"),
]


def typeface(size, weight=400):
    font = ImageFont.truetype(FONT, size)
    font.set_variation_by_axes([weight])
    return font


def rounded_image(source, size, radius):
    frame = ImageOps.fit(source.convert("RGB"), size, Image.Resampling.LANCZOS)
    mask = Image.new("L", size)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius, fill=255)
    return frame, mask


def background(size, color):
    w, h = size
    image = Image.new("RGB", size, color)
    shapes = ImageDraw.Draw(image)
    shapes.ellipse((-w * .20, h * .40, w * .38, h * 1.31), fill=CREAM)
    shapes.ellipse((w * .66, -h * .24, w * 1.18, h * .61), fill=CREAM)
    shapes.ellipse((-w * .075, h * .17, w * .095, h * .40), outline="#FFFFFF", width=max(3, w // 280))
    shapes.ellipse((w * .905, h * .69, w * 1.04, h * 1.01), outline="#FFFFFF", width=max(3, w // 280))
    return image


def read_capture(directory, name):
    return Image.open(directory / (name + ".png")).convert("RGB")


def star(draw, cx, cy, size, color):
    points = [(cx, cy - size), (cx + size * .27, cy - size * .28), (cx + size, cy),
              (cx + size * .27, cy + size * .28), (cx, cy + size),
              (cx - size * .27, cy + size * .28), (cx - size, cy),
              (cx - size * .27, cy - size * .28)]
    draw.polygon(points, fill=color)


def phone(image, heading, subheading, accent, icon):
    canvas = background((1920, 1080), accent)
    draw = ImageDraw.Draw(canvas)
    draw.text((960, 33), heading, fill=INK, font=typeface(82, 800), anchor="mt")
    draw.text((960, 137), subheading, fill=GREEN, font=typeface(39, 540), anchor="mt")
    star(draw, 212, 171, 26, "#EE7855")
    star(draw, 1685, 770, 23, "#E77751")
    star(draw, 202, 867, 33, "#8CB9A8")
    icon_frame, rounded = rounded_image(icon, (112, 112), 26)
    canvas.paste(icon_frame, (1690, 50), rounded)
    shadow = Image.new("RGBA", canvas.size)
    ImageDraw.Draw(shadow).rounded_rectangle((242, 229, 1677, 1034), 64, fill=(24, 48, 59, 90))
    canvas.paste(shadow.filter(ImageFilter.GaussianBlur(23)), (0, 0), shadow.filter(ImageFilter.GaussianBlur(23)))
    draw = ImageDraw.Draw(canvas)
    draw.rounded_rectangle((236, 207, 1684, 1041), 62, fill="#17262D", outline="#53686F", width=5)
    draw.rounded_rectangle((253, 218, 1667, 1030), 55, fill="#253940", outline="#455B64", width=2)
    view, frame = rounded_image(image, (1360, 765), 39)
    canvas.paste(view, (280, 241), frame)
    draw.ellipse((255, 616, 266, 627), fill="#0A141A", outline="#69818A", width=2)
    draw.rounded_rectangle((1683, 388, 1690, 524), 3, fill="#3A555D")
    return canvas


def feature(giga):
    canvas = background((1024, 500), "#BEDFCF")
    draw = ImageDraw.Draw(canvas)
    draw.rounded_rectangle((48, 77, 592, 430), 40, fill=CREAM)
    draw.rounded_rectangle((82, 122, 270, 171), 25, fill=GREEN)
    draw.text((176, 146), "Kampung Kata", font=typeface(24, 700), fill=WHITE, anchor="mm")
    draw.text((81, 184), "Abacagah", font=typeface(96, 850), fill=INK, anchor="lt")
    draw.text((85, 306), "Belajar membaca", font=typeface(44, 760), fill=GREEN, anchor="lt")
    draw.text((85, 367), "Bersama Giga", font=typeface(31, 570), fill=INK, anchor="lt")
    canvas.paste(giga, (584, 63), giga)
    star(draw, 934, 106, 23, "#E77751")
    star(draw, 597, 389, 19, "#E3A84A")
    star(draw, 966, 403, 17, "#8CB9A8")
    return canvas


def jpeg(canvas, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(path, quality=92, subsampling=0, optimize=True)


def build_images(captures):
    icon = Image.open(PROJECT / "art" / "app_icon.png")
    icon.convert("RGBA").save(VISUALS / "ikon-aplikasi-512.png", optimize=True)
    asset = captures / "giga.png"
    giga = Image.open(asset).convert("RGBA").resize((385, 385), Image.Resampling.LANCZOS)
    feature(giga).save(VISUALS / "gambar-fitur-1024x500.png", optimize=True)
    wide = captures / "wide"
    for i, (name, heading, subheading, accent) in enumerate(VILLAGE, 1):
        rendered = read_capture(wide, name)
        jpeg(phone(rendered, heading, subheading, accent, icon), VISUALS / "telepon" / f"{i:02d}-{name[3:]}.jpg")
    for directory, size, shots in (
        ("tablet-7-inci", (1920, 1080), ["01-home", "03-listen", "04-train", "08-reward"]),
        ("tablet-10-inci", (1920, 1080), ["02-map", "05-match", "06-read", "07-story"]),
        ("desktop", (2560, 1440), ["01-home", "02-map", "04-train", "07-story"]),
    ):
        for i, name in enumerate(shots, 1):
            path = VISUALS / directory / f"{i:02d}-{name[3:]}.jpg"
            jpeg(read_capture(wide, name).resize(size, Image.Resampling.LANCZOS), path)
    for i, (folder, size, shot, name) in enumerate((
        ("fold-square", (1080, 1080), "04-train", "terbuka-1x1"),
        ("fold-wide", (1440, 1080), "07-story", "terbuka-4x3"),
        ("fold-cover", (1000, 1600), "03-listen", "tertutup-10x16"),
    ), 1):
        desktop = read_capture(captures / folder, shot)
        jpeg(desktop.resize(size, Image.Resampling.LANCZOS), VISUALS / "foldable" / f"{i:02d}-{name}.jpg")


def scene_frame(base, caption, color, icon):
    width, height = 1280, 720
    frame = background((width, height), color)
    draw = ImageDraw.Draw(frame)
    screenshot, mask = rounded_image(base, (1056, 594), 21)
    draw.rounded_rectangle((103, 14, 1177, 627), 31, fill=INK)
    frame.paste(screenshot, (112, 23), mask)
    draw.rounded_rectangle((161, 638, 1119, 702), 31, fill=GREEN)
    draw.text((640, 670), caption, fill=WHITE, font=typeface(38, 758), anchor="mm")
    icon_image, icon_mask = rounded_image(icon, (70, 70), 18)
    frame.paste(icon_image, (26, 630), icon_mask)
    return frame


def tap_ring(frame, xy, phase):
    if xy is None or not 0 <= phase <= 0.52:
        return frame
    frame = frame.copy()
    layer = Image.new("RGBA", frame.size)
    draw = ImageDraw.Draw(layer)
    x, y = 112 + xy[0] * 1056, 23 + xy[1] * 594
    radius = 18 + 24 * (phase / .52)
    opacity = round(255 * (1 - phase / .52))
    draw.ellipse((x - radius, y - radius, x + radius, y + radius), outline=(255, 245, 221, opacity), width=7)
    draw.ellipse((x - radius - 4, y - radius - 4, x + radius + 4, y + radius + 4), outline=(26, 73, 66, opacity), width=3)
    frame.paste(layer, (0, 0), layer)
    return frame


def build_video(captures):
    wide = captures / "wide"
    work = captures / "video"
    work.mkdir(exist_ok=True)
    icon = Image.open(PROJECT / "art" / "app_icon.png")
    fps = 24
    timeline = [
        (0.0, "01-home", "Belajar membaca bersama Giga", "#CDE9D8", None),
        (3.7, "02-map", "5 dunia • 30 pelajaran", "#FFDE9E", None),
        (7.0, "03-listen", "Dengarkan bunyi, lalu sentuh hurufnya", "#CDE9F1", None),
        (9.0, "03b-listen-correct", "Dengarkan bunyi, lalu sentuh hurufnya", "#CDE9F1", (.59, .60)),
        (11.2, "04-train", "Sambungkan gerbong suku kata", "#E5D9F6", None),
        (12.6, "04b-train-first", "Sambungkan gerbong suku kata", "#E5D9F6", (.47, .68)),
        (14.25, "04c-train-correct", "Sambungkan gerbong suku kata", "#E5D9F6", (.63, .68)),
        (16.7, "06b-read-word1", "Ikuti kata yang disorot", "#D7E5FE", None),
        (17.65, "06c-read-word2", "Ikuti kata yang disorot", "#D7E5FE", None),
        (19.95, "07-story", "Jawab pertanyaan dari enam cerita mini", "#F6D4C8", None),
        (23.5, "08-reward", "Kumpulkan stiker setiap selesai belajar", "#FFDE9E", None),
        (26.7, "01-home", "Abacagah • Main dan belajar offline", "#CDE9D8", None),
    ]
    end = 33.0
    mute = work / "gambar.mp4"
    executable = imageio_ffmpeg.get_ffmpeg_exe()
    process = subprocess.Popen(
        [executable, "-nostdin", "-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24",
         "-s", "1280x720", "-r", str(fps), "-i", "-", "-vf", "scale=1920:1080:flags=lanczos",
         "-c:v", "libx264", "-threads", "3", "-crf", "20", "-preset", "fast", "-pix_fmt", "yuv420p", str(mute)],
        stdin=subprocess.PIPE,
    )
    with process.stdin as pipe:
        for index, (start, capture, label, color, tap) in enumerate(timeline):
            stop = timeline[index + 1][0] if index + 1 < len(timeline) else end
            frame = scene_frame(read_capture(wide, capture), label, color, icon)
            reference = frame.tobytes()
            for frame_index in range(round(start * fps), round(stop * fps)):
                phase = (frame_index - round(start * fps)) / fps
                output = tap_ring(frame, tap, phase)
                pipe.write(reference if output is frame else output.tobytes())
    if process.wait() != 0:
        raise RuntimeError("Gambar trailer tidak berhasil dikodekan.")
    sound = PROJECT / "sound"
    voice = PROJECT / "voice"
    cues = [
        (sound / "kampung.ogg", 0.0, .56, True),
        (voice / "halo_giga.ogg", .55, .88, False),
        (voice / "bunyi_a.ogg", 7.85, .87, False),
        (sound / "correct.ogg", 9.04, .59, False),
        (sound / "connect.ogg", 12.62, .66, False),
        (voice / "sampel_buku.ogg", 14.35, .85, False),
        (sound / "sticker.ogg", 23.65, .75, False),
        (voice / "narasi_video.ogg", 24.0, .89, False),
    ]
    args = [executable, "-nostdin", "-hide_banner", "-loglevel", "error", "-y", "-i", str(mute)]
    filters = []
    for stream, (path, at, gain, loop) in enumerate(cues, 1):
        if loop:
            args += ["-stream_loop", "-1"]
        args += ["-i", str(path)]
        delay = round(at * 1000)
        filters.append(f"[{stream}:a]aresample=48000,atrim=duration={end},volume={gain},adelay={delay}:all=1[a{stream}]")
    buses = "".join(f"[a{i}]" for i in range(1, len(cues) + 1))
    filters.append(f"{buses}amix=inputs={len(cues)}:normalize=0,afade=t=out:st=32:d=1,alimiter=limit=.92[mix]")
    args += ["-filter_complex", ";".join(filters), "-map", "0:v", "-map", "[mix]", "-t", str(end),
             "-c:v", "copy", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart",
             str(VISUALS / "abacagah-video-promosi.mp4")]
    subprocess.run(args, check=True)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("captures", type=Path)
    parser.add_argument("--images-only", action="store_true")
    args = parser.parse_args()
    build_images(args.captures)
    if not args.images_only:
        build_video(args.captures)


if __name__ == "__main__":
    main()
