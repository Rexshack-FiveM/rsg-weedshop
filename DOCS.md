# rsg-weedshop: documentation

Version 1.2.0. Places come from the game's scripts `am_mp_sb_weed_shop.c` and `fm_content_weed_shop_delivery.c`. The customers' addresses are not in those scripts; they are addresses of the game's pizza deliveries, also used by rsg-pizza. The server decides about money, stock, places, times and heat; the client shows them.

## Files
| File | What it does |
|---|---|
| `shared/config.lua`, `shared/places.lua` | Settings; the door, parking spaces, the room and 29 customers |
| `server/main.lua` | The state, the good name and the heat, exports, staff command |
| `server/counter.lua` | The stock, customers who come by themselves, joints, bags of weed farms, smoking |
| `server/company.lua` | The page: buying, selling, safe, orders, upgrades, team |
| `server/rounds.lua` | Delivery rounds |
| `server/raids.lua` | Tip, warrant and search |
| `server/room.lua` | The room (routing bucket 48001) |
| `client/*.lua`, `html/` | Door, room, delivery round, smoking, page |

## Settings
| Setting | Meaning |
|---|---|
| `Price`, `SellBack`, `MaxTeam`, `BlockedJobs` | $150,000 before tax; half of it back when sold; 8 workers; police and medics on duty cannot buy, work or trade here |
| `Upgrades` | `sign` $40,000 (25% more customers), `shelf` $50,000 (room for 200 more bags), `books` $60,000 (30% less heat) |
| `Stock`, `Order`, `Farm` | Room for 200 bags, 30 come with the shop; 50 legal bags at $13 in 30 minutes; $10 for a farm bag, 100 at once |
| `Trade`, `Name` | Every 10 minutes customers want 2 to 8 bags at $18, depending on the good name; what raises and lowers it |
| `Joint` | $6, five from one bag, the effect and how long it lasts |
| `Round`, `Strains` | Pay $12 for each customer + $10 for each km of the shortest way + $8 for each right strain; $22 for each customer into the safe; four rounds at the same time |
| `Heat` | What raises and lowers it, when the police hear of it, and when farm bags are taken again |
| `Raid` | Grade for a warrant (1), 30 minutes, 10 seconds to search, 12 hours until the next, no farm bags for 60 minutes, reward $4 for each bag up to $800 |
| `Reputation` | 2 `citizen` for a round; 1 `street` and -1 `citizen` for 20 or more farm bags at once, at most once an hour |

`Config.Raid.enabled = false` keeps the police out. The owner decides on the page whether farm bags are taken; it is off after buying.

## Rules
- Farm bags are paid out of the safe. Without money or room the shop takes none. The owner can put money of their own into the safe.
- A joint is another item than a bag, so nobody can buy weed here and sell it to a street dealer. The police scripts do not treat it as contraband.
- The room is one world for everybody, also for the police, so it is no place to hide.
- A warrant needs heat of 75%, 12 hours since the last raid, and at least one person of the shop online. Officers who belong to the shop hear nothing. The answer to `/shopwarrant` does not say what is missing. The owner is not told, but cannot sell the shop while there is a warrant.
- The history on the page never shows who sold farm bags.
- A round takes five bags at the start. What was not delivered comes back when it is cancelled, not when the van is lost.
- When the owner's character is deleted, the shop is for sale again.
- The room is shared with rsg-helitours, which has a world of its own for it. rsg-weedshop switches the furniture for whoever is inside. A private camera of rsg-cctv that somebody watches from elsewhere can show the other furniture.

## Money (rsg-economy)
`shop:weedshop` (the shop and joints), `service:weedshop_upgrade`, `refund:weedshop`, `business:weedshop` (into and out of the safe), `job:weedshop` (delivery rounds, in the automatic balance at $900 an hour), `crime:weedshop` (farm bags; dirty money because the reason starts with `crime:`, see `Config.DirtyMoney` in rsg-core). An officer's reward is `job:police`.

## Item
`weed_joint`: 1 g, stack of 20. Created when it is missing. An image can be added as `rsg-inventory/html/images/weed_joint.webp`.

## Tables
`rsg_weedshop` (one row: owner, price, state as JSON), `rsg_weedshop_team`, `rsg_weedshop_log`.

## For other resources
`exports['rsg-weedshop']:GetOwner()`: citizen ID or nil. `GetRole(src)`: `owner`, `team` or nil. `GetTaken()` and `TakeBack(key, owner)`: for rsg-admin.

## Commands
`/shopleave`, `/shopwarrant` (police), `/weedshop stock <bags> | heat <0-100> | round <1-29> | release` (`rsg.admin`).

## Discord log
Channel `weedshop`: `set rsg_webhook_weedshop "..."`. Events: `bought`, `sold`, `released`, `upgrade`, `hire`, `fire`, `withdraw`, `deposit`, `order`, `farm`, `joints`, `round`, `warrant`, `raid`, `admin`. Switches: `Config.LogOwner`, `LogMoney`, `LogFarm`, `LogCounter` (off), `LogRounds`, `LogRaids`, `LogAdmin`.

## To check in game
Tested outside the game only. Look at:
1. The room: that the weed shop's furniture appears, where you stand when you come in, and the way out.
2. The seller at the counter: where he stands, and which model the game has for him.
3. The laptop. It is found by its model; when that fails, an estimated place is used (`Room.desk`).
4. The shelves the police search (`Room.stock`).
5. The van: its colours and whether it stands well at the eight parking spaces.
6. Customers at their doors, handing over the bag, and the list on the screen.
7. Smoking: the animation and the effect.
8. The pay, the prices and the heat numbers.

## 1.0.1: fixes
- The money of a sale or a refund is no longer lost when the owner leaves the server at that moment. Needs rsg-core 2.24.0.
- Unused styles are gone.

## 1.1.0: smoking with rsg-smoking
When rsg-smoking runs, it takes over smoking the joints: players can walk or sit in a car meanwhile, and others see the smoke. `Config.Joint` still sets the price and how many one bag makes; how long it lasts and how it feels is then set in rsg-smoking. Without rsg-smoking nothing changes.

## Owner on the map (1.2.0)
The icon on the map shows who owns the business: Smoke on the Water (Mia Jones). It changes for everybody online as soon as it is bought, sold or taken back. `Config.BlipOwner` sets how it is written; `false` leaves the owner out. The server sends the name saved with the purchase (`owner_name`). Not tested in game yet.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store
