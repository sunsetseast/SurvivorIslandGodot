#!/usr/bin/env python3
"""Validate the versioned art registry offline (Python standard library only)."""
import argparse
import copy
import json
import math
import re
import sys
from pathlib import Path

DIRECTORY = Path(__file__).resolve().parents[2] / "docs/design/art-assets"
TYPES = {
    "object": lambda x: type(x) is dict,
    "array": lambda x: type(x) is list,
    "string": lambda x: type(x) is str,
    "integer": lambda x: type(x) is int,
    "number": lambda x: type(x) is int or (type(x) is float and math.isfinite(x)),
    "null": lambda x: x is None,
}
KEYWORDS = set("$schema $id $defs $ref type properties required additionalProperties "
               "items minItems maxItems minLength minimum exclusiveMinimum pattern "
               "enum const anyOf uniqueItems".split())
PRIVATE = re.compile(
    r"lib" + r"file_[a-z0-9]+|chatgpt\.com/(?:api/)?library\b|\.chatgpt\.site\b"
    r"|(?:BEGIN [A-Z ]*PRIVATE KEY)|[?&](?:token|signature|x-amz-signature)=",
    re.IGNORECASE,
)


def unique_object(pairs):
    value = {}
    for key, item in pairs:
        if key in value:
            raise ValueError(f"Duplicate JSON key: {key}")
        value[key] = item
    return value


def reject_constant(value):
    raise ValueError(f"Not valid JSON: {value}")


def load(path):
    return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_object,
                      parse_constant=reject_constant)


def shape(value, rule, schema, path="$"):
    """Evaluate only the keywords used by the bundled schema, not arbitrary JSON Schema."""
    unknown = rule.keys() - KEYWORDS
    if unknown:
        raise ValueError(f"{path}: unsupported schema keywords: {sorted(unknown)}")
    if "$ref" in rule:
        pointer = rule["$ref"]
        if not pointer.startswith("#/$defs/"):
            raise ValueError(f"{path}: only bundled definitions can be resolved")
        return shape(value, schema["$defs"][pointer.split("/")[-1]], schema, path)
    if "anyOf" in rule:
        for option in rule["anyOf"]:
            if not shape(value, option, schema, path):
                return []
        return [f"{path}: does not match any allowed shape"]
    if "type" in rule and not TYPES[rule["type"]](value):
        return [f"{path}: expected {rule['type']}"]
    errors = []
    if ("const" in rule and value != rule["const"]) or (
            "enum" in rule and value not in rule["enum"]):
        errors.append(f"{path}: invalid value")
    if isinstance(value, dict):
        props = rule.get("properties", {})
        missing = set(rule.get("required", [])) - value.keys()
        extra = value.keys() - props.keys() if rule.get("additionalProperties") is False else set()
        if missing or extra:
            errors.append(f"{path}: missing {sorted(missing)}; unexpected {sorted(extra)}")
        for k in sorted(value.keys() & props.keys()):
            errors.extend(shape(value[k], props[k], schema, f"{path}.{k}"))
    if isinstance(value, list):
        if not rule.get("minItems", 0) <= len(value) <= rule.get("maxItems", len(value)):
            errors.append(f"{path}: invalid length")
        if rule.get("uniqueItems") and len(set(map(json.dumps, value))) != len(value):
            errors.append(f"{path}: duplicate items")
        if "items" in rule:
            for i, item in enumerate(value):
                errors.extend(shape(item, rule["items"], schema, f"{path}[{i}]"))
    if isinstance(value, str):
        pattern = rule.get("pattern")
        if len(value) < rule.get("minLength", 0) or (pattern and not re.search(pattern, value)):
            errors.append(f"{path}: invalid string")
        if PRIVATE.search(value):
            errors.append(f"{path}: contains private locator or credential marker")
    if type(value) in (int, float):
        if "minimum" in rule and value < rule["minimum"]:
            errors.append(f"{path}: below minimum")
        if "exclusiveMinimum" in rule and value <= rule["exclusiveMinimum"]:
            errors.append(f"{path}: below exclusive minimum")
    return errors


def cycle(graph):
    active, done = set(), set()

    def visit(node):
        if node in active:
            return True
        if node in done or node not in graph:
            return False
        active.add(node)
        found = any(visit(next_node) for next_node in graph[node])
        active.remove(node)
        done.add(node)
        return found

    return any(visit(node) for node in graph)


