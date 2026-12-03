#!/usr/bin/env python3
"""Record/compare deterministic Lab reports; no Godot or private assets required.

record RUN.json baseline_cedc8f9.json --harness-commit <exact SHA>
compare BASELINE.json RUN.json [--out comparison.json]
A difference is not automatically a gameplay regression. Status/method changes
are incompatible measurements; missing scenarios or replay mismatches are flagged.
"""
import argparse
import hashlib
import json
from pathlib import Path

ENGINE = "cedc8f96e25514c905f2e447b2ddd4712733cfd9"

def compact(report):
    return {key: report[key] for key in ("scenario", "title", "definition", "engine_commit", "harness_version", "hash", "metrics", "assessment")}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("record", "compare"))
    parser.add_argument("reference", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("--harness-commit")
    parser.add_argument("--out", type=Path)
    args = parser.parse_args()
    reference = json.loads(args.reference.read_text())
    if args.mode == "record":
        if not args.harness_commit or len(args.harness_commit) != 40:
            parser.error("record requires an exact --harness-commit SHA")
        reports = reference["reports"]
        assert len(reports) == 16 and {r["scenario"] for r in reports} == {f"L{i}" for i in range(1, 17)}
        assert all(not r["error"] and r["engine_commit"] == ENGINE for r in reports)
        payload = {
            "format": 2, "engine_commit": ENGINE, "harness_commit": args.harness_commit,
            "harness_version": reports[0]["harness_version"],
            "engine_adapter": "Optional fixture catalog injection in restore and SaveCodec validation only; normal default unchanged. Observer overrides delegate exactly once; parity covered by tests.",
            "methodology": "Fixed seeds, expanded explicit command sequences, command IDs, actual engine outcomes. Hashes cover the complete raw trace, all offered options, owner state, event stream and assessment. Every scenario replayed twice. Metrics carry denominators and methods; provisional thresholds are not pass gates.",
            "raw_run_sha256": hashlib.sha256(args.reference.read_bytes()).hexdigest(),
            "raw_event_streams": "Generate with conversation_lab_run.gd --scenario all --verify --out RUN.json; interactive Analysis downloads complete reports. Baseline retains summaries and definitions rather than duplicating raw streams.",
            "interpretation": {"measured": "Observation, not necessarily success", "not_implemented": "Absent engine capability; never a pass", "not_measurable": "No applicable samples", "requires_review": "Semantic annotation required", "device_unverified": "Physical iPhone acceptance outstanding"},
            "expected_limitations": [
                "Known active tribemates without first impressions can be missing from selectors; inactive known contestants can remain offered.",
                "No direct player opinion assertions, semantic contradiction/correction/deception detector, general semantic answers or autonomous in-exchange NPC development selector.",
                "Day-1 strategic intents remain reserved and disabled.",
                "Class-5 promise records can be evicted by newer same-owner equally significant records.",
                "Headless physical camp lacks the movement scene; separate abstract-scheduler observation is declared, not evidence of physical approach navigation.",
                "Save snapshots omit transient live conversations; reload releases them. Lab probes do not claim resume of the live dialogue.",
                "Template length cap and bounded memories remain unchanged; no storage redesign or memory loss waiver.",
                "Human semantic quality, recognizability and physical iPhone readability remain unverified."
            ],
            "device_measurements": {"physical_iPhone_Safari": "unverified", "desktop_export": "See VALIDATION.md; not a physical-device substitute"},
            "reports": [compact(r) for r in reports]
        }
        args.candidate.write_text(json.dumps(payload, indent=2, ensure_ascii=False)+"\n")
        print(f"Recorded {len(reports)} scenarios at engine {ENGINE[:7]}; harness {args.harness_commit}")
        return
    candidate = json.loads(args.candidate.read_text())
    old = {r["scenario"]: r for r in reference["reports"]}
    new = {r["scenario"]: r for r in candidate["reports"]}
    changes = {}
    for scenario in sorted(old.keys() | new.keys(), key=lambda s: int(s[1:])):
        if scenario not in old or scenario not in new:
            changes[scenario] = {"status": "missing_scenario", "baseline": scenario in old, "candidate": scenario in new}
            continue
        a, b = old[scenario], new[scenario]
        metrics = {}
        for key in a["assessment"].keys() | b["assessment"].keys():
            before, after = a["assessment"].get(key), b["assessment"].get(key)
            if before != after:
                compatible = all(before.get(field) == after.get(field) for field in ("method", "status")) if isinstance(before, dict) and isinstance(after, dict) else False
                metrics[key] = {"baseline": before, "candidate": after, "classification": "review_change" if compatible else "incompatible_measurement"}
        if a["hash"] != b["hash"] or metrics:
            changes[scenario] = {"status": "changed", "replay_hash_equal": a["hash"] == b["hash"], "metrics": metrics}
    result = {"baseline_engine": reference.get("engine_commit"), "changed_scenarios": changes, "identical": not changes,
              "interpretation": "Review numerical changes and transcripts; lower question counts, shorter conversations and fewer memories are not automatically improvements. Missing scenarios, changed instrumentation and unexpected replay differences require investigation."}
    if args.out: args.out.write_text(json.dumps(result, indent=2, ensure_ascii=False)+"\n")
    print(json.dumps(result, indent=2, ensure_ascii=False))
    raise SystemExit(1 if changes else 0)

if __name__ == "__main__": main()
