"""Wikimedia Commons'ta enstrüman görsellerini arar, aday küçük resimleri ve
inceleme sayfalarını (contact sheet) üretir. GitHub Actions'ta çalışır."""
import json, os, re, sys, urllib.parse, urllib.request, io, html

from PIL import Image, ImageDraw, ImageFont

UA = {"User-Agent": "KelimePetegi/1.0 (https://github.com/ektunerr0/kelime-carki)"}
API = "https://commons.wikimedia.org/w/api.php"
OK_LICENSES = re.compile(r"^(CC0|Public domain|PD|CC BY(-SA)? [0-9.]+|CC BY(-SA)?)", re.I)

QUERIES = {
    "baglama": ["baglama saz", "bağlama"],
    "ud": ["oud instrument", "oud"],
    "kanun": ["kanun instrument", "qanun"],
    "ney": ["ney flute", "ney instrument"],
    "darbuka": ["darbuka", "goblet drum"],
    "klasik_gitar": ["classical guitar", "acoustic guitar"],
    "keman": ["violin", "violin front"],
    "piyano": ["grand piano", "piano"],
    "davul": ["drum kit", "drum set"],
    "akordeon": ["accordion", "piano accordion"],
    "trompet": ["trumpet", "trumpet instrument"],
    "saksafon": ["saxophone", "alto saxophone"],
    "kemence": ["kemenche", "kemençe"],
    "zurna": ["zurna"],
    "ukulele": ["ukulele"],
    "elektro_gitar": ["electric guitar", "stratocaster"],
    "cello": ["cello", "violoncello"],
    "arp": ["concert harp", "pedal harp"],
    "flut": ["transverse flute", "western concert flute"],
    "kaval": ["kaval"],
}


def get(params):
    params = {**params, "format": "json", "formatversion": "2"}
    url = API + "?" + urllib.parse.urlencode(params)
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
        return json.load(r)


def search(q, quality_only):
    s = q + " filetype:bitmap"
    if quality_only:
        s += ' incategory:"Quality_images"'
    data = get({
        "action": "query", "generator": "search", "gsrsearch": s, "gsrnamespace": 6,
        "gsrlimit": 25, "prop": "imageinfo|categories", "cllimit": "max",
        "iiprop": "url|size|extmetadata", "iiurlwidth": 900,
    })
    return data.get("query", {}).get("pages", [])


def strip(s):
    return html.unescape(re.sub(r"<[^>]+>", "", s or "")).strip()


def main(out):
    os.makedirs(out, exist_ok=True)
    report = {}
    font = ImageFont.load_default()
    for key, queries in QUERIES.items():
        seen, cands = set(), []
        for q in queries:
            for quality in (True, False):
                try:
                    pages = search(q, quality)
                except Exception as e:
                    print("ERR", key, q, e)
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
                    if min(ii.get("width", 0), ii.get("height", 0)) < 900:
                        continue
                    cats = " ".join(c["title"] for c in p.get("categories", []))
                    score = (3 if "Featured pictures" in cats else 0) + (2 if "Quality images" in cats else 0) + (1 if "Valued images" in cats else 0)
                    cands.append({
                        "title": t, "thumb": ii.get("thumburl"), "url": ii["url"],
                        "w": ii["width"], "h": ii["height"], "license": lic,
                        "artist": strip(meta.get("Artist", {}).get("value"))[:120],
                        "page": ii.get("descriptionurl"), "score": score,
                    })
        cands.sort(key=lambda c: -c["score"])
        cands = cands[:12]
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
