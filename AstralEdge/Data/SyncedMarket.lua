local _, ns = ...

-- Optional offline market seed (populated by Astral Sync when used).
-- Shipped empty for public releases so all prices come from fresh in-game scans.
ns.SyncedMarket = {
    generatedAt = 0,
    region = "none",
    ruleset = "none",
    marketKey = nil,
    markets = {},
    houses = {
        A = {},
        H = {},
        BW = {},
    },
}
