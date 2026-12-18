# Sentinel for Hailstone

**A calmer way to keep watch.** Sentinel turns the moments you care about into clear, personal alerts: low health, a fading buff, a lost pet, a dangerous cast, or a message you do not want to miss.

It is a standalone addon. Your custom DLL is not required.

![Sentinel alert library](docs/sentinel-preview.png)

Starter kits now use a compact, searchable list:

![Compact starter kits](docs/starter-kits.png)

## Get started

1. Open **Add-ons** on Hailstone's login screen.
2. Paste `https://github.com/fryguy503/hailstone-sentinel`, inspect the package, and install it.
3. Enter the world and load the plugin with `/plugin sentinel`.
4. Open **Sentinel alerts** from the game menu, or type `/sentinel`.
5. Choose **Starter kits**, customize an alert, and press **Preview** before saving.

Packages are available for **Windows x64**, **Linux x64**, and **macOS Apple Silicon (arm64, macOS 13.3 or newer)**, for Hailstone **0.7.0-beta or newer**. Version 1.0.3 supports the `hs` interface on current Hailstone and the original plugin bridge on 0.7.0 and 0.7.1. The addon manager chooses your platform automatically and verifies the signed release manifest. The Mac library uses an ad-hoc signature and ships without notarization. Use Hailstone's Plugins controls to keep the plugin enabled for your character.

## Make it yours

- **26 event types.** Health, mana, endurance, party and pet warnings, received buffs and debuffs, fading or missing buffs, nearby spawns, target casts, chat channels, custom text patterns, fizzles, resists, invisibility warnings, and timer thresholds.
- **A guided rule builder.** Choose a trigger, pick notification styles, and read a plain-language summary before saving.
- **A familiar, compact window.** Follows your active client theme and palette. Starter kits use a searchable list with details for the selected preset.
- **A searchable library.** Organize up to 128 alerts with categories, sections, subsections, and optional zone restrictions.
- **Timer bars.** Start named countdowns manually or with alert rules. Use a timer's remaining time to trigger another alert.
- **Notifications that fit the moment.** Colored banners in five sizes, local chat, five built-in chimes, custom WAV files, and platform speech.
- **A comfortable HUD.** Move the banner stack, lock it in place, or mute audio with Quiet mode. Master Pause stops automatic alerts while preserving your library.
- **Remembered window visibility.** Sentinel opens on first use, then keeps your last open or closed state through zoning and reloads.
- **Activity history.** Review the last 100 notifications, with previews clearly marked.
- **Reviewed sharing.** Export one rule or the library as text. Inspect incoming rules before adding them; imports always begin disabled.
- **Separate character settings.** Each server and character has its own library. Nothing is written to your game assets folder.

Sentinel only observes and notifies. It does not cast, target, move, send chat to other players, or change game mechanics. Its declared permissions are `read,commands,events,ui`.

## A few examples

| I want to know when… | Start with… |
| --- | --- |
| My health reaches 15% | Emergency heal |
| A group member reaches 35% health | Group emergency |
| My buff has 30 seconds left | Refresh a buff |
| I gain a beneficial effect | Buff received |
| A harmful effect lands on me | Debuff received |
| My pet disappears or charm breaks | Pet lost or charm broke |
| My target begins casting | Interrupt a spell |
| Someone sends me a tell | Never miss a tell |
| A chat line reports a large hit | Custom text pattern |

Percentage rules alert once when the threshold is reached. They rearm after recovery above the threshold plus three percentage points. A cooldown limits notifications; it does not repeat an alert while a condition remains true. Group members and targets are tracked independently. Logging in without a pet does not trigger a lost-pet warning.

For **I receive a buff** and **I receive a debuff**, leave **Exact spell name** empty to watch all effects of that kind, or enter one full spell name (ignoring letter case). The automatic message names the new effects; use `{L}` to include that description in custom messages or speech. Effects already present when you log in, zone, or enable a rule establish its starting state. Refreshing a timer or moving an effect between slots stays quiet. An effect can alert again after Sentinel observes it disappear and return. These events watch effects in your own buff/song slots; instant spells with no lasting effect are not included.

## Timer bars

