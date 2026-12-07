"""Authoring source for the 30 Abacagah lessons and Indonesian recording manifest."""
from pathlib import Path
import json
import re
from build_categories import extend_categories, make_categories
from build_picture_vocab import apply_picture_vocab

ROOT = Path(__file__).resolve().parents[1] / "game"
CLIPS = {}
WORLDS = []
LAST = ""


def voice(text, kind="instruction", synthesis_text=None, nickname=None):
    key = nickname or f"v{len(CLIPS) + 1:04d}"
    signature = (text, synthesis_text)
    if not nickname:
        for clip in CLIPS.values():
            if (clip["text"], clip.get("synthesis_text")) == signature:
                return clip["id"]
    entry = dict(id=key, text=text, file=f"res://assets/voice/{key}.ogg",
                 kind=kind, status="perlu_uji_dengar_penutur_indonesia")
    if synthesis_text:
        entry["synthesis_text"] = synthesis_text
    CLIPS[key] = entry
    return key


def world(key, title, subtitle, art):
    WORLDS.append(dict(id=key, title=title, subtitle=subtitle, art=art, lessons=[]))


def lesson(key, title, goal, *steps):
    global LAST
    WORLDS[-1]["lessons"].append(dict(id=key, title=title, goal=goal,
                                      prerequisite=LAST, steps=list(steps)))
    LAST = key


ART = {w: w for w in ("buku bola topi sapi padi sepeda apel ikan ular emas obor meja sapu batu "
                     "tas kuda roti susu pita bunga budi siti ibu daun bebek mata").split()}


def item(word, illustrated=False):
    result = dict(id=word, label=word, voice=sound(word))
    if illustrated and word.lower() in ART:
        result["art"] = ART[word.lower()]
    return result


def sound(text):
    vowels = {"a": "A.", "i": "I.", "u": "U.", "e": "É.", "o": "O.", "ê": "Ê."}
    if text in vowels:
        return voice(text, "vowel_sound", vowels[text], "bunyi_" + ("pepet" if text == "ê" else text))
    return voice(text, "syllable_or_word")


def ask(kind, prompt, spoken, target, choices=(), answer="", hint="", **extras):
    hint = hint or f"Perhatikan lagi. Coba {target}."
    return dict(kind=kind, prompt=prompt, voice=voice(spoken),
                target=target, target_voice=sound(target),
                options=list(choices), answer=answer,
                hint=hint, hint_voice=voice(hint, "hint"), **extras)


def listen(target, distractors, context="", art="", fallback=None, first=False):
    shown = "Sentuh huruf yang kamu dengar." if len(target) == 1 else "Sentuh yang kamu dengar."
    if first:
        spoken = "Dengarkan. A. Sentuh huruf a."
    elif context:
        spoken = context
    else:
        spoken = f"Dengarkan. {target}."
    hint = f"Dengarkan lagi bunyinya. Cari kartu {target}."
    result = ask("listen", shown, spoken, target, map(item, (target, *distractors)), target, hint, art=art)
    result["stimulus"] = sound(target)
    result["feedback"] = f"✓ Betul! Kamu menemukan {target}."
    if re.fullmatch(r"[bcdfghjklmnpqrstvwxyz][aiueo]", target):
        result["speak_choice"] = True
    if fallback:
        result["retry"] = fallback
    return result


def listen_pepet():
    step = listen("e", ["i"], "Dengarkan emas. Huruf awalnya e. Sentuh e.", "emas")
    step["stimulus"] = sound("ê")
    step["target_voice"] = sound("ê")
    return step


def intro_vowel(letter, example, distractor, note):
    return listen(letter, [distractor], note, ART.get(example, ""), first=letter == "a")


def syllable_intro(syllable, peer, consonant):
    letter_names = {"m": "em", "b": "be", "p": "pe", "s": "es", "t": "te"}
    return listen(syllable, [peer],
                  f"Nama huruf {consonant} adalah {letter_names[consonant]}. Saat digabung dengan {syllable[-1]}, hasilnya {syllable}. Sentuh {syllable}.")


