-- The stock and the counter: customers who come by themselves, orders, joints for players, and bags of the weed farms, which the shop buys on the quiet.
local core, fail, F, O, T, N = W.core, W.fail, Config.Farm, Config.Order, Config.Trade, Config.Joint
local inv = exports['rsg-inventory']
local repAt, smoked = {}, {}

local function up(res) return GetResourceState(res) == 'started' end
-- 'cost' keeps these prices out of the automatic balance of the pay for delivery rounds.
local function price(base) return math.max(1, math.floor(Economy.Price('fare', base, 'cost'))) end
function W.bagPrice() return price(T.price) end
function W.farmPrice() return price(F.pay) end
function W.orderPrice() return price(O.price * O.count) end
local function jointPrice() return math.floor(Economy.Price('shop', N.price)) end

---------------------------------------------------------------- the stock
function W.stockRoom() return Config.Stock.room + (W.d.shelf > 0 and Config.Upgrades.shelf.add or 0) end
function W.roomFor() return math.max(0, W.stockRoom() - W.d.legal - W.d.wild - W.d.ordered) end
-- Takes bags out, those without papers first. Returns how many of both, or nil when there are not enough.
function W.takeBags(n)
    local d = W.d
    if d.legal + d.wild < n then return end
    local wild = math.min(d.wild, n)
    d.wild, d.legal = d.wild - wild, d.legal - (n - wild)
    return wild, n - wild
end
function W.tickOrder(now)
    local d = W.d
    if d.ordered < 1 or now < d.order then return end
    local n = d.ordered
    d.legal, d.ordered, d.order = d.legal + n, 0, 0
    W.save()
    W.tell('order_here', 'success', n)
end

-- Customers who come by themselves.
function W.tradeBags() return (T.low + (T.high - T.low) * W.d.name / 100) * (W.d.sign > 0 and 1 + Config.Upgrades.sign.more or 1) end
function W.trade()
    if not W.owned() then return end
    local d = W.d
    local n = math.min(math.floor(W.tradeBags() + math.random()), d.legal + d.wild) -- 4.3 is 4, and sometimes 5
    if n > 0 and d.safe < T.safe then
        W.takeBags(n)
        d.safe = d.safe + n * W.bagPrice()
    end
    W.addName(-Config.Name.lose)
    W.heat(-Config.Heat.trade)
    W.save()
end

---------------------------------------------------------------- the counter
local function counter(src)
    local cid, err = W.who(src)
    if not cid then return nil, err end
    if not W.inside[src] or not W.near(src, Room.seller, Config.Reach + 2.5) then return nil, 'err_far' end
    if W.blocked(src) then return nil, 'err_job' end
    return cid
