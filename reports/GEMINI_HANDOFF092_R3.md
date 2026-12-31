# GEMINI HANDOFF — WORLD 0.9.2-R3 (GEMINI-NIGHT-01)

- **Branch:** `feature/gemini-world090`
- **Source Commit:** `a1605a3` (base: `743c148`)
- **AutoQA Deliverable:** `build/TitanSync_World092_AutoQA.rbxlx` (`1,835,924` bytes, `buildHash=a1605a3`)
- **AutoQA SHA256:** `7692E2214D63489E55A61D6AC687A42561A8BA0210406AF8BF3B3809751DD98C`
- **CLI Verification:** `61/61 PASS, 0 FAIL` (10 suites: 9 baseline = 54 tests + 1 new R3 suite = 7 tests)
- **Roblox Studio Play:** `PLAY PENDING` (no Studio MCP connected in this environment; Codex to verify in Studio Play)
- **Real Cloud Assets / 15 ZIP HOLD:** `0` cloud assets uploaded; `0` fake IDs; `15 ZIP HOLD` untouched; `CorrugatedMetal` count in AutoQA = `0`.

---

## W1. Resource Inventory & Failed-Build Ownership

### 1.1 Streaming -> Pipeline -> BudgetGovernor Lifecycle
- **Load / Switch (`World090StreamingManager:loadMap`):** Synchronously calls `unloadCurrent()` first (destroying `activeCorridor`, `activeHandle.root`, calling `pipeline:unloadAll()` to destroy all live `MeshPart` + `EditableMesh` slots, resetting `activeMap = nil`), snapshots `preChildren` of `parent`, calls `World*.build` inside `pcall`, builds `HeroCorridor091`, mounts chunks via `pipeline:mountMapChunks` (or `governor:mountWithBoundedRetry`), and applies per-map weather/lighting.
- **Mode Change (`setDisplayMode`):** Persists across map switches. `FALLBACK_ONLY` synchronously unloads all held `EditableMesh` slots (`0` slots held). `PREVIEW_HIDDEN` sets `Transparency = 1` while retaining held slots (`2` on NY, `1` on SH/HK/HL) until pressure or unload.
- **Mid-Load Async Cancel (`CityMeshPipeline090:mountMapChunks`):** Each mount increments `loadGeneration`; stale mounts detect `isStale()` across `CreateMeshPartAsync` / `PreloadAsync` yields, destroy temporary objects, increment `staleLoadsCancelled`, and abort with `cancelled = true` without touching the new map's root.
- **Actor Pressure (`onActorMeshBudgetPressure`):** Drops governor tier (`T3 -> T2 -> T1 -> T0` or directly to `T1`/`T0` when `requestedSlots >= 2`), synchronously calls `pipeline:unloadAll()` to release all held environment `EditableMesh` slots, updates pipeline `maxSlots` and `displayMode` (`FALLBACK_ONLY` at `T1`/`T0`), and returns telemetry + `retryRecommended`.
- **Recovery (`governor:recoverTier`):** Explicit opt-in only; `loadMap` never auto-bounces tier back up while degraded.

### 1.2 `onActorMeshBudgetPressure` Call-Site Audit (`TITAN_WORLD090`)
| Location | Role | Status |
|---|---|---|
| `src/client/World092BudgetGovernor.luau:82` | Core implementation | Active runtime hook |
| `src/client/World090StreamingManager.luau:178` | Public forwarding method on streaming manager | Active runtime hook |
| `tools/export_world092_autoqa.luau:295` | QA HUD button `"Actor Budget"` (`Leatherback`, `requestedSlots=2`) | QA simulation button only |
| `tests/world092_display_manifest_budget_suite.luau:426, 461` & `tests/world092_r3_night_budget_soak_suite.luau` | CLI verification | Unit/soak tests only |
| Shared build / `MechBody` / actor spawner | Real gameplay integration | **NOT YET WIRED** (out of Gemini scope; see W4 Integration Contract) |

