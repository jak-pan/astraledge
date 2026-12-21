**AstralEdge** is an all-in-one, TradingView-style Auction House terminal, 3-house arbitrage finder, profession & enchant planner, event optimizer, and multi-character economy ledger built natively for **World of Warcraft: Forever** (`Interface: 16001`).

No external addons are required — **Questie** and **Syndicator** are strictly optional integrations.

---

### Core Features

* **Strict 3-House Isolation (`Alliance` / `Horde` / `Blackwater`)**
  Automatically detects faction AHs (`5%` cut) and Neutral Blackwater hubs (`Booty Bay`, `Gadgetzan`, `Everlook`, `Ratchet` — `15%` cut). Quotes never bleed across houses, and stale scans never overwrite fresher data.
* **TradingView Candlestick Charts & Live Ask Ladder**
  * `1H`, `4H`, `1D`, and AH-only `LIVE` (`10s` fast poll / `1m`) candlestick views with 7-day median reference line and cross-house spread overlay.
  * Live `C_AuctionHouse` ask order book (`<=2%` slippage guard), Quick-Buy, Quick-Post (with `<70%` median & below-cost warnings), and account-wide alt holdings breakdown.
* **Arbitrage Finder (`Single` & `2-Account Transfer`)**
  * Separate sortable **`Net`** profit and **`ROI%`** columns across `Cross` (`N <-> H/A` or `A <-> H`), `V->AH`, `AH->V`, and `Craft` opportunities.
  * Built-in thin-book, outlier, and `Skip ->N` filters. Toggle between `Single` and `2-Account` mode in **Settings** (`Gear` icon).
* **Smart Anti-Stall Scanner**
  Chunked 15-minute `ReplicateItems` snapshots (auto-fallback to slow scan when throttled), tiered `Smart Scan` (bags, quests, professions, staples), and automatic yield whenever you buy, bid, post, or browse.
* **All-in-One 9-Tab Terminal**
  * **Arbitrage** — Cross-AH, vendor, and crafting profit scanner.
  * **Market** — Curated **All**, **Raid**, **Quests**, **My Quests** (live Quest Log + sub-quest reagent pricing), and **Staples**.
  * **Consumables** — Class- & level-aware Buff Planner tuned to WoW: Forever buff stacking (Weightstones, Sharpening Stones, Weapon Oils, Scopes, Elixirs, Food, Alcohol, Potions, Flasks).
  * **Enchants** — Gear-slot upgrade planner covering Trade Enchants, Armor Kits, Scopes, Shield Spikes, and Weapon Chains with equipped `iLv` and character-level checks.
  * **Events** — Built-in **150 Craftsman's Writs** (`cost/rep`), **30 Waylaid Crates** (`c/favor`), **Darkmoon Faire** (`Cost/Rep`), **STV Fishing Extravaganza**, and **Winter Veil**.
  * **Professions** — Grouped skill brackets (`1-300`), specialization flags, **Gold Farm** profitability with sortable `Act` (Market Activity `0-100`) column & `Activity` filter, **All 8** profession comparison across alt inventories, and **2,466** built-in WoW: Forever recipe IDs with silent daily client hydration.
  * **Ledger** — Account-wide inventory net worth (bags, bank, mail, auctions), weighted-average cost basis, and realized trade P&L.
  * **Shopping** — Multi-list buy tracker with owned vs needed quantities, cheapest source (`AH` / `Vend` / `Craft`), and max-price caps.
  * **Search** — Instant global lookup across all scanned items and suffixes.
* **Tooltips & Standalone Vendor Map Pins**
  * Displays cross-AH pricing, 7d median diff, disenchant EV, craft cost, alt locations, and **Closest Vendor** coordinates without requiring Questie.
  * **Hover Hotkeys:** `Shift` (vendor & craft breakdown) · `Alt` (crafted output preview) · `Shift+Alt` (pin closest vendor on map) · `Ctrl+Alt` (add to Shopping List) · `Ctrl+Shift` (add craft mats to Shopping List).
* **Optional Integrations (Questie & Syndicator)**
  * **Questie (Optional):** Enriches Questie's Quest Tracker tooltips with live AH/craft/vendor pricing, expands Closest Vendor map pins worldwide, and resolves sub-quest items in *Market -> My Quests*.
  * **Syndicator (Optional):** Syncs alt bags, bank, and mail automatically into Ledger, Professions, and tooltips.
  * *Both are 100% optional — AstralEdge runs completely standalone.*

---

### Quick Commands

* `/ae` — Open/close AstralEdge terminal
* `/ae scan` | `/ae fullscan` — Run Smart Scan or Full AH snapshot
* `/ae events` | `/ae prof` | `/ae ledger` | `/ae shop` — Jump directly to a tab
* `/ae pin [item]` — Pin closest vendor on the World Map
* `/ae settings` | `/ae tour` — Open Settings or replay the always-skippable Intro Tour
* `/ae bug` — Copy diagnostic summary for bug reports

---

### Community & Support

Need help, want to swap WoW: Forever AH tips, or spotted a recipe/vendor discrepancy?
* **Discord Community & Support:** Join **[AstralEdge Discord](https://discord.gg/nBbJxP29Hp)** (`#market-talk`, `#professions-and-crafts`, `#help-and-support`, `#bug-reports` — paste `/ae bug` diagnostics with `Ctrl+C`).
* **GitHub Issues:** File structured bug reports or `/ae auditrecipes` diffs on **[GitHub Issues](https://github.com/jak-pan/astraledge/issues)**.
* **Website & Real Screenshots:** Visit the **[AstralEdge Website](https://astraledge.org/)**.
* **100% Free & MIT Open Source:** Zero paywalled features.
