-- The police: a tip when the heat is high, a warrant, and searching the shop. Bags without papers are taken and destroyed.
local core, fail, C = W.core, W.fail, Config.Raid
local warrant, asked = nil, {} -- warrant: until when; asked[src]: the last command
local acting = {}              -- [src] = when they began to search
local knows = {}               -- [src] = true: their page shows the warrant

-- The grade of somebody who is on duty with the police, or nil.
local function officer(src)
    local job = core:GetJob(src)
    if not job or job.name ~= C.job then return end
    if GetResourceState('rsg-police') == 'started' then
        local ok, on = pcall(function() return exports['rsg-police']:IsOnDuty(src) end)
        if not ok or on ~= true then return end
    end
    return tonumber(job.grade) or 0
end
-- People of the shop are left out, so nobody warns their own people.
local function involved(cid) return W.role(cid) ~= nil end
local function officers()
    local list = {}
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        if officer(src) and not involved(core:GetCitizenId(src)) then list[#list + 1] = src end
    end
    return list
end
local function awake()
    local n = 0
    for cid in pairs(W.srcOf) do if involved(cid) then n = n + 1 end end
    return n >= C.online
end

function W.warrantOpen() return warrant ~= nil and warrant > os.time() and W.owned() end
function W.mayRaid(src) return W.warrantOpen() and officer(src) ~= nil and not involved(core:GetCitizenId(src)) end
local function refresh()
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        local now = W.mayRaid(src) or nil
        if knows[src] ~= now then
            knows[src] = now
            W.sendMine(src)
        end
    end
end
function W.endWarrant()
    if not warrant then return end
    warrant = nil
    W.guard(refresh)
end
function W.tip()
    if not C.enabled then return end
    for _, src in ipairs(officers()) do W.notify(src, 'police_tip', 'warn', C.command) end
end
CreateThread(function()
    while true do
        Wait(5000)
        if warrant and not W.warrantOpen() then warrant = nil end
        if warrant or next(knows) then W.guard(refresh) end
    end
end)
AddEventHandler('playerDropped', function() asked[source], acting[source], knows[source] = nil, nil, nil end)
AddEventHandler('rsg-core:server:playerUnloaded', function(src) acting[src], knows[src] = nil, nil end)

if not C.enabled then return end

RegisterCommand(C.command, function(src)
    if src == 0 or not W.ready or asked[src] and GetGameTimer() - asked[src] < 2000 then return end
    asked[src] = GetGameTimer()
    local cid, err = W.who(src)
    if not cid then return W.notify(src, err, 'error') end
    local grade = officer(src)
    if not grade or grade < C.grade then return W.notify(src, 'err_officer', 'error') end
    if W.warrantOpen() then return W.notify(src, 'err_warrant_open', 'info') end
    -- One answer for everything that is missing, so the command tells nothing about the shop.
    if not W.owned() or W.d.heat < Config.Heat.police or involved(cid) or os.time() - W.d.raided < C.againHours * 3600 or not awake() then return W.notify(src, 'err_grounds', 'error') end
    warrant = os.time() + C.minutes * 60
    refresh()
    for _, id in ipairs(officers()) do W.notify(id, 'warrant', 'warn', C.minutes) end
    W.log(Config.LogRaids, 'warrant', src, 'Warrant for the weed shop', 'warn')
end, false)

local function may(src)
    local cid, err = W.who(src)
    if not cid then return nil, err end
    if not W.mayRaid(src) then return nil, 'err_warrant' end
    if not W.inside[src] or not W.near(src, Room.stock, Config.Reach + 2.5) then return nil, 'err_far' end
    return cid
end
W.on('raid', function(src)
    local cid, err = may(src)
    if not cid then return fail(err) end
    acting[src] = GetGameTimer()
    return { ok = true, seconds = C.seconds }
end)
W.on('raidDone', function(src)
    local took = acting[src] and GetGameTimer() - acting[src] or 0
    acting[src] = nil
    if took < C.seconds * 1000 - 400 or took > C.seconds * 1000 + 10000 then return fail('err_generic') end
    local cid, err = may(src)
    if not cid then return fail(err) end
    warrant = nil -- one search for each warrant
    local d = W.d
    local found = d.wild
    d.wild, d.raided, d.closed = 0, os.time(), os.time() + C.closedMinutes * 60
    W.heat(math.min(0, C.heatAfter - d.heat))
    W.save()
    W.note('', 'raid', 0, found)
    local reward = math.min(C.rewardMax, found * C.reward)
    if reward > 0 then core:AddMoney(src, 'bank', reward, 'job:police') end
    W.tell(found > 0 and 'raid_lost' or 'raided', 'error', found > 0 and found or nil)
    W.log(Config.LogRaids, 'raid', src, 'Weed shop searched by the police', 'alert', { { name = 'Bags found', value = tostring(found) }, { name = 'Reward', value = '$' .. reward } })
    refresh()
    return { ok = true, msg = found > 0 and 'raid_found' or 'raid_none', args = found > 0 and { found, reward } or nil }
end)
