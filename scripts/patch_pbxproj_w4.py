# Register W4 files into CardReplica.xcodeproj/project.pbxproj.
# Adds: iOS/ScanConfirmView.swift (fileRef 44, buildFile 54)
#       Sources/CardCore/ScanConfirmViewModel.swift (fileRef 45, buildFile 55)
import io
import sys
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PBX = str(ROOT / "CardReplica.xcodeproj" / "project.pbxproj")

with io.open(PBX, "r", encoding="utf-8") as f:
    text = f.read()

# --- FileReference additions (before End PBXFileReference section) ---
fr_block = """		2451316A0000000000000044 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = "iOS/ScanConfirmView.swift"; sourceTree = "<group>"; };
		2451316A0000000000000045 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = "Sources/CardCore/ScanConfirmViewModel.swift"; sourceTree = "<group>"; };
/* End PBXFileReference section */"""
assert "/* End PBXFileReference section */" in text
text = text.replace("/* End PBXFileReference section */", fr_block, 1)

# --- BuildFile additions (before End PBXBuildFile section) ---
bf_block = """		2451316A0000000000000054 = {isa = PBXBuildFile; fileRef = 2451316A0000000000000044; };
		2451316A0000000000000055 = {isa = PBXBuildFile; fileRef = 2451316A0000000000000045; };
/* End PBXBuildFile section */"""
assert "/* End PBXBuildFile section */" in text
text = text.replace("/* End PBXBuildFile section */", bf_block, 1)

# --- Group children: append 44 and 45 before the trailing 22 (Products) ---
old_children = "2451316A0000000000000041, 2451316A000000000000000C, 2451316A0000000000000022)"
new_children = "2451316A0000000000000041, 2451316A000000000000000C, 2451316A0000000000000044, 2451316A0000000000000045, 2451316A0000000000000022)"
assert old_children in text
text = text.replace(old_children, new_children, 1)

# --- App target sources phase: append 54 and 55 ---
old_sources = "2451316A0000000000000051, 2451316A0000000000000052, 2451316A0000000000000053)"
new_sources = "2451316A0000000000000051, 2451316A0000000000000052, 2451316A0000000000000053, 2451316A0000000000000054, 2451316A0000000000000055)"
assert old_sources in text
text = text.replace(old_sources, new_sources, 1)

with io.open(PBX, "w", encoding="utf-8", newline="\n") as f:
    f.write(text)

print("patched pbxproj")
