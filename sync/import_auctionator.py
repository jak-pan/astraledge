#!/usr/bin/env python3
"""
Pure Python 3 stdlib Auctionator SavedVariables importer for AstralEdge.
Reads AUCTIONATOR_PRICE_DATABASE (including CBOR-serialized chunks) directly
from WoW's SavedVariables/Auctionator.lua — even while Auctionator is disabled —
and exports daily/hourly price history to AstralEdge/Data/SyncedMarket.lua.
"""

import argparse
import math
import re
import statistics
import struct
import sys
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
import forever_sync  # noqa: E402

# Auctionator day index 0 = 2020-01-01 00:00:00 UTC
AUCTIONATOR_EPOCH = 1577836800


def decode_cbor(data: bytes) -> Any:
    """Minimal pure-Python RFC 8949 CBOR decoder covering major types 0..7."""
    pos = 0
    n = len(data)

    def read_uint(ai: int) -> int:
        nonlocal pos
        if ai < 24:
            return ai
        if ai == 24:
            val = data[pos]
            pos += 1
            return val
        if ai == 25:
            val = struct.unpack_from(">H", data, pos)[0]
            pos += 2
            return val
        if ai == 26:
            val = struct.unpack_from(">I", data, pos)[0]
            pos += 4
            return val
        if ai == 27:
            val = struct.unpack_from(">Q", data, pos)[0]
            pos += 8
            return val
        raise ValueError(f"Unsupported CBOR additional info: {ai}")

    def decode_half(raw16: int) -> float:
        sign = -1.0 if (raw16 & 0x8000) else 1.0
        exp = (raw16 >> 10) & 0x1F
        mant = raw16 & 0x03FF
        if exp == 0:
            return sign * math.ldexp(mant, -24)
        if exp == 31:
            return float("nan") if mant else (float("-inf") if sign < 0 else float("inf"))
        return sign * math.ldexp(mant + 1024, exp - 25)

    def parse_item() -> Any:
        nonlocal pos
        if pos >= n:
            raise EOFError("Unexpected end of CBOR data")
        initial = data[pos]
        pos += 1
        major = initial >> 5
        ai = initial & 0x1F

        if major == 0:  # unsigned int
            return read_uint(ai)
        if major == 1:  # negative int
            return -1 - read_uint(ai)
        if major == 2:  # byte string
            if ai == 31:
                chunks = []
                while data[pos] != 0xFF:
                    chunks.append(parse_item())
                pos += 1
                return b"".join(chunks)
            length = read_uint(ai)
            b = data[pos : pos + length]
            pos += length
            return b
        if major == 3:  # text string
            if ai == 31:
                chunks = []
                while data[pos] != 0xFF:
                    chunks.append(parse_item())
                pos += 1
                return "".join(chunks)
            length = read_uint(ai)
            s = data[pos : pos + length].decode("utf-8", errors="replace")
            pos += length
            return s
        if major == 4:  # array
            if ai == 31:
                arr = []
                while data[pos] != 0xFF:
                    arr.append(parse_item())
                pos += 1
                return arr
            length = read_uint(ai)
            return [parse_item() for _ in range(length)]
        if major == 5:  # map
            if ai == 31:
                mp = {}
                while data[pos] != 0xFF:
                    k = parse_item()
                    mp[k] = parse_item()
                pos += 1
                return mp
            length = read_uint(ai)
            mp = {}
            for _ in range(length):
                k = parse_item()
                mp[k] = parse_item()
            return mp
        if major == 6:  # tag (unwrap)
            _ = read_uint(ai)
            return parse_item()
        if major == 7:  # simple / float
            if ai == 20:
                return False
            if ai == 21:
                return True
            if ai in (22, 23):
                return None
            if ai == 24:
                v = data[pos]
                pos += 1
                return v
            if ai == 25:
                v = struct.unpack_from(">H", data, pos)[0]
                pos += 2
                return decode_half(v)
            if ai == 26:
                v = struct.unpack_from(">f", data, pos)[0]
                pos += 4
                return v
            if ai == 27:
                v = struct.unpack_from(">d", data, pos)[0]
                pos += 8
                return v
            return ai
        raise ValueError(f"Unknown CBOR major type {major}")

    return parse_item()


