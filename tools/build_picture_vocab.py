"""Picture rounds with one question for each distinct Indonesian name."""

import re

WORDS = {
    "hewan": (
        "gajah|sapi|ayam|penyu|kucing|anjing|kambing|domba|kuda|kerbau|bebek|angsa|"
        "kelinci|tikus|tupai|monyet|orang utan|gorila|harimau|singa|macan tutul|serigala|"
        "rubah|beruang|panda|koala|rusa|zebra|jerapah|badak|kuda nil|unta|kanguru|landak|"
        "kelelawar|burung hantu|elang|merak|penguin|burung unta|burung beo|katak|buaya|"
        "ular|bunglon|siput|kupu-kupu|lebah|gurita|kepiting"
    ),
    "sayur": (
        "wortel|bayam|terong|sawi|brokoli|kembang kol|kubis|selada|buncis|kacang panjang|"
        "kapri|edamame|pare|oyong|labu siam|labu kuning|mentimun|tomat|paprika|cabai|"
        "okra|jagung|kentang|ubi jalar|singkong|talas|lobak|bit|bengkuang|rebung|taoge|seledri|"
        "daun bawang|bawang merah|bawang putih|bawang bombai|kangkung|pakcoy|kailan|"
        "daun singkong|daun pepaya|daun kelor|daun katuk|bunga turi|jantung pisang|"
        "jamur tiram|jamur kuping|jamur merang|petai|jengkol"
    ),
    "buah": (
        "pisang|apel|jeruk|nanas|mangga|semangka|pepaya|melon|stroberi|anggur|alpukat|"
        "kelapa|jambu biji|jambu air|rambutan|durian|manggis|salak|duku|sawo|sirsak|"
        "nangka|cempedak|sukun|kedondong|belimbing|buah naga|markisa|leci|lengkeng|pir|"
        "persik|plum|ceri|kiwi|lemon|jeruk nipis|matoa|delima|menteng|gandaria|blewah|"
        "mengkudu|terong belanda|asam jawa|buah tin|ciplukan|raspberi|bluberi|kurma"
    ),
}

EXISTING_ART = {"kelelawar": "kelawar"}


def art_key(word):
    return EXISTING_ART.get(word, re.sub(r"[ -]+", "_", word))


def apply_picture_vocab(catalog, voice, sound):
    for category in catalog["categories"]:
        if category["id"] not in WORDS:
            continue
        lesson = category["lesson"]
        names = WORDS[category["id"]].split("|")
        assert len(names) == len(set(names)) == lesson["question_count"]
        # Retain the original opening and its four saved positions.
        opening = lesson["steps"][:len(category["art"])]
        assert [step["target"] for step in opening] == names[:len(opening)]
        steps = []
        for index, name in enumerate(names):
            image_to_word = index % 2 == 1
            choices = (name, names[(index + 13) % len(names)], names[(index + 29) % len(names)])
            if index < len(opening):
                steps.append(dict(opening[index], options=[
                    {"id": word, "label": word, "art": art_key(word)} for word in choices
                ]))
                continue
            cue = sound(name)
            step = {
                "kind": "match" if image_to_word else "listen",
                "prompt": "Pilih nama yang cocok." if image_to_word else "Sentuh gambar yang Giga sebut.",
                "voice": voice("Lihat gambar ini. Pilih kata yang cocok." if image_to_word
                               else "Dengarkan. Sentuh gambar yang sesuai."),
                "target": name,
                "target_voice": cue,
                "options": [{"id": t, "label": t, **({} if image_to_word else {"art": art_key(t)})}
                            for t in choices],
                "answer": name,
                "hint": "Lihat lagi gambarnya, lalu coba lagi." if image_to_word else "Yuk, dengarkan sekali lagi.",
                "hint_voice": (voice("Lihat lagi gambarnya, lalu coba lagi.", "hint") if image_to_word
                               else "catalog_retry"),
                "feedback": f"✓ Itu {name}.",
                "question_number": index + 1,
            }
            if image_to_word:
                step["art"] = art_key(name)
            else:
                step["stimulus"] = cue
                step["hide_option_labels"] = True
            steps.append(step)
        lesson["steps"] = steps