def train(word, parts, wrong):
    options = list(dict.fromkeys([*parts, wrong]))
    result = ask("train", f"Rangkai kata {word}.", f"Ketuk gerbong, lalu tempatnya. Rangkai {word}.",
                 word, map(item, options), parts[0],
                 "Mulai dari " + ", lalu ".join(parts) + f". Jadilah {word}.",
                 parts=parts, part_voices=[sound(s) for s in parts])
    result["feedback"] = "✓ " + " + ".join(parts) + " = " + word
    result["feedback_voice"] = voice("Betul! " + ", ".join(parts) + f" jadi {word}.", "feedback")
    return result


def match(word, choices, reverse=False):
    if reverse:
        return ask("match", "Pilih kata yang cocok.", "Lihat gambarnya. Baca lalu pilih kata yang cocok.", word,
                   map(item, choices), word, f"Gambar ini adalah {word}. Cari kata {word}.", art=ART.get(word, ""))
    return ask("match", f"Baca: {word}", "Baca kata di layar. Pilih gambar yang cocok.", word,
               (item(w, True) for w in choices), word, f"Kata ini dibaca {word}. Coba cocokkan gambarnya.",
               art=ART.get(word, ""), reveal_art=True, hide_option_labels=True)


def missing(word, parts, index, distractors):
    removed = parts[index]
    display = "".join(part if i != index else "___" for i, part in enumerate(parts))
    return ask("missing", f"Lengkapi {display}", f"Dengarkan. {word}. Bagian mana yang hilang?",
               word, map(item, [removed, *distractors]), removed, f"Pilih {removed} supaya menjadi {word}.",
               art=ART.get(word, ""))


def line(text):
    return dict(text=text, voice=voice(text, "complete_sentence"),
                words=[dict(text=t, voice=sound(re.sub(r"[.!?,]$", "", t))) for t in text.split()])


def read(text, art=""):
    return ask("read", "Baca bersama Giga.", "Ikuti suara Giga. Kamu juga boleh mengetuk katanya.",
               text, hint="Sentuh kata untuk mendengar ulang.", lines=[line(text)], art=art)


def quiz(lines, question, answer, distractors, art):
    return ask("story", question, question, answer, (item(w, True) for w in (answer, *distractors)),
               answer, f"Dengar ceritanya lagi. Cari gambar {answer}.",
               lines=[line(text) for text in lines], art=art)


world("taman", "Taman Bunyi", "Kenali bunyi vokal satu per satu bersama Giga.", "taman")
lesson("bunyi-a", "Kenalan dengan a", "Mendengar dan menemukan bunyi a.",
       intro_vowel("a", "apel", "i", "Dengarkan bunyi a pada apel."),
       listen("a", ["o"], "Bunyi awal apel adalah a. Sentuh huruf a.", "apel"),
       listen("a", ["u"], "Coba sekali lagi. A.", fallback=listen("a", ["i"], art="apel")),
       listen("a", ["i", "o"], "Dengar baik-baik. Temukan a."))
lesson("bunyi-i", "Kenalan dengan i", "Mengenali i dari kata ikan dan membedakannya dari a.",
       intro_vowel("i", "ikan", "a", "Ini ikan. Bunyi awalnya i. Sentuh huruf i."),
       listen("i", ["a"]), listen("a", ["i"]), listen("i", ["a"], art="ikan"))
lesson("bunyi-u", "Kenalan dengan u", "Menghubungkan bunyi u dengan bentuk huruf u.",
       intro_vowel("u", "ular", "a", "Ular diawali bunyi u. Cari u."),
       listen("u", ["i"]), listen("i", ["u", "a"]), listen("u", ["a", "i"], art="ular"))
