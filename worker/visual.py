"""Verify real captures and compare pixels against an optional approved reference."""
import json
import sys
from pathlib import Path
from PIL import Image, ImageChops, ImageStat

output = Path(sys.argv[1])
slug = sys.argv[2]
current = Image.open(output / "game.png").convert("RGB")
if current.size != (800, 450) or len(set(current.resize((40, 22)).getdata())) < 45:
    raise ValueError("Capture is blank or has unexpected dimensions")
report = {"size": list(current.size), "nonblank": True, "reference": None}
reference_path = Path("references") / (slug + ".png") if slug else Path(".visual-base/game.png")
if slug or reference_path.is_file():
    baseline = Image.open(reference_path).convert("RGB")
    if baseline.size != current.size:
        raise ValueError("Reference must match the capture dimensions")
    difference = ImageChops.difference(baseline, current)
    mean = sum(ImageStat.Stat(difference).mean) / 765.0
    bright = difference.point(lambda channel: min(255, channel * 5))
    sheet = Image.new("RGB", (2400, 450))
    for i, panel in enumerate([baseline, current, bright]):
        sheet.paste(panel, (800 * i, 0))
    sheet.save(output / "compare.png")
    report.update(reference=slug or 'prior-run/game.png', normalized_mean_absolute_error=mean, threshold=0.09, within_threshold=mean <= 0.09)
else:
    report["comparison"] = "baseline_not_requested"
(output / "visual.json").write_text(json.dumps(report, indent=2) + "\n")
if report.get("within_threshold") is False:
    raise ValueError("Reference difference exceeds threshold")
print("VISUAL_PASS", json.dumps(report))

