-- Running the business: buying and selling it, the safe, orders, upgrades, the team, and whether it takes bags of the weed farms. The page at the laptop inside and at the door.
local core, fail = W.core, W.fail
local trading = false

local function buyPrice() return math.floor(Economy.Price('shop', Config.Price)) end
local function sellPrice() return math.floor(W.price * Config.SellBack) end
local function upgradePrice(name) return W.d[name] == 0 and math.floor(Economy.Price('service', Config.Upgrades[name].price)) or nil end
-- In the shop, or at the door. The laptop is found by the client, so any place in the room is good.
local function here(src)
    if W.inside[src] then return W.near(src, Room.centre, Room.size) end
    return W.atPlace(src, Places.door, Config.DoorDistance + 2.5)
end

-- For requests of the page: by the owner (need = 'owner') or anybody of the team.
local function mine(src, need)
    local cid, err = W.who(src)
    if not cid then return nil, err end
    local role = W.role(cid)
    if not role or need == 'owner' and role ~= 'owner' then return nil, 'err_access' end
    if W.blocked(src) then return nil, 'err_job' end
    if not here(src) then return nil, 'err_far' end
    return cid
end
W.mine = mine

-- Whole minutes until a time, 0 when it is over.
local function left(at) return math.max(0, math.ceil((at - os.time()) / 60)) end

