-- Buttons for SimpleUI: OPDS Plus, Calibre wireless and WireGuard.

local PluginLoader = require("pluginloader")
local UIManager    = require("ui/uimanager")
local logger       = require("logger")

local function plugin(name)
    return PluginLoader:getPluginInstance(name)
end

local function calibreConnected()
    local wireless = package.loaded["wireless"]
    return wireless ~= nil and wireless.calibre_socket ~= nil
end

local function wireguardUp()
    local wg = plugin("wireguard")
    return wg ~= nil and wg:isUp()
end

local function registerActions()
    local QA = require("features/sui_quickactions")

    local function add(id, label, icon, name, kind, run, is_active)
        QA.register{
            id = id, label = label, icon = icon, kind = kind, is_active = is_active,
            execute = function(ctx)
                local instance = plugin(name)
                if not instance then
                    ctx.show_unavailable(label .. " is not available.")
                    return
                end
                run(instance)
                if is_active then
                    QA.refreshStates()
                    -- Connecting can take longer than SimpleUI waits.
                    UIManager:scheduleIn(6, QA.refreshStates)
                end
            end,
        }
    end

    add("my_opds", "OPDS", "nerd:E861", "opds_plus", "dialog", function(opds)
        opds:onShowOPDSPlusCatalog()
    end)
    add("my_calibre", "Calibre", "nerd:EA31", "calibre", "toggle", function(calibre)
        if calibreConnected() then
            calibre:onCloseWirelessConnection()
        else
            calibre:onStartWirelessConnection()
        end
    end, calibreConnected)
    add("my_wireguard", "WireGuard", "nerd:EB82", "wireguard", "toggle", function(wg)
        wg:onWireguardToggle()
    end, wireguardUp)
end

-- SimpleUI drops unknown buttons from its bar while it starts, so register them before that.
local orig_create = PluginLoader.createPluginInstance
PluginLoader.createPluginInstance = function(self, plug, attr)
    if plug.name == "simpleui" then
        local ok, err = pcall(registerActions)
        if not ok then logger.warn("simpleui-buttons:", err) end
    end
    return orig_create(self, plug, attr)
end
