ESX = exports["es_extended"]:getSharedObject()

RegisterNetEvent('fuel:buyJerrican')
AddEventHandler('fuel:buyJerrican', function()
    local _source = source
    local xPlayer = ESX.GetPlayerFromId(_source)

    print("^2[DEBUG SERVER] ^3Event fuel:buyJerrican reçu")

    if xPlayer then
        if xPlayer.getMoney() >= Config.Jerrican.price then
            xPlayer.removeMoney(Config.Jerrican.price)
            xPlayer.addInventoryItem('jerrican', 1)

            TriggerClientEvent('esx:showNotification', _source,
                'Tu as acheté un jerrican pour ~g~$' .. Config.Jerrican.price)
        else
            TriggerClientEvent('esx:showNotification', _source, 'Argent ~r~insuffisant~s~ ou pas en format ~r~liquide~s~ !')
        end
    else
        print("^1[SERVER] xPlayer introuvable pour " .. _source)
    end
end)


-- Rendre l’item jerrican UTILISABLE
ESX.RegisterUsableItem('jerrican', function(source)
    local xPlayer = ESX.GetPlayerFromId(source)

    if xPlayer then

        xPlayer.removeInventoryItem('jerrican', 1)

        TriggerClientEvent('nFuel:giveJerryCanWeapon', source)

        TriggerClientEvent('esx:showNotification', source,
            'Tu utilises ton jerrican (~g~4500~s~ unités)')
    end
end)



RegisterNetEvent('fuel:buyFuel')
AddEventHandler('fuel:buyFuel', function(liters)
    local _source = source
    local xPlayer = ESX.GetPlayerFromId(_source)

    local pricePerLiter = Config.PricePerLiter
    local totalPrice = liters * pricePerLiter

    if xPlayer.getMoney() >= totalPrice then
        xPlayer.removeMoney(totalPrice)

        TriggerClientEvent('fuel:addFuel', _source, liters)

        TriggerClientEvent('esx:showNotification', _source, "Vous avez payé ~g~" .. totalPrice .. "$ ~s~pour ~o~" .. liters .. "L ~s~d'essence")
        TriggerClientEvent('esx:showNotification', _source, "Vous commencez à mettre votre essence...")
    else
        TriggerClientEvent('esx:showNotification', _source, 'Argent ~r~insuffisant~s~ ou pas en format ~r~liquide~s~ !')
    end
end)