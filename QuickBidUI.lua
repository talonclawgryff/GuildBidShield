-- Quick Bidding UI for GuildBidShield
GuildBidShield = GuildBidShield or {}

local quickBidPanel = nil
local currentTraderKey = nil

-- Get trader-specific settings or fallback to defaults
function GuildBidShield.GetTraderSettings(traderKey)
    if not traderKey then
        return GuildBidShield.savedVars.maxBid, GuildBidShield.savedVars.defaultBid
    end
    
    local traderSettings = GuildBidShield.savedVars.perTraderSettings[traderKey]
    if traderSettings then
        return traderSettings.maxBid or GuildBidShield.savedVars.maxBid,
               traderSettings.defaultBid or GuildBidShield.savedVars.defaultBid
    end
    
    return GuildBidShield.savedVars.maxBid, GuildBidShield.savedVars.defaultBid
end

-- Set trader-specific settings
function GuildBidShield.SetTraderSettings(traderKey, maxBid, defaultBid)
    if not traderKey then return end
    
    if not GuildBidShield.savedVars.perTraderSettings then
        GuildBidShield.savedVars.perTraderSettings = {}
    end
    
    GuildBidShield.savedVars.perTraderSettings[traderKey] = {
        maxBid = maxBid,
        defaultBid = defaultBid
    }
end

-- Clear trader-specific settings
function GuildBidShield.ClearTraderSettings(traderKey)
    if not traderKey or not GuildBidShield.savedVars.perTraderSettings then return end
    GuildBidShield.savedVars.perTraderSettings[traderKey] = nil
end

-- Get trader name and create unique key from current bidding context
function GuildBidShield.GetCurrentTraderInfo()
    if not GUILD_KIOSK_BID_SCENE or not GUILD_KIOSK_BID_SCENE:IsShowing() then
        return nil, nil
    end
    
    -- Get the current trader name from the bidding UI
    local traderName = GetString(SI_GUILD_KIOSK_PURCHASE_TITLE)
    if GUILD_KIOSK_BID_MANAGER and GUILD_KIOSK_BID_MANAGER.m_kioskName then
        traderName = GUILD_KIOSK_BID_MANAGER.m_kioskName
    end
    
    -- Create a unique key combining zone and trader name
    local zoneName = GetUnitZone("player")
    local traderKey = string.format("%s_%s", zoneName, traderName or "Unknown")
    
    return traderName, traderKey
end

