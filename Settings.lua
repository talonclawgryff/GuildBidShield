-- Settings UI for GuildBidShield
GuildBidShield = GuildBidShield or {}

function GuildBidShield.CreateSettingsMenu()
    local LAM = LibAddonMenu2
    
    if not LAM then 
        return 
    end
    
    local panelData = {
        type = "panel",
        name = GuildBidShield.STRINGS.ADDON_NAME,
        author = GuildBidShield.AUTHOR,
        version = GuildBidShield.VERSION,
        registerForRefresh = true,
        registerForDefaults = true,
    }

    LAM:RegisterAddonPanel("GuildBidShieldPanel", panelData)

    local optionsTable = {
        {
            type = "editbox",
            name = GuildBidShield.STRINGS.SETTINGS_MAX_BID_NAME,
            tooltip = GuildBidShield.STRINGS.SETTINGS_MAX_BID_TOOLTIP,
            isNumeric = true,
            reference = "GuildBidShield_MaxBidControl",
            getFunc = function() return tostring(GuildBidShield.savedVars.maxBid) end,
            setFunc = function(value) 
                local numValue = tonumber(value)
                if numValue and numValue >= 1 then
                    GuildBidShield.savedVars.maxBid = numValue
                    -- Ensure default bid doesn't exceed max bid
                    if GuildBidShield.savedVars.defaultBid > numValue then
                        GuildBidShield.savedVars.defaultBid = numValue
                        -- Update the default bid editbox to show the new value
                        zo_callLater(function()
                            local defaultControl = _G["GuildBidShield_DefaultBidControl"]
                            if defaultControl and defaultControl.editbox then
                                defaultControl.editbox:SetText(tostring(numValue))
                            end
                        end, 50)
                    end
                end
            end,
        },
        {
            type = "editbox",
            name = GuildBidShield.STRINGS.SETTINGS_DEFAULT_BID_NAME,
            tooltip = GuildBidShield.STRINGS.SETTINGS_DEFAULT_BID_TOOLTIP .. " (Cannot exceed Max Bid)",
            isNumeric = true,
            reference = "GuildBidShield_DefaultBidControl",
            getFunc = function() return tostring(GuildBidShield.savedVars.defaultBid) end,
            setFunc = function(value) 
                local numValue = tonumber(value)
                if numValue and numValue >= 1 then
                    local originalValue = numValue
                    -- Clamp default bid to not exceed max bid
                    if numValue > GuildBidShield.savedVars.maxBid then
                        numValue = GuildBidShield.savedVars.maxBid
                    end
                    GuildBidShield.savedVars.defaultBid = numValue
                    
                    -- If value was clamped, update the editbox directly
                    if originalValue ~= numValue then
                        zo_callLater(function()
                            local control = _G["GuildBidShield_DefaultBidControl"]
                            if control and control.editbox then
                                control.editbox:SetText(tostring(numValue))
                            end
                        end, 50)
                    end
                end
            end,
            warning = function()
                if GuildBidShield.savedVars and GuildBidShield.savedVars.defaultBid > GuildBidShield.savedVars.maxBid then
                    return "Default bid exceeds max bid limit!"
                end
                return nil
            end,
        },
        {
            type = "checkbox",
            name = GuildBidShield.STRINGS.SETTINGS_CONFIRM_ALL_NAME,
            tooltip = GuildBidShield.STRINGS.SETTINGS_CONFIRM_ALL_TOOLTIP,
            getFunc = function() return GuildBidShield.savedVars.confirmAll end,
            setFunc = function(value) GuildBidShield.savedVars.confirmAll = value end,
        },
        {
            type = "checkbox",
            name = GuildBidShield.STRINGS.SETTINGS_SHOW_BIDDING_UI_NAME,
            tooltip = GuildBidShield.STRINGS.SETTINGS_SHOW_BIDDING_UI_TOOLTIP,
            getFunc = function() return GuildBidShield.savedVars.showBiddingUI end,
            setFunc = function(value) 
                GuildBidShield.savedVars.showBiddingUI = value
                -- Update the quick bid panel visibility
                if value then
                    GuildBidShield.UpdateQuickBidPanel()
                else
                    GuildBidShield.HideQuickBidPanel()
                end
            end,
        },
        {
            type = "header",
            name = GuildBidShield.STRINGS.SETTINGS_TRADER_MANAGEMENT_HEADER,
        },
        {
            type = "description",
            text = GuildBidShield.STRINGS.SETTINGS_TRADER_MANAGEMENT_DESCRIPTION,
        },
        {
            type = "button",
            name = "+ " .. GuildBidShield.STRINGS.SETTINGS_ADD_TRADER,
            tooltip = "Click to add trader-specific bid settings",
            func = function() 
                GuildBidShield.ShowAddTraderDialog() 
            end,
            width = "half",
        },
        {
            type = "button",
            name = "Manage Existing Traders",
            tooltip = "View and manage existing trader settings",
            func = function() 
                GuildBidShield.ShowTraderListDialog() 
            end,
            width = "half",
        },
    }

    LAM:RegisterOptionControls("GuildBidShieldPanel", optionsTable)
