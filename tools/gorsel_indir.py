"""Seçilen enstrüman görsellerini indirir: assets/instruments/<id>.jpg (en uzun kenar 1024px)
ve lib/instrument_credits.dart (fotoğraf sahipleri ve lisansları) dosyasını yazar."""
import io, json, re, sys, urllib.request

UA = {"User-Agent": "KelimePetegi/1.0 (https://github.com/ektunerr0/kelime-carki)"}


def clean_artist(a):
    a = re.sub(r"No machine-readable author provided\.\s*(\S+)\s+assumed.*", r"\1", a)
    a = re.sub(r"^Original uploader was\s+", "", a)
    a = re.sub(r"\s+at\s+\S*wikipedia.*$", "", a)
    a = a.strip().rstrip(".")
    if len(a) > 50:
        a = a.split(",")[0]
    return a


def credits(data, path):
    lines = ["// tools/gorsel_indir.py tarafından üretildi.", "const Map<String, String> instrumentCredits = {"]
    for k, c in data.items():
        text = f"{clean_artist(c['artist'])} · {c['license']} · Wikimedia Commons"
        text = text.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$")
        lines.append(f"  '{k}': '{text}',")
    lines.append("};\n")
    open(path, "w", encoding="utf-8").write("\n".join(lines))


def download(data, outdir):
    from PIL import Image
    for k, c in data.items():
        url = c["thumb"].replace("/900px-", "/1280px-") if c["w"] > 1280 else c["thumb"]
        raw = urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120).read()
        im = Image.open(io.BytesIO(raw))
        if im.mode in ("RGBA", "LA", "P"):
            im = im.convert("RGBA")
            bg = Image.new("RGB", im.size, (255, 255, 255))
            bg.paste(im, mask=im.split()[-1])
            im = bg
        im = im.convert("RGB")
        im.thumbnail((1024, 1024), Image.LANCZOS)
        im.save(f"{outdir}/{k}.jpg", quality=86, optimize=True, progressive=True)
        print(k, im.size)


if __name__ == "__main__":
    data = json.load(open("tools/enstruman_gorselleri.json", encoding="utf-8"))
    if sys.argv[1] == "credits":
        credits(data, "lib/instrument_credits.dart")
    else:
        download(data, sys.argv[2])
