#!/usr/bin/env python3
"""Summarize actual BALANCE2_ROUND JSON records from one or more Godot logs."""
from __future__ import annotations
import argparse
import collections
import json
from pathlib import Path
from statistics import mean


def read_rounds(paths):
    rounds = []
    seen = set()
    for path in paths:
        for lineno, line in enumerate(Path(path).read_text().splitlines(), 1):
            if not line.startswith("BALANCE2_ROUND "):
                continue
            row = json.loads(line.removeprefix("BALANCE2_ROUND "))
            if row["upgrades_a"] or row["upgrades_b"]:
                profile = "builds"
            elif row["a_label"] == "Assassins":
                profile = "roles"
            else:
                profile = "factions"
            row["profile"] = profile
            key = (profile, row["scenario"], row["seed"], row["trial_brontis_hp"], row["swapped"])
            if key in seen:
                raise ValueError(f"Duplicate round {key} at {path}:{lineno}; keep one log per shard/run")
            seen.add(key)
            rounds.append(row)
    return rounds


def signed_margin(row):
    a_side = 1 if row["swapped"] else 0
    return row["remaining_hp"][a_side] - row["remaining_hp"][1 - a_side]


def summarize(rounds):
    groups = collections.defaultdict(list)
    for row in rounds:
        groups[(row["profile"], row["trial_brontis_hp"])].append(row)
    for (profile, trial_hp), rows in sorted(groups.items()):
        print(f"\n{profile} (Brontis HP override={trial_hp or 'none'}): {len(rows)} actual rounds, "
              f"mean {mean(r['seconds'] for r in rows):.2f}s")
        pairs = collections.defaultdict(set)
        outcomes = collections.defaultdict(collections.Counter)
        margins = collections.defaultdict(list)
        side_wins = collections.Counter()
        for row in rows:
            key = (row["scenario"], row["seed"])
            pairs[key].add(row["swapped"])
            winner = row["winner_draft"]
            if winner == "draw_or_timeout":
                outcomes[row["scenario"]]["timeout"] += 1
            else:
                side_wins[row["winner_side"]] += 1
                outcomes[row["scenario"]][winner] += 1
                margins[row["scenario"]].append(signed_margin(row))
        print(f"Side wins: {dict(side_wins)}; incomplete mirrored pairs: "
              f"{sum(len(s) != 2 for s in pairs.values())}")
        print("Matchup | A wins | B wins | timeout | mean A HP margin")
        for case, count in sorted(outcomes.items()):
            avg = f"{mean(margins[case]):+.1f}" if margins[case] else "n/a"
            print(f"{case} | {count['A']} | {count['B']} | {count['timeout']} | {avg}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", nargs="+", help="Godot benchmark output logs")
    args = parser.parse_args()
    rounds = read_rounds(args.logs)
    if not rounds:
        parser.error("No BALANCE2_ROUND records found")
    summarize(rounds)


if __name__ == "__main__":
    main()
