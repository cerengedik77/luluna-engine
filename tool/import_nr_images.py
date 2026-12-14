"""Import new number-recognition JPGs → 512x320 WebP + wire questions.json."""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "curriculum" / "images"
QUESTIONS = ROOT / "assets" / "curriculum" / "questions.json"
TARGET = (512, 320)


def find_dir(*needles: str) -> Path:
    for d in ROOT.iterdir():
        if not d.is_dir():
            continue
        name = d.name.lower()
        if all(n.lower() in name for n in needles):
            return d
    raise SystemExit(f"Klasör bulunamadı: {needles}")


def to_webp(src: Path, dest: Path) -> None:
    im = Image.open(src).convert("RGB")
    tw, th = TARGET
    w, h = im.size
    scale = max(tw / w, th / h)
    nw, nh = int(w * scale), int(h * scale)
    im = im.resize((nw, nh), Image.Resampling.LANCZOS)
    left = (nw - tw) // 2
    top = (nh - th) // 2
    im = im.crop((left, top, left + tw, top + th))
    dest.parent.mkdir(parents=True, exist_ok=True)
    im.save(dest, format="WEBP", quality=80, method=6)


def main() -> None:
    easy_dir = find_dir("easy")
    hard_dir = find_dir("hard")
    easy_files = sorted(
        list(easy_dir.glob("*.jpg"))
        + list(easy_dir.glob("*.jpeg"))
        + list(easy_dir.glob("*.png"))
    )
    hard_files = sorted(
        list(hard_dir.glob("*.jpg"))
        + list(hard_dir.glob("*.jpeg"))
        + list(hard_dir.glob("*.png"))
    )
    if len(easy_files) != 5:
        raise SystemExit(f"easy beklenen 5, bulunan {len(easy_files)}")
    if len(hard_files) != 2:
        raise SystemExit(f"hard beklenen 2, bulunan {len(hard_files)}")

    # Preview index mapping (sorted by filename):
    # 00 flowers7, 01 cars8, 02 watermelon10, 03 stars6, 04 birds9
    easy_map = {
        0: "math_number_recognition_easy_07",
        1: "math_number_recognition_easy_08",
        2: "math_number_recognition_easy_10",
        3: "math_number_recognition_easy_06",
        4: "math_number_recognition_easy_09",
    }
    # hard: 00 birds9 layout5+4, 01 watermelon10 layout3-4-3
    hard_map = {
        0: "math_number_recognition_hard_04",
        1: "math_number_recognition_hard_05",
    }

    wired: list[str] = []
    for i, src in enumerate(easy_files):
        stem = easy_map[i]
        dest = OUT / f"{stem}.webp"
        to_webp(src, dest)
        wired.append(stem)
        print(f"{src.name[:28]} -> {dest.name} ({dest.stat().st_size // 1024}KB)")

    for i, src in enumerate(hard_files):
        stem = hard_map[i]
        dest = OUT / f"{stem}.webp"
        to_webp(src, dest)
        wired.append(stem)
        print(f"{src.name[:28]} -> {dest.name} ({dest.stat().st_size // 1024}KB)")

    data = json.loads(QUESTIONS.read_text(encoding="utf-8"))
    by_id = {q["id"]: q for q in data}
    for stem in wired:
        q = by_id[stem]
        rel = f"assets/curriculum/images/{stem}.webp"
        q["imageUrl"] = rel
        q["solutionImageUrl"] = rel
        q["needsImage"] = True
        q["status"] = "ready"
        print("wired", stem, "status=ready")
    QUESTIONS.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print("done", len(wired), "images")


if __name__ == "__main__":
    main()