end
local function jointsLeft() return W.owned() and W.d.joints + (W.d.legal + W.d.wild) * N.perBag or N.most end -- without an owner the seller has his own
local function farmOpen() return W.owned() and W.d.farm and not W.d.hot and os.time() >= W.d.closed end
local function farmMost() return math.min(F.most, W.roomFor(), W.d.safe // W.farmPrice()) end

W.on('counter', function(src)
    local cid, err = counter(src)
    if not cid then return fail(err) end
    local out = { ok = true, mode = 'counter', owner = W.owned() and W.ownerName or nil, joint = { price = jointPrice(), most = math.min(N.most, jointsLeft()) } }
    out.bags = inv:GetItemCount(src, Config.Bag) or 0
    if farmOpen() then out.farm = { price = W.farmPrice(), most = farmMost(), dirty = core:DirtyMoney() == true } end
    return out
end)

W.on('joints', function(src, count, shown)
    local cid, err = counter(src)
    if not cid then return fail(err) end
    count = W.int(count, 1, N.most)
    if not count then return fail('err_amount') end
    local each = jointPrice()
    if each ~= shown then return fail('err_price') end
    if count > jointsLeft() then return fail('err_stock') end
    if not inv:CanCarryItem(src, N.name, count) then return fail('err_carry') end
    local total = each * count
    local account = (core:GetMoney(src, 'cash') or 0) >= total and 'cash' or 'bank'
    if not core:RemoveMoney(src, account, total, 'shop:weedshop') then return fail('err_money') end
    if not inv:AddItem(src, N.name, count) then
        core:AddMoney(src, account, total, 'refund:weedshop')
        return fail('err_carry')
    end
    local d = W.d
    if W.owned() then
        while d.joints < count and W.takeBags(1) do d.joints = d.joints + N.perBag end
        d.joints = math.max(0, d.joints - count)
    end
    local net = total - Economy.Collect(total, 'sales tax: weed shop')
    if W.owned() then
        d.safe = d.safe + net
        W.save()
    end
    W.log(Config.LogCounter, 'joints', src, 'Joints sold', 'info', { { name = 'Number', value = tostring(count) }, { name = 'Price', value = '$' .. total } })
    return { ok = true, msg = 'bought_joints', args = { count, total } }
end)

-- Bags of a weed farm. The money comes out of the safe and is dirty: the reason starts with crime:.
W.on('sellBags', function(src, count, shown)
    local cid, err = counter(src)
    if not cid then return fail(err) end
    if not farmOpen() then return fail('err_changed') end
    count = W.int(count, 1, F.most)
    if not count then return fail('err_amount') end
    local each, most = W.farmPrice(), farmMost()
    if each ~= shown then return fail('err_price') end
    if count > most then return fail('err_most', most) end
    if not inv:RemoveItem(src, Config.Bag, count) then return fail('err_bags') end
    local d, total = W.d, each * count
    d.safe, d.wild = d.safe - total, d.wild + count
    if not core:AddMoney(src, 'cash', total, 'crime:weedshop') then
        d.safe, d.wild = d.safe + total, d.wild - count
        inv:AddItem(src, Config.Bag, count)
        return fail('err_generic')
    end
    W.heat(count * Config.Heat.bag * (d.books > 0 and 1 - Config.Upgrades.books.less or 1))
    W.save()
    W.note('', 'farm', total, count) -- without a name: the police could read the books
    local R, now = Config.Reputation, os.time()
    if R and count >= R.farmFrom and (not repAt[cid] or now - repAt[cid] >= R.farmMinutes * 60) then
        repAt[cid] = now
        W.reputation(src, R.farm, 'crime_weedshop')
    end
    W.log(Config.LogFarm, 'farm', src, 'Farm weed sold to the shop', 'warn', { { name = 'Bags', value = tostring(count) }, { name = 'Paid', value = '$' .. total } })
    return { ok = true, msg = 'sold_bags', args = { count, total } }
end)

---------------------------------------------------------------- smoking
-- rsg-smoking does this when it runs and the joint is set up for it.
local function elsewhere()
    if not up('rsg-smoking') then return false end
    local def = inv:Items(N.name)
    return def ~= nil and def.use ~= nil and def.use.serverEvent == 'rsg-smoking:server:use'
end

local function smoke(src)
    if elsewhere() then return end
    if smoked[src] and os.time() - smoked[src] < N.wait then return W.notify(src, 'err_wait', 'info') end
    local cid, err = W.who(src)
    if not cid then return W.notify(src, err, 'error') end
    local _, ped = W.posOf(src)
    if not ped or GetVehiclePedIsIn(ped, false) ~= 0 then return W.notify(src, 'err_vehicle', 'error') end
    if not inv:RemoveItem(src, N.name, 1) then return end
    smoked[src] = os.time()
    if N.hunger > 0 then core:AddNeed(src, 'hunger', -N.hunger) end
    TriggerClientEvent('rsg-weedshop:client:smoke', src)
end
AddEventHandler('playerDropped', function() smoked[source] = nil end)
AddEventHandler('rsg-core:server:playerUnloaded', function(src) smoked[src] = nil end)

local function setup()
    for _ = 1, 60 do
        if up('rsg-inventory') then
            local ok, items = pcall(function() return inv:Items() end)
            if ok and type(items) == 'table' and next(items) then
                if not items[N.name] then
                    local added, err = inv:AddItemDefinition(N.name, N.item)
                    if not added then print(('^1[rsg-weedshop] item %s was not added: %s^0'):format(N.name, tostring(err))) end
                end
                inv:CreateUsableItem(N.name, function(src) smoke(src) end)
                return
            end
        end
        Wait(1000)
    end
end
AddEventHandler('onResourceStart', function(res)
    if res == GetCurrentResourceName() or res == 'rsg-inventory' then CreateThread(setup) end
end)
