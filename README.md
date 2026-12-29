# KOReader patches

These are the user patches I use daily on my own [KOReader](https://github.com/koreader/koreader) install, now 2026.07.1.
Feel free to use, copy or change them.
Install steps are here: [how to install user patches](https://koreader.rocks/user_guide/#L2-userpatches).

`./deploy-patches.sh <host> [port]` copies all local `.lua` patches to the device over SSH.

The 2-simpleui- patches need the [SimpleUI](https://github.com/doctorhetfield-cmd/simpleui.koplugin) plugin, and are made for version 3.2.1.

I no longer use Project: Title. The last version of 2-pt-header is [here](https://github.com/wtb04/koreader.patches/blob/afe0765/2-pt-header.lua), but I do not update it anymore.

## My patches

### [🞂 2-simpleui-tabs](2-simpleui-tabs.lua)

Adds To Read and Highlights to the tabs you can choose for the bottom bar.

To Read opens the To Be Read collection. Highlights shows the highlights from all your books and needs the [Annotations Viewer](https://github.com/xblain/annotationsviewer.koplugin) plugin, version 0.5.1.
Going to a highlight from there keeps your reading position, unless you read on past it.

<img src="screenshots/simpleui-highlights.png" width="400" alt="simpleui-tabs">

### [🞂 2-simpleui-buttons](2-simpleui-buttons.lua)

Adds buttons for [OPDS Plus](https://github.com/greywolf1499/opds_plus.koplugin), Calibre wireless and [WireGuard](https://github.com/wtb04/wireguard.koplugin). You can use them in the quick settings and in the bottom bar.

<img src="screenshots/simpleui-buttons.png" width="400" alt="simpleui-buttons">

### [🞂 2-simpleui-news](2-simpleui-news.lua)

For newspapers and magazines in a `News` folder in your library, with a date in the filename like `The Daily Example (2026-12-29).epub`.

It adds a News source for the tabs on the home screen and a Newspapers card for the reading stats. Newspapers no longer count for your reading goal.

It can also delete old editions. This is off by default. To turn it on, set `news_keep` in `settings.reader.lua` to the number of editions to keep of each newspaper. The one you opened last and editions with highlights always stay.

<img src="screenshots/simpleui-news.png" width="400" alt="simpleui-news"> <img src="screenshots/simpleui-stats.png" width="400" alt="simpleui-news stats">

### [🞂 2-simpleui-tweaks](2-simpleui-tweaks.lua)

Small changes to SimpleUI:

- The summary of the book you are reading uses the full height of the cover.
- A long press on the home screen opens the menu while you hold, not when you let go.
- In that menu, "Refresh cached book information" goes last, so Delete fits on the first page. The two Readest buttons are gone.
- There is no "Opening file" message.

<img src="screenshots/simpleui-home.png" width="400" alt="simpleui-tweaks home screen"> <img src="screenshots/simpleui-long-press.png" width="400" alt="simpleui-tweaks long press">

### [🞂 2-opdsplus-library](2-opdsplus-library.lua)

For [OPDS Plus](https://github.com/greywolf1499/opds_plus.koplugin). Books that are already in your library count as downloaded, also when the filename is different. Newspapers are saved in the `News` folder, if you have one.

### [🞂 2-reader-footer-chapter-section](2-reader-footer-chapter-section.lua)

Adds the current section to the reader status bar: title, progress, pages left and time to read.

I use one status bar preset for the chapter and one for the section, and switch between them with [2-statusbar-cycle-presets](#statusbar-cycle-presets).

![reader-footer-chapter-section](screenshots/reader-footer-chapter-section.png)

### [🞂 2-reader-header](2-reader-header.lua)

A simple reader header with title and author on the left, and time on the right.

![reader-header](screenshots/reader-header.png)

Based on [2-reader-header-cornered](https://github.com/joshuacant/KOReader.patches/blob/main/2-reader-header-cornered.lua).

### [🞂 2-readest-offline](2-readest-offline.lua)

Closing a book without Wi-Fi no longer waits for the [Readest](https://github.com/readest/readest) plugin to connect. Changes are sent once Wi-Fi is back.

## Patches from other repos

### [🞂 2-nonblocking-wifi](https://github.com/asxelot/koreader-nonblocking-wifi)

Connects to Wi-Fi in the background, so KOReader does not freeze.

### [🞂 2-kobo-style-sleepscreen-banner](https://github.com/zenixlabs/koreader-frankenpatches-public/blob/main/2-kobo-style-sleepscreen-banner.lua)

Makes the banner sleep screen look more like the Kobo lock screen.

<a id="statusbar-cycle-presets"></a>
### [🞂 2-statusbar-cycle-presets](https://github.com/sebdelsol/KOReader.patches/blob/main/2-statusbar-cycle-presets.lua)

Switches between your status bar presets when you tap the status bar.

### [🞂 2-statusbar-thin-chapter](https://github.com/sebdelsol/KOReader.patches/blob/main/2-statusbar-thin-chapter.lua)

Adds chapter markers to the thin status bar.

## Screenshots

`screenshots/demo/make.sh` makes the screenshots in Docker, with a clean KOReader and made-up reading data. The books are from [Standard Ebooks](https://standardebooks.org) and in the public domain. The newspapers do not exist.

## License

[MIT](LICENSE), except 2-reader-header.lua. That one is based on AGPL-3.0 code and stays under [AGPL-3.0-or-later](LICENSES/AGPL-3.0.txt).

Made by [Wouter ten Brinke](https://woutertenbrinke.nl)
