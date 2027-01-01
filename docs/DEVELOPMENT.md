# DWD for developers

| File | What it does |
|---|---|
| `DWD/Locales/` | German texts. The English text is the key |
| `DWD/Suite.lua` | Texts and links of the WASD AddOn Suite, the same file in all four addons |
| `DWD/DWD_Theme.lua` | The look: windows, buttons, switches, sliders, lists, tables |
| `DWD/DWD_Core.lua`, `DWD_Stats.lua` | Counting a session, and comparing two. No windows in here |
| `DWD/DWD_DB.lua`, `DWD_Demo.lua` | Saved data with its defaults and updates, and the sample data |
| `DWD/DWD_UI.lua` | The big window, the name window, formatting |
| `DWD/DWD_Mini.lua`, `DWD_Extras.lua` | The small window, the XP bar, when to show, the minimap button |
| `DWD/DWD_Pages.lua`, `DWD_Settings.lua` | Home, History, Compare, and the settings with About |
| `DWD/DWD_Tour.lua`, `DWD_Options.lua` | The tour, and the short page in the game's Options > AddOns |
| `DWD/DWD.lua` | Events and the `/dwd` commands |

## Tests

```
lua5.1 tests/run_tests.lua
```

Run it in the main folder. `tests/wow_mock.lua` stands in for the game. The tests cover a whole session, saved data from 3.0.0, both languages and looks, every settings page, the tour and the commands.

## Release

Put the new version into `DWD/DWD.toc` and `DWD/DWD_UI.lua`, and write `docs/release-notes/<version>.md`. Publishing a release with the tag `v<version>` builds the zip and adds it to the release.