Open `/sentinel`, choose **Timer bars**, then **+ New timer**. Give the timer a name, set a duration from 1 to 86,400 seconds, and pick one of eight starting colors. **Save & start** begins the countdown immediately. **Save timer** keeps it ready to start later. Each character can save up to 24 timers and start, restart, or stop them independently.

For a visible reminder, set a warning and a critical color in seconds remaining. A 90-second **Check respawn** timer could start cyan, turn yellow at 30 seconds, and turn red at 10 seconds. Each threshold starts at zero, which turns that color change off.

Set **Hide after finishing (seconds)** to 1 to 86,400 to auto-dismiss the bar after it reaches zero. Enter `0` to leave the finished bar visible until you dismiss it. Finish alerts still fire, and the saved timer can be started again.

With **Lock timer bars** cleared, drag a running bar by its title and resize it from the lower-right corner. Turn on **Group timer bars** to put active countdowns in one movable, resizable **Sentinel timers** pane. **Minimize** makes an individual countdown compact in either layout. In grouped mode, **Minimize pane** and **Expand pane** control the whole pane. Lock the overlays to let game clicks pass through them.

Each timer has its own **Opacity (%)** in the timer editor. In grouped mode, use **Pane background opacity (%)** and **Apply background opacity** to fade the background and title strip. Both controls range from 10% to 100%. Turn on **Hide pane background** for a fully transparent background and title strip. Timer rows keep their individual opacity settings.

The grouped pane opens with its title and timer count visible. Turn on **Hide pane title bar** to leave just the timer rows. With the layout unlocked, drag the pane by its body. Use **Minimize pane** and **Expand pane** from the **Timer bars** tab.

Timer definitions and layout mode are saved per server and character, along with separate position, size, and minimized settings for individual bars and the grouped pane. Running countdowns continue when you zone on the same character. Switching characters or reloading the plugin clears the running countdowns. **Master Pause** pauses automatic rules and the timers they would start. You can still start timers by hand, and active timers keep counting.

### Start a timer from chat and get an alert when it ends

1. Save a 90-second timer named **Gate check** in **Timer bars**.
2. In **My alerts** → **+ New alert**, choose **Chat matches a pattern** and enter `*the gate has opened*` as the **Full-line wildcard pattern**. Select **Gate check** under **Start or restart a timer**. The timer can be the only result or run alongside your other notifications.
3. Create another alert with **A timer bar reaches its threshold**. Select **Gate check** under **Timer bar** and enter `0` for **Seconds remaining** to fire when it ends. Turn on **Play a sound** and **Chat message**, with your own message such as `Check the gate again.` You can also show a banner or use speech. Set a positive threshold, such as `10`, for an earlier warning.

Imported rules start disabled and need their timer selections set again on the destination character. Deleting a timer disables the rules that reference it so you can choose a replacement. Sentinel rejects rule chains that would start timers in a loop.

## Text patterns and messages

Chat patterns match the **whole line**, ignoring ASCII letter case. Add `*` around text to find it anywhere.

| Pattern | Meaning |
| --- | --- |
| `*rampage*` | Any line containing rampage |
| `{S1} hits {C} for {N1>=1000} points of damage.` | Capture the attacker and damage, only for hits of 1,000 or more |
| `*{S1} tells you, '{S2}'` | Capture text from a tell-shaped line |

`*` matches any text, `?` matches one character, `{S1}` captures text, and `{N1}` captures a number. Numeric captures accept `=`, `!=`, `<`, `<=`, `>`, and `>=` comparisons, signed numbers, decimals, and comma separators.

In messages or speech, use `{C}` for your character, `{L}` for the matching line or state description, `{COUNTER}` for the rule's firing count, and captures such as `{S1}` and `{N1}`. Leave the message empty for an automatic description.

## Sounds, speech, and sharing

Place custom WAV files in **Sounds beside your character's Sentinel `config.json`**, then click **Rescan sounds**. Settings & help shows the exact settings path. Supported WAVs are PCM 16-bit, mono or stereo, 8–96 kHz, at most 30 seconds and 16 MiB. An unreadable WAV falls back to a built-in tone. Each rule has its own volume.

Chimes and custom WAV playback work on all three platforms. Windows uses its native audio APIs; Linux and macOS use the bundled miniaudio backend with the system's output device. Audio availability reflects whether an output device can be opened.

