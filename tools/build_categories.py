"""Author the twelve practice categories and their narration references."""

from itertools import combinations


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


QUESTION_COUNT = 50
LETTER_NAMES = dict(zip("abcdefghijklmnopqrstuvwxyz", (
    "a", "bé", "cé", "dé", "é", "ef", "gé", "ha", "i", "jé", "ka", "el", "em", "en",
    "o", "pé", "ki", "er", "es", "té", "u", "vé", "wé", "eks", "yé", "zét",
)))
END_WORDS = """tas ikan kapal ayam apel telur gelas jeruk bantal pagar sisir besar tipis tebal
    mulut rumput lalat semut pasir mawar langit awan hujan pensil sendok mangkuk piring botol
    pisang nanas wortel bebek katak gajah badak tukang kosong dingin kertas bubur dapur sumur lilin
    lipan tikar belut cacing kasur kebun bawang kucing seruling gunung kapur""".split()
TWO_SYLLABLES = """bo-la bu-ku sa-pi to-pi pa-di ro-ti su-su ku-da i-kan u-lar a-pel
    me-ja sa-pu ba-tu pi-ta bu-nga si-nga pe-nyu da-un be-bek ma-ta bu-lan hu-jan
    bi-bi gu-la du-ku ja-mur ka-pal pa-gar pa-sir ku-cing ti-kus""".split()
THREE_SYLLABLES = """se-pe-da ke-la-pa le-ma-ri ke-lin-ci pe-pa-ya je-ra-pah bi-na-tang
    ba-ha-sa ce-ri-ta ben-de-ra men-te-ga bi-o-la pe-la-ngi te-la-ga ke-mu-di se-pa-tu se-ko-lah
    se-li-mut ce-la-na ke-re-ta me-la-ti ke-la-war ke-na-ri ke-tu-pat ka-li-mat pe-da-ti pe-li-ta
    ke-ri-pik se-la-da jen-de-la gu-ri-ta""".split()
DIGRAPH_WORDS = """bunga singa burung pisang piring gunung tangan mangga tongkat
    udang cacing langit gelang payung nyamuk penyu nyanyi kunyit minyak nyala banyak
    bunyi tanya senyap senyum nyonya anyam nyaring penyanyi""".split()


