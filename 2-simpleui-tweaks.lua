-- Small changes to SimpleUI:
-- the summary of the current book fills the height of its cover,
-- a long press on the home screen acts while you hold,
-- "Refresh cached book information" goes last in the long-press menu, so Delete fits on the first page,
-- the buttons of Readest leave that menu,
-- and there is no "Opening file" message.

local Event        = require("ui/event")
local InfoMessage  = require("ui/widget/infomessage")
local PluginLoader = require("pluginloader")
local ReaderUI     = require("apps/reader/readerui")
local logger       = require("logger")
local userpatch    = require("userpatch")
local util         = require("util")

-- The home screen acts on a long press when the finger lifts. Act right away, like the library.
local function holdWithoutRelease()
    local ScreenEngine = require("engines/sui_screen_engine")
    local ScreenWidget
    for _, func in pairs(ScreenEngine) do
        ScreenWidget = ScreenWidget or type(func) == "function" and userpatch.getUpValue(func, "ScreenWidget")
    end
    if not ScreenWidget or ScreenWidget.my_patch then return end
    ScreenWidget.my_patch = true

    local orig_handle = ScreenWidget.handleEvent
    ScreenWidget.handleEvent = function(self, event)
        local ges = event.handler == "onGesture" and event.args[1]
        if not ges then return orig_handle(self, event) end
        if ges.ges == "hold_release" and self.my_hold_done then
            self.my_hold_done = nil
            return true
        end
        local handled = orig_handle(self, event)
        if ges.ges == "hold" then
            self.my_hold_done = handled
            if handled then
                local release = util.tableDeepCopy(ges)
                release.ges = "hold_release"
                orig_handle(self, Event:new("Gesture", release))
            end
        end
        return handled
    end
end

local function moveRefreshLast()
    local Rows = require("features/library/sui_hold_rows")
    if Rows.my_patch then return end
    Rows.my_patch = true

    local orig_show = Rows.show
    Rows.show = function(ctx, sheet)
        local list = sheet.sections[#sheet.sections]
        if sheet.name == "sui_win_book_actions" and list and list.type == "rows" then
            for i, row in ipairs(list.rows) do
                if #row == 1 and row[1].sui_icon == "update" then
                    table.insert(list.rows, table.remove(list.rows, i))
                    break
                end
            end
        end
        return orig_show(ctx, sheet)
    end
end

-- SimpleUI stops at 8 lines. The cover's height still limits the summary.
local function unlimitSummary()
    local Currently = require("modules/sui_module_currently")
    local lines, idx = userpatch.getUpValue(Currently.build, "DESC_MAX_LINES")
    if lines then userpatch.replaceUpValue(Currently.build, idx, 30) end
end

local orig_create = PluginLoader.createPluginInstance
PluginLoader.createPluginInstance = function(self, plug, attr)
    if plug.name == "readest" then
        plug.registerFileDialogButton = function() end
    end
    if plug.name == "simpleui" then
        for _, change in ipairs({ unlimitSummary, holdWithoutRelease, moveRefreshLast }) do
            local ok, err = pcall(change)
            if not ok then logger.warn("simpleui-tweaks:", err) end
        end
    end
    return orig_create(self, plug, attr)
end

local orig_show = ReaderUI.showReaderCoroutine
ReaderUI.showReaderCoroutine = function(self, ...)
    local inherited = rawget(InfoMessage, "new")
    InfoMessage.new = function(class, o)
        InfoMessage.new = inherited
        o.invisible = true
        return class:new(o)
    end
    orig_show(self, ...)
    InfoMessage.new = inherited
end
