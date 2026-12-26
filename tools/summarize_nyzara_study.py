#!/usr/bin/env python3
"""Summarize matched real-engine Nyzara study JSON logs."""
import argparse
import collections
import json
from pathlib import Path
from statistics import mean

PREFIX = "NYZARA_STUDY_ROUND "


def read_rounds(paths):
    seen = set()
    rows = []
    for path in paths:
        for line in Path(path).read_text().splitlines():
            if not line.startswith(PREFIX):
                continue
            row = json.loads(line[len(PREFIX):])
            key = tuple(row[k] for k in ("profile", "candidate", "counter", "item", "seed", "trial_nyzara_interval", "swapped"))
            if key in seen:
                raise ValueError(f"Duplicate mirrored fixture: {key}")
            seen.add(key)
            rows.append(row)
    return rows


def top_contributor(row):
    side = 2 if row["swapped"] else 1
    values = [int(amount) for name, amount in row["all_contributors"].items() if name.startswith(f"{side}:")]
    score = int(row["candidate_attributed_hp_contribution"])
    return score > 0 and score >= max(values, default=0)


def summarize(rows):
    groups = collections.defaultdict(list)
    pairs = collections.defaultdict(set)
    for r in rows:
        key = (r["profile"], r["candidate"], r["counter"], r["item"], r["trial_nyzara_interval"])
        groups[key].append(r)
        pairs[(key, r["seed"])].add(r["swapped"])
    print(f"Rounds: {len(rows)}; timeouts {sum(r['timeout'] for r in rows)}; incomplete mirrored pairs {sum(len(v) != 2 for v in pairs.values())}")
    print("Profile | Candidate | Counter | Item | Trial interval | Wins | Mean attributed HP contribution | Top contributor rounds | Survived | Attack starts/wall second | Most sampled target")
    for key, rs in sorted(groups.items()):
        targets = collections.Counter()
        for r in rs:
            targets.update(r["candidate_target_samples"])
        total_seconds = sum(r["seconds"] for r in rs)
        total_starts = sum(r["candidate_attack_starts"] for r in rs)
        common = targets.most_common(1)
        target_text = f"{common[0][0]} ({common[0][1] / sum(targets.values()):.0%})" if common else "none"
        print(" | ".join(map(str, (key[0], key[1], key[2], key[3], key[4],
              f"{sum(r['winner_a'] for r in rs)}/{len(rs)}",
              f"{mean(r['candidate_attributed_hp_contribution'] for r in rs):.1f}",
              f"{sum(top_contributor(r) for r in rs)}/{len(rs)}",
              f"{sum(r['candidate_survived'] for r in rs)}/{len(rs)}",
              f"{total_starts / max(total_seconds, 0.01):.2f}", target_text))))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", nargs="+")
    args = parser.parse_args()
    rows = read_rounds(args.logs)
    if not rows:
        parser.error("No study records found")
    summarize(rows)