end

-- Show dialog to list and manage existing traders
function GuildBidShield.ShowTraderListDialog()
    local traderList = {}
    local traderCount = 0
    
    for traderName, settings in pairs(GuildBidShield.savedVars.perTraderSettings or {}) do
        traderCount = traderCount + 1
        table.insert(traderList, string.format("%d. %s (Max: %s, Default: %s)", 
            traderCount, 
            traderName, 
            ZO_Currency_FormatPlatform(CURT_MONEY, settings.maxBid, ZO_CURRENCY_FORMAT_WHITE_AMOUNT_ICON),
            ZO_Currency_FormatPlatform(CURT_MONEY, settings.defaultBid, ZO_CURRENCY_FORMAT_WHITE_AMOUNT_ICON)
        ))
    end
    
    local dialogName = "GUILD_BID_SHIELD_TRADER_LIST"
    
    if not ESO_Dialogs[dialogName] then
        ESO_Dialogs[dialogName] = {
            canQueue = true,
            uniqueIdentifier = dialogName,
            title = {
                text = "Trader Settings List",
            },
            mainText = {
                text = function(dialog)
                    if #dialog.data.traderList == 0 then
                        return "No trader-specific settings found.\n\nUse the 'Add Trader Setting' button to create settings for specific traders."
                    else
                        return "Current trader settings:\n\n" .. table.concat(dialog.data.traderList, "\n") .. "\n\nSelect a trader number to edit or remove:"
                    end
                end,
            },
            editBox = {
                defaultText = "",
                maxInputCharacters = 3,
                textType = TEXT_TYPE_NUMERIC,
                matchingString = "",
                instructions = "Trader number (leave empty to close)",
                isEnabled = function(dialog)
                    return #dialog.data.traderList > 0
                end,
            },
            buttons = {
                {
                    text = "Edit Selected",
                    callback = function(dialog, reason)
                        local selection = tonumber(ZO_Dialogs_GetEditBoxText(dialog))
                        if selection and selection >= 1 and selection <= #dialog.data.traderNames then
                            local traderName = dialog.data.traderNames[selection]
                            GuildBidShield.ShowEditTraderDialog(traderName)
                        end
                    end,
                    visible = function(dialog)
                        return #dialog.data.traderList > 0
                    end,
                },
                {
                    text = "Close",
                    callback = function(dialog, reason)
                        -- Dialog will close automatically
                    end,
                },
            },
        }
    end
    
    -- Prepare trader names for selection
    local traderNames = {}
    for traderName, _ in pairs(GuildBidShield.savedVars.perTraderSettings or {}) do
        table.insert(traderNames, traderName)
    end
    
    ZO_Dialogs_ShowDialog(dialogName, { 
        traderList = traderList,
        traderNames = traderNames
    })
end

