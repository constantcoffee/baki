# Settings for dmgbuild. Only the fresh bundle and the Applications link are visible.
from pathlib import Path

stage = Path(defines["stage"])
format = "UDZO"
files = [str(stage / "baki.app")]
symlinks = {"Applications": "/Applications"}
icon = str(stage / "baki.app/Contents/Resources/baki.icns")
background = str(stage / "paper.png")
window_rect = ((180, 160), (608, 464))
icon_locations = {"baki.app": (155, 208), "Applications": (453, 208)}
icon_size = 128
text_size = 13
