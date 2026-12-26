-- Inside the shop: the seller at the counter, the laptop, the stock (for the police) and the way out.
local built, seller = false, nil

local function fade(out)
    if out then DoScreenFadeOut(400) else DoScreenFadeIn(600) end
    local limit = GetGameTimer() + 1500
    while not (out and IsScreenFadedOut() or not out and IsScreenFadedIn()) and GetGameTimer() < limit do Wait(0) end
end

-- Moves the player and waits until the floor is there, so nobody falls through the map.
local function put(x, y, z, heading, interior)
    local ped = PlayerPedId()
    ClearPedTasksImmediately(ped)
    FreezeEntityPosition(ped, true)
    RequestCollisionAtCoord(x, y, z)
    SetEntityCoordsNoOffset(ped, x, y, z, false, false, false)
    SetEntityHeading(ped, heading)
    SetGameplayCamRelativeHeading(0.0)
    local limit = GetGameTimer() + 8000
    while GetGameTimer() < limit do
        local id = interior and GetInteriorAtCoords(x, y, z) or 0
        if (not interior or id ~= 0 and IsInteriorReady(id)) and HasCollisionLoadedAroundEntity(ped) then break end
        RequestCollisionAtCoord(x, y, z)
        Wait(50)
    end
    FreezeEntityPosition(ped, false)
end

---------------------------------------------------------------- spots
local function here() return C.inside end
-- An officer searches the shop. The server looks at how long it took.
local function search()
    if C.busy then return end
    C.busy = true
    local res = C.request('raid')
    if res then
        local ped = PlayerPedId()
        TaskStartScenarioInPlace(ped, 'PROP_HUMAN_BUM_BIN', 0, true)
        local till, stopped = GetGameTimer() + res.seconds * 1000, false
        while GetGameTimer() < till do
            C.help('help_search', math.ceil((till - GetGameTimer()) / 1000))
            if C.dead() or not C.inside or #(GetEntityCoords(ped) - Room.stock) > Config.Reach + 2.0 or IsControlJustPressed(0, 73) then stopped = true break end
            Wait(0)
        end
        ClearPedTasks(ped)
        if not stopped then
            res = C.request('raidDone')
            if res then C.notify(res.msg, 'success', table.unpack(res.args or {})) end
        end
    end
    C.busy = false
end
-- The room is shared with the helicopter tours: each player sees the furniture that is switched on for them.
local function furnish(smoke)
    local id = GetInteriorAtCoords(Room.centre.x, Room.centre.y, Room.centre.z)
    if id == 0 then return end
    for _, set in ipairs(smoke and Room.sets.off or Room.sets.on) do DeactivateInteriorEntitySet(id, set) end
    for _, set in ipairs(smoke and Room.sets.on or Room.sets.off) do ActivateInteriorEntitySet(id, set) end
    RefreshInterior(id)
end
local function removeSeller() if seller and DoesEntityExist(seller) then DeleteEntity(seller) end seller = nil end
local function addSeller()
    local at, hash = Room.seller, nil
    for _, name in ipairs(Room.sellerModels) do hash = hash or C.model(name) end
    if not hash or not C.inside then return end
    seller = CreatePed(4, hash, at.x, at.y, at.z, at.w, false, false)
    SetModelAsNoLongerNeeded(hash)
    if seller == 0 then seller = nil return end
    SetEntityInvincible(seller, true)
    SetBlockingOfNonTemporaryEvents(seller, true)
    FreezeEntityPosition(seller, true)
    TaskStartScenarioInPlace(seller, 'WORLD_HUMAN_STAND_MOBILE', 0, true)
end
-- The laptop stands where the game puts it.
local function desk()
    local obj = GetClosestObjectOfType(Room.centre.x, Room.centre.y, Room.centre.z, Room.size, joaat(Room.laptop), false, false, false)
    return obj ~= 0 and DoesEntityExist(obj) and GetEntityCoords(obj) or Room.desk
end
local function addSpots()
    C.addSpot('counter', { pos = Room.seller.xyz + vector3(0.0, 0.0, 1.0), radius = 0.9, dist = Config.Reach + 0.5, options = {
        { name = 'counter', label = 'target_counter', icon = 'fa-solid fa-store', can = here, act = function() C.openPage('counter') end } } })
    C.addSpot('laptop', { pos = desk(), radius = 0.8, dist = Config.Reach, options = {
        { name = 'laptop', label = 'target_laptop', icon = 'fa-solid fa-laptop', can = function() return here() and C.role ~= nil end, act = function() C.openPage('page') end } } })
    C.addSpot('stock', { pos = Room.stock, radius = 0.9, dist = Config.Reach, first = true, options = {
        { name = 'stock', label = 'target_search', icon = 'fa-solid fa-magnifying-glass', can = function() return here() and C.warrant end, act = search } } })
    C.addSpot('exit', { pos = Room.exit + vector3(0.0, 0.0, 1.0), radius = 1.0, dist = Config.Reach, options = {
        { name = 'exit', label = 'target_exit', icon = 'fa-solid fa-door-open', can = here, act = function() C.request('leave') end } } })
end
local function loop()
    while C.inside do
        local e = Room.exit
        DrawMarker(1, e.x, e.y, e.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.7, 0.7, 0.2, 96, 165, 250, 110, false, false, 2, false, nil, nil, false)
        if C.warrant then DrawMarker(2, Room.stock.x, Room.stock.y, Room.stock.z + 0.7, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, 0.3, 0.3, 0.3, 251, 146, 60, 190, true, false, 2, false, nil, nil, false) end
        Wait(0)
    end
end

---------------------------------------------------------------- in and out
local function reset()
    C.inside = false
    if built then
        for _, name in ipairs({ 'counter', 'laptop', 'stock', 'exit' }) do C.removeSpot(name) end
        furnish(false)
    end
    removeSeller()
    built = false
end

RegisterNetEvent('rsg-weedshop:client:enter', function()
    C.closePage()
    C.moving, C.inside = true, true
    fade(true)
    put(Room.exit.x, Room.exit.y, Room.exit.z + 1.0, Room.entry, true)
    if C.inside then
        built = true
        furnish(true)
        Wait(500) -- the furniture appears
        addSeller()
    end
    C.moving = false
    if not C.inside then removeSeller() return fade(false) end -- sent out again meanwhile
    addSpots()
    fade(false)
    loop()
end)
RegisterNetEvent('rsg-weedshop:client:leave', function()
    C.closePage()
    C.moving = true
    fade(true)
    reset()
    put(Places.outside.x, Places.outside.y, Places.outside.z + 1.0, Places.outside.w, false)
    C.moving = false
    fade(false)
end)
RegisterNetEvent('rsg-weedshop:client:gone', function() -- somewhere else already
    C.closePage()
    reset()
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    local was = C.inside
    reset()
    if not was then return end
    FreezeEntityPosition(PlayerPedId(), false)
    SetEntityCoordsNoOffset(PlayerPedId(), Places.outside.x, Places.outside.y, Places.outside.z + 1.0, false, false, false)
    DoScreenFadeIn(0)
end)
