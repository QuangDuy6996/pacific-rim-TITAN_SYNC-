"""Reproducible independent audit script for GEMINI-ECO02-R1 (F09-F11).

Usage (from TITAN_WORLD090):
    ..\\kit\\python.exe reports/gemini-eco02/reproduce_eco02.py

Reads ONLY:
    ../AI_SHARED/checkpoints/ECO02_9eb5322/raw_11664.csv
    ../AI_SHARED/checkpoints/ECO02_9eb5322/matched600.csv

Computes all paired & unpaired metrics, rounding comparisons (halfup vs fractional),
live Option A (due=0) vs hypothetical 100% quote, Options B & C, and per-bot /
per-tier / per-mode / gap-sensitivity breakdowns without hardcoding results.
"""

from __future__ import annotations

import csv
import hashlib
import math
import statistics as st
import sys
from pathlib import Path

MODES = [
    "Cảng Đêm",
    "Elimination",
    "Defense",
    "Rescue",
    "Escort",
    "Survival 330 s",
    "Hunt",
    "Containment",
    "Survival 600 s",
]
SKILLS = ["moi", "thuong", "gioi", "toi uu"]
FRAME_COUNT = 6  # #C.frames in commit 9eb5322


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest().upper()


def read_raw_row(r: list[str]) -> tuple:
    m, t, k, s, w, d, c, sc, x, q, rs = r[:11]
    return (
        int(m),
        int(t),
        int(k),
        int(s),
        int(w),
        float(d),
        int(c),
        int(sc),
        int(x),
        int(q),
        int(rs),
    )


