-- Main addon logic for GuildBidShield
GuildBidShield = GuildBidShield or {}

-- Utility function for trimming strings
function string:trim()
    return self:match("^%s*(.-)%s*$")
end

local function OnAddonLoaded(event, addonName)
    if addonName ~= GuildBidShield.ADDON_NAME then 
        return 
    end
    
    EVENT_MANAGER:UnregisterForEvent(GuildBidShield.ADDON_NAME, EVENT_ADD_ON_LOADED)

    -- Initialize saved variables
    GuildBidShield.savedVars = ZO_SavedVars:NewAccountWide("GuildBidShieldSavedVars", 1, nil, GuildBidShield.DEFAULTS)

    -- Validate settings on load - ensure default bid doesn't exceed max bid
    if GuildBidShield.savedVars.defaultBid > GuildBidShield.savedVars.maxBid then
        GuildBidShield.savedVars.defaultBid = GuildBidShield.savedVars.maxBid
    end

    -- Hook the bid function
    GuildBidShield.HookBidFunction()
    
    -- Hook the bidding UI
    GuildBidShield.HookBiddingUI()
    
    -- Register dialogs
    GuildBidShield.RegisterDialogs()
    
    -- Create settings menu
    zo_callLater(function()
        if LibAddonMenu2 then
            GuildBidShield.CreateSettingsMenu()
        end
    end, 1000)
end

function GuildBidShield.HookBidFunction()
    if not GUILD_KIOSK_BID_MANAGER or not GUILD_KIOSK_BID_MANAGER.PlaceBid then
        return
    end
    
    local originalPlaceBid = GUILD_KIOSK_BID_MANAGER.PlaceBid

    GUILD_KIOSK_BID_MANAGER.PlaceBid = function(self, guildId, kioskIndex, bidAmount)
        if not GuildBidShield.savedVars then
            originalPlaceBid(self, guildId, kioskIndex, bidAmount)
            return
        end
        
        -- Get trader-specific settings or fall back to defaults
        local traderName, traderKey = GuildBidShield.GetCurrentTraderInfo()
        local maxBid, defaultBid = GuildBidShield.GetTraderSettings(traderKey)
        
        if bidAmount > maxBid then
            ZO_Dialogs_ShowDialog(GuildBidShield.DIALOG_IDS.BID_TOO_HIGH, { 
                bid = bidAmount,
                maxBid = maxBid,
                traderName = traderName
            })
            return
        end

        if GuildBidShield.savedVars.confirmAll then
            ZO_Dialogs_ShowDialog(GuildBidShield.DIALOG_IDS.CONFIRM_BID, {
                bid = bidAmount,
                traderName = traderName,
                callback = function()
                    originalPlaceBid(self, guildId, kioskIndex, bidAmount)
                end
            })
        else
            originalPlaceBid(self, guildId, kioskIndex, bidAmount)
        end
    end
end

function GuildBidShield.RegisterDialogs()
    -- Register dialog for overbid
    ZO_Dialogs_RegisterCustomDialog(GuildBidShield.DIALOG_IDS.BID_TOO_HIGH, {
        title = { text = GuildBidShield.STRINGS.BID_TOO_HIGH_TITLE },
        mainText = { 
            text = function(dialog)
                local traderText = dialog.data.traderName and ("for " .. dialog.data.traderName .. " ") or ""
                return zo_strformat(GuildBidShield.STRINGS.BID_TOO_HIGH_MESSAGE .. " " .. traderText, 
                    ZO_Currency_FormatPlatform(CURT_MONEY, dialog.data.bid, ZO_CURRENCY_FORMAT_WHITE_AMOUNT_ICON),
                    ZO_Currency_FormatPlatform(CURT_MONEY, dialog.data.maxBid, ZO_CURRENCY_FORMAT_WHITE_AMOUNT_ICON))
            end
        },
        buttons = {
            { text = GuildBidShield.STRINGS.BUTTON_OK, callback = function() end }
        }
    })

    -- Register confirmation dialog
    ZO_Dialogs_RegisterCustomDialog(GuildBidShield.DIALOG_IDS.CONFIRM_BID, {
        title = { text = GuildBidShield.STRINGS.CONFIRM_BID_TITLE },
        mainText = { 
            text = function(dialog)
                local traderText = dialog.data.traderName and (" for " .. dialog.data.traderName) or ""
                return zo_strformat(GuildBidShield.STRINGS.CONFIRM_BID_MESSAGE .. traderText,
                    ZO_Currency_FormatPlatform(CURT_MONEY, dialog.data.bid, ZO_CURRENCY_FORMAT_WHITE_AMOUNT_ICON))
            end
        },
        buttons = {
            {
                text = GuildBidShield.STRINGS.BUTTON_YES,
                callback = function(dialog) dialog.data.callback() end
            },
            {
                text = GuildBidShield.STRINGS.BUTTON_CANCEL
            }
        }
    })
    
    -- Register trader settings dialog
    ZO_Dialogs_RegisterCustomDialog("GUILD_BID_SHIELD_TRADER_SETTINGS", {
        title = { text = "Trader Settings" },
        mainText = { 
            text = function(dialog)
                return "Set custom limits for " .. (dialog.data.traderName or "this trader")
            end
        },
        editBox1 = {
            textType = TEXT_TYPE_NUMERIC,
            maxInputCharacters = 10,
            defaultText = function(dialog) return tostring(dialog.data.currentMaxBid) end,
        },
        editBox2 = {
            textType = TEXT_TYPE_NUMERIC,
            maxInputCharacters = 10,
            defaultText = function(dialog) return tostring(dialog.data.currentDefaultBid) end,
        },
        buttons = {
            {
                text = "Set",
                callback = function(dialog)
                    local maxBid = tonumber(ZO_Dialogs_GetEditBoxText(dialog, 1))
                    local defaultBid = tonumber(ZO_Dialogs_GetEditBoxText(dialog, 2))
                    
                    if maxBid and defaultBid and maxBid >= 1 and defaultBid >= 1 then
                        if defaultBid > maxBid then
                            defaultBid = maxBid
                        end
                        GuildBidShield.SetTraderSettings(dialog.data.traderKey, maxBid, defaultBid)
                        GuildBidShield.UpdateQuickBidPanel()
                    end
                end
            },
            {
                text = "Cancel"
            }
        }
    })
end

-- Ensure constants are loaded before registering events
if GuildBidShield.ADDON_NAME then
    EVENT_MANAGER:RegisterForEvent(GuildBidShield.ADDON_NAME, EVENT_ADD_ON_LOADED, OnAddonLoaded)
end