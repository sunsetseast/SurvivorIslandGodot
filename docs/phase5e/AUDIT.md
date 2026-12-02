# Phase 5E — technical audit and architecture (conversations and NPC social initiative)

Status: engineering architecture for Phase 5E (implemented M1–M3 on `phase5e-spec`, Dec 2, 2026; line numbers below are the pre-implementation baseline). The owner approved the architecture and authorized M1–M3 implementation in the final owner directive (Dec 1, 2026), with the decisions recorded in [OWNER_DECISIONS.md](OWNER_DECISIONS.md). **Where this audit's original recommendations differ from those decisions, the owner decisions win**; the affected sections below are updated. Implementation progress and evidence are tracked in [CHECKPOINT.md](CHECKPOINT.md) and root `VALIDATION.md`. Part of [SPEC.md](SPEC.md), [UI_UX.md](UI_UX.md), [ACCEPTANCE.md](ACCEPTANCE.md), [MILESTONES.md](MILESTONES.md), [OWNER_DECISIONS.md](OWNER_DECISIONS.md) and [CHECKPOINT.md](CHECKPOINT.md).
Baseline: `main` at `8568992c1d1d90ea0c67ddda02530bfac0bb38ef` (merge of PR #26, Phase 5D merged, normal local ruleset v8). Line numbers below refer to this baseline.
Legacy reference: SurvivorIsland2025 pinned at `cf894e578d77fce1e588d793dfc8d14f61ec7628` (read-only clone, push disabled).
Toolchain: Godot 4.7.2.stable.official.ed1daf0bf (pinned), typed GDScript, Compatibility renderer, single-threaded Web export.

Evidence labels used in this audit:
- **[code]**: read directly from source at the baseline.
- **[doc]**: stated in repository docs (VALIDATION.md, phase docs).
- **[CI]**: GitHub Actions run 46706916956, "Godot Tonsai Camp", conclusion success. It ran on head `d33c8c381102bf85529259508535001fb71d03c5`, which GitHub compare shows has a tree identical to `8568992` (merge commit, 0 files changed). Created 2026-12-01 12:45 PM ET.
- **[run]**: a local run of `ci/test-simulation.sh` on this baseline on 2026-12-01 with the exact pinned command from DEVELOPMENT_WORKFLOW.md (exit 0), plus an audit-only measurement script run in a private stage outside the repository.
- **[est]**: an estimate or proposed value. It is not measured, and it is a tuning or design proposal, not canon.

Reconciliation: the engineering analysis was aligned with the design (SPEC.md) and UI/UX (UI_UX.md) analyses. Where they differed, SPEC.md §13 records the studio recommendation and OWNER_DECISIONS.md lists what is the owner's call. This document reflects those recommendations as approved: one-hop claims (C = 24), sightings only for bystanders (OD2 reduced scope; overhearing, fragments, multi-hop rumours, distortion, secrecy breaches, deception and credibility remain **required future features** with reserved extension points), the Live / Held / Relaxed clock names with **Relaxed as the provisional default** (OD1), initiative in M3 with no fixed daily approach cap (OD6), the four OD5 additions, and negative deltas through the existing per-dimension caps (OD7).

Owner iPhone acceptance for 5A–5D and for 5E: **OUTSTANDING**. Nothing in this audit is owner-device evidence. All timings are desktop or headless measurements on a development box.

---

## 0. Summary of decisions

1. **No second social engine.** Use one new pure static module, proposed as `simulation/social_exchange.gd`. It owns only the exchange lifecycle, beat receipts, NPC intentions and invitations, and bounded per-owner history, claims, sightings and secrecy expectations.
   - Every opinion change still goes through `SocialState.apply` and `SocialState.remember`, with the canonical scores and daily caps.
   - Every reputation and first-impression effect still goes through `TribalDynamics.first`, `TribalDynamics.count` and `TribalDynamics.observed`.
   - The NPC scheduler stays `CampSimulation.schedule` and `LivingCampRules.choose`, with at most one soft bias, following the 5D `practical_preference` precedent.
   - The talk overlay stays `tonsai/hud.gd` `dialog`, extended, not replaced.
2. **One resolver for every direction.** The same `talk.act` resolver handles player→NPC, NPC→player (after explicit consent) and NPC→NPC.
   - It reads one owner-scoped knowledge view built from the speaker's own SocialState bucket, TribalDynamics pairs and v9 claims. It never reads the whole simulation.
   - Determinism comes from a stateless keyed hash, never from the season `rng`.
3. **v9 save** = v8 snapshot plus one additive `social_exchange` extension, with a stepwise v8→v9 `upgrade_exchange()`.
   - With the recommended bounds (24 claims per owner, 24 sightings, 24 history rows), the max-shape extension is about **346,274** escaped characters [est, derived]. The larger design-proposal shape (48 claims) would be 461,618.
   - Separate `V9_MAX_BYTES` = **3,250,000**, provisionally approved (OD3). The v1–v8 caps stay exact.
   - The two-generation local store is unchanged in mechanism. OD3 requires measured sizes, multi-slot and multi-generation tests, quota exhaustion, interrupted and failed writes, no loss of a previously valid save, and retention of important memories (significance-aware eviction in the v9 records, §2.2). Desktop Chromium evidence is not iPhone Safari evidence.
4. **Clock.** One conversation-time policy in `LocalGameSession` (rate `k` plus an optional per-beat tick charge) covers every mode, using the package-wide names (SPEC §11):
   - **Relaxed** (`k=¼`): the **provisional v9 default** (OD1);
   - **Live** (`k=1`): normal speed;
   - **Held** (`k=0`, charge 20 ticks per beat): the accessible, action-based mode.
   - All timing parameters live in one tuning file so playtesting can adjust them (OD1).
   - Full pause (`k=0`, no charge) remains only for v1–v8 saves. The change is gated on v9.
   - Per-tick determinism is unaffected.
   - Running the clock requires decoupling dialogue from `set_paused`, which today wipes all gathering routes, and replacing the global revision fence.
   - Decided by the owner (§8, OD1).
5. **Milestones.** M1 is pure state, resolver, v9 persistence and privacy tests. M2 is the player conversation, sightings and the clock policy in the existing overlay. M3 is NPC initiative (NPC→NPC and NPC→player consent), scheduler integration, distribution, performance and save evidence, and full regression. Details: [MILESTONES.md](MILESTONES.md).
6. **Activation (OD4).** Normal local play stays on v8 until all M3 gates pass **and** the owner explicitly authorizes v9. Until then v9 is reachable only through an explicit test pathway (simulation API with `ruleset_version := 9`, used by the test suites and by an opt-in developer entry point), never through the normal GameApp new-season or restore path.
7. **Initiative cadence (OD6).** No fixed daily maximum and no global 2-minute cooldown. A configurable target of about 3–4 meaningful NPC→player approaches per ordinary camp day is a balancing target measured by multi-seed reports, not a quota. Cooldowns are individual and context-sensitive, urgency may bypass them, repeated rejection lowers willingness, and only one player invitation is active at a time. NPC↔NPC initiative is equally important.

---

## 1. Architecture: where 5E hooks into existing v8 code

### 1.1 Existing components (evidence)

| Component | Current role [code] | 5E use |
| --- | --- | --- |
| `simulation/social_state.gd` | Directed `scores [affinity, trust, contribution, familiarity]` 0..1000 per owner→subject edge (`initial` L10). `apply` L35 is the only signed mutation and has independent daily positive and negative budgets `CAPS [25,15,45,40]`. `remember` L55 adds an owner memory (96-record ring, `MEMORY_LIMIT`) with kinds 0..5 (`BASE` L7; kind 5 = talk, keyed `talk:`+sha256). There is a per-edge 2048-bit receipt filter (`_receipt_seen` L151). `projection` L91 strips source keys. | The canonical opinion store. All conversation score effects go through `apply`, which keeps the daily caps and so blocks farming. A "we talked" fact stays a kind-5 memory through `remember`. No new score matrix. |
| `simulation/tribal_dynamics.gd` | v8 owner-specific evidence. `pairs[owner][subject]` holds `first`, `counts[6]`, `last`, `daily` and `episodes`. `first` L31 handles first impressions, including the `dialogue` cue. `roles` L71 and `influence` L81 are derived on read. Agreements, attempts and accepted budgets back practical requests (`accept` L175, `fulfill` L189, `expire` L171). `projection` L229 is owner-scoped. | Source of what a speaker legitimately knows about a subject (roles and first impression). The first exchange between a pair sets the `dialogue` first cue. The 5D practical request becomes one act in the 5E catalog, without changing its semantics or its v8 records. |
| Scheduler: `CampSimulation.schedule` (camp_simulation.gd L84) and `LivingCampRules.choose` (living_camp_rules.gd L52+) | Activity reservation, a waiting→travel→occupied state machine, and a per-activity soft score with one `rng.randf_range(0,.3)` draw per candidate. v8 adds `practical_preference` +0.20 (living_camp_rules.gd, the `derived.get("practical_preference")` line). Anyone who is a conversation **target** has their deadline frozen (`conversations.values().has(id)`, L86–88). | Initiative evaluation runs at the same semantic boundary 5D uses (`advance_locations`: `if performing and tick>=deadline: _npc_practical(id)`, season_simulation.gd L137–139). No new scheduler and no extra `rng` draw. An accepted "come talk" or "help me" outcome reuses the `practical_preference`-style bias. |
| `SeasonSimulation.command` (season_simulation.gd L187–259) | Owns principal checks and the transient `_receipts` (bounded by `CampSimulation.MAX_RECORDS` = 500, **not serialized**). Handles `talk.begin` (validates the observation distance ≤ `REACH` 2.65, cancels both participants' gathering, interrupts both), `talk.practical` (exact `expected_revision`, `_direct_presence` L750), `talk.respond` (`CampSimulation.respond` plus kind-5 `_remember` for both) and `talk.end`. | Add one v9 command, `talk.act`, beside these. Its fence is a conversation-scoped token (§3.4), not the global `revision`. Keep `talk.respond` and `talk.practical` unchanged for v≤8. |
| `SeasonSimulation.project` (L264–297) | Per-principal projection. It adds `practical_options`, `first_meetings`, `practical_memory` (v8) and `social_memory` (v7). It deep-copies the journal (≤500 records per person). `include_knowledge=false` hides private records. | Add **no** large fields here (§6.3). Add a separate narrow `conversation_view(principal)` that is read only on conversation events. |
| `tonsai/hud.gd` talk overlay | `dialog` PanelContainer → `talk_scroll` (ScrollContainer, min height 280, L90–93). Contains `speaker`, `reply`, one button per `CampSimulation.TOPICS`, two hidden `practical_buttons`, and `close_button` "Back to camp" (L86–112). `show_dialog` L259 reads `practical_options` from `session.view`. All camp controls hide while `dialog.visible` (`refresh` L196+). | Extend the same overlay. It gets a compact transcript (a bounded pool of Label rows), 2–4 contextual act buttons from `conversation_view`, a consent strip for NPC invitations, and the visible clock. No new HUD framework and no permanent HUD button (5D scope rule). |
| `tonsai/camp.gd` | `begin_talk` L242 (ray-checked `nearby` L224), `_apply_talk_result` L262 (partner lock, `player.locked`), the trusted physical callbacks `_social_witness` L435 and `_dynamics_witness` L453 (distance, ±70° avatar heading, eye ray, with a `locked_talk` exception for `direct` mode), and `suggest_practical` L466. | Reuse `_dynamics_witness(...,"direct")` for presence when every act resolves. NPC approach movement uses the existing `npc.gd` navigation, driven by a projected activity. No new visibility bake. |

### 1.2 Proposed module boundaries (one engine, three thin layers)

```
SeasonSimulation (authoritative, ruleset_version>=9 gates)
 ├─ command("talk.act") ──► SocialExchange.resolve(view_of_speaker, view_of_listener_profile, act, key) ─► pure result
 │                            │  (static, no access to SeasonSimulation, roster attributes of others, conditions of others)
 │                            ▼
 │                       effects applied by SeasonSimulation only via:
 │                         SocialState.apply / _remember(kind 5)   ← canonical scores, caps, memory ring
 │                         TribalDynamics.first / count / accept    ← first cue, organizer evidence, 5D agreements
 │                         SocialExchange.record(history, claims, receipts)  ← v9 extension only
 ├─ advance_locations: at semantic boundary → SocialExchange.initiative(...) (≤1 eval / NPC / cadence)
 │                     post-loop: SocialExchange.expire(...) next to TribalDynamics.expire (L167–169)
 └─ conversation_view(principal) → owner-only projection for the overlay
LocalGameSession: conversation clock policy (rate/pause), never inside SeasonSimulation
tonsai/hud.gd + camp.gd: render resolved events; never compute availability from hidden state
```

- `SocialExchange` is a `RefCounted` with static functions over a Dictionary state. It has no RNG object, no clocks, no scene references and no UI, matching the header contract of `SocialState` (social_state.gd L3) and `TribalDynamics`.
- The **act catalog** is a constant typed Dictionary inside `SocialExchange`, or a sibling `conversation_catalog.gd`. Each act declares: id, category, a direction mask (player/NPC), required context (for example "speaker owns role evidence about subject"), and a resolver handler name. Expandability comes from the legacy "catalog ≠ behaviour" rule: an act without a handler fails a static coverage test (§10).
- Future 5G alliances, negotiation and voting attach as new acts and claim types. Act receipts and claims carry an attributed `speaker` and a `source` so 5G can add source chains without a schema rewrite (the extension has `version:1` inside it, like `TribalDynamics`).

### 1.3 Hook list (concrete)

| Hook | Location (baseline) | Change |
| --- | --- | --- |
| Version gate and upgrade | `restore` L331–371; `initialize_opening` L390–407; `upgrade_dynamics` L709 | Add `upgrade_exchange()` (v8→v9), called only when `target_version>=9`. GameApp `_enter(SeasonSimulation.restore(entry.state,true,8))` (game_app.gd L503) and `initialize_opening(_completed_opening,8)` (L1011) move to 9 **only after the M3 gates**, as 5D did. |
| Snapshot | `snapshot` L310–329 | `if ruleset_version>=9: result["social_exchange"]=social_exchange.duplicate(true)` |
| Command | `command` L205–245 `match kind` | Add `"talk.act"`. Add `"talk.invite_reply"` (Talk now / Later / Brush off) for NPC invitations. |
| Semantic boundary | `advance_locations` L137–139 | `if ruleset_version>=9 and person.controller=="ai" and performing and tick>=deadline: _npc_initiative(id)`, run after `_npc_practical` so 5D attempt budgets keep priority. |
| Post-loop | L167–169 | `SocialExchange.expire(social_exchange,tick)` (intentions, invitations, stale exchanges). |
| Witness availability | `_social_available` L629 | Already excludes anyone in `camp.conversations`. Participants of live NPC↔NPC exchanges (§2) must also be excluded. |
| Presence | `_direct_presence` L750 | Reused unchanged as the only presence predicate for every act. |
| Projection | `project` L292–296 | Add only `conversation_available: bool` and `invitation` (tiny). The full exchange goes through `conversation_view`. |
| Codec | save_codec.gd L21, L39–43, L62–63, `_valid_configurable` end L207–222 | See §5. |
| Local monotonic guard | local_save_provider.gd L126–128 | Add `SocialExchange.monotonic(old,next)` for v≥9. |
| Clock policy | game_app.gd L165, camp.gd L309, local_game_session.gd L30–44, L107–115 | See §8. |
| UI | hud.gd L86–112, L259–273; camp.gd L262–289 | Transcript, contextual acts, consent strip, clock label. |
| CI allowlists | ci/test-simulation.sh L13 (`cp tests/...`), ci/build-tonsai.sh L33 | Add the new test files. Add `social_exchange.gd` automatically through `cp -R simulation`. |

---

## 2. Data model and state ownership

### 2.1 Ownership rules (unchanged from 5C/5D and extended)

| State | Owner | Saved | Notes |
| --- | --- | --- | --- |
| Directed scores, daily budgets, kind-5 talk memories, receipt filter | `SocialState` (v7 schema, frozen) | yes (v7 block) | 5E never changes the v7 validator shape. The only proposed v7-adjacent change is a version-dependent topic allowlist (§2.3). |
| First impressions, category evidence, 5D agreements and attempts | `TribalDynamics` (v8 block, frozen) | yes | 5E calls `first(...,"dialogue",...)` and `count(...,4/5,...)` only through existing paths. |
| Live exchanges (human and NPC↔NPC), beat receipts, conversation history, attributed claims, sightings, secrecy expectations, NPC intentions, invitations, pair recency and budgets | **`SocialExchange` (new v9 block)** | yes | One extension. A deep-copied projection per owner. |
| Who is talking to whom right now (human) | `CampSimulation.conversations` | **no** (`CampSimulation.snapshot` L119 omits it) | Keep as the transient participation lock. The v9 `exchanges` record carries the semantics. On restore, a human exchange ends as `interrupted`, and beats already resolved stay committed (§3.5). |
| Clock rate and pause preference | `LocalGameSession` (runtime) plus player profile preference | profile only | Not season state, so there is no save-schema impact. |
| Rendered text | Presentation (hud) | no | Text is regenerated from `(template id, params)` in the resolved event. Only ids and params are saved. |

### 2.2 Proposed `social_exchange` v1 shape [est: proposal for M1, aligned with SPEC §2.1, §6.3, §7]

```
{
 "version": 1, "initialized_tick": int, "issued": int,          # monotonic exchange/receipt ids (host-issued, never reused)
 "exchanges":  { id: {id, initiator, participants[2], privacy, anchor, opened, last_beat, beats, status,
                      intention, token, charge, checkpoint:{}} },      # live only: ≤1 human + ≤2 NPC↔NPC per tribe
 "history":    { owner: [ ≤H {id, x(exchange), with, act, resp, about, tick, day} ] },   # beat receipts as owned rows
 "claims":     { owner: [ ≤C {id, speaker, subject, kind, origin, chain[≤3], hop, confidence, detail, tick, day} ] },
 "sightings":  { owner: [ ≤SG {id, a, b, privacy, count, tick, day} ] },  # `seen_talking` (no content), coalesced per pair/day
 "expectations": { owner: [ ≤E {x, speaker, tick, day} ] },     # `keep_between_us` (SPEC §7.4; approved, OD5: a limited social expectation only)
 "intentions": { npc_id: {id, actor, target, motive, stage, tick, day, deadline, attempts, evidence, outcome} }, # ≤1 active / NPC
 "recent":     { npc_id: [ ≤R terminal intention summaries ] },
 "recency":    { "a:b": {tick, day, count, connect, approach[motive families], hearsay[4]} },  # directed same-tribe pairs
 "invitations":{ human_id: {id, actor, opener, tick, deadline, stage} }   # ≤1 pending per human (SPEC §5.4)
}
```

- **Bounds.** Every list and map is bounded by roster size, the same-tribe directed pair count, or fixed constants. Same-tribe directed edges are 144 for 2×9 and 90 for 3×6 [CI/run integration output], out of 306 directed edges for 18 contestants.
  - Proposed constants: H=24, C=24 (the design proposal of 48 doubled the claim bound; see §5.3 and OD3), SG=24, E=8, R=8.
- **Why these new records live in v9, not in SocialState.** `sightings`, `claims` and `expectations` are the design's new knowledge kinds (`seen_talking`, `told`; `overheard` is a reserved extension, SPEC Appendix A). `SocialState.valid` hard-limits memory kinds to 0..5 with v7 key formats (social_state.gd `valid`). Following the 5D precedent ("if extending memory types, use separate v8-only compact records/validator"), they live in the v9 block, not in the 96-record v7 ring.
- **Retention (OD3, directive §7).** v9 rings do not blindly drop the oldest row. When a ring is full, the row with the lowest retention score (significance first, then recency) is evicted; significant rows (secrecy expectations, negative incidents, help and gratitude, corroborated claims) outrank routine check-ins. The existing v7 96-memory ring keeps its v7 behaviour for compatibility.
- **History content.** History stores act, response and subject ids, never reply text. That keeps it small and keeps templates out of saves. Rings keep per-owner monotonic ids with eviction from the front, like `SocialState.remember`.
- **Budget fields on `recency`.**
  - `connect` supports the design's 100/50/25% same-day decay.
  - `approach` supports the individual, per-pair, per-motive-family cooldowns (OD6 replaces the fixed daily limit of SPEC §5.4).
  - `hearsay` is the per-owner/subject/day hearsay budget (SPEC §7.3, proposed `[0,0,10,0]`: perceived contribution only).
- **Signed deltas (resolved).** `SocialState.apply` already keeps a separate negative budget per dimension using the same `CAPS [25,15,45,40]` (social_state.gd L35–53). **Recommendation (OD7): 5E uses those existing per-dimension negative caps.** There is no new symmetric cap and no pre-clamp layer, so `apply` stays the single enforcement point.

### 2.3 Topic and kind integration

- **The problem [code].** `SocialState.valid` requires every `edge.topics` key to be in `CampSimulation.TOPICS` (social_state.gd, the `for topic` loop in `valid`). The v7 kind-5 key format must be `talk:`+64 hex. Adding new topics to `CampSimulation.TOPICS` would change v1–v8 UI and journal semantics, which 5D explicitly forbade.
- **Proposal.** `SocialState.valid` gains an optional `topics: Dictionary = CampSimulation.TOPICS` parameter. The codec passes `CampSimulation.TOPICS` merged with `SocialExchange.TOPICS` only for v≥9. A v≤8 save validates byte-for-byte as today.
- New acts record **one** kind-5 participant memory per act through `_remember`, with the existing `talk:`+sha256 key format and a v9 topic id. This keeps the 5C talk evidence, the 5D `dialogue` first cue (`TribalDynamics.observed` → `first(...,"dialogue")`) and the receipt filter.
- **Conflict [code].** `remember` always applies the weighted `BASE[5]` vector `[5,0,0,12]` for a new topic that day (social_state.gd L55–89). The design replaces that vector per intent for v9 rows (SPEC §3.1, `check_in` [3,0,0,8], ...).
- **Proposal.** Add an optional `delta_override: Array = []` to `SocialState.remember`, used only by v9 callers. When it is non-empty it replaces `weighted(kind, …)`, and still passes through `apply` under the **same daily caps**, topic-per-day and receipt rules. v7 and v8 callers pass nothing, so behaviour is byte-identical.
- No new caps or matrices, apart from the v9 hearsay and negative budgets in §2.2.

---

## 3. Determinism

### 3.1 RNG streams [code]

- **Season RNG.** `rng` (season_simulation.gd L34) is serialized as `seed` and `rng_state` (snapshot L316, restore L345). It is consumed by `CampSimulation.schedule`, `arrived` and `LivingCampRules.choose`, and by the water-mode draw (L152). 5D added **no** season RNG draws (5D SPEC decisions: "Work preference is +0.20 ... with no extra season RNG"). The integration test asserts exact v7 equality when nothing is issued (tribal_integration_test.gd: "objective drift absent without requests").
- **5E rule.** Zero additional season `rng` draws. Any variation in replies, stance or initiative uses a **stateless keyed hash**: `sha256_text(str(rng.seed)+":"+act_id+":"+purpose).left(8).hex_to_int()`. This follows the 5D proposal ("hashed season seed/day/actor/attempt (separate from season RNG)") and the legacy keyed FNV-1a stream in `ConversationResolver.js` L30–33, seeded `seed:actionId` at L258.
- Same inputs give the same output, and rendering, Back or reload can never reroll.
- Presentation-only ids (`GameStateData.new_id`, crypto random) remain command ids only. They are never used as resolver input except as a receipt key.

### 3.2 Ordering

- Iterate `roster` (canonical order, preserved on restore: season_simulation.gd L339 comment) or **sorted** keys.
- `SaveCodec.encode` sorts keys for configured seasons (save_codec.gd L16, `sort_keys = ruleset==configured`). So a restored Dictionary's order differs from live insertion order. Any order-dependent effect over `intentions`, `recency` or `exchanges` must therefore iterate roster order. The M1 test "continued == restored" catches violations. This is the existing pattern in tribal_integration_test.gd, which compares the JSON of a restored and a continued snapshot.

### 3.3 Tick integration

- **NPC initiative** runs inside the per-actor loop at the semantic boundary (L137–139). It uses a bounded cadence, at most one evaluation per NPC per N ticks. N=240 [est], mirroring the 5D per-requester attempt spacing of 240 ticks (`practical_request`: `tick-attempt.tick<240`).
- It evaluates at most 6 candidates (SPEC §5.1: 4 relationship-relevant plus up to 2 physically nearby unfamiliar), with no extra weight for the human.
- **NPC↔NPC exchanges** follow the design: 2–4 beats, at most 2 concurrent per tribe.
  - They open at the boundary and persist in `exchanges` with `last_beat`.
  - Each subsequent beat resolves in the post-loop block at a deterministic spacing: proposed 8 ticks [est], the existing encounter cadence.
  - Participants are frozen for scheduling, the way `CampSimulation.schedule` freezes conversation targets, and are excluded from witnessing (`_social_available`).
  - The exchange is saved, so continuation equals restore.
  - No exchange persists across dawn (acceptance CM5).
- **Expiry** of intentions, invitations and stale exchanges happens in the post-loop block next to `TribalDynamics.expire` (L167–169), before `_encounters` on `tick%8==0`.
- **Player acts** resolve in `command()` between ticks, exactly like today's talk commands.

### 3.4 Command fencing

- **Today [code].** `talk.practical` requires `request.expected_revision == revision` (L228). `revision` increments on every tick (L77) and on every command. Today this works only because the overlay pauses the simulation (game_app.gd L165), and `suggest_practical` reads the view and submits in the same frame (camp.gd L466–469).
- **With any running conversation clock** (§8), a multi-step selection (category → subject → confirm) would go stale. The v9 fence is therefore `token`, a per-exchange value issued at `talk.begin` from `issued`, plus `step`, a monotonic per-exchange beat counter, plus a fresh `_direct_presence` check at resolution.
- **Durable replay fence.** Act ids come from `issued`, which is monotonic, saved and checked by `monotonic()`. This is needed because `_receipts` is transient and lost on reload. The 5D lesson was not to reuse the v7 Bloom filter for unrelated ids (5D SPEC C).

### 3.5 Reload semantics

- Every act commits its effects atomically in `command()`. Reload or autosave mid-conversation can never double-apply, because the receipt id is already issued and validated.
- Open choice: restore the human's `exchanges` record so the overlay reopens on reload, or end it as `interrupted` on restore, so reload returns to camp. **Recommendation: end on restore for M2.** This matches `CampSimulation.conversations` not being saved, and it is simpler. NPC↔NPC exchanges are saved and continue.
- NPC invitations and intentions **must** be saved. They change future NPC behaviour, and "continued == restored" must hold.

---

## 4. Knowledge and privacy enforcement

### 4.1 Rules

1. **The resolver sees only the speaker's view.** `SocialExchange.resolve` is static and receives an explicit `KnowledgeView` built by `SeasonSimulation`. The view contains:
   - the speaker's own `SocialState.owners[speaker]` edges and memories (deep copy);
   - `TribalDynamics.pairs[speaker]` plus derived `roles(speaker, s, day)`;
   - the speaker's v9 claims and history;
   - the speaker's own `LivingCampRules.profile(attributes)` and condition;
   - the listener's identity only.

   It never receives `roster[*].attributes` of others, other owners' buckets, `conditions` of others, `_profiles` of others, objective `gathering_state` or `water_state` statistics, or the sources of other owners' first impressions.
2. **NPCs act only on owned knowledge.** Initiative targeting uses the actor's own pair evidence and recency. Locating a listener follows the legacy `locate()` principle (NpcInitiative.js: actual co-presence or the actor's own sightings; "remote live coordinates are not a planning source"). In Godot, the only presence predicates are `_direct_presence` (L750) and the trusted `dynamics_observer`. Abstract camps use `_social_occupied_anchor` and `SocialVisibility.clear`, never route destinations.
3. **Reads and hearsay are attributed claims.** When A tells B "C has been hauling wood", the claim is generated only if `roles(A,C)` is non-empty. B stores `{speaker:A, subject:C, claim:"material_provider", source:"hearsay"}`. The claim **never** increments B's firsthand `TribalDynamics` counts or roles, which are derived only from firsthand `count()`. That keeps the 5D roles honest. 5E claims are one hop; relay and per-hop distortion are a reserved extension (SPEC Appendix A).
4. **No hidden values in UI.** `conversation_view` returns only:
   - the owner's history rows (`with`, `act`, `resp`, `tick`);
   - the owner's own claims and sightings, with source-chip provenance only (SPEC §7.5: "You saw this", "X told you"; never confidence numbers);
   - pending invitation (`actor` and spoken opener id);
   - available act ids.

   It never returns scores, willingness, influence, motive, intention ids, global ids or other owners' records. `SocialState.projection` already strips `key` (L91–96); the same rule applies to the v9 projection.
5. **Option availability must not leak.**
   - **Existing leak to fix for v9.** `practical_options` (L771) calls `_practical_feasible(helper,…)`, which runs `GatheringJobs.route` for the **helper**. The button visibility (`show_dialog` L260–261) can therefore reveal the NPC's private route feasibility before it says anything.
   - **v9 rule.** Act availability depends only on the player's knowledge plus public camp facts (tribal stock and water need are public camp state). The NPC's private feasibility is revealed only through its spoken reply ("No useful work available right now", L789).
6. **Identity-keyed replies.** `CampSimulation.REPLIES` (camp_simulation.gd L14–20) maps specific contestant ids to fixed lines. v≤8 must keep it for compatibility. v9 replies come from templates selected by act, stance and the speaker's own profile, never by contestant identity (PROJECT_OVERVIEW: "Do not hardcode outcomes by real contestant identity").
7. **Bystanders (SPEC §6.3): deterministic geometry only, sightings only in 5E.** For each resolved beat, each same-camp, awake, non-participant bystander gets one of two results:
   - **sighting:** a `seen_talking` row (participants, mode, tick, location; no content);
   - **nothing.**

   The result depends on distance (≤ 8 m), LOS and facing. There is no RNG. Overheard and fragment content (SPEC Appendix A) are a reserved extension and are **not** built in 5E.

   Physical camp:
   - Reuse the existing trusted `social_observer` predicate (the `_social_witness` geometry, camp.gd L435–451: 8 m limit, ±70° heading cone with 1.5 m bypass, eye-height rays). A new tier-returning callback is only needed for the Appendix A extension. If M2 finds it cleaner to add a distinct bound callback, it must be bound and cleared exactly like `social_observer` and `dynamics_observer` (local_game_session.gd L46–50, L178–186), so a stale scene can never answer.

   Abstract camps:
   - Use verified occupied anchors plus `SocialVisibility.clear`, as `_social_abstract` does (season_simulation.gd L680–695). Never route destinations.

   Common rules:
   - Participants never learn who saw them (5C: "no observer names returned to actor").
   - A told claim never creates a first impression or familiarity with the subject (SPEC §7.5), and never increments firsthand `TribalDynamics.count`.
   - Hearsay may adjust perceived contribution only through the v9 `hearsay` budget (SPEC §7.3), applied with `SocialState.apply`. It never touches trust in 5E.

### 4.2 Enforcement tests (proposed, M1)

- **Differential privacy test.** Run the resolver twice with identical speaker view but different hidden non-owned state: other owners' scores, a listener's hidden attributes, objective statistics. Assert byte-identical results.
- **Projection test.** Assert `conversation_view` keys against an allowlist. Assert `include_knowledge=false` returns empty. Assert mutating the projection leaves state unchanged (5D P1 pattern).
- **Option-leak test.** The player's act list is identical for two helpers whose only difference is private route feasibility.
- **Bystander sighting test.** Use the FX-TRIO distances {1.0, 3.5, 5.0, 7.0, 8.0, 9.0} m with an occluder. Check physical and abstract parity, the stale-callback denial after rebind, that no content reaches a bystander, and that no witness identity reaches participants.

---

## 5. v9 save schema, migration, recovery and size budget

### 5.1 Current caps and gates [code: persistence/save_codec.gd]

| Constant | Value | Applies to |
| --- | --- | --- |
| `LEGACY_MAX_BYTES` | 1,000,000 | v1–v4 |
| `V5_MAX_BYTES` | 1,250,000 | v5 |
| `MAX_BYTES` | 1,500,000 | v6 |
| `V7_MAX_BYTES` | 2,500,000 | v7 |
| `V8_MAX_BYTES` | 2,750,000 | v8. Also the first raw-length gate (L21) and the native `_read_file` "oversized" gate (local_data_store.gd L42). |

- Envelope: `{payload, sha256}`, `SCHEMA 2` (L4), version gates L39–43, foreign-state guard L62 (`ruleset_version<8 and has("tribal_dynamics")`).
- Two-generation recovery [code]: `LocalSaveProvider.inspect` (L10–39) reads `slot-N-0` and `slot-N-1`, picks the highest valid `save_revision` and reports `recovered`. `_write` (L48–136) writes the **older** generation, verifies by read-back and refuses downgrades (L59–60) and non-monotonic state (L61–128).

### 5.2 Measured v8 sizes

All [run], measured as `SaveCodec.encode(snapshot,1,100).length()` characters. All content is ASCII JSON, so characters ≈ bytes.

| Fixture | Size | Source |
| --- | --- | --- |
| Fresh v8 configured season (2 tribes, 18 contestants) | 296,029 | tribal_storage_test "single bytes" [run]. The audit measurement script also measured 296,029 for 2 tribes and 298,559–298,568 for 3 tribes. |
| v8 after 9000 ticks, physical camp unbound (`advance("tonsai")`, as in the integration test) | 363,924–387,081 | tribal_integration_test [run]; matches [CI] |
| v8 after 9000 ticks, all camps abstract (`advance("")`, more offscreen social evidence) | 416,818–423,469 | audit measurement script [run] |
| Section sizes at 9000 ticks, abstract (escaped) | `social_state` 256,799–264,088; `tribal_dynamics` 29,164–43,082; `gathering_state` 58,751–69,379 | audit measurement script [run] |
| Fixed v7 receipt strings | 306 directed edges × 512 hex = 156,672 characters per save (about 53% of a fresh save) | derived [code: social_state.gd L17] |
| Authentic near-cap v7→v8 fixture | 1,246,025 → 1,246,345 | gathering_test [run]; matches [doc] |
| Conservative v7 extension bound | 974,176 (2 tribes) / 856,708 (3 tribes) | social_test [run] |
| Conservative v8 extension bound | **208,846** | tribal_storage_test [run] |

The 208,846 figure is what the test prints today. CHECKPOINT/SPEC still say 207,550, which is stale after the retained-provenance follow-up. The spec should cite the measured value.

**Current v8 headroom.** 1,500,000 + 974,176 + 208,846 = **2,683,022** against `V8_MAX_BYTES` 2,750,000, leaving **66,978** characters. This is derived from [run] values with the same formula as tribal_storage_test L39. That is too small for any useful v9 extension, so v9 needs its own cap.

### 5.3 v9 extension bound and proposed cap [est, derived]

An estimating script kept outside the repository (the M1 GDScript max-shape test replaces it) builds the §2.2 max shape. It assumes:
- 18 owners and 4-character ids, which is conservative because fixture ids are 1–2 characters;
- max-width integers (tick 1e9, id 4e9) and 17–40-character kind and origin strings;
- 3-hop chains (conservative; 5E itself creates one-hop claims) and up to 7 live exchanges;
- double escaping like tribal_storage_test.

| Shape | Escaped bound | Largest parts |
| --- | --- | --- |
| Larger design-proposal shape: H=24, C=48, SG=24, E=8, R=8 | **461,618** | claims 230,889; history 74,073; sightings 70,617; recent 40,521; recency 26,355 |
| **Recommended: C=24** (H=24, SG=24, E=8, R=8) | **346,274** | claims 115,545 |
| H=32, C=48, SG=32 | 509,714 | |
| Same claim as a positional array instead of a keyed dict | 136 vs 268 characters per claim (about 49% smaller) | Optional compaction; costs readability |

**v9 cap (provisionally approved, OD3).**
- Recommended bounds (C=24): 1,500,000 + 974,176 + 208,846 + 346,274 = **3,029,296**. The larger C=48 shape: 3,144,640.
- Proposal: `V9_MAX_BYTES = 3,250,000` [est]. It covers the recommended bounds with 220,704 margin (and even the C=48 shape with 105,360). The real GDScript max-shape test in M1 must replace this estimate. The owner provisionally approved this cap (OD3).
- v1–v8 caps stay exact. The decode first gate (L21) and `LocalDataStore._read_file` (L42) move to the largest cap. A new gate rejects non-v9 saves above `V8_MAX_BYTES`, mirroring L39.

**Realistic v9 size [est].**
- At most 423,469 + 346,274 ≈ 770K characters per generation with the recommended C=24, as a ceiling (≈ 885K with C=48).
- Six generations (3 slots × 2): up to ≈ 4.6M characters (≈ 5.3M with C=48).
- Real rings hold small integers, so actual sizes will be lower. Over a long season the rings do fill, so plan on the ceiling.

**Storage risk on browsers.**
- 5D measured six 382,854-character generations = 2,297,124 total, with a 12.5 ms localStorage round trip, on **desktop Chromium** [doc].
- Sources conflict on localStorage limits. MDN documents 5 MiB localStorage per origin. WebKit's Safari 17+ origin quota policy (up to 60% of disk) covers storage APIs generally, and WebKit counts localStorage by actual string bytes, so ASCII is about 1 byte per character. Neither is verified on the owner's iPhone.
- A 5 MiB localStorage limit would be **at risk** at the v9 ceiling, more so with the C=48 shape. This is why C=24 is recommended, with optional array compaction as a further lever.
- Theoretical worst case: 6 × 3,250,000 = 19.5M characters, which far exceeds 5 MiB.
- Quota failure already returns `write_failed` and preserves older generations [code L131–133; 5D S3 evidence]. Never promise a Safari quota (5D SPEC E).
- **Required in M3:** measure the actual iPhone Safari localStorage capacity and failure behaviour. This stays OUTSTANDING until the owner runs it.

### 5.4 Migration v8→v9 (stepwise)

- **`upgrade_exchange()`.** Runs only if `ruleset_version==8`. It sets `social_exchange = SocialExchange.initial(roster,tick)` (empty history, claims, intentions and recency, `issued=0`) and then `ruleset_version=9`.
- **No fabricated history.** Existing journal records (`talk.respond` replies, ≤500 per person) and v7 kind-5 memories stay where they are and remain readable. They are **not** copied into v9 history, so no conversation is invented and no score is reapplied (the 5D migration principle). No claims, sightings, intentions or first impressions are fabricated (design SP1).
- **Chain.** `restore` keeps the chain `…→upgrade_social(6→7)→upgrade_dynamics(7→8)→upgrade_exchange(8→9)` under `target_version` gates. Historical explicit APIs keep their defaults (`restore(..., target_version := 7)`, L331) so existing assertions stay valid.
- **Codec.**
  - Accept `ruleset_version 9` in the list on L43.
  - Add a foreign guard `ruleset_version<9 and has("social_exchange") → false`.
  - Add `SocialExchange.valid(state.social_exchange, roster, tick, day)` with strict shape, id-range, `issued` and bounds checks, after the v8 checks (L207–222).
  - Pass the v9 topic allowlist to `SocialState.valid` (§2.3).
- **Local monotonic guard.** v≥9 requires `SocialExchange.monotonic(previous, next)`: `issued` is non-decreasing, history sequences are non-decreasing, and terminal intentions are immutable. The existing v≤8 checks (L61–128) are unchanged. Downgrade is refused by the existing `ruleset_version <` check (L59–60).
- **Two-generation recovery.** No change in mechanism. Tests must show:
  - a corrupt newest v9 generation falls back to the previous valid generation, which may be v8 or v9;
  - a v8 previous generation upgrades on load;
  - a v9 save is `unsupported` for an older build (schema and version gate).
- **Cloud.** `SurvivorCloudSaveService.supports_state` accepts only `ruleset_version == 1` (cloud_save_service.gd L307–308). v9 stays local-only, with no SQL or remote change. RemoteGameSession is untouched.

---

## 6. Performance on iPhone Safari Web

### 6.1 Budgets [doc: TECHNICAL_DESIGN "Delivery, performance and native platform"]

- Full 60 FPS (16.7 ms per frame) and Economy 30 FPS (33.3 ms per frame), with 6 active rigs and 18 simulated contestants.
- Reserve about 1 ms of a frame for a four-step simulation catch-up (`LocalGameSession.MAX_STEPS = 4`, local_game_session.gd L4).
- The simulation runs 4 ticks per real second (`TICK_SECONDS = .25`). Each tick is 30 game seconds (`LivingCampRules.STEP_SECONDS`).

### 6.2 Measured CPU (desktop headless on this box; not iPhone)

| Measure | Value | Source |
| --- | --- | --- |
| v1 foundation, 18 contestants | 41.28 µs/tick [CI]; 48.62 [run] | foundation_test |
| v7 9000-tick mean | 435–498 µs/tick | social_events_test and tribal_integration_test [run] |
| v8 9000-tick mean | 659–734 µs/tick (integration) [run]; 613–759 (audit abstract/physical script) [run] | |
| v8 worst single tick in 9000 | **11.3–24.7 ms** | audit script [run]. Cause not profiled; candidates are dawn (`CampGathering.dawn`), `_encounters` on `tick%8`, or the first-call or allocation warm-up. |
| Strict v8 decode of one ~420K save | 57–69 ms | audit script [run] |
| Six native generation writes plus reads | 1,079,663 µs | tribal_storage_test [run] |

Implications:
- The v8 mean × 4-step catch-up ≈ 2.5–3.0 ms on desktop already **exceeds the 1 ms reserve**. That reserve was set "during this technical phase". iPhone WASM single-thread is expected to be slower [est, unmeasured].
- **5E budget proposal:** ≤ +10% mean tick cost over v8 on the same 9000-tick fixtures, with paired measurement as 5D did. The 5E PR must not add new >5 ms single-tick spikes. Root-causing the existing spikes is a recommended M3 profiling item, not 5E scope creep.
- **Autosave hitch [derived].** `_save` runs every 30 s (`AUTOSAVE_SECONDS`, game_app.gd L5, L168–170). It calls `LocalSaveProvider._write`: `inspect` decodes up to 2 generations, then encode, then decode-verify (L132), then read-back. That is about 3 strict decodes × ~60 ms ≈ 180+ ms synchronous on desktop.
  - v9 validation adds to this. GameApp already records `_save_usec` (L41, L559) and exposes it to the review state (L206). **M3 must report `save_usec` on iPhone.**
  - Caching the last validated generation is a possible later optimisation, out of 5E scope unless measured necessary.

### 6.3 Initiative and resolver cost model [est]

- **Initiative.** At most 1 evaluation per NPC per 240 ticks × ≤6 candidates. For 16 NPCs that is about 0.4 candidate scans per tick. Each scan is Dictionary reads of the owner's edge and pair rows. This is negligible next to the 600–750 µs tick, but it must be measured.
- **Bystanders.** Per beat, at most (tribe size − 2) bystanders, so ≤7. Each costs ≤2 eye rays (the `_social_witness` pattern), with distance pruning before rays.
  - Worst case: ≤ (1 human + 2×tribes NPC↔NPC) live exchanges, each beating at most every 8 ticks, gives ≤ about 7×7×2/8 ≈ 12 rays per tick in the loaded camp [est].
  - Abstract camps use table lookups only (`SocialVisibility.PAIRS`).
- **No all-pairs per tick or per frame.** Same rule as 5D D and the legacy design ("no per-frame all-pairs loops").
- **Resolver per act.** O(knowledge view size). Building the view deep-copies ≤96 memories, ≤17 pair rows, ≤24 claims and ≤24 history rows. Build it only at resolution, never per frame.
- **Allocations.** Do not deep-copy the whole `social_state` per act. Pass sub-dictionaries read-only and copy only the outgoing projection. Avoid string building in loops (history stores ids).

### 6.4 UI cost [code]

- `hud.refresh()` runs every 0.35 s (camp.gd L328–332). It calls `session.view("tonsai")`, and camp.gd L337–338 makes another `view` call. Each `project()` deep-copies the controlled person's journal (≤500 records), `social_memory` (≤96), `first_meetings` and `practical_memory`.
- **5E must not add the transcript or history to `project()`.** Use `conversation_view()`, called only on `resolved` events and overlay open.
- **Transcript.** A fixed pool of ≤12 Label rows inside the existing `talk_scroll`, recycled, with no per-message node creation. The current overlay already has 280 px minimum height and safe-area layout (`_layout` L143–173).
- **Consent strip.** At most 3 buttons, created once and hidden or shown, like `practical_buttons`.

### 6.5 Memory [est]

The extension is ≤346,274 escaped characters with the recommended C=24 (≤461,618 with C=48; §5.3) [est, derived]. As Godot Dictionaries in memory, expect a few times that (unmeasured). This is small against the single-threaded Web heap, but M3 should record browser heap before and after, using the existing diagnostics (`diagnostics/mobile_benchmark.gd`, `benchmark_test` "16 scenarios" [CI]).

---

## 7. SurvivorIsland2025 → Godot mapping (port / adapt / drop)

Legacy files at `cf894e57`, with line counts from `wc -l`: ConversationSystem.js 2858, ConversationResolver.js 2360, ConversationView.js 1075, NpcInitiative.js 1397, NpcNegotiation.js 464, SocialMemorySystem.js 1476, ConversationActionCatalog.js 544, ConversationActionHandlers.js 70, ConversationCharacter.js 55, CampKnowledge.js 74, CampActivitySystem.js 752, CampInteractionSystem.js 218.

| Legacy element | Decision | Godot target and reason |
| --- | --- | --- |
| **Ownership split** (catalog ≠ resolver ≠ view; ARCHITECTURE.md "Ownership") | **Port** | Catalog const → `SocialExchange.resolve` → hud. Keeps presentation and state separate (AGENTS.md). |
| **ConversationActionCatalog**: 74 capabilities, 6 categories (Connect, Read the Game, Make a Move, Relationships, Idols & Advantages, Talk About Someone), 9 person-read angles | **Adapt (subset)** | 5E ships Connect (check-in, share, encourage/thank), Read (camp mood, "who's been working", from owned roles only), Relationships (first-contact intro, follow-up on owned history), and the existing practical request. Drop Move, Idols and vote angles until 5G/5H/7 (LEGACY_2025_MIGRATION 5E: "No 74-action big-bang"). The exact act list is SPEC §2.3. |
| **ConversationActionHandlers**: handler-registry coverage validation | **Port** | Static test: every catalog act has a handler and every handler is reachable. A cheap guard for expandability. |
| **ConversationResolver**: one utterance → reactions, effects, follow-ups, durable receipts; keyed FNV seeded by `seed:actionId` (L30–33, L258) | **Adapt** | `talk.act` plus a static resolver. Keyed sha256 hash (§3.1). Receipts use the monotonic `issued`. Effects only via SocialState and TribalDynamics. Drop the 2.3k-line strategic branches. |
| **Semantic action fields** (speaker, actual listeners, subject, proposition, truth mode, source, conditions, secrecy) | **Adapt (minimal)** | 5E record: speaker, listener, act, subject, stance, source. Keep `source` and `conditions` slots in the schema version for 5G. Truth mode and deception are deferred (5D scope exclusions). |
| **ConversationCharacter**: style string matching ("social genius", "power", "shadow", ...) plus ratings | **Adapt / drop style** | Derive from existing catalog ratings through `LivingCampRules.rating`: `connections`, `likeability`, `honesty`, `risk`, `aggression`, `paratend` and `leader` exist in the catalog GROUPS (application/selection/catalog.gd L8–20), with neutral 5 when missing. Drop `gameplayStyle` archetype strings, which are identity-like labels; the project rule is personality influences conduct, not identity. |
| **SocialMemorySystem / CampKnowledge**: claims, source chains, credibility, owner projection; history ≤100 per owner, obligations ≤80 | **Adapt (bounded)** | v9 `claims` (C=24) with one-hop told claims and corroboration (SPEC §7.3; the chain field is sized for 3 hops so the relay extension needs no schema change), plus `sightings`, `expectations` and `history` (H=24). Owner projection only. Fabrication and contradiction resolution are deferred to 5G. Smaller bounds than legacy fit the iPhone save budget (§5.3). |
| **NpcInitiative lifecycle**: identified → seeking → travel/wait → invitation/meeting → conversation → resolved / follow-up / abandoned / expired; one active intention per NPC; history ≤80, trace ≤500, recency 240; ≤6 listeners evaluated per boundary | **Port lifecycle, adapt bounds** | One active intention per NPC, R=8 terminal summaries, no trace in saves (diagnostics only), ≤6 candidates (SPEC §5.1), evaluated at the 5D semantic boundary. Candidate scores are derived, not saved (legacy: "Candidate scores are derived and are not saved"). |
| **`locate()`**: co-presence or own sightings in the last 900 s; at most 2 search locations and 3 attempts | **Adapt** | Presence = `_direct_presence`. Abstract camps use verified occupied anchors. "Own sighting" = the actor's own memory or encounter rows. Bounded attempts (3 [est]), with no remote tracking. |
| **Invitation card**: inline, non-modal; Talk now / Give me a minute / Not right now (plus a rude variant); no hijack of an existing conversation or travel; the old 1.8 s auto-accept timer removed | **Adapt** | `talk.invite_reply` command plus a hud consent strip. Never auto-open the dialog. Three actions: Talk now / Later / Brush off (SPEC §5.5). Later keeps the intention (free or small capped cost); Brush off costs more; both go through `SocialState.apply` under the existing per-dimension caps. |
| **NpcNegotiation**: counterproposals (≤2 changes), 5–6 rounds, conditional promises, withdrawal | **Drop for 5E / schema slot only** | Strategic negotiation is 5G (PHASE_5_ROADMAP). 5E keeps a single follow-up question and answer and a bounded step counter. |
| **Strategic objectives / delegation / tasks** | **Drop (5G)** | LEGACY_2025_MIGRATION 5G row. |
| **Overhearing** (CampInteractionSystem fragments vs intelligible; legacy `overhearingChance` used `Math.random()`) | **Drop RNG; sightings only in 5E** | SPEC §6.3 deterministic sightings through the existing trusted observer (physical) and `SocialVisibility` (abstract). The overheard/fragment tiers are a reserved extension (SPEC Appendix A). No RNG. |
| **Groups** (multi-listener utterances) | **Drop (defer)** | 5E is exactly 2 participants (SPEC §6.1). Participants stay an array for later groups. |
| **Conversation time cost** (`finishConversation`: `clamp((strategy?180:90)+turns*30, 90, 420)` game seconds; post-immunity `scrambleConversationSeconds` ≤480 s; CampActivitySystem.js L640–648, ScrambleTime.js) | **Adapt (as the accessible clock mode)** | In Godot terms that is 3–14 ticks per conversation (30 s per tick). The design proposes 20 ticks per beat for the charged pause (§8). |
| **Physical reservation of both participants / paired travel / no teleport** | **Port** | `talk.begin` already interrupts both and cancels gathering (L208–227). NPC↔NPC uses persisted `exchanges`. The approach to the player uses existing npc.gd navigation. |
| **Save/load**: additive initiative payload; legacy migrates only if no new state; JSON replay preserves pending consent and rounds | **Port principle** | Additive `social_exchange` v9. Stepwise upgrade. Continued == restored test. |
| **DOM/ConversationView** (categories, subject pickers, Back navigation) | **Adapt (UI spec owns it)** | Godot Controls in the existing overlay. 2–4 contextual suggestions above a small category row (legacy "Player interface"). Exact layout follows UI_UX.md. |

---

## 8. Clock during conversations

### 8.1 What the code does today [code]

- **The simulation pauses during any player conversation.**
  - GameApp: `session.set_paused(... or is_instance_valid(locations.camp.partner), ...)` (game_app.gd L165).
  - Standalone camp: `local_host.set_paused(is_instance_valid(partner), ...)` (camp.gd L309).
  - `LocalGameSession.step` returns early while paused and clears encounter samples (L31–34).
- **Pausing has side effects.** `set_paused(true)`:
  - clears **all** `gathering_state.actions` and `routes`, for every actor in every camp (local_game_session.gd L110–112);
  - clears encounter samples (L113).

  So opening a dialogue today cancels every in-flight NPC gathering route, offscreen camps included.
- While paused, `submit` rejects `camp.*` and `gather.*` (L20). It allows `talk.practical` only with `practical_dialogue` (L21).
- `talk.begin` interrupts both participants and cancels their gathering (season_simulation.gd L208–227). Any NPC that is a conversation target has its schedule deadline extended each tick (camp_simulation.gd L86–88).

### 8.2 Scale of time (derived from constants)

- 1 tick = 0.25 real seconds = 30 game seconds, so time is compressed 120×.
- One game day = 86,400 / 30 = 2,880 ticks = 12 real minutes (`LivingCampRules.calendar`).
- Awake condition drain per real minute of running clock (RATES ÷ 120 per tick ÷ SCALE 7200):
  - hydration −4 points;
  - energy −3 points;
  - nutrition −2 points.
- 5D agreement deadline: 240 ticks = 60 real seconds = 2 game hours (`accept`, tribal_dynamics.gd L182).
- At full rate, a 60-second read costs 2 game hours. That is about 17–80× the legacy conversation cost of 90–420 game seconds.

### 8.3 Options and the unified mode names

Mode names and policies are the package-wide set from SPEC §11. The older option letters (A–D) used in earlier analysis map as follows: A = Full pause, B = Live, C = Relaxed, D = Held.

| Mode | Simulation consequences | Determinism | Gameplay / accessibility |
| --- | --- | --- | --- |
| **Full pause (today; v1–v8 only)** | None while open, except the existing global gathering-route wipe and encounter-sample clear. Nothing happens around the player, so no bystanders, approaches or NPC↔NPC talk. | Trivial. | Best for reading, but talk is free (a farming exploit). Contradicts the owner's lean and the shared-presence goal. |
| **Live, k=1** (v9 option) | Everything continues: agreements expire mid-talk (240 ticks = 60 real s), conditions drain (partner too, which needs an NPC "excuse me" end path), NPCs work, approach and talk, bystander checks run per beat, autosave fires mid-conversation (game_app.gd L168), and the `expected_revision` fence breaks (§3.4). | Per-tick determinism unchanged. Which tick a beat lands on depends on real time, as with every command today. | Most authentic. Reading cost at 120× compression is a 2 game-hour penalty per real minute. Mitigated by ≤ 6 player beats, short lines, and a realistic design target of 60–100 real seconds per full chat (SPEC §11.2). |
| **Relaxed, k=¼** (v9 provisional default, OD1) | Same kinds of consequences as Live at a quarter of the rate: 60 real s = 60 ticks = 30 game minutes. The loaded scene still animates at 1×, so physically walking NPCs arrive "early" in game time. That is cosmetic, because arrival is scene-reported (`observe_travel`, L172) and tick-independent. | Unchanged. The rate lives only in `LocalGameSession`, never in saves or `SeasonSimulation`. | Bounded, predictable cost. Still depends on reading speed. |
| **Held: paused between beats + fixed charge per beat** (accessible mode: 20 ticks = 10 game minutes per beat; legacy post-immunity style) | The world holds while the player reads. After each resolved beat, the clock runs 20 ticks at the normal 1× rate (5 real s) or drains at ≤ 4 steps per frame. Bystander checks still run per beat. A pending invitation holds the clock with no lapse. | Deterministic given the beat sequence; the charge is a constant per beat. | Reading-speed independent, keeps opportunity cost. Best accessible mode. |

**Technical pricing.** All modes are one policy object `{k, charge_per_beat}` in `LocalGameSession`:
- Full pause = {0, 0};
- Live = {1, 0};
- Relaxed = {¼, 0};
- Held = {0, 20}.

`step()` multiplies elapsed time by `k` before the accumulator. A resolved beat adds `charge_per_beat` ticks of debt, drained through the same `MAX_STEPS`-clamped loop. Cost is a few lines plus tests, with no save impact. Price is cheap for every mode; the expensive part is common to Live, Relaxed and Held: decoupling from `set_paused` and fixing the fence (§8.4).

### 8.4 Decision (OD1)

- **All three modes are offered in v9: Relaxed (×¼) is the provisional default, then Live, then Held** (accessible, action-based: paused between beats with a fixed per-beat charge). Keep full pause **exactly for v1–v8** (acceptance TM1): gate the policy change on `ruleset_version>=9` in game_app.gd L165 and camp.gd L309.
- Held keeps an opportunity cost, so talk is never free (SPEC §11).
- **Centralize timing parameters** (`k` per mode, per-beat charge, invitation lapse, beat spacing) in one tuning file so they can be adjusted after playtesting.
- Store the preference in `PlayerProfile` preferences, as for existing camera and steering preferences (`remember_preference`, camp.gd L220), not in season state. It is unavailable in multiplayer (RemoteGameSession keeps running).
- **Required technical changes for Live, Relaxed and Held:**
  1. Split "dialogue" from "suspended/paused". In v9 the overlay must not call `set_paused(true)`, which avoids the global gathering wipe (local_game_session.gd L110–112). Add `LocalGameSession.set_conversation_policy(k, charge)`. App suspension (`_suspend`, game_app.gd L139–160) still fully pauses.
  2. Replace the global `expected_revision` fence with the per-exchange `token`/`step` (§3.4).
  3. Add an NPC-side `leave` at the existing urgent thresholds (`energy|hydration < 25*SCALE`, season_simulation.gd L58; SPEC §4.2 `leave`).
  4. Initiative never interrupts an open conversation. An invitation for a busy human waits (SPEC §5.5; legacy "a second arriving NPC waits").
  5. Autosave mid-conversation is safe because beats are atomic (§3.5). Under Held, pending charge debt is runtime-only and dropped on reload [est; a question for M2 is whether it should instead be saved].
  6. Show the clock and the pace in the overlay (UI_UX.md C6; UI_UX.md "clearly bounded time behavior").
- **Determinism.** No mode changes per-tick results. The determinism contract stays "same snapshot + same ordered commands at the same ticks → identical JSON" (acceptance TM4).
- **Still open (UI, not an owner blocker):** whether the pace preference is surfaced at first run (UI_UX.md §7.4).

---

## 9. Milestones

Milestones M1 (pure state, resolver, v9 persistence, privacy), M2 (player conversation, sightings, clock policy) and M3 (NPC initiative, integration, evidence) are specified in [MILESTONES.md](MILESTONES.md), including the acceptance-ID mapping. Normal local GameApp stays on v8 until the M3 gates pass **and** the owner explicitly authorizes v9 (OD4). v9 is exercised only through the test pathway.

## 10. Test plan

New focused suites. Names are proposals; all go in `ci/test-simulation.sh` or `ci/build-tonsai.sh` allowlists.

| Suite | Kind | Covers |
| --- | --- | --- |
| `exchange_state_test.gd` | sim, M1 | Initial shape. Strict `valid` rejection of malformed owner/subject/act/tick/day/id/status/bounds. `monotonic`: `issued` regress, history regress, terminal intention mutation. Catalog↔handler coverage. |
| `exchange_resolver_test.gd` | sim, M1 | Same inputs give the same output. Keyed hash with no season `rng` draw (`rng_state` unchanged). Effects only via `SocialState.apply` within daily caps (repeat acts saturate). First `dialogue` cue only once. Claims never increment firsthand counts. |
| `exchange_privacy_test.gd` | sim, M1 | Differential privacy (hidden-state perturbation gives an identical result). `conversation_view` key allowlist. `include_knowledge=false` is empty. Copy-mutation safety. Option-leak (helper feasibility not visible). |
| `exchange_storage_test.gd` | sim, M1/M3 | Max-shape escaped bound vs `V9_MAX_BYTES` (tribal_storage_test pattern). Three slots × two generations write/read. Write failure preserves the old generation. v8 prior generation plus corrupt v9 newest recovers. v9 is `unsupported` for older-version decode. Near-cap authentic v8→v9 readback (the gathering_test headroom method). |
| `exchange_migration_test.gd` | sim, M1 | v8→v9 keeps every v8 field byte-identical. No history or claims fabricated from journals or kind-5 memories. v1–v8 explicit APIs unchanged. Foreign `social_exchange` in v≤8 rejected. |
| `exchange_integration_test.gd` | sim, M3 | Six seeds × 9000 ticks, paired v8/v9. JSON "continued == restored" at the same checkpoints as tribal_integration_test (ticks 0, 100, 2639, 2879, 5759, 8999). No-act runs give identical objective state and RNG. Distribution report. Tick-cost report. |
| `exchange_bystander_test.gd` | sim + Tonsai, M2 | FX-TRIO distance and occluder sighting rule, physical and abstract parity, no RNG, no witness identity to participants, stale callback denied after rebind, told claims and sightings create no first impression. |
| `exchange_initiative_test.gd` | sim, M3 | One active intention per NPC. Cadence and candidate bounds. No distant or traveling target. No interrupt of gathering, carrying, rest, urgent needs or another conversation. Invitation Later, Brush off and lapse with the bounded costs of SPEC §3.1 (per-dimension caps hold). Exchange participants are excluded from witnessing. Save in every stage then continue. |
| `exchange_physical_test.gd` | Tonsai, M2/M3 | Direct presence from `_dynamics_witness`, scene rebind clears transient state, approach uses real navigation (no teleport). |
| `exchange_ui_test.gd` | Tonsai `--fixed-fps 60`, M2/M3 | Real overlay: acts, transcript, consent strip, Back to camp, clock rate vs preference, no hidden values in any Label, autosave and reload mid-talk. |

- **Fixtures:** reuse `tests/opening_fixture.gd` (public technical catalog) and the existing authored Tonsai camp. Implement the ACCEPTANCE.md fixtures FX-PAIR, FX-TRIO, FX-HELP, FX-CHAIN, FX-HUMAN, FX-NAMESWAP and FX-OFFSCREEN on the production `SeasonSimulation` API. No new art and no private catalog.
- **Determinism checks in every sim suite:** compare `rng_state`, and compare JSON of restored vs continued snapshots.

---

## 11. Regression requirements

The exact required check counts for every existing simulation, Tonsai and other workflow suite, and the rules for changing them, are in [ACCEPTANCE.md](ACCEPTANCE.md) §7 (single source). The measured v8 bound (208,846) and gathering count (13055) supersede the stale values in earlier phase documents (CHECKPOINT.md follow-ups).

---

## 12. Owner acceptance

- **Owner iPhone acceptance for 5A, 5B.1, 5B.2, 5B.3, 5C, 5D and 5E is OUTSTANDING.** Headless or desktop evidence here is not device acceptance (AGENTS.md).
- 5E device steps (proposed):
  - movement and orbit in both steering modes, before and after a conversation;
  - landscape safe-area overlay with transcript scroll;
  - clock behaviour in each offered pace mode;
  - NPC invitation consent: Talk now, Later, Brush off;
  - visible NPC↔NPC talk;
  - save, reopen and suspend mid-conversation;
  - autosave hitch (`save_usec`) and storage capacity in Safari;
  - no score or hidden-state leaks.

---

## 13. Open risks

1. **Tick budget.** The v8 mean (≈ 0.6–0.76 ms desktop) × 4 catch-up steps already exceeds the 1 ms reserve. Worst single ticks reach 11–25 ms (desktop, cause unprofiled). 5E adds cost on top; iPhone numbers are unknown.
2. **Autosave hitch.** About 3 strict decodes per write at ~60 ms each on desktop, every 30 s, and v9 validation adds to it. It must be measured on iPhone.
3. **Browser storage.** With the recommended bounds (C = 24) the v9 ceiling is about 4.6M characters across 6 generations; with the larger 48-claim shape about 5.3M [est, §5.3]. The theoretical cap total is 6 × 3,250,000 = 19.5M. localStorage limits on iOS Safari are unverified, and sources conflict.
4. **Clock change side effects.** Leaving `set_paused` for dialogue touches GameApp and the camp loop, and must not regress the gathering guard or physical-presence wipes on real suspension. The revision fence must change.
5. **Existing option leak.** `practical_options` exposes helper feasibility before the helper speaks. Fixing it in v9 changes 5D button visibility (keep v8 behaviour on v8).
6. **Identity-keyed replies.** `CampSimulation.REPLIES` uses contestant ids; v9 must not extend that pattern (templates replace it in v9).
7. **Stale documentation counts.** The v8 bound is 208,846 today vs 207,550 in the 5D CHECKPOINT/SPEC. Gathering is 13055 vs 13052 in VALIDATION. This package cites measured values and lists the stale ones as a follow-up (CHECKPOINT.md) without editing earlier phase documents.
8. **Bystander geometry cost and correctness.** Per-beat ray checks are cheap by count (§6.3). Because 5E reuses the existing `social_observer` geometry, the remaining risk is physical/abstract parity at the 8 m edge and rebind safety.
9. **Realistic conversation length.** Reading time makes a full chat 60–100 real seconds, not 20–40 (UI_UX.md §7.1). At the Relaxed default that is about 3.5 % of a 12-real-minute game day (about 14 % at Live). Playtesting tunes it through the central timing parameters (OD1).
10. **Initiative frequency without a cap (OD6).** With no hard daily maximum, an unlucky combination of motives could produce intrusive bursts. Mitigation: individual context-sensitive cooldowns, rejection memory, one active invitation, and multi-seed distribution reports (M3) that must show both the 3–4/day target and legitimate low-activity days.

### Reconciled differences (resolved as recommendations; see SPEC §13 and OWNER_DECISIONS.md)

- Claims bound: **24** (the design proposal of 48 doubled the save bound; one-hop claims need no more).
- Negative deltas: the **existing per-dimension** `CAPS [25,15,45,40]` negative budgets, no new symmetric cap and no pre-clamp.
- Accessible mode: **Held** (20 ticks per beat), not plain pause.
- Initiative milestone: **M3**.
- Approach card: **Talk now / Later / Brush off**.
- Overhearing: **sightings only**, extension reserved.

### Questions remaining for implementation (not owner decisions)

- Whether the Held-mode charge debt should be saved across reload (recommended: runtime-only for M2).
- Transcript length (≤ 12 recycled rows proposed; the UI pools 6 choice rows).
- Clock display and pace preference placement inside the overlay (UI_UX.md C6, §7.4).
- Reload mid-conversation: recommended not to reopen (end as `interrupted`).

### Owner decisions

OD1–OD14 were decided in the final owner directive (Dec 1, 2026); see [OWNER_DECISIONS.md](OWNER_DECISIONS.md). Still open for the owner: explicit authorization to activate v9 for normal play after M3 (OD4), the OD12 device-dependent UI items, and owner iPhone acceptance (OD14, OUTSTANDING).

---

## 14. Implementation defaults for the open SPEC §15 items

These are engineering defaults chosen so M1–M3 can proceed. None blocks the architecture; each is a single centralized value or table that playtesting, the seed-matrix reports or a later phase can change without code changes elsewhere.

**1. Numeric tuning (SPEC §15.1, OD1, OD6).** Every conversation and initiative timing value lives in one file, `simulation/conversation_tuning.gd` (`ConversationTuning`), never in saves. Defaults:

| Parameter | Default | Note |
| --- | --- | --- |
| Clock modes | Relaxed `k=0.25` (default), Live `k=1`, Held `k=0` + 20 ticks per beat | OD1 |
| Player beats per exchange | 6 | then the NPC wraps up |
| NPC↔NPC beats | 2–4 | M3 |
| Beat spacing (NPC↔NPC) | 8 ticks | existing encounter cadence |
| Invitation lapse | 80 ticks (≈ 20 real s); none in Held | SPEC §5.5 |
| Approach target | 3–4 meaningful NPC→player approaches per ordinary camp day | balancing target, **no maximum** (OD6) |
| Initiative evaluation | ≤ 1 per NPC per 240 ticks, ≤ 6 candidates | M3 |
| Individual pair cooldown | 480 ticks, scaled per NPC by social drive (×1.5 low → ×0.6 high) and motive; fresh evidence or urgency bypasses | M3 (NI10) |
| Rejection dampening | −150 willingness per Later/lapse/Brush off for that NPC→person and motive family, recovering over days, faster for high social drive | M3 (NI11) |
| Connect same-day decay | 100 / 50 / 25 % | SPEC §3.1 |
| Prying | ≥ 3 person-reads per exchange or ≥ 5 per pair per day | SPEC §3.1 |
| Hearsay cap | `[0,0,10,0]` per owner/subject/day at 30 % of the firsthand vector | OD9 |
| Told confidence | source × trust weight (0.4–1.0) × 0.7; corroboration +100, ≤ 900 | SPEC §7.3 |
| Record bounds | history 24, claims 24, sightings 24, expectations 8, recent 8, chain 3 | OD3 |

**2. Scramble and Tribal-day clock (SPEC §15.2).** No 5E behaviour: those phases do not exist yet. The clock policy reads the mode from the tuning file through a phase-context lookup, so a later phase adds a per-phase override (the leading candidate is Held-style act-to-advance during the post-immunity scramble) as data. The decision itself is deferred to 5G/6 with the owner.

**3. Retention classes (SPEC §15.3, §7.6, MEM1).** Each v9 record carries a class set at creation. Eviction removes the lowest class first, then the oldest within it, so the newest record of a higher class always outlives lower-class rows.

| Class | Records |
| --- | --- |
| 0 routine | `check_in`, `joke`, camp and water topics, `what_needs_doing`, `camp_mood` |
| 1 social | `get_to_know`, `encourage`, `spend_time`, `compliment_work` |
| 2 information | person reads and their assessment claims, `share_observation` and work claims, `ask_source`, sightings |
| 3 grounded help | `thank_for_help`, help claims |
| 4 refusal / unresolved | declines, withholds and deflections, NPC-ended exchanges, unresolved practical requests |
| 5 secrecy | `keep_between_us` beats and secrecy expectations |
| 6 strong negative | prying, a flat joke, brush off and walking away (bounded signed deltas) |

The existing v7 96-memory ring keeps its v7 behaviour for compatibility; durable score and first-impression summaries already survive its eviction.

**4. Staging of the required future privacy features (SPEC §15.4, OD2).** Engineering follows the SPEC Appendix A stages. The 5E hooks that make them additive: claim records keep `chain` (up to 3), `hop`, `origin`, `tellers`, `confidence`, `detail` and an open `kind` enumeration; the exchange keeps a `privacy` mode and an array of participants; expectations reference the exchange; the bystander rule is one function that can return a tier instead of a sighting. No 5E code path assumes one hop, one listener or sincere-only speech beyond today's validation enumerations, which are versioned and extended additively.
