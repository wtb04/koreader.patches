-- OPDS Plus: books that are already in your library count as downloaded, also when they came from
-- Calibre with another filename. Titles that end in a date, like newspapers, are saved in the News
-- folder if your library has one.

local PluginLoader = require("pluginloader")
local Utf8Proc     = require("ffi/utf8proc")
local lfs          = require("libs/libkoreader-lfs")
local logger       = require("logger")
local util         = require("util")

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

local function plain(text)
    text = text:gsub("’", ""):gsub("‘", ""):gsub("'", ""):gsub("[%p%s]+", " ")
    return util.trim(Utf8Proc.lowercase(text))
end

-- Without the subtitle, which Calibre and the filename do not always share.
local function bookKey(title, author)
    return plain(title:match("^(.-)[:_(]") or title) .. "|" .. plain(author)
end

local on_device, on_device_stamp

local function findOnDevice(item)
    local home = G_reader_settings:readSetting("home_dir") or ""
    local stamp = tostring(lfs.attributes(home, "modification")) .. tostring(lfs.attributes(newsDir(), "modification"))
    if stamp ~= on_device_stamp then
        on_device, on_device_stamp = {}, stamp
        if lfs.attributes(home, "mode") == "directory" then
            for name in lfs.dir(home) do
                local base = name:match("^([^.].*)%.epub$")
                local first, second = (base or ""):gsub(" %(%d+%)$", ""):match("^(.-) %- (.+)$")
                if first then
                    on_device[bookKey(first, second)] = home .. "/" .. name
                    on_device[bookKey(second, first)] = home .. "/" .. name
                end
            end
        end
        for _, paper in ipairs(getPapers()) do
            local title = paper.file:match("([^/]+ %(%d%d%d%d%-%d%d%-%d%d%))[^/]*$")
            if title then on_device[title:match(" %- (.+)$") or title] = paper.file end
        end
    end
    return on_device[item.title] or on_device[bookKey(item.title, item.author or "")]
end

local function patchOPDSPlus()
    local DownloadManager = package.loaded["core.download_manager"]
    if not DownloadManager or DownloadManager.my_patch then return end
    DownloadManager.my_patch = true

    local orig_folder = DownloadManager.getDownloadFolder
    DownloadManager.getDownloadFolder = function(browser, item, filetype)
        if item and item.title and item.title:match("%(%d%d%d%d%-%d%d%-%d%d%)$")
                and lfs.attributes(newsDir(), "mode") == "directory" then
            return (newsDir():gsub("/$", ""))
        end
        return orig_folder(browser, item, filetype)
    end

    local orig_find = DownloadManager.findDownloaded
    DownloadManager.findDownloaded = function(browser, item, fresh)
        local file = orig_find(browser, item, fresh)
        if file or type(item) ~= "table" or not item.acquisitions or not item.title then return file end
        return findOnDevice(item)
    end
end

local orig_create = PluginLoader.createPluginInstance
PluginLoader.createPluginInstance = function(self, plug, attr)
    if plug.name == "opds_plus" then
        local ok, err = pcall(patchOPDSPlus)
        if not ok then logger.warn("opdsplus-library:", err) end
    end
    return orig_create(self, plug, attr)
end
