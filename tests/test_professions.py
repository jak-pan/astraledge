import sys
import unittest
from pathlib import Path
from typing import Any, Dict, List

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))

import check_lua  # noqa: E402


def allocate_mats_py(
    mats: List[Dict[str, Any]],
    self_char: str,
    player_faction: str,
    holdings: Dict[int, List[Dict[str, Any]]],
    prices: Dict[int, Dict[str, Any]],
    vendors: Dict[int, Dict[str, Any]],
) -> Dict[str, Any]:
    """Reference Python mirror of ProfessionsData alt-pool allocation & vendor/AH pricing."""
    pool: Dict[int, Dict[str, Any]] = {}
    for m in mats:
        mid = m["id"]
        if mid not in pool:
            self_avail = 0
            same_alts = []
            opp_alts = []
            for b in holdings.get(mid, []):
                if b["char"] == self_char:
                    self_avail += b["total"]
                elif b.get("faction", player_faction) == player_faction:
                    same_alts.append(
                        {"char": b["char"], "avail": b["total"], "loc": b.get("loc", "bag")}
                    )
                else:
                    opp_alts.append(
                        {"char": b["char"], "faction": b["faction"], "avail": b["total"]}
                    )
            pool[mid] = {"self": self_avail, "same": same_alts, "opp": opp_alts}

    gross = 0
    buy_cost = 0
    saved_self = 0
    saved_alts = 0
    details = []

    for m in mats:
        mid = m["id"]
        qty = m["qty"]
        q = prices.get(mid)
        ah_p = q["p"] if q else None
        v = vendors.get(mid)
        if v and not v.get("limited"):
            unit_price = ah_p if (ah_p is not None and ah_p < v["price"]) else v["price"]
            src = "AH" if (ah_p is not None and ah_p < v["price"]) else "V"
        elif ah_p is not None:
            unit_price = ah_p
            src = "AH"
        elif v:
            unit_price = v["price"]
            src = "V*"
        else:
            unit_price = None
            src = "?"

        p = pool[mid]
        rem = qty
        used_self = min(p["self"], rem)
        p["self"] -= used_self
        rem -= used_self

        used_alts = 0
        alt_pulls = []
        for alt in p["same"]:
            if rem <= 0:
                break
            if alt["avail"] > 0:
                take = min(alt["avail"], rem)
                alt["avail"] -= take
                rem -= take
                used_alts += take
                alt_pulls.append({"char": alt["char"], "qty": take, "loc": alt["loc"]})

        to_buy = rem
        if unit_price is not None:
            gross += unit_price * qty
            buy_cost += unit_price * to_buy
            saved_self += unit_price * used_self
            saved_alts += unit_price * used_alts

        details.append(
            {
                "id": mid,
                "qty": qty,
                "used_self": used_self,
                "used_alts": used_alts,
                "alt_pulls": alt_pulls,
                "opp_qty": sum(o["avail"] for o in p["opp"]),
                "to_buy": to_buy,
                "unit_price": unit_price,
                "src": src,
            }
        )

    return {
        "gross": gross,
        "buy_cost": buy_cost,
        "saved_self": saved_self,
        "saved_alts": saved_alts,
        "details": details,
    }


REL_DIFF_MAP = {0: "optimal", 1: "medium", 2: "easy", 3: "trivial"}
DIFF_STR_MAP = {
    "optimal": "optimal",
    "medium": "medium",
    "easy": "easy",
    "trivial": "trivial",
    "grey": "trivial",
    "gray": "trivial",
    "none": "trivial",
}


def normalize_difficulty_py(raw_diff, rel_diff, num_skill_ups=None, learned=False):
    if learned is True and isinstance(num_skill_ups, (int, float)) and num_skill_ups <= 0:
        return "trivial"
    for val in (rel_diff, raw_diff):
        if isinstance(val, bool) or val is None:
            continue
        if isinstance(val, (int, float)):
            mapped = REL_DIFF_MAP.get(int(val))
            if mapped:
                return mapped
        elif isinstance(val, str):
            low = val.lower()
            if low in DIFF_STR_MAP:
                return DIFF_STR_MAP[low]
            if low.isdigit() and int(low) in REL_DIFF_MAP:
                return REL_DIFF_MAP[int(low)]
    return None