def p95(vals: list[float]) -> float:
    s = sorted(vals)
    idx = max(0, -(-len(s) * 95 // 100) - 1)
    return s[idx]


def calc(records: list[tuple], gap: int = 60) -> dict[str, float]:
    """records: list of (mode, tier, skill, sec, gross, fee, net, win, xp)."""
    n = len(records)
    hrs = sum(r[3] + gap for r in records) / 3600.0
    tot_gross = sum(r[4] for r in records)
    tot_fee = sum(r[5] for r in records)
    tot_net = sum(r[6] for r in records)
    tot_xp = sum(r[8] for r in records)
    indiv_gross = [3600.0 * r[4] / (r[3] + gap) for r in records]
    indiv_net = [3600.0 * r[6] / (r[3] + gap) for r in records]
    secs = [r[3] for r in records]
    neg_pct = 100.0 * sum(1 for r in records if r[6] < 0) / n
    win_pct = 100.0 * sum(r[7] for r in records) / n
    return {
        "n": n,
        "win_pct": win_pct,
        "med_sec": st.median(secs),
        "p95_sec": p95(secs),
        "gross_h": tot_gross / hrs,
        "fee_h": tot_fee / hrs,
        "net_h": tot_net / hrs,
        "mean_indiv_gross": st.mean(indiv_gross),
        "mean_indiv_net": st.mean(indiv_net),
        "med_indiv_net": st.median(indiv_net),
        "p95_indiv_net": p95(indiv_net),
        "xp_h": tot_xp / hrs,
        "neg_pct": neg_pct,
    }


def simulate(
    dataset: list[tuple],
    opt: str,
    rounding: str = "halfup",
) -> list[tuple]:
    """Apply counterfactual pay/fee rule to 10,368 matches (never double-counting mode 6 and mode 9).

    Order of operations per match:
      1. Compute gross CR for the match.
      2. If win == 0, raw_fee = 0 (except A_hyp100 which charges 100% repair quote).
      3. Else raw_fee = min(quote * tier_rate, gross * tier_cap_rate) [cap applied BEFORE rounding].
      4. If rounding == "halfup": fee = math.floor(raw_fee + 0.5); else fee = raw_fee (fractional).
      5. net = gross - fee.
    """
    out: list[tuple] = []
    skip_mode = 9 if opt in ("A_live", "A_hyp100") else 6
    for m, t, k, _s, w, d, c, _sc, x, q, _rs in dataset:
        if m == skip_mode:
            continue
        gross = c
        if opt == "A_live":
            raw_fee = 0.0
        elif opt == "A_hyp100":
            raw_fee = float(q)
        elif opt == "B":
            gross = c + (w * [0, 30, 66][t - 1])
            raw_fee = float(w) * min(q * 0.25, gross * 0.35)
        elif opt == "C":
            gross = c + (([0, 36, 78][t - 1] - 20 * (1 if m == 9 else 0)) if w else (t - 1) * 10)
            raw_fee = float(w) * min(q * [0.0, 0.20, 0.30][t - 1], gross * [0.0, 0.30, 0.35][t - 1])
        else:
            raise ValueError(f"Unknown option: {opt}")

        if rounding == "halfup":
            fee = float(math.floor(raw_fee + 0.5))
        elif rounding == "fractional":
            fee = raw_fee
        else:
            raise ValueError(f"Unknown rounding: {rounding}")
        out.append((m, t, k, d, float(gross), fee, float(gross) - fee, w, x))
    assert len(out) == 10368, f"Expected 10368 matches, got {len(out)}"
    return out


def main() -> None:
    root = Path(__file__).resolve().parents[2]
    data_dir = root.parent / "AI_SHARED" / "checkpoints" / "ECO02_9eb5322"
    raw_path = data_dir / "raw_11664.csv"
    matched_path = data_dir / "matched600.csv"

    raw_sha = sha256_file(raw_path)
    matched_sha = sha256_file(matched_path)

    with raw_path.open(encoding="utf8") as f:
        raw_rows = sorted(read_raw_row(r) for r in list(csv.reader(f))[1:])
    assert len(raw_rows) == len({r[:4] for r in raw_rows}) == 11664
    trace = hashlib.sha256(repr(raw_rows).encode()).hexdigest()[:16]
    assert trace == "73b56d5bdd989ff8", f"Trace mismatch: {trace}"
    assert all(
        r[0] in range(1, 10) and r[1] in (1, 2, 3) and r[2] in range(4) and r[3] in range(1, 109)
        for r in raw_rows
    )

    with matched_path.open(encoding="utf8") as f:
        m_reader = list(csv.reader(f))
    m_header = m_reader[0]
    assert m_header[-1] == "seedNow"
    matched_rows: list[tuple] = []
    matched_seed_nows: list[int] = []
    for r in m_reader[1:]:
        tup = read_raw_row(r)
        s_now = int(r[11])
        expected_seed_now = tup[3] * 7907 + 6 * 131 + tup[1] * 17
        assert tup[0] == 9, f"Expected mode=9 in matched600.csv, got {tup[0]}"
        assert s_now == expected_seed_now, f"seedNow mismatch: {s_now} != {expected_seed_now}"
        matched_rows.append(tup)
        matched_seed_nows.append(s_now)

    matched_rows.sort()
    mode6_rows = [r for r in raw_rows if r[0] == 6]
    old_mode9_rows = [r for r in raw_rows if r[0] == 9]
    assert len(matched_rows) == 1296
    assert [r[1:4] for r in matched_rows] == [r[1:4] for r in mode6_rows]
    assert [r[1:4] for r in matched_rows] == [r[1:4] for r in old_mode9_rows]
    # Verify frame index (seed-1)%6+1 matches across mode 6 and matched mode 9
    assert all(
        ((a[3] - 1) % FRAME_COUNT + 1) == ((b[3] - 1) % FRAME_COUNT + 1)
        for a, b in zip(mode6_rows, matched_rows)
    )

    changed_rows = sum(a != b for a, b in zip(old_mode9_rows, matched_rows))
    old_wins = sum(r[4] for r in old_mode9_rows)
    new_wins = sum(r[4] for r in matched_rows)

    paired_dataset = [r for r in raw_rows if r[0] != 9] + matched_rows
    assert len(paired_dataset) == 11664

    print("=== [0] DATA & INTEGRITY CHECKS ===")
    print(f"raw_11664.csv  SHA256={raw_sha} rows={len(raw_rows)} trace={trace}")
    print(f"matched600.csv SHA256={matched_sha} rows={len(matched_rows)} seedNow_exact=1296/1296 frames_exact=1296/1296")
    print(f"unpaired_mode9_vs_matched600: changed_rows={changed_rows}/1296 wins={old_wins}->{new_wins}")

    print("\n=== [1] F11 DURATION MEDIANS BY TIER (real8, mode 1..8) ===")
    for t in (1, 2, 3):
        all_t = [r[5] for r in raw_rows if r[0] < 9 and r[1] == t]
        sk_t = [r[5] for r in raw_rows if r[0] < 9 and r[1] == t and r[2] >= 1]
        print(
            f"Tier {t}: ALL(n={len(all_t)}) med={st.median(all_t):.2f}s p95={p95(all_t):.2f}s | "
            f"SKILLED_no_moi(n={len(sk_t)}) med={st.median(sk_t):.2f}s p95={p95(sk_t):.2f}s"
        )

    print("\n=== [2] F09 & F10 SUMMARY: PAIRED vs UNPAIRED, HALFUP vs FRACTIONAL (gap=60s) ===")
    for ds_name, ds in [("UNPAIRED_RAW", raw_rows), ("PAIRED_MATCHED600", paired_dataset)]:
        for rnd in ("halfup", "fractional"):
            print(f"\n--- {ds_name} | rounding={rnd} ---")
            for opt in ("A_live", "A_hyp100", "B", "C"):
                sim_rows = simulate(ds, opt, rounding=rnd)
                g = calc(sim_rows, 60)
                rk = calc([r for r in sim_rows if r[2] == 0], 60)
                t_net = [calc([r for r in sim_rows if r[1] == t], 60)["net_h"] for t in (1, 2, 3)]
                t_sk = [calc([r for r in sim_rows if r[1] == t and r[2] >= 1], 60)["net_h"] for t in (1, 2, 3)]
                surv_m = 6 if opt in ("A_live", "A_hyp100") else 9
                cd = calc([r for r in sim_rows if r[0] == 1], 60)
                sv = calc([r for r in sim_rows if r[0] == surv_m], 60)
                r_gross = sv["gross_h"] / cd["gross_h"]
                r_net = sv["net_h"] / cd["net_h"] if cd["net_h"] > 0 else float("nan")
                print(
                    f"  {opt:8s} | ALL gross={g['gross_h']:6.2f} fee={g['fee_h']:6.2f} net={g['net_h']:7.2f} "
                    f"meanIndivGross={g['mean_indiv_gross']:6.2f} meanIndivNet={g['mean_indiv_net']:7.2f} neg={g['neg_pct']:4.1f}% | "
                    f"tiers_all={t_net[0]:.2f}/{t_net[1]:.2f}/{t_net[2]:.2f} | "
                    f"tiers_sk={t_sk[0]:.2f}/{t_sk[1]:.2f}/{t_sk[2]:.2f} | "
                    f"moi_net={rk['net_h']:7.2f} (meanIndiv={rk['mean_indiv_net']:7.2f}) | "
                    f"SV/CD gross={r_gross:.3f}x net={r_net:.3f}x"
                )

    print("\n=== [3] CONCRETE ROUNDING DIFF EXAMPLES (PAIRED, B vs C) ===")
    shown_b = 0
    for m, t, k, s, w, d, c, sc, x, q, rs in paired_dataset:
        if m == 6 or w == 0:
            continue
        gross_b = c + [0, 30, 66][t - 1]
        raw_b = min(q * 0.25, gross_b * 0.35)
        hu_b = math.floor(raw_b + 0.5)
        if abs(raw_b - hu_b) > 1e-9 and shown_b < 4:
            print(
                f"  B sample: mode={m} tier={t} skill={SKILLS[k]} seed={s} gross={gross_b} quote={q} "
                f"raw_fee={raw_b:.2f} halfup={hu_b} diff={hu_b - raw_b:+.2f}"
            )
            shown_b += 1

    print("\n=== [4] PAIRED HALFUP DETAILED BREAKDOWN (gap=60s) ===")
    for opt in ("A_live", "A_hyp100", "B", "C"):
        sim_rows = simulate(paired_dataset, opt, rounding="halfup")
        surv_m = 6 if opt in ("A_live", "A_hyp100") else 9
        print(f"\n[{opt}] BY BOT SKILL:")
        for k, sname in enumerate(SKILLS):
            sub = [r for r in sim_rows if r[2] == k]
            st_k = calc(sub, 60)
            min_cell = min(
                calc([r for r in sub if r[0] == m and r[1] == t], 60)["net_h"]
                for m in range(1, 10)
                if m != (9 if opt in ("A_live", "A_hyp100") else 6)
                for t in (1, 2, 3)
            )
            print(
                f"  {sname:6s} | n={st_k['n']:4d} win={st_k['win_pct']:5.1f}% | "
                f"gross_h={st_k['gross_h']:7.2f} fee_h={st_k['fee_h']:6.2f} net_h={st_k['net_h']:7.2f} | "
                f"meanIndivGross={st_k['mean_indiv_gross']:7.2f} meanIndivNet={st_k['mean_indiv_net']:7.2f} | "
                f"minCellNet={min_cell:8.2f} neg={st_k['neg_pct']:4.1f}%"
            )
        print(f"[{opt}] BY MODE:")
        for m in range(1, 10):
            if m == (9 if opt in ("A_live", "A_hyp100") else 6):
                continue
            st_m = calc([r for r in sim_rows if r[0] == m], 60)
            label = "Survival 600 s (paired)" if m == 9 else MODES[m - 1]
            print(
                f"  {label:24s} | win={st_m['win_pct']:5.1f}% | gross_h={st_m['gross_h']:7.2f} "
                f"fee_h={st_m['fee_h']:6.2f} net_h={st_m['net_h']:7.2f} | "
                f"meanIndivNet={st_m['mean_indiv_net']:7.2f} neg={st_m['neg_pct']:4.1f}%"
            )
        print(f"[{opt}] GAP SENSITIVITY (Cảng Đêm vs Survival):")
        for gap in (0, 60, 120):
            cd = calc([r for r in sim_rows if r[0] == 1], gap)
            sv = calc([r for r in sim_rows if r[0] == surv_m], gap)
            rg = sv["gross_h"] / cd["gross_h"]
            rn = sv["net_h"] / cd["net_h"] if cd["net_h"] > 0 else float("nan")
            print(
                f"  gap={gap:3d}s | CD_net={cd['net_h']:6.2f} SV_net={sv['net_h']:7.2f} | "
                f"ratio_gross={rg:.3f}x ratio_net={rn:.3f}x"
            )


if __name__ == "__main__":
    main()
