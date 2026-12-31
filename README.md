# rsg-weedshop

One player owned weed shop for FiveM for GTA V Enhanced: Smoke on the Water in Vespucci, with its room from the game's Money Fronts update. The owner fills the shelves with licensed weed or with what the weed farms of rsg-drugs grow, customers and players buy it, and staff bring it to customers with a van.

## Legal or not?
- **The shop is legal.** It has a licence, so everything it earns is clean money.
- **The weed farms are not.** Whoever sells the bags of a farm (`weed_bag`) at the counter commits a crime and is paid in dirty money, like at a street dealer. The bags have no papers, so they raise the heat of the shop, and the police can take them.

## How it works
- **Stock.** Bags with papers are ordered from licensed growers (50 for $650 out of the safe, after 30 minutes). Bags of a weed farm cost the shop $10 each, at once, but only when the owner has switched that on. The shop sells bags without papers first.
- **Customers** come by themselves every 10 minutes and pay $18 for a bag. More of them come when the good name is better. Without stock the shop earns nothing.
- **The counter** is open to everybody, also when nobody owns the shop. Players buy joints there for $6 and smoke them from their inventory: a short effect on the screen and the way they walk, no advantage.
- **Delivery rounds.** Somebody of the team takes the van to five customers in any order. Everybody ordered one of three strains. The list stays in the van, so the worker has to remember it at the door. The right strain brings a tip, a better name and less heat. The pay comes when the van is back. A lost van means no pay, and the weed is gone.
- **Heat.** Every bag without papers adds 0.4%, a right delivery takes 1.2% away, and time a little. At 100% the shop takes no farm bags until it is back at 80%. Legal trade always goes on.
- **Police.** At 75% the officers on duty get a tip, and one of them can ask for a warrant with `/shopwarrant`. They then search the shop. Bags without papers are lost, and no farm bags are taken for an hour.

## Install
1. Needs rsg-core 2.22.1, rsg-inventory, oxmysql and rsg-ipl (its module `money_fronts` loads the room). rsg-drugs, rsg-economy 1.7.1, rsg-police, rsg-target, rsg-fuel, rsg-reputation 1.3.4, rsg-admin 1.15.1, rsg-chat 1.2.4, rsg-cctv 1.0.3 and rsg-anticheat are used when they run.
2. Add `ensure rsg-weedshop` to server.cfg after rsg-inventory and rsg-carwash.
3. The tables and the item `weed_joint` (1 g) are created by themselves. Tables by hand: `sql/rsg-weedshop.sql`.

Settings: `shared/config.lua`, places: `shared/places.lua`. Language: `setr rsg_locale "en"` (en, de, el, es, fr, ja, nl, pl, pt-br, ro).

To try it (permission `rsg.admin`), when somebody owns the shop: `/weedshop stock 50` puts bags without papers on the shelves and brings an order at once, `/weedshop heat 80` sets the heat and forgets the last raid, `/weedshop round [1-29]` starts a delivery round with that customer in it for somebody of the team, and `/weedshop release` takes the shop away from its owner. `/shopleave` brings you outside when the door does not work.

See DOCS.md for details.

## Discord log
Channel `weedshop`: `set rsg_webhook_weedshop "https://discord.com/api/webhooks/..."` in server.cfg, or the default `rsg_webhook`. See DOCS.md for what is logged.

## 1.0.1: fixes
- The money of a sale or a refund is no longer lost when the owner leaves the server at that moment. Needs rsg-core 2.24.0.
- Unused styles are gone.

## 1.1.0: smoking with rsg-smoking
When rsg-smoking runs, it takes over smoking the joints: players can walk or sit in a car meanwhile, and others see the smoke. `Config.Joint` still sets the price and how many one bag makes; how long it lasts and how it feels is then set in rsg-smoking. Without rsg-smoking nothing changes.

## 1.2.0: the owner on the map
The icon on the map shows who owns the business: Smoke on the Water (Mia Jones). It changes for everybody online as soon as it is bought, sold or taken back. `Config.BlipOwner` sets how it is written; `false` leaves the owner out.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store

## License
Copyright (C) 2026 RexShack. Released under the [GNU General Public License v3.0](LICENSE) (GPLv3).
