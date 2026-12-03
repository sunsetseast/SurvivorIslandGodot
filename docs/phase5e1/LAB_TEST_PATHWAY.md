# Owner-only Conversation Laboratory

M1 runs the existing v9 conversation engine on eighteen synthetic contestants,
without marooning. [Validation](VALIDATION.md) distinguishes automated evidence,
confirmed engine limitations and outstanding owner-device acceptance.

Both gates are mandatory: build with
`SURVIVOR_CONVERSATION_LAB=1 bash ci/build-tonsai.sh`, then open `?convlab=1`.
The repository project flag stays off. Without the URL flag the normal v8 entry
remains unchanged. The isolated synthetic lab package contains no private cast;
the existing playable private game remains at its original path. The lab branch creates no identity, save provider, cloud binding
or normal game session. It only writes `user://conversation-lab/fixture-catalog.json`;
reports download explicitly through Analysis. Normal and private v9 slots are
never opened. Synthetic assets require no private staging.

Build from the exact committed candidate with Godot 4.7.2 and no private asset
variables; do not set `SURVIVOR_V9_TEST_PATHWAY` for a lab-only preview. Package:

```sh
SURVIVOR_CONVERSATION_LAB=1 bash ci/build-tonsai.sh
python3 tools/tonsai/package_preview.py build/tonsai /private/dist <full-candidate-sha>
```

Publish only through the existing owner-only Site infrastructure. Prefer an
isolated `/conversation-lab/` path; retain every existing root game file, private
continuity download and recoverable build. Verify owner access and anonymous
page/pack/report denial. Never GitHub Pages or public private-cast artifacts.

Play: choose scenario, synthetic player and partner; Talk, choose an actual engine
response and, when supported, a subject. End, Step, Reset and Replay/Pause/Resume
are separate controls. Long observation windows yield between tick batches.
Player choices are labelled actions, not invented spoken lines. NPC-to-NPC
transcripts appear in L16 and in the full report. Unsupported moves stay absent.

Analysis is optional: state/intents, owned memories/provenance, relationships and
initiative, metrics/baseline, full replay report/hash. Developer fields never enter
ordinary game views. Read-only browser QA telemetry additionally requires
`&review`; the owner playable URL does not need it. Partial interactive sessions naturally differ from a full
scripted baseline. Download report includes definitions, commands, options, event
stream, complete transcript and state changes.

Headless runner (stage root has the script and simulation dependencies):

```sh
godot --headless --path <stage> --script res://conversation_lab_run.gd -- \
  --scenario all --quiet --verify --out RUN.json --out-dir reports
python3 tools/conversation_lab/baseline.py record RUN.json \
  docs/phase5e1/baseline_cedc8f9.json --harness-commit <exact-harness-sha>
python3 tools/conversation_lab/baseline.py compare \
  docs/phase5e1/baseline_cedc8f9.json CANDIDATE.json --out comparison.json
```

The runner also supports `--json`, `--scenario L1`…`L16`, and `--compare <baseline>`.
Differences require review; a metric change is not automatically improvement or
regression. Missing scenarios, incompatible methods and unexpected hash changes
are flagged. A future engine candidate must declare its actual engine commit
in the harness metadata rather than retaining the pinned cedc8f9 label. The baseline identifies exact engine and harness provenance, seeds,
expanded definitions, hashes, counts, methods, limitations and unverified metrics.

Physical iPhone acceptance remains outstanding. On landscape Safari, check
selection, readable long text, scroll retention, actual responses/subjects,
request answers, ending, reset, replay/pause and optional Analysis/download.
