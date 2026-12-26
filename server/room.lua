-- Going in and out of the shop. The room is its own world (routing bucket), the same one for everybody. The door is open to all.
local core, fail, inside = W.core, W.fail, W.inside
local BUCKET = 48001

local function grace(src) if GetResourceState('rsg-anticheat') == 'started' then exports['rsg-anticheat']:Grace(src, 15) end end
local function restore(src) if GetPlayerRoutingBucket(src) == BUCKET then SetPlayerRoutingBucket(src, 0) end end

W.on('enter', function(src)
    local cid, err = W.who(src)
    if not cid then return fail(err) end
    if GetResourceState('rsg-ipl') ~= 'started' then return fail('err_room') end
    if inside[src] or not W.atPlace(src, Places.door, Config.DoorDistance + 2.5) then return fail('err_far') end
    core:Save(src) -- the place to come back to after a disconnect is this side of the door
    inside[src] = { at = GetGameTimer() }
    grace(src)
    SetRoutingBucketPopulationEnabled(BUCKET, false)
    SetPlayerRoutingBucket(src, BUCKET)
    TriggerClientEvent('rsg-weedshop:client:enter', src)
    return { ok = true, close = true }
end)

function W.leave(src)
    if not inside[src] then return false end
    inside[src] = nil
    grace(src)
    restore(src)
    TriggerClientEvent('rsg-weedshop:client:leave', src)
    return true
end
-- The player is somewhere else already (hospital, prison, logout, moved by staff): only tidy up.
function W.clear(src)
    if not inside[src] then return end
    inside[src] = nil
    if GetPlayerName(src) then
        restore(src)
        TriggerClientEvent('rsg-weedshop:client:gone', src)
    end
end
AddEventHandler('rsg-core:server:respawned', function(src) W.clear(src) end)

W.on('leave', function(src)
    local cid, err = W.who(src)
    if not cid then return fail(err) end
    if not inside[src] then return fail('err_generic') end
    if not W.near(src, Room.exit, Config.Reach + 2.5) then return fail('err_far') end
    W.leave(src)
    return { ok = true }
end)
if Config.LeaveCommand then
    RegisterCommand(Config.LeaveCommand, function(src)
        if src == 0 or not inside[src] then return end
        local cid, err = W.who(src)
        if not cid then return W.notify(src, err, 'error') end
        W.leave(src)
    end, false)
end

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for src in pairs(inside) do grace(src) restore(src) end -- the client puts itself outside when its half stops
end)
CreateThread(function()
    while true do
        Wait(3000)
        local now, list = GetGameTimer(), {}
        for src, at in pairs(inside) do
            local pos = W.posOf(src)
            if GetPlayerRoutingBucket(src) ~= BUCKET or pos and now - at.at > 20000 and #(pos - Room.centre) > 80.0 then list[#list + 1] = src end
        end
        for _, src in ipairs(list) do W.clear(src) end
    end
end)
