import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "sync"))
sys.path.insert(0, str(ROOT / "tests"))

import check_lua  # noqa: E402
import demo_seed  # noqa: E402
import forever_sync  # noqa: E402


class TestForeverSync(unittest.TestCase):
    def test_all_rulesets_and_house_ids(self):
        expected = {
            "pvp": (1, 110, 113, 116),
            "normal": (2, 111, 114, 117),
            "rp": (3, 119, 120, 121),
            "hardcore": (4, 112, 115, 118),
            "rppvp": (15, 123, 124, 125),
        }
        self.assertEqual(set(forever_sync.RULESETS.keys()), set(expected.keys()))
        for name, (rs_id, a_id, h_id, bw_id) in expected.items():
            rs = forever_sync.RULESETS[name]
            self.assertEqual(rs["id"], rs_id)
            self.assertEqual(rs["houses"], {"A": a_id, "H": h_id, "BW": bw_id})

    def test_aggregate_payload_and_merge(self):
        auctions = [
            {"id": 101, "item": {"id": 13468}, "quantity": 2, "unit_price": 450000},
            {"id": 102, "item": {"id": 13468}, "quantity": 3, "unit_price": 470000},
            {"id": 103, "item": {"id": 15994}, "quantity": 5, "buyout": 125000},
        ]
        agg = forever_sync.aggregate_auction_payload(auctions)
        self.assertEqual(agg[13468][0], 450000)
        self.assertEqual(agg[13468][1], 5)
        self.assertEqual(agg[13468][2], 2)
        self.assertEqual(agg[15994][0], 25000)

    def test_hourly_candles_and_velocity(self):
        base_h = 1700000000 // 3600 * 3600
        rows = [
            (base_h + 10, base_h, 1000, 10, "1,2"),
            (base_h + 600, base_h, 1400, 12, "1,3"),
            (base_h + 1200, base_h, 800, 15, "2,3"),
            (base_h + 1800, base_h, 1200, 14, "2,4"),
            (base_h + 3700, base_h + 3600, 1250, 20, "5,6"),
        ]
        candles, med, vel = forever_sync.compute_hourly_candles(rows, max_candles=48)
        self.assertEqual(len(candles), 2)
        # First hour OHLCV: O=1000, H=1400, L=800, C=1200, V=15
        self.assertEqual(candles[0], [base_h, 1000, 1400, 800, 1200, 15])
        self.assertEqual(med, 1200)
        self.assertGreater(vel, 20)

    def test_arbitrage_fee_math_single_vs_transfer(self):
        # A=10000, H=20000, BW=14000
        # Single mode:
        #   BW->H: floor(20000 * 0.95) - 14000 = 19000 - 14000 = 5000
        #   A->BW: floor(14000 * 0.85) - 10000 = 11900 - 10000 = 1900
        # Transfer mode:
        #   A->H: floor(20000 * (1 - 0.05 - 0.01)) - 10000 = 18800 - 10000 = 8800
        houses = {
            "A": {13463: {"p": 10000, "q": 50}},
            "H": {13463: {"p": 20000, "q": 50}},
            "BW": {13463: {"p": 14000, "q": 50}},
        }
        single = forever_sync.compute_arbitrage_python(houses, 13463, mode="single")
        self.assertIsNotNone(single)
        self.assertEqual((single["src"], single["dst"]), ("BW", "H"))
        self.assertEqual(single["profit"], 5000)

        xfer = forever_sync.compute_arbitrage_python(houses, 13463, mode="transfer", transfer_fee_pct=0.01)
        self.assertIsNotNone(xfer)
        self.assertEqual((xfer["src"], xfer["dst"]), ("A", "H"))
        self.assertEqual(xfer["profit"], 8800)

    def test_sqlite_pipeline_and_lua_export_syntax(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            db_path = tmp_dir / "hist.db"
            out_lua = tmp_dir / "SyncedMarket.lua"

            conn = forever_sync.init_db(db_path)
            now_ts = 1765000000
            forever_sync.record_house_snapshot(conn, "eu_pvp", "A", {13463: (12000, 40, 4, "1,2")}, now_ts - 3600)
            forever_sync.record_house_snapshot(conn, "eu_pvp", "A", {13463: (15000, 35, 3, "2,3")}, now_ts)
            forever_sync.record_house_snapshot(conn, "eu_pvp", "BW", {13463: (9500, 25, 2, "9,10")}, now_ts)

            payload = forever_sync.build_export_payload(conn, "eu_pvp", max_items=100, now_ts=now_ts)
            conn.close()

            self.assertIn(13463, payload["A"])
            self.assertEqual(len(payload["A"][13463]["c1"]), 2)
            forever_sync.export_lua(payload, "eu", "pvp", "eu_pvp", now_ts, out_lua)

            errs = check_lua.check_lua_source(out_lua.read_text(encoding="utf-8"), str(out_lua))
            self.assertEqual(errs, [])

    def test_demo_seed_generates_valid_lua(self):
        with tempfile.TemporaryDirectory() as tmp:
            out_lua = Path(tmp) / "SyncedMarket.lua"
            demo_seed.generate_seed(out_lua, hours=24, clear=False)
            text = out_lua.read_text(encoding="utf-8")
            self.assertIn("ns.SyncedMarket", text)
            self.assertIn("[13468]", text)
            errs = check_lua.check_lua_source(text, str(out_lua))
            self.assertEqual(errs, [])


if __name__ == "__main__":
    unittest.main()
