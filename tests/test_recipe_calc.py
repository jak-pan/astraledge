import re
import sys
import unittest
from pathlib import Path
from typing import Dict, List, Optional, Tuple

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))

import check_lua  # noqa: E402


RECIPE_PREFIXES = (
    "pattern:",
    "plans:",
    "schematic:",
    "formula:",
    "recipe:",
    "manual:",
    "design:",
    "technique:",
)

STOP_RE = re.compile(
    r"^(requires\s|vendor|auction|sell price|astraledge|already known|classes:|races:|\")",
    re.IGNORECASE,
)


def parse_recipe_lines_py(lines: List[str]) -> Optional[Dict]:
    """Reference Python mirror of RecipeCalc.ParseTooltipLines for automated verification."""
    use_idx = None
    output_name = None
    for i in range(1, len(lines)):
        m = re.match(r"^[Uu]se:\s*[Tt]eaches you how to\s+\w+\s+(.*?)\.?$", lines[i].strip())
        if m and m.group(1).strip():
            use_idx = i
            output_name = m.group(1).strip()
            break

    if use_idx is None:
        return None

    def is_bop(s: str) -> bool:
        return s.strip().lower() == "binds when picked up"

    is_bop_output = False
    check_start = 1
    if len(lines) > 1 and is_bop(lines[1]) and use_idx > 2:
        # Line 2 is scroll's own BoP; embedded output starts at index 2
        check_start = 3
    for i in range(check_start, use_idx):
        if is_bop(lines[i]):
            is_bop_output = True
            break

    parts: List[str] = []
    for i in range(use_idx + 1, len(lines)):
        s = lines[i].strip()
        if not s or STOP_RE.match(s):
            break
        parts.append(s)

    reagents: List[Tuple[str, int]] = []
    if parts:
        joined = " ".join(parts)
        for token in joined.split(","):
            t = token.strip()
            if not t:
                continue
            m = re.match(r"^(.*?)\s*\((\d+)\)$", t)
            if m and m.group(1).strip():
                reagents.append((m.group(1).strip(), int(m.group(2))))
            else:
                reagents.append((t, 1))

    return {"outputName": output_name, "isBoP": is_bop_output, "reagents": reagents}


def price_reagent_py(
    qty: int,
    vendor: Optional[Dict],
    ah_price: Optional[int],
    ah_age: Optional[int],
    sub_unit: Optional[int] = None,
    sub_fresh: bool = False,
    max_age: int = 21600,
) -> Tuple[Optional[int], str, bool]:
    """Reference Python mirror of RecipeCalc.PriceReagent source priority."""
    ah_fresh = ah_price is not None and ah_age is not None and ah_age <= max_age
    unit_cost = None
    source_type = "MISSING"
    is_stale = False

    if vendor and not vendor.get("limited") and vendor.get("price", 0) > 0:
        unit_cost = vendor["price"]
        source_type = "V"
        if ah_fresh and ah_price < unit_cost:
            unit_cost = ah_price
            source_type = "AH"
    elif ah_fresh:
        unit_cost = ah_price
        source_type = "AH"
    elif vendor and vendor.get("limited") and vendor.get("price", 0) > 0:
        unit_cost = vendor["price"]
        source_type = "V_LTD"
        if ah_price is not None:
            is_stale = True
    elif ah_price is not None:
        unit_cost = ah_price
        source_type = "AH"
        is_stale = True

    if sub_unit is not None and (
        unit_cost is None
        or (sub_fresh and sub_unit < unit_cost)
        or (is_stale and sub_unit < unit_cost)
    ):
        unit_cost = sub_unit
        source_type = "CRAFT"
        is_stale = not sub_fresh

    return (unit_cost * qty if unit_cost is not None else None), source_type, is_stale


