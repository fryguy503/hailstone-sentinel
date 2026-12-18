# Changelog

## 1.0.4

- Add optional Lifeline alerts for a ready check, a healer who answers Not ready, a request to cover one turn and confirmation that the backup accepted.

## 1.0.3

- Let Lifeline request local healing alerts through Sentinel. Turn on the integration in Lifeline and choose banners, chimes or speech. Sentinel respects Master Pause and Quiet mode.

## 1.0.2

- Restore the manager, timers and alert overlays in Modern and Gamepad after Hailstone removed the `eq` global. Both interfaces now use `hs` and retain support for clients before 0.7.2.

## 1.0.1

- Share a lightweight visibility check between the manager and HUD and reuse their data between changes. This cuts idle UI time and Lua allocations in Modern and Gamepad.
- Keep active banners and timers updating from their deadlines. Skip buff reads when no active rule needs them and avoid repeated character settings directory lookups.

## 1.0.0

- Publish Sentinel's first full release for Windows x64, Linux x64, and macOS Apple Silicon with a signed Hailstone add-on manifest.

## 1.0.0-preview.8

- Declare `Me`, `Spawn`, and `Spell` as optional TLOs for Server Management review. Sentinel can run without any TLO grants.

## 1.0.0-preview.7

- Split grouped timer pane background opacity from each timer row's opacity. **Pane background opacity (%)** fades the background and title strip.
- Add **Hide pane background** to make the grouped pane background and title strip fully transparent. Existing pane opacity values carry forward. Background hiding starts off.
- Add **Hide pane title bar** to remove the grouped pane title and timer count, leaving the timer rows. Drag the pane by its body with the layout unlocked.
- Add **Hide after finishing (seconds)** to auto-dismiss a finished bar after a per-timer delay. Finish alerts still fire, and the saved timer can be started again.

## 1.0.0-preview.6

- Add **Timer bars** to Modern and Gamepad. Save up to 24 named timers per character, each lasting 1 to 86,400 seconds, and start, restart, or stop them manually.
- Move, resize, and minimize individual countdown overlays or group them in one movable, resizable, collapsible pane. Lock the overlays to let game clicks pass through.
- Choose a starting color and optional warning and critical colors based on seconds remaining. Adjust each timer's opacity and the grouped pane's opacity from 10% to 100%.
- Add **Start or restart a timer** as an alert result, with support for timer-only rules and combinations with the existing outputs.
- Add **A timer bar reaches its threshold** as an alert event. Set the seconds remaining to `0` to alert when the selected timer ends.
- Save timer definitions and layout mode per server and character, with separate position and size settings for individual bars and the grouped pane. Active countdowns continue across zoning and Master Pause, and reset when switching characters or reloading Sentinel. Master Pause suppresses automatic rules, including their timer starts.
- Clear timer selections on imports for re-selection, disable linked rules when a timer is deleted, and reject timer rule loops.

## 1.0.0-preview.5

- Add **I receive a buff** and **I receive a debuff** events, with an optional exact spell-name filter and starter presets.
- Include new effect names in automatic messages and `{L}` templates; summarize multiple arrivals in one notification per rule.
- Keep existing effects quiet on login, zoning, enabling or editing a rule, and timer refreshes. Reapplication alerts after an observed absence; cooldown-suppressed arrivals are not replayed.
- Ignore unknown spell types and incomplete buff reads. Use stable SDK slot reads across client revisions.
- Keep native Windows x64, Linux x64, and macOS Apple Silicon packages.

## 1.0.0-preview.4

- Add native Linux x64 and macOS Apple Silicon addon packages alongside Windows x64.
- Support built-in tones and custom WAV playback on Linux and Mac, native Mac speech, and optional Linux speech through espeak-ng/espeak.
- Build/test all three platforms in CI and publish one manifest that selects the matching package.
- Verify and ad-hoc sign the arm64 Mac library. Preserve existing alert settings and remembered window visibility.

## 1.0.0-preview.3

- Open Sentinel on first use, then remember the last open or closed state across zoning, plugin reloads, restarts, and character changes.
- Save window visibility separately from character alert libraries, including when closing before creating any alerts.

## 1.0.0-preview.2

- Follow the active client theme in Modern and Gamepad, including live palette changes.
- Replace tall starter cards with a searchable, category-filtered list and a selected preset detail pane.
- Reduce the default window size, header, spacing, and control padding while preserving resizing and UI scaling.

## 1.0.0-preview.1

- First standalone Hailstone addon, independent of the custom DLL.
- 23 trigger types, starter presets, guided editor, searchable library, activity history, and reviewed sharing.
- Adjustable banners, Windows tones/WAV audio and speech, Quiet mode, and master pause.
- Character-specific settings, bounded matching, safe imports, and legacy INI conversion.
- Modern and Gamepad UI-pack windows; Windows x64 preview package.
- Automated core, native-adapter, migration, packaging, and UI checks. Live gameplay and audio acceptance remain pending.
