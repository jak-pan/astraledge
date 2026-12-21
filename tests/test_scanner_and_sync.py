import re
import struct
import sys
import tempfile
import time
import unittest
from pathlib import Path
from typing import Dict, List

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "sync"))
sys.path.insert(0, str(ROOT / "tests"))

import check_lua  # noqa: E402
import forever_sync  # noqa: E402
import import_auctionator  # noqa: E402


def encode_cbor_test(obj) -> bytes:
    """Minimal CBOR encoder for test fixtures."""
    if isinstance(obj, int):
        if obj >= 0:
            if obj < 24:
                return bytes([obj])
            if obj <= 0xFF:
                return bytes([24, obj])
            if obj <= 0xFFFF:
                return bytes([25]) + struct.pack(">H", obj)
            return bytes([26]) + struct.pack(">I", obj)
        val = -1 - obj
        return bytes([0x20 | 24, val]) if val <= 0xFF else bytes([0x20 | val])
    if isinstance(obj, bytes):
        n = len(obj)
        hdr = bytes([0x40 | n]) if n < 24 else (bytes([0x40 | 24, n]) if n <= 0xFF else bytes([0x40 | 25]) + struct.pack(">H", n))
        return hdr + obj
    if isinstance(obj, str):
        b = obj.encode("utf-8")
        n = len(b)
        hdr = bytes([0x60 | n]) if n < 24 else (bytes([0x60 | 24, n]) if n <= 0xFF else bytes([0x60 | 25]) + struct.pack(">H", n))
        return hdr + b
    if isinstance(obj, list):
        return bytes([0x80 | len(obj)]) + b"".join(encode_cbor_test(x) for x in obj)
    if isinstance(obj, dict):
        return bytes([0xA0 | len(obj)]) + b"".join(
            encode_cbor_test(k) + encode_cbor_test(v) for k, v in obj.items()
        )
    raise TypeError(type(obj))


def parse_guild_packet_py(msg: str, now_ts: int) -> List[Dict]:
    m = re.match(r"^P\|(A|H|BW)\|(.+)$", msg)
    if not m:
        return []
    max_future = now_ts + 120
    out = []
    for entry in m.group(2).split(";"):
        em = re.match(r"^(\d+):(\d+):(\d+):(\d+)$", entry)
        if not em:
            continue
        item_id, price, qty, ts = (int(em.group(i)) for i in range(1, 5))
        if item_id > 0 and price > 0 and qty >= 0 and 0 < ts <= max_future:
            out.append({"house": m.group(1), "id": item_id, "p": price, "q": qty, "t": ts})
    return out


class TestScannerAndSync(unittest.TestCase):
    def test_cbor_roundtrip_and_auctionator_conversion(self):
        # Auctionator LibCBOR uses major type 2 byte strings for keys
        payload = {
            b"gr:15231:15": {
                b"m": 5034,
                b"h": {b"2530": 5290, b"2531": 5034},
                b"l": {b"2530": 5099, b"2531": 5000},
                b"a": {b"2530": 2, b"2531": 3},
            },
            b"13468": {
                b"m": 420000,
                b"h": {b"2531": 450000},
                b"l": [],
                b"a": {b"2531": 12},
            },
        }
        blob = encode_cbor_test(payload)
        decoded = import_auctionator.decode_cbor(blob)
        self.assertIn(b"gr:15231:15", decoded)
        self.assertIn(b"13468", decoded)

        converted = import_auctionator.convert_decoded_records(decoded, now_ts=1796600000)
        self.assertIn(15231, converted)
        self.assertIn(13468, converted)
        self.assertEqual(converted[15231]["p"], 5034)
        self.assertEqual(len(converted[15231]["c1"]), 2)
        self.assertEqual(converted[13468]["p"], 420000)

        with tempfile.TemporaryDirectory() as tmp:
            out_lua = Path(tmp) / "SyncedMarket.lua"
            forever_sync.export_lua(
                {"A": {}, "H": converted, "BW": {}},
                "imported",
                "auctionator",
                "default",
                1796600000,
                out_lua,
            )
            errs = check_lua.check_lua_source(out_lua.read_text(encoding="utf-8"), str(out_lua))
            self.assertEqual(errs, [])

    def test_lua_string_unescape_preserves_binary_bytes(self):
        # Lua SavedVariables encodes \000, \n, \\, \" and raw UTF-8/binary bytes
        literal = b'"\\000\\001\\n\\\\\\"ABC\\255"'
        raw, after = import_auctionator.unescape_lua_string_bytes(literal, 0)
        self.assertEqual(raw, b'\x00\x01\n\\"ABC\xff')
        self.assertEqual(after, len(literal))

    def test_guild_sync_validation_rejects_future_and_invalid(self):
        now = 1796600000
        # Valid + future-spoofed (+999s) + invalid house
        good = parse_guild_packet_py(f"P|H|13468:450000:5:{now - 30};13463:18000:20:{now + 999}", now)
        self.assertEqual(len(good), 1)
        self.assertEqual(good[0]["id"], 13468)
        self.assertEqual(parse_guild_packet_py(f"P|XX|13468:450000:5:{now}", now), [])

    def test_lua_files_and_anti_stall_hooks(self):
        addon_root = ROOT / "AstralEdge"
        checked, errors = check_lua.verify_addon(addon_root)
        self.assertEqual(errors, [])
        self.assertEqual(checked, 24)

        scanner_src = (addon_root / "Core" / "Scanner.lua").read_text(encoding="utf-8")
        for token in (
            "IsThrottledMessageSystemReady",
            "ReplicateItems",
            "REPLICATE_ITEM_LIST_UPDATE",
            "AUCTION_HOUSE_BROWSE_RESULTS_ADDED",
            "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED",
            "userYieldUntil",
            "BuildPriorityQueue",
            "StartSmartScan",
        ):
            self.assertIn(token, scanner_src)

        gs_src = (addon_root / "Core" / "GuildSync.lua").read_text(encoding="utf-8")
        self.assertIn('dist ~= "GUILD"', gs_src)
        self.assertIn("InCombatLockdown", gs_src)

        imp_src = (addon_root / "Core" / "Import.lua").read_text(encoding="utf-8")
        self.assertIn("DeserializeCBOR", imp_src)
        self.assertIn("AUCTIONATOR_PRICE_DATABASE", imp_src)

    def test_book_depth_metrics_hooks_and_analytics(self):
        addon_root = ROOT / "AstralEdge"
        db_src = (addon_root / "Core" / "DB.lua").read_text(encoding="utf-8")
        for sym in (
            "ns.ComputeBookMetricsSorted",
            "ns.ComputeBookMetricsFromMap",
            "itemMeta.bookMedian",
            "live.bm",
            "live.a2",
            "live.d5",
            "bookMedian = bm",
            "sold24h = q.s24 or 0",
        ):
            self.assertIn(sym, db_src)

        sc_src = (addon_root / "Core" / "Scanner.lua").read_text(encoding="utf-8")
        self.assertIn("ns.ComputeBookMetricsSorted(asks)", sc_src)
        self.assertIn("ns.ComputeBookMetricsFromMap(info.levels)", sc_src)
        self.assertIn("rec.levels[unitP]", sc_src)

        tip_src = (addon_root / "UI" / "Tooltip.lua").read_text(encoding="utf-8")
        self.assertIn("Book Depth", tip_src)
        self.assertIn("primaryQ.bm", tip_src)

        ob_src = (addon_root / "UI" / "OrderBook.lua").read_text(encoding="utf-8")
        self.assertIn("q.bm", ob_src)
        self.assertIn("q.d5", ob_src)


if __name__ == "__main__":
    unittest.main()