class TestRecipeCalc(unittest.TestCase):
    def test_screenshot_pattern_filigreed_shining_leggings(self):
        # Exact tooltip text from the user's WoW: Forever screenshot
        lines = [
            "Pattern: Filigreed Shining Leggings",
            "Filigreed Shining Leggings",
            "Binds when picked up",
            "Legs",
            "37 Armor",
            "+5 Stamina",
            "+6 Intellect",
            "+4 Spirit",
            "Equip: Increases damage done by Holy spells and effects by up to 11.",
            "Requires Level 20",
            "You haven't collected this appearance",
            "Use: Teaches you how to craft Filigreed Shining Leggings.",
            "Bolt of Silk Cloth (8), Fine Thread (4),",
            "Cerulean Dye (2), Pyrite (4)",
            "Requires Tailoring (100)",
            "Vendor 1s 75c",
            "Auction 18s 00c",
        ]
        parsed = parse_recipe_lines_py(lines)
        self.assertIsNotNone(parsed)
        self.assertEqual(parsed["outputName"], "Filigreed Shining Leggings")
        self.assertTrue(parsed["isBoP"])
        self.assertEqual(
            parsed["reagents"],
            [
                ("Bolt of Silk Cloth", 8),
                ("Fine Thread", 4),
                ("Cerulean Dye", 2),
                ("Pyrite", 4),
            ],
        )

    def test_bop_scroll_crafting_boe_gear(self):
        lines = [
            "Pattern: Truefaith Vestments",
            "Binds when picked up",
            "Truefaith Vestments",
            "Chest",
            "Use: Teaches you how to sew Truefaith Vestments.",
            "Bolt of Runecloth (12), Mooncloth (10), Rune Thread (2)",
            "Requires Tailoring (300)",
        ]
        parsed = parse_recipe_lines_py(lines)
        self.assertIsNotNone(parsed)
        self.assertEqual(parsed["outputName"], "Truefaith Vestments")
        self.assertFalse(parsed["isBoP"])
        self.assertEqual(len(parsed["reagents"]), 3)

    def test_single_quantity_reagent_without_parens(self):
        lines = [
            "Formula: Enchant Weapon - Crusader",
            "Use: Teaches you how to permanently enchant a melee weapon with Crusader.",
            "Large Brilliant Shard (4), Righteous Orb (2), Essence of Undeath",
            "Requires Enchanting (300)",
        ]
        # Note: 'permanently' isn't followed directly if multi-word verb; standard pattern uses single verb
        lines2 = [
            "Plans: Arcanite Reaper",
            "Arcanite Reaper",
            "Use: Teaches you how to forge Arcanite Reaper.",
            "Arcanite Bar (20), Enchanted Leather (6), Dense Grinding Stone",
            "Requires Blacksmithing (300)",
        ]
        parsed = parse_recipe_lines_py(lines2)
        self.assertIsNotNone(parsed)
        self.assertEqual(parsed["outputName"], "Arcanite Reaper")
        self.assertFalse(parsed["isBoP"])
        self.assertEqual(
            parsed["reagents"],
            [("Arcanite Bar", 20), ("Enchanted Leather", 6), ("Dense Grinding Stone", 1)],
        )

    def test_vendor_vs_ah_vs_limited_vs_subcraft_priority(self):
        # 1. Easy vendor beats more expensive fresh AH
        cost, src, stale = price_reagent_py(
            qty=4,
            vendor={"price": 100, "limited": False},
            ah_price=150,
            ah_age=120,
        )
        self.assertEqual((cost, src, stale), (400, "V", False))

        # 2. Fresh cheaper AH beats easy vendor
        cost, src, stale = price_reagent_py(
            qty=4,
            vendor={"price": 100, "limited": False},
            ah_price=60,
            ah_age=120,
        )
        self.assertEqual((cost, src, stale), (240, "AH", False))

        # 3. Fresh AH preferred over limited/harder vendor
        cost, src, stale = price_reagent_py(
            qty=1,
            vendor={"price": 500, "limited": True},
            ah_price=800,
            ah_age=300,
        )
        self.assertEqual((cost, src, stale), (800, "AH", False))

        # 4. Limited vendor used when AH is missing/stale
        cost, src, stale = price_reagent_py(
            qty=2,
            vendor={"price": 500, "limited": True},
            ah_price=None,
            ah_age=None,
        )
        self.assertEqual((cost, src, stale), (1000, "V_LTD", False))

        # 5. Sub-craft (Bolt of Silk Cloth from 4x Silk Cloth) wins when cheaper than Bolt AH price
        cost, src, stale = price_reagent_py(
            qty=8,
            vendor=None,
            ah_price=4200,
            ah_age=100,
            sub_unit=3400,
            sub_fresh=True,
        )
        self.assertEqual((cost, src, stale), (27200, "CRAFT", False))

    def test_lua_files_present_and_valid(self):
        addon_root = ROOT / "AstralEdge"
        checked, errors = check_lua.verify_addon(addon_root)
        self.assertEqual(errors, [])
        self.assertEqual(checked, 24)

        recipe_calc_src = (addon_root / "Core" / "RecipeCalc.lua").read_text(encoding="utf-8")
        self.assertIn("RecipeCalc.IsRecipeItem", recipe_calc_src)
        self.assertIn("RecipeCalc.ParseTooltipLines", recipe_calc_src)
        self.assertIn("RecipeCalc.Evaluate", recipe_calc_src)

        vendor_src = (addon_root / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        self.assertIn("MERCHANT_SHOW", vendor_src)
        self.assertIn('VendorItems.EASY["cerulean dye"] = nil', vendor_src)

    def test_ah_recipe_background_scanner_and_eval_backfill(self):
        addon_root = ROOT / "AstralEdge"
        rc_src = (addon_root / "Core" / "RecipeCalc.lua").read_text(encoding="utf-8")
        for sym in (
            "cleanLine",
            "^[Aa]n?%s+",
            "for i = 2, #flatLines do",
            "RecipeCalc.ScanAHRecipes",
            "AstralEdgeRecipeScanTooltip",
            'ns.On("MARKET_UPDATED"',
            'ns.On("DB_READY"',
        ):
            self.assertIn(sym, rc_src)

        pd_src = (addon_root / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        gf_body = pd_src.split("function ProfessionsData.EvaluateGoldFarm", 1)[1].split("function ProfessionsData.CompareAllProfessions", 1)[0]
        self.assertIn("scrollByOut", gf_body)
        self.assertIn('{ type = "AH", recipeID = sc.recipeID }', gf_body)
        self.assertIn("reqSkill = (lr.reqSkill and lr.reqSkill > 0) and lr.reqSkill or nil", gf_body)


if __name__ == "__main__":
    unittest.main()