Speech uses installed system voices on Windows and macOS, with adjustable volume, rate, and optional separate wording. Linux speech is optional: install `espeak-ng` (or `espeak`) with your distribution's package manager. The default voice is the utility's default; Alternate uses its English `en+f3` variant. Linux invokes the utility directly without a shell and stops only its own speech process when an alert is cancelled. Missing speech support leaves the other notification outputs available.

In **Share & import**, select export text and use Ctrl+C. Paste a shared collection with Ctrl+V, choose **Review import**, and add the reviewed alerts. Enable each imported rule after checking it. Sharing uses ordinary text and does not require Bastion's server-specific raid-sharing protocol. Imports contain data only and cannot run commands or code.

Existing DLL users can convert a **copy** of their Citadel character INI with [the migration tool](tools/convert_legacy.py), then review its JSON through Share & import:

```powershell
python tools/convert_legacy.py path/to/CitadelCharacter.ini --out sentinel-import.json
```

## Commands

| Command | Action |
| --- | --- |
| `/sentinel` | Open Sentinel |
| `/sentinel on`, `off`, `toggle` | Control all automatic alerts |
| `/sentinel hide` | Close the library |
| `/sentinel list` | List your alerts and their numbers |
| `/sentinel test 2` | Preview alert number 2 |

## Optional Lifeline notifications

With Sentinel 1.0.3 or later loaded, open **Alerts** in a compatible Lifeline build and turn on **Use Sentinel when available** to see your turn, heal deadlines, missed turns, backup and emergency calls, incoming hotkeys and team readiness. Pick banners alone or add a chime or speech. **Quiet mode** silences audio. **Master Pause** stops these notifications, including Lifeline’s service preview. Notifications stop while zoning, while dead or while waiting for a character profile. Missed cues never replay on resume.

With Sentinel 1.0.4 and Lifeline 0.7.0, you can also enable ready checks and cover replies in **/lifeline alerts**. The opener sees who declined a check. The backup sees who needs cover. Everyone else sees who accepted. A request leaves the original healer responsible until the backup accepts.

The service shows two-second local banners and records them in Sentinel history. It keeps your saved alerts and timers unchanged. All notifications stay on this client. The service sends no game chat and never casts. If you previously enabled chat-pattern alerts for the same events, disable those rules to avoid duplicate reminders.

For integration, Lifeline reads `SentinelNotify.Status` and sends a local command only for `v1:ready`. Other responses are `v1:paused` and `v1:unavailable`. An absent result can indicate an older build, an unloaded plugin or restricted TLO access. Sentinel 1.0.2 and earlier lack this service.

The command format is `/sentinel notify lifeline <event> <style> <subject>`. The event is `turn`, `due`, `missed`, `cover`, `sos`, `offer`, `ready`, `check`, `declined`, `requested`, `confirmed` or `test`. Choose `banner`, `chime` or `voice`. Use a character name of 1–32 ASCII letters, or `-` for no name. Use `/sentinel notify lifeline test banner -` for a preview. Only the preview is marked as a test. The service drops repeats of each event within one second and allows at most four notifications per rolling second. The command accepts no free-form message text.

## Compatibility and validation

The addon has automated rule, SDK adapter, persistence, import, audio-data, speech-process, and UI checks, plus rendered UI verification. CI builds and tests native Windows x64, Linux x64, and macOS arm64 packages. **Live gameplay and audible output acceptance on actual Linux and Mac systems are still needed.**

Sentinel uses information the server supplies. Other players' mana may be unavailable; absent readings are ignored. Group checks cover members present in your zone. Target casts and buff arrivals are sampled every 100 ms, so changes entirely between samples may be missed. Unknown spell types and incomplete buff readings are ignored. Channel alerts recognize the standard English chat envelopes because Hailstone 0.7 passes RGB rather than channel metadata to native chat callbacks. Custom patterns can be used for localized text.

The DLL's binary raid-sharing packets and INI files are not read automatically. The migration tool creates a portable import and leaves the source untouched. Settings that cannot be read are preserved and reported instead of overwritten.

For building, packaging, testing, and architecture, see [Building](docs/BUILDING.md) and [Validation](docs/VALIDATION.md). MIT licensed; dependency notices are in [THIRD_PARTY.md](THIRD_PARTY.md).