def extend_categories(catalog, voice, sound):
    """Keep published step indices, then append distinct scored exercises."""
    retry = "catalog_retry"

    def option(text, *, label=None, art=None):
        return {"id": text, "label": text if label is None else label, **({"art": art} if art else {})}

    def question(kind, prompt, spoken, word, answer, choices, stimulus=None, **extras):
        return {
            "kind": kind, "prompt": prompt, "voice": voice(spoken), "target": word,
            "target_voice": stimulus or sound(word), "options": choices, "answer": answer,
            "hint": "Yuk, dengarkan sekali lagi.", "hint_voice": retry,
            **({"stimulus": stimulus} if stimulus else {}), **extras,
        }

    def listening_targets(targets, alphabet=False, upper=False):
        # Work through all targets before varying their answer sets.
        shown = "Sentuh huruf yang Giga sebut." if alphabet else "Sentuh suku kata yang Giga sebut."
        spoken = "Dengarkan, lalu pilih hurufnya." if alphabet else "Dengarkan, lalu pilih suku katanya."
        pools = [[v for v in targets if v != t] for t in targets]
        for count in (2, 3, 1):
            variants = [list(combinations(p, count)) if len(p) < 7 else
                        [tuple((p + p)[i:i + count]) for i in range(len(p))] for p in pools]
            for offset in range(len(variants[0])):
                for index, target in enumerate(targets):
                    decoys = variants[index][offset]
                    choices = [option(t, label=f"{t.upper()} {t}" if upper else t) for t in (target, *decoys)]
                    cue = voice(f"{LETTER_NAMES[target]}.", "letter_name") if alphabet and target not in "aiueo" else sound(target)
                    if not alphabet:
                        choices = [dict(choice, voice=sound(choice["id"])) for choice in choices]
                    yield question("listen", shown, spoken, target, target, choices, cue, speak_choice=not alphabet)

    def final_consonants():
        endings = "s n l m r k t h g".split()
        for index, word in enumerate(END_WORDS):
            # Here the answer is the last written letter, even in words ending in ng.
            target = word[-1]
            pool = [c for c in endings if c != target]
            distractors = [pool[(index + i) % len(pool)] for i in (0, 1)]
            yield question("listen", f"Huruf terakhir pada {word}?", "Dengarkan kata ini. Pilih huruf terakhirnya.",
                           word, target, [option(t) for t in [target, *distractors]], sound(word))

    def build_words(words):
        split_words = [word.split("-") for word in words]
        for mode in ("train", "missing"):
            for index, parts in enumerate(split_words):
                word = "".join(parts)
                pool = dict.fromkeys(unit for step in split_words[index + 1:] + split_words[:index] for unit in step)
                distractors = [unit for unit in pool if unit not in parts][:2]
                if mode == "train":
                    opts = list(dict.fromkeys([*parts, *distractors[:1]]))
                    yield question(mode, f"Rangkai kata {word}.", "Ketuk gerbong, lalu tempatnya. Susun kata ini.", word,
                                   parts[0], [dict(option(t), voice=sound(t)) for t in opts], sound(word),
                                   parts=parts, part_voices=[sound(t) for t in parts])
                else:
                    blank = index % len(parts)
                    answer = parts[blank]
                    display = "".join("___" if i == blank else part for i, part in enumerate(parts))
                    yield question(mode, f"Lengkapi {display}", "Suku kata mana yang hilang? Dengarkan kata ini.",
                                   word, answer, [option(t) for t in [answer, *distractors]], sound(word))

    def digraphs():
        for word in DIGRAPH_WORDS:
            group = "ng" if "ng" in word else "ny"
            yield question("listen", f"Mana kelompok huruf pada {word}?", "Cari dua huruf yang dibaca bersama pada kata ini.",
                           word, group, [option(t) for t in [group, "ny" if group == "ng" else "ng", "nk"]], sound(word))
        for offset in (1, 2):
            for word in DIGRAPH_WORDS:
                group = "ng" if "ng" in word else "ny"
                same = [w for w in DIGRAPH_WORDS if w != word and group in w]
                other = [w for w in DIGRAPH_WORDS if group not in w]
                choices = [word, same[offset], other[offset]]
                yield question("listen", "Sentuh kata yang Giga sebut.", "Dengarkan kata ini. Cari tulisannya.",
                               word, word, [option(t) for t in choices], sound(word))

    def picture_questions(art, is_color):
        tokens = {key.removeprefix("warna_"): key for key in art}
        noun = "warna" if is_color else "gambar"
        for count in (2, 1, 3):
            for reverse in (False, True):
                decoys = {word: list(combinations([other for other in tokens if other != word], count)) for word in tokens}
                for index in range(len(next(iter(decoys.values())))):
                    for word, pairs in decoys.items():
                        terms = [word, *pairs[index]]
                        if reverse:
                            yield question("match", "Pilih kata yang cocok.", f"Lihat {noun} ini. Pilih kata yang cocok.",
                                           word, word, [option(t) for t in terms], art=tokens[word])
                        else:
                            yield question("listen", f"Sentuh {noun} yang Giga sebut.", f"Dengarkan. Sentuh {noun} yang sesuai.",
                                           word, word, [option(t, art=tokens[t]) for t in terms],
                                           sound(word), hide_option_labels=True)

    def signature(step):
        return (step["kind"], step["target"], step["answer"], tuple(sorted(o["id"] for o in step["options"])))

    syllables = [c + v for v in "aiueo" for c in "bdgjklmnprst"]
    batches = {
        "huruf": listening_targets(list(LETTER_NAMES), alphabet=True, upper=True),
        "vokal": listening_targets(list("aiueo"), alphabet=True),
        "konsonan": listening_targets([t for t in LETTER_NAMES if t not in "aiueo"], alphabet=True),
        "akhir": final_consonants(), "suku1": listening_targets(syllables),
        "suku2": build_words(TWO_SYLLABLES), "suku3": build_words(THREE_SYLLABLES), "ngny": digraphs(),
    }
    for category in catalog["categories"]:
        lesson = category["lesson"]
        steps = lesson["steps"]
        scored = {signature(step) for step in steps if step["kind"] != "guided"}
        identifier = category["id"]
        batch = batches.get(identifier)
        if batch is None:
            batch = picture_questions(category["art"], identifier == "warna")
        for step in batch:
            key = signature(step)
            if key not in scored:
                steps.append(step)
                scored.add(key)
            if len(scored) == QUESTION_COUNT:
                break
        assert len(scored) == QUESTION_COUNT, category["id"]
        number = 0
        for step in steps:
            if identifier in {"suku2", "suku3"}:
                step["art"] = step["target"]
            if step["kind"] != "guided":
                number += 1
                step["question_number"] = number
        assert number == QUESTION_COUNT, category["id"]
        lesson["question_count"] = number
