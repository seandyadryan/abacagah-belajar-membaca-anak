"""Author the twelve practice categories and their narration references."""


def make_categories(voice, sound, listen, train):
    welcome = voice("Halo! Mau belajar apa hari ini?", "greeting", nickname="catalog_welcome")
    retry = voice("Yuk, dengarkan sekali lagi.", "feedback", nickname="catalog_retry")
    finished = voice("Bagus! Latihan ini sudah selesai.", "feedback", nickname="catalog_finished")

    def choose(prompt, spoken, target, choices, target_voice, feedback="", pictures=False):
        return {
            "kind": "listen", "prompt": prompt, "voice": voice(spoken), "target": target,
            "target_voice": target_voice, "options": choices, "answer": target,
            "hint": "Yuk, dengarkan sekali lagi.", "hint_voice": retry,
            "hide_option_labels": pictures,
            **({"feedback_voice": voice(feedback, "feedback")} if feedback else {}),
        }

    names = {"a": "a", "b": "bé", "c": "cé", "d": "dé", "m": "em", "s": "es", "k": "ka"}

    def letters(alphabet, paired=False):
        result = []
        for target in alphabet:
            options = []
            for t in [target, *[v for v in alphabet if v != target][:3]]:
                options.append({"id": t, "label": f"{t.upper()} {t}" if paired else t})
            name = names[target]
            result.append(choose("Sentuh huruf yang Giga sebut.", f"Yuk, cari huruf {name}.",
                                 target, options, voice(f"{name}.", "letter_name")))
        return result

    def guided(prompt, spoken, target, pieces, cues, highlights=None, joined=False, art="", gap=.45):
        return {
            "kind": "guided", "prompt": prompt, "voice": voice(spoken), "target": target,
            "target_voice": sound(target), "options": [], "answer": "", "hint": "Dengarkan lagi.",
            "hint_voice": retry, "segments": pieces, "sequence": cues,
            "highlights": highlights if highlights is not None else list(range(len(cues))),
            "joined": joined, "art": art, "gap": gap,
            "feedback_voice": voice("Bagus, kamu sudah mencoba.", "feedback"),
        }

    def final_letters(word):
        return guided(
            f"Perhatikan huruf terakhir pada {word}.",
            f"Dengarkan. {word.capitalize()}. Lihat huruf terakhirnya.", word,
            [word[:-1], word[-1]], [sound(word)], [1], joined=True, art=word, gap=0,
        )

    def digraph(word, group):
        start = word.index(group)
        pieces = [p for p in (word[:start], group, word[start + len(group):]) if p]
        return guided(
            f"Lihat {group} pada kata {word}.",
            f"Dengarkan. {word.capitalize()}. Dua huruf yang menyala dibaca bersama.", word,
            pieces, [sound(word)], [pieces.index(group)], joined=True, art=word, gap=0,
        )

    def spaced_word(word, parts):
        units = [voice(f"{p.capitalize()}.", "syllable_or_word") for p in parts]
        whole = voice(f"{word.capitalize()}!", "syllable_or_word")
        return guided(f"Dengar bagian-bagian kata {word}.", "Dengarkan, lalu tirukan saat ada jeda.",
                      word, [*parts, word], [*units, whole], art=word, gap=.50)

    def pictures(words, is_color=False):
        noun = "warna" if is_color else "gambar"
        prefix = "warna_" if is_color else ""
        return [
            choose(f"Sentuh {noun} yang Giga sebut.", f"Yuk, cari {noun} {word}.", word,
                   [{"id": t, "label": t, "art": prefix+t} for t in
                    (word, words[(i+1)%len(words)], words[(i+2)%len(words)])],
                   sound(word), f"Iya, itu {word}!", pictures=True)
            for i, word in enumerate(words)
        ]

    entries = []

    def card(identifier, title, label, frame, face, ribbon, steps, tokens=(), art=(), world=0):
        entries.append({
            "id": identifier, "title": title, "label": label, "frame": frame, "face": face,
            "ribbon": ribbon, "tokens": tokens, "art": art, "world": world,
            "voice": voice(f"{title}.", "category_name", nickname=f"catalog_{identifier}"),
            "lesson": {"id": f"praktik-{identifier}", "title": title, "steps": steps},
        })

    card("huruf", "Huruf", "Huruf", "#ffc180", "#fff0da", "#a54a20",
         letters("abcd", True), ["A a", "B b", "C c", "D d"])
    card("vokal", "Huruf Vokal", "Huruf\nVokal", "#d9e785", "#f4facd", "#526e21",
         [listen(t, [v for v in "aiueo" if v != t][:2],
                 "Ini huruf a. Yuk, cari a." if t == "a" else f"Dengar bunyinya. Sentuh {t}.")
          for t in "aiueo"], list("aiueo"))
    card("konsonan", "Huruf Konsonan", "Huruf\nKonsonan", "#91d1f0", "#e2f5fc", "#207399",
         letters("bdmsk") + [listen("ba", ["da", "ma"], "Sekarang dengar suku kata utuh. Ba. Sentuh ba."),
                            listen("du", ["bu", "su"], "Dengar suku katanya. Du. Sentuh du.")],
         list("bdmsk"), world=1)
    card("akhir", "Akhir Konsonan", "Akhir\nKonsonan", "#f7a9c6", "#ffe5ef", "#963f68",
         [final_letters(t) for t in ["tas","ikan","kapal"]], ["tas","ikan","kapal"], world=2)
    card("suku1", "1 Suku Kata", "1 Suku\nKata", "#87d8c7", "#ddf8ee", "#1d7466",
         [guided("Ketuk ba, bi, atau bu.", "Ketuk setiap suku kata dan dengarkan.", "ba",
                 ["ba","bi","bu"], [sound(t) for t in ["ba","bi","bu"]]),
          guided("Ketuk da atau du.", "Ayo dengarkan da dan du.", "da", ["da","du"],
                 [sound(t) for t in ["da","du"]]),
          listen("bu", ["bi", "du"]), listen("du", ["bu","da"])],
         ["ba", "bi", "bu", "da", "du"], world=1)
    card("suku2", "2 Suku Kata", "2 Suku\nKata", "#c5acec", "#f0e7ff", "#6c4b9d",
         [spaced_word("bola", ["bo","la"]), train("bola", ["bo","la"], "bu"),
          train("buku", ["bu","ku"], "ba"), train("sapi", ["sa","pi"], "su")],
         ["bo-la","bu-ku","sa-pi"], world=2)
    card("suku3", "3 Suku Kata", "3 Suku\nKata", "#ffae9c", "#ffe8df", "#a84835",
         [spaced_word(w, p) for w,p in [
             ("sepeda", ["se","pe","da"]), ("kelapa", ["ke","la","pa"]), ("lemari", ["le","ma","ri"])]],
         ["se-pe-da", "ke-la-pa", "le-ma-ri"], world=2)
    card("ngny", "NG dan NY", "NG dan\nNY", "#ffe084", "#fff3ce", "#8f6013",
         [digraph(w, g) for w,g in [("bunga","ng"),("singa","ng"),("nyamuk","ny"),("penyu","ny")]],
         ["bu-nga", "si-nga", "nya-muk", "pe-nyu"], world=2)
    for identifier, title, frame, face, ribbon, objects in [
        ("hewan", "Hewan", "#ffc08b", "#fff0dd", "#9a4d21", ["gajah","sapi","ayam","penyu"]),
        ("sayur", "Sayur", "#c2b3ef", "#f1eaff", "#634d9d", ["wortel","bayam","terong","sawi"]),
        ("buah", "Buah", "#8ccbf5", "#e2f3ff", "#256da2", ["pisang","apel","jeruk","nanas"]),
        ("warna", "Warna", "#ffdb7a", "#fff2c6", "#8e6018", ["merah","biru","kuning","hijau","ungu"]),
    ]:
        is_color = identifier == "warna"
        art = [f"warna_{word}" for word in objects] if is_color else objects
        card(identifier, title, title, frame, face, ribbon, pictures(objects, is_color), art=art, world=2)
    return {"welcome": welcome, "finished": finished, "categories": entries}
