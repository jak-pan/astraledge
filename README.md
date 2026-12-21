# AstralEdge

**AstralEdge** is a standalone TradingView-style Auction House terminal, 3-house arbitrage finder, profession & enchant planner, event optimizer, and account-wide economy ledger built for **World of Warcraft: Forever** (`## Interface: 16001`).

- **Zero Required Dependencies** — works completely standalone (`Questie` and `Syndicator` are strictly optional integrations).
- **Website & Interactive Preview:** [https://astraledge.org/](https://astraledge.org/)
- **Discord Support:** [Join Discord Community](https://discord.gg/nBbJxP29Hp)
- **Bug Tracker:** [GitHub Issues](https://github.com/jak-pan/astraledge/issues) | [Discussions](https://github.com/jak-pan/astraledge/discussions)

---

## Highlights

- **Strict 3-House Isolation (`Alliance` / `Horde` / `Blackwater`):**
  Detects faction AHs (`5%` cut) and Neutral Blackwater hubs (`Booty Bay`, `Gadgetzan`, `Everlook`, `Ratchet` — `15%` cut). Quotes and order books stay strictly isolated per house, and older scans never overwrite fresher data.
- **TradingView Charts & Live Ask Order Book:**
  - Interactive `1H`, `4H`, `1D`, and AH-only `LIVE` (`10s` fast poll / `1m`) candlestick charts with 7-day median reference line, cross-house spread overlay, and hover OHLCV readout.
  - Live `C_AuctionHouse` ask depth ladder (`<=2%` slippage guard), hardware-safe Quick-Buy & Quick-Post (with `<70%` median / below-cost guards), and account-wide alt holdings breakdown.
- **9-Tab Economy Terminal:**
  - **`Arbitrage`:** Single-Account (`N <-> A/H`, `V->AH`, `AH->V`, `Craft`) or 2-Account Transfer (`A <-> H` via Blackwater) flips with separate sortable **`Net`** and **`ROI%`** columns plus thin-book, outlier, and skip-sell-BW filters (`Arbitrage Mode` lives in Settings).
  - **`Market`:** Filtered market views for **All**, **Raid**, **Quests**, **My Quests** (live Quest Log + sub-quest dependency pricing), and **Staples**.
  - **`Consumables`:** Class- and level-aware buff planner (Weapon Stones & Oils, Scopes, Elixirs, Food, Alcohol, Potions, Flasks) using WoW: Forever stacking rules and auto-detected equipped weapon types.
  - **`Enchants`:** Slot-by-slot gear upgrade planner covering Trade Enchants, Weapon Chains/Counterweights, Shield Spikes, Scopes, and Armor Kits — checks equipped item levels (`iLv`) and minimum character level before recommending upgrades.
  - **`Events`:**
    - **Craftsman's Writs:** All **150** WoW: Forever writs built in, ranking `cost/rep`, `Buy` vs `Craft` vs `Swap` paths, quartermaster NPCs, and daily progress.
    - **Waylaid Crates:** Built-in **30**-crate catalog with live tooltip bundle learning and `c/favor` ranking.
    - **Darkmoon Faire:** Turn-ins and epic card decks ranked by cost per ticket/rep (`Cost/Rep`).
    - **Stranglethorn Fishing Extravaganza** & **Winter Veil (Prediction)** prep tabs.
  - **`Professions`:** Grouped skill brackets (`1–300`), specialization badges (e.g. Gnomish/Goblin Engineering), **Gold Farm** profitability with sortable **`Act`** (Market Activity `0–100`) column and `Activity` filter (`All` / `Med+` / `High`), **All 8** profession cost comparison using alt inventories, auto-open background profession sync, and **2,466** built-in WoW: Forever recipe IDs with silent daily client hydration.
  - **`Ledger`:** Account-wide holdings across bags, bank, mail, and active auctions plus weighted-average cost basis and realized P&L.
  - **`Shopping`:** Multi-list shopping tracker with owned counts, cheapest source (`AH` / `Vend` / `Craft`), and max-price caps.
  - **`Search`:** Instant cross-house search across all tracked items and random-enchant suffixes.
- **Rich Item Tooltips & Standalone Map Pins:**
  - Cross-AH prices, 7-day trend, disenchant expected value, live craft cost, alt holdings, and **Closest Vendor** with built-in coordinates + self-learning merchant discovery.
  - Modifier hotkeys on hovered items:
    - `Shift` — Detailed vendor & craft reagent breakdown
    - `Alt` — Crafted output preview (on recipes & formulas)
    - `Shift+Alt` — Pin closest vendor on World Map (`C_Map` / TomTom)
    - `Ctrl+Alt` — Quick-add item to Shopping List
    - `Ctrl+Shift` — Add all crafting materials to an item-named Shopping List
- **Smart Anti-Stall Scanner:**
  - Automatic 15-minute `ReplicateItems` snapshot when visiting any AH (chunked processing with automatic slow-scan fallback and 4s yield when you buy, post, or search) plus tiered `Smart Scan`.
- **Optional Python Sync Tools (`sync/`):**
  - Zero-dependency Python 3 stdlib scripts (`sync/forever_sync.py`, `sync/merge_accounts.py`, `sync/import_auctionator.py`) for syncing Blizzard Forever API snapshots or merging SavedVariables across multiple local accounts.
- **Optional Addon Integrations (`Questie` & `Syndicator`):**
  - **Questie (optional):** Adds live AH buyout, craft cost, and vendor prices to Questie's Quest Tracker tooltips, expands Closest Vendor map pins worldwide, and resolves sub-quest items in **Market -> My Quests**. *(AstralEdge's 150 Craftsman's Writs, capital/neutral vendors, and main features already work without Questie.)*
  - **Syndicator (optional):** Automatically imports bag, bank, and mail inventories across all alts for **Ledger**, **Professions**, and tooltips.
  - **Zero Required Dependencies:** Both addons are strictly optional.

---

## Installation

1. Download **`AstralEdge-0.1.0.zip`** (or the latest release zip) from [GitHub Releases](https://github.com/jak-pan/astraledge/releases) *(CurseForge listing coming soon)*.
2. Extract the `AstralEdge` folder into your WoW: Forever AddOns folder:
   - **Windows:** `World of Warcraft\_forever_\Interface\AddOns\AstralEdge`
   - **macOS:** `World of Warcraft/_forever_/Interface/AddOns/AstralEdge`
3. Restart WoW (or `/reload`), open the minimap button or type `/ae`, and visit your Auction House to populate local prices.

> **Developer note:** A local test suite (`tests/check_lua.py` + `unittest`) and optional sample seed script (`python3 sync/demo_seed.py` / `--clear`) are included in the repository only and excluded from release `.zip` packages.

---

## Key Slash Commands

Use `/ae`, `/aedge`, or `/astraledge`:

- `/ae` — Toggle the AstralEdge terminal
- `/ae scan` | `/ae fullscan` | `/ae autoscan [on|off]` — Tiered Smart Scan, full replicate scan, or toggle 15m auto-scan
- `/ae arb` | `/ae mode` | `/ae hidethin [all|faction|off]` | `/ae hideoutliers [on|off]` | `/ae skipbw [on|off]`
- `/ae events` | `/ae crates` | `/ae dmf` | `/ae fishing` | `/ae winter`
- `/ae prof [name|all]` — Open Professions planner (or Compare All 8)
- `/ae ledger` | `/ae fixledger` | `/ae setcost <item> <price>`
- `/ae shop [add <item>]` — Open Shopping tab or quick-add an item
- `/ae pin [item]` — Map pin closest known vendor for hovered/named item
- `/ae settings` | `/ae config` | `/ae tour` | `/ae trim [days]` | `/ae mem [gc]` | `/ae status`
- `/ae bug` — Open copyable diagnostics for bug reports

---

## Community & Support

Join the **[AstralEdge Discord](https://discord.gg/nBbJxP29Hp)** to discuss WoW: Forever economy flips (`#market-talk`, `#gold-making-and-flips`, `#professions-and-crafts`, `#writs-crates-and-events`), get fast help (`#help-and-support`), or submit bug & data reports (`#bug-reports`, `#wow-forever-data`).

Found a bug or recipe mismatch?
1. Type **`/ae bug`** in game (or **`/ae auditrecipes`** for profession recipe diffs) and press **Ctrl+C**.
2. Paste into Discord **`#bug-reports`** or open a ticket on **[GitHub Issues](https://github.com/jak-pan/astraledge/issues)**.

AstralEdge is **100% free and MIT open-source** — all addon features are free for every player with zero paywalls.

---

## License

Licensed under the [MIT License](LICENSE).
