#!/usr/bin/env python3
"""
AstralEdge Companion Sync for World of Warcraft: Forever.
Zero-dependency Python 3 stdlib CLI that fetches Alliance, Horde, and Blackwater
Auction House snapshots from Blizzard's official Forever Game Data API,
maintains hourly OHLCV candle history in SQLite, computes 7d medians and
turnover velocity scores, and writes compact Lua data to SyncedMarket.lua.
"""

import argparse
import base64
import json
import math
import sqlite3
import statistics
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Tuple

REGIONS = ("us", "eu", "kr", "tw")

RULESETS: Dict[str, Dict[str, Any]] = {
    "pvp":      {"id": 1,  "houses": {"A": 110, "H": 113, "BW": 116}},
    "normal":   {"id": 2,  "houses": {"A": 111, "H": 114, "BW": 117}},
    "rp":       {"id": 3,  "houses": {"A": 119, "H": 120, "BW": 121}},
    "hardcore": {"id": 4,  "houses": {"A": 112, "H": 115, "BW": 118}},
    "rppvp":    {"id": 15, "houses": {"A": 123, "H": 124, "BW": 125}},
}

HOUSE_FEES = {"A": 0.05, "H": 0.05, "BW": 0.15}

# Core catalog IDs prioritized during --max-items truncation
PRIORITY_ITEM_IDS = {
    13468, 13463, 13465, 13466, 13464, 13462, 8838, 3818, 2452,
    13452, 13444, 13446, 13457, 13458, 13459, 13454, 9264, 13510,
    13512, 13511, 10646, 20520, 12820, 2589, 2592, 4306, 4338, 14047,
    2840, 3576, 2841, 3575, 3860, 12359, 12363, 12811, 14344, 16203,
    16204, 7082, 7080, 7078, 7076, 14046, 4500, 20749, 20748, 18262,
    3829, 4389, 929, 3823, 3825, 7919, 4369, 3719, 10561, 15994,
    7075, 7067, 7068, 8153, 8831, 7912, 4364, 4371, 11018, 11040,
    20404, 18512, 4234, 8170,
}

SCHEMA_SQL = """
CREATE TABLE IF NOT EXISTS snapshots (
    market_key TEXT NOT NULL,
    house TEXT NOT NULL,
    item_id INTEGER NOT NULL,
    ts INTEGER NOT NULL,
    hour_ts INTEGER NOT NULL,
    min_price INTEGER NOT NULL,
    total_qty INTEGER NOT NULL,
    num_listings INTEGER NOT NULL,
    auction_sig TEXT NOT NULL DEFAULT '',
    PRIMARY KEY (market_key, house, item_id, ts)
);
CREATE INDEX IF NOT EXISTS idx_snapshots_lookup
    ON snapshots (market_key, house, item_id, hour_ts);

CREATE TABLE IF NOT EXISTS http_cache (
    url TEXT PRIMARY KEY,
    last_modified TEXT NOT NULL
);
"""


def init_db(db_path: Path) -> sqlite3.Connection:
    conn = sqlite3.connect(str(db_path))
    conn.executescript(SCHEMA_SQL)
    conn.commit()
    return conn


