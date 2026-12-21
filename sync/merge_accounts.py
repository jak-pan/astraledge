#!/usr/bin/env python3
"""
Pure Python 3 stdlib Multi-Account SavedVariables Merger for AstralEdge.
Reads AstralEdgeDB.markets across all local WoW accounts
(WTF/Account/*/SavedVariables/AstralEdge.lua), merges A / H / BW prices and
hourly OHLCV candles strictly per ruleset (marketKey), keeping the newest
timestamp per item, and exports to AstralEdge/Data/SyncedMarket.lua.
"""

import argparse
import re
import sys
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
import forever_sync  # noqa: E402


class LuaTableParser:
    """Minimal recursive-descent parser for WoW SavedVariables Lua table literals."""

    def __init__(self, text: str) -> None:
        self.s = text
        self.n = len(text)
        self.i = 0

    def skip_ws_comments(self) -> None:
        while self.i < self.n:
            ch = self.s[self.i]
            if ch in " \t\r\n":
                self.i += 1
            elif self.s.startswith("--", self.i):
                nl = self.s.find("\n", self.i + 2)
                self.i = self.n if nl == -1 else nl + 1
            else:
                break

    def parse_string(self) -> str:
        quote = self.s[self.i]
        self.i += 1
        out: List[str] = []
        escapes = {"n": "\n", "r": "\r", "t": "\t", "\\": "\\", '"': '"', "'": "'"}
        while self.i < self.n:
            ch = self.s[self.i]
            if ch == quote:
                self.i += 1
                return "".join(out)
            if ch == "\\":
                self.i += 1
                if self.i >= self.n:
                    break
                esc = self.s[self.i]
                if esc in escapes:
                    out.append(escapes[esc])
                    self.i += 1
                elif esc.isdigit():
                    val = 0
                    cnt = 0
                    while self.i < self.n and cnt < 3 and self.s[self.i].isdigit():
                        val = val * 10 + int(self.s[self.i])
                        self.i += 1
                        cnt += 1
                    out.append(chr(val & 0xFF))
                else:
                    out.append(esc)
                    self.i += 1
            else:
                out.append(ch)
                self.i += 1
        return "".join(out)

    def parse_number(self) -> Any:
        m = re.match(r"-?(?:0x[0-9a-fA-F]+|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)", self.s[self.i :])
        if not m:
            raise ValueError(f"Expected number at pos {self.i}")
        tok = m.group(0)
        self.i += len(tok)
        if "." in tok or "e" in tok.lower():
            return float(tok)
        return int(tok, 16) if tok.lower().startswith(("0x", "-0x")) else int(tok)

    def parse_value(self) -> Any:
        self.skip_ws_comments()
        if self.i >= self.n:
            return None
        ch = self.s[self.i]
        if ch == "{":
            return self.parse_table()
        if ch in ('"', "'"):
            return self.parse_string()
        if ch == "-" or ch.isdigit():
            return self.parse_number()
        m = re.match(r"[A-Za-z_][A-Za-z0-9_]*", self.s[self.i :])
        if m:
            word = m.group(0)
            self.i += len(word)
            if word == "true":
                return True
            if word == "false":
                return False
            if word == "nil":
                return None
            return word
        raise ValueError(f"Unexpected token '{ch}' at pos {self.i}")

    def parse_table(self) -> Any:
        assert self.s[self.i] == "{"
        self.i += 1
        arr: List[Any] = []
        mp: Dict[Any, Any] = {}
        is_dict = False
        next_idx = 1

        while self.i < self.n:
            self.skip_ws_comments()
            if self.i >= self.n:
                break
            if self.s[self.i] == "}":
                self.i += 1
                break

            if self.s[self.i] == "[":
                is_dict = True
                self.i += 1
                key = self.parse_value()
                self.skip_ws_comments()
                if self.i < self.n and self.s[self.i] == "]":
                    self.i += 1
                self.skip_ws_comments()
                if self.i < self.n and self.s[self.i] == "=":
                    self.i += 1
                val = self.parse_value()
                mp[key] = val
            else:
                # Check for bare `key = value`
                m = re.match(r"([A-Za-z_][A-Za-z0-9_]*)\s*=", self.s[self.i :])
                if m:
                    is_dict = True
                    key = m.group(1)
                    self.i += len(m.group(0))
                    val = self.parse_value()
                    mp[key] = val
                else:
                    val = self.parse_value()
                    arr.append(val)
                    mp[next_idx] = val
                    next_idx += 1

            self.skip_ws_comments()
            if self.i < self.n and self.s[self.i] in (",", ";"):
                self.i += 1

        return mp if is_dict else arr


def parse_astraledge_savedvars(path: Path) -> Dict[str, Any]:
    text = path.read_text(encoding="utf-8", errors="replace")
    m = re.search(r"AstralEdgeDB\s*=\s*\{", text)
    if not m:
        return {}
    parser = LuaTableParser(text)
    parser.i = m.end() - 1
    parsed = parser.parse_table()
    return parsed if isinstance(parsed, dict) else {}


def _parse_candle(raw: Any) -> Optional[List[int]]:
    if isinstance(raw, list) and len(raw) >= 5:
        return [
            int(raw[0]),
            int(raw[1]),
            int(raw[2]),
            int(raw[3]),
            int(raw[4]),
            int(raw[5]) if len(raw) > 5 else 0,
        ]
    if isinstance(raw, str):
        parts = raw.split(":")
        if len(parts) >= 5:
            try:
                return [
                    int(parts[0]),
                    int(parts[1]),
                    int(parts[2]),
                    int(parts[3]),
                    int(parts[4]),
                    int(parts[5]) if len(parts) > 5 else 0,
                ]
            except ValueError:
                return None
    return None


