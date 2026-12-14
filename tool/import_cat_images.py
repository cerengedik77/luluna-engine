"""Map Gemini JPGs in eş/ → 512px WebP under assets/curriculum/images/."""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "curriculum" / "images"
MAX_SIDE = 512

# preview index → target stem (matches catalog)
INDEX_TO_STEM = {
    0: "cat_cicek",
    1: "cat_balik",
    2: "cat_brokoli",
    3: "cat_muz",
    4: "cat_corba",
    5: "cat_ugur_bocegi",
    6: "cat_ekmek",
    7: "cat_anahtar",
    8: "cat_araba",
    9: "cat_dondurma",
    10: "cat_ayakkabi",
    11: "cat_cilek",
    12: "cat_karinca",
    13: "cat_havuc",
    14: "cat_portakal",
    15: "cat_yildizlar",
    16: "cat_kar",
    17: "cat_elma",
    18: "cat_tisort",
    19: "cat_kopek",
    20: "cat_kitap",
    21: "cat_mavi_balon",
    22: "cat_tas",
    23: "cat_gunes",
    24: "cat_kedi",
    25: "cat_top",
    26: "cat_mavi_araba",
    27: "cat_kus",
    28: "cat_ay",
    29: "cat_telefon",
    30: "cat_kutu",
    31: "cat_okul",
    32: "cat_ordek",
    33: "cat_agac",
    34: "cat_bardak",
    35: "cat_fil",
    36: "cat_otobus",
}


def find_es_dir() -> Path:
    skip = {
        ".git",
        ".dart_tool",
        "build",
        "android",
        "ios",
        "lib",
        "test",
        "assets",
        "docs",
        "config",
        "supabase",
        "website",
        "scripts",
        "tool",
        ".idea",
    }
    for p in ROOT.iterdir():
        if not p.is_dir() or p.name in skip:
            continue
        imgs = list(p.glob("*.jpg")) + list(p.glob("*.png"))
        if len(imgs) >= 30:
            return p
    raise SystemExit("eş klasörü bulunamadı")


def to_webp(src: Path, dest: Path) -> None:
    im = Image.open(src)
    if im.mode not in ("RGB", "RGBA"):
        im = im.convert("RGBA")
    if im.mode == "RGBA":
        extrema = im.getchannel("A").getextrema()
        if extrema == (255, 255):
            im = im.convert("RGB")
    else:
        im = im.convert("RGB")
    w, h = im.size
    if max(w, h) > MAX_SIDE:
        scale = MAX_SIDE / max(w, h)
        im = im.resize((int(w * scale), int(h * scale)), Image.Resampling.LANCZOS)
    dest.parent.mkdir(parents=True, exist_ok=True)
    im.save(dest, format="WEBP", quality=80, method=6)


def main() -> None:
    src_dir = find_es_dir()
    files = sorted(src_dir.glob("*.jpg")) + sorted(src_dir.glob("*.png"))
    if len(files) != 37:
        print(f"UYARI: beklenen 37, bulunan {len(files)}")
    total_in = 0
    total_out = 0
    for i, f in enumerate(files):
        stem = INDEX_TO_STEM.get(i)
        if stem is None:
            print("SKIP index", i, f.name)
            continue
        dest = OUT / f"{stem}.webp"
        total_in += f.stat().st_size
        to_webp(f, dest)
        total_out += dest.stat().st_size
        print(f"{i:02d} {f.name[:28]} -> {dest.name} ({dest.stat().st_size // 1024}KB)")
    print(
        f"done in={total_in / 1e6:.1f}MB out={total_out / 1e6:.2f}MB "
        f"files={len(INDEX_TO_STEM)}"
    )


if __name__ == "__main__":
    main()
