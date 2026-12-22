# Changelog

## [0.1.1] - 2026-12-23

### Fixed
- Removed duplicate `header="ASTRALEDGE"` attribute in `Bindings.xml` that caused WoW's `"Binding header ASTRALEDGE was attempted to be loaded more than once"` Lua warning on login.
- Fixed automated GitHub Actions release packaging (`BigWigsMods/packager`) so release archives copy addon files and upload cleanly to GitHub Releases.

### Changed
- Added `## X-Curse-Project-ID: 1893268` TOC metadata.
- Removed legacy Python sync scripts from the addon repository.

## [0.1.0] - 2026-12-22

### Highlights
Initial public **v0.1.0** release of **AstralEdge** for **World of Warcraft: Forever** (`Interface: 16001`) — completely standalone with zero required dependencies.

### Added
- **3-House Market Terminal:** Strict isolation across Alliance (`A`, 5% cut), Horde (`H`, 5% cut), and Neutral Blackwater (`N`, 15% cut) with non-clobbering scan timestamps and Best-mode toggle.
- **TradingView Charts & Live Ask Order Book:** Interactive `1H`, `4H`, `1D`, and AH-only `LIVE` (`10s` fast poll / `1m`) candlestick charts, live ask depth ladder, hardware-safe Quick-Buy/Quick-Post, and account-wide alt holdings view.
- **Arbitrage Finder:** Single-account and 2-account Transfer arbitrage with sortable split **`Net`** and **`ROI%`** columns, `V->AH` / `AH->V` / `Craft` routes, thin-book & outlier filters, and `Skip ->N` toggle.
- **Professions Planner & Live Recipe Hydrator:** Grouped leveling brackets (`1-300`), specialization filters, Gold Farm profit calculator with sortable Market Activity (`Act`) column & optional `Activity` filter (`All`/`Med+`/`High`), Compare All 8 across alt inventories, and **2,466** built-in WoW: Forever recipe IDs (`648` verified skill requirements) with silent daily client hydration.
- **Consumables & Enchants Planners:** Class- and level-aware consumable recommendations calibrated to WoW: Forever buff stacking, plus slot-by-slot permanent enchant, armor kit, scope, shield spike, and weapon chain planner with equipped item-level checks.
- **Events Hub:** All **150** Craftsman's Writs, **30** Waylaid Crates, **Darkmoon Faire** (`Cost/Rep`), **Stranglethorn Fishing Extravaganza**, and **Winter Veil** prep views.
- **Ledger, Shopping Lists & Standalone Vendor Pins:** Multi-character net worth & realized P&L ledger, multi-list shopping tracker with one-click reagent import (`Ctrl+Shift`), self-learning merchant coordinates, and World Map vendor pins (`Shift+Alt` or `/ae pin`).
- **Support Diagnostics & Guided Tour:** Added an always-skippable first-run Intro Tour (`/ae tour` or **Intro Tour** in Settings) explaining AH setup, the 3 panes, and each terminal screen, plus `/ae bug` diagnostics for Discord / GitHub bug reports.

### Improved & Cleaned Up
- Removed dead profession `MATS` row rendering path after consolidating into the dedicated `Shopping` tab.
- Prevented `Transmute:` / `Smelt ` / `Enchant ` recipe names from overwriting base item names in the local cache (`SanitizeRecipeDB` auto-cleans legacy SavedVariables).
- Marked Guild Sync & Battle.net Sync clearly as opt-in `(Beta)` in Settings (`off` by default).
- Verified all Lua files cleanly against Lua 5.1 syntax, local-variable limits, and 65 automated unit tests.
