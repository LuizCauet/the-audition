"""
Convert rankings.csv into solos.json and elo_scores.json.

1. Parses the CSV, replacing -1 note values with 12 (rest).
2. Normalizes Elo ratings to [0, 1] using min-max scaling.
3. Writes both JSON files to data/.
"""

import csv
import json
import math
import re
from pathlib import Path

CSV_PATH = Path(__file__).parent / "rankings.csv"
SOLOS_PATH = Path(__file__).parent / "data" / "solos.json"
ELO_PATH = Path(__file__).parent / "data" / "elo_scores.json"


def parse_sequence(seq_str: str) -> list:
    """Parse a sequence string like '[(7,4),(5,4),...]' into [[note, dur], ...].
    Replaces -1 with 12 (rest)."""
    tuples = re.findall(r'\((-?\d+)\s*,\s*(\d+)\)', seq_str)
    events = []
    for note_str, dur_str in tuples:
        note = int(note_str)
        dur = int(dur_str)
        if note == -1:
            note = 12
        events.append([note, dur])
    return events


def main():
    solos = {}
    raw_elos = {}

    with open(CSV_PATH, "r", encoding="utf-8") as f:
        reader = csv.reader(f)
        next(reader)  # skip header

        for row in reader:
            rank = int(row[0])
            original_index = int(row[1])
            seq_str = row[2]
            elo_rating = int(row[3])

            solo_id = f"solo_{original_index:03d}"
            events = parse_sequence(seq_str)

            # Validate step sum
            total_steps = sum(e[1] for e in events)
            if total_steps != 128:
                print(f"WARNING: {solo_id} (rank {rank}) has {total_steps} steps, expected 128")

            # Validate note range
            bad_notes = [e[0] for e in events if not (0 <= e[0] <= 12)]
            if bad_notes:
                print(f"WARNING: {solo_id} (rank {rank}) has invalid notes after conversion: {bad_notes}")

            solos[solo_id] = events
            raw_elos[solo_id] = elo_rating

    # Normalize Elo to [0, 1] via min-max
    elo_values = list(raw_elos.values())
    elo_min = min(elo_values)
    elo_max = max(elo_values)
    elo_range = elo_max - elo_min if elo_max != elo_min else 1

    elo_scores = {}
    for solo_id, raw_elo in raw_elos.items():
        elo_scores[solo_id] = round((raw_elo - elo_min) / elo_range, 4)

    # Sort by solo_id for consistency
    solos = dict(sorted(solos.items()))
    elo_scores = dict(sorted(elo_scores.items()))

    # Write outputs
    SOLOS_PATH.parent.mkdir(parents=True, exist_ok=True)

    # Write solos.json with ~4 events-per-line formatting
    solo_lines = ['{']
    solo_ids = list(solos.keys())
    for i, sid in enumerate(solo_ids):
        events = solos[sid]
        comma = ',' if i < len(solo_ids) - 1 else ''
        chunk_size = math.ceil(len(events) / 4)
        chunks = [events[j:j + chunk_size] for j in range(0, len(events), chunk_size)]
        chunk_strs = [', '.join(str(e) for e in chunk) for chunk in chunks]
        inner = ',\n    '.join(chunk_strs)
        solo_lines.append(f'  {json.dumps(sid)}: [')
        solo_lines.append(f'    {inner}')
        solo_lines.append(f'  ]{comma}')
    solo_lines.append('}')
    SOLOS_PATH.write_text('\n'.join(solo_lines), encoding='utf-8')

    with open(ELO_PATH, "w", encoding="utf-8") as f:
        json.dump(elo_scores, f, indent=2)

    # Summary
    print(f"Parsed {len(solos)} solos")
    print(f"Raw Elo range: {elo_min} - {elo_max}")
    print(f"Normalized Elo range: 0.0 - 1.0")
    print(f"Saved: {SOLOS_PATH}")
    print(f"Saved: {ELO_PATH}")

    # Count -1 replacements
    with open(CSV_PATH, "r", encoding="utf-8") as f:
        content = f.read()
    rest_count = content.count("(-1,")
    print(f"Replaced {rest_count} occurrences of -1 with 12 (rest)")


if __name__ == "__main__":
    main()
