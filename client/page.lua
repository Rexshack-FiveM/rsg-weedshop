-- The page (door, laptop, counter, a customer's door) and the small panel for a delivery round. The page only asks; the server decides.
local isOpen, opening, mode, fixed = false, false, nil, nil
local GENERIC = { ok = false, err = 'err_generic' }

function C.closePage()
    if not isOpen then return end
    isOpen = false
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

-- which: 'page' or 'counter', the name of the server request that fills it. data: shows this instead of asking the server.
function C.openPage(which, ready)
    if isOpen or opening or C.moving or C.busy or IsPauseMenuActive() or IsNuiFocused() or C.dead() then return end
    opening = true
    local data = ready or C.request(which)
    opening = false
    if not data or isOpen or IsNuiFocused() then return end
    isOpen, mode, fixed = true, which, ready
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(true)
    SendNUIMessage({ action = 'open', labels = LocaleTable(), data = data })
    CreateThread(function()
        while isOpen do
            DisableAllControlActions(0)
            EnableControlAction(0, 249, true) -- push to talk
            if C.dead() then C.closePage() end
            Wait(0)
        end
    end)
end

-- id: 'round'. data: { title, text, count, list = { { n, text, done } } } or nil.
function C.hud(id, data) SendNUIMessage({ action = 'hud', id = id, data = data }) end

RegisterNUICallback('close', function(_, cb) C.closePage() cb({ ok = true }) end)
RegisterNUICallback('page', function(_, cb) cb(isOpen and (fixed or Callback.await(mode)) or GENERIC) end)

local ASKS = { buy = { 'price' }, sell = { 'price' }, withdraw = { 'amount' }, deposit = { 'amount' }, farm = { 'yes' }, order = { 'price' }, upgrade = { 'name', 'price' }, nearby = {}, hire = { 'target' }, fire = { 'cid' },
    work = {}, roundCancel = {}, joints = { 'count', 'price' }, sellBags = { 'count', 'price' }, deliver = { 'round', 'customer', 'strain' } }
for name, fields in pairs(ASKS) do
    RegisterNUICallback(name, function(data, cb)
        if not isOpen or type(data) ~= 'table' then return cb(GENERIC) end
        local res = Callback.await(name, data[fields[1] or ''], data[fields[2] or ''], data[fields[3] or '']) or GENERIC
        cb(res)
        if res.ok and res.close then
            C.closePage()
            if name == 'deliver' then C.delivered(data.customer) end
            if res.msg then C.notify(res.msg, res.right == false and 'warn' or 'success', table.unpack(res.args or {})) end
        end
    end)
end
AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and isOpen then
        SetNuiFocusKeepInput(false)
        SetNuiFocus(false, false)
    end
end)
