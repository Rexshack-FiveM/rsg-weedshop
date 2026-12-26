-- The delivery round: the van, the customers at their doors, and the way back. The server knows every step.
-- Who wants which strain is only on the list in the van: the worker has to remember it on the way to the door.
local J = Config.Round
local round, blips = nil, {}
local people = {} -- [customer] = the ped in front of the house

local function dropBlip(key) if blips[key] and DoesBlipExist(blips[key]) then RemoveBlip(blips[key]) end blips[key] = nil end
local function dropBlips() for key in pairs(blips) do dropBlip(key) end end
local function mark(key, pos, label, number)
    if blips[key] then return end
    local b = AddBlipForCoord(pos.x, pos.y, pos.z)
    SetBlipSprite(b, 1)
    SetBlipColour(b, 5)
    if number then ShowNumberOnBlip(b, number) end
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandSetBlipName(b)
    blips[key] = b
end
local function entity(net)
    if not net or not NetworkDoesNetworkIdExist(net) then return end
    local e = NetworkGetEntityFromNetworkId(net)
    return e ~= 0 and DoesEntityExist(e) and e or nil
end
-- The van is made by the server a little above the ground, with its engine off.
local function settle(van)
    if not NetworkHasControlOfEntity(van) or not HasCollisionLoadedAroundEntity(van) then return false end
    SetVehicleOnGroundProperly(van)
    SetVehicleDirtLevel(van, 0.0)
    return true
end
local function startEngine(van)
    local fuel = tonumber(Entity(van).state.fuel)
    if (fuel and fuel <= 0) or GetVehicleEngineHealth(van) <= 0 then return end
    SetVehicleNeedsToBeHotwired(van, false)
    SetVehicleUndriveable(van, false)
    SetVehicleEngineOn(van, true, false, false)
end

---------------------------------------------------------------- customers
local function removePed(i, slowly)
    local ped = people[i]
    people[i] = nil
    C.removeSpot('customer' .. i)
    if not ped or not DoesEntityExist(ped) then return end
    if not slowly then return DeleteEntity(ped) end
    SetTimeout(6000, function() if DoesEntityExist(ped) then DeleteEntity(ped) end end)
