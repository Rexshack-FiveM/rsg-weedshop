-- The delivery round of the team: a van from the shop, five customers in any order, and everybody wants one of three strains.
-- The server makes the van and knows every step: van, round, back. The worker is paid when the van is back.
local core, fail, J = W.core, W.fail, Config.Round
local rounds, making, waits = {}, {}, {} -- rounds[citizenid]; making[citizenid]: the van is being made; waits[citizenid]: when they get another round
local nextId = 0

local function remove(ent) if ent and DoesEntityExist(ent) then DeleteEntity(ent) end end
local function pay(base) return math.max(0, math.floor(Economy.Price('fare', base))) end
function W.roundCount() local n = 0 for _ in pairs(rounds) do n = n + 1 end return n end
function W.myRound(cid) return rounds[cid] end

local function picture(j)
    if not j then return nil end
    return { id = j.id, net = j.net, stage = j.stage, spot = j.spot, list = j.list }
end
function W.sendRound(src) TriggerClientEvent('rsg-weedshop:client:round', src, picture(rounds[core:GetCitizenId(src) or ''])) end
local function send(j) local src = W.srcOf[j.cid] if src then TriggerClientEvent('rsg-weedshop:client:round', src, picture(j)) end end
local function open(j) local n = 0 for _, c in ipairs(j.list) do if not c.done then n = n + 1 end end return n end

-- lost: the van is gone, and what was in it.
local function endRound(j, reason, lost, now)
    if rounds[j.cid] ~= j then return end
    rounds[j.cid] = nil
    waits[j.cid] = os.time() + (lost and J.lostWait or J.wait)
    if W.owned() then
        if lost then W.addName(-Config.Name.lost)
        else -- what was not delivered goes back
            local left = open(j)
            local legal = math.min(left, j.legal)
            W.d.legal, W.d.wild = W.d.legal + legal, W.d.wild + left - legal
        end
        W.save()
    end
    local src = W.srcOf[j.cid]
    if src then
        TriggerClientEvent('rsg-weedshop:client:round', src, nil)
        if reason then W.notify(src, reason, 'warn') end
    end
    if now then remove(j.van) else SetTimeout(6000, function() remove(j.van) end) end