-- Show dialog to edit an existing trader
function GuildBidShield.ShowEditTraderDialog(traderName)
    local settings = GuildBidShield.savedVars.perTraderSettings[traderName]
    if not settings then return end
    
    local dialogName = "GUILD_BID_SHIELD_EDIT_TRADER"
    
    if not ESO_Dialogs[dialogName] then
        ESO_Dialogs[dialogName] = {
            canQueue = true,
            uniqueIdentifier = dialogName,
            title = {
                text = "Edit Trader Settings",
            },
            mainText = {
                text = function(dialog)
                    return string.format("Editing settings for: %s\n\nCurrent Max Bid: %s\nCurrent Default Bid: %s\n\nChoose an action:", 
                        dialog.data.traderName,
                        ZO_Currency_FormatPlatform(CURT_MONEY, dialog.data.settings.maxBid, ZO_CURRENCY_FORMAT_WHITE_AMOUNT_ICON),
                        ZO_Currency_FormatPlatform(CURT_MONEY, dialog.data.settings.defaultBid, ZO_CURRENCY_FORMAT_WHITE_AMOUNT_ICON)
                    )
                end,
            },
            buttons = {
                {
                    text = "Edit Amounts",
                    callback = function(dialog, reason)
                        GuildBidShield.ShowTraderBidDialog(dialog.data.traderName, true)
                    end,
                },
                {
                    text = "Remove Trader",
                    callback = function(dialog, reason)
                        GuildBidShield.savedVars.perTraderSettings[dialog.data.traderName] = nil
                        ZO_Alert(UI_ALERT_CATEGORY_ALERT, nil, string.format("Removed settings for %s", dialog.data.traderName))
                    end,
                },
                {
                    text = "Cancel",
                    callback = function(dialog, reason)
                        -- Dialog will close automatically
                    end,
                },
            },
        }
    end
    
    ZO_Dialogs_ShowDialog(dialogName, { 
        traderName = traderName,
        settings = settings
    })
end

-- Show dialog to add a new trader setting
function GuildBidShield.ShowAddTraderDialog()
    local dialogName = "GUILD_BID_SHIELD_ADD_TRADER"
    
    if not ESO_Dialogs[dialogName] then
        ESO_Dialogs[dialogName] = {
            canQueue = true,
            uniqueIdentifier = dialogName,
            title = {
                text = GuildBidShield.STRINGS.SETTINGS_ADD_TRADER,
            },
            mainText = {
                text = "Enter trader name and bid settings:",
            },
            editBox = {
                defaultText = "",
                maxInputCharacters = 50,
                textType = TEXT_TYPE_ALL,
                matchingString = "",
                instructions = GuildBidShield.STRINGS.SETTINGS_TRADER_NAME,
            },
            buttons = {
                {
                    text = GuildBidShield.STRINGS.BUTTON_OK,
                    callback = function(dialog, reason)
                        local traderName = ZO_Dialogs_GetEditBoxText(dialog)
                        if traderName and traderName:trim() ~= "" then
                            GuildBidShield.ShowTraderBidDialog(traderName:trim())
                        end
                    end,
                },
                {
                    text = GuildBidShield.STRINGS.BUTTON_CANCEL,
                    callback = function(dialog, reason)
                        -- Dialog will close automatically
                    end,
                },
            },
        }
    end
    
    ZO_Dialogs_ShowDialog(dialogName)
end

