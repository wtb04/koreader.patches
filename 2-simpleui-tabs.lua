-- To Read and Highlights as tabs in the bottom bar of SimpleUI.
-- Highlights needs the Annotations Viewer plugin.

local PluginLoader = require("pluginloader")
local ReaderUI     = require("apps/reader/readerui")
local Screen       = require("device").screen
local logger       = require("logger")
local userpatch    = require("userpatch")

local function plugin(name)
    return PluginLoader:getPluginInstance(name)
end

-- Set while one of the two tabs below opens, so the same list opened elsewhere stays as it was.
local opening_tab

local function openTab(id, run)
    opening_tab = id
    local ok, err = pcall(run)
    opening_tab = nil
    if not ok then logger.warn("simpleui-tabs:", err) end
end

local function registerScreens()
    local QA = require("features/sui_quickactions")
    local UI = require("infra/sui_core")

    QA.register{ id = "my_tbr", label = "To Read", icon = "nerd:F097", kind = "navigate", execute = function(ctx)
        openTab("my_tbr", function()
            ctx.fm.collections:onShowColl(require("modules/sui_module_tbr").TBR_COLL_NAME)
        end)
    end }
    UI.BarInjection.register{
        id = "my_tbr", active_action_id = "my_tbr",
        match = function(widget) return opening_tab == "my_tbr" and widget.name == "collections" end,
        on_inject = function(widget)
            -- No back button: this is a tab, not a page of the collections list.
            widget.onReturn = nil
            widget:updatePageInfo()
        end,
    }

    QA.register{ id = "my_highlights", label = "Highlights", icon = "nerd:F24A", kind = "navigate", execute = function(ctx)
        local viewer = plugin("annotationsviewer")
        if not viewer then
            ctx.show_unavailable("Annotations Viewer is not available.")
            return
        end
        openTab("my_highlights", function() viewer:showAllNotes() end)
    end }
    UI.BarInjection.register{
        id = "my_highlights", active_action_id = "my_highlights", is_pageable = false,
        match = function(widget) return widget.my_tab == true end,
    }
end

-- "Go to highlight" from the Highlights tab is a look, not a new reading position: the place from before
-- the jump stays saved, and Readest gets nothing, until you read on past it.
local look

local function isLooking(ui)
    return look ~= nil and look.place ~= nil and look.ui == ui
end

local orig_handle = ReaderUI.handleEvent
ReaderUI.handleEvent = function(self, event)
    if look and not look.place and event.handler == "onGotoPage"
            and self.document and self.document.file == look.file then
        look.ui = self
        look.page = self:getCurrentPage()
        look.place = (self.rolling or self.paging):getLastProgress()
        look.percent = self.view.footer.percent_finished or self.doc_settings:readSetting("percent_finished")
        look.from_before = event.args[1] < look.page
    end
    local handled = orig_handle(self, event)
    if isLooking(self) then
        if event.handler == "onSaveSettings" then
            self.doc_settings:saveSetting(self.rolling and "last_xpointer" or "last_page", look.place)
            self.doc_settings:saveSetting("percent_finished", look.percent)
        elseif event.handler == "onPageUpdate" and look.from_before and event.args[1] > look.page then
            look = nil
        end
    elseif look and not look.place and event.handler == "onCloseDocument" then
        look = nil
    end
    return handled
end

local function patchReadest(readest)
    if readest.my_patch then return end
    readest.my_patch = true
    for _, name in ipairs({ "pushBookConfig", "pushOpenBook" }) do
        local orig = readest[name]
        readest[name] = function(self, interactive, ...)
            if not interactive and isLooking(self.ui) then return end
            return orig(self, interactive, ...)
        end
    end
end

-- Annotations Viewer always fills the screen. As a tab it leaves room for SimpleUI's bars.
local function patchAnnotationsViewer(viewer)
    local NotesList = userpatch.getUpValue(viewer.showAllNotes, "NotesListWidget")
    if not NotesList or NotesList.my_patch then return end
    NotesList.my_patch = true

    local orig_open = viewer.openBookAtNote
    viewer.openBookAtNote = function(self, note)
        local ui = ReaderUI.instance
        local is_open = ui and ui.document and ui.document.file == note.book_path
        look = not is_open and { file = note.book_path } or nil
        return orig_open(self, note)
    end

    local orig_init = NotesList.init
    NotesList.init = function(self)
        self.my_tab = self.my_tab or opening_tab == "my_highlights"
        orig_init(self)
    end

    local orig_layout = NotesList.computeLayout
    NotesList.computeLayout = function(self)
        orig_layout(self)
        if not self.my_tab then return end
        local UI = require("infra/sui_core")
        local cut = self.height - UI.getContentHeight()
        self.height = self.height - cut
        self.content_height = self.content_height - cut
        UI.fitWindowDimen(self)
    end

    -- It rebuilds itself whenever it is not as high as the screen, which a tab never is.
    local orig_paint = NotesList.paintTo
    NotesList.paintTo = function(self, ...)
        if not self.my_tab then return orig_paint(self, ...) end
        local height = self.height
        self.height = Screen:getHeight()
        orig_paint(self, ...)
        self.height = height
    end

    local orig_header = NotesList.buildHeader
    NotesList.buildHeader = function(self)
        local header = orig_header(self)
        local buttons = self.my_tab and header[1][2][1]
        for i = buttons and #buttons or 0, 1, -1 do
            if buttons[i].icon == "close" then table.remove(buttons, i) end
        end
        return header
    end

    local orig_update = NotesList.updatePage
    NotesList.updatePage = function(self)
        local wrapped = self._navbar_container and self[1]
        orig_update(self)
        if not self.my_tab then return end
        local top = require("infra/sui_core").getContentTop()
        self.ges_events.Tap[1].range.y = self.ges_events.Tap[1].range.y + top
        self.tap_rows_origin_y = self.tap_rows_origin_y + top
        if wrapped then
            local content = self[1]
            content.overlap_offset = { 0, top }
            self._navbar_inner = content
            self._navbar_container[1] = content
            self[1] = wrapped
        end
    end
end

-- SimpleUI drops unknown buttons from its bar while it starts, so register them before that.
local orig_create = PluginLoader.createPluginInstance
PluginLoader.createPluginInstance = function(self, plug, attr)
    if plug.name == "simpleui" then
        local ok, err = pcall(registerScreens)
        if not ok then logger.warn("simpleui-tabs:", err) end
    end
    if plug.name == "annotationsviewer" then
        local ok, err = pcall(patchAnnotationsViewer, plug)
        if not ok then logger.warn("simpleui-tabs:", err) end
    end
    if plug.name == "readest" then
        local ok, err = pcall(patchReadest, plug)
        if not ok then logger.warn("simpleui-tabs:", err) end
    end
    return orig_create(self, plug, attr)
end
