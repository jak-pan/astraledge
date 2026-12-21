#!/usr/bin/env python3
"""
Deterministic sample data generator for AstralEdge/Data/SyncedMarket.lua.
Lets you preview the TradingView candlestick terminal, arbitrage scanner,
writs solver, and profession planner immediately before configuring Blizzard API keys.
Use --clear to reset SyncedMarket.lua back to an empty stub.
"""

import argparse
import random
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import forever_sync  # noqa: E402

# (itemID, base_copper, house_bias_A, house_bias_H, house_bias_BW, base_qty, vel)
SEED_ITEMS = [
    (13468, 450000, 1.08, 1.15, 0.88, 22, 88),   # Black Lotus
    (13463, 18500,  1.05, 1.18, 0.84, 340, 92),  # Dreamfoil
    (13465, 22000,  1.10, 0.96, 0.82, 260, 86),  # Mountain Silversage
    (13466, 26000,  1.22, 0.94, 0.85, 190, 84),  # Plaguebloom
    (13452, 42000,  1.14, 1.04, 0.80, 140, 90),  # Elixir of the Mongoose
    (13444, 34000,  1.02, 1.24, 0.83, 280, 94),  # Major Mana Potion
    (13446, 14000,  1.05, 1.16, 0.78, 320, 89),  # Major Healing Potion
    (13457, 36000,  1.15, 1.02, 0.82, 120, 82),  # Greater Fire Protection Potion
    (10646, 28000,  1.25, 0.98, 0.81, 160, 85),  # Goblin Sapper Charge
    (20520, 52000,  1.06, 1.20, 0.85, 85, 84),   # Dark Rune
    (12820, 48000,  1.12, 1.08, 0.79, 95, 81),   # Winterfall Firewater
    (14047, 1600,   1.04, 1.12, 0.76, 1400, 91), # Runecloth
    (4338,  1400,   1.18, 0.95, 0.78, 820, 78),  # Mageweave Cloth
    (4306,  900,    1.05, 1.14, 0.75, 960, 79),  # Silk Cloth
    (2589,  350,    1.10, 1.06, 0.72, 1500, 76), # Linen Cloth
    (12359, 14500,  1.06, 1.19, 0.82, 410, 86),  # Thorium Bar
    (3860,  12500,  1.20, 0.96, 0.80, 290, 80),  # Mithril Bar
    (12363, 420000, 1.09, 1.14, 0.87, 18, 83),   # Arcane Crystal
    (14344, 58000,  1.04, 1.16, 0.83, 130, 87),  # Large Brilliant Shard
    (16204, 19000,  1.12, 1.02, 0.79, 310, 84),  # Illusion Dust
    (7082,  160000, 1.18, 1.02, 0.84, 34, 77),   # Essence of Air
    (7068,  32000,  1.08, 1.22, 0.82, 140, 81),  # Elemental Fire
    (15994, 24000,  1.24, 1.05, 0.82, 95, 75),   # Thorium Widget
    (12404, 3800,   1.15, 1.02, 0.78, 380, 72),  # Dense Sharpening Stone
    (14530, 2200,   1.08, 1.16, 0.79, 640, 76),  # Heavy Runecloth Bandage
    (20748, 85000,  1.14, 1.06, 0.82, 60, 79),   # Brilliant Mana Oil
    (3829,  29000,  1.28, 0.98, 0.80, 42, 68),   # Frost Oil (Quest)
    (4389,  16000,  1.22, 1.04, 0.79, 55, 66),   # Gyrochronatom (Quest)
    (4371,  11000,  1.18, 1.08, 0.76, 70, 69),   # Bronze Tube (Quest)
    (20404, 18000,  1.05, 1.19, 0.83, 210, 80),  # Encrypted Twilight Text
    (8170,  9500,   1.12, 1.06, 0.78, 440, 79),  # Rugged Leather
]


def generate_seed(out_path: Path, hours: int = 48, clear: bool = False) -> None:
    if clear:
        forever_sync.export_lua({"A": {}, "H": {}, "BW": {}}, "", "", "", 0, out_path)
        return

    rng = random.Random(42)
    now_ts = int(time.time())
    cur_hour = (now_ts // 3600) * 3600
    houses = {"A": {}, "H": {}, "BW": {}}

    bias_idx = {"A": 2, "H": 3, "BW": 4}
    for row in SEED_ITEMS:
        item_id = row[0]
        base_p = row[1]
        base_q = row[5]
        vel = row[6]

        for house in ("A", "H", "BW"):
            bias = row[bias_idx[house]]
            price = int(base_p * bias)
            candles = []
            closes = []
            for h_off in range(hours - 1, -1, -1):
                h_ts = cur_hour - h_off * 3600
                drift = 1.0 + rng.uniform(-0.04, 0.045)
                o = price
                c = max(50, int(o * drift))
                hi = max(o, c) + int(o * rng.uniform(0.005, 0.03))
                lo = max(20, min(o, c) - int(o * rng.uniform(0.005, 0.03)))
                vol = max(1, int(base_q * rng.uniform(0.6, 1.4)))
                candles.append([h_ts, o, hi, lo, c, vol])
                closes.append(c)
                price = c

            closes_sorted = sorted(closes)
            med = closes_sorted[len(closes_sorted) // 2]
            houses[house][item_id] = {
                "p": candles[-1][4],
                "q": candles[-1][5],
                "n": max(2, candles[-1][5] // 10),
                "t": now_ts - rng.randint(60, 900),
                "m": med,
                "v": vel,
                "c1": candles,
            }

    forever_sync.export_lua(houses, "eu", "pvp", "eu_pvp", now_ts, out_path)


def main() -> int:
    default_out = Path(__file__).resolve().parent.parent / "AstralEdge" / "Data" / "SyncedMarket.lua"
    p = argparse.ArgumentParser(description="Seed or clear demo market candles in SyncedMarket.lua")
    p.add_argument("--out", default=str(default_out), help="Target SyncedMarket.lua path")
    p.add_argument("--hours", type=int, default=48, help="Hours of OHLCV candles to generate")
    p.add_argument("--clear", action="store_true", help="Reset SyncedMarket.lua back to empty stub")
    args = p.parse_args()

    out = Path(args.out)
    generate_seed(out, hours=args.hours, clear=args.clear)
    action = "Cleared" if args.clear else f"Seeded {len(SEED_ITEMS)} items x {args.hours}h candles"
    print(f"[AstralEdge Demo] {action} -> {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