lesson("bunyi-e", "Dua bunyi huruf e", "Mendengar e pada enak dan e pepet pada emas.",
       listen("e", ["a"], "Ini huruf e. Dengarkan e pada kata enak. Sentuh e."),
       listen_pepet(),
       ask("listen", "Mana contoh bunyi seperti awal enak?", "Dengarkan. Enak. Mana kata yang bunyinya sama seperti awal enak?",
           "enak", map(item, ["enak", "emas"]), "enak", "Ulangi enak, lalu dengarkan perbedaannya dengan emas."),
       ask("listen", "Mana contoh bunyi e pada emas?", "Dengarkan. Emas. Sentuh kartu emas.",
           "emas", map(item, ["emas", "enak"]), "emas", "Emas memakai bunyi e pepet.", art="emas"))
lesson("bunyi-o", "Kenalan dengan o", "Membandingkan bunyi o dengan a dan u.",
       intro_vowel("o", "obor", "a", "Obor diawali o. Sentuh huruf o."),
       listen("o", ["u"]), listen("u", ["o", "e"]), listen("o", ["a", "i"], art="obor"))
lesson("bunyi-campur", "Pesta bunyi vokal", "Mengulang a, i, u, e, dan o dengan pilihan yang diacak.",
       listen("a", ["o", "u"]), listen("i", ["a", "e"]), listen("u", ["i", "o"]),
       listen("e", ["a", "o"], "Dengarkan bunyi awal enak. Cari hurufnya."), listen("o", ["u", "e"]))

world("pasar", "Pasar Suku Kata", "Gabungkan huruf dengan vokal dan ucapkan suku kata.", "pasar")
for consonant in "mbpst":
    a, i, u = [consonant + v for v in "aiu"]
    lesson(f"suku-{consonant}", f"Kenal {a}, {i}, {u}",
           f"Membaca {a}, {i}, dan {u} sebagai satu bunyi suku kata.",
           syllable_intro(a, i, consonant),
           listen(i, [a], f"Dengarkan hasil gabungan berikut. {consonant} dan i menjadi {i}. Sentuh {i}."),
           listen(u, [a, i], f"Dengarkan hasil gabungan berikut. {consonant} dan u menjadi {u}. Sentuh {u}."),
           listen(i, [u, a], fallback=listen(a, [i, u])), listen(u, [i, a]))
lesson("suku-campur", "Suku kata di pasar", "Membedakan suku kata yang memakai m, b, p, s dan t.",
       listen("ba", ["ma", "pa"]), listen("bi", ["ti", "si"]), listen("bu", ["mu", "pu"]),
       listen("sa", ["ta", "pa"]), listen("tu", ["su", "mu"]))

world("kebun", "Kebun Kata", "Rangkai gerbong, isi bagian kosong, dan cocokan gambar.", "kebun")
VOCAB = [
    ("buku", ["bu", "ku"], "bola", ["bo", "la"], "ku", "la"),
    ("sapi", ["sa", "pi"], "topi", ["to", "pi"], "pa", "ti"),
    ("padi", ["pa", "di"], "sepeda", ["se", "pe", "da"], "bi", "de"),
    ("mata", ["ma", "ta"], "pita", ["pi", "ta"], "mi", "pa"),
    ("susu", ["su", "su"], "roti", ["ro", "ti"], "si", "ri"),
    ("sapu", ["sa", "pu"], "batu", ["ba", "tu"], "pa", "bu"),
]
for a, a_parts, b, b_parts, wrong_a, wrong_b in VOCAB:
    if wrong_a in a_parts:
        wrong_a = "ba"
    if wrong_b in b_parts:
        wrong_b = "pi" if "pi" not in b_parts else "bu"
    recap = match(a, [a, b, "buku" if a != "buku" else "topi"], not (a in ART and b in ART))
    lesson(f"kata-{a}", f"{a.capitalize()} dan {b}",
           f"Membaca suku kata lalu menyatukannya menjadi {a} dan {b}.",
           train(a, a_parts, wrong_a), train(b, b_parts, wrong_b),
           missing(a, a_parts, 0, [wrong_a, "mi" if wrong_a != "mi" else "bo"]),
           missing(b, b_parts, len(b_parts) - 1, [wrong_b, "mu" if wrong_b != "mu" else "pi"]),
           recap)

