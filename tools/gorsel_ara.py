"""Wikimedia Commons'ta enstrüman görsellerini arar, aday küçük resimleri ve
inceleme sayfalarını (contact sheet) üretir. GitHub Actions'ta çalışır."""
import json, os, re, sys, urllib.parse, urllib.request, io, html

from PIL import Image, ImageDraw, ImageFont

UA = {"User-Agent": "KelimePetegi/1.0 (https://github.com/ektunerr0/kelime-carki)"}
API = "https://commons.wikimedia.org/w/api.php"
OK_LICENSES = re.compile(r"^(CC0|Public domain|PD|CC BY(-SA)? [0-9.]+|CC BY(-SA)?)", re.I)

# anahtar: (kategoriler, arama kelimeleri, ilgili-kelime deseni)
QUERIES = {
    "baglama": (["Bağlama", "Saz (instrument)", "Bağlamas"], ["baglama saz", "bağlama"], r"ba[gğ]lama|saz"),
    "ud": (["Ouds", "Oud"], ["oud instrument"], r"\boud|\bud\b|ud_"),
    "kanun": (["Qanun", "Kanun (instrument)", "Qanuns"], ["kanun instrument", "qanun"], r"qanun|kanun"),
    "ney": (["Ney", "Neys"], ["ney flute"], r"\bney"),
    "darbuka": (["Darbukas", "Darbuka", "Goblet drums"], ["darbuka"], r"darbu|doumbek|goblet"),
    "klasik_gitar": (["Classical guitars"], ["classical guitar"], r"classical.guitar|guitar"),
    "keman": (["Violins"], ["violin"], r"violin"),
    "piyano": (["Grand pianos"], ["grand piano"], r"piano"),
    "akordeon": (["Piano accordions", "Accordions"], ["accordion"], r"accordion|akordeon"),
    "kemence": (["Kemenche", "Kemençe", "Classical kemenche"], ["kemenche", "kemençe"], r"kemen"),
    "zurna": (["Zurna", "Zurnas"], ["zurna"], r"zurna"),
    "trompet": (["Trumpets", "B♭ trumpets"], ["trumpet"], r"trumpet"),
    "saksafon": (["Saxophones", "Alto saxophones"], ["saxophone"], r"saxophone|sax"),
    "ukulele": (["Ukuleles"], ["ukulele"], r"ukulele"),
    "elektro_gitar": (["Electric guitars", "Fender Stratocaster"], ["electric guitar"], r"guitar|strat"),
    "cello": (["Cellos"], ["cello"], r"cello"),
    "arp": (["Pedal harps", "Concert harps", "Harps"], ["concert harp"], r"harp"),
    "flut": (["Western concert flutes", "Flutes (instrument)"], ["transverse flute"], r"flute"),
    "kaval": (["Kaval", "Kavals"], ["kaval"], r"kaval"),
    "davul": (["Drum kits", "Drum sets", "Ludwig drum kits", "Turkish davul", "Davul"], ["drum kit", "drumset", "drum set", "davul drum"], r"drum|davul"),
    "kemence2": (["Kemençe of the Black Sea", "Pontic lyra", "Kemenche (Black Sea)", "Classical kemençe"], ["pontic lyra", "karadeniz kemençesi", "kemence lyra"], r"kemen|lyra|lyre"),
    "elektro_gitar2": (["Fender Stratocaster", "Gibson Les Paul", "Electric guitars by color"], ["electric guitar studio", "electric guitar isolated"], r"guitar|strat|les.paul"),
}
ONLY = os.environ.get("ONLY")
if ONLY:
    QUERIES = {k: v for k, v in QUERIES.items() if k in ONLY.split(",")}


def get(params):
    params = {**params, "format": "json", "formatversion": "2"}
    url = API + "?" + urllib.parse.urlencode(params)
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
        return json.load(r)


COMMON = {"prop": "imageinfo|categories", "cllimit": "max", "iiprop": "url|size|extmetadata", "iiurlwidth": 900}


def search(q):
    data = get({"action": "query", "generator": "search", "gsrsearch": q + " filetype:bitmap",
                "gsrnamespace": 6, "gsrlimit": 40, **COMMON})
    return data.get("query", {}).get("pages", [])


def category(cat):
    data = get({"action": "query", "generator": "categorymembers", "gcmtitle": "Category:" + cat,
                "gcmtype": "file", "gcmlimit": 60, **COMMON})
    return data.get("query", {}).get("pages", [])


def strip(s):
    return html.unescape(re.sub(r"<[^>]+>", "", s or "")).strip()


def main(out):
    os.makedirs(out, exist_ok=True)
    report = {}
    font = ImageFont.load_default()
    for key, (cats, queries, pattern) in QUERIES.items():
        seen, cands = set(), []
        rx = re.compile(pattern, re.I)
        sources = [("cat", c) for c in cats] + [("q", q) for q in queries]
        for kind, val in sources:
            try:
                pages = category(val) if kind == "cat" else search(val)
            except Exception as e:
                print("ERR", key, val, e)
                continue
            for p in pages:
                t = p["title"]
                if t in seen or "imageinfo" not in p:
                    continue
                seen.add(t)
                ii = p["imageinfo"][0]
                meta = ii.get("extmetadata", {})
                lic = strip(meta.get("LicenseShortName", {}).get("value"))
                if not OK_LICENSES.match(lic):
                    continue
                if min(ii.get("width", 0), ii.get("height", 0)) < 800:
                    continue
                cats_txt = " ".join(c["title"] for c in p.get("categories", []))
                if kind == "q" and not rx.search(t + " " + cats_txt):
                    continue
                score = (3 if "Featured pictures" in cats_txt else 0) + (2 if "Quality images" in cats_txt else 0) \
                    + (1 if "Valued images" in cats_txt else 0) + (1 if kind == "cat" else 0) \
                    + (1 if re.search("white background|isolated|studio", t + cats_txt, re.I) else 0)
                cands.append({
                    "title": t, "thumb": ii.get("thumburl"), "url": ii["url"],
                    "w": ii["width"], "h": ii["height"], "license": lic,
                    "artist": strip(meta.get("Artist", {}).get("value"))[:120],
                    "page": ii.get("descriptionurl"), "score": score,
                })
        cands.sort(key=lambda c: -c["score"])
        cands = cands[:16]
        report[key] = cands
        # contact sheet
        tiles = []
        for i, c in enumerate(cands):
            try:
                req = urllib.request.Request(c["thumb"], headers=UA)
                im = Image.open(io.BytesIO(urllib.request.urlopen(req, timeout=60).read())).convert("RGB")
                im.thumbnail((300, 300))
                tile = Image.new("RGB", (310, 330), "white")
                tile.paste(im, ((310 - im.width) // 2, 5))
                ImageDraw.Draw(tile).text((5, 310), f"{i} s{c['score']} {c['license'][:18]}", fill="black", font=font)
                tiles.append(tile)
            except Exception as e:
                print("thumb err", key, e)
        if tiles:
            cols = 4
            rows = (len(tiles) + cols - 1) // cols
            sheet = Image.new("RGB", (cols * 310, rows * 330), "gray")
            for i, t in enumerate(tiles):
                sheet.paste(t, ((i % cols) * 310, (i // cols) * 330))
            sheet.save(f"{out}/{key}.jpg", quality=80)
        print(key, len(cands))
    json.dump(report, open(f"{out}/adaylar.json", "w"), ensure_ascii=False, indent=1)


main(sys.argv[1])
