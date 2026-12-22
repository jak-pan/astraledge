import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))

import check_lua  # noqa: E402


class TestMultiAccountAndRuleset(unittest.TestCase):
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


if __name__ == "__main__":
    unittest.main()