-- Create the quick bid UI panel
function GuildBidShield.CreateQuickBidPanel()
    local panel = CreateControlFromVirtual("GuildBidShieldQuickPanel", GuiRoot, "ZO_ThinListEntry")
    panel:SetDimensions(300, 200)
    panel:SetAnchor(TOPRIGHT, GuiRoot, TOPRIGHT, -10, 100)
    panel:SetMovable(true)
    panel:SetMouseEnabled(true)
    panel:SetClampedToScreen(true)
    
    -- Background
    local bg = CreateControl(nil, panel, CT_BACKDROP)
    bg:SetAnchorFill()
    bg:SetCenterColor(0, 0, 0, 0.8)
    bg:SetEdgeColor(0.5, 0.5, 0.5, 1)
    bg:SetEdgeTexture("", 1, 1, 0, 0)
    
    -- Title
    local title = CreateControl(nil, panel, CT_LABEL)
    title:SetAnchor(TOP, panel, TOP, 0, 10)
    title:SetFont("ZoFontWinH4")
    title:SetColor(1, 1, 1, 1)
    title:SetText(GuildBidShield.STRINGS.QUICK_BID_TITLE)
    
    -- Trader name label
    local traderLabel = CreateControl(nil, panel, CT_LABEL)
    traderLabel:SetAnchor(TOPLEFT, panel, TOPLEFT, 10, 40)
    traderLabel:SetFont("ZoFontWinH5")
    traderLabel:SetColor(1, 1, 0.8, 1)
    traderLabel:SetText(GuildBidShield.STRINGS.QUICK_BID_TRADER)
    panel.traderLabel = traderLabel
    
    local traderName = CreateControl(nil, panel, CT_LABEL)
    traderName:SetAnchor(LEFT, traderLabel, RIGHT, 5, 0)
    traderName:SetFont("ZoFontWinH5")
    traderName:SetColor(1, 1, 1, 1)
    panel.traderName = traderName
    
    -- Max bid display
    local maxBidLabel = CreateControl(nil, panel, CT_LABEL)
    maxBidLabel:SetAnchor(TOPLEFT, traderLabel, BOTTOMLEFT, 0, 15)
    maxBidLabel:SetFont("ZoFontGame")
    maxBidLabel:SetColor(1, 0.8, 0.8, 1)
    maxBidLabel:SetText(GuildBidShield.STRINGS.QUICK_BID_MAX)
    
    local maxBidValue = CreateControl(nil, panel, CT_LABEL)
    maxBidValue:SetAnchor(LEFT, maxBidLabel, RIGHT, 5, 0)
    maxBidValue:SetFont("ZoFontGame")
    maxBidValue:SetColor(1, 1, 1, 1)
    panel.maxBidValue = maxBidValue
    
    -- Default bid display
    local defaultBidLabel = CreateControl(nil, panel, CT_LABEL)
    defaultBidLabel:SetAnchor(TOPLEFT, maxBidLabel, BOTTOMLEFT, 0, 10)
    defaultBidLabel:SetFont("ZoFontGame")
    defaultBidLabel:SetColor(0.8, 1, 0.8, 1)
    defaultBidLabel:SetText(GuildBidShield.STRINGS.QUICK_BID_DEFAULT)
    
    local defaultBidValue = CreateControl(nil, panel, CT_LABEL)
    defaultBidValue:SetAnchor(LEFT, defaultBidLabel, RIGHT, 5, 0)
    defaultBidValue:SetFont("ZoFontGame")
    defaultBidValue:SetColor(1, 1, 1, 1)
    panel.defaultBidValue = defaultBidValue
    
    -- Use Default button
    local useDefaultBtn = CreateControlFromVirtual(nil, panel, "ZO_DefaultButton")
    useDefaultBtn:SetDimensions(120, 25)
    useDefaultBtn:SetAnchor(TOPLEFT, defaultBidLabel, BOTTOMLEFT, 0, 15)
    useDefaultBtn:SetText(GuildBidShield.STRINGS.QUICK_BID_USE_DEFAULT)
    useDefaultBtn:SetHandler("OnClicked", function()
        GuildBidShield.UseDefaultBidForCurrentTrader()
    end)
    panel.useDefaultBtn = useDefaultBtn
    
    -- Set for trader button
    local setTraderBtn = CreateControlFromVirtual(nil, panel, "ZO_DefaultButton")
    setTraderBtn:SetDimensions(120, 25)
    setTraderBtn:SetAnchor(LEFT, useDefaultBtn, RIGHT, 10, 0)
    setTraderBtn:SetText(GuildBidShield.STRINGS.QUICK_BID_SET_FOR_TRADER)
    setTraderBtn:SetHandler("OnClicked", function()
        GuildBidShield.ShowTraderSettingsDialog()
    end)
    panel.setTraderBtn = setTraderBtn
    
    -- Clear trader button
    local clearTraderBtn = CreateControlFromVirtual(nil, panel, "ZO_DefaultButton")
    clearTraderBtn:SetDimensions(120, 25)
    clearTraderBtn:SetAnchor(TOP, useDefaultBtn, BOTTOM, 0, 5)
    clearTraderBtn:SetText(GuildBidShield.STRINGS.QUICK_BID_CLEAR_TRADER)
    clearTraderBtn:SetHandler("OnClicked", function()
        GuildBidShield.ClearCurrentTraderSettings()
    end)
    panel.clearTraderBtn = clearTraderBtn
    
    -- Close button
    local closeBtn = CreateControlFromVirtual(nil, panel, "ZO_CloseButton")
    closeBtn:SetAnchor(TOPRIGHT, panel, TOPRIGHT, -5, 5)
    closeBtn:SetHandler("OnClicked", function()
        panel:SetHidden(true)
    end)
    
    panel:SetHidden(true)
    return panel
