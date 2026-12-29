-- Fills the demo with made-up reading data (SCENE=setup), or opens the screen to photograph.
local DocSettings = require("docsettings")
local Event       = require("ui/event")
local ReaderUI    = require("apps/reader/readerui")
local UIManager   = require("ui/uimanager")
local lfs         = require("libs/libkoreader-lfs")
local util        = require("util")

local scene = os.getenv("SCENE")
require("device"):getPowerDevice().getCapacity = function() return 86 end

local DAY = 24 * 60 * 60
local now = os.time()

-- file, title, author, pages, progress, status, days since last read
local books = {
    { "treasure-island", "Treasure Island", "Robert Louis Stevenson", 292, 0.43, "reading", 0 },
    { "frankenstein", "Frankenstein", "Mary Shelley", 318, 0.78, "reading", 2 },
    { "dracula", "Dracula", "Bram Stoker", 624, 0.12, "reading", 5 },
    { "pride-and-prejudice", "Pride and Prejudice", "Jane Austen", 462, 1, "complete", 20 },
    { "the-picture-of-dorian-gray", "The Picture of Dorian Gray", "Oscar Wilde", 304, 1, "complete", 65 },
    { "the-time-machine", "The Time Machine", "H. G. Wells", 128, 1, "complete", 100 },
}
local highlights = {
    { "treasure-island", 3, "yellow", "XX: Silver’s Embassy", "Them that die’ll be the lucky ones." },
    { "frankenstein", 6, "yellow", "XX", "Beware; for I am fearless, and therefore powerful." },
    { "dracula", 5, "yellow", "II: Jonathan Harker’s Journal", "Listen to them—the children of the night. What music they make!" },
    { "pride-and-prejudice", 30, "yellow", "XI", "I declare after all there is no enjoyment like reading! How much sooner one tires of anything than of a book!" },
    { "the-picture-of-dorian-gray", 70, "cyan", "II", "The only way to get rid of a temptation is to yield to it." },
}

local function path(name) return "/books/" .. name .. ".epub" end

local function setup()
    math.randomseed(7)
    local conn = require("lua-ljsqlite3/init").open(require("datastorage"):getSettingsDir() .. "/statistics.sqlite3")
    local function addBook(file, title, author, pages)
        local md5 = util.partialMD5(file)
        conn:exec(string.format("INSERT INTO book (title, authors, pages, md5, last_open) VALUES ('%s', '%s', %d, '%s', %d)",
            title, author, pages, md5, now))
        return tonumber(conn:rowexec("SELECT last_insert_rowid()")), md5
    end
    local function read(id, page, pages, start, secs)
        conn:exec(string.format("INSERT OR IGNORE INTO page_stat_data VALUES (%d, %d, %d, %d, %d)", id, page, start, secs, pages))
    end

    local history = require("readhistory")
    for i = #books, 1, -1 do
        local name, title, author, pages, progress, status, days = unpack(books[i])
        local file = path(name)
        local id, md5 = addBook(file, title, author, pages)
        local last = now - days * DAY
        local doc = DocSettings:open(file)
        doc:saveSetting("percent_finished", progress)
        doc:saveSetting("doc_pages", pages)
        doc:saveSetting("doc_props", { title = title, authors = author, language = "en" })
        doc:saveSetting("partial_md5_checksum", md5)
        doc:saveSetting("stats", { title = title, authors = author, pages = pages, md5 = md5 })
        doc:saveSetting("summary", { status = status, modified = os.date("%Y-%m-%d", last) })
        local notes = {}
        for _, h in ipairs(highlights) do
            if h[1] == name then
                local pos = "/body/DocFragment[10]/body/section/p[3]/text()."
                table.insert(notes, { datetime = os.date("%Y-%m-%d %H:%M:%S", now - h[2] * DAY), drawer = "lighten", color = h[3],
                    chapter = h[4], text = h[5], page = pos .. "0", pos0 = pos .. "0", pos1 = pos .. "40", pageno = 40 })
            end
        end
        if notes[1] then doc:saveSetting("annotations", notes) end
        doc:flush()
        history:addItem(file, last)

        local page, day = 1, last
        while page < pages * progress do
            local evening = os.date("*t", day)
            evening.hour, evening.min = 19 + math.random(0, 3), math.random(0, 59)
            local start = os.time(evening)
            for _ = 1, math.random(12, 40) do
                if page >= pages * progress then break end
                local secs = math.random(35, 80)
                if start < now then read(id, page, pages, start, secs) end
                page, start = page + 1, start + secs
            end
            day = day - DAY * (day > now - 5 * DAY and 1 or math.random(1, 4))
        end
    end
    for name in lfs.dir("/books/News") do
        if name:match("%.epub$") then
            local id = addBook("/books/News/" .. name, name:gsub("%.epub$", ""), "", 60)
            for page = 1, 24 do read(id, page, 60, now - 2 * DAY + page * 40 + id * 3000, 40) end
        end
    end
    conn:close()

    local collections = require("readcollection")
    local to_read = require("modules/sui_module_tbr").TBR_COLL_NAME
    if not collections.coll[to_read] then collections:addCollection(to_read) end
    for _, name in ipairs({ "the-hound-of-the-baskervilles", "moby-dick" }) do
        collections:addItem(path(name), to_read)
    end
    collections:write()
end

local function fm() return require("apps/filemanager/filemanager").instance end

-- Reads the covers and summaries of all books, then closes KOReader.
local function readCovers()
    local covers = require("bookinfomanager")
    local files = {}
    for _, dir in ipairs({ "/books/", "/books/News/" }) do
        for name in lfs.dir(dir) do
            if name:match("%.epub$") then
                table.insert(files, { filepath = dir .. name, cover_specs = { max_cover_w = 600, max_cover_h = 900 } })
            end
        end
    end
    covers:extractInBackground(files)
    local function closeWhenDone()
        if covers:isExtractingInBackground() then return UIManager:scheduleIn(1, closeWhenDone) end
        UIManager:quit()
    end
    UIManager:scheduleIn(1, closeWhenDone)
end

if scene == "setup" then
    UIManager:scheduleIn(5, function()
        setup()
        readCovers()
    end)
elseif scene == "buttons" then
    UIManager:scheduleIn(8, function() fm().menu:onShowMenu(1) end)
elseif scene == "reader" then
    UIManager:scheduleIn(6, function() ReaderUI:showReader(path("treasure-island")) end)
    UIManager:scheduleIn(11, function() ReaderUI.instance:handleEvent(Event:new("GotoPage", 60)) end)
end