def is_live_blocked_py(lr, overlap_start: int, overlap_end: int) -> bool:
    if not lr:
        return False
    diff = normalize_difficulty_py(
        lr.get("difficulty"), lr.get("relativeDifficulty"), lr.get("numSkillUps"), lr.get("learned")
    )
    seen_at = lr.get("seenAtSkill", 999)
    if lr.get("trivialAt") is not None and overlap_start >= lr["trivialAt"]:
        return True
    if diff == "trivial" and seen_at <= overlap_start:
        return True
    if lr.get("easyAt") is not None and overlap_start >= lr["easyAt"]:
        return True
    if diff == "easy" and seen_at <= overlap_start:
        return True
    if diff == "medium" and seen_at <= overlap_start and (
        overlap_end > (seen_at + 15) or overlap_start > (seen_at + 10)
    ):
        return True
    return False


def choose_best_candidate_py(
    candidates: List[Dict[str, Any]],
    gold_recipes: List[Dict[str, Any]],
    live_recipes: List[Dict[str, Any]],
    overlap_start: int,
    overlap_end: int,
) -> Dict[str, Any]:
    live_by_name = {r["recipe"].lower(): r for r in live_recipes}
    evaluated = []

    for c in candidates:
        lr = live_by_name.get(c["recipe"].lower())
        evaluated.append(
            {
                "recipe": c["recipe"],
                "netCost": c["netCost"],
                "known": c.get("known", True),
                "fromLiveDB": False,
                "liveBlocked": is_live_blocked_py(lr, overlap_start, overlap_end),
            }
        )

    for g in gold_recipes:
        g_req = g.get("reqSkill", 1)
        g_max = g.get("maxSkill", g_req + 20)
        lr = live_by_name.get(g["recipe"].lower())
        if (
            not is_live_blocked_py(lr, overlap_start, overlap_end)
            and g_req <= overlap_start
            and overlap_end <= g_max
        ):
            evaluated.append(
                {
                    "recipe": g["recipe"],
                    "netCost": g["netCost"],
                    "known": g.get("known", True),
                    "fromLiveDB": False,
                    "liveBlocked": False,
                }
            )

    for lr in live_recipes:
        diff = normalize_difficulty_py(
            lr.get("difficulty"), lr.get("relativeDifficulty"), lr.get("numSkillUps"), lr.get("learned")
        )
        blocked = is_live_blocked_py(lr, overlap_start, overlap_end)
        if lr.get("learned") is True:
            diff_allows = diff in ("optimal", "medium")
        else:
            diff_allows = bool(lr.get("reqVerified")) and diff not in ("trivial", "easy")
        req_s = lr.get("reqSkill")
        if (
            not blocked
            and diff_allows
            and req_s
            and req_s > 0
            and req_s <= overlap_start
            and req_s >= max(1, overlap_end - 25)
        ):
            evaluated.append(
                {
                    "recipe": lr["recipe"],
                    "netCost": lr["netCost"],
                    "known": lr.get("known", True),
                    "fromLiveDB": True,
                    "liveBlocked": False,
                }
            )

    best = None
    for cand in evaluated:
        if best is None:
            best = cand
            continue
        if cand["liveBlocked"] != best["liveBlocked"]:
            if not cand["liveBlocked"]:
                best = cand
        elif cand["known"] != best["known"]:
            if cand["known"]:
                best = cand
        elif cand["netCost"] != best["netCost"]:
            if cand["netCost"] < best["netCost"]:
                best = cand
        elif cand["fromLiveDB"] and not best["fromLiveDB"]:
            best = cand
    return best


