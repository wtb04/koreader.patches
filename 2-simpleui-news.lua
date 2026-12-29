-- Newspapers and magazines in SimpleUI: EPUBs in the News folder of your library with a date in
-- the filename, like "The Times (2026-12-29).epub".
-- Adds a News source for the home screen tabs and a Newspapers card for the stats, and leaves
-- newspapers out of the reading goal.
-- Off by default: set "news_keep" in settings.reader.lua to a number to delete older editions,
-- counted per newspaper. The one you read last and those with highlights are never deleted.

local DocSettings  = require("docsettings")
local PluginLoader = require("pluginloader")
local ReaderUI     = require("apps/reader/readerui")
local UIManager    = require("ui/uimanager")
local lfs          = require("libs/libkoreader-lfs")
local logger       = require("logger")
local userpatch    = require("userpatch")

-- Reading time from which an edition counts as read.
local NEWS_MIN_SECS = 10 * 60

local function newsDir()
    return (G_reader_settings:readSetting("home_dir") or "") .. "/News/"
end

-- Newest first.
local function getPapers()
    local dir, papers = newsDir(), {}
    if lfs.attributes(dir, "mode") ~= "directory" then return papers end
    for name in lfs.dir(dir) do
        if name:match("^[^.].*%.epub$") then
            table.insert(papers, { date = name:match("%d%d%d%d%-%d%d%-%d%d") or "", file = dir .. name })
        end
    end
    table.sort(papers, function(a, b)
        if a.date ~= b.date then return a.date > b.date end
        return a.file < b.file
    end)
    return papers
end

local function hasHighlights(file)
    if not DocSettings:hasSidecarFile(file) then return false end
    for _, note in ipairs(DocSettings:open(file):readSetting("annotations") or {}) do
        if note.drawer then return true end
    end
    return false
end

-- "Jane Doe - The Daily Example (2026-12-29)" and "The Daily Example (2026-12-24)" are the same newspaper.
local function paperName(file)
    local name = file:match("([^/]+)$"):match("^(.-)[ _(]*%d%d%d%d%-%d%d%-%d%d") or ""
    name = name:match(" %- (.+)$") or name
    return (name:lower():gsub("^de ", ""))
end

local function cleanNews()
    local fm = require("apps/filemanager/filemanager").instance
    local keep = G_reader_settings:readSetting("news_keep")
    if ReaderUI.instance or not fm or not keep then return end
    local last = require("readhistory").hist[1]
    local count = {}
    for _, paper in ipairs(getPapers()) do
        local name = paperName(paper.file)
        count[name] = (count[name] or 0) + 1
        if count[name] > keep and paper.date ~= "" and not (last and last.file == paper.file)
                and not hasHighlights(paper.file) then
            logger.info("simpleui-news: removing old newspaper", paper.file)
            fm:deleteFile(paper.file, true)
        end
    end
end

local function registerNews()
    local Sources = require("engines/sui_book_sources")
    if Sources.has("my_news") then return end
    Sources.register{
        id = "my_news",
        label = function() return "News" end,
        getFileList = function()
            local files = {}
            for i, paper in ipairs(getPapers()) do files[i] = paper.file end
            return files
        end,
    }
end

local news_stats, news_stats_time

-- Editions and time of this year. An edition can be in the database more than once.
local function getNewsStats()
    if news_stats and os.time() - news_stats_time < 5 then return news_stats end
    local stats = { count = 0, secs = 0 }
    local conn = require("infra/sui_config").openStatsDB()
    if conn then
        local rows = conn:exec(string.format([[
            SELECT book.title, SUM(page_stat_data.duration)
            FROM page_stat_data JOIN book ON book.id = page_stat_data.id_book
            WHERE book.title LIKE '%%(____-__-__)%%' AND page_stat_data.start_time >= %d
            GROUP BY book.title]], os.time{ year = os.date("%Y"), month = 1, day = 1, hour = 0 }))
        conn:close()
        local editions = {}
        for i, title in ipairs(rows and rows[1] or {}) do
            local edition, secs = title:gsub("^de ", ""), tonumber(rows[2][i])
            editions[edition] = (editions[edition] or 0) + secs
            stats.secs = stats.secs + secs
        end
        for _, secs in pairs(editions) do
            if secs >= NEWS_MIN_SECS then stats.count = stats.count + 1 end
        end
    end
    news_stats, news_stats_time = stats, os.time()
    return stats
end

local function registerNewsStats()
    local module = require("modules/reading_stats/sui_module_reading_stats")
    local cards = userpatch.getUpValue(module.getSummary, "STAT_MAP")
    cards.my_news = {
        title = "Newspapers", icon = "page", display_label = "Newspapers read this year",
        value = function() return tostring(getNewsStats().count) end,
        unit_fn = function() return "read" end,
        label_fn = function()
            return require("infra/sui_text").formatDuration(getNewsStats().secs) .. " this year"
        end,
    }
end

local orig_create = PluginLoader.createPluginInstance
PluginLoader.createPluginInstance = function(self, plug, attr)
    if plug.name == "simpleui" then
        for _, register in ipairs({ registerNews, registerNewsStats }) do
            local ok, err = pcall(register)
            if not ok then logger.warn("simpleui-news:", err) end
        end
        UIManager:unschedule(cleanNews)
        UIManager:scheduleIn(8, cleanNews)
    end
    return orig_create(self, plug, attr)
end

local orig_init = ReaderUI.init
ReaderUI.init = function(self)
    orig_init(self)
    if self.document and self.doc_settings and self.document.file:find(newsDir(), 1, true) == 1 then
        self.doc_settings:readSetting("summary", {}).exclude_from_goals = true
    end
end
