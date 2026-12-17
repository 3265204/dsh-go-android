"""Compare Android English/Chinese strings without requiring the Android SDK."""
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

RES = Path(__file__).resolve().parents[1] / "android/app/src/main/res"
# DSH uses positional Android Formatter fields, e.g. %1$s and %2$d.
FIELD = re.compile(r"%(?:(\d+)\$)?([-#+ 0,(<]*)\d*(?:\.\d+)?([tT][a-zA-Z]|[bBhHsScCdoxXeEfgGaA])")


def fields(node):
    text = "".join(node.itertext())
    if not text.strip():
        raise ValueError("empty translation")
    if node.get("formatted") == "false":
        return set()
    result = set()
    implicit = 0
    last = None
    for position, flags, kind in FIELD.findall(text.replace("%%", "").replace("%n", "")):
        if "<" in flags:
            if last is None:
                raise ValueError("format refers to a missing previous argument")
        elif position:
            last = int(position)
        else:
            implicit += 1
            last = implicit
        result.add((last, kind))
    return result


def catalog(folder):
    output = {}
    for path in sorted(folder.glob("*.xml")):
        if path.name.startswith("._"):
            continue
        for entry in ET.parse(path).getroot():
            if entry.tag not in ("string", "plurals") or entry.get("translatable") == "false":
                continue
            key = (entry.tag, entry.attrib["name"])
            try:
                if key in output:
                    raise ValueError("duplicate resource")
                if entry.tag == "string":
                    output[key] = {"other": fields(entry)}
                else:
                    forms = {}
                    for item in entry.findall("item"):
                        quantity = item.attrib["quantity"]
                        if quantity in forms:
                            raise ValueError(f"duplicate plural quantity {quantity}")
                        forms[quantity] = fields(item)
                    if "other" not in forms:
                        raise ValueError("plural missing other")
                    output[key] = forms
            except ValueError as exc:
                raise ValueError(f"{path.name}: {key[1]}: {exc}") from exc
    if not output:
        raise ValueError(f"{folder.name}: no translatable strings")
    return output


def check(res):
    en, zh = catalog(res / "values"), catalog(res / "values-zh")
    errors = []
    for key in sorted(en.keys() | zh.keys()):
        if key not in en or key not in zh:
            missing = "values" if key not in en else "values-zh"
            errors.append(f"{key[1]} missing in {missing}")
            continue
        # Shared forms must agree. An English-only "one" may say "One file"
        # without using the count, but cannot introduce a different argument.
        a, b = en[key], zh[key]
        for case in sorted(a.keys() | b.keys()):
            lhs, rhs = a.get(case, a["other"]), b.get(case, b["other"])
            if (case in a and lhs - rhs) or (case in b and rhs - lhs):
                errors.append(f"{key[1]} ({case}): placeholders differ: en {sorted(lhs)}, zh {sorted(rhs)}")
    if errors:
        raise ValueError("\n".join(errors))
    return len(en)


if __name__ == "__main__":
    try:
        print(f"✓ Android: {check(RES)} localized resources (en, zh)")
    except (OSError, KeyError, ValueError, ET.ParseError) as exc:
        sys.exit(f"✗ Android: {exc}")
