-- A header for EPUBs: title and author on the left, the time on the right.
--
-- Source: https://github.com/joshuacant/KOReader.patches/blob/main/2-reader-header-cornered.lua
-- License: AGPL-3.0-or-later (derived work)

local Blitbuffer = require("ffi/blitbuffer")
local TextWidget = require("ui/widget/textwidget")
local CenterContainer = require("ui/widget/container/centercontainer")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local BD = require("ui/bidi")
local Size = require("ui/size")
local Geom = require("ui/geometry")
local Device = require("device")
local Font = require("ui/font")
local logger = require("logger")
local util = require("util")
local datetime = require("datetime")
local Screen = Device.screen
local _ = require("gettext")
local T = require("ffi/util").template
local ReaderView = require("apps/reader/modules/readerview")
local _ReaderView_paintTo_orig = ReaderView.paintTo
local header_settings = G_reader_settings:readSetting("footer")
local screen_width = Screen:getWidth()

ReaderView.paintTo = function(self, bb, x, y)
    _ReaderView_paintTo_orig(self, bb, x, y)
    if self.render_mode ~= nil then return end -- not for PDF and CBZ

    local header_font_face = "ffont"
    local header_font_size = header_settings.text_font_size or 14
    local header_font_bold = header_settings.text_font_bold or false
    local header_font_color = Blitbuffer.COLOR_BLACK
    local header_top_padding = Size.padding.small
    local header_use_book_margins = true
    local header_margin = Size.padding.large -- without book margins
    local left_max_width_pct = 93 -- of the width between the margins
    local right_max_width_pct = 7
    local separator = {
        bar     = "|",
        bullet  = "•",
        dot     = "·",
        em_dash = "—",
        en_dash = "-",
    }

    local book_title = ""
    local book_author = ""
    if self.ui.doc_props then
        book_title = self.ui.doc_props.display_title or ""
        book_author = self.ui.doc_props.authors or ""
        if book_author:find("\n") then
            book_author =  T(_("%1 et al."), util.splitToArray(book_author, "\n")[1] .. ",")
        end
    end
    local pageno = self.state.page or 1
    local pages = self.ui.doc_settings.data.doc_pages or 1
    local page_progress = ("%d / %d"):format(pageno, pages)
    local pages_left_book  = pages - pageno
    local percentage = (pageno / pages) * 100
    local book_chapter = ""
    local pages_chapter = 0
    local pages_left = 0
    local pages_done = 0
    if self.ui.toc then
        book_chapter = self.ui.toc:getTocTitleByPage(pageno) or ""
        pages_chapter = self.ui.toc:getChapterPageCount(pageno) or pages
        pages_left = self.ui.toc:getChapterPagesLeft(pageno) or self.ui.document:getTotalPagesLeft(pageno)
        pages_done = self.ui.toc:getChapterPagesDone(pageno) or 0
    end
    pages_done = pages_done + 1
    local chapter_progress = pages_done .. " ⁄⁄ " .. pages_chapter
    local time = datetime.secondsToHour(os.time(), G_reader_settings:isTrue("twelve_hour_clock")) or ""
    local battery = ""
    if Device:hasBattery() then
        local power_dev = Device:getPowerDevice()
        local batt_lvl = power_dev:getCapacity() or 0
        local is_charging = power_dev:isCharging() or false
        local batt_prefix = power_dev:getBatterySymbol(power_dev:isCharged(), is_charging, batt_lvl) or ""
        battery = batt_prefix .. batt_lvl .. "%"
    end

    local clean_title = book_title:gsub("%b[]", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
    local left_corner_header = (book_author == "calibre")
        and string.format("%s", clean_title)
        or string.format("%s %s %s", clean_title, separator.en_dash, book_author)
    local right_corner_header = string.format("%s", time)

    local margins = 0
    local left_margin = header_margin
    local right_margin = header_margin
    if header_use_book_margins then
        left_margin = self.document:getPageMargins().left or header_margin
        right_margin = self.document:getPageMargins().right or header_margin
    end
    margins = left_margin + right_margin
    local avail_width = screen_width - margins
    local function getFittedText(text, max_width_pct)
        if text == nil or text == "" then
            return ""
        end
        local text_widget = TextWidget:new{
            text = text:gsub(" ", "\u{00A0}"),
            max_width = avail_width * max_width_pct * (1/100),
            face = Font:getFace(header_font_face, header_font_size),
            bold = header_font_bold,
            padding = 0,
        }
        local fitted_text, add_ellipsis = text_widget:getFittedText()
        text_widget:free()
        if add_ellipsis then
            fitted_text = fitted_text .. "…"
        end
        return BD.auto(fitted_text)
    end
    left_corner_header = getFittedText(left_corner_header, left_max_width_pct)
    right_corner_header = getFittedText(right_corner_header, right_max_width_pct)
    local left_header_text = TextWidget:new {
        text = left_corner_header,
        face = Font:getFace(header_font_face, header_font_size),
        bold = header_font_bold,
        fgcolor = header_font_color,
        padding = 0,
    }
    local right_header_text = TextWidget:new {
        text = right_corner_header,
        face = Font:getFace(header_font_face, header_font_size),
        bold = header_font_bold,
        fgcolor = header_font_color,
        padding = 0,
    }
    local dynamic_space = avail_width - left_header_text:getSize().w - right_header_text:getSize().w
    local header = CenterContainer:new {
        dimen = Geom:new{ w = screen_width, h = math.max(left_header_text:getSize().h, right_header_text:getSize().h) + header_top_padding },
        VerticalGroup:new {
            VerticalSpan:new { width = header_top_padding },
            HorizontalGroup:new {
                left_header_text,
                HorizontalSpan:new { width = dynamic_space },
                right_header_text,
            }
        },
    }
    header:paintTo(bb, x, y)
end
