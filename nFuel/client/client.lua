ESX = nil

ESX = exports["es_extended"]:getSharedObject()

local arrowColors = {
    "~r~",  -- rouge
    "~o~",  -- orange
    "~y~",  -- jaune
    "~g~",  -- vert
    "~c~",  -- cyan
    "~b~",  -- bleu
    "~p~",  -- violet
    "~m~",  -- rose
    "~w~",  -- blanc
}

local arrowIndex = 1
local fuelMenuOpen = false

CreateThread(function()
    while true do
        arrowIndex = arrowIndex + 1
        if arrowIndex > #arrowColors then arrowIndex = 1 end
        Wait(500)
    end
end)

function AnimatedArrow()
    return arrowColors[arrowIndex]
end

local function IsNearStation()
    local ped = PlayerPedId()
    local pedCoords = GetEntityCoords(ped)

    for k,v in pairs(Config.GasStations) do
        local dist = #(vector3(v.x, v.y, v.z) - pedCoords)
        if dist <= 10 then
            return true
        end
    end
    return false
end


function GetClosestVehicleInFront()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local forward = GetOffsetFromEntityInWorldCoords(ped, 0.0, 5.0, 0.0)

    local rayHandle = StartShapeTestCapsule(coords.x, coords.y, coords.z, forward.x, forward.y, forward.z, 1.0, 10, ped, 7)

    local _, hit, _, _, entity = GetShapeTestResult(rayHandle)

    if hit == 1 and DoesEntityExist(entity) and IsEntityAVehicle(entity) then
        return entity
    end

    return nil
end


CreateThread(function()
    while true do
        Wait(5000)

        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false) 

        if veh ~= 0 and IsPedInAnyVehicle(ped, false) and GetPedInVehicleSeat(veh, -1) == ped then
            local speed = GetEntitySpeed(veh) * 3.6  -- Vitesse en km/h (adapte si tu veux en mph)
            local fuel = GetVehicleFuelLevel(veh)
            
            if fuel > 0 then
                local consumption = 0.1 + (speed / 1000)  -- Exemple : 0.1% base + plus si vitesse haute (adapte les valeurs)
                SetVehicleFuelLevel(veh, fuel - consumption)
                
                if fuel - consumption <= 0 then
                    SetVehicleEngineOn(veh, false, false, true)
                    ESX.ShowNotification("Votre véhicule n'a plus d'essence !")
                end
            end
        end
    end
end)

local function IsHoldingJerryCan()
    return GetSelectedPedWeapon(PlayerPedId()) == `WEAPON_PETROLCAN`
end

RegisterNetEvent('nFuel:giveJerryCanWeapon')
AddEventHandler('nFuel:giveJerryCanWeapon', function()
    GiveWeaponToPed(PlayerPedId(), GetHashKey("WEAPON_PETROLCAN"), 4500, false, true)
end)



local MenuFuel = RageUI.CreateMenu("Station Essence", "Essence")
MenuFuel.Closed = function() fuelMenuOpen = false end

function OpenMenuFuel()
    fuelMenuOpen = not fuelMenuOpen
    RageUI.Visible(MenuFuel, fuelMenuOpen)

    if fuelMenuOpen then
        CreateThread(function()
            while fuelMenuOpen do
                Wait(1)

                RageUI.IsVisible(MenuFuel, function()
                local ped = PlayerPedId()
                local veh = GetVehiclePedIsIn(ped, false)
                if veh == 0 then
                    veh = GetClosestVehicleInFront()
                end

                local fuelLevelText = "Véhicule non détecté"

                if veh and veh ~= 0 then
                    fuelLevelText = math.floor(GetVehicleFuelLevel(veh)) .. " %"
                end

                    RageUI.Separator("Quantité d'essence : ~o~" .. fuelLevelText .. "~s~")
                    RageUI.Separator("Prix du plein d'essence : ~g~" .. Config.RefuelPrice .. "~s~$")
                    RageUI.Separator("Prix du litre : ~g~" .. Config.PricePerLiter .. "~s~$")
                    RageUI.Separator("↓ ~b~Actions possibles~s~ ↓")

                    RageUI.Button(AnimatedArrow().."→ ~s~Mettre de l'essence dans le véhicule", nil, {RightLabel = " "}, true, {
                    onSelected = function()
                        local veh = GetClosestVehicleInFront()
                        if veh then
                            fuelMenuOpen = false
                            RageUI.Visible(MenuFuel, false)

                            _G.pendingFuelVehicle = veh

                            SetNuiFocus(true, true)
                            SendNUIMessage({ 
                                action = "openFuelUI", 
                                currentFuel = GetVehicleFuelLevel(veh),
                                pricePerLiter = Config.PricePerLiter 
                            })
                        else
                            ESX.ShowNotification("Le véhicule n'est ~r~pas détecté~s~. Sortez du véhicule si nécessaire.")
                        end
                    end
                })

                    RageUI.Button(AnimatedArrow().."→ ~s~Acheter un Jerrican", "Achète un bidon pour mettre de l'essence n'importe quand", {RightLabel = Config.Jerrican.price .. " $"}, true, {
                    onSelected = function()
                        _G.pendingJerryCan = true
                        TriggerEvent("universalPayment:open", Config.Jerrican.price, "jerrican")
                    end
                })

                end)
            end
        end)
    end
