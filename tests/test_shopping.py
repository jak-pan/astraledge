import re
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

ADDON_DIR = Path(__file__).resolve().parent.parent / "AstralEdge"


class TestShoppingAndCharCooldown(unittest.TestCase):
    def test_toc_and_bindings_present(self):
        toc = (ADDON_DIR / "AstralEdge.toc").read_text(encoding="utf-8")
        self.assertIn("Core\\Shopping.lua", toc)

        bindings_path = ADDON_DIR / "Bindings.xml"
        self.assertTrue(bindings_path.exists())
        bindings = bindings_path.read_text(encoding="utf-8")
        self.assertIn('name="ASTRALEDGE_SHOPPING_ADD"', bindings)
        self.assertIn("AstralEdge_QuickAddHoveredToShopping()", bindings)
        self.assertIn('name="ASTRALEDGE_SHOPPING_ADD_MATS"', bindings)
        self.assertIn("AstralEdge_QuickAddHoveredMatsToShopping()", bindings)

        root = ET.fromstring(bindings)
        binding_els = root.findall("Binding")
        headers = [el.attrib["header"] for el in binding_els if "header" in el.attrib]
        self.assertEqual(len(headers), len(set(headers)))
        self.assertEqual(headers, ["ASTRALEDGE"])
        self.assertEqual(binding_els[0].attrib.get("header"), "ASTRALEDGE")
        self.assertNotIn("header", binding_els[1].attrib)

    def test_shopping_core_api(self):
        src = (ADDON_DIR / "Core" / "Shopping.lua").read_text(encoding="utf-8")
        for sym in (
            "Shopping.GetLists",
            "Shopping.GetOrCreateListByName",
            "Shopping.CreateList",
            "Shopping.RenameList",
            "Shopping.DeleteList",
            "Shopping.AddItem",
            "Shopping.QuickAdd",
            "Shopping.AddMats",
            "Shopping.QuickAddMats",
            "Shopping.GetCraftMatsForItem",
            "ResolveQuestItemGraph",
            "GetWritByScrollID",
            "GetLearnedCrateByID",
            "Shopping.RemoveItem",
            "Shopping.MoveItem",
            "Shopping.SetQty",
            "Shopping.SetMaxPrice",
            "Shopping.EvaluateList",
            "Shopping.ResolveItemInput",
            "AstralEdge_QuickAddHoveredToShopping",
            "AstralEdge_QuickAddHoveredMatsToShopping",
        ):
            self.assertIn(sym, src)
        self.assertIn("Shopping.GetOrCreateListByName(cleanLabel)", src)

    def test_per_char_replicate_and_auto_slow_fallback(self):
        db_src = (ADDON_DIR / "Core" / "DB.lua").read_text(encoding="utf-8")
        self.assertIn("AstralEdgeDB.lastCharReplicateTs", db_src)
        self.assertIn("AstralEdgeDB.shopping", db_src)

        sc_src = (ADDON_DIR / "Core" / "Scanner.lua").read_text(encoding="utf-8")
        self.assertIn("getCharReplicateKey", sc_src)
        self.assertIn("lastCharReplicateTs", sc_src)
        self.assertIn("runAutoScanForHouse", sc_src)
        self.assertIn("Scanner.StartBrowseFullScan(false)", sc_src)

    def test_tooltip_and_terminal_shopping_integration(self):
        tip_src = (ADDON_DIR / "UI" / "Tooltip.lua").read_text(encoding="utf-8")
        self.assertIn("ns.TooltipHover", tip_src)
        self.assertIn("Shopping.QuickAdd", tip_src)
        self.assertIn("Shopping.QuickAddMats", tip_src)
        self.assertIn("Shopping List", tip_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn('key = "Shopping"', term_src)
        self.assertIn("ASTRALEDGE_SHOP_NEW_LIST", term_src)
        self.assertIn("buildShoppingRows", term_src)
        self.assertIn("SHOPPING_UPDATED", term_src)
        self.assertIn("pdShopMatsBtn", term_src)
        self.assertIn("extractDetailMats", term_src)
        self.assertIn("extractDetailItemQty", term_src)
        self.assertIn("activeProfPlanMats", term_src)

    def test_seasonal_events_fishing_and_winter_veil(self):
        writs_src = (ADDON_DIR / "Data" / "WritsData.lua").read_text(encoding="utf-8")
        self.assertIn("WritsData.FISHING", writs_src)
        self.assertIn("WritsData.WINTER", writs_src)
        self.assertIn("WritsData.LearnCrateFromTooltip", writs_src)
        self.assertIn("WritsData.PREDICTED_CATEGORIES", writs_src)
        self.assertIn("WritsData.IsPredictedCategory", writs_src)
        self.assertIn("WritsData.GetCategoryWarning", writs_src)
        pred_block = writs_src.split("WritsData.PREDICTED_CATEGORIES = {", 1)[1].split("}", 1)[0]
        self.assertIn("WINTER = true", pred_block)
        self.assertNotIn("DMF = true", pred_block)
        self.assertNotIn("FISHING = true", pred_block)
        self.assertIn("copperPerFavor", writs_src)
        for item_id in ("6533", "6889", "17197", "17708", "21301"):
            self.assertIn(item_id, writs_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn("FISHING =", term_src)
        self.assertIn("WINTER  =", term_src)
        self.assertIn("eventCatMenu", term_src)
        self.assertIn("Cost/Fav", term_src)
        self.assertIn("Cost/Rep", term_src)
        writs_rows_body = term_src.split("local function buildWritsRows", 1)[1].split("if ui.writsSummary then", 1)[0]
        self.assertNotIn('"/r"', writs_rows_body)
        self.assertNotIn('"/f"', writs_rows_body)
        self.assertIn("IsPredictedCategory", term_src)
        self.assertIn("[Prediction]", term_src)
        self.assertIn("[PREDICTION", term_src)
        cats_block = term_src.split("local eventCats = {", 1)[1].split("local eventFilterOpts", 1)[0]
        for line in cats_block.splitlines():
            if 'k = "DMF"' in line or 'k = "FISHING"' in line:
                self.assertNotIn("predicted = true", line)
            elif 'k = "WINTER"' in line:
                self.assertIn("predicted = true", line)

    def test_best_mode_prefer_faction_sell(self):
        hd_src = (ADDON_DIR / "Core" / "HouseDetect.lua").read_text(encoding="utf-8")
        self.assertIn("HouseDetect.GetFactionHouse", hd_src)
        self.assertIn("HouseDetect.GetBestSellHouse", hd_src)

        db_src = (ADDON_DIR / "Core" / "DB.lua").read_text(encoding="utf-8")
        self.assertIn("preferFactionSellInBest = true", db_src)
        self.assertIn("function DB.GetSellQuote", db_src)

        for rel in (
            ("Data", "ProfessionsData.lua"),
            ("Core", "Inventory.lua"),
        ):
            src = (ADDON_DIR.joinpath(*rel)).read_text(encoding="utf-8")
            self.assertIn("GetSellQuote", src)

        pr_src = (ADDON_DIR / "Core" / "Pricing.lua").read_text(encoding="utf-8")
        self.assertIn("preferFactionSellInBest", pr_src)
        self.assertIn("GetBestSellHouse", pr_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn("Prefer faction AH for selling in Best mode", term_src)
        self.assertIn("preferFactionSellInBest", term_src)

    def test_best_default_accessible_houses_and_scan_age_toggle(self):
        hd_src = (ADDON_DIR / "Core" / "HouseDetect.lua").read_text(encoding="utf-8")
        self.assertIn('local viewMode = "BEST"', hd_src)
        self.assertIn("local pref = HouseDetect.GetFactionHouse()", hd_src)

        db_src = (ADDON_DIR / "Core" / "DB.lua").read_text(encoding="utf-8")
        self.assertIn("useOlderPrices = true", db_src)
        self.assertIn("function DB.GetHouseLastScanTs", db_src)
        self.assertIn("function DB.GetHouseScanAge", db_src)
        self.assertIn("isQuoteFresh", db_src)

        wr_src = (ADDON_DIR / "Data" / "WritsData.lua").read_text(encoding="utf-8")
        self.assertIn("GetBestSellHouse", wr_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        for sym in ("olderBtn", "Use older AH prices", "GetHouseScanAge", "freshAgeBtn"):
            self.assertIn(sym, term_src)

    def test_house_icons_and_mode_in_settings(self):
        init_src = (ADDON_DIR / "Core" / "Init.lua").read_text(encoding="utf-8")
        for sym in ("ns.HOUSE_ICON", "ns.FormatHouseIcon", "ns.FormatHouseTag", "INV_BannerPVP_01", "INV_BannerPVP_02", "INV_Misc_Coin_02"):
            self.assertIn(sym, init_src)

        tip_src = (ADDON_DIR / "UI" / "Tooltip.lua").read_text(encoding="utf-8")
        self.assertIn("ns.FormatHouseTag", tip_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn("ns.FormatHouseTag", term_src)
        self.assertIn("T.CreatePill(settingsMenu, 104, 20, \"Mode: Single\"", term_src)
        self.assertIn('olderBtn:SetPoint("RIGHT", autoCheck, "LEFT", -10, 0)', term_src)

    def test_craft_keeps_cross_ah_and_single_mode_hides_opp_faction(self):
        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        for sym in ("buildCraftReagentRows", "pdSec2Div", "pdSec2Hdr", "pdSec2ColBar", "customIcon", "layoutHouseBtns"):
            self.assertIn(sym, term_src)

        for rel in (
            ("UI", "Tooltip.lua"),
            ("UI", "OrderBook.lua"),
            ("UI", "Chart.lua"),
            ("Core", "Shopping.lua"),
        ):
            src = (ADDON_DIR.joinpath(*rel)).read_text(encoding="utf-8")
            self.assertIn("GetAccessibleHouses", src)

    def test_tooltip_perf_hints_and_vendor_better_cleanup(self):
        tip_src = (ADDON_DIR / "UI" / "Tooltip.lua").read_text(encoding="utf-8")
        self.assertNotIn("Vendor Better", tip_src)
        self.assertNotIn("(Vendor better)", tip_src)
        self.assertNotIn("Shift+Alt: pin", tip_src)
        self.assertNotIn('"  Supply"', tip_src)
        self.assertNotIn('"  Other AH"', tip_src)
        on_item_body = tip_src.split("local function onItemTooltip", 1)[1].split("local hoveredQuestLine", 1)[0]
        self.assertNotIn("Shopping.GetCraftMatsForItem", on_item_body)
        for sym in (
            "Below Vendor",
            "isCompareTooltip",
            "detectTooltipBinding",
            "canBuy",
            "ns.FormatHouseTag(code, true, 12)",
            "listed",
            "Shift+Alt: Pin Vendor",
            "Pin Vendor",
            "Ctrl+Alt: +Shop List",
            "Ctrl+Shift: +Mats to List",
        ):
            self.assertIn(sym, tip_src)

        shop_src = (ADDON_DIR / "Core" / "Shopping.lua").read_text(encoding="utf-8")
        self.assertIn('depGraph.kind == "CRAFT" or depGraph.kind == "SUBQUEST"', shop_src)

        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        self.assertEqual(vi_src.count("function VendorItems.GetAllKnownVendorItems"), 1)
        self.assertIn("closestVendorCache", vi_src)
        self.assertIn("learnedByOutputCache", vi_src)

        wr_src = (ADDON_DIR / "Data" / "WritsData.lua").read_text(encoding="utf-8")
        self.assertIn("function WritsData.GetWritByScrollID", wr_src)
        self.assertIn("function WritsData.GetLearnedCrateByID", wr_src)

    def test_all_lua_files_within_lua51_local_limit(self):
        import check_lua

        toc_errors = []
        _, toc_errors = check_lua.verify_addon(ADDON_DIR)
        self.assertEqual(toc_errors, [])
        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn("local pd = {}", term_src)

    def test_professions_named_shopping_mats_and_schematic_fallback(self):
        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        self.assertNotIn("local skillOk =", vi_src)
        self.assertIn("findLiveTradeSkillCraft", vi_src)

        pd_src = (ADDON_DIR / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        self.assertIn("prev.outputID ~= outID", pd_src)

        tip_src = (ADDON_DIR / "UI" / "Tooltip.lua").read_text(encoding="utf-8")
        for sym in ("lastValidHover", "resolveActiveHover", "getHoveredProfessionSchematicMats"):
            self.assertIn(sym, tip_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn('elseif d.kind == "BOOST" and d.boost', term_src)
        self.assertIn('elseif d.kind == "ENCHANT" and d.enchant', term_src)
        self.assertIn("stepMats", term_src)

    def test_sync_disabled_by_default_and_best_quest_component_pricing(self):
        db_src = (ADDON_DIR / "Core" / "DB.lua").read_text(encoding="utf-8")
        self.assertIn("guildSync = false", db_src)
        self.assertIn("bnSync = false", db_src)
        self.assertIn("_syncDisabledV1", db_src)

        gs_src = (ADDON_DIR / "Core" / "GuildSync.lua").read_text(encoding="utf-8")
        self.assertIn("guildSync == true", gs_src)
        self.assertIn("bnSync == true", gs_src)

        dc_src = (ADDON_DIR / "Data" / "DemandCatalog.lua").read_text(encoding="utf-8")
        self.assertIn("function DemandCatalog.ScanActiveQuestItems(houseOverride)", dc_src)
        self.assertIn("ns.DB.GetBestQuote(subItemID, \"BEST\")", dc_src)
        self.assertIn("ahHouse =", dc_src)

        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        self.assertIn('ns.DB.GetBestQuote(m.id, "BEST")', vi_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn("ns.DemandCatalog.ScanActiveQuestItems(viewHouse)", term_src)

    def test_house_detect_faction_capitals_and_neutral_npcs(self):
        hd_src = (ADDON_DIR / "Core" / "HouseDetect.lua").read_text(encoding="utf-8")
        for sym in ("HORDE_ZONES", "orgrimmar", "thunder bluff", "undercity", "ALLIANCE_ZONES", "stormwind city", "ironforge", "darnassus", "auctioneer grizzlin"):
            self.assertIn(sym, hd_src)
        self.assertNotIn("auctioneer wabang", hd_src)
        self.assertNotIn("auctioneer golothas", hd_src)

        sc_src = (ADDON_DIR / "Core" / "Scanner.lua").read_text(encoding="utf-8")
        self.assertIn("local REP_WAIT_SEC = 90", sc_src)
        proc_body = sc_src.split("local function processReplicateList()", 1)[1].split("local agg = {}", 1)[0]
        self.assertIn("browseScanning", proc_body)
        self.assertIn("stopBrowseTicker()", proc_body)

    def test_live_craft_index_priority_and_recipe_calc_metadata(self):
        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        idx_body = vi_src.split("local function ensureCraftIndex()", 1)[1].split("local function findLiveTradeSkillCraft", 1)[0]
        self.assertGreater(idx_body.find("local liveDB ="), 0)
        self.assertLess(idx_body.find("local liveDB ="), idx_body.find("ns.BoostsData"))
        self.assertLess(idx_body.find("local liveDB ="), idx_body.find("ns.ProfessionsData.GOLD_RECIPES"))

        rc_src = (ADDON_DIR / "Core" / "RecipeCalc.lua").read_text(encoding="utf-8")
        for sym in ("PROF_CANONICAL", "outputID = resolvedOutID", "prof = reqProf", "reqSkill = reqSkill"):
            self.assertIn(sym, rc_src)

    def test_waylaid_crate_multiline_parser_scanner_and_ui(self):
        wd_src = (ADDON_DIR / "Data" / "WritsData.lua").read_text(encoding="utf-8")
        for sym in (
            "CRATE_PARSER_VER = 2",
            "normalizeCrateLine",
            "parseCrateBundleChunk",
            "AstralEdgeCrateScanTooltip",
            "readItemTooltipLines",
            "ITEM_DATA_LOAD_RESULT",
            "WritsData.ScanCrateTooltips",
            "C_TooltipInfo.GetItemByID",
            r'[^\r\n]+',
            '"\\195\\151"',
            '"\\226\\128\\162"',
            "WritsData.ScanCrateTooltips(writs)",
        ):
            self.assertIn(sym, wd_src)

        # Ensure skipWords does not strip bag/pack/fill bundles or match inside multi-byte [...] classes
        skip_block = wd_src.split("local function isIgnoredCrateLine", 1)[1].split("end\n", 1)[0]
        for bad in ('"bag"', '"slot"', '"pack "', '"fill "'):
            self.assertNotIn(bad, skip_block)
        self.assertNotIn("[xX×]", wd_src)
        self.assertNotIn("[-*•%s]", wd_src)

        # Ensure Cost/Fav is not computed from empty crate alone when hasBundles is false
        eval_crates = wd_src.split('if w.category == "CRATES" then', 1)[1].split("local marketPerFavor =", 1)[0]
        self.assertIn("elseif crateOwned > 0 and fillMarket ~= nil then", eval_crates)
        self.assertNotIn("elseif crateMarketCost ~= nil then", eval_crates)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn('widths = { 130, 80, 82, 64, 52 }', term_src)
        self.assertNotIn('itemCol = "|cff8b949eHover|r"', term_src)
        self.assertIn("Loading crate bundles automatically...", term_src)
        self.assertNotIn("hover crate", term_src)
        self.assertNotIn("hover a Waylaid Crate", term_src)

        import re
        static_block = wd_src.split("WritsData.STATIC_CRATE_BUNDLES = {", 1)[1].split("function WritsData.GetStaticCrateByName", 1)[0]
        crate_keys = re.findall(r'\["([^"]+)"\]\s*=\s*\{', static_block)
        self.assertEqual(len(crate_keys), 30)
        bundle_items = re.findall(r'\{\s*itemID\s*=\s*(\d+),\s*name\s*=\s*"([^"]+)",\s*qty\s*=\s*(\d+)\s*\}', static_block)
        self.assertGreaterEqual(len(bundle_items), 80)
        by_name = {nm: (int(iid), int(qty)) for iid, nm, qty in bundle_items}
        for iid, nm, qty in bundle_items:
            self.assertGreater(int(iid), 0)
            self.assertGreater(int(qty), 0)
        for nm, expected_id in (
            ("Tin Ore", 2771),
            ("Iron Ore", 2772),
            ("Silver Ore", 2775),
            ("Gold Ore", 2776),
            ("Mageroyal", 785),
            ("Briarthorn", 2450),
            ("Firebloom", 4625),
            ("Sungrass", 8838),
        ):
            self.assertEqual(by_name[nm][0], expected_id)
        self.assertGreaterEqual(wd_src.count("GetStaticCrateByName("), 3)

    def test_smelting_recipes_sanitize_recipedb_and_cooldown_priority(self):
        pd_src = (ADDON_DIR / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        for sym in (
            "IsTradeSkillReady",
            "GetProfessionInfoByRecipeID",
            "SanitizeRecipeDB",
            "inferRecipeProfByName",
            'nameMap["mining"] = "Mining"',
        ):
            self.assertIn(sym, pd_src)

        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        for sym in (
            "VendorItems.SMELTING_RECIPES",
            "isCooldownSpec",
            "InvalidateCraftIndex",
            "hasCooldown",
            "[3577]",
            'recipe = "Smelt Gold"',
            "reqSkill = 155",
            "id = 2776",
        ):
            self.assertIn(sym, vi_src)

        idx_body = vi_src.split("local function ensureCraftIndex()", 1)[1].split("local function findLiveTradeSkillCraft", 1)[0]
        self.assertLess(idx_body.find("SMELTING_RECIPES"), idx_body.find("for i = 1, #cdLive do"))

        tip_src = (ADDON_DIR / "UI" / "Tooltip.lua").read_text(encoding="utf-8")
        self.assertIn("craftSrc.hasCooldown", tip_src)

    def test_no_fake_req_skill_unlearned_status_and_profs_bar(self):
        pd_src = (ADDON_DIR / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        self.assertEqual(pd_src.count("function ProfessionsData.SanitizeRecipeDB"), 1)
        self.assertIn("GetRecipeSourceText", pd_src)
        self.assertIn('"Unlearned Recipe"', pd_src)
        self.assertNotIn("reqSkill = (lr.reqSkill and lr.reqSkill > 0 and lr.reqSkill) or (cur and cur.reqSkill) or 1", pd_src)

        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        self.assertNotIn("reqSkill = lr.reqSkill or 1", vi_src)
        self.assertIn("buildCuratedReqSkillLookup", vi_src)
        self.assertIn("unlearned = unlearned", vi_src)

        tip_src = (ADDON_DIR / "UI" / "Tooltip.lua").read_text(encoding="utf-8")
        self.assertIn("if craftSrc.unlearned then", tip_src)
        self.assertIn("Known!", tip_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn('local nameTag = (not r.alreadyKnown) and "|cfff0b90b*|r " or ""', term_src)
        self.assertIn("local isLocked = (r.reqSkill ~= nil and r.reqSkill > state.profCur) or false", term_src)
        self.assertIn('l = "Leveling",  w = 64', term_src)
        self.assertIn('l = "Gold Farm", w = 72', term_src)
        self.assertNotIn('l = "Mats"', term_src)
        self.assertIn('l = "All 8",     w = 46', term_src)

    def test_questie_free_writs_harvester_and_export(self):
        wd_src = (ADDON_DIR / "Data" / "WritsData.lua").read_text(encoding="utf-8")
        self.assertNotIn("WAYLAID_STARTER", wd_src)
        self.assertNotIn("loadQuestieWaylaidCrates", wd_src)
        for sym in (
            "WritsData.BUILTIN_WRITS",
            "WritsData.ScanAHWrits",
            "WritsData.ExportQuestieWritsLua",
            "expandBuiltinWrits",
            "learnedWrits",
            "resolveWritReqItemID",
            "estimateWritTierAndRep",
            "cachedMergedWrits",
        ):
            self.assertIn(sym, wd_src)

        import re
        builtin_block = wd_src.split("WritsData.BUILTIN_WRITS = {", 1)[1].split("}\n", 1)[0]
        writ_rows = re.findall(r'\{\s*q\s*=\s*(\d+),\s*w\s*=\s*(\d+),\s*r\s*=\s*(\d+)', builtin_block)
        self.assertEqual(len(writ_rows), 150)
        self.assertEqual(writ_rows[0], ("94004", "264011", "3391"))
        self.assertEqual(writ_rows[-1], ("94360", "264160", "21340"))

        cat_body = wd_src.split("function WritsData.GetCategoryItems(category)", 1)[1].split("local writByScrollIDCache = nil", 1)[0]
        self.assertIn("loadQuestieForeverWrits()", cat_body)
        self.assertIn("expandBuiltinWrits()", cat_body)
        self.assertIn("root.learnedWrits", cat_body)
        self.assertIn("if #merged == 0 then", cat_body)

        slash_src = (ADDON_DIR / "Slash.lua").read_text(encoding="utf-8")
        self.assertIn('cmd == "exportwrits"', slash_src)
        self.assertIn("showExportPopup", slash_src)

    def test_questie_free_vendor_locations_and_pins(self):
        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        for sym in (
            "VendorItems.BUILTIN_VENDORS",
            "VendorItems.BUILTIN_VENDOR_GROUPS",
            "findStandaloneVendor",
            "ns.DB.raw.vendorLocations",
        ):
            self.assertIn(sym, vi_src)
        self.assertNotIn("Closest vendor lookup requires Questie enabled.", vi_src)

    def test_pre_release_optimizations_and_publishing_files(self):
        db_src = (ADDON_DIR / "Core" / "DB.lua").read_text(encoding="utf-8")
        for sym in (
            "packCandle",
            "unpackCandle",
            "candleTs",
            "packedCandlesV1",
            "schedulePackCandlesMigration",
            "DB.EnsureInit",
            '"%.0f:%.0f:%.0f:%.0f:%.0f:%.0f"',
            "DB.GetCandleVelocityStats",
            "AstralEdgeDB.itemNames[id] = nil",
            "AstralEdgeDB.vendorSell[id] = nil",
        ):
            self.assertIn(sym, db_src)
        self.assertNotIn('"%d:%d:%d:%d:%d:%d"', db_src)

        pr_src = (ADDON_DIR / "Core" / "Pricing.lua").read_text(encoding="utf-8")
        self.assertIn("GetCandleVelocityStats", pr_src)

        gs_src = (ADDON_DIR / "Core" / "GuildSync.lua").read_text(encoding="utf-8")
        self.assertIn("syncEventRegistrations", gs_src)
        top_part, player_login_part = gs_src.split('if event == "PLAYER_LOGIN" then', 1)
        self.assertNotIn('ev:RegisterEvent("CHAT_MSG_ADDON")', top_part.split('ev = CreateFrame("Frame")', 1)[1])
        self.assertIn("syncEventRegistrations()", player_login_part)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn("ns.DB.EnsureInit", term_src)
        self.assertIn("ledgerDirty", term_src)
        self.assertIn("visRefreshElapsed >= 20.0", term_src)
        self.assertIn("RefreshVisibleKeys", term_src)
        self.assertIn("flushElapsed >= 0.4", term_src)

        repo_root = ADDON_DIR.parent
        toc_src = (ADDON_DIR / "AstralEdge.toc").read_text(encoding="utf-8")
        init_src = (ADDON_DIR / "Core" / "Init.lua").read_text(encoding="utf-8")
        sl_src = (ADDON_DIR / "Slash.lua").read_text(encoding="utf-8")
        self.assertIn("## Version: 0.1.1", toc_src)
        self.assertIn("## X-Website: https://astraledge.org/", toc_src)
        self.assertIn("## X-Discord: https://discord.gg/nBbJxP29Hp", toc_src)
        self.assertIn("## X-Curse-Project-ID: 1893268", toc_src)
        self.assertIn('ns.VERSION = "0.1.1"', init_src)
        self.assertIn('elseif cmd == "bug" or cmd == "support" then', sl_src)
        self.assertIn("Discord Support: https://discord.gg/nBbJxP29Hp", sl_src)
        self.assertNotIn('rowKey = "MAT:"', term_src)

        self.assertIn('PROFIT = { cols = { "Craft Recipe", "Cost", "Sell", "Profit", "ROI", "Act" }', term_src)
        self.assertIn('profMinAct = "ALL"', term_src)
        self.assertIn("ui.profActBtn = T.CreatePill", term_src)
        self.assertIn("Market Activity Score (0-100)", term_src)

        pkgmeta_src = (repo_root / ".pkgmeta").read_text(encoding="utf-8")
        self.assertIn("- tests", pkgmeta_src)

        web_index_path = next(
            (p for p in (repo_root / "docs" / "index.html", repo_root.parent / "astraledge-web" / "docs" / "index.html") if p.is_file()),
            None,
        )
        if web_index_path is not None:
            index_src = web_index_path.read_text(encoding="utf-8")
            self.assertIn("landing.css", index_src)
            self.assertIn("assets/screenshots/market-myquests.jpg", index_src)
            self.assertIn("https://github.com/jak-pan/astraledge", index_src)
            self.assertNotIn("YOUR_", index_src, f"Placeholder found in {web_index_path}")
            self.assertNotIn("/Users/", index_src, f"Local path found in {web_index_path}")

        for rel_doc in ("README.md", "CHANGELOG.md", "CURSEFORGE.md"):
            doc_path = repo_root / rel_doc
            self.assertTrue(doc_path.is_file(), f"Missing {rel_doc}")
            doc_txt = doc_path.read_text(encoding="utf-8")
            self.assertNotIn("/Users/", doc_txt, f"Local path found in {rel_doc}")
            self.assertNotIn("YOUR_", doc_txt, f"Placeholder found in {rel_doc}")

        # Blizzard Add-on Policy guard: no donation/Patreon/Ko-fi URLs inside in-game Lua code
        for lua_path in ADDON_DIR.rglob("*.lua"):
            lua_low = lua_path.read_text(encoding="utf-8").lower()
            self.assertNotIn("patreon.com", lua_low, f"Donation URL in {lua_path.name}")
            self.assertNotIn("ko-fi.com", lua_low, f"Donation URL in {lua_path.name}")

        for req_path in (
            "LICENSE",
            ".pkgmeta",
            ".gitignore",
            ".github/workflows/release.yml",
            ".github/workflows/ci.yml",
            ".github/ISSUE_TEMPLATE/bug_report.yml",
            ".github/ISSUE_TEMPLATE/feature_request.yml",
            ".github/ISSUE_TEMPLATE/data_report.yml",
            ".github/ISSUE_TEMPLATE/config.yml",
        ):
            self.assertTrue((repo_root / req_path).is_file(), f"Missing {req_path}")

        cfg_src = (repo_root / ".github/ISSUE_TEMPLATE/config.yml").read_text(encoding="utf-8")
        self.assertIn("https://astraledge.org/", cfg_src)
        self.assertIn("https://discord.gg/nBbJxP29Hp", cfg_src)
        self.assertNotIn("YOUR_", cfg_src)

        if web_index_path is not None:
            web_docs_root = web_index_path.parent
            for doc_asset in (
                ".nojekyll",
                "assets/icon.png",
                "assets/screenshots/events-writs.jpg",
                "assets/screenshots/market-myquests.jpg",
                "assets/screenshots/enchants-planner.jpg",
                "assets/screenshots/professions-tooltip.jpg",
                "assets/screenshots/goldfarm-vendors.jpg",
                "assets/screenshots/ledger-orderbook.jpg",
            ):
                self.assertTrue((web_docs_root / doc_asset).is_file(), f"Missing {web_docs_root / doc_asset}")

    def test_events_batch_cpu_optimizations(self):
        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        mkt_handler = term_src.split('ns.On("MARKET_UPDATED", function(itemID)', 1)[1].split('ns.On("SCAN_COMPLETE"', 1)[0]
        self.assertIn("marketRefreshPending", mkt_handler)
        self.assertNotIn("ns.Scanner.IsScanning", mkt_handler)

        wd_src = (ADDON_DIR / "Data" / "WritsData.lua").read_text(encoding="utf-8")
        scan_body = wd_src.split("function WritsData.ScanAHWrits(force)", 1)[1].split("function WritsData.GetCategorySourceInfo", 1)[0]
        self.assertIn("builtinScrollIDs", scan_body)
        self.assertIn("lastMarketVer", scan_body)

        crates_body = wd_src.split('elseif category == "CRATES" then', 1)[1].split("if writScanState.cachedMergedWrits then", 1)[0]
        self.assertIn("writScanState.cachedCrates", crates_body)

        eval_body = wd_src.split("function WritsData.EvaluateEvents(", 1)[1].split("WritsData.PREDICTED_CATEGORIES", 1)[0]
        self.assertIn("evalCacheKey", eval_body)
        self.assertIn("evalCacheResults", eval_body)
        self.assertNotIn("WritsData.ScanAHWrits()", eval_body)

        wd_tail = wd_src.split("local lastMarketCrateScan = 0", 1)[1]
        self.assertIn('ns.On("SCAN_COMPLETE"', wd_tail)
        self.assertIn("ns.Compat.GetItemName(itemID)", wd_tail)

        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        inv_body = vi_src.split("function VendorItems.InvalidateCraftIndex()", 1)[1].split("local function getQuestieModules()", 1)[0]
        self.assertIn("learnedByOutputCache = nil", inv_body)
        craft_body = vi_src.split("function VendorItems.FindCraftSource(", 1)[1].split("local function isReagentBuyable(", 1)[0]
        self.assertNotIn("learnedByOutputCount ~= cnt", craft_body)

        rc_src = (ADDON_DIR / "Core" / "RecipeCalc.lua").read_text(encoding="utf-8")
        rc_tail = rc_src.split("local lastAHRecipeScan = 0", 1)[1]
        self.assertIn('ns.On("SCAN_COMPLETE"', rc_tail)
        self.assertIn("RecipeCalc.IsRecipeItem(itemID)", rc_tail)
        self.assertIn("pendingSingleRecipes", rc_tail)

    def test_arbitrage_split_net_and_roi_columns(self):
        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn('cols = { "Item", "Route", "Buy", "Net", "ROI", "Act" }', term_src)
        self.assertIn("row.col6 = T.CreateLabel", term_src)
        self.assertIn("MAX_LIST_COLS = 6", term_src)
        arb_body = term_src.split("local function buildArbRows()", 1)[1].split("if state.pinnedArb then", 1)[0]
        self.assertIn("r.profit or 0", arb_body)
        self.assertIn("r.roi or 0", arb_body)
        self.assertIn("col6 = actCol", arb_body)

    def test_live_candles_ah_only_10s_fast_poll_and_cleanup(self):
        db_src = (ADDON_DIR / "Core" / "DB.lua").read_text(encoding="utf-8")
        for sym in (
            "LIVE_CANDLE_BUCKET_SEC = 10",
            "DB.ClearLiveCandles",
            "LIVE_CANDLE_TTL_SEC",
            'ns.On("AH_CLOSED", function()',
        ):
            self.assertIn(sym, db_src)
        prune_head = db_src.split("function DB.PruneOldData(maxDays)", 1)[1].split("local cutoff = now - (maxDays * 86400)", 1)[0]
        self.assertIn("DB.ClearLiveCandles()", prune_head)
        live_get = db_src.split('if timeframe == "LIVE" then', 1)[1].split('elseif timeframe == "4H" then', 1)[0]
        self.assertNotIn("return { c1[#c1] }", live_get)

        sc_src = (ADDON_DIR / "Core" / "Scanner.lua").read_text(encoding="utf-8")
        self.assertIn("LIVE_FAST_INTERVAL_SEC = 1.5", sc_src)
        self.assertIn("function Scanner.SetLiveFastMode(enabled)", sc_src)

        ch_src = (ADDON_DIR / "UI" / "Chart.lua").read_text(encoding="utf-8")
        self.assertIn("%02d:%02d:%02d", ch_src)
        self.assertIn("SyncLiveFastMode", ch_src)
        self.assertIn("ns.HouseDetect.IsAtAH()", ch_src)
        self.assertNotIn('chartTimeframe = "LIVE"', ch_src)

    def test_arbitrage_cpu_spike_and_incremental_patch(self):
        db_src = (ADDON_DIR / "Core" / "DB.lua").read_text(encoding="utf-8")
        # ClearLiveCandles must be hoisted outside DB.RecordLivePrice
        rec_body = db_src.split("function DB.RecordLivePrice(", 1)[1].split("function DB.RecordEmptyItem(", 1)[0]
        self.assertNotIn("function DB.ClearLiveCandles", rec_body)
        self.assertIn("local quoteChanged =", rec_body)
        self.assertIn("if quoteChanged then", rec_body)

        # GetCandleVelocityStats uses cache + trailing match without unpackCandle
        vel_body = db_src.split("function DB.GetCandleVelocityStats(", 1)[1].split("local function aggregateCandles(", 1)[0]
        self.assertIn("velStatsCache", vel_body)
        self.assertIn('string.match(raw, ":(%d+):(%d+)$")', vel_body)
        self.assertNotIn("unpackCandle", vel_body)

        pr_src = (ADDON_DIR / "Core" / "Pricing.lua").read_text(encoding="utf-8")
        for sym in (
            "function Pricing.GetArbRevision()",
            "function Pricing.PatchItemInCaches(itemID)",
            "evalCrossArbItem",
            "evalVendorArbItem",
            "evalVendorToAhItem",
            "matPriceCache",
            "combinedCacheRows",
            "math.floor((ns.GetNow() or 0) / 120)",
        ):
            self.assertIn(sym, pr_src)
        self.assertNotIn("math.floor((ns.GetNow() or 0) / 15)", pr_src)
        # Non-suffixed routes pre-check profitability before calling ComputeRoute
        nonsfx = pr_src.split("if not anySuffixed then", 1)[1].split("local routes = {}", 1)[0]
        self.assertIn("if prof > 0 and prof > bestProfit then", nonsfx)
        # MARKET_UPDATED patches single item instead of dropping all caches
        pr_tail = pr_src.split('ns.On("MARKET_UPDATED", function(itemID)', 1)[1]
        self.assertIn("Pricing.PatchItemInCaches(itemID)", pr_tail)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn("lastRenderedArbRev", term_src)
        mu_body = term_src.split('ns.On("MARKET_UPDATED", function(itemID)', 1)[1].split('ns.On("SCAN_COMPLETE"', 1)[0]
        self.assertIn("if curVer == lastRenderedMarketVer then", mu_body)
        self.assertIn("ns.Pricing.GetArbRevision() == lastRenderedArbRev", mu_body)

    def test_recipe_vendor_cheaper_than_ah_and_estimator(self):
        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        est_body = vi_src.split("function VendorItems.EstimateVendorBuyPrice(", 1)[1].split("function VendorItems.GetAllKnownVendorItems(", 1)[0]
        self.assertIn("if closestV and itemID and itemID > 0 then", est_body)
        self.assertIn("return vSell * 4, true", est_body)

        tip_src = (ADDON_DIR / "UI" / "Tooltip.lua").read_text(encoding="utf-8")
        vend_lookup_slice = tip_src.split("vInfo = (showSources", 1)[1].split("craftSrc = (showSources", 1)[0]
        self.assertNotIn("not isRecipe", vend_lookup_slice)
        self.assertIn("VendorItems.EstimateVendorBuyPrice", tip_src)
        self.assertIn('"  Vendor Cheaper"', tip_src)

        pd_src = (ADDON_DIR / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        self.assertIn("VendorItems.EstimateVendorBuyPrice", pd_src)
        self.assertIn("vendorPriceEstimated", pd_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn("ri.vendorPriceEstimated", term_src)
        self.assertIn("Vend (%s, save %s%s)", term_src)

    def test_profession_leveling_books_and_manuals(self):
        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        for sym in (
            "16072",
            "16084",
            "16083",
            "16112",
            "16113",
            "Shandrina",
            "Wulan",
            "Deneb Walker",
            "Balai Lok'Wein",
            "Old Man Heming",
            "cooking_books",
            "fa_books",
            "fishing_books",
        ):
            self.assertIn(sym, vi_src)

        pd_src = (ADDON_DIR / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        for sym in (
            "ProfessionsData.SKILL_UNLOCK_BOOKS",
            "GetCurrentCharSkillCap",
            "insertSkillUnlockBookSteps",
            "isUnlockBook = true",
        ):
            self.assertIn(sym, pd_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn("[Book %d]", term_src)
        self.assertIn("Unlock Skill Cap %d -> %d", term_src)

    def test_grouped_level_bracket_recipes_in_leveling(self):
        pd_src = (ADDON_DIR / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        for sym in (
            "FindClosestVendor",
            "local function buildStepOptions(",
            "options = buildStepOptions(",
            "isPartialRange",
            "lookupTrainerRecipe",
        ):
            self.assertIn(sym, pd_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        for sym in (
            "appendProfStepRows",
            "Level %d-%d",
            "sortSlice",
            "hasHeaders",
            "if data.isHeader then",
        ):
            self.assertIn(sym, term_src)
        self.assertNotIn("Other Bracket Options", term_src)

    def test_neutral_short_n_colored_houses_and_arrows(self):
        init_src = (ADDON_DIR / "Core" / "Init.lua").read_text(encoding="utf-8")
        for sym in (
            'BW = "N"',
            "function ns.FormatHouseShortColored(",
            "function ns.FormatArrow(",
            "ChatFrameExpandArrow",
        ):
            self.assertIn(sym, init_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        for sym in (
            "local function formatRouteDisplay(",
            "ns.FormatHouseShortColored",
            "ns.FormatArrow(10)",
            'w = 40, tip = "View Neutral (Blackwater) AH prices (15% fee)."',
            '"A:0 | H:0 | N:0"',
        ):
            self.assertIn(sym, term_src)

        tip_src = (ADDON_DIR / "UI" / "Tooltip.lua").read_text(encoding="utf-8")
        self.assertIn("ns.FormatHouseShortColored", tip_src)
        self.assertIn("ns.FormatArrow(10)", tip_src)

    def test_boosts_grouped_layout_note_wrap_tooltip_dedup_and_windfury(self):
        dc_src = (ADDON_DIR / "Data" / "DemandCatalog.lua").read_text(encoding="utf-8")
        blade_block = dc_src.split("WEAPON_BLADE = {", 1)[1].split("WEAPON_BLUNT = {", 1)[0]
        blunt_block = dc_src.split("WEAPON_BLUNT = {", 1)[1].split("WEAPON_OIL_DPS = {", 1)[0]
        for blk in (blade_block, blunt_block):
            self.assertIn("Stacks with Windfury/Flametongue Totem, Rogue Poisons, Shaman Weapon Imbues", blk)
            self.assertNotIn("blocks Windfury Totem", blk)
            self.assertNotIn("Does NOT stack with Windfury", blk)
        self.assertNotIn("Instant/Deadly Poison does NOT stack with stones", dc_src)
        self.assertNotIn("weapon imbues DO NOT stack with Weightstones", dc_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn(
            '{ key = "Boosts",   label = "Consumables", cols = { "Item", "Effect", "Buy AH", "Craft", "" },                widths = { 196, 102, 66, 54, 0 }',
            term_src,
        )
        self.assertNotIn('"Slot / Item"', term_src)
        self.assertIn("local BOOST_GROUP_ORDER = {", term_src)
        self.assertIn("local function stripBoostDuration(", term_src)
        self.assertIn("BOOST_HDR:", term_src)
        self.assertIn("BOOST_SLOT_HDR:", term_src)
        self.assertIn("pd.pdNoteBox", term_src)
        self.assertIn("setDetailNote(noteTxt)", term_src)

        boost_tip = term_src.split("local bi = self._data.boostInfo", 1)[1].split("local qi = self._data.questRowInfo", 1)[0]
        self.assertNotIn('GameTooltip:AddDoubleLine("Crafter ("', boost_tip)
        self.assertNotIn('GameTooltip:AddLine("  Mats: "', boost_tip)
        self.assertIn('GameTooltip:AddDoubleLine("Craft vs Buy AH"', boost_tip)

    def test_class_consumables_and_enchants_gear_strip_upgrade_state(self):
        dc_src = (ADDON_DIR / "Data" / "DemandCatalog.lua").read_text(encoding="utf-8")
        roles_src = dc_src.split("BoostsData.CLASS_ROLES = {", 1)[1].split("local function priceBoostTier(", 1)[0]
        rogue_blk = roles_src.split("ROGUE = {", 1)[1].split("HUNTER = {", 1)[0]
        shaman_blk = roles_src.split("SHAMAN = {", 1)[1].split("DRUID = {", 1)[0]
        druid_blk = roles_src.split("DRUID = {", 1)[1].split("MAGE = {", 1)[0]
        mage_blk = roles_src.split("MAGE = {", 1)[1].split("WARLOCK = {", 1)[0]

        self.assertIn('labelOverride = "DW (Blade x2)"', rogue_blk)
        self.assertIn("qtyMult = 2", rogue_blk)
        self.assertIn('label = "Elemental"', shaman_blk)
        self.assertIn('label = "Resto"', shaman_blk)
        self.assertNotIn("Elem/Resto", shaman_blk)
        self.assertIn('label = "Balance"', druid_blk)
        self.assertIn('label = "Resto"', druid_blk)
        self.assertNotIn("Resto/Boomkin", druid_blk)
        self.assertNotIn("ELIXIR_INT", mage_blk)

        for sym in (
            "local function resolveLiveReqLv(",
            "local function readEquippedEnchantLine(",
            "local function doesEquipMatchEntry(",
            "function EnchantsData.GetSpellIcon(",
            "function EnchantsData.StripEnchantName(",
            "function EnchantsData.StripEnchantEffect(",
            "spellID = 20034",
            "spellID = 13898",
            "spellID = 13890",
            "local displayItemID = entry.itemID",
            'id = "lg_kit_rugged", name = "Rugged Armor Kit (+5 Sta, +40 Arm)", itemID = 15564, enchantIDs = { 1843 }, reqLv = 40, minItemLv = 35',
            'id = "ch_kit_rugged", name = "Rugged Armor Kit (+5 Sta, +40 Arm)", itemID = 15564, enchantIDs = { 1843 }, reqLv = 40, minItemLv = 35',
            "itemLevel = itemLevel,",
            "lockedByItemLv = lockedByItemLv,",
            "effectiveReqLv = effReqLv,",
            'slotState = "EMPTY"',
            'slotState = "UPGRADE"',
            'slotState = "BEST"',
            "if openOnly and slotState == \"BEST\" then",
            "boostsGainSummary",
            "gearSlots",
        ):
            self.assertIn(sym, dc_src)
        self.assertNotIn("entry.itemID or entry.iconItemID or (mats[1] and mats[1].id)", dc_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn(
            '{ key = "Enchants", label = "Enchants",    cols = { "Enchant", "Effect", "Cost", "State", "" },                   widths = { 190, 96, 68, 56, 0 }',
            term_src,
        )
        for bad in ("ui.enchGearStrip", "ui.enchGearTiles", "ui.refreshEnchGearStrip"):
            self.assertNotIn(bad, term_src)
        for sym in (
            "GameTooltip.SetSpellByID",
            "r.spellID, r.displayIcon",
            "ENCH_HDR:",
            "ENCH_SLOT_HDR:",
            'setKV(1, "Current -> After", curAfterStr)',
            'setKV(2, "Mats Cost", matsCostStr)',
            '"Est "',
            "pd.sc1:SetWidth(138)",
            "sr.c1:SetWidth(hasSubIcon and 122 or 138)",
            "setDetailNote(howStr)",
            'T.CreatePill(enchantsBar, 64, 21, "Upgrades"',
            'elseif d.kind == "ENCHANT" and d.enchant and d.enchant.matsDetail',
            "trade a Blacksmith",
            '"|cffffd100iLv %d+|r"',
            "r.effectiveReqLv or e.reqLv or 1",
            "Requires item level %d+ (equipped item is iLvl %d).",
        ):
            self.assertIn(sym, term_src)

    def test_darkmoon_cost_per_ticket_sorting_and_rep_values(self):
        wd_src = (ADDON_DIR / "Data" / "WritsData.lua").read_text(encoding="utf-8")
        dmf_block = wd_src.split("WritsData.DARKMOON = {", 1)[1].split("WritsData.FISHING = {", 1)[0]
        self.assertIn("rep = 100, tickets = 1", dmf_block)
        self.assertIn("rep = 100, tickets = 20", dmf_block)
        self.assertIn("rep = 350, tickets = 0", dmf_block)
        self.assertNotIn("rep = 250,", dmf_block)

        sort_block = wd_src.split("table.sort(results, function(a, b)", 1)[1].split("writScanState.evalCacheKey", 1)[0]
        self.assertIn('if category == "DMF" then', sort_block)
        self.assertIn("a.copperPerTicket < b.copperPerTicket", sort_block)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn(
            'DMF     = { cols = { "Darkmoon Turn-in", "Tier / Tix", "Cost", "Cost/Tix", "Status" }, widths = { 140, 62, 72, 64, 68 }, sortDesc = "Sorted by Cost per Ticket" }',
            term_src,
        )
        self.assertIn('elseif cat == "DMF" and cheapest.copperPerTicket then', term_src)
        self.assertIn('valTxt = ns.FormatMoneyShort(cheapest.copperPerTicket, false) .. "/tix"', term_src)
        self.assertIn('"Cost / Ticket & Rep"', term_src)

    def test_enchanting_limited_vendors_and_no_auctionator_sell_poison(self):
        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        lim_block = vi_src.split("VendorItems.LIMITED = {", 1)[1].split("VendorItems.SUB_CRAFTS = {", 1)[0]
        for sym in (
            '["strange dust"]',
            '["lesser magic essence"]',
            '["soul dust"]',
            '["lesser astral essence"]',
            "10940",
            "10938",
            "11083",
            "10998",
        ):
            self.assertIn(sym, lim_block)
        for sym in (
            "local function sanitizeVendorPrices()",
            "C_MerchantFrame.GetItemInfo",
            "if staticRec and staticRec.limited and not rec.limited then",
            "rec.name and rec.name ~= \"\"",
        ):
            self.assertIn(sym, vi_src)

        imp_src = (ADDON_DIR / "Core" / "Import.lua").read_text(encoding="utf-8")
        self.assertNotIn("vp.byID[itemID] = { id = itemID", imp_src)

        pd_src = (ADDON_DIR / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        res_block = pd_src.split("local function resolveMatPrice(", 1)[1].split("local function initMatPool(", 1)[0]
        self.assertIn("local ahUsable = ahPrice ~= nil and (useOlder or ahFresh)", res_block)
        self.assertIn("if ahUsable and ahPrice < vendor.price then", res_block)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        self.assertIn('((vInfo and vInfo.price and vInfo.price > 0) and "Unlimited" or "NPC")', term_src)

        ob_src = (ADDON_DIR / "UI" / "OrderBook.lua").read_text(encoding="utf-8")
        self.assertIn('vInfo.limited and "Limited Vendor" or "Unlimited Vendor"', ob_src)

    def test_cross_catalog_reagent_consistency_and_live_audit(self):
        pd_src = (ADDON_DIR / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        dc_src = (ADDON_DIR / "Data" / "DemandCatalog.lua").read_text(encoding="utf-8")
        sl_src = (ADDON_DIR / "Slash.lua").read_text(encoding="utf-8")

        def extract_entries(text):
            out = []
            for line in text.splitlines():
                rm = re.search(r'recipe\s*=\s*"([^"]+)"', line)
                nm = re.search(r'name\s*=\s*"([^"]+)"', line)
                name = rm.group(1) if rm else (nm.group(1) if nm else None)
                if not name or "mats = {" not in line:
                    continue
                cm = re.search(r"crafts\s*=\s*(\d+)", line)
                crafts = int(cm.group(1)) if cm else 1
                ms = line.split("mats = {", 1)[1]
                depth = 1
                buf = []
                for ch in ms:
                    if ch == "{":
                        depth += 1
                    elif ch == "}":
                        depth -= 1
                        if depth == 0:
                            break
                    buf.append(ch)
                mats = sorted(
                    (int(m.group(1)), round(int(m.group(2)) / crafts, 2))
                    for m in re.finditer(r"id\s*=\s*(\d+)\s*,\s*qty\s*=\s*(\d+)", "".join(buf))
                )
                out.append((name, mats))
            return out

        brackets_blk = pd_src.split("ProfessionsData.BRACKETS = {", 1)[1].split("ProfessionsData.GOLD_RECIPES = {", 1)[0]
        gold_blk = pd_src.split("ProfessionsData.GOLD_RECIPES = {", 1)[1].split("local canonicalProfByLower", 1)[0]
        ench_blk = dc_src.split("EnchantsData.CATALOG = {", 1)[1].split("EnchantsData.SLOT_SHORT = {", 1)[0]
        boost_blk = dc_src.split("BoostsData.SLOTS = {", 1)[1].split("BoostsData.CLASS_ROLES = {", 1)[0]

        b_map = dict(extract_entries(brackets_blk))
        g_map = dict(extract_entries(gold_blk))

        for name in set(b_map) & set(g_map):
            self.assertEqual(b_map[name], g_map[name], f"BRACKETS vs GOLD_RECIPES mismatch for {name}")
        for name, em in extract_entries(ench_blk):
            short = re.sub(r"\s*\([^)]*\)$", "", name)
            if short in g_map:
                self.assertEqual(em, g_map[short], f"Enchants vs GOLD mismatch for {name}")
            if short in b_map:
                self.assertEqual(em, b_map[short], f"Enchants vs BRACKETS mismatch for {name}")
        for name, bm_d in extract_entries(boost_blk):
            if name in g_map:
                self.assertEqual(bm_d, g_map[name], f"Boosts vs GOLD mismatch for {name}")
            if name in b_map:
                self.assertEqual(bm_d, b_map[name], f"Boosts vs BRACKETS mismatch for {name}")

        self.assertIn('id = "bt_speed",  name = "Minor Speed (+4% Run)"', dc_src)
        self.assertIn('effect = "+4% Run Speed (Perm)"', dc_src)
        self.assertIn('string.find(low, "often ", 1, true)', dc_src)
        self.assertIn("function EnchantsData.ResolveLiveMeta(", dc_src)
        self.assertIn("ProfessionsData.GetLiveRecipeMats(", dc_src)
        self.assertIn("function ProfessionsData.GetLiveRecipeMats(", pd_src)
        self.assertIn("function ProfessionsData.AuditRecipesAgainstLive()", pd_src)
        self.assertIn('elseif cmd == "auditrecipes" then', sl_src)

        self.assertIn('{ id = 8846, qty = 30 }, { id = 13423, qty = 10 }', pd_src)
        self.assertIn('recipe = "Bolt of Mageweave", outputID = 4339, yield = 1, mats = { { id = 4338, qty = 5 } }', pd_src)
        self.assertIn('name = "Heavy Armor Kit (+3 Sta, +24 Arm)"', dc_src)
        self.assertIn('name = "Thick Armor Kit (+4 Sta, +32 Arm)"', dc_src)
        self.assertIn('id = "br_spi1",   name = "Minor Spirit (+3 Spi)"', dc_src)
        self.assertIn('id = "rng_crude",    name = "Crude Scope (+1 Dmg)"', dc_src)
        self.assertIn('{ id = 774, qty = 1 }, { id = 4359, qty = 1 }', dc_src)

        self.assertIn('recipe = "Silver Skeleton Key",         outputID = 15869,', pd_src)
        self.assertIn('recipe = "Golden Skeleton Key",       outputID = 15870,', pd_src)
        self.assertIn('recipe = "Steel Plate Helm",            outputID = 7922,', pd_src)
        self.assertIn('recipe = "Hillman\'s Shoulders",       outputID = 4251,', pd_src)
        self.assertIn('recipe = "Dense Weightstone", outputID = 12643, yield = 1, mats = { { id = 12365, qty = 1 } }', pd_src)
        self.assertIn('id = 12643, name = "Dense Weightstone",  reqLv = 35, effect = "+8 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 250, mats = { { id = 12365, qty = 1 } }', dc_src)
        self.assertIn('recipe = "Medium Armor Kit",          outputID = 2313,  crafts = 28, vendorSell = 60,   recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 2319, qty = 112 }, { id = 2320, qty = 28 } }', pd_src)
        self.assertIn('id = "ch_kit_med",    name = "Medium Armor Kit (+16 Arm)",  itemID = 2313, enchantIDs = { 16 },  reqLv = 5,  effect = "+16 Armor (Perm)", method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 100, focus = { TANK = 45 }, mats = { { id = 2319, qty = 4 }, { id = 2320, qty = 1 } }', dc_src)
        self.assertIn('id = "lg_kit_med",    name = "Medium Armor Kit (+16 Arm)",  itemID = 2313,  enchantIDs = { 16 }, reqLv = 5,  effect = "+16 Armor (Perm)", method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 100, focus = { MELEE = 45, TANK = 45, CASTER = 45, HEALER = 45, SPIRIT = 45, PVP = 45 }, mats = { { id = 2319, qty = 4 }, { id = 2320, qty = 1 } }', dc_src)
        self.assertIn('id = 20746, name = "Lesser Wizard Oil",    reqLv = 30, effect = "+16 Spell Dmg (30m)",          prof = "Enchanting", reqSkill = 200, mats = { { id = 11137, qty = 1 }, { id = 17035, qty = 2 }, { id = 3372, qty = 1 } }', dc_src)
        self.assertIn('local function isNonItemRecipeName(name)', pd_src)
        self.assertIn('if isNonItemRecipeName(nm) then\n                rawItemNames[id] = nil', pd_src)

    def test_client_profdb_builder_and_vendor_exporter(self):
        pd_src = (ADDON_DIR / "Data" / "ProfessionsData.lua").read_text(encoding="utf-8")
        vi_src = (ADDON_DIR / "Data" / "VendorItems.lua").read_text(encoding="utf-8")
        sl_src = (ADDON_DIR / "Slash.lua").read_text(encoding="utf-8")

        for sym in (
            "ProfessionsData.BUILTIN_SPELL_IDS = {",
            "ProfessionsData.BUILTIN_SKILL_REQS = {",
            "1317279",
            "1317964",
            "1306525",
            "1319165",
            "1306532",
            "1306545",
            "1319313",
            "1263001",
            "[1244431]=1",
            "[1317270]=260",
            "local function captureRecipeByID(",
            "function ProfessionsData.BuildClientRecipeDB(",
            "function ProfessionsData.ExportClientRecipeDB()",
            "function ProfessionsData.HydrateBuiltinRecipes(",
            "lastBuiltinHydrate",
            "86400",
            "GetBuildInfo",
            "InCombatLockdown",
        ):
            self.assertIn(sym, pd_src)

        self.assertIn("function VendorItems.ExportLearnedVendorsLua()", vi_src)
        for cmd in ('elseif cmd == "buildprofdb" then', 'elseif cmd == "exportprofdb" then', 'elseif cmd == "exportvendors" then'):
            self.assertIn(cmd, sl_src)

    def test_table_detail_orderbook_chart_tooltips(self):
        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        ob_src = (ADDON_DIR / "UI" / "OrderBook.lua").read_text(encoding="utf-8")
        ch_src = (ADDON_DIR / "UI" / "Chart.lua").read_text(encoding="utf-8")

        for sym in (
            "local COL_HEADER_TIPS = {",
            '["Arb:Route"]',
            '["Enchants:State"]',
            '["Writs:Verdict"]',
            '["Profs:ALL8:Ready"]',
            '["Ledger:P&L"]',
            '["Shopping:Best Price"]',
            "local KV_DEFAULT_TIPS = {",
            '["Avg Cost Basis"]',
            '["Unrealized P&L"]',
            '["Thin Supply"]',
            '["High Sell Ask"]',
            "getColHeaderTip(",
            "getKVDefaultTip(",
        ):
            self.assertIn(sym, term_src)

        self.assertIn("Cumulative Quantity", ob_src)
        self.assertIn("2-Click Safe Buy (2% Slip Guard)", ob_src)
        self.assertIn("Quick Post (Undercut & Safety Guard)", ob_src)
        self.assertIn("local OFF_ROW_TIPS = {", ob_src)

        self.assertIn("OHLC Candlesticks", ch_src)
        self.assertIn("Cross-House Price Overlay", ch_src)

    def test_intro_tour_wizard(self):
        toc = (ADDON_DIR / "AstralEdge.toc").read_text(encoding="utf-8")
        self.assertIn("UI\\Terminal.lua\nUI\\Tour.lua", toc)

        db_src = (ADDON_DIR / "Core" / "DB.lua").read_text(encoding="utf-8")
        self.assertIn("tourCompleted = false", db_src)

        term_src = (ADDON_DIR / "UI" / "Terminal.lua").read_text(encoding="utf-8")
        for sym in (
            "function Terminal.GetTourAnchors()",
            "ns.Tour.MaybeAutoStart()",
            "ns.Tour.OnTerminalHidden()",
            '"Intro Tour"',
        ):
            self.assertIn(sym, term_src)

        tour_src = (ADDON_DIR / "UI" / "Tour.lua").read_text(encoding="utf-8")
        for sym in (
            "function Tour.Start(force)",
            "function Tour.Skip()",
            "function Tour.Finish()",
            "function Tour.MaybeAutoStart()",
            "function Tour.OnTerminalHidden()",
            'pane = "LEFT"',
            'pane = "CENTER"',
            'pane = "RIGHT"',
            'ns.On("SCAN_PROGRESS"',
            'ns.On("SCAN_COMPLETE"',
            "AUCTION_HOUSE_SHOW",
            "Skip Tour",
            "Scan AH Now",
            'id = "OPTIONAL_ADDONS"',
            "Questie",
            "Syndicator",
            "showSupportBox = true",
            "https://discord.gg/nBbJxP29Hp",
        ):
            self.assertIn(sym, tour_src)

        sl_src = (ADDON_DIR / "Slash.lua").read_text(encoding="utf-8")
        self.assertIn('elseif cmd == "tour" or cmd == "wizard" or cmd == "intro" then', sl_src)


if __name__ == "__main__":
    unittest.main()
