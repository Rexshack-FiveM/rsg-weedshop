-- Smoking a joint, and how it feels for a while. Only for show: nothing here gives an advantage.
local N = Config.Joint
local WALK = 'move_m@drunk@slightlydrunk'
local count, till, on = 0, 0, false

local function feel()
    if on then return end
    on = true
    CreateThread(function()
        RequestAnimSet(WALK)
        local limit = GetGameTimer() + 2000
        while not HasAnimSetLoaded(WALK) and GetGameTimer() < limit do Wait(20) end
        if HasAnimSetLoaded(WALK) then
            SetPedMovementClipset(PlayerPedId(), WALK, 1.0)
            RemoveAnimSet(WALK)
        end
        SetTimecycleModifier('spectator5')
        local strength = 0.0
        while GetGameTimer() < till and not C.dead() do
            local want = 0.2 * count
            strength = strength + math.max(-0.02, math.min(0.02, want - strength))
            SetTimecycleModifierStrength(strength)
            if not IsGameplayCamShaking() then ShakeGameplayCam('DRUNK_SHAKE', 0.25 * count) end
            Wait(200)
        end
        count, on = 0, false
        ClearTimecycleModifier()
        StopGameplayCamShaking(false)
        ResetPedMovementClipset(PlayerPedId(), 1.0)
    end)
end

RegisterNetEvent('rsg-weedshop:client:smoke', function()
    local ped = PlayerPedId()
    if not C.busy and not IsPedInAnyVehicle(ped, true) and not IsPedSwimming(ped) then
        C.busy = true
        TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_SMOKING_POT', 0, true)
        local stop = GetGameTimer() + N.seconds * 1000
        while GetGameTimer() < stop and not C.dead() and not IsPedRagdoll(ped) and not IsControlJustPressed(0, 73) do
            C.help('help_smoke')
            Wait(0)
        end
        ClearPedTasks(ped)
        C.busy = false
    end
    if C.dead() then return end
    count, till = math.min(N.max, count + 1), math.max(till, GetGameTimer()) + N.effect * 1000
    till = math.min(till, GetGameTimer() + N.effect * N.max * 1000)
    feel()
end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() or not on then return end
    ClearTimecycleModifier()
    StopGameplayCamShaking(false)
    ResetPedMovementClipset(PlayerPedId(), 1.0)
end)