-- Show dialog to set bid amounts for a trader
function GuildBidShield.ShowTraderBidDialog(traderName, isEditing)
    local dialogName = "GUILD_BID_SHIELD_SET_TRADER_BIDS"
    
    if not ESO_Dialogs[dialogName] then
        ESO_Dialogs[dialogName] = {
            canQueue = true,
            uniqueIdentifier = dialogName,
            title = {
                text = function(dialog)
                    return dialog.data.isEditing and "Edit Max Bid" or "Set Bid Amounts"
                end,
            },
            mainText = {
                text = function(dialog)
                    return string.format("Setting bids for: %s\n\nMax Bid Amount:", dialog.data.traderName)
                end,
            },
            editBox = {
                defaultText = function(dialog)
                    if dialog.data.isEditing and GuildBidShield.savedVars.perTraderSettings[dialog.data.traderName] then
                        return tostring(GuildBidShield.savedVars.perTraderSettings[dialog.data.traderName].maxBid)
                    else
                        return tostring(GuildBidShield.savedVars.maxBid)
                    end
                end,
                maxInputCharacters = 10,
                textType = TEXT_TYPE_NUMERIC,
                matchingString = "",
                instructions = GuildBidShield.STRINGS.SETTINGS_TRADER_MAX_BID,
            },
            buttons = {
                {
                    text = "Next",
                    callback = function(dialog, reason)
                        local maxBid = tonumber(ZO_Dialogs_GetEditBoxText(dialog))
                        if maxBid and maxBid >= 1 then
                            dialog.data.maxBid = maxBid
                            GuildBidShield.ShowTraderDefaultBidDialog(dialog.data)
                        end
                    end,
                },
                {
                    text = GuildBidShield.STRINGS.BUTTON_CANCEL,
                    callback = function(dialog, reason)
                        -- Dialog will close automatically
                    end,
                },
            },
        }
    end
    
    ZO_Dialogs_ShowDialog(dialogName, { 
        traderName = traderName,
        isEditing = isEditing or false
    })
end

-- Show dialog to set default bid for a trader
function GuildBidShield.ShowTraderDefaultBidDialog(data)
    local dialogName = "GUILD_BID_SHIELD_SET_TRADER_DEFAULT"
    
    if not ESO_Dialogs[dialogName] then
        ESO_Dialogs[dialogName] = {
            canQueue = true,
            uniqueIdentifier = dialogName,
            title = {
                text = "Set Default Bid",
            },
            mainText = {
                text = function(dialog)
                    return string.format("Setting default bid for: %s\n\nDefault Bid Amount:", dialog.data.traderName)
                end,
            },
            editBox = {
                defaultText = function(dialog)
                    if dialog.data.isEditing and GuildBidShield.savedVars.perTraderSettings[dialog.data.traderName] then
                        return tostring(GuildBidShield.savedVars.perTraderSettings[dialog.data.traderName].defaultBid)
                    else
                        return tostring(math.min(GuildBidShield.savedVars.defaultBid, dialog.data.maxBid))
                    end
                end,
                maxInputCharacters = 10,
                textType = TEXT_TYPE_NUMERIC,
                matchingString = "",
                instructions = GuildBidShield.STRINGS.SETTINGS_TRADER_DEFAULT_BID,
            },
            buttons = {
                {
                    text = GuildBidShield.STRINGS.BUTTON_OK,
                    callback = function(dialog, reason)
                        local defaultBid = tonumber(ZO_Dialogs_GetEditBoxText(dialog))
                        if defaultBid and defaultBid >= 1 then
                            local clampedDefault = math.min(defaultBid, dialog.data.maxBid)
                            
                            -- Initialize perTraderSettings if needed
                            GuildBidShield.savedVars.perTraderSettings = GuildBidShield.savedVars.perTraderSettings or {}
                            
                            -- Add the trader setting
                            GuildBidShield.savedVars.perTraderSettings[dialog.data.traderName] = {
                                maxBid = dialog.data.maxBid,
                                defaultBid = clampedDefault
                            }
                            
                            -- Show appropriate success message
                            local message = dialog.data.isEditing and 
                                string.format("Updated settings for %s", dialog.data.traderName) or
                                string.format("Added settings for %s", dialog.data.traderName)
                            ZO_Alert(UI_ALERT_CATEGORY_ALERT, nil, message)
                        end
                    end,
                },
                {
                    text = GuildBidShield.STRINGS.BUTTON_CANCEL,
                    callback = function(dialog, reason)
                        -- Dialog will close automatically
                    end,
                },
            },
        }
    end
    
    ZO_Dialogs_ShowDialog(dialogName, data)
end
