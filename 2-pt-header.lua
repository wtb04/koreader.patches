-- Toolbar buttons for Project: Title: history, Calibre wireless, Wi-Fi, WireGuard and OPDS.
--
-- Source: https://github.com/joshuacant/KOReader.patches/blob/main/2-toolbar-replace-button.lua
-- License: AGPL-3.0-or-later (derived work)
-- Additional source: https://github.com/joshuacant/KOReader.patches/blob/main/2-toolbar-add-buttons.lua

-- Your own OPDS catalog
local OPDS_CATALOG_URL   = "http://books.home.w-tb.nl:8081/opds"
local OPDS_CATALOG_TITLE = "Calibre OPDS"

local userpatch = require("userpatch")

local function patchCoverBrowser(plugin)
    local has_pt, TitleBar  = pcall(require, "titlebar")
    if not has_pt or TitleBar._jd_patched_buttons then return end
    TitleBar._jd_patched_buttons = true

    local Dispatcher      = require("dispatcher")
    local PluginLoader    = require("pluginloader")
    local UIManager       = require("ui/uimanager")
    local IconButton      = require("ui/widget/iconbutton")
    local LeftContainer   = require("ui/widget/container/leftcontainer")
    local HorizontalGroup = require("ui/widget/horizontalgroup")
    local HorizontalSpan  = require("ui/widget/horizontalspan")

    local function updateSlotIcon(titlebar, slot, icon)
        local button = titlebar and titlebar[slot .. "_button"]
        if button then
            button:setIcon(icon)
            UIManager:setDirty(titlebar.show_parent, "ui")
        end
    end

    local function scheduleIconRefresh(titlebar, slot, iconFn)
        local function refresh() updateSlotIcon(titlebar, slot, iconFn()) end
        UIManager:scheduleIn(1, refresh)
        UIManager:scheduleIn(3, refresh)
        UIManager:scheduleIn(6, refresh)
    end

    local function getWifiOn()
        local NetworkMgr = package.loaded["ui/network/manager"]
        return NetworkMgr and NetworkMgr:isWifiOn() or false
    end

    local function wifiIcon()
        return getWifiOn() and "wifi.open.100" or "wifi.open.0"
    end

    local function getWireGuardConnected()
        local wg = PluginLoader:getPluginInstance("wireguard")
        return wg and wg:isUp() or false
    end

    local function hasWireGuardPlugin()
        return PluginLoader:getPluginInstance("wireguard") ~= nil
    end

    local function wireguardIcon()
        return getWireGuardConnected() and "wifi.secure.100" or "wifi.secure.0"
    end

    local function getCalibreConnected()
        local CW = package.loaded["wireless"]
        return CW and CW.calibre_socket ~= nil
    end

    local function calibreIcon()
        return getCalibreConnected() and "star.full" or "star.empty"
    end

    local function openOPDSCatalog()
        local FileManager = require("apps/filemanager/filemanager")
        local fm = FileManager.instance
        local opds = fm and fm.opds
        if not opds then return end

        opds:onShowOPDSCatalog()

        local browser = opds.opds_browser
        if browser then
            browser:onMenuSelect({
                text = OPDS_CATALOG_TITLE,
                url  = OPDS_CATALOG_URL,
            })
        end
    end

    local function openHistory()
        local FileManager = require("apps/filemanager/filemanager")
        local fm = FileManager.instance
        if fm and fm.history then fm.history:onShowHist() end
    end

    local orig_TitleBar_init = TitleBar.init
    TitleBar.init = function(self)
        -- Smaller icons and gaps, so the logo in the center has more room.
        self.icon_size              = math.floor(self.icon_size * 0.95)
        self.icon_margin_lr         = math.floor(self.icon_margin_lr * 0.65)
        self.icon_padding_top       = self.icon_padding_top    + math.floor(self.icon_size * 0.12)
        self.icon_padding_bottom    = self.icon_padding_bottom + math.floor(self.icon_size * 0.12)
        self.center_icon_size_ratio = 1.5

        -- Slots 1 to 3 have to be set before the original init reads them.
        self["left2_icon"] = "history"
        self["left2_icon_tap_callback"] = openHistory
        self["left2_icon_hold_callback"] = nil

        self["left3_icon"] = calibreIcon()
        self["left3_icon_tap_callback"] = function()
            if getCalibreConnected() then
                Dispatcher:execute({ "calibre_close_connection" })
            else
                Dispatcher:execute({ "calibre_start_connection" })
            end
            scheduleIconRefresh(self, "left3", calibreIcon)
        end
        self["left3_icon_hold_callback"] = function()
            Dispatcher:execute({ "calibre_close_connection" })
            scheduleIconRefresh(self, "left3", calibreIcon)
        end

        self["right3_icon"] = "book.opened"
        self["right3_icon_tap_callback"] = function()
            openOPDSCatalog()
        end
        self["right3_icon_hold_callback"] = function()
            Dispatcher:execute({ "opds_show_catalog" })
        end

        orig_TitleBar_init(self)

        -- Slot 4 needs the sizes that the original init has set.
        local icon_total_width = self.icon_size + self.icon_margin_lr
        local padding4 = self.titlebar_margin_lr + (icon_total_width * 3)

        local function buildSlot(side, slot, icon, tap_cb, hold_cb)
            local button = IconButton:new{
                icon = icon,
                width = self.icon_size,
                height = self.icon_size,
                padding = 0,
                padding_bottom = self.icon_padding_bottom,
                padding_top = self.icon_padding_top,
                callback = tap_cb,
                hold_callback = hold_cb,
                show_parent = self.show_parent,
            }
            local btn_w = button:getSize().w
            local pre_padding, post_padding
            if side == "left" then
                pre_padding = padding4
                post_padding = self.width - padding4 - btn_w
            else
                pre_padding = self.width - padding4 - btn_w
                post_padding = padding4
            end
            local container = LeftContainer:new{
                dimen = self.dimen,
                HorizontalGroup:new{
                    HorizontalSpan:new{ width = pre_padding },
                    button,
                    HorizontalSpan:new{ width = post_padding },
                },
            }
            self[slot .. "_button"] = button
            self[slot .. "_button_container"] = container
            table.insert(self, container)
        end

        buildSlot("left", "left4", wifiIcon(),
            function()
                Dispatcher:execute({ "toggle_wifi" })
                scheduleIconRefresh(self, "left4", wifiIcon)
            end,
            function()
                Dispatcher:execute({ "show_network_info" })
            end)

        buildSlot("right", "right4", wireguardIcon(),
            function()
                if hasWireGuardPlugin() then
                    Dispatcher:execute({ "wireguard_toggle" })
                    scheduleIconRefresh(self, "right4", wireguardIcon)
                end
            end,
            function()
                if hasWireGuardPlugin() then
                    Dispatcher:execute({ "wireguard_status" })
                    scheduleIconRefresh(self, "right4", wireguardIcon)
                end
            end)
    end
end

userpatch.registerPatchPluginFunc("projecttitle", patchCoverBrowser)