end


-- RegisterCommand("fuel", function() OpenMenuFuel() end)
-- RegisterKeyMapping("fuel", "Ouvrir le menu pour l'essence", "keyboard", "F9")


CreateThread(function()
    while true do
        local wait = 1000
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        for _, station in pairs(Config.GasStations) do
            local dist = #(coords - vector3(station.x, station.y, station.z))

            if dist < station.radius then
                wait = 0
                ESX.ShowHelpNotification("Appuyez sur ~INPUT_CONTEXT~ pour accéder à la station essence")

                if IsControlJustPressed(0, 38) then
                    OpenMenuFuel()
                end
            end
        end

        Wait(wait)
    end
end)


CreateThread(function()
    for _, pos in ipairs(Config.GasStations) do
        local blip = AddBlipForCoord(pos.x, pos.y, pos.z)
        SetBlipSprite(blip, 361) 
        SetBlipScale(blip, 0.6)
        SetBlipColour(blip, 49)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString("Station Essence")
        EndTextCommandSetBlipName(blip)
    end
end)


CreateThread(function()
    local jerryCanFuel = 0

    while true do
        Wait(0)

        if IsHoldingJerryCan() then
            local ped = PlayerPedId()
            local veh = GetClosestVehicleInFront()

            if veh then
                local fuel = GetVehicleFuelLevel(veh)

                BeginTextCommandDisplayHelp("STRING")
                AddTextComponentSubstringPlayerName("MAINTENIR ~o~[E]~s~ pour remplir le réservoir")
                EndTextCommandDisplayHelp(0, false, true, -1)

                if IsControlJustPressed(0, 38) then  

                    if IsPedInAnyVehicle(ped, false) then
                        ESX.ShowNotification("~r~Action impossible~s~ : Sortez du véhicule pour mettre de l'essence")

                    elseif fuel >= 100 then
                        ESX.ShowNotification("~r~Action impossible~s~ : Le véhicule est déjà plein")

                    else
                        local maxFuel = 100
                        local lastNotified = math.floor(fuel / 10) * 10

                        if jerryCanFuel == 0 then
                            TriggerServerEvent('nFuel:useJerryCan')
                        end

                        FreezeEntityPosition(ped, true)
                        StartFuelAnim() -- 🔥 DÉBUT ANIMATION

                        local continueFilling = true
                        while fuel < maxFuel and IsHoldingJerryCan() and continueFilling do
                            Wait(700)
                            local toAdd = 2

                            if fuel + toAdd > maxFuel then
                                toAdd = maxFuel - fuel
                            end

                            if jerryCanFuel + toAdd > 100 then
                                toAdd = 100 - jerryCanFuel
                            end

                            fuel = fuel + toAdd
                            jerryCanFuel = jerryCanFuel + toAdd
                            SetVehicleFuelLevel(veh, math.min(fuel, maxFuel))

                            local fuelPercent = math.floor(fuel / 10) * 10
                            if fuelPercent > lastNotified then
                                lastNotified = fuelPercent
                                ESX.ShowNotification("Essence : ~o~" .. fuelPercent .. "%")
                            end

                            if not IsControlPressed(0, 38) or #(GetEntityCoords(ped) - GetEntityCoords(veh)) > 3.0 then
                                continueFilling = false
                                ESX.ShowNotification("~r~Remplissage interrompu")
                                break
                            end

                            if jerryCanFuel >= 100 then
                                ESX.ShowNotification("~r~Le bidon est vide !")
                                RemoveWeaponFromPed(ped, `WEAPON_PETROLCAN`)
                                jerryCanFuel = 0
                                break
                            end

                            if fuel >= maxFuel then
                                ESX.ShowNotification("~g~Le véhicule est plein : 100% d'essence !")
                                break
                            end
                        end

                        StopFuelAnim() -- 🛑 FIN ANIMATION
                        FreezeEntityPosition(ped, false)
                    end
                end
            end
        end
    end
end)



