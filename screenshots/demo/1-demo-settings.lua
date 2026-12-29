-- Settings of the demo, written before KOReader reads them.
local LuaSettings = require("luasettings")
local dir = require("datastorage"):getDataDir()
if require("libs/libkoreader-lfs").attributes(dir .. "/settings.reader.lua") then return end

local s = LuaSettings:open(dir .. "/settings.reader.lua")
for key, value in pairs{
    home_dir = "/books", lastdir = "/books", language = "en", start_with = "homescreen_simpleui",
    quickstart_shown_version = 999999999999, color_rendering = true, auto_disable_wifi = false,
    cre_font = "Noto Serif", copt_font_size = 24, cre_header_status_font_size = 26,
    footer = {
        additional_content = true, align = "right", all_at_once = true, battery_hide_threshold = 30,
        container_bottom_padding = 4, container_height = 14, disabled = false, dynamic_filler = true,
        hide_empty_generators = true, item_prefix = "icons", items_separator = "none", progress_bar_position = "below",
        progress_margin = true, progress_margin_width = 10, progress_style_thin = true, progress_style_thin_height = 5,
        time = false, page_progress = false, pages_left_book = false, pages_left = false, percentage = false,
        book_time_to_read = false, chapter_time_to_read = false, battery = false, wifi_status = false,
        section_pages_left = true, section_progress = true, section_title = true, text_font_size = 14,
        toc_markers = true, toc_markers_width = 2,
        order = { [0] = "off", "section_title", "section_progress", "dynamic_filler", "section_pages_left", "additional_content" },
    },
} do s:saveSetting(key, value) end
s:flush()

local util = require("util")
util.makePath(dir .. "/settings/simpleui")
s = LuaSettings:open(dir .. "/settings/simpleui/sui_settings.lua")
local stats = "simpleui_cs_cs_stats_"
for key, value in pairs{
    simpleui_onboarding_done = true,
    simpleui_bar_tabs = { "home", "my_tbr", "homescreen", "my_highlights", "open_custom_screen:cs_stats" },
    simpleui_bar_size_pct = 70, simpleui_bar_label_scale_pct = 115,
    simpleui_qs_bar_slots = { "wifi_toggle", "my_wireguard", "my_calibre", "my_opds", "sui_settings", "power" },
    simpleui_action_sui_settings_icon = "nerd:ED2D",
    simpleui_layout = { pages = { { id = 1, modules = { "currently", "tab_grid_glance" } } } },
    simpleui_tab_grid_instances = { "tab_grid_glance" },
    simpleui_hs_currently_enabled = true, simpleui_hs_tab_grid_glance_enabled = true,
    simpleui_hs_tab_grid_glance_grid_rows = 1, simpleui_hs_tab_grid_glance_grid_cols = 4,
    simpleui_hs_closing_notice_mode = "never",
    simpleui_hs_currently_thumb_scale = 140, simpleui_hs_currently_description_align = "left",
    simpleui_hs_tab_grid_glance_tabs = {
        { id = 1, source = "recent", params = {} },
        { id = 3, source = "my_news", params = {} },
        { id = 2, source = "new_books", params = {} },
    },
    simpleui_hs_tab_grid_glance_tab_options = { [1] = { show_finished = true } },
    simpleui_reading_goals_layout = "rings",
    simpleui_custom_screens = { { id = "cs_stats", name = "Stats", icon = "nerd:E829", pfx = stats, layout_key = "simpleui_layout_cs_stats" } },
    simpleui_layout_cs_stats = { pages = { { id = 1, modules = { "reading_goals", "heatmap", "reading_stats" } } } },
    [stats .. "clock_enabled"] = false, [stats .. "currently_enabled"] = false,
    [stats .. "reading_goals_enabled"] = true, [stats .. "heatmap_enabled"] = true, [stats .. "reading_stats_enabled"] = true,
    [stats .. "reading_goals_ring_content"] = "outside",
    [stats .. "bento_width_reading_goals"] = 33, [stats .. "bento_width_heatmap"] = 67,
    [stats .. "reading_stats_items"] = { "week_time", "month_time", "streak", "hours_chart", "my_news" },
    [stats .. "reading_stats_spans"] = { hours_chart = 2 },
    [stats .. "reading_stats_grid_cols"] = 3, [stats .. "reading_stats_grid_rows"] = 6,
} do s:saveSetting(key, value) end
s:flush()
