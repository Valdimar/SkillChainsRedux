# SkillchainsRedux
### Active Battle Skillchain Display

*Skillchains redone: drawn with [nui](https://github.com/jintawk/nui) as one of the game's own
windows, with updates for newer skills. Started from Ivaar's Skillchains.*

**Author:** Valdimar @ Phoenix  **Version:** 3.12  **Commands:** `//sc`, `//skillchainsredux`

It was called Skillchains up to 3.2 (see Install for moving over).

Shows the skillchain properties resonating on your target, the timer for the skillchain window,
and the weapon skills (and pet skills, SCH elements, BLU spells) that can continue the chain from
what you have equipped.

## The window

```
 .--------------------- SkillchainsRedux ---.
 | Go!                                5.8  |
 | [=========================            ] |
 | Step 2  Burning Blade                   |
 | Liquefaction  (Fire)                    |
 |-----------------------------------------|
 | Flat Blade      Lv.2  Fusion            |
 | Savage Blade    Lv.1  Scission          |
 '-----------------------------------------'
```

- **Frame** in the window style you picked in the game's config menu (change it in game and the
  window follows), in the game's own font.
- **Timer row:** red **Wait** while the chain can't be continued yet, green **Go!** while it can,
  blue **Burst** once the chain is closed. The gauge under it fills during Wait and drains during
  Go! and Burst, so you can see the window closing at a glance.
- **Your party's chains only:** chains made by people outside your party don't show. You, your party
  members (trusts too) and all of your pets count. If your party then continues an outsider's chain, it shows
  from the step it's really at. `//sc party off` shows everyone's again.
- **Step row:** the step and the skill that made it, with the name of whoever used it when it wasn't
  you (`Step 1  Fast Blade  (Bob)`).
- **Properties row:** what's resonating, then the burst elements in brackets (from step 2).
  `//sc color` colours every property and element (lv.3 rows' `Lv.` is gold either way).
- **Rows:** each skill that continues the chain, strongest first: name, level, the result.
- **Drag it** with the left mouse button anywhere on it; the spot is saved per character. Clicks
  on the window don't reach the game. `//sc lock` stops dragging.
- **Size:** drawn at the game's UI scale by default (on a 4K screen with a 1920-wide UI it's twice
  as big, like the game's own windows). `//sc scale one` draws 1:1 screen pixels, or give a
  number (`//sc scale 1.5`).
- **Hides** while you're dead, during cutscenes and NPC conversations (`//sc cutscene` turns those
  off, not the dead one), and when the target dies, the window closes or you zone. It comes back once
  you're raised.
- Text in the game font is ASCII only: anything else shows as `?`.
- The first time it loads, the window goes where your text box was.

**Text box:** used when the DLL is missing, when nui can't hook the game (a client update it
doesn't know yet; it says why in chat), while nui waits for the game at login, or after
`//sc ui text`. It's the original display, unchanged, with its settings in `data/settings.xml`.

## Sortie bosses

### Degei and Aita

These two bosses take the element of the TP move they used last and **absorb** it, so any skillchain
carrying that element heals them (and makes them stronger). SkillchainsRedux watches their moves and
puts a red warning at the top of the window while one of them is your target, even before anyone opens
a chain:

```
 .--------------------------------------- SkillchainsRedux ---.
 | Degei absorbs Fire  (Flaming Kick, weak to Water)          |
 | Don't make: Liquefaction, Fusion, Light                    |
 |------------------------------------------------------------|
 | Go!                                                   6.8  |
 | ...                                                        |
 | Burning Blade   Lv.1  Liquefaction  HEALS                  |
 '------------------------------------------------------------'
```

Any weapon skill on the list that would make one of those skillchains is dimmed and marked **HEALS**.

| His last move | Absorbs | Don't make | Weak to |
| --- | --- | --- | --- |
| Flaming Kick | Fire | Liquefaction, Fusion, Light | Water |
| Fulminous Smash | Thunder | Impaction, Fragmentation, Light | Earth |
| Eroding Flesh | Earth | Scission, Gravitation, Darkness | Wind |
| Icy Grasp | Ice | Induration, Distortion, Darkness | Fire |
| Flashflood | Water | Reverberation, Distortion, Darkness | Thunder |

