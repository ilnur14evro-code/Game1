"""Generate Game1's original mono impact sounds and update the asset registry."""
import hashlib
import json
import math
from pathlib import Path
import random
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
RATE = 22050
# duration, noise weight, low-pass response, damped resonances in Hz
PROFILES = {
    "stone": (.19, .82, .78, (430, 890, 1770)),
    "boards": (.23, .42, .48, (186, 378, 512)),
    "glass": (.36, .34, .94, (2430, 3185, 4550, 5810)),
    "zinc": (.41, .21, .89, (835, 1830, 2640, 3600)),
    "soil": (.17, .95, .19, (95, 155)),
}


def synthesize(profile):
    duration, noise, response, tones = profile
    rng = random.Random(1271)
    samples = []
    grain = 0
    for i in range(round(duration * RATE)):
        t = i / RATE
        grain += (rng.uniform(-1, 1) - grain) * response
        strike = math.exp(-t * 54) + .36 * math.exp(-abs(t - .026) * 145)
        ringing = sum(math.sin(math.tau * f * t) for f in tones) / len(tones)
        tone = ringing * math.exp(-6 * t / duration)
        samples.append((noise * grain * strike + (1 - noise) * tone) * min(1, i / 5))
    gain = 24000 / max(map(abs, samples))
    return b"".join(struct.pack("<h", round(value * gain)) for value in samples)


def main():
    registry = ROOT / "ASSET_MANIFEST.json"
    assets = json.loads(registry.read_text())
    for key, profile in PROFILES.items():
        path = ROOT / "assets/audio" / f"impact_{key}.wav"
        path.parent.mkdir(exist_ok=True)
        with wave.open(str(path), "wb") as stream:
            stream.setparams((1, 2, RATE, 0, "NONE", ""))
            stream.writeframes(synthesize(profile))
        relative = path.relative_to(ROOT).as_posix()
        assets = [item for item in assets if item["path"] != relative]
        assets.append(dict(path=relative, name=path.stem, author="Game1",
                           url="res://tools/impact_audio.py", license="Game1",
                           changes="Синтез, моно, 16 бит", resolution="22050 Гц",
                           triangles=0, scene="main.tscn",
                           sha256=hashlib.sha256(path.read_bytes()).hexdigest()))
    registry.write_text(json.dumps(assets, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()