world("stasiun", "Stasiun Kalimat", "Dengar setiap kata dan baca kalimat pendek.", "stasiun")
SENTENCES = [
    ("Ini bola", "bola", ["Ini bola.", "Ini buku.", "Itu bola.", "Itu buku."], ["bola", "buku"]),
    ("Itu sapi", "sapi", ["Itu sapi.", "Ini topi.", "Itu topi.", "Ini sapi."], ["sapi", "topi"]),
    ("Budi baca buku", "budi", ["Ini Budi.", "Budi baca buku.", "Budi bawa bola.", "Ini buku Budi."], ["buku", "bola"]),
    ("Siti bawa pita", "siti", ["Ini Siti.", "Siti bawa pita.", "Siti bawa sepeda.", "Itu pita Siti."], ["pita", "sepeda"]),
    ("Ibu bawa susu", "ibu", ["Ini Ibu.", "Ibu bawa susu.", "Ibu bawa roti.", "Ini susu Ibu."], ["susu", "roti"]),
    ("Budi dan Siti", "budi", ["Budi bawa sapu.", "Siti bawa topi.", "Ibu lihat padi.", "Itu batu."], ["sapu", "topi"]),
]
for i, (title, art, texts, answers) in enumerate(SENTENCES):
    observation = ask("story", "Pilih gambar yang cocok.", "Dengar kalimatnya. Pilih gambar yang cocok.",
                      answers[0], (item(t, True) for t in answers), answers[0],
                      f"Kalimatnya tentang {answers[0]}.", lines=[line(texts[0] if i < 2 or i == 5 else texts[1])], art=art)
    lesson(f"kalimat-{i + 1}", title, "Mengikuti urutan kata di kalimat pendek.",
           *(read(t, art) for t in texts), observation)

world("rumah", "Rumah Cerita", "Dengar cerita mini dan temukan jawabannya lewat gambar.", "rumah")
STORIES = [
    ("Buku Budi", "buku", ["Ini Budi.", "Budi baca buku.", "Ini buku Budi."],
     [("Siapa yang membaca?", "budi", ["siti", "ibu"]), ("Apa yang dibaca Budi?", "buku", ["bola", "sapu"]), ("Buku siapa ini?", "budi", ["ibu", "siti"])]),
    ("Bola dan topi", "bola", ["Ini bola.", "Itu topi.", "Siti bawa topi.", "Budi bawa bola."],
     [("Apa yang dibawa Siti?", "topi", ["bola", "pita"]), ("Siapa yang membawa bola?", "budi", ["siti", "ibu"]), ("Apa yang dibawa Budi?", "bola", ["topi", "buku"])]),
    ("Pita di sepeda", "sepeda", ["Siti bawa pita.", "Siti bawa sepeda.", "Itu pita Siti."],
     [("Siapa yang membawa pita?", "siti", ["budi", "ibu"]), ("Apa yang dibawa Siti selain pita?", "sepeda", ["sapu", "roti"]), ("Pita siapa itu?", "siti", ["ibu", "budi"])]),
    ("Bekal dari Ibu", "susu", ["Ini Ibu.", "Ibu bawa roti.", "Ibu bawa susu.", "Ini susu Ibu."],
     [("Siapa yang membawa roti?", "ibu", ["siti", "budi"]), ("Apa minumannya?", "susu", ["roti", "padi"]), ("Apa makanannya?", "roti", ["batu", "sapu"])]),
    ("Di dekat padi", "padi", ["Ibu lihat padi.", "Itu batu.", "Budi bawa sapu."],
     [("Apa yang dilihat Ibu?", "padi", ["roti", "buku"]), ("Apa yang dibawa Budi?", "sapu", ["bola", "pita"]), ("Benda apa yang disebut setelah padi?", "batu", ["buku", "sepeda"])]),
    ("Kawan di kampung", "sapi", ["Itu sapi.", "Budi bawa bola.", "Siti bawa topi.", "Ibu bawa roti."],
     [("Hewan apa yang ada di cerita?", "sapi", ["ular", "ikan"]), ("Apa yang dibawa Siti?", "topi", ["batu", "roti"]), ("Apa yang dibawa Ibu?", "roti", ["bola", "topi"])]),
]
for i, (title, art, lines, questions) in enumerate(STORIES):
    reading = read(" ".join(lines), art)
    reading["lines"] = [line(t) for t in lines]
    reading["voice"] = voice("Dengarkan ceritanya bersama Giga.", "instruction")
    lesson(f"cerita-{i + 1}", title, "Memahami isi cerita melalui gambar.",
           reading, *(quiz(lines, question, answer, other, art) for question, answer, other in questions))