end
function W.endRoundOf(cid) if rounds[cid] then endRound(rounds[cid], 'round_cancelled') end end
function W.endRounds()
    local list = {}
    for cid in pairs(rounds) do list[#list + 1] = cid end
    for _, cid in ipairs(list) do W.endRoundOf(cid) end
end

---------------------------------------------------------------- the van
-- Parked traffic is moved off a space. False when a player's or a script's vehicle stands there.
local function clearSpot(at, radius)
    local parked = {}
    for _, v in ipairs(GetAllVehicles()) do
        if #(GetEntityCoords(v) - at.xyz) < radius then
            local kind = GetEntityPopulationType(v) -- 2 to 5: made by the game itself
            if kind < 2 or kind > 5 or GetPedInVehicleSeat(v, -1) ~= 0 then return false end
            parked[#parked + 1] = v
        end
    end
    for _, v in ipairs(parked) do DeleteEntity(v) end
    return true
end
local function makeVan(at)
    local v = CreateVehicleServerSetter(joaat(J.model), 'automobile', at.x, at.y, at.z + 0.6, at.w)
    local tries = 0
    while (not v or v == 0 or not DoesEntityExist(v)) and tries < 40 do Wait(50) tries = tries + 1 end
    if not v or v == 0 or not DoesEntityExist(v) then return end
    SetVehicleNumberPlateText(v, ('%s%03d'):format(J.plate:sub(1, 5), math.random(0, 999)))
    SetVehicleColours(v, J.colours[1], J.colours[2])
    SetVehicleDoorsLocked(v, 1)
    if GetResourceState('rsg-fuel') == 'started' then exports['rsg-fuel']:SetFuel(v, J.fuel) else Entity(v).state:set('fuel', J.fuel, true) end
    return v
end
-- The worker is outside: the van is made now, on the first free space.
local function bringOut(j, src)
    if making[j.cid] or GetPlayerRoutingBucket(src) ~= 0 or not W.near(src, Places.door, 90.0) then return end
    local spot
    for i, at in ipairs(Places.vans) do if clearSpot(at, 3.0) then spot = i break end end
    if not spot then
        if os.time() - (j.told or 0) > 20 then
            j.told = os.time()
            W.notify(src, 'err_spot', 'warn')
        end
        return
    end
    making[j.cid] = true
    CreateThread(function()
        local ok, made = pcall(makeVan, Places.vans[spot])
        making[j.cid] = nil
        if rounds[j.cid] ~= j then return remove(ok and made or nil) end
        if not ok or not made then return endRound(j, 'err_generic') end
        j.van, j.net, j.spot = made, NetworkGetNetworkIdFromEntity(made), spot
        j.from, j.fromAt = GetEntityCoords(made), os.time()
        send(j)
    end)
end

---------------------------------------------------------------- the steps
-- Different customers, and the way past all of them and back, always to the next nearest one, in km.
local function route(first)
    local all, list = {}, {}
    for i = 1, #Customers do all[i] = i end
    for i = #all, 2, -1 do local k = math.random(i) all[i], all[k] = all[k], all[i] end
    if first then
        for i, p in ipairs(all) do if p == first then all[1], all[i] = all[i], all[1] break end end
    end
    for i = 1, math.min(J.customers, #all) do list[i] = { place = all[i], strain = math.random(#Config.Strains) } end
    local at, metres, seen = Places.door, 0.0, {}
    for _ = 1, #list do
        local best, gap
        for i, c in ipairs(list) do
            local d = W.flat(at, Customers[c.place])
            if not seen[i] and (not gap or d < gap) then best, gap = i, d end
        end
        seen[best], metres, at = true, metres + gap, Customers[list[best].place]
    end
    return list, (metres + W.flat(at, Places.door)) / 1000
end

-- first: a customer for staff who test, or nil.
function W.startRound(src, first)
    local cid, err = W.who(src)
    if not cid then return fail(err) end
    if not W.role(cid) then return fail('err_access') end
    if W.blocked(src) then return fail('err_job') end
    if rounds[cid] or making[cid] then return fail('err_round_busy') end
    if W.roundCount() >= J.max then return fail('err_rounds_max') end
    local wait = (waits[cid] or 0) - os.time()
    if wait > 0 and not first then return fail('err_round_wait', wait) end
    local list, km = route(first)
    local wild, legal = W.takeBags(#list)
    if not wild then return fail('err_stock') end
    W.save()
    nextId = nextId + 1
    local j = { id = nextId, cid = cid, name = W.nameOf(src), stage = 'van', list = list, km = km, legal = legal, right = 0, earned = 0, started = os.time() }
    rounds[cid] = j
    send(j)
    return { ok = true, close = true, msg = 'round_started' }
end
W.on('work', function(src)
    local cid, err = W.mine(src)
    if not cid then return fail(err) end
    return W.startRound(src)
end)
W.on('roundCancel', function(src)
    local cid = core:GetCitizenId(src)
    if not cid or not rounds[cid] then return fail('err_no_round') end
    endRound(rounds[cid], 'round_cancelled')
    return { ok = true }
end)

local function mineNow(src, id, stage)
    local cid, err = W.who(src)
    if not cid then return nil, err end
    local j = rounds[cid]
    if not j or j.id ~= id or j.stage ~= stage or not j.van or not DoesEntityExist(j.van) then return nil, 'err_no_round' end
    if W.blocked(src) then return nil, 'err_job' end
    return j
end
local function tooFast(src, j, pos)
    local dist, took = W.flat(j.from, pos), os.time() - j.fromAt
    if took + 1 >= dist / J.maxSpeed then return false end
    W.flag(src, ('van %dm in %ds'):format(math.floor(dist), took), 4)
    return true
end

-- One customer gets a bag. Every customer once; the strain decides about the tip and the good name.
W.on('deliver', function(src, id, i, strain)
    local j, err = mineNow(src, id, 'round')
    if not j then return fail(err) end
    i, strain = W.int(i, 1, #j.list), W.int(strain, 1, #Config.Strains)
    local c = i and j.list[i]
    if not c or not strain or c.done then return fail('err_generic') end
    local at = Customers[c.place]
    if not W.atPlace(src, at, J.reach + 1.5) then return fail('err_far') end
    if W.flat(GetEntityCoords(j.van), at) > J.van + 5.0 then return fail('err_van_far') end
    if tooFast(src, j, at) then return fail('err_generic') end
    c.done, c.right = true, strain == c.strain
    j.from, j.fromAt = at, os.time()
    local house = math.max(1, math.floor(Economy.Price('fare', J.price, 'cost')))
    j.earned = j.earned + house
    W.d.safe = W.d.safe + house
    if c.right then
        j.right = j.right + 1
        W.addName(Config.Name.right)
        W.heat(-Config.Heat.right)
    else W.addName(-Config.Name.wrong) end
    W.save()
    if open(j) == 0 then j.stage = 'back' end
    send(j)
    return { ok = true, close = true, right = c.right, msg = c.right and 'customer_happy' or 'customer_wrong' }
end)

W.on('vanBack', function(src, id)
    local j, err = mineNow(src, id, 'back')
    if not j then return fail(err) end
    local pos = GetEntityCoords(j.van)
    if GetPedInVehicleSeat(j.van, -1) ~= GetPlayerPed(src) or W.flat(pos, Places.vans[j.spot]) > J.back + 3.0 then return fail('err_far') end
    if tooFast(src, j, pos) then return fail('err_generic') end
    endRound(j)
    local wage, tip = pay(math.floor(J.base * #j.list + J.perKm * j.km + 0.5)), j.right > 0 and pay(J.tip * j.right) or 0
    W.note(j.name, 'round', j.earned, #j.list)
    if core:AddMoney(src, 'cash', wage + tip, 'job:weedshop') then W.notify(src, 'round_paid', 'success', wage, tip, j.right, #j.list) end
    if Config.Reputation then W.reputation(src, Config.Reputation.round, 'job_weedshop') end
    W.log(Config.LogRounds, 'round', src, 'Delivery round finished', 'success', { { name = 'Pay and tip', value = ('$%d + $%d'):format(wage, tip) }, { name = 'Right strains', value = ('%d of %d'):format(j.right, #j.list) }, { name = 'For the safe', value = '$' .. j.earned } })
    return { ok = true }
end)

---------------------------------------------------------------- the clock
local function tick(j, now)
    if now - j.started > J.timeout then return endRound(j, 'round_late', j.stage ~= 'van') end
    local src = W.srcOf[j.cid]
    if src then j.alone = nil else
        j.alone = j.alone or now
        if now - j.alone > J.alone then endRound(j, nil, false, true) end
        return
    end
    if not j.van then return bringOut(j, src) end
    if not DoesEntityExist(j.van) then return endRound(j, 'round_lost', j.stage ~= 'van') end
    if now - j.fromAt > 10 and j.stage ~= 'van' and GetVehicleEngineHealth(j.van) <= 0 then return endRound(j, 'round_lost', true) end
    if j.stage == 'van' and GetPedInVehicleSeat(j.van, -1) == GetPlayerPed(src) then
        j.stage, j.from, j.fromAt = 'round', GetEntityCoords(j.van), now
        send(j)
    end
end
CreateThread(function()
    while true do
        Wait(1000)
        local list = {}
        for _, j in pairs(rounds) do list[#list + 1] = j end
        for _, j in ipairs(list) do W.guard(tick, j, os.time()) end
    end
end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, j in pairs(rounds) do
        remove(j.van)
        if j.stage ~= 'back' then -- the bags that were not delivered are not lost with a restart
            local left = open(j)
            local legal = math.min(left, j.legal)
            W.d.legal, W.d.wild = W.d.legal + legal, W.d.wild + left - legal
        end
    end
    if next(rounds) then W.save() end
end)