end
local function addPed(i)
    local c = round.list[i]
    local at, id = Customers[c.place], round.id
    local hash = C.model(CustomerModels[(c.place + i) % #CustomerModels + 1])
    if not hash or not round or round.id ~= id or people[i] or round.list[i].done then return end
    local ped = CreatePed(4, hash, at.x, at.y, at.z, at.w, false, false)
    SetModelAsNoLongerNeeded(hash)
    if ped == 0 then return end
    people[i] = ped
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_STAND_IMPATIENT', 0, true)
    C.addSpot('customer' .. i, { pos = at.xyz + vector3(0.0, 0.0, 1.0), radius = 1.0, dist = J.reach, first = true, options = {
        { name = 'customer' .. i, label = 'target_customer', icon = 'fa-solid fa-hand-holding', can = function() return round ~= nil and round.stage == 'round' and not round.list[i].done end, act = function()
            local van = round and entity(round.net)
            if not van or #(GetEntityCoords(van).xy - at.xy) > J.van then return C.notify('err_van_far', 'error') end
            C.openPage('door', { ok = true, mode = 'door', round = round.id, customer = i, strains = Config.Strains })
        end } } })
end
-- The customer has the bag.
function C.delivered(i)
    local ped, me = people[i], PlayerPedId()
    if not ped or not DoesEntityExist(ped) then return end
    CreateThread(function()
        if not C.dict('mp_common') then return end
        ClearPedTasks(ped)
        FreezeEntityPosition(ped, false)
        TaskPlayAnim(me, 'mp_common', 'givetake1_a', 8.0, -8.0, 1500, 48, 0.0, false, false, false)
        TaskPlayAnim(ped, 'mp_common', 'givetake1_b', 8.0, -8.0, 1500, 48, 0.0, false, false, false)
        RemoveAnimDict('mp_common')
    end)
end

---------------------------------------------------------------- the round
local function panel(key, inVan)
    local list, done
    if round.stage ~= 'van' then
        list, done = {}, 0
        for i, c in ipairs(round.list) do
            if c.done then done = done + 1 end
            list[i] = { n = i, done = c.done == true, text = c.done and L(c.right and 'list_right' or 'list_wrong') or inVan and Config.Strains[c.strain] or '?' }
        end
    end
    C.hud('round', { title = L('ui_round'), text = L(key), count = list and L('round_count', done, #list) or nil, list = list })
end

local function loop(id)
    local settled, tries, nextSlow, nextTry, shown = false, 0, 0, 0, nil
    while round and round.id == id do
        local wait, now, ped = 250, GetGameTimer(), PlayerPedId()
        local van = entity(round.net)
        local driver = van and GetPedInVehicleSeat(van, -1) == ped
        local inVan = van and IsPedInVehicle(ped, van, false)
        local pos = GetEntityCoords(ped)
        if now >= nextSlow then
            nextSlow = now + 250
            if van and not settled then settled = settle(van) end
            local r, key, done = round, nil, 0
            for i, c in ipairs(r.list) do
                if r.stage == 'round' and not c.done then
                    mark('c' .. i, Customers[c.place], L('blip_customer', i), i)
                    local gap = C.inside and 999.0 or #(pos - Customers[c.place].xyz)
                    if gap < 60.0 and not people[i] then addPed(i) elseif gap > 80.0 and people[i] then removePed(i) end
                else
                    dropBlip('c' .. i)
                    if people[i] then removePed(i, true) end
                end
                if c.done then done = done + 1 end
            end
            if not round or round.id ~= id then break end
            if van and not inVan then
                if not blips.van then mark('van', GetEntityCoords(van), L('blip_van')) end
                local p = GetEntityCoords(van)
                SetBlipCoords(blips.van, p.x, p.y, p.z)
            else dropBlip('van') end
            if round.stage == 'back' and inVan then
                mark('back', Places.vans[round.spot], L('shop_name'))
                SetBlipRoute(blips.back, true)
            else dropBlip('back') end
            if round.stage == 'van' then key = van and 'round_get_in' or 'round_go_out'
            elseif round.stage == 'back' then key = 'round_back'
            else key = inVan and 'round_drive' or 'round_walk' end
            local line = key .. done .. round.stage
            if line ~= shown then
                shown = line
                panel(key, inVan)
            end
            if driver then
                if GetIsVehicleEngineRunning(van) then tries = 15 -- from now on the worker may switch it off
                elseif tries < 15 or IsControlPressed(0, 71) then tries = tries + 1 startEngine(van) end
            end
        end
        if van and not inVan and round.stage ~= 'round' and not C.inside and #(pos - GetEntityCoords(van)) < 60.0 then
            wait = 0
            local p = GetEntityCoords(van)
            DrawMarker(2, p.x, p.y, p.z + 2.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, 0.6, 0.6, 0.6, 45, 212, 191, 190, true, false, 2, false, nil, nil, false)
        elseif round.stage == 'back' and driver then
            local at = Places.vans[round.spot]
            if #(pos.xy - at.xy) < 60.0 then
                wait = 0
                DrawMarker(1, at.x, at.y, at.z - 0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 5.0, 5.0, 0.8, 45, 212, 191, 110, false, false, 2, false, nil, nil, false)
                if #(GetEntityCoords(van).xy - at.xy) < J.back then
                    if GetEntitySpeed(van) > 1.0 then C.help('help_stop')
                    elseif now >= nextTry then
                        nextTry = now + 3000
                        CreateThread(function()
                            Wait(500) -- the server has to see where the van stands
                            if round and round.id == id then C.request('vanBack', id) end
                        end)
                    end
                end
            end
        end
        Wait(wait)
    end
end

local function stop()
    local van, ped = round and entity(round.net), PlayerPedId()
    round = nil
    dropBlips()
    for i in pairs(people) do removePed(i) end
    C.hud('round', nil)
    if van and IsPedInVehicle(ped, van, false) then TaskLeaveVehicle(ped, van, 0) end
end
RegisterNetEvent('rsg-weedshop:client:round', function(new)
    if not new then if round then stop() end return end
    local fresh = not round or round.id ~= new.id
    if fresh and round then stop() end
    round = new
    if fresh then CreateThread(function() loop(new.id) end) end
end)

-- Back at the character screen.
AddEventHandler('rsg-core:client:dataChanged', function(data) if not data and round then stop() end end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    dropBlips()
    for i in pairs(people) do removePed(i) end
end)
