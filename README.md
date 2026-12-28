# KOReader patches

These are the user patches I use daily on my own [KOReader](https://github.com/koreader/koreader) install, now 2026.07.1.
Feel free to use, copy or change them.
Install steps are here: [how to install user patches](https://koreader.rocks/user_guide/#L2-userpatches).

`./deploy-patches.sh <host> [port]` copies all local `.lua` patches to the device over SSH.

The 2-pt- patches only work with the [Project: Title](https://github.com/joshuacant/ProjectTitle) plugin. 2-pt-header needs version 3.8 or newer.

## My patches

### [🞂 2-reader-footer-chapter-section](2-reader-footer-chapter-section.lua)

Adds the current section to the reader status bar: title, progress, pages left and time to read.

I use one status bar preset for the chapter and one for the section, and switch between them with [2-statusbar-cycle-presets](#statusbar-cycle-presets).

![reader-footer-chapter-section](screenshots/reader-footer-chapter-section.png)

### [🞂 2-pt-header](2-pt-header.lua)

Changes the buttons above the library: history, Calibre wireless, Wi-Fi, [WireGuard](https://github.com/wtb04/wireguard.koplugin) and an OPDS catalog.
Set your own catalog at the top of the file.

![pt-header](screenshots/pt-header.png)

Based on [2-toolbar-replace-button](https://github.com/joshuacant/KOReader.patches/blob/main/2-toolbar-replace-button.lua) and [2-toolbar-add-buttons](https://github.com/joshuacant/KOReader.patches/blob/main/2-toolbar-add-buttons.lua).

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

### [🞂 2-pt-footer](https://github.com/joshuacant/KOReader.patches/blob/main/2-reader-footer-widgets.lua)

Trims the Project: Title footer. I only show the clock and battery.

<a id="statusbar-cycle-presets"></a>
### [🞂 2-statusbar-cycle-presets](https://github.com/sebdelsol/KOReader.patches/blob/main/2-statusbar-cycle-presets.lua)

Switches between your status bar presets when you tap the status bar.

### [🞂 2-statusbar-thin-chapter](https://github.com/sebdelsol/KOReader.patches/blob/main/2-statusbar-thin-chapter.lua)

Adds chapter markers to the thin status bar.

## License

[MIT](LICENSE), except 2-pt-header.lua and 2-reader-header.lua. Those are based on AGPL-3.0 code and stay under [AGPL-3.0-or-later](LICENSES/AGPL-3.0.txt).

Made by [Wouter ten Brinke](https://woutertenbrinke.nl)