def validate(reg, schema):
    errors = shape(reg, schema, schema)
    if errors:
        return errors

    def check(ok, message):
        if not ok:
            errors.append(message)

    def unique(entries, label):
        check(len(entries) == len(set(entries)), f"{label}: duplicate values")
        return set(entries)

    families, resources, assets = (
        unique([x["id"] for x in reg[k]], k)
        for k in ("families", "shared_resources", "assets")
    )
    check(not (families & resources or families & assets or resources & assets),
          "Family, resource and asset IDs must be globally distinct")
    graph = {}
    for a in reg["assets"]:
        ident, status, lifecycle = a["id"], a["status"], a["lifecycle"]
        check(a["family"] in families and ident.startswith(a["family"] + "."),
              f"{ident}: family missing or ID prefix mismatched")
        shared = unique(a["shared_resources"], f"{ident} resources")
        check(shared <= resources, f"{ident}: unknown shared resources")
        unique([v["id"] for v in a["variants"]], f"{ident} variants")
        for v in a["variants"]:
            check("uses_shared" not in v or v["uses_shared"] in shared,
                  f"{ident}: variant references undeclared shared resource")
        unique([x["name"] for x in a["attachments"]], f"{ident} anchors")
        dim = a["dimensions_m"]
        check(dim is None or bool(set(dim) & {"width", "height", "depth"}),
              f"{ident}: dimension record contains no measurement")
        states = {s["id"]: s for s in a["states"]}
        unique([s["id"] for s in a["states"]], f"{ident} states")
        unique([s["phase_index"] for s in a["states"] if "phase_index" in s],
               f"{ident} phase indices")
        state_graph = {}
        for sid, state in states.items():
            edges = unique(state.get("includes", []), f"{ident}.{sid} dependencies")
            check(edges <= states.keys(), f"{ident}.{sid}: unknown state dependency")
            for prior in edges & states.keys():
                if "phase_index" in state:
                    check(states[prior].get("phase_index", state["phase_index"]) < state["phase_index"],
                          f"{ident}.{sid}: dependency must be an earlier indexed phase")
            state_graph[sid] = edges
        check(not cycle(state_graph), f"{ident}: state dependency cycle")
        graph[ident] = unique(a.get("supersedes", []), f"{ident} historical links")
        check(graph[ident] <= assets, f"{ident}: unknown superseded ID")
        for stream in ("artwork", "runtime"):
            revisions = a[stream]
            unique([x["version"] for x in revisions], f"{ident} {stream} revisions")
            check(sum(x["state"] == "preferred" for x in revisions) <= 1,
                  f"{ident}: multiple preferred {stream} revisions")
            if lifecycle == "archived":
                check(not any(x["state"] == "preferred" for x in revisions),
                      f"{ident}: archived asset cannot be preferred")
            if a["provenance"]["distribution"] != "public-cleared":
                check(all(x["access"] == "private" for x in revisions),
                      f"{ident}: no repository artifacts without public clearance")
        if lifecycle == "planned":
            check(not a["artwork"] and not a["runtime"] and status["art"] == "not-started",
                  f"{ident}: planned asset has production work")
        if lifecycle == "archived":
            check(status["art"] == "archived" and status["production"] == "not-approved",
                  f"{ident}: archived entry cannot be production approved")
        if status["production"] == "approved":
            check(status["art"] == "approved" and status["integration"] == "integrated"
                  and all(status[k] == "passed" for k in ("imports", "gameplay", "device"))
                  and any(x["state"] == "preferred" for x in a["runtime"]) and bool(a["evidence"]),
                  f"{ident}: production approval missing separate gates")
        if status["imports"] == "passed":
            check(bool(a["runtime"]) and bool(a["evidence"]),
                  f"{ident}: passed imports need a runtime revision and cited evidence")
    check(not cycle(graph), "Asset supersession cycle")
    return errors


def self_test(reg, schema):
    cases = [
        ("duplicate ID", lambda r: r["assets"].append(r["assets"][0])),
        ("orphan family", lambda r: r["assets"][0].update(family="missing.family")),
        ("unknown state", lambda r: r["assets"][0].update(
            states=[{"id": "one", "name": "One", "includes": ["missing"]}])),
        ("state cycle", lambda r: r["assets"][0].update(states=[
            {"id": "one", "name": "One", "includes": ["two"]},
            {"id": "two", "name": "Two", "includes": ["one"]}])),
        ("bad attachment", lambda r: r["assets"][0]["attachments"][0].update(position_m=[0, 1])),
        ("private locator", lambda r: r["assets"][0].update(
            purpose="https://chatgpt.com/" + "library?file_id=not-a-real-file")),
        ("multiple preferred revisions", lambda r: r["assets"][0]["runtime"].append(
            dict(r["assets"][0]["runtime"][0], version="second"))),
        ("premature production", lambda r: r["assets"][0]["status"].update(production="approved")),
        ("bad provenance", lambda r: r["assets"][0]["runtime"][0].update(access="repo")),
        ("archive misuse", lambda r: r["assets"][0].update(lifecycle="archived")),
    ]
    for name, mutation in cases:
        broken = copy.deepcopy(reg)
        mutation(broken)
        if not validate(broken, schema):
            raise ValueError(f"Self-test missed: {name}")
    print(f"Rejected {len(cases)}/{len(cases)} invalid synthetic variants.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("registry", nargs="?", type=Path, default=DIRECTORY / "registry.v1.json")
    parser.add_argument("--schema", type=Path, default=DIRECTORY / "schema.v1.json")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    try:
        reg, schema = load(args.registry), load(args.schema)
        errors = validate(reg, schema)
        if errors:
            print(*errors, sep="\n", file=sys.stderr)
            return 1
        print(f"Valid registry {reg['registry_version']}: "
              f"{len(reg['families'])} families; {len(reg['assets'])} assets.")
        if args.self_test:
            self_test(reg, schema)
    except (OSError, ValueError, TypeError, KeyError, RecursionError) as exc:
        print(exc, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
