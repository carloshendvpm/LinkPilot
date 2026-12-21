"""Validate the packaged browser declaration, not a mocked configuration."""
import pathlib
import plistlib
import sys

app = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parent.parent / "dist/LinkPilot.app"
with (app / "Contents/Info.plist").open("rb") as file:
    info = plistlib.load(file)
schemes = {scheme for declaration in info.get("CFBundleURLTypes", []) for scheme in declaration.get("CFBundleURLSchemes", [])}
viewed_types = {content_type for declaration in info.get("CFBundleDocumentTypes", []) if declaration.get("CFBundleTypeRole") in ("Viewer", "Editor") for content_type in declaration.get("LSItemContentTypes", [])}
checks = {
    "HTTP and HTTPS declared": {"http", "https"}.issubset(schemes),
    "HTML viewer declared": "public.html" in viewed_types,
    "XHTML viewer declared": "public.xhtml" in viewed_types,
    "Executable included": (app / "Contents/MacOS" / info["CFBundleExecutable"]).is_file(),
    "Icon included": (app / "Contents/Resources" / f"{info['CFBundleIconFile']}.icns").is_file(),
    "Translations included": all(language == info["CFBundleDevelopmentRegion"] or (app / f"Contents/Resources/{language}.lproj/Localizable.strings").is_file()
                                 for language in info.get("CFBundleLocalizations", [])),
}
for name, passed in checks.items():
    print(f"{'PASS' if passed else 'FAIL'} {name}")
sys.exit(0 if all(checks.values()) else 1)