function DrawHelp(text)
    SetTextComponentFormat("STRING")
    AddTextComponentString(text)
    DisplayHelpTextFromStringLabel(0, 0, 1, -1)
end

RegisterNetEvent("fuel:openUI")
AddEventHandler("fuel:openUI", function(currentFuel)
    SendNUIMessage({ action = "openFuelUI", currentFuel = currentFuel or 0 })
end)



RegisterNUICallback("buyFuel", function(data, cb)
    local liters = tonumber(data.liters)
    if liters and liters > 0 and _G.pendingFuelVehicle then
        local price = liters * Config.PricePerLiter

        _G.pendingFuelPurchase = {
            veh = _G.pendingFuelVehicle,
            liters = liters,
            price = price
        }

        TriggerEvent("universalPayment:open", price, "fuel")
    else
        ESX.ShowNotification("~r~Action impossible~s~ : Quantité invalide !")
    end

    _G.pendingFuelVehicle = nil

    SetNuiFocus(false, false)
    SendNUIMessage({ action = "close" })
    cb("ok")
end)



RegisterNetEvent('fuel:addFuel')
AddEventHandler('fuel:addFuel', function(liters)
    local ped = PlayerPedId()
    local veh = GetClosestVehicleInFront()
    if not veh then return end

    local currentFuel = GetVehicleFuelLevel(veh)
    local maxFuel = math.min(currentFuel + liters, 100)
    local lastNotified = math.floor(currentFuel / 10) * 10

    FreezeEntityPosition(ped, true)
    local stopFuel = false

    CreateThread(function()
        while not stopFuel and currentFuel < maxFuel do
            DrawHelp("Appuyez sur ~INPUT_CONTEXT~ pour arrêter de mettre de l'essence")
            if IsControlJustPressed(0, 38) then
                stopFuel = true
            end
            Wait(0)
        end
    end)

    while currentFuel < maxFuel and not stopFuel do
        Wait(700)
        local step = math.min(2, maxFuel - currentFuel)
        currentFuel = currentFuel + step
        SetVehicleFuelLevel(veh, currentFuel)

        local fuelPercent = math.floor(currentFuel / 10) * 10
        if fuelPercent > lastNotified then
            lastNotified = fuelPercent
            ESX.ShowNotification("Essence : ~o~" .. fuelPercent .. "%")
        end
    end

    FreezeEntityPosition(ped, false)

    if stopFuel then
        ESX.ShowNotification("~r~Action terminée~s~ : Remplissage interrompu")
    else
        ESX.ShowNotification("~g~+" .. liters .. "% ~s~d'essence ajouté !")
    end
end)


Citizen.CreateThread(function()
    while true do
        local wait = 1000
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        for k, v in pairs(Config.GasStations) do
            local pos = vector3(v.x, v.y, v.z)
            local dist = #(coords - pos)

            if dist < 3.0 then
                wait = 0
                ESX.ShowHelpNotification("Appuyez sur ~INPUT_CONTEXT~ pour accéder à la station d'essence")

                if IsControlJustPressed(1, 38) then
                    OpenMenuFuel()
                end
            end
        end

        Citizen.Wait(wait)
    end
end)




