"""Build local Indonesian speech, original music and sound effects."""
from argparse import ArgumentParser
from array import array
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json
import math
import random
import re
import subprocess
import tempfile
import wave

import imageio_ffmpeg

ROOT = Path(__file__).resolve().parents[1] / "game"
FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
RATE = 24000
PI = math.pi
PREFER = {"enak": "[[enak]]", "emas": "[[@mas]]"}


def render_voice(entry, executable):
    destination = ROOT / entry["file"].removeprefix("res://")
    destination.parent.mkdir(parents=True, exist_ok=True)
    text = entry.get("phonemes", entry["text"])
    if "phonemes" not in entry:
        text = re.sub(r"\b(enak|emas)\b", lambda m: PREFER[m[0].lower()], text, flags=re.I)
    pitch = "57" if entry["kind"] in ("feedback", "greeting", "call_and_response") else "51"
    with tempfile.TemporaryDirectory() as temporary:
        wav = Path(temporary) / "clip.wav"
        subprocess.run([executable, f"--path={Path(executable).parent}", "-v", "id+f3", "-s", "125", "-p", pitch, "-g", "2", "-b", "1",
                        "-w", str(wav), text], check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        subprocess.run([FFMPEG, "-nostdin", "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav),
                        "-af", "highpass=f=85,lowpass=f=6700,acompressor=threshold=0.26:ratio=1.5,volume=1.10",
                        "-ar", str(RATE), "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", str(destination)], check=True)
    if destination.stat().st_size < 3400:
        raise ValueError(f"Speech file too short: {entry['id']}")


def note(buffer, time, length, midi, level, timbre="bamboo", wrap=False):
    frequency = 440.0 * 2 ** ((midi - 69) / 12)
    start = round(time * RATE)
    samples = round(length * RATE)
    for offset in range(samples):
        t = offset / RATE
        phase = 2 * PI * frequency * t
        if timbre == "drum":
            tone = math.sin(2 * PI * (86 * t + 2 * (1 - math.exp(-30 * t))))
            env = math.exp(-22 * t)
        elif timbre == "soft":
            tone = math.sin(phase) + 0.16 * math.sin(phase * 2)
            env = math.exp(-2.4 * t)
        else:
            tone = math.sin(phase) + 0.22 * math.sin(phase * 2) + 0.10 * math.sin(phase * 3.01)
            env = math.exp(-5.8 * t)
        env *= min(1, t / 0.009, (samples - offset) / (RATE * 0.07))
        index = start + offset
        if wrap:
            index %= len(buffer)
        if 0 <= index < len(buffer):
            buffer[index] += level * tone * env


def save_sound(title, buffer):
    target = ROOT / "assets" / "sound" / f"{title}.ogg"
    target.parent.mkdir(parents=True, exist_ok=True)
    samples = array("h", [int(31000 * min(1, max(-1, s))) for s in buffer])
    subprocess.run([FFMPEG, "-nostdin", "-hide_banner", "-loglevel", "error", "-y", "-f", "s16le",
                    "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", str(target)],
                   input=samples.tobytes(), check=True)


def assemble_song(title, length, bpm, accompaniment=False, loop=False):
    beat = 60 / bpm
    buffer = [0.0] * round(RATE * length)
    chords = [(48, 55, 60, 64), (45, 52, 57, 60), (41, 48, 53, 57), (43, 50, 55, 62)]
    tune = [[72, 74, 76, 79], [76, 74, 72, 69], [69, 72, 74, 76], [74, 72, 67, 71]]
    bars = round(length / (beat * 4))
    for bar in range(bars):
        chord = chords[bar % len(chords)]
        start = bar * 4 * beat
        for position, midi in zip((0, 1.5, 2, 3), (chord[0], chord[1], chord[2], chord[3])):
            note(buffer, start + position * beat, beat * 1.1, midi, 0.13, "soft", loop)
        for position in (0, 2, 3.5):
            note(buffer, start + position * beat, 0.16, 36, 0.075, "drum", loop)
        if not accompaniment or bar % 2:
            for position, midi in zip((0, 0.75, 2, 3.1), tune[bar % len(tune)]):
                note(buffer, start + position * beat, beat * 0.84, midi, 0.19, wrap=loop)
    if not loop:
        for i in range(round(RATE * 0.55)):
            buffer[-1 - i] *= i / (RATE * 0.55)
    save_sound(title, buffer)


def render_music():
    assemble_song("jingle", 10, 96)
    assemble_song("kampung", 20, 96, loop=True)
    assemble_song("singalong", 48, 100, accompaniment=True)
    for title, pitches in {
        "tap": [78], "connect": [62, 69], "page": [65, 62], "sticker": [74, 81, 77],
        "correct": [72, 76, 79], "finish": [67, 74, 76, 79, 84],
    }.items():
        buffer = [0.0] * round(RATE * (0.23 + len(pitches) * 0.085))
        for i, pitch in enumerate(pitches):
            note(buffer, i * 0.085, 0.25, pitch, 0.35)
        if title == "page":
            rng = random.Random(716)
            for i in range(min(len(buffer), int(RATE * 0.16))):
                buffer[i] += rng.uniform(-1, 1) * math.sin(i * PI / (RATE * 0.16)) * 0.045
        save_sound(title, buffer)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--espeak", required=True)
    parser.add_argument("--samples", action="store_true")
    args = parser.parse_args()
    clips = json.loads((ROOT / "data/voice_manifest.json").read_text(encoding="utf-8"))["clips"]
    if args.samples:
        clips = [c for c in clips if c["id"] in {"bunyi_a", "sampel_ba", "sampel_buku", "sampel_ini_buku"}]
    with ThreadPoolExecutor(max_workers=3) as workers:
        list(workers.map(lambda clip: render_voice(clip, args.espeak), clips))
    if not args.samples:
        render_music()
    print(f"{len(clips)} klip narasi dikodekan sebagai Ogg Vorbis.")


if __name__ == "__main__":
    main()
