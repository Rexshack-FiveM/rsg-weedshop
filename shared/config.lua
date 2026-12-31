Config = {}

Config.AutoDatabase = true   -- create the tables on start (false: import sql/rsg-weedshop.sql yourself)
Config.UseTarget = true      -- rsg-target; without it a marker and the E key are used
Config.DoorDistance = 2.5    -- metres from the door
Config.Reach = 2.2           -- metres from the things inside

-- The business. There is one. Prices are in dollars, before rsg-economy's multipliers and tax.
-- The shop has a licence, so what it earns is clean money. The weed farms have none: whoever sells their bags to the shop commits a crime
-- and is paid in dirty money (reason crime:weedshop, see Config.DirtyMoney in rsg-core).
Config.Price = 150000
Config.SellBack = 0.5        -- part of the price somebody gets back when selling it (upgrades and stock are not paid back)
Config.MaxTeam = 8           -- workers the owner can hire
Config.BlockedJobs = { 'police', 'ambulance' } -- whoever is working one of these cannot buy the shop, work in it, or trade at the counter
Config.LeaveCommand = 'shopleave' -- walks out of the shop when the door does not work (false for none)
Config.Upgrades = {
    shelf = { price = 50000, add = 200 },     -- room for so many more bags
    sign = { price = 40000, more = 0.25 },    -- so much more customers who come by themselves
    books = { price = 60000, less = 0.3 },    -- a bookkeeper: bags without papers raise the heat by this part less
}

-- The stock, in bags.
Config.Stock = { room = 200, start = 30 }     -- how many fit; how many (with papers) come with the shop
Config.Bag = 'weed_bag'                       -- the item of the weed farms (rsg-drugs)
Config.Farm = { pay = 10, most = 100 }        -- dollars for one bag from a farm, out of the safe; most bags at once. Street dealers pay 13 to 18, but only a few a day
Config.Order = { count = 50, price = 13, minutes = 30 } -- bags with papers from licensed growers: how many, dollars for one, how long they take

-- Customers who come by themselves. How many bags they buy depends on the good name of the shop (0 to 100), which grows with delivery rounds.
Config.Trade = { minutes = 10, low = 2, high = 8, price = 18, safe = 50000 } -- bags each time at 0 and at 100; dollars for one bag; they stop when the safe holds this much
Config.Name = { start = 20, right = 1.0, wrong = 1.0, lose = 0.5, lost = 5 } -- a delivery with the right and the wrong strain; what is lost each time (Trade.minutes) and for a lost van

-- What players buy at the counter. The item is created when it is missing.
Config.Joint = {
    name = 'weed_joint', price = 6, perBag = 5, most = 10, -- dollars; how many one bag makes; most at once
    item = { label = 'Joint', weight = 1, stack = 20, description = 'Rolled at Smoke on the Water. For grown-ups.' },
    seconds = 9, effect = 120, max = 3,       -- how long smoking takes, how long it is felt, and how many add up
    hunger = 4,                               -- it makes hungry
    wait = 15,                                -- seconds until the next
}

-- The delivery round: a van, five customers, and everybody wants one of three strains.
Config.Round = {
    customers = 5,
    base = 12, perKm = 10, tip = 8,    -- for the worker: for each customer, for each km of the shortest way, and for each right strain. Paid when the van is back
    price = 22,                        -- what a customer pays the shop, into the safe
    max = 4,                           -- rounds at the same time
    wait = 30, lostWait = 600,         -- seconds until the same worker gets another round; the same after losing the van
    timeout = 2400, alone = 240,       -- seconds until the round ends by itself; the same when the worker is offline
    reach = 3.0,                       -- metres from the customer
    van = 50.0,                        -- metres: the van has to be this close to the customer
    back = 12.0,                       -- metres from the parking space at the end
    maxSpeed = 75.0,                   -- metres a second; faster is refused and reported to rsg-anticheat
    model = 'pony2', plate = 'SMOKE', colours = { 134, 0 }, fuel = 80,
}
Config.Strains = { 'Blueberry Cheesecake', 'Purple Sherbet', 'Red Harvest' } -- the game's own names

-- Heat: how much the police suspect that the shop sells weed without papers, in percent.
Config.Heat = {
    bag = 0.4,               -- for every bag from a farm
    right = 1.2,             -- a delivery with the right strain takes away
    trade = 0.5,             -- customers who come by themselves, each time (Trade.minutes)
    police = 75,             -- from here on the police get a tip, and can ask for a warrant
    reopen = 80,             -- at 100 the shop takes no farm bags until it is back at this. Everything with papers goes on
}

-- The police.
Config.Raid = {
    enabled = true,
    command = 'shopwarrant',
    job = 'police', grade = 1,  -- lowest grade that can ask for a warrant. Every officer on duty can search
    minutes = 30,               -- how long a warrant is good for
    seconds = 10,               -- searching the shop
    online = 1,                 -- so many people of the shop have to be online
    againHours = 12,            -- real hours until the next warrant
    closedMinutes = 60,         -- after a raid the shop takes no farm bags for this long
    heatAfter = 30,             -- the heat after a raid
    reward = 4, rewardMax = 800, -- dollars for the officer for each bag without papers, and at most
}

-- Needs rsg-reputation. false for none. farm: for selling at least so many bags at once, once in so many minutes
Config.Reputation = { round = { citizen = 2 }, farm = { street = 1, citizen = -1 }, farmFrom = 20, farmMinutes = 60 }

Config.Blip = { sprite = 140, colour = 2, scale = 0.8 } -- everybody sees it. false for none
Config.BlipOwner = '%s (%s)' -- name on the map once it has an owner: the business, then the owner. false leaves the owner out

Config.LogRows = 30          -- lines of history on the page
Config.LogKeepDays = 30
Config.Ace = 'rsg.admin'
Config.TestCommand = 'weedshop' -- staff: stock, heat, round or release (false for none)

-- Discord (channel weedshop of rsg-core)
Config.LogOwner = true       -- buying, selling, upgrades and team
Config.LogMoney = true       -- the safe and orders
Config.LogFarm = true        -- bags from farms
Config.LogCounter = false    -- joints
Config.LogRounds = true      -- delivery rounds
Config.LogRaids = true       -- warrants and searches
Config.LogAdmin = true