RegisterNetEvent("universalPayment:result")
AddEventHandler("universalPayment:result", function(success, paymentType)

    -- Jerrican
    if _G.pendingJerryCan then
        if success then
            TriggerEvent('nFuel:giveJerryCanWeapon')
            ESX.ShowNotification("~g~Paiement accepté~s~ : vous recevez votre Jerrican")
        else
            ESX.ShowNotification("~r~Paiement refusé~s~ : Vous ne recevrez pas de Jerrican")
        end
        _G.pendingJerryCan = nil
        return
    end

-- Essence
if _G.pendingFuelPurchase then
    local data = _G.pendingFuelPurchase

    if success and data.veh then
        local ped = PlayerPedId()
        local veh = data.veh
        local litersToAdd = data.liters
        local currentFuel = GetVehicleFuelLevel(veh)
        local targetFuel = math.min(currentFuel + litersToAdd, 100)
        local lastNotified = math.floor(currentFuel / 10) * 10

        FreezeEntityPosition(ped, true)
        StartFuelAnim()

        local continueFilling = true

        CreateThread(function()
            while continueFilling do
                DrawFuelHelp()

                if IsControlJustPressed(0, 38) then -- E
                    continueFilling = false
                    ESX.ShowNotification("~r~Remplissage interrompu~s~")
                end

                Wait(0)
            end
        end)

        while currentFuel < targetFuel and continueFilling do
            Wait(700)

            local toAdd = 2
            if currentFuel + toAdd > targetFuel then
                toAdd = targetFuel - currentFuel
            end

            currentFuel = currentFuel + toAdd
            SetVehicleFuelLevel(veh, currentFuel)

            local fuelPercent = math.floor(currentFuel / 10) * 10
            if fuelPercent > lastNotified then
                lastNotified = fuelPercent
                ESX.ShowNotification("Essence : ~o~" .. fuelPercent .. "%")
            end

            if #(GetEntityCoords(ped) - GetEntityCoords(veh)) > 3.0 then
                continueFilling = false
                ESX.ShowNotification("~r~Remplissage interrompu~s~ : trop loin du véhicule")
            end
        end

        continueFilling = false

        StopFuelAnim()
        FreezeEntityPosition(ped, false)

        if currentFuel >= targetFuel then
            ESX.ShowNotification("~g~Transaction réussie~s~ : Essence ajoutée : +"..litersToAdd.." litres")
        end

    elseif not success then
        ESX.ShowNotification("~r~Transaction annulée~s~ : Paiement refusé, essence non ajoutée")
    end

    _G.pendingFuelPurchase = nil
end
end)

function StartFuelAnim()
    local ped = PlayerPedId()

    RequestAnimDict("timetable@gardener@filling_can")
    while not HasAnimDictLoaded("timetable@gardener@filling_can") do
        Wait(0)
    end

    TaskPlayAnim(
        ped,
        "timetable@gardener@filling_can",
        "gar_ig_5_filling_can",
        8.0, -8.0,
        -1,
        49, 
        0,
        false, false, false
    )
end

function StopFuelAnim()
    ClearPedTasks(PlayerPedId())
end

function DrawFuelHelp()
    BeginTextCommandDisplayHelp("STRING")
    AddTextComponentSubstringPlayerName("Appuyez sur ~INPUT_CONTEXT~ pour arrêter de mettre de l'essence")
    EndTextCommandDisplayHelp(0, false, true, -1)
end



---RegisterCommand Dev pour définir la niveau d'essence du vehicule le plus proche : Pas de limite admin (si activé tout le monde peut utiliser la commande)

-- RegisterCommand("setfuel", function(source, args)
--     if not args[1] then
--         ESX.ShowNotification("~r~Usage : /setfuel [0-100]")
--         ESX.ShowNotification("Commande développeur : Pensez a l'enlever ligne 391 à 424")
--         return
--     end

--     local fuel = tonumber(args[1])

--     if fuel == nil then
--         ESX.ShowNotification("~r~Valeur invalide~s~ : entrez un nombre entre 0 et 100.")
--         ESX.ShowNotification("Commande développeur : Pensez a l'enlever ligne 391 à 424")
--         return
--     end

--     if fuel < 0 then fuel = 0 end
--     if fuel > 100 then fuel = 100 end

--     local ped = PlayerPedId()
--     local veh = GetVehiclePedIsIn(ped, false)

--     if veh == 0 then
--         local coords = GetEntityCoords(ped)
--         veh = GetClosestVehicle(coords.x, coords.y, coords.z, 5.0, 0, 70)
--     end

--     if veh == 0 or veh == nil then
--         ESX.ShowNotification("~r~Aucun véhicule détecté.")
--         ESX.ShowNotification("Commande développeur : Pensez a l'enlever ligne 391 à 424")
--         return
--     end

--     SetVehicleFuelLevel(veh, fuel + 0.0)
--     ESX.ShowNotification("Essence mise à ~o~" .. fuel .. "~s~%")
--     ESX.ShowNotification("Commande développeur : Pensez a l'enlever ligne 391 à 424")
-- end)