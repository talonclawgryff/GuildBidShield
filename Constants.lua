-- Constants and configuration for GuildBidShield

GuildBidShield = GuildBidShield or {}

-- Addon Information
GuildBidShield.ADDON_NAME = "GuildBidShield"
GuildBidShield.VERSION = "0.1"
GuildBidShield.AUTHOR = "ysims"

-- Default Settings
GuildBidShield.DEFAULTS = {
    maxBid = 1000000,       -- 1 million gold default cap
    defaultBid = 10000,     -- 10k gold default bid
    confirmAll = true,      -- Always show confirmation dialogs
    perTraderSettings = {}, -- Per-trader specific settings
    showBiddingUI = true,   -- Show the quick bidding UI
}

-- UI Text
GuildBidShield.STRINGS = {
    ADDON_NAME = "GuildBidShield",
    
    -- Dialog titles and messages
    BID_TOO_HIGH_TITLE = "Bid Too High!",
    BID_TOO_HIGH_MESSAGE = "Your bid of %s exceeds the cap of %s.",
    
    CONFIRM_BID_TITLE = "Confirm Bid",
    CONFIRM_BID_MESSAGE = "Do you want to bid %s?",
    
    -- Settings panel
    SETTINGS_MAX_BID_NAME = "Max Bid Amount",
    SETTINGS_MAX_BID_TOOLTIP = "Bids above this amount will be blocked. Enter numbers only.",
    
    SETTINGS_DEFAULT_BID_NAME = "Default Bid Amount", 
    SETTINGS_DEFAULT_BID_TOOLTIP = "This amount could be used to prefill the bid field. Enter numbers only.",
    
    SETTINGS_CONFIRM_ALL_NAME = "Always Confirm Bids",
    SETTINGS_CONFIRM_ALL_TOOLTIP = "Show a confirmation dialog for all bids.",
    
    SETTINGS_SHOW_BIDDING_UI_NAME = "Show Quick Bidding UI",
    SETTINGS_SHOW_BIDDING_UI_TOOLTIP = "Show a convenient UI panel when bidding on traders.",
    
    -- Trader management
    SETTINGS_TRADER_MANAGEMENT_HEADER = "Trader-Specific Settings",
    SETTINGS_TRADER_MANAGEMENT_DESCRIPTION = "Configure specific bid limits for individual traders. These settings will override the default bid amounts when bidding on the specified traders.",
    SETTINGS_ADD_TRADER = "Add Trader Setting",
    SETTINGS_TRADER_NAME = "Trader Name",
    SETTINGS_TRADER_MAX_BID = "Max Bid",
    SETTINGS_TRADER_DEFAULT_BID = "Default Bid",
    SETTINGS_REMOVE_TRADER = "Remove",
    SETTINGS_NO_TRADERS = "No trader-specific settings configured. Use the button below to add settings for specific traders.",
    
    -- Quick bidding UI
    QUICK_BID_TITLE = "Quick Bid Settings",
    QUICK_BID_TRADER = "Trader:",
    QUICK_BID_MAX = "Max Bid:",
    QUICK_BID_DEFAULT = "Default:",
    QUICK_BID_USE_DEFAULT = "Use Default",
    QUICK_BID_SET_FOR_TRADER = "Set for this trader",
    QUICK_BID_CLEAR_TRADER = "Clear trader setting",
    
    -- Button text
    BUTTON_OK = "OK",
    BUTTON_YES = "Yes",
    BUTTON_CANCEL = "Cancel",
}

-- Dialog IDs
GuildBidShield.DIALOG_IDS = {
    BID_TOO_HIGH = "GUILD_BID_TOO_HIGH",
    CONFIRM_BID = "CONFIRM_GUILD_BID",
}