def unescape_lua_string_bytes(raw: bytes, start_idx: int) -> Tuple[bytes, int]:
    """
    Given raw bytes pointing at the opening `"` of a Lua string literal,
    returns (unescaped_bytes, index_after_closing_quote).
    Preserves raw binary bytes (0x80..0xFF) needed for CBOR blobs.
    """
    assert raw[start_idx] == ord('"')
    i = start_idx + 1
    n = len(raw)
    out = bytearray()
    simple = {
        ord("a"): 7,
        ord("b"): 8,
        ord("f"): 12,
        ord("n"): 10,
        ord("r"): 13,
        ord("t"): 9,
        ord("v"): 11,
        ord("\\"): ord("\\"),
        ord('"'): ord('"'),
        ord("'"): ord("'"),
        ord("\n"): ord("\n"),
    }
    while i < n:
        ch = raw[i]
        if ch == ord('"'):
            return bytes(out), i + 1
        if ch == ord("\\"):
            i += 1
            if i >= n:
                break
            esc = raw[i]
            if esc in simple:
                out.append(simple[esc])
                i += 1
            elif 48 <= esc <= 57:  # decimal \ddd (up to 3 digits)
                val = 0
                digits = 0
                while i < n and digits < 3 and 48 <= raw[i] <= 57:
                    val = val * 10 + (raw[i] - 48)
                    i += 1
                    digits += 1
                out.append(val & 0xFF)
            elif esc == ord("x") and i + 2 < n:
                out.append(int(raw[i + 1 : i + 3].decode("ascii"), 16))
                i += 3
            else:
                out.append(esc)
                i += 1
        else:
            out.append(ch)
            i += 1
    return bytes(out), n


def extract_price_db_blobs(raw: bytes) -> Dict[str, List[bytes]]:
    """
    Extracts { realm_name: [cbor_blob_bytes, ...] } from AUCTIONATOR_PRICE_DATABASE.
    """
    marker = b"AUCTIONATOR_PRICE_DATABASE"
    idx = raw.find(marker)
    if idx == -1:
        return {}
    brace = raw.find(b"{", idx)
    if brace == -1:
        return {}

    n = len(raw)
    i = brace + 1
    depth = 1
    current_realm: Optional[str] = None
    realm_blobs: Dict[str, List[bytes]] = {}

    while i < n and depth > 0:
        b = raw[i]
        if b in (32, 9, 10, 13, 44, 61):  # whitespace, ',', '='
            i += 1
            continue
        if b == ord("{"):
            depth += 1
            i += 1
            continue
        if b == ord("}"):
            depth -= 1
            if depth == 1:
                current_realm = None
            i += 1
            continue
        if b == ord("[") and i + 1 < n and raw[i + 1] == ord('"'):
            key_bytes, after = unescape_lua_string_bytes(raw, i + 1)
            key_str = key_bytes.decode("utf-8", errors="replace")
            if depth == 1 and key_str != "__dbversion":
                current_realm = key_str
                realm_blobs.setdefault(current_realm, [])
            # skip past closing `]`
            close_br = raw.find(b"]", after)
            i = (close_br + 1) if close_br != -1 else after
            continue
        if b == ord('"'):
            s_bytes, after = unescape_lua_string_bytes(raw, i)
            if depth == 2 and current_realm is not None and len(s_bytes) > 2:
                realm_blobs[current_realm].append(s_bytes)
            i = after
            continue
        i += 1

    return realm_blobs


def map_realm_to_house(realm_name: str) -> str:
    low = realm_name.lower()
    if "alliance" in low:
        return "A"
    if "horde" in low:
        return "H"
    if "neutral" in low or "blackwater" in low:
        return "BW"
    return "A"


def _as_str(val: Any) -> str:
    if isinstance(val, bytes):
        return val.decode("utf-8", errors="replace")
    return str(val)


