#!/usr/bin/env python3
"""Put the licence and notice files into a staged model release and list them in its checksums.

Usage: add-licence-files.py <release folder>
Copies app/docs/models/licences into the folder, checks that every manifest has the texts its
licence asks for and rewrites transcriber-mirror-checksums.json. It never uploads.
"""
import hashlib
import json
import pathlib
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parents[6]
SOURCE = ROOT / "app/docs/models/licences"
LIST = "transcriber-mirror-checksums.json"
# A model group and the texts a copy of its files has to carry.
NEEDED = {
    "parakeet": ("CC-BY-4.0", ["notice-parakeet.txt", "licence-cc-by-4.0.txt"]),
    "phonon": ("CC-BY-4.0", ["notice-phonon.txt", "licence-cc-by-4.0.txt"]),
    "openai-whisper": ("MIT", ["notice-openai-whisper.txt"]),
    "qwen35": ("Apache-2.0", ["notice-qwen35.txt", "licence-apache-2.0.txt"]),
}


def main() -> int:
    release = pathlib.Path(sys.argv[1])
    for text in sorted(SOURCE.glob("*.txt")):
        shutil.copyfile(text, release / text.name)
    faults = []
    manifests = sorted(release.glob("manifest-*.json"))
    for manifest in manifests:
        group = next((g for g in NEEDED if manifest.name.startswith(f"manifest-{g}")), None)
        licence = json.loads(manifest.read_text())["source"]["license"]
        if group is None or NEEDED[group][0] != licence:
            faults.append(f"{manifest.name}: no notice is known for licence {licence}")
            continue
        faults += [f"{manifest.name}: {name} is missing" for name in NEEDED[group][1] if not (release / name).is_file()]
    listed = json.loads((release / LIST).read_text())
    texts = {t.name for t in SOURCE.glob("*.txt")}
    rows = [a for a in listed["assets"] if a["name"] not in texts]
    for name in sorted(texts):
        data = (release / name).read_bytes()
        rows.append({"name": name, "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()})
    listed["assets"] = sorted(rows, key=lambda a: a["name"])
    (release / LIST).write_text(json.dumps(listed, indent=2) + "\n")
    print("\n".join(faults + [f"manifests={len(manifests)} texts={len(texts)} assets={len(rows)} faults={len(faults)}"]))
    return 1 if faults or not manifests else 0


if __name__ == "__main__":
    sys.exit(main())