Radiance and Umbra count as Light and Darkness. After Vivisection the warning goes away until his
next move. Only skillchains are checked: a weapon skill or spell that itself deals the absorbed
element heals him too, and the window doesn't know which those are.

You only see his moves when you're close enough for the game to send them, so after zoning in, or
coming from far away, the warning starts with his next move. `//sc absorb off` turns it all off;
`//sc test degei` shows it on a pretend chain, with a different move each loop.
`//sc absorb off` turns off every Sortie boss warning on this page.

Sources: BG-Wiki's Degei and Aita pages, and FFXIAH's Sortie weapon skill thread (topic 58847).

### Dhartok, Skomora, Triboulex, Gartell and Leshonn

These never want one kind of skillchain, whatever they're doing: they absorb its damage or get stronger
from it. While one of them is your target, any weapon skill on the list that would make one is dimmed and
marked **AVOID** (no lines on top for these):

| Boss | Avoid |
| --- | --- |
| Dhartok | Darkness (and Umbra), Distortion |
| Skomora, Triboulex | Darkness (and Umbra) |
| Gartell, Leshonn | Light (and Radiance) |

`//sc test dhartok` (or any of the five names) shows it on the test chain.

## Commands

    //sc color    -- colorize properties and elements

    //sc move     -- show the window (or text box) so you can drag it; again to finish.

    //sc save     -- save settings to current character.

    //sc save all -- save settings to all characters.

The following commands toggle the display information and are saved on a per job basis.

    //sc spell    -- sch immanence and blue magic spells.

    //sc pet      -- smn and bst pet skills.

    //sc weapon   -- weapon skills.

    //sc burst    -- magic burst elements.

    //sc props    -- skillchain properties currently active on target.

    //sc timer    -- skillchain window timer.

    //sc step     -- current weaponskill step information.

The window:

    //sc ui [nui|text]     -- how it's drawn now and nui's status line / switch (reloads)

    //sc scale ui|one|<n>  -- the game's window size (default), 1:1 pixels, or 0.5-4

    //sc lock / unlock     -- stop the window being dragged / allow it again

    //sc pos <x> <y>       -- move the window (UI units)

    //sc mouse ui|window   -- how mouse coordinates are read (ui by default; try window if
                              clicks land in the wrong place with a scaled UI)

    //sc cutscene          -- hide in cutscenes and NPC conversations on/off

    //sc party [on|off]    -- only chains your party makes (on by default; below)

Showing it:

    //sc hide / show / toggle  -- hide the display until //sc show (saved per character)

Testing:

    //sc test [<boss>]     -- test mode on/off (below); a Sortie boss's name adds its warning

    //sc absorb [on|off]   -- the Sortie boss warnings (on by default)

`//sc help` lists them all in game.

## Test mode

`//sc test` plays a pretend chain on a loop, so you can see the window (and place it, resize it,
try `//sc color`) without fighting anything. It needs no target. Each loop, about 20 seconds:

1. **Step 1:** your first weapon skill that has properties opens (red Wait, then green Go!), with
   the skills that can continue it listed below.
2. **Step 2:** the top skill on that list closes a level 1 or 2 chain, and the window shows what
   can follow it.
3. **Burst:** a closed Light chain, with the Burst timer and its elements.

It goes through the same display code as a real chain, so it checks the text box too
(`//sc ui text`). A real chain on your target isn't shown while it runs; `//sc test` again stops
it. It doesn't stay on after a reload.

## Nexus

SkillchainsRedux carries `nexus_client.lua` (from Nexus 1.1, unchanged), so when **Nexus** (the manager
for the nui addons) is loaded it reports in by itself: Nexus decides which window is drawn on top
where two overlap, and its panel can show, hide, lock and unlock SkillchainsRedux (`//sc show` / `hide`
/ `lock` / `unlock`). Nothing is sent anywhere while Nexus isn't loaded. Nexus talks to it as
`//skillchainsredux`, which is why that command exists. On nui's shared hook (Nexus's `//nx order`)
it's called `skillchainsrdx`: nui keeps 15 characters of a name. With the text box (no DLL, or `//sc ui text`)
Nexus can't see it. See Nexus's README.