local function page(src)
    local cid, err = W.who(src)
    if not cid then return fail(err) end
    if not here(src) then return fail('err_far') end
    local role = W.role(cid)
    local out = { ok = true, mode = 'company', role = role, owner = W.owned() and W.ownerName or nil }
    if not W.owned() then
        out.sale = { price = buyPrice(), blocked = W.blocked(src) }
        return out
    end
    if not role or W.blocked(src) then out.role = nil return out end -- others only read whose it is
    local d = W.d
    out.safe, out.name, out.trade = d.safe, math.floor(d.name + 0.5), math.floor(W.tradeBags() * 60 / Config.Trade.minutes + 0.5)
    out.price = W.bagPrice()
    out.job, out.jobs, out.jobsMax, out.customers = W.myRound(cid) ~= nil, W.roundCount(), Config.Round.max, Config.Round.customers
    out.legal, out.wild, out.joints, out.room, out.ordered, out.orderLeft = d.legal, d.wild, d.joints, W.stockRoom(), d.ordered, left(d.order)
    out.heat, out.hot, out.farm, out.closed = math.floor(d.heat + 0.5), d.hot, d.farm, left(d.closed)
    out.reopen, out.police = Config.Heat.reopen, Config.Raid.enabled and Config.Heat.police or nil
    out.log = MySQL.query.await('SELECT name, kind, amount, bags, created FROM rsg_weedshop_log ORDER BY id DESC LIMIT ?', { Config.LogRows }) or {}
    if role ~= 'owner' then return out end
    out.upgrades = {}
    for _, name in ipairs({ 'sign', 'shelf', 'books' }) do
        local u = Config.Upgrades[name]
        out.upgrades[#out.upgrades + 1] = { name = name, price = upgradePrice(name), amount = u.add or math.floor((u.less or u.more) * 100 + 0.5) }
    end
    out.farmPay, out.order = W.farmPrice(), { count = Config.Order.count, price = W.orderPrice(), minutes = Config.Order.minutes }
    out.team, out.maxTeam, out.sale_price, out.sellBack = {}, Config.MaxTeam, sellPrice(), math.floor(Config.SellBack * 100 + 0.5)
    for id, name in pairs(W.team) do out.team[#out.team + 1] = { cid = id, name = name } end
    table.sort(out.team, function(a, b) return a.name < b.name end)
    return out
end
W.on('page', page)

W.on('buy', function(src, shown)
    local cid, err = W.who(src)
    if not cid then return fail(err) end
    if W.blocked(src) then return fail('err_job') end
    if not W.atPlace(src, Places.door, Config.DoorDistance + 2.5) then return fail('err_far') end
    if W.owned() or trading then return fail('err_sold') end
    local price = buyPrice()
    if price ~= shown then return fail('err_price') end
    if not core:RemoveMoney(src, 'bank', price, 'shop:weedshop') then return fail('err_bank') end
    trading = true
    local name, d = W.nameOf(src), W.fresh()
    d.raided = W.d.raided
    local ok, n = pcall(MySQL.update.await, "UPDATE rsg_weedshop SET owner = ?, owner_name = ?, price = ?, data = ? WHERE id = 1 AND owner = ''", { cid, name, price, json.encode(d) })
    trading = false
    if not ok or n ~= 1 then
        core:PayCharacter(cid, 'bank', price, 'refund:weedshop')
        return fail('err_generic')
    end
    W.owner, W.ownerName, W.price, W.d = cid, name, price, d
    Economy.Collect(price, 'sales tax: weed shop')
    W.note(name, 'bought', price)
    W.log(Config.LogOwner, 'bought', src, 'Weed shop bought', 'alert', { { name = 'Price', value = '$' .. price } })
    for _, id in ipairs(GetPlayers()) do W.sendMine(tonumber(id)) end
    return { ok = true, msg = 'bought' }
end)

W.on('sell', function(src, shown)
    local cid, err = mine(src, 'owner')
    if not cid then return fail(err) end
    if W.roundCount() > 0 then return fail('err_round_busy') end
    if W.warrantOpen() then return fail('err_sell_now') end -- nobody sells their way out of a raid
    local back, safe = sellPrice(), W.d.safe
    if back ~= shown then return fail('err_price') end
    if trading then return fail('err_wait') end
    trading = true
    W.d.safe = 0
    local ok, done = pcall(W.release)
    trading = false
    if not ok or not done then
        W.d.safe = W.d.safe + safe
        return fail('err_generic')
    end
    if back > 0 then core:PayCharacter(cid, 'bank', back, 'refund:weedshop') end
    if safe > 0 then core:PayCharacter(cid, 'bank', safe, 'business:weedshop') end
    W.log(Config.LogOwner, 'sold', src, 'Weed shop sold', 'alert', { { name = 'Returned', value = '$' .. back }, { name = 'Safe', value = '$' .. safe } })
    return { ok = true, close = true, msg = 'sold', args = { back + safe } }
end)

W.on('withdraw', function(src, amount)
    local cid, err = mine(src, 'owner')
    if not cid then return fail(err) end
    amount = W.int(amount, 1, W.d.safe)
    if not amount then return fail('err_safe') end
    W.d.safe = W.d.safe - amount
    if not core:AddMoney(src, 'bank', amount, 'business:weedshop') then
        W.d.safe = W.d.safe + amount
        return fail('err_generic')
    end
    W.save()
    W.note(W.nameOf(src), 'withdraw', amount)
    W.log(Config.LogMoney, 'withdraw', src, 'Money taken out of the safe', 'success', { { name = 'Amount', value = '$' .. amount } })
    return { ok = true, msg = 'withdrawn', args = { amount } }
end)

-- The owner's own money, so that there is something to pay for stock with.
W.on('deposit', function(src, amount)
    local cid, err = mine(src, 'owner')
    if not cid then return fail(err) end
    amount = W.int(amount, 1, 1000000)
    if not amount then return fail('err_amount') end
    if not core:RemoveMoney(src, 'bank', amount, 'business:weedshop') then return fail('err_bank') end
    W.d.safe = W.d.safe + amount
    W.save()
    W.note(W.nameOf(src), 'deposit', amount)
    W.log(Config.LogMoney, 'deposit', src, 'Money put into the safe', 'info', { { name = 'Amount', value = '$' .. amount } })
    return { ok = true, msg = 'saved' }
end)

-- Whether the shop takes bags of the weed farms.
W.on('farm', function(src, yes)
    local cid, err = mine(src, 'owner')
    if not cid then return fail(err) end
    if type(yes) ~= 'boolean' then return fail('err_generic') end
    W.d.farm = yes
    W.save()
    return { ok = true, msg = 'saved' }
end)

-- Bags with papers, from licensed growers.
W.on('order', function(src, shown)
    local cid, err = mine(src, 'owner')
    if not cid then return fail(err) end
    local d, O = W.d, Config.Order
    local price = W.orderPrice()
    if price ~= shown then return fail('err_price') end
    if d.ordered > 0 then return fail('err_ordered') end
    if W.roomFor() < O.count then return fail('err_full') end
    if d.safe < price then return fail('err_safe') end
    d.safe, d.ordered, d.order = d.safe - price, O.count, os.time() + O.minutes * 60
    W.save()
    W.note(W.nameOf(src), 'order', price, O.count)
    W.log(Config.LogMoney, 'order', src, 'Stock ordered', 'info', { { name = 'Bags', value = tostring(O.count) }, { name = 'Price', value = '$' .. price } })
    return { ok = true, msg = 'ordered', args = { O.minutes } }
end)

W.on('upgrade', function(src, name, shown)
    local cid, err = mine(src, 'owner')
    if not cid then return fail(err) end
    if type(name) ~= 'string' or not Config.Upgrades[name] then return fail('err_generic') end
    local price = upgradePrice(name)
    if not price or price ~= shown then return fail('err_price') end
    if not core:RemoveMoney(src, 'bank', price, 'service:weedshop_upgrade') then return fail('err_bank') end
    Economy.Collect(price, 'sales tax: weed shop upgrade')
    W.d[name] = W.d[name] + 1
    W.save()
    W.note(W.nameOf(src), 'upgrade', price)
    W.log(Config.LogOwner, 'upgrade', src, 'Weed shop upgraded', 'info', { { name = 'Upgrade', value = name }, { name = 'Price', value = '$' .. price } })
    return { ok = true, msg = 'upgraded' }
end)

---------------------------------------------------------------- the team
W.on('nearby', function(src)
    if not mine(src, 'owner') then return fail('err_access') end
    local list = {} -- who waits at the door or stands in the shop
    for _, p in ipairs(GetPlayers()) do
        local id = tonumber(p)
        local cid = id ~= src and core:GetCitizenId(id)
        if cid and not W.role(cid) and (W.inside[id] or W.atPlace(id, Places.door, 15.0)) then list[#list + 1] = { id = id, name = W.nameOf(id) } end
    end
    return { ok = true, people = list }
end)

W.on('hire', function(src, target)
    local cid, err = mine(src, 'owner')
    if not cid then return fail(err) end
    target = W.int(target, 1, 65535)
    local other = target and core:GetCitizenId(target)
    if not other or W.role(other) or not (W.inside[target] or W.atPlace(target, Places.door, 18.0)) then return fail('err_nobody') end
    local n = 0
    for _ in pairs(W.team) do n = n + 1 end
    if n >= Config.MaxTeam then return fail('err_team') end
    W.team[other] = W.nameOf(target)
    MySQL.update('INSERT INTO rsg_weedshop_team (citizenid, name) VALUES (?, ?) ON DUPLICATE KEY UPDATE name = VALUES(name)', { other, W.team[other] })
    W.notify(target, 'hired', 'success')
    W.sendMine(target)
    W.log(Config.LogOwner, 'hire', src, 'Worker added', 'info', { { name = 'Name', value = W.team[other] } })
    return { ok = true, msg = 'saved' }
end)

W.on('fire', function(src, other)
    local cid, err = mine(src, 'owner')
    if not cid then return fail(err) end
    local name = type(other) == 'string' and W.team[other]
    if not name then return fail('err_nobody') end
    W.endRoundOf(other)
    W.team[other] = nil
    MySQL.update('DELETE FROM rsg_weedshop_team WHERE citizenid = ?', { other })
    local target = W.srcOf[other]
    if target then
        W.notify(target, 'fired', 'warn')
        W.sendMine(target)
    end
    W.log(Config.LogOwner, 'fire', src, 'Worker removed', 'info', { { name = 'Name', value = name } })
    return { ok = true, msg = 'saved' }
end)
