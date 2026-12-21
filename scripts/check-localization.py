"""Compare the strings the compiler extracts with every translation table."""
import json
import pathlib
import re
import subprocess
import sys
import tempfile

root = pathlib.Path(__file__).resolve().parent.parent
specifier = re.compile(r"%(?:\d+\$)?[-+ #0]*\d*(?:\.\d+)?(?:ll|l|h)?[@dDuUxXoOfeEgGcCsSp%]")


def extracted_keys():
    with tempfile.TemporaryDirectory() as directory:
        build = subprocess.run(["swift", "build", "--product", "LinkPilot", "--disable-sandbox",
                                "--scratch-path", str(root / ".build/localization"),
                                "-Xswiftc", "-emit-localized-strings", "-Xswiftc", "-emit-localized-strings-path", "-Xswiftc", directory],
                               cwd=root, capture_output=True, text=True)
        if build.returncode:
            sys.exit(build.stdout + build.stderr)
        keys = set()
        for data in pathlib.Path(directory).glob("*.stringsdata"):
            for table, entries in json.loads(data.read_text())["tables"].items():
                if table != "Localizable":
                    sys.exit(f"FAIL unexpected table {table} in {data.name}")
                keys.update(entry["key"] for entry in entries)
        return keys


def formats(text):
    # Translations may reorder arguments with positional specifiers such as %2$@.
    return sorted(re.sub(r"^%\d+\$", "%", match) for match in specifier.findall(text))


def table(path):
    output = subprocess.run(["plutil", "-convert", "json", "-o", "-", str(path)], check=True, capture_output=True)
    return json.loads(output.stdout)


keys = extracted_keys()
failures = 0
for path in sorted((root / "Resources").glob("*.lproj/Localizable.strings")):
    translations = table(path)
    language = path.parent.stem
    problems = [f"missing: {key!r}" for key in sorted(keys - translations.keys())]
    problems += [f"unused: {key!r}" for key in sorted(translations.keys() - keys)]
    problems += [f"format differs: {key!r}" for key in sorted(keys & translations.keys())
                 if formats(key) != formats(translations[key])]
    for problem in problems:
        print(f"FAIL {language} {problem}")
    if not problems:
        print(f"PASS {language}: {len(keys)} strings translated")
    failures += len(problems)
sys.exit(1 if failures else 0)