def _norm_rec(rec: Dict[Any, Any]) -> Dict[str, Any]:
    return {_as_str(k): v for k, v in rec.items()}


def extract_item_id(item_key: Any) -> Optional[int]:
    if isinstance(item_key, int):
        return item_key if item_key > 0 else None
    s = _as_str(item_key)
    m = re.match(r"^(?:[a-zA-Z]+:)?(\d+)(?::|$)", s)
    if m:
        val = int(m.group(1))
        return val if val > 0 else None
    return None


def convert_decoded_records(
    records: Dict[Any, Any], now_ts: Optional[int] = None
) -> Dict[int, Dict[str, Any]]:
    now_ts = now_ts or int(time.time())
    by_item: Dict[int, Dict[int, Tuple[int, int, int]]] = {}  # item_id -> { day_ts: (lo, hi, qty) }
    fallback_m: Dict[int, int] = {}

    for raw_key, raw_rec in records.items():
        if not isinstance(raw_rec, dict):
            continue
        item_id = extract_item_id(raw_key)
        if not item_id:
            continue

        rec = _norm_rec(raw_rec)
        m_val = rec.get("m")
        if isinstance(m_val, (int, float)) and m_val > 0:
            prev_m = fallback_m.get(item_id)
            fallback_m[item_id] = int(m_val) if prev_m is None else min(prev_m, int(m_val))

        highs = rec.get("h") if isinstance(rec.get("h"), dict) else {}
        lows = _norm_rec(rec["l"]) if isinstance(rec.get("l"), dict) else {}
        avails = _norm_rec(rec["a"]) if isinstance(rec.get("a"), dict) else {}

        for day_k_raw, hi_v in highs.items():
            day_k = _as_str(day_k_raw)
            try:
                day_num = int(day_k)
                hi = int(hi_v)
            except (TypeError, ValueError):
                continue
            if hi <= 0:
                continue
            lo = int(lows.get(day_k, hi) or hi)
            if lo <= 0 or lo > hi:
                lo = min(lo, hi) if lo > 0 else hi
            qty = int(avails.get(day_k, 1) or 1)
            day_ts = AUCTIONATOR_EPOCH + (day_num * 86400) + 43200
            day_map = by_item.setdefault(item_id, {})
            prev = day_map.get(day_ts)
            if prev is None:
                day_map[day_ts] = (lo, hi, qty)
            else:
                day_map[day_ts] = (min(prev[0], lo), min(prev[1], hi), prev[2] + qty)

    out: Dict[int, Dict[str, Any]] = {}
    all_ids = set(by_item.keys()) | set(fallback_m.keys())
    for item_id in all_ids:
        day_map = by_item.get(item_id, {})
        if day_map:
            sorted_ts = sorted(day_map.keys())[-48:]
            candles = []
            closes = []
            prev_close = None
            last_idx = len(sorted_ts) - 1
            for idx, d_ts in enumerate(sorted_ts):
                lo, hi, qty = day_map[d_ts]
                o_val = prev_close if prev_close is not None else lo
                c_val = (lo + hi) // 2
                if idx == last_idx and fallback_m.get(item_id):
                    c_val = int(fallback_m[item_id])
                h_val = max(hi, o_val, c_val)
                l_val = min(lo, o_val, c_val)
                candles.append([d_ts, o_val, h_val, l_val, c_val, qty])
                closes.append(c_val)
                prev_close = c_val
            latest_ts = sorted_ts[-1]
            latest_p = fallback_m.get(item_id) or candles[-1][4]
            latest_q = candles[-1][5]
            med = int(statistics.median(closes))
            vel = min(90, 20 + len(candles) * 3 + min(30, int(math.log1p(max(0, latest_q)) * 4)))
            out[item_id] = {
                "p": int(latest_p),
                "q": int(latest_q),
                "n": 1,
                "t": min(now_ts, int(latest_ts)),
                "m": med,
                "v": vel,
                "c1": candles,
            }
        elif item_id in fallback_m:
            p = fallback_m[item_id]
            h_ts = (now_ts // 3600) * 3600
            out[item_id] = {
                "p": p,
                "q": 1,
                "n": 1,
                "t": now_ts - 3600,
                "m": p,
                "v": 20,
                "c1": [[h_ts, p, p, p, p, 1]],
            }
    return out


def import_auctionator_file(
    input_path: Path, max_items: int = 2500
) -> Tuple[Dict[str, Dict[int, Dict[str, Any]]], Dict[str, int]]:
    raw = input_path.read_bytes()
    blobs_by_realm = extract_price_db_blobs(raw)
    houses: Dict[str, Dict[int, Dict[str, Any]]] = {"A": {}, "H": {}, "BW": {}}
    raw_counts: Dict[str, int] = {}
    now_ts = int(time.time())

    for realm_name, blobs in blobs_by_realm.items():
        house = map_realm_to_house(realm_name)
        merged_records: Dict[Any, Any] = {}
        for blob in blobs:
            decoded = decode_cbor(blob)
            if isinstance(decoded, dict):
                merged_records.update(decoded)
        converted = convert_decoded_records(merged_records, now_ts=now_ts)
        raw_counts[f"{realm_name} ({house})"] = len(converted)
        houses[house].update(converted)

    if max_items > 0:
        all_ids = set(houses["A"]) | set(houses["H"]) | set(houses["BW"])
        if len(all_ids) > max_items:
            scored: List[Tuple[float, int]] = []
            for item_id in all_ids:
                score = 1_000_000.0 if item_id in forever_sync.PRIORITY_ITEM_IDS else 0.0
                for h in ("A", "H", "BW"):
                    q = houses[h].get(item_id)
                    if q:
                        score += float(q["t"]) / 1e7 + q["v"] * 10.0 + len(q["c1"]) * 50.0
                scored.append((score, item_id))
            scored.sort(reverse=True)
            keep = {item_id for _, item_id in scored[:max_items]}
            for h in ("A", "H", "BW"):
                houses[h] = {k: v for k, v in houses[h].items() if k in keep}

    return houses, raw_counts


def find_default_auctionator_file() -> Optional[Path]:
    wtf = Path("/Applications/World of Warcraft/_forever_/WTF/Account")
    if wtf.exists():
        matches = sorted(wtf.glob("*/SavedVariables/Auctionator.lua"))
        if matches:
            return matches[0]
    return None


def main(argv: Optional[List[str]] = None) -> int:
    default_out = Path(__file__).resolve().parent.parent / "AstralEdge" / "Data" / "SyncedMarket.lua"
    p = argparse.ArgumentParser(description="Import Auctionator SavedVariables into AstralEdge SyncedMarket.lua")
    p.add_argument("--input", help="Path to SavedVariables/Auctionator.lua")
    p.add_argument("--out", default=str(default_out), help="Target SyncedMarket.lua path")
    p.add_argument("--max-items", type=int, default=2500, help="Max items to export to Lua")
    p.add_argument("--market-key", default="default", help="Target realm ruleset marketKey (e.g. us_pvp)")
    p.add_argument("--dry-run", action="store_true", help="Decode and print summary without writing")
    args = p.parse_args(argv)

    in_path = Path(args.input) if args.input else find_default_auctionator_file()
    if not in_path or not in_path.exists():
        print("Error: Could not find SavedVariables/Auctionator.lua. Pass --input <path>.", file=sys.stderr)
        return 2

    houses, raw_counts = import_auctionator_file(in_path, max_items=args.max_items)
    print(f"[AstralEdge Import] Source: {in_path}")
    print(f"[AstralEdge Import] Decoded realms: {raw_counts}")
    print(
        f"[AstralEdge Import] Export counts (capped {args.max_items}): "
        f"A={len(houses['A'])}, H={len(houses['H'])}, BW={len(houses['BW'])}"
    )

    if not args.dry_run:
        forever_sync.export_lua(
            houses=houses,
            region="imported",
            ruleset="auctionator",
            market_key=args.market_key,
            generated_at=int(time.time()),
            out_path=Path(args.out),
        )
        print(f"[AstralEdge Import] Wrote -> {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
