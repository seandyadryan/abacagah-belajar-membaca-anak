"""Build local Indonesian speech, original music and sound effects."""
from argparse import ArgumentParser
from array import array
from pathlib import Path
import json
import math
import random
import subprocess
import tempfile

import imageio_ffmpeg
import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "game"
FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
RATE = 24000
PI = math.pi
VOICE_LOCALE = "id"
ACTIVE_LEVEL_DBFS = -22.0
PEAK_LEVEL_DBFS = -2.5


def voiced_interval(samples, rate):
    frame_size = rate // 100
    frames = np.pad(samples, (0, (-len(samples)) % frame_size)).reshape(-1, frame_size)
    rms = np.sqrt(np.mean(frames ** 2, axis=1))
    active = np.flatnonzero(rms > max(0.0015, float(rms.max()) * 0.055))
    if len(active) == 0:
        raise ValueError("Sintesis tidak menghasilkan sinyal suara.")
    return int(active[0] * frame_size), int((active[-1] + 1) * frame_size), float(
        np.sqrt(np.mean(rms[active] ** 2))
    )


def synthesize(tts, style, clip_id, text, speed=0.94):
    # Supertonic samples its latent using NumPy's global PRNG.
    np.random.seed(2405)
    waveform, duration = tts.synthesize(
        text, voice_style=style, total_steps=8, speed=speed, lang=VOICE_LOCALE
    )
    raw = np.asarray(waveform[0][:round(float(duration[0]) * tts.sample_rate)], dtype=np.float32)
    if len(raw) == 0 or not np.all(np.isfinite(raw)):
        raise ValueError(f"Hasil narasi tidak valid: {clip_id}")
    return raw


def level_speech(samples, rate, lead=0.028, tail=0.082):
    start, end, active_rms = voiced_interval(samples, rate)
    lead_samples = round(lead * rate)
    tail_samples = round(tail * rate)
    segment = samples[max(0, start - lead_samples):min(len(samples), end + tail_samples)]
    segment = np.pad(segment, (max(0, lead_samples - start), max(0, end + tail_samples - len(samples))))
    gain = min(10 ** (ACTIVE_LEVEL_DBFS / 20) / active_rms,
               10 ** (PEAK_LEVEL_DBFS / 20) / float(np.max(np.abs(segment))))
    return np.asarray(segment * gain, dtype="<f4")


def encode_speech(destination, samples, source_rate):
    destination.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [FFMPEG, "-nostdin", "-hide_banner", "-loglevel", "error", "-y",
         "-f", "f32le", "-ar", str(source_rate), "-ac", "1", "-i", "-",
         "-ar", str(RATE), "-c:a", "libvorbis", "-q:a", "5", str(destination)],
        input=np.asarray(samples, dtype="<f4").tobytes(), check=True,
    )


def render_voice(tts, style, entry, destination):
    clip_id = entry["id"]
    text = entry.get("synthesis_text", entry["text"])
    if len(text) == 2 and not text.endswith("."):
        text += "."
    wave = synthesize(tts, style, clip_id, text)
    encode_speech(destination, level_speech(wave, tts.sample_rate), tts.sample_rate)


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
    from supertonic import TTS

    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--model-dir", required=True, type=Path)
    parser.add_argument("--output", type=Path, default=ROOT / "assets" / "voice")
    parser.add_argument("--samples", action="store_true")
    parser.add_argument("--only-new", action="store_true", help="Hanya render berkas yang belum ada.")
    parser.add_argument("--clip", action="append", default=[], help="Render ulang ID klip yang dipilih.")
    parser.add_argument("--music", action="store_true", help="Juga buat ulang musik dan efek suara.")
    args = parser.parse_args()
    manifest = json.loads((ROOT / "data/voice_manifest.json").read_text(encoding="utf-8"))
    clips = manifest["clips"]
    if args.clip:
        missing = set(args.clip) - {c["id"] for c in clips}
        if missing:
            parser.error("ID klip tidak dikenal: " + ", ".join(sorted(missing)))
        if not args.only_new:
            clips = [c for c in clips if c["id"] in args.clip]
    if args.samples:
        clips = [c for c in clips if c["kind"] in {"sample", "vowel_sound", "greeting"}]
    if args.only_new:
        clips = [c for c in clips if c["id"] in args.clip or not (args.output / Path(c["file"]).name).is_file()]
    tts = TTS(model_dir=args.model_dir, auto_download=False, intra_op_num_threads=3,
              inter_op_num_threads=1)
    style = tts.get_voice_style(voice_name=manifest["voice_profile"]["style"])
    args.output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.output.parent) as temporary:
        staging = Path(temporary)
        for number, clip in enumerate(clips, 1):
            filename = Path(clip["file"]).name
            render_voice(tts, style, clip, staging / filename)
            if number % 20 == 0 or number == len(clips):
                print(f"{number}/{len(clips)} klip selesai", flush=True)
        for clip in clips:
            filename = Path(clip["file"]).name
            (staging / filename).replace(args.output / filename)
    if args.music:
        render_music()


if __name__ == "__main__":
    main()