### 1.3 Measured 4-Map Resource Table (CLI Local-Preview Run, `W1_T02`)
| Map | Root Name | Districts | Chunks (Mounted/Cfg) | Physical MeshParts (Scene / Held / Visible) | Env EditableMesh Slots | Est. Mesh Mem (KB) | Visible Source | After `unloadCurrent()` |
|---|---|---:|---:|---:|---:|---:|---|---|
| `NewYork` | `World_NewYork_Manhattan` | 7 | 2/2 | 2 / 2 / 2 | 2 | 1,099 | `LOCAL_PREVIEW_VISIBLE` | 0 slots, 0 parts, 0 `World_*` |
| `Shanghai` | `World_Shanghai_Dock07` | 6 | 1/1 | 1 / 1 / 1 | 1 | 650 | `LOCAL_PREVIEW_VISIBLE` | 0 slots, 0 parts, 0 `World_*` |
| `HongKong` | `World_HongKong_VictoriaHarbour` | 8 | 1/1 | 1 / 1 / 1 | 1 | 322 | `LOCAL_PREVIEW_VISIBLE` | 0 slots, 0 parts, 0 `World_*` |
| `HaLong` | `World_HaLong_Bay` | 13 | 1/1 | 1 / 1 / 1 | 1 | 432 | `LOCAL_PREVIEW_VISIBLE` | 0 slots, 0 parts, 0 `World_*` |

### 1.4 Bug #1 Found & Fixed — Failed-Build Cleanup Ownership (`W1_T01`)
- **Before (`743c148`):** `World090StreamingManager.luau:243` destroyed any newly-parented child matching `string.sub(ch.Name, 1, 6) == "World_"` when `World*.build` threw. Negative control `W1_T01` proved collateral deletion of a concurrent non-builder `World_WeatherEmitter` folder (`FAIL: Concurrent non-builder World_WeatherEmitter MUST NOT be deleted!`).
- **Fix (`a1605a3`):** Added `M.MAP_ROOT_NAME` mapping each map ID to its exact root folder name and restricted failed-build cleanup to `not preChildren[ch] and ch.Name == expectedRootName`.
- **After (`a1605a3`):** `W1_T01` **PASS** — partial failing map root is cleaned up, while pre-existing and concurrent non-builder `World_*` folders remain intact.

---

## W2. Concurrent Actor Pressure & Map Switch

### 2.1 Bug #2 Found & Fixed — `retryRecommended` False Positive (`W2_T02`)
- **Before (`743c148`):** `World092BudgetGovernor.luau:131` returned `retryRecommended = (freedSlots > 0 or degraded)`. When environment held `0` slots (duplicate pressure from 2nd actor `T1 -> T0`, already in `FALLBACK_ONLY`, or post-`unloadCurrent()`), lowering tier set `degraded = true` with `freedSlots = 0`, falsely recommending actor retry (`FAIL: Duplicate pressure with 0 slots held MUST return retryRecommended=false, got true`).
- **Fix (`a1605a3`):** Changed line 131 to `retryRecommended = (freedSlots > 0)`.
- **After (`a1605a3`):** `W2_T02` **PASS** across all edge cases:
  - Pressure while `PREVIEW_HIDDEN` (2 slots held) -> frees 2 slots, `retryRecommended = true`.
  - Duplicate / 2nd actor pressure (`0` slots held) -> `freedSlots = 0`, `retryRecommended = false`.
  - Subsequent `loadMap` while degraded -> stays at Tier `<= 1` (`0` slots), no auto-recovery bounce.
  - Pressure while manually in `FALLBACK_ONLY` (`0` slots held) -> `freedSlots = 0`, `retryRecommended = false`.
  - Pressure right after `unloadCurrent()` (`0` slots held) -> `freedSlots = 0`, `retryRecommended = false`.

### 2.2 Shared Budget Pool & Async Cancel (`W2_T01`, `W2_T03`)
- **`W2_T01` PASS:** Tested exact fit, short by 1, exhausted (0 free), bounded retry cap (`<= 3`, `HARD_MAX_RETRIES = 3`, no infinite loop), and clean release back to `0` with `0` double-destroys.
- **`W2_T03` PASS:** Triggered async `PreloadAsync` yield on `NewYork` cloud mount (`colorMap` + `normalMap`), switched to `Shanghai` mid-load -> stale `NewYork` mount cancelled (`cancelled = true`, `0` MeshParts written to `World_NewYork_Manhattan`), `Shanghai` mounted cleanly (`1` MeshPart), and `unloadAll()` released back to `0` with `0` double-destroys.

---