end

-- Update the quick bid panel with current trader info
function GuildBidShield.UpdateQuickBidPanel()
    if not quickBidPanel then
        quickBidPanel = GuildBidShield.CreateQuickBidPanel()
    end
    
    local traderName, traderKey = GuildBidShield.GetCurrentTraderInfo()
    if not traderName or not traderKey then
        quickBidPanel:SetHidden(true)
        return
    end
    
    currentTraderKey = traderKey
    local maxBid, defaultBid = GuildBidShield.GetTraderSettings(traderKey)
    
    quickBidPanel.traderName:SetText(traderName)
    quickBidPanel.maxBidValue:SetText(ZO_Currency_FormatPlatform(CURT_MONEY, maxBid, ZO_CURRENCY_FORMAT_WHITE_AMOUNT_ICON))
    quickBidPanel.defaultBidValue:SetText(ZO_Currency_FormatPlatform(CURT_MONEY, defaultBid, ZO_CURRENCY_FORMAT_WHITE_AMOUNT_ICON))
    
    -- Show/hide clear button based on whether trader has specific settings
    local hasTraderSettings = GuildBidShield.savedVars.perTraderSettings[traderKey] ~= nil
    quickBidPanel.clearTraderBtn:SetHidden(not hasTraderSettings)
    
    if GuildBidShield.savedVars.showBiddingUI then
        quickBidPanel:SetHidden(false)
    end
end

-- Hide the quick bid panel
function GuildBidShield.HideQuickBidPanel()
    if quickBidPanel then
        quickBidPanel:SetHidden(true)
    end
    currentTraderKey = nil
end

-- Use default bid for current trader
function GuildBidShield.UseDefaultBidForCurrentTrader()
    if not currentTraderKey then return end
    
    local _, defaultBid = GuildBidShield.GetTraderSettings(currentTraderKey)
    
    -- Set the bid amount in the game's bid field
    if GUILD_KIOSK_BID_MANAGER and GUILD_KIOSK_BID_MANAGER.m_bidAmountEdit then
        GUILD_KIOSK_BID_MANAGER.m_bidAmountEdit:SetText(tostring(defaultBid))
    end
end

-- Show dialog to set trader-specific settings
function GuildBidShield.ShowTraderSettingsDialog()
    if not currentTraderKey then return end
    
    local traderName, _ = GuildBidShield.GetCurrentTraderInfo()
    local currentMaxBid, currentDefaultBid = GuildBidShield.GetTraderSettings(currentTraderKey)
    
    -- This would need a custom dialog - for now, we'll use a simple approach
    -- You could expand this to use ZO_Dialogs_RegisterCustomDialog for a proper UI
    ZO_Dialogs_ShowDialog("GUILD_BID_SHIELD_TRADER_SETTINGS", {
        traderKey = currentTraderKey,
        traderName = traderName,
        currentMaxBid = currentMaxBid,
        currentDefaultBid = currentDefaultBid
    })
end

-- Clear current trader settings
function GuildBidShield.ClearCurrentTraderSettings()
    if not currentTraderKey then return end
    
    GuildBidShield.ClearTraderSettings(currentTraderKey)
    GuildBidShield.UpdateQuickBidPanel()
end

-- Hook into the guild kiosk bidding scene
function GuildBidShield.HookBiddingUI()
    if GUILD_KIOSK_BID_SCENE then
        GUILD_KIOSK_BID_SCENE:RegisterCallback("StateChange", function(oldState, newState)
            if newState == SCENE_SHOWING then
                zo_callLater(function()
                    GuildBidShield.UpdateQuickBidPanel()
                end, 100)
            elseif newState == SCENE_HIDDEN then
                GuildBidShield.HideQuickBidPanel()
            end
        end)
    end
end