common = {
    "welcome": voice("Halo! Aku Giga. Yuk, bermain dengan bunyi!", "greeting", nickname="halo_giga"),
    "retry": voice("Ayo coba bersama.", "feedback"),
    "correct": voice("Betul! Kamu berhasil.", "feedback"),
    "finish": voice("Hore! Pelajaran selesai. Kamu mendapat stiker baru!", "feedback"),
    "break": voice("Saatnya rehat sebentar. Minum air atau regangkan badan, yuk.", "rest"),
}
song = [
    dict(start=1.2 + 4.8 * i, text=lyrics, voice=voice(lyrics, "call_and_response"))
    for i, lyrics in enumerate(["Ba, bi, bu!", "Giliranmu!", "Bu-ku, buku!", "Coba tirukan!",
                                "Sa, si, su!", "Giliranmu!", "Sa-pi, sapi!", "Coba tirukan!",
                                "Ayo baca bersama!", "Hebat, sampai jumpa!"])
]
voice("ba", "sample", nickname="sampel_ba")
voice("buku", "sample", nickname="sampel_buku")
voice("Ini buku.", "sample", nickname="sampel_ini_buku")
voice("Dari bunyi pertama sampai cerita pendek. Ayo belajar membaca bersama Giga!", "video", nickname="narasi_video")
categories = make_categories(voice, sound, listen, train)
extend_categories(categories, voice, sound)
CLIPS[sound("bi")]["synthesis_text"] = "Bi!"
common["opening"] = voice("Hai, aku Giga! Kita belajar satu bunyi dulu. Kalau belum bisa, kita coba lagi bersama.",
                          "greeting", nickname="giga_pembuka")
assemble = voice("Ketuk suku kata sesuai urutan bunyinya.", nickname="rangkai_ketuk")
apply_picture_vocab(categories, voice, sound)
for chapter in [*(lesson for world in WORLDS for lesson in world["lessons"]),
                *(category["lesson"] for category in categories["categories"])]:
    for step in chapter["steps"]:
        if step["kind"] == "train":
            step["voice"] = assemble
            step["stimulus"] = step["target_voice"]
            step["feedback"] = f"✓ {' + '.join(step['parts'])} = {step['target']}"
(ROOT / "data").mkdir(parents=True, exist_ok=True)
for filename, data in (
    ("curriculum.json", dict(schema=1, worlds=WORLDS, common=common, song=song)),
    ("categories.json", categories),
    ("voice_manifest.json", dict(
        schema=1, locale="id-ID",
        voice_profile={
            "engine": "Supertonic 3", "style": "F4", "machine_generated": True,
            "source": "https://huggingface.co/supertone-oss-archive/supertonic-3",
            "revision": "aafc6e32416a594460b32413efc49d7fe4ce6d46",
            "license": "BigScience Open RAIL-M",
        },
        clips=list(CLIPS.values()),
    )),
):
    (ROOT / "data" / filename).write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
print(f"{len(WORLDS)} dunia, {sum(len(w['lessons']) for w in WORLDS)} pelajaran, {len(CLIPS)} klip.")