## W3. 36-Switch Soak & F01–F07 Regression

- **`W3_T01` PASS:** `36` switches (9 full `NY -> SH -> HK -> HL` cycles), interleaving `PREVIEW_HIDDEN`, `FALLBACK_ONLY`, `PREVIEW_VISIBLE`, `AUTO_BEST`, `LITE`/`BALANCED`, Day/Night, unload+reload, actor pressure, and an injected mid-build error on switch 19 (`HongKong`) followed by valid reload.
  - Measured metrics: `switches=36 | envSlots(min=0 peak=2 final=0) | peakParts=2 | poolPeak=4/6 | errRecovered=true`.
- **`W3_T02` PASS:** Verified same `World092CorridorProbe` `frameSampler` transitions `N=0 -> 1 -> 2 -> 10` (transitions cleanly from `INSUFFICIENT_SAMPLES` / `p50=N/A` / `p95=N/A` to valid numeric percentiles, preserving slow spike without dropping frames, and resetting cleanly on map switch with zero cross-map sample mixing).
- **F01–F07 Preservation:** All 9 baseline suites (`54/54 PASS`) + new R3 suite (`7/7 PASS`) = **`61/61 PASS, 0 FAIL`**.

---

## W4. Codex Integration Contract Table (Shared Build / Actor Spawner)

| Contract Item | Specification |
|---|---|
| **Entry Point (Before Actor Spawn / Retry)** | Call `streamingManager:onActorMeshBudgetPressure({ actorId = <string>, reason = "mesh_budget", requestedSlots = <number> })` before retrying actor `CreateEditableMesh` / `CreateEditableImage` after a budget/allocation failure (or proactively before spawning a multi-mesh Kaiju/Jaeger). |
| **Return Fields** | `{ degraded: boolean, prevTier: number, newTier: number, freedSlots: number, freedEstimatedMemKB: number, envSlotsHeld: number, retryRecommended: boolean, reason: string }`. |
| **Retry Condition & Cap** | Actor spawner should retry **only** when `res.retryRecommended == true` (strictly equivalent to `res.freedSlots > 0`). Hard cap actor retries to `<= 3` (`World092BudgetGovernor.HARD_MAX_RETRIES = 3`); never loop infinitely. |
| **Insufficient-Budget Signal** | When `res.retryRecommended == false` (i.e. `freedSlots == 0` and `envSlotsHeld == 0`), environment has no more slots to yield; actor spawner must degrade actor LOD/fallback or abort spawn instead of retrying. |
| **Recovery Policy** | Environment **never** auto-recovers tier on `loadMap()`. Caller/orchestrator should call `streamingManager.governor:recoverTier(targetTier)` **only** after actors despawn and budget is confirmed stable. |
| **Still Missing (Outside World090 Scope)** | (1) Wiring `onActorMeshBudgetPressure` into `MechBody` / real actor spawner in the shared build (`TITAN_CLAUDE090` / `build/TitanSync.rbxlx`); (2) Real Roblox Studio Play runtime verification (`PLAY PENDING`); (3) Cloud asset publishing (15 ZIPs remain on HOLD). |

---

## Studio Play Verification Checklist for Codex (`PLAY PENDING`)
1. Open `TITAN_WORLD090/build/TitanSync_World092_AutoQA.rbxlx` in Roblox Studio and start Play (`F5`).
2. Confirm build hash in HUD/console shows `a1605a3` and `0` script/Enum errors.
3. Click through all 4 maps (`NewYork`, `Shanghai`, `HongKong`, `HaLong`) across at least 1 cycle and verify `World_*` root swaps cleanly with no orphan folders.
4. Click `"Actor Budget"` twice in a row on `NewYork`: first press frees `2` slots (`retryRecommended=true`), second press reports `freed=0` (`retryRecommended=false`) without bouncing back on next map switch.
5. Verify F07 HUD/report shows `INSUFFICIENT_SAMPLES` / `p50=N/A` / `p95=N/A` when `N < 2`, and transitions to numeric `p50`/`p95` once `N >= 2`.

## Rollback
To roll back R3 cleanly without touching pre-existing worktree files:
```powershell
git checkout 743c148 -- src/client/World090StreamingManager.luau src/client/World092BudgetGovernor.luau build/TitanSync_World092_AutoQA.rbxlx
```
