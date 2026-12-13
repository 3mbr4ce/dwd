![DWD - Ding When Done](https://raw.githubusercontent.com/3mbr4ce/dwd/main/docs/logo.png)

# DWD - Ding When Done

[![YouTube](https://img.shields.io/badge/youtube-FF0000?logo=youtube)](https://www.youtube.com/@3mbr4ce) [![Ko-fi](https://img.shields.io/badge/ko--fi-FF5E5B?logo=kofi)](https://ko-fi.com/T1Y62C3ZJB) [![Linktree](https://img.shields.io/badge/linktree-43E55E?logo=linktree)](https://linktr.ee/3mbr4ce)

***
**Grind tracker for World of Warcraft: Forever.** Press START, kill mobs, and DWD tells you how long and how many kills are left until your next level. It saves, names and compares your grind sessions, so you can see which spot really pays off. Type **/dwd**.

![The small window](https://raw.githubusercontent.com/3mbr4ce/dwd/main/docs/img/dwd-01-mini.png)

***
## Features

* **Time and kills to the next level**: averaged from your mob kills only. Quest XP never counts. DWD stops by itself when you ding.
* **Save and name sessions**: STOP opens a popup with a default name. SAVE stores the session and starts a fresh one.
* **History**: your last 50 sessions. Rename, delete, or add to Compare.
* **Compare**: two sessions side by side, normalised by time. The better one gets a green border.

![History](https://raw.githubusercontent.com/3mbr4ce/dwd/main/docs/img/dwd-02-history.png)

![Compare](https://raw.githubusercontent.com/3mbr4ce/dwd/main/docs/img/dwd-03-compare.png)

* **Advanced comparison** (optional): every kill in order, XP per mob, and a simulator for sessions with breaks.

![Advanced comparison with the in-depth window](https://raw.githubusercontent.com/3mbr4ce/dwd/main/docs/img/dwd-05-in-depth.png)

* **Layout editor**: click any part of the small window to hide it, drag rows to reorder them.
* **XP bar** (off by default): segmented, with a tooltip for current, needed, rested and session XP.
* **Visibility**: hide in combat, only in combat, hide while resting, fade out when the mouse is away.
* **Two looks**: Modern or Blizzard. Opacity, window size, font size, resize grip.
* **English and German**, switchable live in the settings.
* **Demo mode**: made-up sessions for trying everything out. Nothing is saved.
* **Tour**: 39 steps through every button and tab.
* **Minimap button**, a page in the game's **Options > AddOns** with About and links.

![Settings](https://raw.githubusercontent.com/3mbr4ce/dwd/main/docs/img/dwd-04-settings.png)

***

## How it works

DWD reads your XP from the game and counts an XP gain as a kill only when the game's kill message arrives with it. Quest turn-ins and anything without a kill message are ignored. This works on any client language. If kills don't count on your realm, `/dwd check` shows why, and `/dwd strict off` counts every XP gain except quests. Estimates are averages of the session so far, so with only a few kills the numbers are rough.
***

## Commands

* `/dwd` opens or closes the window
* `/dwd settings` opens the settings
* `/dwd about` opens DWD's page in the game's options
* `/dwd demo` turns demo mode on or off
* `/dwd tour` starts the tour
* `/dwd help` lists all commands
***

## Why "DWD"?

The addon had its three letters before it had a name. D, W, D sit right under your fingers on WASD, so `/dwd` is typed in a second between two pulls. The full name came afterwards to fit the letters: **Ding When Done**. That's the whole idea: keep grinding, and DWD tells you when you're done and the ding comes.
***

## Author

Made by **3mbr4ce** · [Linktree](https://linktr.ee/3mbr4ce)

My addons for WoW Forever, all free:

* [DSD - Deal Some Death](https://github.com/3mbr4ce/dsd): world PvP kills, deaths and assists, kill streaks and an announcer, shared with your friends
* [DWD - Ding When Done](https://github.com/3mbr4ce/dwd): grind tracker: time and kills left to your next level
* [AWA - Azeroth Weighing & Assay](https://github.com/3mbr4ce/AWA): mining and herbalism sessions and what your haul is worth

Found a bug or have an idea? Open an [issue on GitHub](https://github.com/3mbr4ce/dwd/issues).
***

## Support

DWD is free. If it saves you some time or makes your grinding a bit more fun, feel free to buy me a coffee. No obligation at all.

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/T1Y62C3ZJB)
***

## License

© 2026 3mbr4ce. All rights reserved.
You may download DWD from its official pages (CurseForge and the GitHub releases) and use it in World of Warcraft.
Please do not copy, modify or redistribute it without written permission.
