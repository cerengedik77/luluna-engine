from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "build" / "nr_import_preview"
OUT.mkdir(parents=True, exist_ok=True)

skip = {
    "assets",
    "lib",
    "build",
    "test",
    "android",
    "ios",
    "web",
    "windows",
    "macos",
    "linux",
    ".git",
    ".dart_tool",
    "docs",
    "supabase",
    "config",
    "tool",
    "scripts",
    "website",
}

for d in sorted(ROOT.iterdir()):
    if not d.is_dir() or d.name in skip:
        continue
    imgs = sorted(
        list(d.glob("*.jpg")) + list(d.glob("*.jpeg")) + list(d.glob("*.png"))
    )
    if not (1 <= len(imgs) <= 10):
        continue
    safe = "".join(c if c.isalnum() or c in "-_" else "_" for c in d.name)[:40]
    print("FOLDER", d.name)
    for i, f in enumerate(imgs):
        im = Image.open(f).convert("RGB")
        prev = im.copy()
        prev.thumbnail((640, 400))
        dest = OUT / f"{safe}_{i:02d}.jpg"
        prev.save(dest, quality=85)
        print(f"  {i:02d} {f.name} {im.size} -> {dest.name}")