class TestProfessionsPlanner(unittest.TestCase):
    def test_alt_pool_priority_and_opposite_faction_isolation(self):
        # Need 200 Silk Cloth (4306) and 60 Empty Vial (3371)
        # Self has 50 Silk, same-faction Bankalt has 100 Silk [bank],
        # opposite-faction HordeAlt has 200 Silk (must NOT reduce to_buy!)
        mats = [{"id": 4306, "qty": 200}, {"id": 3371, "qty": 60}]
        holdings = {
            4306: [
                {"char": "Crafter-Realm", "faction": "Alliance", "total": 50, "loc": "bag"},
                {"char": "Bankalt-Realm", "faction": "Alliance", "total": 100, "loc": "bank"},
                {"char": "HordeAlt-Realm", "faction": "Horde", "total": 200, "loc": "bank"},
            ],
            3371: [],
        }
        prices = {4306: {"p": 900}, 3371: {"p": 50}}  # AH vial 50c > vendor vial 5c
        vendors = {3371: {"price": 5, "limited": False}}

        res = allocate_mats_py(
            mats=mats,
            self_char="Crafter-Realm",
            player_faction="Alliance",
            holdings=holdings,
            prices=prices,
            vendors=vendors,
        )

        silk, vial = res["details"]
        self.assertEqual(silk["used_self"], 50)
        self.assertEqual(silk["used_alts"], 100)
        self.assertEqual(silk["to_buy"], 50)
        self.assertEqual(silk["opp_qty"], 200)
        self.assertEqual(silk["alt_pulls"], [{"char": "Bankalt-Realm", "qty": 100, "loc": "bank"}])

        # Vendor vial chosen at 5c instead of 50c AH
        self.assertEqual((vial["unit_price"], vial["src"], vial["to_buy"]), (5, "V", 60))

        self.assertEqual(res["gross"], 200 * 900 + 60 * 5)
        self.assertEqual(res["saved_self"], 50 * 900)
        self.assertEqual(res["saved_alts"], 100 * 900)
        self.assertEqual(res["buy_cost"], 50 * 900 + 60 * 5)

    def test_pool_consumption_across_multiple_steps(self):
        # Two consecutive steps both need Runecloth (14047): step1 needs 40, step2 needs 60
        # Same-faction alt holds 70 total -> step1 gets 40, step2 gets remaining 30, buy 30.
        mats = [{"id": 14047, "qty": 40}, {"id": 14047, "qty": 60}]
        holdings = {
            14047: [{"char": "Mule-Realm", "faction": "Horde", "total": 70, "loc": "bag+bank"}]
        }
        prices = {14047: {"p": 1500}}
        res = allocate_mats_py(mats, "Main-Realm", "Horde", holdings, prices, {})
        self.assertEqual(res["details"][0]["used_alts"], 40)
        self.assertEqual(res["details"][0]["to_buy"], 0)
        self.assertEqual(res["details"][1]["used_alts"], 30)
        self.assertEqual(res["details"][1]["to_buy"], 30)
        self.assertEqual(res["saved_alts"], 70 * 1500)
        self.assertEqual(res["buy_cost"], 30 * 1500)

    def test_lua_files_and_symbols(self):
        addon_root = ROOT / "AstralEdge"
        checked, errors = check_lua.verify_addon(addon_root)
        self.assertEqual(errors, [])
        self.assertEqual(checked, 24)

        prof_src = (addon_root / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        self.assertIn("ProfessionsData.GetCurrentCharSkill", prof_src)
        self.assertIn("ProfessionsData.CompareAllProfessions", prof_src)
        self.assertIn("altMailPlan", prof_src)

        term_src = (addon_root / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn("Terminal.OpenProf", term_src)
        self.assertIn("ALL8", term_src)
        self.assertNotIn('l = "Mats"', term_src)

        slash_src = (addon_root / "Slash.lua").read_text(encoding="utf-8")
        self.assertIn("Mail from", slash_src)
        self.assertIn("/astraledge", slash_src)
        self.assertIn("/aedge", slash_src)
        self.assertIn('hash_SlashCmdList["/AE"]', slash_src)
        self.assertIn("ReloadUI", term_src)

    def test_no_old_brand_remnants(self):
        legacy_name = "goblin" + "tape"
        for p in ROOT.rglob("*"):
            if p.is_file() and "__pycache__" not in p.parts and p.suffix in {".lua", ".toc", ".py", ".json", ".md"}:
                content = p.read_text(encoding="utf-8").lower()
                self.assertNotIn(legacy_name, content, f"Legacy name found in {p}")

    def test_normalize_difficulty_variants(self):
        self.assertEqual(normalize_difficulty_py(None, 0, 1, True), "optimal")
        self.assertEqual(normalize_difficulty_py(None, 1, 1, True), "medium")
        self.assertEqual(normalize_difficulty_py(None, 2, 1, True), "easy")
        self.assertEqual(normalize_difficulty_py(None, 3, 1, True), "trivial")
        self.assertEqual(normalize_difficulty_py("Optimal", None, 1, True), "optimal")
        self.assertEqual(normalize_difficulty_py("grey", None, None, True), "trivial")
        self.assertEqual(normalize_difficulty_py("trivial", None, None, False), "trivial")
        # numSkillUps == 0 on a learned recipe guarantees trivial even if relativeDifficulty is missing/stale
        self.assertEqual(normalize_difficulty_py(None, 0, 0, True), "trivial")
        self.assertEqual(normalize_difficulty_py(None, 0, 0, False), "optimal")
        self.assertIsNone(normalize_difficulty_py(None, None, None, True))

    def test_trivial_and_stale_recipes_blocked_even_when_profitable(self):
        bracket_cands = [{"recipe": "Mithril Tube", "netCost": 2500}]
        # Case A: Dragonflight relativeDifficulty = 3 (trivial) for Gnomish Universal Remote
        live_rel3 = [
            {
                "recipe": "Gnomish Universal Remote",
                "reqSkill": 195,
                "seenAtSkill": 200,
                "relativeDifficulty": 3,
                "numSkillUps": 0,
                "learned": True,
                "netCost": -41900,
            }
        ]
        chosen_a = choose_best_candidate_py(bracket_cands, [], live_rel3, 200, 215)
        self.assertEqual(chosen_a["recipe"], "Mithril Tube")

        # Case B: numSkillUps == 0 even without difficulty string
        live_zeroskill = [
            {
                "recipe": "Gnomish Universal Remote",
                "reqSkill": 195,
                "seenAtSkill": 200,
                "numSkillUps": 0,
                "learned": True,
                "netCost": -41900,
            }
        ]
        chosen_b = choose_best_candidate_py(bracket_cands, [], live_zeroskill, 200, 215)
        self.assertEqual(chosen_b["recipe"], "Mithril Tube")

        # Case C: stale recipeDB entry with difficulty == None
        live_nil = [
            {
                "recipe": "Gnomish Universal Remote",
                "reqSkill": 195,
                "seenAtSkill": 200,
                "difficulty": None,
                "learned": True,
                "netCost": -41900,
            }
        ]
        chosen_c = choose_best_candidate_py(bracket_cands, [], live_nil, 200, 215)
        self.assertEqual(chosen_c["recipe"], "Mithril Tube")

        # Case D: optimal learned recipe inside range DOES beat more expensive baseline
        live_ok = [
            {
                "recipe": "Unstable Trigger",
                "reqSkill": 200,
                "seenAtSkill": 200,
                "relativeDifficulty": 0,
                "numSkillUps": 1,
                "learned": True,
                "netCost": -5000,
            }
        ]
        chosen_d = choose_best_candidate_py(bracket_cands, [], live_ok, 200, 215)
        self.assertEqual(chosen_d["recipe"], "Unstable Trigger")

    def test_gold_recipe_skill_window_and_max_skill(self):
        bracket_cands = [{"recipe": "Crimson Silk Vest", "netCost": 10000}]
        gold = [
            {"recipe": "Bolt of Mageweave", "reqSkill": 175, "maxSkill": 185, "netCost": -5000},
            {"recipe": "Future Craft", "reqSkill": 190, "maxSkill": 220, "netCost": -9000},
        ]
        # At [185-205], Bolt of Mageweave (maxSkill 185) is expired and Future Craft (req 190 > 185) isn't craftable yet
        chosen = choose_best_candidate_py(bracket_cands, gold, [], 185, 205)
        self.assertEqual(chosen["recipe"], "Crimson Silk Vest")

    def test_professions_data_audit(self):
        import re

        prof_src = (ROOT / "AstralEdge" / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        for sym in (
            "NormalizeDifficulty",
            "relativeDifficulty",
            "numSkillUps",
            "trivialAt",
            "liveBlocked",
            "maxSkill",
        ):
            self.assertIn(sym, prof_src)

        gold_block_m = re.search(
            r"ProfessionsData\.GOLD_RECIPES\s*=\s*\{(.*?)\n\}\n", prof_src, re.DOTALL
        )
        self.assertIsNotNone(gold_block_m)
        gold_block = gold_block_m.group(1)
        recipe_lines = [
            ln for ln in gold_block.splitlines() if "reqSkill =" in ln and "recipe =" in ln
        ]
        self.assertGreater(len(recipe_lines), 40)
        for ln in recipe_lines:
            self.assertIn("maxSkill =", ln, f"Missing maxSkill in GOLD_RECIPES line: {ln.strip()}")

        # Verify Enchanting [75-100] no longer uses Lesser Magic Wand, and Alchemy [205-225] no longer uses Elixir of Firepower
        ench_75_m = re.search(r"\{\s*startSkill\s*=\s*75,\s*endSkill\s*=\s*100,[^\n]+\n[^\n]+", prof_src)
        self.assertIsNotNone(ench_75_m)
        self.assertNotIn("Lesser Magic Wand", ench_75_m.group(0))

        alch_205_m = re.search(r"\{\s*startSkill\s*=\s*205,\s*endSkill\s*=\s*225,[^\n]+\n[^\n]+", prof_src)
        self.assertIsNotNone(alch_205_m)
        self.assertNotIn("Elixir of Firepower", alch_205_m.group(0))

        # Verify Heavy & Thick Armor Kits include threads in GOLD_RECIPES
        thick_ln = [ln for ln in recipe_lines if '"Thick Armor Kit"' in ln]
        self.assertEqual(len(thick_ln), 1)
        self.assertIn("4291", thick_ln[0])
        heavy_ln = [ln for ln in recipe_lines if '"Heavy Armor Kit"' in ln]
        self.assertEqual(len(heavy_ln), 1)
        self.assertIn("2321", heavy_ln[0])

        # Verify live profession schematics take precedence and Gold Farm includes BRACKETS + learnedRecipes without skillOk gate
        self.assertIn("resolveLiveOrStaticMats", prof_src)
        gf_body = prof_src.split("function ProfessionsData.EvaluateGoldFarm", 1)[1].split("function ProfessionsData.CompareAllProfessions", 1)[0]
        self.assertNotIn("local skillOk =", gf_body)
        self.assertLess(gf_body.find("local liveRdb = getRecipeDB"), gf_body.find("ProfessionsData.GOLD_RECIPES"))
        self.assertIn("ProfessionsData.BRACKETS", gf_body)
        self.assertIn("learnedRecipes", gf_body)
        self.assertIn("knownFromLive", gf_body)

    def test_profession_auto_open_and_scan_wiring(self):
        prof_src = (ROOT / "AstralEdge" / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        term_src = (ROOT / "AstralEdge" / "UI" / "Terminal.lua").read_text(encoding="utf-8")

        for sym in (
            "PROF_SKILL_LINE",
            "GetProfessionSkillLineID",
            "OpenProfessionWindow",
            "MaybeAutoScanProfession",
            "IsSessionScanned",
            "GetScannedRecipeCount",
            "TRADE_SKILL_CLOSE",
            "ProfessionsData.SPECIALIZATIONS",
            "ProfessionsData.RECIPE_SPEC",
            "GetProfessionSpecs",
            "DetectRecipeSpec",
            "PROF_SCROLL_PREFIX",
            "keepAstralEdgeOnTop",
            "keepBgUntil",
            "IsProfessionWindowOpenFor",
            "GetProfessionSpellName",
            "MarkKeepBgWindow",
            "PROFESSIONS_WINDOW_CHANGED",
            "OpenProfessionWindow(canonical, false, true, true)",
            "ResolveRecipeDetail",
            "lookupTrainerRecipe",
            "getQuestieScrollID",
            "extractRecipeRequirementsInfo",
            "scheduleScanKnownRecipes",
        ):
            self.assertIn(sym, prof_src)
        self.assertNotIn('"at_ah"', prof_src)
        self.assertIn("g.recipeSrc or (existing and existing.recipeSrc)", prof_src)

        self.assertNotIn("ProfessionsFrame.Lower", prof_src)

        gf_body = prof_src.split("function ProfessionsData.EvaluateGoldFarm", 1)[1].split("function ProfessionsData.CompareAllProfessions", 1)[0]
        self.assertIn("scrollByOut, scrollByName, true", gf_body)

        theme_src = (ROOT / "AstralEdge" / "UI" / "Theme.lua").read_text(encoding="utf-8")
        self.assertIn("SecureActionButtonTemplate", theme_src)
        self.assertIn('"PostClick"', theme_src)

        self.assertIn('STEPS  = { cols = { "Step / Recipe", "Crafts", "Cost", "Sell", "Net" }', term_src)
        self.assertIn("curSkillEdit = T.CreateEditBox(profsBar, 42, 20)", term_src)
        self.assertIn("tgtSkillEdit = T.CreateEditBox(profsBar, 42, 20)", term_src)
        self.assertIn("formatRecipeAcquisitionLine", term_src)
        self.assertNotIn("ui.profScanBtn", term_src)
        self.assertIn("ui.profSpecBtn", term_src)
        self.assertIn("ui.profMenu", term_src)
        self.assertIn("AstralEdgeProfMenu", term_src)
        self.assertIn("ui.selectProfByIndex", term_src)
        self.assertIn("ui.syncProfControls", term_src)
        self.assertIn("ui.syncProfSecureAttrs", term_src)
        self.assertIn("MarkKeepBgWindow", term_src)
        self.assertIn('"type"', term_src)
        self.assertNotIn("maybeAutoOpenCurrentProf", term_src)
        self.assertNotIn("MaybeAutoScanProfession", term_src)
        self.assertNotIn('"at_ah"', term_src)
        self.assertNotIn('"Scan!"', term_src)
        self.assertNotIn('chosen.name .. " v"', term_src)
        self.assertNotIn('pName .. " v"', term_src)
        self.assertNotIn('"Writs v"', term_src)
        self.assertNotIn('"Unfiltered (0) v"', term_src)
        self.assertIn("buildRecipeInputRow", term_src)
        self.assertNotIn('"Buy / View Recipe"', term_src)

        rc_src = (ROOT / "AstralEdge" / "Core" / "RecipeCalc.lua").read_text(encoding="utf-8")
        self.assertIn("gnomish engineer", rc_src)
        self.assertIn("goblin engineer", rc_src)
        self.assertIn("spec = reqSpec", rc_src)

        self.assertEqual(prof_src.count("function ProfessionsData.GetProfessionSpellName"), 1)
        plan_body = prof_src.split("function ProfessionsData.PlanProfession(", 1)[1].split("function ProfessionsData.EvaluateGoldFarm(", 1)[0]
        self.assertIn("buildLearnedScrollIndex", plan_body)
        self.assertIn("appendLearnedScrollCandidates", plan_body)
        self.assertIn("buildStepAlternatives", plan_body)
        self.assertIn("buildStepOptions", plan_body)
        self.assertIn("Level %d-%d", term_src)

        compat_src = (ROOT / "AstralEdge" / "Core" / "Compat.lua").read_text(encoding="utf-8")
        self.assertIn("itemNameToID", compat_src)
        self.assertIn("ensureNameIndex", compat_src)

    def test_dynamic_cost_transition_segments(self):
        prof_src = (ROOT / "AstralEdge" / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        for sym in (
            "local function buildPerCraftMats(",
            "local function scalePerCraftMats(",
            "local function buildDynamicSegments(",
            "forceSplitAt",
            "buildDynamicSegments(",
        ):
            self.assertIn(sym, prof_src)
        plan_body = prof_src.split("function ProfessionsData.PlanProfession(", 1)[1].split("function ProfessionsData.EvaluateGoldFarm(", 1)[0]
        self.assertIn("buildDynamicSegments(", plan_body)

        # Pure Python verification of 5-pt slice sweeping & transition merging
        def segment_py(cur_skill, tgt_skill, cands, force_splits):
            pts = {cur_skill, tgt_skill}
            g = (cur_skill // 5) * 5 + 5
            while g < tgt_skill:
                pts.add(g)
                g += 5
            for fs in force_splits:
                if cur_skill < fs < tgt_skill:
                    pts.add(fs)
            sorted_pts = sorted(pts)
            slices = []
            for s, e in zip(sorted_pts, sorted_pts[1:]):
                valid = [c for c in cands if c["req"] <= s and c["end"] >= e]
                valid.sort(key=lambda c: c["score"])
                w = valid[0]["name"] if valid else None
                slices.append((s, e, w))
            segs = []
            for s, e, w in slices:
                if segs and segs[-1][2] == w and s not in force_splits:
                    segs[-1] = (segs[-1][0], e, w)
                else:
                    segs.append((s, e, w))
            return segs

        cands = [
            {"name": "Lean Wolf", "req": 110, "end": 165, "score": 50},
            {"name": "Tasty Omelet", "req": 145, "end": 175, "score": 60},
            {"name": "Cheaper Scroll", "req": 160, "end": 185, "score": 20},
        ]
        # Must split at 150 (cap boundary) even though Lean Wolf wins 130..160,
        # and must split at 160 where Cheaper Scroll unlocks!
        segs = segment_py(130, 185, cands, {150})
        self.assertEqual(
            segs,
            [
                (130, 150, "Lean Wolf"),
                (150, 160, "Lean Wolf"),
                (160, 185, "Cheaper Scroll"),
            ],
        )

    def test_builtin_trainer_directory_and_pin_trainer(self):
        prof_src = (ROOT / "AstralEdge" / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        for sym in (
            "ProfessionsData.TRAINERS",
            "function ProfessionsData.FindTrainerForRecipe(",
            "Nixx Sprocketspring",
            "Oglethorpe Obnoticus",
            "Buzzek Bracketswing",
            "Roxxik",
            "Brikk Keencraft",
            "Annora",
            "Dirge Quikcleave",
            "info.trainerLoc = trLoc",
        ):
            self.assertIn(sym, prof_src)

        term_src = (ROOT / "AstralEdge" / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        for sym in (
            "pd.pdPinBtn._trainerLoc",
            '"Pin Trainer"',
            "stepTrainerLoc",
            "goldTrainerLoc",
            "specBadge",
        ):
            self.assertIn(sym, term_src)


if __name__ == "__main__":
    unittest.main()
