-- With "Action when Wi-Fi is off" on "turn on", Readest blocks on Wi-Fi when a
-- book is closed offline. 2-nonblocking-wifi.lua needs the UI loop to connect,
-- so that wait always times out. Skip it, and send the changes on reconnect.

local NetworkMgr = require("ui/network/manager")
local UIManager = require("ui/uimanager")
local userpatch = require("userpatch")

userpatch.registerPatchPluginFunc("readest", function(plugin)
    if plugin._offline_patched then return end
    plugin._offline_patched = true

    local onCloseDocument = plugin.onCloseDocument
    function plugin:onCloseDocument(...)
        if NetworkMgr:isConnected() then
            return onCloseDocument(self, ...)
        end
    end

    local onNetworkConnected = plugin.onNetworkConnected
    function plugin:onNetworkConnected(...)
        onNetworkConnected(self, ...)
        if not (self.settings.auto_sync and self.settings.access_token and self.ui.document) then
            return
        end
        -- Push before pulling: a pull moves the time after which notes are sent.
        UIManager:nextTick(function()
            if not self.ui.document then return end
            self:pushBookConfig(false)
            self:pushBookNotes(false)
            self:scheduleBackgroundPull(5)
        end)
    end
end)