def _merge_candles(c_a: List[Any], c_b: List[Any], max_candles: int = 48) -> List[List[int]]:
    by_h: Dict[int, List[int]] = {}
    for src in (c_a, c_b):
        if not isinstance(src, list):
            continue
        for raw in src:
            c = _parse_candle(raw)
            if not c:
                continue
            hts, o, h, l, cl, v = c
            if hts not in by_h:
                by_h[hts] = [hts, o, h, l, cl, v]
            else:
                cur = by_h[hts]
                cur[2] = max(cur[2], h)
                cur[3] = min(cur[3], l)
                cur[4] = cl
                cur[5] = max(cur[5], v)
    return [by_h[k] for k in sorted(by_h.keys())[-max_candles:]]


def merge_savedvar_files(paths: List[Path], max_items_per_market: int = 2500) -> Dict[str, Dict[str, Dict[int, Dict[str, Any]]]]:
    markets: Dict[str, Dict[str, Dict[int, Dict[str, Any]]]] = {}

    for path in paths:
        db = parse_astraledge_savedvars(path)
        mkts = db.get("markets")
        if not isinstance(mkts, dict):
            continue
        for m_key, houses_tbl in mkts.items():
            if not isinstance(houses_tbl, dict):
                continue
            m_str = str(m_key)
            dst_mkt = markets.setdefault(m_str, {"A": {}, "H": {}, "BW": {}})
            for house in ("A", "H", "BW"):
                src_house = houses_tbl.get(house)
                if not isinstance(src_house, dict):
                    continue
                dst_house = dst_mkt[house]
                for raw_id, entry in src_house.items():
                    try:
                        item_id = int(raw_id)
                    except (TypeError, ValueError):
                        continue
                    if item_id <= 0 or not isinstance(entry, dict):
                        continue
                    p = int(entry.get("p") or 0)
                    t = int(entry.get("t") or 0)
                    if p <= 0 or t <= 0:
                        continue
                    q = int(entry.get("q") or 0)
                    n = int(entry.get("n") or 1)
                    m_val = int(entry.get("m") or p)
                    v = int(entry.get("v") or 20)
                    c1 = entry.get("c1") if isinstance(entry.get("c1"), list) else []

                    cur = dst_house.get(item_id)
                    if not cur:
                        dst_house[item_id] = {
                            "p": p, "q": q, "n": n, "t": t, "m": m_val, "v": v,
                            "c1": _merge_candles(c1, []),
                        }
                    else:
                        merged_c1 = _merge_candles(cur["c1"], c1)
                        if t > cur["t"]:
                            dst_house[item_id] = {
                                "p": p, "q": q, "n": n, "t": t,
                                "m": entry.get("m") and m_val or cur["m"],
                                "v": entry.get("v") and v or cur["v"],
                                "c1": merged_c1,
                            }
                        else:
                            cur["c1"] = merged_c1

    # Cap per market if huge
    if max_items_per_market > 0:
        for m_str, houses in markets.items():
            all_ids = set(houses["A"]) | set(houses["H"]) | set(houses["BW"])
            if len(all_ids) > max_items_per_market:
                scored: List[Tuple[float, int]] = []
                for item_id in all_ids:
                    score = 1_000_000.0 if item_id in forever_sync.PRIORITY_ITEM_IDS else 0.0
                    for h in ("A", "H", "BW"):
                        q = houses[h].get(item_id)
                        if q:
                            score += float(q["t"]) / 1e7 + len(q["c1"]) * 25.0
                    scored.append((score, item_id))
                scored.sort(reverse=True)
                keep = {item_id for _, item_id in scored[:max_items_per_market]}
                for h in ("A", "H", "BW"):
                    houses[h] = {k: v for k, v in houses[h].items() if k in keep}

    return markets


def discover_account_files(wtf_dir: Path) -> List[Path]:
    if not wtf_dir.exists():
        return []
    return sorted(wtf_dir.glob("*/SavedVariables/AstralEdge.lua"))


def main(argv: Optional[List[str]] = None) -> int:
    default_wtf = Path("/Applications/World of Warcraft/_forever_/WTF/Account")
    default_out = Path(__file__).resolve().parent.parent / "AstralEdge" / "Data" / "SyncedMarket.lua"

    p = argparse.ArgumentParser(description="Merge AstralEdge SavedVariables across all local WoW accounts per ruleset")
    p.add_argument("--wtf-dir", default=str(default_wtf), help="WoW WTF/Account directory")
    p.add_argument("--inputs", nargs="*", help="Explicit SavedVariables/AstralEdge.lua paths")
    p.add_argument("--out", default=str(default_out), help="Target SyncedMarket.lua path")
    p.add_argument("--max-items", type=int, default=2500, help="Max items per ruleset exported to Lua")
    p.add_argument("--dry-run", action="store_true", help="Print merged counts without writing")
    args = p.parse_args(argv)

    paths = [Path(x) for x in args.inputs] if args.inputs else discover_account_files(Path(args.wtf_dir))
    if not paths:
        print("No AstralEdge.lua SavedVariables found yet (log in & out once per account first).")
        return 0

    markets = merge_savedvar_files(paths, max_items_per_market=args.max_items)
    summary = {m: {h: len(hs[h]) for h in ("A", "H", "BW")} for m, hs in markets.items()}
    print(f"[AstralEdge Merge] Accounts scanned: {len(paths)} | Rulesets: {summary}")

    if not args.dry_run and markets:
        forever_sync.export_multi_ruleset_lua(markets, int(time.time()), Path(args.out))
        print(f"[AstralEdge Merge] Wrote -> {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
