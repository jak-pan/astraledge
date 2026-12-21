import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "sync"))
sys.path.insert(0, str(ROOT / "tests"))

import check_lua  # noqa: E402
import forever_sync  # noqa: E402
import merge_accounts  # noqa: E402


ACCT1_LUA = """
AstralEdgeDB = {
    ["settings"] = {
        ["arbMode"] = "single",
    },
    ["markets"] = {
        ["eu_pvp"] = {
            ["A"] = {
                [13468] = {
                    ["p"] = 440000,
                    ["q"] = 18,
                    ["n"] = 4,
                    ["t"] = 1796600100,
                    ["m"] = 450000,
                    ["v"] = 85,
                    ["c1"] = {
                        { 1796598000, 445000, 450000, 440000, 440000, 18 },
                    },
                },
            },
            ["BW"] = {
                [13468] = {
                    ["p"] = 390000,
                    ["q"] = 5,
                    ["n"] = 2,
                    ["t"] = 1796600100,
                    ["c1"] = {
                        { 1796598000, 390000, 395000, 390000, 390000, 5 },
                    },
                },
            },
        },
    },
}
"""

ACCT2_LUA = """
AstralEdgeDB = {
    ["markets"] = {
        ["eu_pvp"] = {
            ["H"] = {
                [13468] = {
                    ["p"] = 495000,
                    ["q"] = 12,
                    ["n"] = 3,
                    ["t"] = 1796600200,
                    ["c1"] = {
                        { 1796598000, 495000, 500000, 490000, 495000, 12 },
                    },
                },
            },
            ["BW"] = {
                [13468] = {
                    ["p"] = 375000,
                    ["q"] = 8,
                    ["n"] = 3,
                    ["t"] = 1796600500,
                    ["c1"] = {
                        { 1796598000, 390000, 390000, 375000, 375000, 8 },
                    },
                },
            },
        },
        ["eu_hardcore"] = {
            ["A"] = {
                [13468] = {
                    ["p"] = 999999,
                    ["q"] = 1,
                    ["n"] = 1,
                    ["t"] = 1796600900,
                    ["c1"] = {
                        { 1796598000, 999999, 999999, 999999, 999999, 1 },
                    },
                },
            },
        },
    },
}
"""


class TestMultiAccountAndRuleset(unittest.TestCase):
    def test_merge_two_accounts_and_keep_rulesets_isolated(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            p1 = tmp_dir / "Acct1.lua"
            p2 = tmp_dir / "Acct2.lua"
            out_lua = tmp_dir / "SyncedMarket.lua"
            p1.write_text(ACCT1_LUA, encoding="utf-8")
            p2.write_text(ACCT2_LUA, encoding="utf-8")

            markets = merge_accounts.merge_savedvar_files([p1, p2], max_items_per_market=2500)
            self.assertIn("eu_pvp", markets)
            self.assertIn("eu_hardcore", markets)

            pvp = markets["eu_pvp"]
            # Alliance from Acct1, Horde from Acct2
            self.assertEqual(pvp["A"][13468]["p"], 440000)
            self.assertEqual(pvp["H"][13468]["p"], 495000)
            # Newer BW timestamp (1796600500 from Acct2) wins over Acct1 (1796600100)
            self.assertEqual(pvp["BW"][13468]["p"], 375000)
            self.assertEqual(pvp["BW"][13468]["t"], 1796600500)
            # Merged candle captures high=395000 (Acct1) and low=375000 (Acct2)
            self.assertEqual(pvp["BW"][13468]["c1"][0][2], 395000)
            self.assertEqual(pvp["BW"][13468]["c1"][0][3], 375000)

            # Hardcore stays strictly isolated
            hc = markets["eu_hardcore"]
            self.assertEqual(hc["A"][13468]["p"], 999999)
            self.assertEqual(hc["H"], {})

            forever_sync.export_multi_ruleset_lua(markets, 1796600900, out_lua)
            lua_text = out_lua.read_text(encoding="utf-8")
            self.assertIn('["eu_pvp"]', lua_text)
            self.assertIn('["eu_hardcore"]', lua_text)
            errs = check_lua.check_lua_source(lua_text, str(out_lua))
            self.assertEqual(errs, [])

    def test_lua_ruleset_and_bnet_hooks_present(self):
        addon_root = ROOT / "AstralEdge"
        checked, errors = check_lua.verify_addon(addon_root)
        self.assertEqual(errors, [])
        self.assertEqual(checked, 24)

        db_src = (addon_root / "Core" / "DB.lua").read_text(encoding="utf-8")
        self.assertIn("C_GameRules.IsGameRuleActive", db_src)
        self.assertIn("DB.DetectRuleset", db_src)
        self.assertIn("sm.markets", db_src)

        gs_src = (addon_root / "Core" / "GuildSync.lua").read_text(encoding="utf-8")
        self.assertIn("BNSendGameData", gs_src)
        self.assertIn("BN_CHAT_MSG_ADDON", gs_src)
        self.assertIn("ParseBNetPricePacket", gs_src)

        inv_src = (addon_root / "Core" / "Inventory.lua").read_text(encoding="utf-8")
        self.assertIn("matchesCurrentMarket", inv_src)

        slash_src = (addon_root / "Slash.lua").read_text(encoding="utf-8")
        self.assertIn("bnsync", slash_src)
        self.assertIn("ruleset", slash_src)

    def test_merge_candles_supports_packed_strings(self):
        merged = merge_accounts._merge_candles(
            ["1796600000:380000:395000:379000:385000:4"],
            [[1796600000, 381000, 390000, 375000, 375000, 7]],
        )
        self.assertEqual(len(merged), 1)
        self.assertEqual(merged[0], [1796600000, 380000, 395000, 375000, 375000, 7])


if __name__ == "__main__":
    unittest.main()