## Install

1. Get it from [GitHub](https://github.com/Valdimar/SkillChainsRedux) (Code, Download ZIP). The folder
   inside is called `SkillChainsRedux-main`: rename it `SkillchainsRedux` and put it in
   `Windower4/addons/`. `libs/_skillchainsredux.dll` comes with it, already built.
2. In game: `//lua unload skillchains` if it's running, then `//lua load SkillchainsRedux`. Both
   answer `//sc`, so load only one of them.
3. To load it every time, change `lua load skillchains` to `lua load SkillchainsRedux` in
   `Windower4/scripts/init.txt`.

**Coming from Skillchains:** the first time it loads, SkillchainsRedux copies
`addons/Skillchains/data/settings.xml` (your toggles, text box and window spots), and says so in
chat. The old file isn't changed; once it's copied you can delete the `Skillchains` folder.
SkillchainsRedux has its own folder, so Windower's launcher, which ships a stock `skillchains`,
can't overwrite it.

**Updating:** unload it (`//lua unload skillchainsredux`: the game locks a loaded DLL), copy the new
files over the old ones, and load it again. Your `data/` folder is kept.

## Update check

A few seconds after you log in, SkillchainsRedux reads the version on GitHub and says in chat whether
yours is up to date (once per load). The check waits up to 3 seconds for GitHub, and the game pauses
while it waits.

## Building the DLL

Only needed if `plugin/` changes. nui is a C++ library, compiled into this addon's own DLL: no
installer, nothing shared with other addons. The source is in `plugin/`: `SkillchainsReduxModule.cpp`,
`exports.def`, `build.sh` / `build.bat`, and `plugin/nui/`, an unchanged copy of nui **1.3.1**
(`plugin/NUI-VERSION`, BSD 3-Clause, `plugin/NUI-LICENSE`). You need MinGW-w64 for **32-bit**
Windows (the game is 32-bit). If you built another nui addon's DLL, you already have it.

1. MSYS2: open **MSYS2 MINGW32** and run `pacman -S mingw-w64-i686-gcc` (once).
2. Unload the addon (`//lua unload skillchainsredux`): the game locks a loaded DLL.
3. Double-click `plugin/build.bat` (expects MSYS2 in `C:\msys64`; set `MSYS2_ROOT` otherwise), or in
   MSYS2 MINGW32 run `sh /c/path/to/Windower4/addons/SkillchainsRedux/plugin/build.sh`.
   On Linux or WSL: `sudo apt install g++-mingw-w64-i686`, then `sh plugin/build.sh`.

It prints `built ../libs/_skillchainsredux.dll`. Other nui addons can run at the same time: they share
one hook and one copy of the game's art.

## Files

- `SkillchainsRedux.lua`: the addon; the chain logic is Ivaar's, unchanged (his BSD notice is at
  the top).
- `skills.lua`: skill properties.
- `sc_nui.lua`: draws the window with nui.
- `sc_absorb.lua`: the Sortie bosses' warnings: Degei's and Aita's moves and what each absorbs, and the
  other bosses' fixed lists.
- `nexus_client.lua`: lets Nexus manage it (keep it, unchanged, when changing the addon).
- `update_check.lua`: the update check.
- `libs/_skillchainsredux.dll`, `plugin/`: the DLL and its source.
- `data/settings.xml`: settings: `ui` (nui or text), `hide_in_cutscene`, `party_only`, `shown`, `absorb`, and `nui`
  (`x`, `y`, `scale`, `mouse`, `lock`).

## Credits

- Author: Valdimar @ Phoenix.
- Original addon (Skillchains): Ivaar ([Ivaar/Skillchains](https://github.com/Ivaar/Skillchains)),
  BSD 3-Clause, notice kept at the top of `SkillchainsRedux.lua` and `skills.lua`; colour codes by
  Sammeh.
- Drawing: [nui](https://github.com/jintawk/nui) by jintawk (BSD 3-Clause, see
  `plugin/NUI-LICENSE`). The art it draws is read from your own game install; none of it ships
  with the addon.