def get_oauth_token(client_id: str, client_secret: str) -> str:
    creds = f"{client_id}:{client_secret}".encode("utf-8")
    auth_header = base64.b64encode(creds).decode("ascii")
    body = urllib.parse.urlencode({"grant_type": "client_credentials"}).encode("utf-8")
    req = urllib.request.Request(
        "https://oauth.battle.net/token",
        data=body,
        headers={
            "Authorization": f"Basic {auth_header}",
            "Content-Type": "application/x-www-form-urlencoded",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        payload = json.loads(resp.read().decode("utf-8"))
    return payload["access_token"]


def fetch_json_cached(
    conn: sqlite3.Connection, url: str, token: str
) -> Optional[Dict[str, Any]]:
    row = conn.execute("SELECT last_modified FROM http_cache WHERE url = ?", (url,)).fetchone()
    headers = {"Authorization": f"Bearer {token}", "Accept": "application/json"}
    if row and row[0]:
        headers["If-Modified-Since"] = row[0]

    req = urllib.request.Request(url, headers=headers, method="GET")
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            lm = resp.headers.get("Last-Modified")
            if lm:
                conn.execute(
                    "INSERT OR REPLACE INTO http_cache (url, last_modified) VALUES (?, ?)",
                    (url, lm),
                )
                conn.commit()
            raw = resp.read().decode("utf-8")
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as exc:
        if exc.code == 304:
            return None
        if exc.code == 404:
            return {}
        raise


def aggregate_auction_payload(auctions: Iterable[Dict[str, Any]]) -> Dict[int, Tuple[int, int, int, str]]:
    """
    Aggregates Blizzard auction / commodity listings into:
      { item_id: (min_unit_price, total_qty, num_listings, top_id_signature) }
    """
    grouped: Dict[int, List[Tuple[int, int, int]]] = {}
    for entry in auctions:
        item = entry.get("item") or {}
        item_id = item.get("id")
        if not item_id:
            continue
        qty = int(entry.get("quantity") or 1)
        unit_price = entry.get("unit_price")
        if unit_price is None:
            buyout = entry.get("buyout")
            if buyout and buyout > 0:
                unit_price = int(buyout // max(1, qty))
            else:
                continue
        else:
            unit_price = int(unit_price)
        if unit_price <= 0:
            continue
        aid = int(entry.get("id") or 0)
        grouped.setdefault(int(item_id), []).append((unit_price, qty, aid))

    out: Dict[int, Tuple[int, int, int, str]] = {}
    for item_id, rows in grouped.items():
        rows.sort(key=lambda r: r[0])
        min_p = rows[0][0]
        total_q = sum(r[1] for r in rows)
        num_l = len(rows)
        sig = ",".join(str(r[2]) for r in rows[:5])
        out[item_id] = (min_p, total_q, num_l, sig)
    return out


def merge_item_and_commodity_maps(
    a_map: Dict[int, Tuple[int, int, int, str]],
    b_map: Dict[int, Tuple[int, int, int, str]],
) -> Dict[int, Tuple[int, int, int, str]]:
    merged = dict(a_map)
    for item_id, (min_p, q, n, sig) in b_map.items():
        if item_id not in merged:
            merged[item_id] = (min_p, q, n, sig)
        else:
            p0, q0, n0, sig0 = merged[item_id]
            merged[item_id] = (
                min(p0, min_p),
                q0 + q,
                n0 + n,
                sig0 if p0 <= min_p else sig,
            )
    return merged


def record_house_snapshot(
    conn: sqlite3.Connection,
    market_key: str,
    house: str,
    aggregated: Dict[int, Tuple[int, int, int, str]],
    ts: int,
) -> int:
    hour_ts = (ts // 3600) * 3600
    rows = [
        (market_key, house, item_id, ts, hour_ts, min_p, qty, num_l, sig)
        for item_id, (min_p, qty, num_l, sig) in aggregated.items()
    ]
    conn.executemany(
        """
        INSERT OR REPLACE INTO snapshots
        (market_key, house, item_id, ts, hour_ts, min_price, total_qty, num_listings, auction_sig)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        rows,
    )
    # Prune snapshots older than 14 days
    cutoff = ts - (14 * 86400)
    conn.execute("DELETE FROM snapshots WHERE ts < ?", (cutoff,))
    conn.commit()
    return len(rows)


def compute_hourly_candles(
    rows: List[Tuple[int, int, int, int, str]], max_candles: int = 48
) -> Tuple[List[List[int]], int, int]:
    """
    Input rows sorted by ts ASC: [(ts, hour_ts, min_price, total_qty, auction_sig), ...]
    Returns (candles_1h, median_7d, velocity_0_to_100).
    Each candle: [hour_ts, open, high, low, close, max_qty].
    """
    if not rows:
        return [], 0, 0

    by_hour: Dict[int, List[int]] = {}
    all_prices: List[int] = []
    churn_events = 0
    prev_sig = None
    prev_qty = None

    for ts, hour_ts, price, qty, sig in rows:
        all_prices.append(price)
        if hour_ts not in by_hour:
            by_hour[hour_ts] = [hour_ts, price, price, price, price, qty]
        else:
            c = by_hour[hour_ts]
            if price > c[2]:
                c[2] = price
            if price < c[3]:
                c[3] = price
            c[4] = price
            if qty > c[5]:
                c[5] = qty

        if prev_sig is not None:
            if sig != prev_sig or (prev_qty is not None and qty != prev_qty):
                churn_events += 1
        prev_sig = sig
        prev_qty = qty

    sorted_hours = sorted(by_hour.keys())
    candles = [by_hour[h] for h in sorted_hours[-max_candles:]]
    med = int(statistics.median(all_prices)) if all_prices else 0

    latest_qty = rows[-1][3]
    qty_score = min(35, int(math.log1p(max(0, latest_qty)) * 6))
    churn_ratio = churn_events / max(1, len(rows) - 1) if len(rows) > 1 else 0.0
    churn_score = int(churn_ratio * 45)
    vel = max(5, min(100, qty_score + churn_score + (15 if len(candles) >= 6 else 0)))

    return candles, med, vel


def compute_arbitrage_python(
    houses_latest: Dict[str, Dict[int, Dict[str, Any]]],
    item_id: int,
    mode: str = "single",
    transfer_fee_pct: float = 0.01,
) -> Optional[Dict[str, Any]]:
    """Reference Python arbitrage evaluator matching Core/Pricing.lua fee math."""
    best = None
    for src in ("A", "H", "BW"):
        for dst in ("A", "H", "BW"):
            if src == dst:
                continue
            if mode == "single" and src != "BW" and dst != "BW":
                continue
            sq = houses_latest.get(src, {}).get(item_id)
            dq = houses_latest.get(dst, {}).get(item_id)
            if not sq or not dq or sq["p"] <= 0 or dq["p"] <= 0:
                continue
            dst_fee = HOUSE_FEES[dst]
            xfer = transfer_fee_pct if (mode == "transfer" and src != "BW" and dst != "BW") else 0.0
            net_sell = int(dq["p"] * (1.0 - dst_fee - xfer))
            profit = net_sell - sq["p"]
            if profit > 0 and (best is None or profit > best["profit"]):
                best = {
                    "src": src,
                    "dst": dst,
                    "src_price": sq["p"],
                    "dst_price": dq["p"],
                    "net_sell": net_sell,
                    "profit": profit,
                    "roi": profit / sq["p"],
                }
    return best


def build_export_payload(
    conn: sqlite3.Connection, market_key: str, max_items: int = 2500, now_ts: Optional[int] = None
) -> Dict[str, Dict[int, Dict[str, Any]]]:
    now_ts = now_ts or int(time.time())
    cutoff_7d = now_ts - (7 * 86400)
    houses: Dict[str, Dict[int, Dict[str, Any]]] = {"A": {}, "H": {}, "BW": {}}

    for house in ("A", "H", "BW"):
        cur = conn.execute(
            """
            SELECT item_id, ts, hour_ts, min_price, total_qty, num_listings, auction_sig
            FROM snapshots
            WHERE market_key = ? AND house = ? AND ts >= ?
            ORDER BY item_id ASC, ts ASC
            """,
            (market_key, house, cutoff_7d),
        )
        cur_item = None
        buf: List[Tuple[int, int, int, int, str]] = []
        last_meta = (0, 0, 0, 0)

        def flush_item() -> None:
            if cur_item is None or not buf:
                return
            candles, med, vel = compute_hourly_candles(buf, max_candles=48)
            ts_l, p_l, q_l, n_l = last_meta
            houses[house][cur_item] = {
                "p": p_l,
                "q": q_l,
                "n": n_l,
                "t": ts_l,
                "m": med,
                "v": vel,
                "c1": candles,
            }

        for item_id, ts, hour_ts, min_p, qty, num_l, sig in cur:
            if cur_item != item_id:
                flush_item()
                cur_item = item_id
                buf = []
            buf.append((ts, hour_ts, min_p, qty, sig))
            last_meta = (ts, min_p, qty, num_l)
        flush_item()

    # Cap total exported items if needed, keeping catalog + highest arb/volume items
    if max_items > 0:
        all_ids = set(houses["A"]) | set(houses["H"]) | set(houses["BW"])
        if len(all_ids) > max_items:
            scored: List[Tuple[float, int]] = []
            for item_id in all_ids:
                score = 1_000_000.0 if item_id in PRIORITY_ITEM_IDS else 0.0
                arb = compute_arbitrage_python(houses, item_id, mode="transfer")
                if arb:
                    score += float(arb["profit"])
                for h in ("A", "H", "BW"):
                    q = houses[h].get(item_id)
                    if q:
                        score += q["v"] * 100.0
                scored.append((score, item_id))
            scored.sort(reverse=True)
            keep = {item_id for _, item_id in scored[:max_items]}
            for h in ("A", "H", "BW"):
                houses[h] = {k: v for k, v in houses[h].items() if k in keep}

    return houses


def _render_houses_lua(houses: Dict[str, Dict[int, Dict[str, Any]]], indent: str) -> List[str]:
    lines: List[str] = []
    for house in ("A", "H", "BW"):
        lines.append(f"{indent}{house} = {{")
        items = houses.get(house, {})
        for item_id in sorted(items.keys()):
            d = items[item_id]
            c_parts = [
                f"{{{int(c[0])},{int(c[1])},{int(c[2])},{int(c[3])},{int(c[4])},{int(c[5])}}}"
                for c in d.get("c1", [])
            ]
            candles_lua = "{" + ",".join(c_parts) + "}"
            lines.append(
                f"{indent}    [{item_id}] = {{p={int(d['p'])},q={int(d['q'])},n={int(d.get('n', 1))},t={int(d['t'])},m={int(d.get('m', d['p']))},v={int(d.get('v', 20))},c1={candles_lua}}},"
            )
        lines.append(f"{indent}}},")
    return lines


def _write_lua_atomic(out_path: Path, lines: List[str]) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = out_path.with_suffix(".lua.tmp")
    tmp_path.write_text("\n".join(lines), encoding="utf-8")
    tmp_path.replace(out_path)


def export_lua(
    houses: Dict[str, Dict[int, Dict[str, Any]]],
    region: str,
    ruleset: str,
    market_key: str,
    generated_at: int,
    out_path: Path,
) -> None:
    lines: List[str] = [
        "local _, ns = ...",
        "",
        "-- Auto-generated by AstralEdge sync/forever_sync.py",
        "ns.SyncedMarket = {",
        f"    generatedAt = {int(generated_at)},",
        f'    region = "{region}",',
        f'    ruleset = "{ruleset}",',
        f'    marketKey = "{market_key}",',
        "    markets = {},",
        "    houses = {",
    ]
    lines.extend(_render_houses_lua(houses, "        "))
    lines.extend(["    },", "}", ""])
    _write_lua_atomic(out_path, lines)


def export_multi_ruleset_lua(
    markets_map: Dict[str, Dict[str, Dict[int, Dict[str, Any]]]],
    generated_at: int,
    out_path: Path,
) -> None:
    lines: List[str] = [
        "local _, ns = ...",
        "",
        "-- Auto-generated by AstralEdge sync/merge_accounts.py",
        "ns.SyncedMarket = {",
        f"    generatedAt = {int(generated_at)},",
        '    region = "multi",',
        '    ruleset = "multi",',
        '    marketKey = "",',
        "    markets = {",
    ]
    for m_key in sorted(markets_map.keys()):
        lines.append(f'        ["{m_key}"] = {{')
        lines.extend(_render_houses_lua(markets_map[m_key], "            "))
        lines.append("        },")
    lines.extend([
        "    },",
        "    houses = {",
        "        A = {},",
        "        H = {},",
        "        BW = {},",
        "    },",
        "}",
        "",
    ])
    _write_lua_atomic(out_path, lines)


def sync_once(
    conn: sqlite3.Connection,
    client_id: str,
    client_secret: str,
    region: str,
    ruleset: str,
    out_lua: Path,
    max_items: int,
    dry_run: bool = False,
) -> Dict[str, int]:
    rs = RULESETS[ruleset]
    ruleset_id = rs["id"]
    market_key = f"{region}_{ruleset}"
    now_ts = int(time.time())

    if dry_run:
        houses = build_export_payload(conn, market_key, max_items=max_items, now_ts=now_ts)
        export_lua(houses, region, ruleset, market_key, now_ts, out_lua)
        return {h: len(houses[h]) for h in ("A", "H", "BW")}

    token = get_oauth_token(client_id, client_secret)
    ns_param = f"dynamic-forever-{region}"
    base = f"https://{region}.api.blizzard.com/data/wow/ruleset/{ruleset_id}/auctions"

    counts: Dict[str, int] = {}
    for house, ah_id in rs["houses"].items():
        auc_url = f"{base}/{ah_id}?namespace={ns_param}"
        com_url = f"{base}/{ah_id}/commodities?namespace={ns_param}"

        auc_data = fetch_json_cached(conn, auc_url, token)
        com_data = fetch_json_cached(conn, com_url, token)

        a_map = aggregate_auction_payload(auc_data.get("auctions", [])) if auc_data else {}
        c_map = aggregate_auction_payload(com_data.get("auctions", [])) if com_data else {}
        merged = merge_item_and_commodity_maps(a_map, c_map)

        if merged:
            counts[house] = record_house_snapshot(conn, market_key, house, merged, now_ts)
        else:
            counts[house] = 0

    houses = build_export_payload(conn, market_key, max_items=max_items, now_ts=now_ts)
    export_lua(houses, region, ruleset, market_key, now_ts, out_lua)
    return counts


def parse_args(argv: Optional[List[str]] = None) -> argparse.Namespace:
    p = argparse.ArgumentParser(description="AstralEdge WoW: Forever Auction House Sync")
    p.add_argument("--config", help="Path to JSON config file (e.g. sync/config.json)")
    p.add_argument("--client-id", help="Blizzard API Client ID")
    p.add_argument("--client-secret", help="Blizzard API Client Secret")
    p.add_argument("--region", choices=REGIONS, help="Blizzard region (us, eu, kr, tw)")
    p.add_argument("--ruleset", choices=sorted(RULESETS.keys()), help="Forever ruleset")
    p.add_argument("--addon-dir", help="Path to AstralEdge addon folder")
    p.add_argument("--db-path", help="SQLite history DB path")
    p.add_argument("--max-items", type=int, default=2500, help="Max unique items exported to Lua")
    p.add_argument("--loop", type=int, default=0, help="Poll continuously every N minutes")
    p.add_argument("--dry-run", action="store_true", help="Re-export Lua from existing SQLite DB without API calls")
    p.add_argument("--list-rulesets", action="store_true", help="Print supported WoW: Forever rulesets & house IDs")
    return p.parse_args(argv)


def main(argv: Optional[List[str]] = None) -> int:
    args = parse_args(argv)
    if args.list_rulesets:
        for name, info in RULESETS.items():
            print(f"{name:10s} ruleset_id={info['id']:2d}  houses={info['houses']}")
        return 0

    cfg: Dict[str, Any] = {}
    if args.config:
        cfg = json.loads(Path(args.config).read_text(encoding="utf-8"))

    region = args.region or cfg.get("region") or "eu"
    ruleset = args.ruleset or cfg.get("ruleset") or "pvp"
    client_id = args.client_id or cfg.get("client_id") or ""
    client_secret = args.client_secret or cfg.get("client_secret") or ""
    max_items = args.max_items or int(cfg.get("max_items", 2500))

    default_addon = Path(__file__).resolve().parent.parent / "AstralEdge"
    addon_dir = Path(args.addon_dir or cfg.get("addon_dir") or default_addon)
    out_lua = addon_dir / "Data" / "SyncedMarket.lua"

    default_db = Path(__file__).resolve().parent / "astraledge_history.db"
    db_path = Path(args.db_path or cfg.get("db_path") or default_db)

    if not args.dry_run and (not client_id or not client_secret):
        print("Error: --client-id and --client-secret (or config.json) required unless --dry-run.", file=sys.stderr)
        return 2

    conn = init_db(db_path)
    try:
        while True:
            counts = sync_once(
                conn=conn,
                client_id=client_id,
                client_secret=client_secret,
                region=region,
                ruleset=ruleset,
                out_lua=out_lua,
                max_items=max_items,
                dry_run=args.dry_run,
            )
            print(f"[AstralEdge Sync] {region}/{ruleset} -> {out_lua} | snapshots: {counts}")
            if args.loop <= 0:
                break
            time.sleep(max(60, args.loop * 60))
    finally:
        conn.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
