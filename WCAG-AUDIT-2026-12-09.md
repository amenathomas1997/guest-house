# Guest House WCAG 2.2 audit at Level AAA, December 9, 2026

Audit of `8868d2a`, version 0.4.64 (84), against every WCAG 2.2 success criterion at Levels A, AA and AAA, applied to a native Mac app as WCAG2ICT describes. Two reviewers read the code: one every window, sheet, alert, menu and control; one every word the app shows or speaks, the release notes, and the README, tester guide and roadmap. The app's own checker (`Tools/audit-accessibility.sh`) was also run on the 0.4.64 build, in light and dark mode. Contrast figures in the reviewers' sections are worked out from macOS's system colours, not measured.

**Status: every finding fixed on `next`, uncommitted, the same day, except W12, which waits for a decision, and the parts listed under "Left". What only a person can judge is listed under "For a person to check".**

**The checker's run before the fixes (measured):** 32 screens, 0 errors, 7 warnings, the same in light and dark. All seven are the machine list's column headers (Name, Status, System, Cores, Memory, Disk, Drive): Tab skips them, as it does in every Mac table; VoiceOver reaches them. One note: no heading reports a level, which SwiftUI on macOS does not pass on.

**Windows and controls:** 87 criteria: 31 pass, 9 fail (1.4.2, 2.5.3, 3.3.2 at A; 1.4.3 at AA; 1.4.6, 1.4.8, 2.2.4, 3.1.3, 3.1.4 at AAA), 18 partly, 23 not applicable, 5 need a person (reading order and the focus ring), 1 obsolete (4.1.1). 20 findings, F1 to F20, and 3 advisories.

**Words and documents:** 539 spoken lines, 42 alerts, 303 on-screen texts, 355 control titles and three documents read. 15 findings, W1 to W15 (numbered 1 to 15 in that section).

**How the findings were fixed** (each site carries a dated comment naming its finding, such as `WCAG audit F3 (1.4.2)`):

Windows and controls:

- **F1, F2 (1.4.3, 1.4.6).** No small grey text is left: explanations are callout size in the text colour. Errors read "Error: …" beside a warning symbol and successes beside a tick, the words in the text colour; red and green are never the only sign.
- **F3 (1.4.2).** Stop Speaking (Command-Option-Shift-X), a speech volume slider and Play sounds, in Settings, General. Stop Speaking stops Guest House's own voice and drops the lines waiting behind it; a failure waiting its turn with VoiceOver is kept. What VoiceOver is already saying stops with VoiceOver's own Control key.
- **F4, F5 (3.3.2).** Limits and consequences that were only VoiceOver hints are shown under their controls, and pop-ups and the slider have visible labels.
- **F6 (2.5.3).** Every spoken name begins with the button's visible words ("Send File to Windows 11").
- **F7 (4.1.3).** The list's Status area shows the last message; the Recent Messages window (Window menu, Command-Shift-J) keeps the last 100; each Settings sheet has a status line. Text read off a machine's screen is named in the list, not shown there.
- **F8 (2.4.7).** The machine window's bar says where the keyboard is, and a frame shows round the screen while the machine has it. The frame is drawn over the screen's outer four points: the screen keeps its exact size.
- **F9 (2.2.4).** Speak progress automatically, and Hold notices that can wait until I ask, with Say Held Messages (Command-Option-Shift-N). A failure is never held.
- **F10 (1.4.4, 1.4.8, 1.4.10).** A Text size setting, 100 to 200 percent, for every window (SwiftUI's own setting does nothing on macOS, measured, so fonts go through `AVM/TextSize.swift`). Settings, What's New, the Tour and Permissions resize; the list's smallest width is 480, not 760; a sheet too tall for the screen scrolls with its buttons in view.
- **F11 (1.4.8).** Explanations are about 80 characters wide with more room between lines. Partly: colours and justification follow macOS, and Guest House adds no controls of its own for them.
- **F12 (1.3.1, 2.4.10).** Visual headings are headings. Their levels are a limit of the platform: SwiftUI on macOS does not pass a heading's level to VoiceOver.
- **F13 (3.1.1).** On a Mac whose language is not English, Guest House's own voice is given an English voice.
- **F14 (1.3.5).** A person's full name is marked as one. The machine account's user name and password are, on purpose, not: marked, macOS offers the user's real saved passwords for an account that is kept only encoded, in a pop-up that takes VoiceOver's focus.
- **F15 (1.4.1).** The chosen Settings category has a bold title and a bar, not only a tint.
- **F16 (2.1.1, 2.5.6).** A pointer's way back to the Mac: push against the top edge of the machine's screen and keep pushing for a second and a half. Off for a machine using 3D graphics or a relative pointer, and it has a switch in Settings, Keyboard. The bar can be hidden while the keyboard is in the machine, and takes no clicks meant for the machine.
- **F17 (4.1.2).** The machine's screen has a name and a role for VoiceOver.
- **F18 (2.5.5, 2.5.8).** Table rows are 44 points at the least and as tall as their wrapped words.
- **F19 (3.1.3, 3.1.4).** Help, Words Guest House Uses: 47 entries with a search field; technical names in the windows are reworded or explained.
- **F20 (3.3.1, 3.3.6).** Show the password in the wizard, macOS setup and the Reinstall Windows alert, which compares the two passwords before it closes. Smart quotes and dashes are off inside Guest House, so a password is kept as typed.
- **A1, A2, A3.** "Shut Down", never "Stop", for a machine's normal end; Cancel Download asks first; a quarter second between the enter or leave sound and the words.
- **Hand check H4 (2.1.1, 2.1.3).** Pause, Resume, Save, Shut Down and Force Stop are in the Virtual Machine menu.

Words and documents:

- **W1, W2, W3.** Recent Messages, Say Last Message Again (Command-Option-Shift-A), Say Held Messages and Stop Speaking, from inside a machine too. A line VoiceOver's script would not take is posted to VoiceOver when Guest House is in front, so it reaches braille.
- **W4 (3.3.1, 3.3.3).** About 140 failure lines reworded: raw QEMU, qemu-img and system text goes to the diagnostic log, and the line says what happened and one next step. The review then corrected those that gave the wrong step.
- **W5, W6 (3.2.4).** The documents match the app again, and one thing has one name: Shut Down, the Virtual Machines list, Save a Restore Point, Enter macOS.
- **W7 (3.1.5).** README from reading grade 9.1 to 6.1, the guide from 7.0 to 5.7.
- **W8 (3.1.3, 3.1.4).** Glossaries in both documents and in the app.
- **W9 (3.1.6).** Key names are written with hyphens and said with spaces, in one place (`Announcer.spokenForm`), so VoiceOver with punctuation at All never says "dash" inside one; about 29 other lines reworded.
- **W10, W11.** What's New has headings and reads item by item; the documents have real headings; the update feed's title names Guest House.
- **W13, W15.** No instruction leans on position; the repair alert says what the command it types will do.
- **W14 (3.2.6, 3.3.5).** One wording everywhere: "choose Help, then Report a Problem". Help has the Guest House Guide, inside the app.

**The review of the fixes:** five reviewers read the whole change. The findings that touched this audit's work, all fixed: the frame first made every machine's screen 12 points smaller each way, which softens the picture and can change the guest's resolution, so it became an overlay; the pointer's way back could fire in a game; marked user name and password fields invited macOS to offer real passwords; the "Last message" line put text read off a machine's screen on show; sheets were always in a scroll area, one more step with VoiceOver on every sheet, and are now in one only when too tall; the tab order in the Reinstall alert; and several status lines that stayed wrong.

**Verified:** 2026-12-09, on the build that was released.
- The accessibility checker, with three new windows added to it (Recent Messages, Words Guest House Uses, Guest House Guide): 35 screens, no errors, seven warnings (the list's column headers), the same in light and in dark, with a picture of each screen kept. The guide's window holds 2,195 elements and has none.
- Unit tests: 249 run, none failed, one skipped. Among them: key names are said with spaces and other hyphens stay; the shown last message is short and names screen text without showing it; Stop Speaking keeps the failures not yet begun.
- Live jobs: all sixteen passed on the build before the last four fixes; on the released build the first seven passed and the run was then stopped, to publish.
- What a person hears, sees and feels was not checked by a person: the list follows.

**For a person to check** (nothing here could be judged without eyes, ears, VoiceOver or a braille display):
- By VoiceOver and braille: Recent Messages and What's New read row by row; VO-Command-H lands on the new headings; restore point rows, now groups, are no slower to read; each shown rule and hint is heard once, not twice; the hidden bar is still reachable; the machine screen's new name adds no noise on entering.
- By ear: Stop Speaking in the middle of Read Screen; the volume slider; "Entering Windows" clear of its sound; hyphenated key names said as keys.
- By eye: every window at each text size, 100 to 200 percent, light, dark and Increase Contrast; the list at 480 points wide; the frame and the bar over light and dark screens; the Settings category bar.
- By pointer: the way back fires after a second and a half of pushing, and not on a flick or a drag.
- By keyboard without VoiceOver: Tab round the Reinstall alert before and after Show the password.
- The audit's own hand checks H1 to H16 other than H4: reading order, the focus ring, and the rest, as listed in Part 1.

**Fixed after the first write-up, the same day** (the things first listed as left):
- **W12 (2.2.1).** The warning before Guest House makes a slow machine shut down is now 30 seconds, not 15, and says how to get more: enter the machine. The count stops for as long as the keyboard is in the machine, and a new 30 seconds is said and counted when the person comes back out, as often as they like.
- **F5.** The last pop-up without a name on screen has one: Sound smoothness.
- **F3.** Stop Speaking no longer drops a failure waiting behind Guest House's own voice: it stops the line being said, and the failures not yet begun are said after it.
- **W14.** The guide is inside the app. Help, Guest House Guide opens it in a window of its own, headings as headings and each paragraph a row, with no internet.

**Left:**
- **F14 (1.3.5).** By decision, above.
- **F12.** Heading levels: a limit of SwiftUI on macOS.
- **The checker's seven warnings:** the list's column headers can't take keyboard focus. They do nothing (no sorting, no reordering), so nothing is offered only through them.
- **Not run in a live machine:** the new shut-down warning needs a Windows that is asking whether to save; its counting was read, not run.

---

# Part 1: windows and controls


Repository `accessible-virtual-machine`, branch `next`, HEAD 8868d2a. Audited 2026-12-09 by reading the source only: nothing was built or run, so every result is from code. WCAG is applied to a native app as WCAG2ICT does (window for page, macOS and its assistive features for user agent).

Line numbers are those of the source files at this commit.

**How to read the results.** "Pass" means the code shows the criterion is met, sometimes with a named hand check. "Cannot tell" means only a person at the running app can decide. Contrast ratios are worked out from macOS's published system colour values against the standard window backgrounds (light #ECECEC and white, dark #323232 and #1E1E1E); sheets and materials shift these a little, so the hand checks ask for a measurement.

**What the repo's own checker already covers** (`AVM/AccessibilityAudit.swift`): missing or duplicate control names, unlabelled images, promised headings, repeated labels, placeholder-only field names and focusability, on the dashboard, Setup Wizard, both Settings, Guest House Settings, the download sheets, Reclaim, Attach USB, Permissions and What's New (lines 335-395). It does not open the Tour, Bluetooth Devices, Return Devices, Install Apps, the machine windows, the Windows-app stand-in, any alert, the menu bar or the menu-bar item, and it cannot judge colour, size, wording, speech, timing or Tab order. The findings below are almost all in that second group.

### Counts

| Level | Pass | Fail | Partly | Not applicable | Cannot tell | Obsolete | Total |
|---|---|---|---|---|---|---|---|
| A | 16 | 3 | 4 | 6 | 2 | 1 | 32 |
| AA | 7 | 1 | 7 | 8 | 1 | 0 | 24 |
| AAA | 8 | 5 | 7 | 9 | 2 | 0 | 31 |

Nine criteria fail outright: 1.4.2, 2.5.3, 3.3.2 (A); 1.4.3 (AA); 1.4.6, 1.4.8, 2.2.4, 3.1.3, 3.1.4 (AAA).

### (a) Every success criterion

| SC | Name | Level | Result | Notes |
|---|---|---|---|---|
| 1.1.1 | Non-text Content | A | Partly | F17; tones always come with speech; symbols have text beside them |
| 1.2.1 | Audio-only and Video-only (Prerecorded) | A | Not applicable | No prerecorded audio or video in the app |
| 1.2.2 | Captions (Prerecorded) | A | Not applicable | No media |
| 1.2.3 | Audio Description or Media Alternative | A | Not applicable | No media |
| 1.2.4 | Captions (Live) | AA | Not applicable | No media |
| 1.2.5 | Audio Description (Prerecorded) | AA | Not applicable | No media |
| 1.2.6 | Sign Language (Prerecorded) | AAA | Not applicable | No media |
| 1.2.7 | Extended Audio Description | AAA | Not applicable | No media |
| 1.2.8 | Media Alternative (Prerecorded) | AAA | Not applicable | No media |
| 1.2.9 | Audio-only (Live) | AAA | Not applicable | No live audio content; synthesized speech of UI text is not media (but see F7) |
| 1.3.1 | Info and Relationships | A | Partly | F5, F12 |
| 1.3.2 | Meaningful Sequence | A | Cannot tell | Hand check H3: reading order of the dashboard's wrapped controls and of each sheet |
| 1.3.3 | Sensory Characteristics | A | Pass | Rising/falling tones are doubled by "Entering ..." speech; "above/below" follow reading order |
| 1.3.4 | Orientation | AA | Not applicable | Desktop windows; no orientation lock |
| 1.3.5 | Identify Input Purpose | AA | Partly | F14 |
| 1.3.6 | Identify Purpose | AAA | Not applicable | WCAG2ICT: markup languages only |
| 1.4.1 | Use of Color | A | Pass | Red/green text always carries the meaning in its words; table warning cell says "not connected" |
| 1.4.2 | Audio Control | A | Fail | F3 |
| 1.4.3 | Contrast (Minimum) | AA | Fail | F1, F2 |
| 1.4.4 | Resize Text | AA | Partly | F10 |
| 1.4.5 | Images of Text | AA | Pass | None found (the guest's screen is the guest's content) |
| 1.4.6 | Contrast (Enhanced) | AAA | Fail | F1, F2 |
| 1.4.7 | Low or No Background Audio | AAA | Not applicable | No prerecorded speech; note the tone starts with the speech (Announcer.swift 435-441) |
| 1.4.8 | Visual Presentation | AAA | Fail | F11 |
| 1.4.9 | Images of Text (No Exception) | AAA | Pass | None found |
| 1.4.10 | Reflow | AA | Partly | F10 |
| 1.4.11 | Non-text Contrast | AA | Partly | F15 |
| 1.4.12 | Text Spacing | AA | Not applicable | WCAG2ICT: markup languages only |
| 1.4.13 | Content on Hover or Focus | AA | Not applicable | No .help tooltips, popovers or hover content anywhere in the code |
| 2.1.1 | Keyboard | A | Pass | Every action has a button, menu command or key; hand check H4 (Tab needs macOS "Keyboard navigation") |
| 2.1.2 | No Keyboard Trap | A | Pass | Control-Command-Escape, spoken at first entry, shown in the overlay and the dashboard; hand check H5 |
| 2.1.3 | Keyboard (No Exception) | AAA | Pass | As 2.1.1; nothing needs a pointer path. Hand check H4 |
| 2.1.4 | Character Key Shortcuts | A | Pass | Every shortcut has Command or Control; Return in the table needs focus |
| 2.2.1 | Timing Adjustable | A | Pass | No time limit on the user found; alerts never time out |
| 2.2.2 | Pause, Stop, Hide | A | Pass | Only progress spinners and status text that must update; no other motion |
| 2.2.3 | No Timing | AAA | Pass | No timed interaction found |
| 2.2.4 | Interruptions | AAA | Fail | F9 |
| 2.2.5 | Re-authenticating | AAA | Not applicable | No authenticated session |
| 2.2.6 | Timeouts | AAA | Not applicable | No inactivity timeout |
| 2.3.1 | Three Flashes or Below Threshold | A | Pass | No flashing in the app's own UI (the guest's screen is the guest's content) |
| 2.3.2 | Three Flashes | AAA | Pass | As 2.3.1 |
| 2.3.3 | Animation from Interactions | AAA | Pass | No withAnimation, .animation or .transition in the code; only system sheet motion, which follows Reduce Motion |
| 2.4.1 | Bypass Blocks | A | Not applicable | WCAG2ICT: sets of pages; headings and Command-1..5 serve the purpose |
| 2.4.2 | Page Titled | A | Pass | Windows titled (machine name, Tour, Permissions, What's New); sheets open with a title heading. Hand check H6 |
| 2.4.3 | Focus Order | A | Cannot tell | Hand check H3: the audit tool cannot press Tab |
| 2.4.4 | Link Purpose (In Context) | A | Pass | Buttons name their target; the two web buttons say where they go |
| 2.4.5 | Multiple Ways | AA | Not applicable | WCAG2ICT: sets of pages |
| 2.4.6 | Headings and Labels | AA | Partly | F5 |
| 2.4.7 | Focus Visible | AA | Partly | F8 |
| 2.4.8 | Location | AAA | Not applicable | WCAG2ICT: sets of pages (Settings and Tour headings do say where you are) |
| 2.4.9 | Link Purpose (Link Only) | AAA | Pass | Accessible names carry the machine or device name; "Look Again" for keyboards (SettingsView 997) relies on its hint |
| 2.4.10 | Section Headings | AAA | Partly | F12 |
| 2.4.11 | Focus Not Obscured (Minimum) | AA | Cannot tell | Hand check H7 |
| 2.4.12 | Focus Not Obscured (Enhanced) | AAA | Cannot tell | Hand check H7 |
| 2.4.13 | Focus Appearance | AAA | Cannot tell | System focus ring; hand check H7 (measure ring thickness and contrast, light and dark) |
| 2.5.1 | Pointer Gestures | A | Pass | No path or multi-point gesture in the app's own UI |
| 2.5.2 | Pointer Cancellation | A | Pass | Standard controls act on release; the machine's screen must pass presses through |
| 2.5.3 | Label in Name | A | Fail | F6 |
| 2.5.4 | Motion Actuation | A | Not applicable | No motion input |
| 2.5.5 | Target Size (Enhanced) | AAA | Partly | F18 |
| 2.5.6 | Concurrent Input Mechanisms | AAA | Partly | F16 |
| 2.5.7 | Dragging Movements | AA | Pass | No drag-only action; slider takes clicks and arrow keys; columns cannot be reordered |
| 2.5.8 | Target Size (Minimum) | AA | Pass | Table rows 24 pt; other controls are system-sized with 6-16 pt gaps. Hand check H8 |
| 3.1.1 | Language of Page | A | Partly | F13 |
| 3.1.2 | Language of Parts | AA | Pass | One language throughout; region names come localized from macOS |
| 3.1.3 | Unusual Words | AAA | Fail | F19 |
| 3.1.4 | Abbreviations | AAA | Fail | F19 |
| 3.1.5 | Reading Level | AAA | Partly | F19 |
| 3.1.6 | Pronunciation | AAA | Pass | No word whose meaning depends on pronunciation found |
| 3.2.1 | On Focus | A | Pass | Nothing changes context on focus |
| 3.2.2 | On Input | A | Pass | Pickers and toggles change values only; a table selection changes the controls shown below it, not the window |
| 3.2.3 | Consistent Navigation | AA | Not applicable | WCAG2ICT: sets of pages (category bar is the same in both Settings) |
| 3.2.4 | Consistent Identification | AA | Not applicable | WCAG2ICT: sets of pages; but see advisory A1 (Stop / Shut Down) |
| 3.2.5 | Change on Request | AAA | Partly | F9 |
| 3.2.6 | Consistent Help | A | Not applicable | WCAG2ICT: sets of pages; the Help menu is the same from every window |
| 3.3.1 | Error Identification | A | Partly | F7, F20 |
| 3.3.2 | Labels or Instructions | A | Fail | F4, F5 |
| 3.3.3 | Error Suggestion | AA | Pass | Errors use "Reason: ... Next: ..." throughout; raw tool text in two places (F19) |
| 3.3.4 | Error Prevention (Legal, Financial, Data) | AA | Pass | Delete, permanent delete, restore, reinstall, delete restore point, force stop, reset, remove app, discard saved session: all ask first; delete goes to the Trash; restore keeps an undo point by default |
| 3.3.5 | Help | AAA | Partly | F4 |
| 3.3.6 | Error Prevention (All) | AAA | Partly | F20 |
| 3.3.7 | Redundant Entry | A | Pass | Region, keyboard, time zone, names pre-filled from the Mac; only passwords are typed twice |
| 3.3.8 | Accessible Authentication (Minimum) | AA | Pass | The app has no sign-in; password and key fields are standard fields that take paste. Hand check H9 |
| 3.3.9 | Accessible Authentication (Enhanced) | AAA | Pass | As 3.3.8 |
| 4.1.1 | Parsing | A | Obsolete | Removed in WCAG 2.2 |
| 4.1.2 | Name, Role, Value | A | Pass | All controls read have a name and a standard role; alert accessory fields are labelled. Hand check H1, H2 for what the audit tool cannot open |
| 4.1.3 | Status Messages | AA | Partly | F7 |
### (b) Findings, most serious first

#### F1. Explanatory text is small and grey: about 3.8:1 in light mode
- **Criteria:** 1.4.3 Contrast (Minimum), AA; 1.4.6 Contrast (Enhanced), AAA.
- **Where:** every `.font(.caption)` + `.foregroundStyle(.secondary)` pair, about 60 of them. Examples: `views/SettingsView.swift` 355-360, 422-423, 439-440, 476-478, 532-534, 570-572, 595-596, 652-653, 871-873, 967-969, 1041-1043, 1405-1408, 1578-1580; `views/SetupView.swift` 316-318, 322, 326, 370, 465, 530-532, 565-567, 600-602, 672-674, 726-728; `AVM/MacSetupView.swift` 44-46, 101-103, 123-125, 400-401 and on; `views/ContentView.swift` 463-465, 550-552; `views/LinuxISODownload.swift` 456-457, 470-472; `views/ISODownloadView.swift` 46-47, 126-127; `AVM/Permissions.swift` 278-280; `views/VMView.swift` 615-617.
- **What is wrong:** the secondary label colour is black at 50% in light mode and white at 55% in dark. On the window background that is 3.84:1 (3.98:1 on white) in light mode and 5.07:1 to 5.91:1 in dark. The text is 10 pt caption, so the 4.5:1 limit applies: it fails AA in light mode and AAA (7:1) in both. This is where the app explains what each setting does, including warnings such as "don't turn this on for a machine you rely on" (SettingsView 570). In the machine window (VMView 615-617) the same grey sits on a translucent material over the guest's screen, so its contrast depends on what Windows is showing.
- **Who:** low-vision users reading with their eyes or with Zoom; anyone on a dim or glossy screen.
- **Smallest fix:** drop `.foregroundStyle(.secondary)` from text that carries information, as `views/AppPreferencesView.swift` already does (callout, primary colour, 13.2:1). Raising caption to `.callout` (12 pt) at the same time helps F10.

#### F2. Red error text and green "saved" text are too faint
- **Criteria:** 1.4.3, AA; 1.4.6, AAA.
- **Where:** `.foregroundStyle(.red)`: `views/SettingsView.swift` 214, `views/SetupView.swift` 374, `views/ContentView.swift` 465 and 490, `views/LinuxISODownload.swift` 511, `views/ISODownloadView.swift` 87 and 177; `.systemRed` in the machine table, `views/ContentView.swift` 1391. `.foregroundStyle(.green)`: `views/SettingsView.swift` 206.
- **What is wrong:** system red on the light window background is 3.00:1 (3.55:1 on white); in dark mode 3.76:1 to 4.89:1. System green in light mode is 1.80:1 (2.12:1 on white). All are body-size text, so all fail 4.5:1 in light mode; red fails or barely passes in dark. These are the validation errors, the dashboard's error line, download failures and the "drive not connected" cell.
- **Who:** low-vision and colour-blind users; the messages they most need are the hardest to read.
- **Smallest fix:** show the words in the primary label colour and mark the kind with a visible "Error: " prefix (it is already in the accessibility label) or an `Image(systemName: "exclamationmark.triangle.fill")` beside it. Colour may stay on the symbol only.

#### F3. With VoiceOver off, Guest House's speech cannot be stopped or turned down
- **Criterion:** 1.4.2 Audio Control, A.
- **Where:** `Announcer.swift` 331, 334, 344, 448-449 (system voice), 435-439 (tones); `stopSystemVoice()` at 158 is called only by the Tour (`AVM/Tour.swift` 68, 75). Long speech: Read Screen, `app/AVMApp.swift` 425; the Tour, `AVM/Tour.swift` 95; first entry to a machine, `focus/FocusLockManager.swift` 412-424.
- **What is wrong:** when VoiceOver is off (the usual state while the keyboard is in Windows), every announcement is spoken by `AVSpeechSynthesizer` at the system's volume, queued one after another, each with a tone. Many run well past 3 seconds and several start by themselves (download progress, device plugged in, update found). There is no key or menu command to stop the voice, no volume or voice setting for it, and no setting to turn the tones off; `Announcer.isMuted` is set only by tests. With VoiceOver on, Control silences it, so this affects the non-VoiceOver path.
- **Who:** low-vision users who do not use VoiceOver; anyone listening to JAWS or NVDA in the machine while the Mac's voice talks over it; hard-of-hearing users.
- **Smallest fix:** a "Stop Speaking" command in the Virtual Machine menu with a Command shortcut that calls `stopSystemVoice()` and clears the queue; and in Guest House Settings a volume slider (`AVSpeechUtterance.volume`, `NSSound.volume`) with a "Play sounds" toggle.

#### F4. Instructions a sighted user needs are only in VoiceOver hints
- **Criteria:** 3.3.2 Labels or Instructions, A; 3.3.5 Help, AAA.
- **Where:** `views/SetupView.swift` 634 (computer name: "up to 15 letters, digits and hyphens"), 664 (Windows user name: "Up to 20 characters"), 668 (password: "Leave it empty to sign in with no password", and that it is kept "encoded but not encrypted"), 738 (Linux user name: "Lower-case letters, digits, hyphens and underscores, starting with a letter"), 572 and 576 (NVDA layout; JAWS is "a 1.5 gigabyte download" that "runs for 40 minutes at a time"); `views/SettingsView.swift` 235 (what Close throws away), 334, 345, 364 (stepper limits), 396 (a second drive "can't be removed yet"), 1050 (Reinstall "Everything in Windows on this machine is erased"), 1381. There is no `.help(...)` tooltip anywhere in the project.
- **What is wrong:** `.accessibilityHint` reaches VoiceOver only. The format rules and consequences above are never shown on screen, so a low-vision user who reads the window learns them only from an error after Create or Save.
- **Who:** low-vision users not running VoiceOver, Zoom users, Voice Control and Switch Control users.
- **Smallest fix:** put each rule in a visible caption under its field (the pattern used at SetupView 672) and keep the hint, or add `.help(sameText)` beside each `.accessibilityHint`. A small View extension that applies both would do it in one place.

#### F5. Three pop-up menus and a slider have no visible label
- **Criteria:** 3.3.2, A; 2.4.6 Headings and Labels, AA; 1.3.1, A.
- **Where:** `AVM/ChoiceGroup.swift` 16-20 (`choicePopUp` hides every label); used without visible text at `views/SettingsView.swift` 483-488 ("Hear Windows in"), 500-509 ("Sound Output"), 704-709 ("Back up Windows"); the first Sound pop-up (470-475) has only the section heading "Sound", shared with three other controls. The volume slider (489-493) gives its value only to VoiceOver.
- **What is wrong:** on screen the Display and Sound page shows three pop-ups in a row reading something like "Balanced", "Both ears", "Same as the Mac", with nothing saying which is which until the caption further down. The names exist for VoiceOver but not for the eye.
- **Who:** low-vision and cognitive users; Voice Control users, who have no visible word to say.
- **Smallest fix:** add a visible `Text` above each, hidden from accessibility, exactly as already done for "Reachable from" (SettingsView 1392-1394) and "Privacy" (SetupView 639-641). For the slider show `Text("\(Int(soundVolume)) percent")` beside it.

#### F6. Spoken names do not contain the words on the button
- **Criterion:** 2.5.3 Label in Name, A.
- **Where and what** (visible text, then accessibility label):
  - `views/ContentView.swift` 957-958: "Enter macOS" / "Enter <machine name>"
  - 1003-1006: "New Machine from Template…" / "New machine from <name>"
  - 1013-1018: "Start When Guest House Opens" / "Start <name> when Guest House opens"
  - 1105-1106: "Send File…" / "Send a file to <name>"
  - 1110-1114: "Attach USB Device…" / "Attach a USB device to <name>"
  - 1122-1126 and 1167-1171: "Return Devices to Mac…" / "Return devices in <name> to the Mac"
  - 1183-1184: "Save Restore Point…" / "Save a restore point for <name>"
  - `AVM/BluetoothDevices.swift` 682-683 and `AVM/MachineDevicesView.swift` 67-68, 79-80: "Return to Mac" / "Return <device> to the Mac"
  - `AVM/BluetoothDevices.swift` 685-686: "Send to <machine>" / "Send <device> to <machine>"
  - `AVM/MachineDevicesView.swift` 92-93: "Keep on Mac" / "Keep <device> on the Mac when it reconnects"
  - `views/SetupView.swift` 669-671 and 751-753: "Confirm password" / "Confirm Windows password"
  - `views/SettingsView.swift` 238-242: "Saving..." / "Saving, please wait"
- **Who:** Voice Control users, who say what they see ("Click Send File") and get no match; screen-reader users working with a sighted helper.
- **Smallest fix:** start each label with the visible words and put the name after: "Send File to <name>", "Return to Mac: <device>", "Start When Guest House Opens, <name>". Or keep the plain title and move the name into `.accessibilityValue` or the hint.

#### F7. Many results and errors are spoken and never shown
- **Criteria:** 4.1.3 Status Messages, AA (partly); 3.3.1 Error Identification, A (partly). WCAG has no criterion for speech-only output as such; the gap is wider than these two.
- **Where:** `Announcer.swift` 420-450 has no visible counterpart. Speech-only examples: `views/ContentView.swift` 158-161, 193, 199-202, 253, 260, 270, 274, 816-819, 829, 838-841, 870-877 (delete results); `views/SettingsView.swift` 667-694 (the whole disk check and repair), 809, 825, 1092 (passwords differ), 1116-1122, 1255-1270 (restore results), 1299-1301, 1342-1344, 1432-1465 (Remote Desktop); `views/ContentView.swift` 1137-1154 (pause and resume).
- **What is wrong:** with VoiceOver on and Guest House in front, these go out as accessibility announcements, which is right. Otherwise they are system speech and nothing else: no text on screen, nothing another assistive technology can read, nothing to read again. A missed or misheard line is gone except in the diagnostic log.
- **Who:** deaf and hard-of-hearing users with low vision, braille-display users when the system voice is used, Switch Control and Voice Control users, anyone with the sound off.
- **Smallest fix:** have `Announcer.announce` also publish the line (`@Published var last`) and show it in the dashboard's Status block, which already exists (ContentView 480-492), plus a "Recent Messages" window in the Help menu listing the last 20.

#### F8. The machine window does not show whether it has the keyboard
- **Criterion:** 2.4.7 Focus Visible, AA (partly).
- **Where:** `views/VMView.swift` 613-668, 1985-2012.
- **What is wrong:** when the keyboard goes into a machine the pointer is hidden and held, and every key goes to the guest. The overlay text is the same in both states ("Windows is running. Press Control Command Escape to return to Mac."), and no border, title or colour changes. The state is given by a sound, by speech, and by the Status column of the list window, which is behind. A sighted user looking at the machine window cannot tell where their typing will go.
- **Who:** low-vision users without VoiceOver; hard-of-hearing users.
- **Smallest fix:** make the overlay text follow `focusLock.isLocked` ("Your keyboard is in Windows. Control-Command-Escape returns to the Mac." / "Your keyboard is on the Mac. Command-Shift-E goes into Windows.") and add a 3 pt accent border on the display while locked. The macOS machine window already has a "Keyboard status" label (`AVM/MacGuest.swift` 1023-1024, 1006).

#### F9. Announcements, alerts and windows arrive unasked and cannot be put off
- **Criteria:** 2.2.4 Interruptions, AAA (fail); 3.2.5 Change on Request, AAA (partly).
- **Where:** download progress every 10 percent, `views/LinuxISODownload.swift` 310-312 and the Windows downloader; update found, `app/AVMUpdater.swift` 215-227; What's New opens by itself after an update, `app/AVMUpdater.swift` 564-602; second-keyboard question, `AVM/KeyboardOffer.swift` 25-70; USB question, `AVM/USBPlugPrompt.swift` 366-378; camera, disk and screen-reader notices in `VM/VMManager.swift` and `AVM/GuestWatch.swift`. The one hold, `Announcer.swift` 375-433, covers only lines marked `routine: true`, which is three call sites (`AVM/GuestWatch.swift` 223, `AVM/InstallApps.swift` 81, `AVM/MachineArchivePanels.swift` 383), and only while the keyboard is in a machine whose screen reader runs.
- **What is wrong:** there is no "do not disturb", no way to choose which kinds of line are spoken, and no way to ask for progress only on request (Speak Progress exists, but the automatic lines cannot be turned off). The USB question can be turned off per machine (Settings, Devices); the others cannot.
- **Who:** screen-reader users mid-task, users with attention or cognitive disabilities.
- **Smallest fix:** in Guest House Settings, a "Speak" group: progress automatically (on/off), notices while I'm on the Mac (now / hold until I ask), and a "Say Held Messages" command. Mark progress, backup, update and watch lines `routine: true`.

#### F10. Text cannot be made larger in the app, and windows have fixed or large minimum sizes
- **Criteria:** 1.4.4 Resize Text, AA (partly); 1.4.10 Reflow, AA (partly).
- **Where:** fixed, non-resizable windows: Guest House Settings 560 x 520 (`views/AppPreferencesView.swift` 114), Permissions 600 x 640 (`AVM/Permissions.swift` 240-241, 302), What's New 540 x 460 (`app/AVMUpdater.swift` 615-616, 629), Tour 560 x 360 with no scroll view (`AVM/Tour.swift` 61-62, 103-132). Minimums: list window 760 x 560 (`views/ContentView.swift` 125), machine window 800 x 600 (`views/VMView.swift` 572). Machine table: row height fixed at 24 pt, seven columns, cells cut with an ellipsis and no way to see the rest by eye (`views/ContentView.swift` 1284-1285, 1303, 1307, 1367).
- **What is wrong:** all fonts are semantic styles, which is good, but macOS does not scale them for third-party apps and the app has no text-size setting, so enlargement depends on Zoom or a lower display resolution. If a size setting were added today, the Tour would clip and table rows would cut text. The list window cannot be narrowed below 760 pt, so at a "larger text" display resolution it takes most of a laptop screen, and the table shortens names instead of wrapping.
- **Who:** low-vision users who enlarge text rather than use a magnifier.
- **Smallest fix:** make the four fixed windows resizable (`.resizable` style mask, `minWidth/minHeight` in place of `width/height`), wrap the Tour's text in a `ScrollView`, set `table.usesAutomaticRowHeights = true`, and add a "Text size" pop-up in Guest House Settings applied with `.environment(\.sizeCategory)` or a scale on the fonts. Lower the list's minimum width to about 480; `FlowLayout` already wraps the buttons.

#### F11. No control over how blocks of text are presented
- **Criterion:** 1.4.8 Visual Presentation, AAA.
- **Where:** all explanatory paragraphs, for example `views/SettingsView.swift` 421, 570, 871, 967; `AVM/MacSetupView.swift` 44.
- **What is wrong:** 10 pt caption lines in a sheet 520 pt or wider run to roughly 95 to 110 characters (limit 80); line spacing is the default, not 1.5; text cannot reach 200% without a magnifier (F10); colours follow only the system's light and dark modes.
- **Who:** low-vision and dyslexic readers.
- **Smallest fix:** `.frame(maxWidth: 460, alignment: .leading)` and `.lineSpacing(4)` on paragraph text, with F1 and F10.

#### F12. Some visual headings are not headings, and no heading has a level
- **Criteria:** 1.3.1, A (partly); 2.4.10 Section Headings, AAA (partly).
- **Where:** "Your Virtual Machines", `views/ContentView.swift` 447-449 (left out on purpose, per the comment at 442-444); "Installer Image", `views/SetupView.swift` 314-315. Restore points are loose text-and-button rows, not a list or table (`views/SettingsView.swift` 752-769). Levels: `AVM/AccessibilityAudit.swift` 299-301 records that SwiftUI on macOS gives VoiceOver no heading level.
- **Who:** VoiceOver users moving by heading.
- **Smallest fix:** add `.accessibilityAddTraits(.isHeader)` to "Installer Image"; wrap each restore point row in `.accessibilityElement(children: .contain)` with a label, as `AVM/MacSetupView.swift` 517 does. Levels are a platform limit.

#### F13. The fallback voice is not told the text is English
- **Criterion:** 3.1.1 Language of Page, A (partly).
- **Where:** `Announcer.swift` 331, 334, 344, 448: `AVSpeechUtterance(string:)` with no `voice`. The project has no localization (no `.lproj`, no `NSLocalizedString`).
- **What is wrong:** an utterance with no voice uses the Mac's default voice for its own language. On a Mac set to German or Spanish, Guest House's English sentences are read with that language's voice and rules.
- **Who:** every user whose Mac is not in English, when VoiceOver is off or the fallback voice is used.
- **Smallest fix:** `utterance.voice = AVSpeechSynthesisVoice(language: "en-US")` in one helper used by all four places. Hand check H10 covers what VoiceOver itself does.

#### F14. Name, user name and password fields do not state their purpose
- **Criterion:** 1.3.5 Identify Input Purpose, AA (partly).
- **Where:** `views/SetupView.swift` 658-671, 730-753; `AVM/MacSetupView.swift` 94-99; `views/SettingsView.swift` 1378-1389. No `textContentType` anywhere.
- **Who:** users who rely on AutoFill and password managers to avoid typing.
- **Smallest fix:** `.textContentType(.name)`, `.username`, `.newPassword` (or `.password`) where macOS offers them.

#### F15. The chosen settings category is marked only by a faint tint
- **Criterion:** 1.4.11 Non-text Contrast, AA (partly).
- **Where:** `views/SettingsView.swift` 2197-2203.
- **What is wrong:** the selected category button gets the accent colour at 18% opacity behind it: about 1.2:1 against the bar in light and dark. Nothing else on the button changes. The page title below does name the category, which is why this is partly and not a fail.
- **Smallest fix:** draw the chosen button's title and symbol in `controlAccentColor` and add a 2 pt underline, or use `NSColor.selectedContentBackgroundColor` with white text.

#### F16. While the keyboard is in a machine, only a key chord gets out
- **Criterion:** 2.5.6 Concurrent Input Mechanisms, AAA (partly).
- **Where:** `views/VMView.swift` 1985-2012 (pointer warped, detached and hidden), 620-624 (the "Return to Mac" button), `focus/FocusLockManager.swift` 380-386.
- **What is wrong:** with the pointer held at the centre of the guest's screen, the overlay's Return to Mac, Save, Stop and Force Stop buttons cannot be clicked, and the menu bar and Dock cannot be reached. Control-Command-Escape is the only exit. The overlay itself always covers the bottom centre of the guest's screen (VMView 560-570) and cannot be hidden.
- **Who:** people who use a pointer, switch, head tracker or dwell and cannot press a three-key chord without Sticky Keys.
- **Smallest fix:** let the pointer leave when it is pushed against the top edge for a moment, or release it while a modifier is held; add a "Hide this bar" button whose setting is remembered.

#### F17. The Windows and Linux screen view has no name for VoiceOver
- **Criterion:** 1.1.1 Non-text Content, A (partly).
- **Where:** `views/VMView.swift` 709-712 (`SPICEKeyCaptureView`); compare `AVM/MacGuest.swift` 1017-1020, where the macOS screen is a labelled group with help text.
- **What is wrong:** the picture of the guest's screen is not an accessibility element, so VoiceOver finds only the overlay's text and buttons in that window. Read Screen and Describe Screen are the text alternative, but nothing on the element says so.
- **Smallest fix:** `setAccessibilityElement(true)`, role `.group`, label "<name> screen", help "Command-Shift-O reads it; Command-Shift-E gives it the keyboard."

#### F18. Table rows are 24 pt high
- **Criterion:** 2.5.5 Target Size (Enhanced), AAA (partly). 2.5.8 (24 by 24) passes.
- **Where:** `views/ContentView.swift` 1285, 1303. All other controls are system-sized and unmodified (about 20 to 22 pt high; steppers smaller), which the criterion exempts.
- **Smallest fix:** automatic row heights with 10 pt padding, or a "Larger controls" setting applying `.controlSize(.large)`.

#### F19. Technical words and abbreviations are shown without explanation
- **Criteria:** 3.1.3 Unusual Words, AAA; 3.1.4 Abbreviations, AAA; 3.1.5 Reading Level, AAA (partly).
- **Worst strings:**
  - `views/SetupView.swift` 316: "Required: an ISO file with the Windows 11 for ARM installer, Ubuntu Desktop for ARM, the Debian arm64 installer, or the Fedora Everything netinstall for aarch64."
  - `views/SettingsView.swift` 575 and 615: "QEMU can't save 3D graphics yet"; 626: "a faster connection that QEMU can save"; 1240: "It's on the virtio disk again"
  - 1406: "makes the account in Ubuntu, with xrdp ... xrdp's sound module"
  - 1494: "install spice-webdavd from spice-space.org in Windows first"
  - 438: "a machine you reach over the network or with avmctl"
  - 570: "apps that use Direct3D 11"; 568: "your Mac's GPU"
  - 1531, 1545: "resets the firmware settings"; "If BitLocker or device encryption is on"
  - `AVM/MacSetupView.swift` 80, 85: "a macOS installer file (IPSW)", "Choose IPSW File…"
  - `views/LinuxISODownload.swift` 456: "checks it against the checksum the distribution publishes"
  - `views/SettingsView.swift` 679 and 694: raw `qemu-img` output read out and spoken (`output.suffix(200)`)
  - `app/AVMApp.swift` 1284: "its firmware settings and TPM"
- **What is wrong:** ISO, IPSW, QEMU, xrdp, virtio, GPU, TPM, arm64 and aarch64 are never expanded or explained, and there is no glossary. Many captions are single sentences of 40 to 60 words.
- **Smallest fix:** say what the thing is for and drop the name ("a Windows or Linux installer file, ending in .iso"; "the machine can't be saved with 3D graphics on"); add a short Glossary item to the Help menu for the names that must stay; never speak raw tool output, log it and say "Details are in the diagnostic log."

#### F20. Passwords are typed blind, and a mismatch is found late
- **Criteria:** 3.3.1, A (partly); 3.3.6 Error Prevention (All), AAA (partly).
- **Where:** `views/SettingsView.swift` 1063-1093 (Reinstall Windows alert); `views/SetupView.swift` 665-671, 746-753; `AVM/MacSetupView.swift` 97-99.
- **What is wrong:** only Remote Desktop has "Show the password" (SettingsView 1391). In the Reinstall alert a mismatch is checked after the alert has closed, reported by speech only, and the user must start again. The macOS account password is typed once, hidden, with no second entry and no way to see it.
- **Smallest fix:** add a "Show the password" checkbox to each (the pattern at SettingsView 1382-1391); in the Reinstall alert, check before closing and keep the alert open with the message in `informativeText`.

#### Advisory (no criterion fails under WCAG2ICT)
- **A1.** The same action has two names: "Stop Windows" in the machine window (`views/VMView.swift` 640) and "Shut Down" everywhere else (`views/ContentView.swift` 1190). Use "Shut Down" in both.
- **A2.** "Cancel Download" throws away a download of several gigabytes with one press and no question (`views/LinuxISODownload.swift` 527-528, `views/ISODownloadView.swift` 105-106). Escape is safely mapped to "Keep Downloading in Background".
- **A3.** Enter and leave tones start at the same moment as the speech they announce (`Announcer.swift` 435-441); a 0.2 s lead would keep the first word clear.

### (c) Hand checks

Each needs the running app; none could be decided from code.

- **H1. Alerts with VoiceOver.** Open each alert (delete, permanent delete, force stop, reset, restore with its checkbox, reinstall with its two password fields, rename and save restore point, duplicate, Report a Problem, quit with machines running, USB question, second-keyboard question). Check that VoiceOver reads the question, every field's name and the default button, and that Escape cancels. The audit tool cannot open these.
- **H2. Windows the audit tool skips.** With VoiceOver, walk the Tour, Bluetooth Devices, Return Devices to Mac, Install Apps, a Windows machine window, a macOS machine window, a Windows-app stand-in window, the menu bar and the menu-bar item. Check every control has a name and role, and that the machine table's name cells (role set to heading at `views/ContentView.swift` 1462-1464) read sensibly inside the table.
- **H3. Tab and reading order (1.3.2, 2.4.3).** Turn on Keyboard navigation in System Settings. Tab through the dashboard, each Settings category, the Setup Wizard with a Windows installer chosen, and each sheet. Order should follow the screen top to bottom; the wrapped machine buttons should read left to right, line by line. Repeat with VO-Right.
- **H4. Keyboard only (2.1.1, 2.1.3).** With Keyboard navigation off (the macOS default), confirm what can still be done from the table and menus alone. Pause, Resume, Save and Force Stop are buttons only (not in the menu bar or the table's context menu, `views/ContentView.swift` 661-692); Duplicate, Export and Delete are also in the context menu. Decide whether needing Keyboard navigation or VoiceOver for these is acceptable, or add them to the Virtual Machine menu.
- **H5. The way out (2.1.2).** Enter a Windows, a Linux and a macOS machine. Confirm Control-Command-Escape returns every time, including during install, while an alert is up in the guest, with Sticky Keys on, from an external keyboard, and when another app holds that chord (the fallback at `focus/FocusLockManager.swift` 679). Confirm the first entry speaks the chord.
- **H6. Window titles (2.4.2).** Check the titles VoiceOver and the Window menu give for the list window, Guest House Settings, and each machine window after a rename.
- **H7. Focus ring (2.4.7, 2.4.11, 2.4.12, 2.4.13).** In light and dark, with and without Increase Contrast, tab through every screen: the ring must show on each control including the category buttons and table, must not be cut off by a scroll edge, and nothing focused may sit under the bottom button bar. Measure ring thickness (2 pt needed) and contrast (3:1) for AAA.
- **H8. Target sizes (2.5.8, 2.5.5).** Measure buttons, checkboxes, steppers and pop-ups in points with a screen ruler. Confirm none under 24 pt is closer than 24 pt centre to centre to its neighbour.
- **H9. Passwords (3.3.8).** Paste into each secure field (wizard, macOS setup, Remote Desktop, Reinstall alert, Anthropic key) and check a password manager can fill them.
- **H10. Language (3.1.1).** On a Mac set to another language, hear an announcement with VoiceOver on and off and note which voice reads it.
- **H11. Measured contrast (1.4.3, 1.4.6, 1.4.11).** With a colour picker, measure grey caption text, red and green text, disabled-looking but active text, the category tint and the overlay text over a white and a dark Windows desktop, in light, dark and Increase Contrast. F1 and F2 give the expected figures.
- **H12. Enlargement (1.4.4, 1.4.10).** At the display's "Larger Text" resolution and at Zoom 200%, check every window fits the screen, nothing is cut off, and the Permissions window (640 pt tall, fixed) is fully reachable on a 13-inch screen.
- **H13. Display settings.** With Increase Contrast, Reduce Transparency, Differentiate Without Colour, Reduce Motion and Dark Mode each on, look at the dashboard, Settings and the machine window overlay. Nothing in code reads these settings, so system controls adapt and custom drawing (the category tint) does not.
- **H14. Speech overlap (1.4.2, 2.2.4).** With VoiceOver off, start a download, plug in a USB device and press Command-Shift-O. Note how long the queue runs and whether anything stops it. With JAWS or NVDA talking in the machine, note which Guest House lines still talk over it.
- **H15. Voice Control and Switch Control.** Say the visible name of each dashboard button (F6 lists the likely misses). With Switch Control, enter a machine and try to leave.
- **H16. Braille.** With a display on the Mac's VoiceOver, check announcements appear in braille when Guest House is in front and when it is not.


---

# Part 2: words and documents


Repository `accessible-virtual-machine`, branch `next`, HEAD 8868d2a. Read only: nothing was built, run or changed, and no network request was made. Date: 2026-12-09.

Scope: words and documents only. Windows and controls (contrast, focus, keyboard operation, roles) belong to the other auditor and are marked "Not applicable here".

### What was examined (real counts)

| Content | Count | How closely |
|---|---|---|
| `Announcer.shared.announce(` call sites | 542 lines match; 539 are calls (3 are the function and two wrappers) | Every call's arguments read. 515 string literals read in full. About 70 calls pass a variable; the text behind 14 of those was traced (entering words, Control-Alt reminder, reader help, quiet-failure, microphone-off, disk, setup report, status, clock, Input Monitoring, spoken reason, Tour steps, USB plug-in lines, restore-point error); the rest were not traced |
| Other speech | 1 direct system-voice line (Announcer.swift:299), 1 `NSAccessibility.post` announcement in AVMWindowsApp/main.swift:97, 5 `NSSound.beep()` | Read |
| Tones of the spoken lines | 198 failure, 58 success, 258 info, 7 enter/leave, rest variable | Counted |
| `NSAlert` sites | 42 alerts, 92 `messageText`/`informativeText` assignments | All read; 5 informative texts are multi-line conditionals of which only the first line was read |
| SwiftUI `.alert` / `.confirmationDialog` / `.help(` | 0 / 0 / 0 | The app has none |
| On-screen `Text(` | 303 sites (test jobs excluded) | All read |
| Button, Toggle and Picker titles | 290, 46, 19 | All read |
| Accessibility hints | 128 | 35 read (a keyword sample), not all |
| Error descriptions | 13 `errorDescription` sites | 4 enums read in full (AVMError, RestorePointError, PipelineError, wrappers) |
| README.md | 785 lines, 45 headings | Read in full |
| AVM-TESTER-GUIDE.md | 1,619 lines, 70 headings | Read in full |
| ROADMAP.md | 120 lines, 13 headings | Read in full |
| LICENSE, Resources/THIRD-PARTY-NOTICES.txt | 339 and 202 lines | Structure only |
| appcast.xml | 80 items | Newest 10 read word for word; all 80 checked for structure |
| `ReleaseNotes.all` (app/AVMUpdater.swift:262) | 54 versions listed | Newest 2 compared word for word with the appcast (identical); newest 10 measured; What's New window code read |
| Text inside guests | Windows helper (6 reply strings), autounattend.xml, Linux install scripts, the repair command, the macOS clipboard installer | Read |
| HTML | None shipped or generated (no `<html`, `<body`, WKWebView or HTML attributed strings; no docs/ or website folder; no images in any document) | Searched |
| Keyboard shortcuts | 17 menu shortcuts and 9 window shortcuts in code | Each one named in the two documents was checked against the code |

### (a) Every success criterion

Result words: Pass, Fail, Partly, Not applicable (N/A), Cannot tell. "Other auditor" means the criterion is about windows and controls.

| SC | Name | Level | Result | Note |
|---|---|---|---|---|
| 1.1.1 | Non-text Content | A | Partly | Documents have no images. Speech with no text equivalent on some paths: finding 1 |
| 1.2.1 | Audio-only and Video-only (Prerecorded) | A | N/A | No prerecorded media. Live synthesized speech is covered under 1.1.1 and 4.1.3 |
| 1.2.2 | Captions (Prerecorded) | A | N/A | No media |
| 1.2.3 | Audio Description or Media Alternative | A | N/A | No media |
| 1.2.4 | Captions (Live) | AA | N/A | No media |
| 1.2.5 | Audio Description (Prerecorded) | AA | N/A | No media |
| 1.2.6 | Sign Language | AAA | N/A | No media |
| 1.2.7 | Extended Audio Description | AAA | N/A | No media |
| 1.2.8 | Media Alternative | AAA | N/A | No media |
| 1.2.9 | Audio-only (Live) | AAA | N/A | No broadcast audio |
| 1.3.1 | Info and Relationships | A | Partly | Finding 10 |
| 1.3.2 | Meaningful Sequence | A | Pass | All three documents read in a sensible order as plain text |
| 1.3.3 | Sensory Characteristics | A | Partly | Finding 13 (minor) |
| 1.3.4 | Orientation | AA | N/A | Other auditor |
| 1.3.5 | Identify Input Purpose | AA | N/A | Other auditor |
| 1.3.6 | Identify Purpose | AAA | N/A | Other auditor |
| 1.4.1 | Use of Color | A | Pass | No document or message relies on colour; "dimmed" is given as the word VoiceOver says |
| 1.4.2 | Audio Control | A | Fail | Finding 3 |
| 1.4.3 | Contrast (Minimum) | AA | N/A | Other auditor |
| 1.4.4 | Resize Text | AA | N/A | Other auditor |
| 1.4.5 | Images of Text | AA | Pass | No images at all in the documents or release notes |
| 1.4.6 | Contrast (Enhanced) | AAA | N/A | Other auditor |
| 1.4.7 | Low or No Background Audio | AAA | N/A | No prerecorded speech. Sounds that play under live speech: hand check 4 |
| 1.4.8 | Visual Presentation | AAA | N/A | Other auditor (rendering) |
| 1.4.9 | Images of Text (No Exception) | AAA | Pass | No images |
| 1.4.10 | Reflow | AA | N/A | Other auditor |
| 1.4.11 | Non-text Contrast | AA | N/A | Other auditor |
| 1.4.12 | Text Spacing | AA | N/A | Other auditor |
| 1.4.13 | Content on Hover or Focus | AA | N/A | Other auditor |
| 2.1.1 | Keyboard | A | N/A | Other auditor |
| 2.1.2 | No Keyboard Trap | A | N/A | Other auditor |
| 2.1.3 | Keyboard (No Exception) | AAA | N/A | Other auditor |
| 2.1.4 | Character Key Shortcuts | A | Pass | Every shortcut bound in code uses Command or Control, or is Escape or Return in a dialog |
| 2.2.1 | Timing Adjustable | A | Partly | Finding 12 |
| 2.2.2 | Pause, Stop, Hide | A | N/A | No moving or auto-updating text in the documents |
| 2.2.3 | No Timing | AAA | Fail | Finding 2: spoken messages expire and cannot be heard again |
| 2.2.4 | Interruptions | AAA | Partly | Finding 2: only 3 of 539 lines can be postponed |
| 2.2.5 | Re-authenticating | AAA | N/A | No session |
| 2.2.6 | Timeouts | AAA | N/A | No inactivity timeout that loses data |
| 2.3.1 | Three Flashes | A | N/A | No visual media |
| 2.3.2 | Three Flashes (AAA) | AAA | N/A | No visual media |
| 2.3.3 | Animation from Interactions | AAA | N/A | Other auditor |
| 2.4.1 | Bypass Blocks | A | N/A | Other auditor |
| 2.4.2 | Page Titled | A | Partly | Finding 11 (appcast channel title is stale) |
| 2.4.3 | Focus Order | A | N/A | Other auditor |
| 2.4.4 | Link Purpose (In Context) | A | Pass | Every link or URL has its purpose in the same sentence |
| 2.4.5 | Multiple Ways | AA | N/A | Three flat documents, no site |
| 2.4.6 | Headings and Labels | AA | Partly | Finding 10 |
| 2.4.7 | Focus Visible | AA | N/A | Other auditor |
| 2.4.8 | Location | AAA | N/A | No site |
| 2.4.9 | Link Purpose (Link Only) | AAA | Fail | Finding 11: 10 bare URLs, one filename as link text |
| 2.4.10 | Section Headings | AAA | Partly | Finding 10 |
| 2.4.11 | Focus Not Obscured (Minimum) | AA | N/A | Other auditor |
| 2.4.12 | Focus Not Obscured (Enhanced) | AAA | N/A | Other auditor |
| 2.4.13 | Focus Appearance | AAA | N/A | Other auditor |
| 2.5.1 | Pointer Gestures | A | N/A | Other auditor |
| 2.5.2 | Pointer Cancellation | A | N/A | Other auditor |
| 2.5.3 | Label in Name | A | N/A | Other auditor |
| 2.5.4 | Motion Actuation | A | N/A | Other auditor |
| 2.5.5 | Target Size (Enhanced) | AAA | N/A | Other auditor |
| 2.5.6 | Concurrent Input Mechanisms | AAA | N/A | Other auditor |
| 2.5.7 | Dragging Movements | AA | N/A | Other auditor |
| 2.5.8 | Target Size (Minimum) | AA | N/A | Other auditor |
| 3.1.1 | Language of Page | A | Cannot tell | appcast.xml:6 declares `<language>en</language>`. The release-note fragments carry no `lang`; Sparkle wraps them. No `CFBundleDevelopmentRegion` was found in AVM/Info.plist. Hand check 5 |
| 3.1.2 | Language of Parts | AA | Pass | No foreign-language passages found |
| 3.1.3 | Unusual Words | AAA | Fail | Finding 8 |
| 3.1.4 | Abbreviations | AAA | Fail | Finding 8 |
| 3.1.5 | Reading Level | AAA | Partly | Finding 7. Spoken lines and alerts pass; README user sections do not |
| 3.1.6 | Pronunciation | AAA | Partly | Finding 9 |
| 3.2.1 | On Focus | A | N/A | Other auditor |
| 3.2.2 | On Input | A | N/A | Other auditor |
| 3.2.3 | Consistent Navigation | AA | N/A | No repeated navigation in the documents |
| 3.2.4 | Consistent Identification | AA | Fail | Findings 5 and 6 |
| 3.2.5 | Change on Request | AAA | N/A | Other auditor |
| 3.2.6 | Consistent Help | A | Partly | Finding 14 |
| 3.3.1 | Error Identification | A | Partly | Finding 4: errors are always put in words, but some of the words are raw system or QEMU text |
| 3.3.2 | Labels or Instructions | A | Pass | For the instruction text read (303 texts, 92 alert texts). Control labelling itself: other auditor |
| 3.3.3 | Error Suggestion | AA | Partly | Finding 4: 40 failure lines with no next step |
| 3.3.4 | Error Prevention (Legal, Financial, Data) | AA | Pass | Every destructive alert read states what is lost and whether it can be undone |
| 3.3.5 | Help | AAA | Partly | Finding 14 |
| 3.3.6 | Error Prevention (All) | AAA | Cannot tell | Needs every submission exercised; hand check 7 |
| 3.3.7 | Redundant Entry | A | Pass | The one repeat found (the Windows password at Reinstall Windows) is a security need: the app does not keep it |
| 3.3.8 | Accessible Authentication (Minimum) | AA | N/A | The app has no sign-in of its own |
| 3.3.9 | Accessible Authentication (Enhanced) | AAA | N/A | The same |
| 4.1.2 | Name, Role, Value | A | N/A | Other auditor |
| 4.1.3 | Status Messages | AA | Fail | Finding 1 |

Totals for the 86 criteria: Pass 10, Partly 14, Fail 7, Cannot tell 2, N/A 53.

By level: A (31): Pass 6, Partly 7, Fail 1, Cannot tell 1, N/A 16. AA (24): Pass 3, Partly 2, Fail 2, N/A 17. AAA (31): Pass 1, Partly 5, Fail 4, Cannot tell 1, N/A 20.

### (b) Findings, most serious first

#### 1. Spoken announcements have no text a deafblind user can read at the time (4.1.3 AA; 1.1.1 A)

Where: Announcer.swift:420-446 (`announce`), 198-294 (`speakWithVoiceOver`), 448-452 (`speak`).

What the code does with each line:

- Guest House in front and VoiceOver on: an accessibility announcement (Announcer.swift:216-221). VoiceOver speaks it, and should put it on a braille display as a passing message (hand check 1).
- Guest House not in front, VoiceOver on, AppleScript control allowed: VoiceOver's `output` command. Same.
- VoiceOver on but AppleScript control refused, or VoiceOver off: `AVSpeechSynthesizer` only (Announcer.swift:296, 310, 450). Sound and nothing else. Nothing reaches braille.
- Always: one line in the diagnostic log, "Guest House: said (tone) — text" (Announcer.swift:435). The log is a file the user reaches with File, Save Diagnostic Log, then by opening a folder of text files.

No window shows what was said. The dashboard's Status area shows `statusMessage` and `error` (views/ContentView.swift:485-491), which I found assigned in 7 places; the 198 failure lines go through `announce` and are not copied there. Examples that are spoken and logged but shown nowhere: "\(name) couldn't be paused. Reason: …" does set `errorMessage` (ContentView.swift:1139-1140), but "\(machine) stopped unexpectedly." (VM/VMManager.swift:3307), "\(machine) has paused: your Mac's disk is full. Next: …" (VM/VMManager.swift:5997) and "Caps Lock could not be returned to normal. Restart your Mac to fix it." (input/CapsLockRemapper.swift:385) do not.

The success, failure and neutral sounds (Glass, Basso, Tink, and the two-note pairs) are sound only. The words usually carry the same meaning, so this alone is not a failure.

Who is affected: deafblind braille users whenever Guest House is behind another app and VoiceOver's AppleScript switch is off (the default), and any user who was away from the Mac when a failure was spoken.

Smallest fix: keep the last 50 announcements in memory with time and tone, and add Help (or Window) menu item "Recent Announcements" that opens a plain list, newest first, each row "10:42, failure: text". Add one line in the dashboard's Status area, "Last said: text". This also fixes finding 2.

#### 2. A spoken message cannot be heard again, and almost none can be postponed (2.2.3 AAA Fail; 2.2.4 AAA Partly)

Where: Announcer.swift (whole file); app/AVMApp.swift:341-690 (menu).

- No command repeats the last announcement. I searched for "repeat", "say again", "last announcement", "history": nothing. Speak Status (Command-Shift-I) says the state, not the missed message. Speak Progress (Command-P) and the Tour's Back button repeat their own content only.
- The header of Announcer.swift says "Speech is ephemeral — the console/debug log remains the durable record."
- Postponing: the setting "Hold Guest House's updates while a machine's screen reader talks" (views/AppPreferencesView.swift:174) holds only lines marked `routine: true`. Three calls are marked: AVM/GuestWatch.swift:223, AVM/InstallApps.swift:81, AVM/MachineArchivePanels.swift:383. The other 536 are said at once, including progress lines such as "Windows is still installing, \(minutes) minutes so far." Held lines are cut to the newest five, with "And \(more) earlier." (Announcer.swift:411-416), and the earlier ones are then only in the log.
- There is no setting to silence non-urgent announcements.

Good: nothing interrupts anything else; lines queue in order (Announcer.swift, "REVISED 2026-10-18").

Who is affected: screen reader users who miss a line under their own screen reader's speech; people with hearing or cognitive disabilities who need a second hearing.

Smallest fix: the list from finding 1, plus a menu item "Repeat Last Announcement" with a shortcut that works with the keyboard in a machine, for example Command-Option-Shift-R. In `heldSummary`, replace "And \(more) earlier." with "And \(more) earlier, in Recent Announcements."

#### 3. System-voice speech longer than three seconds cannot be stopped (1.4.2 A)

Where: Announcer.swift:158 (`stopSystemVoice`), called only from AVM/Tour.swift:68 and 75.

With VoiceOver off, or its AppleScript control refused, every line is spoken by `AVSpeechSynthesizer`. Read Screen (app/AVMApp.swift:422) can hand it a whole screen of text; the Caps Lock line at input/CapsLockRemapper.swift:207 is 65 words. Only closing the Tour window stops it. The Control key stops VoiceOver, not this voice.

Who is affected: anyone running with VoiceOver off (the tester guide's recommended way to work in Windows, section 8), especially when the machine's own screen reader is talking at the same time.

Smallest fix: a menu item "Stop Speaking" (for example Control-Command-Period) that calls `Announcer.shared.stopSystemVoice()`, and call the same when Read Screen is chosen a second time.

#### 4. Failure messages that show raw system text, or give no next step (3.3.1 A, 3.3.3 AA)

Most failure lines follow a good pattern: what failed, "Reason:", "Next:". These do not.

4a. Raw internal text reaches the user. 47 spoken lines insert `error.localizedDescription`. For machine commands that is `AVMError` (VM/VMManager.swift:4708-4742), whose texts are:

- "QMP is not connected." / "Timed out waiting for a QMP response." / "The QMP socket was closed unexpectedly." / "A read error occurred on the QMP socket." / "A write error occurred on the QMP socket." / "Failed to encode a QMP command as UTF-8 JSON." / "QMP command failed: \(desc)" (QEMU's own error text) / "Could not connect to QEMU's QMP socket after 10 seconds." / "QEMU failed to start as a child process." / "swtpm failed to create its control socket within the timeout." / "\(name) was not found in Guest House.app/Contents/Resources." / "A VM is already running. Stop it before starting a new one." / "QEMU disk image creation failed: \(output)"

So the user hears, for example, "Work PC couldn't be paused. Reason: QMP is not connected." (views/ContentView.swift:1140) or "Work PC could not start. Reason: swtpm failed to create its control socket within the timeout. Next: try Start again…" (VM/VMManager.swift:1949).

Replacement texts (VM/VMManager.swift:4716-4741):

| Now | Replace with |
|---|---|
| "A VM is already running. Stop it before starting a new one." | "Another machine is already running. Shut it down first." |
| "\(name) was not found in Guest House.app/Contents/Resources." | "Part of Guest House is missing (\(name)). Install Guest House again." |
| "QEMU failed to start as a child process." | "The machine's engine didn't start." |
| "swtpm failed to create its control socket within the timeout." | "The machine's security chip (TPM) didn't start in time." |
| "Could not connect to QEMU's QMP socket after 10 seconds." | "The machine didn't answer Guest House within 10 seconds of starting." |
| "QMP is not connected." | "Guest House has lost its connection to the machine." |
| "Timed out waiting for a QMP response." | "The machine took too long to answer." |
| "The QMP socket was closed unexpectedly." | "The machine closed its connection to Guest House." |
| "A read error occurred on the QMP socket." / "A write error…" | "Guest House couldn't talk to the machine." |
| "Failed to encode a QMP command as UTF-8 JSON." | "Guest House couldn't send the command." |
| "QMP command failed: \(desc)" | "The machine refused: \(desc)" and keep the raw `desc` for the log only where it is QEMU's own |
| "QEMU disk image creation failed: \(output)" | "The disk couldn't be made. The details are in the diagnostic log." |

Other raw text, with file and line:

- AVM/USBHelperClient.swift:919 and 960: "Could not reach the USB helper to attach \(device). Step: XPC call. Next: check Login Items, then the diagnostic log." Replace with: "\(device) wasn't sent: Guest House's USB helper didn't answer. Next: choose Restart USB Helper in the Virtual Machine menu, then try again."
- AVM/USBRedirectController.swift:626: "The USB redirection port for \(device) could not be removed from QEMU. Step: QMP device delete. Reason: … Next: restart the virtual machine before the next attach." Replace with: "\(device) is back on the Mac, but the machine still holds its place. Next: restart the machine before you send a device again."
- AVM/USBHelperClient.swift:308, 311, 329: "Step: registering the helper." / "Step: unregistering the helper." Drop the "Step:" sentence.
- AVM/USBHelperClient.swift:1016: "Could not attach \(device). Step: \(step). Next: …" where `step` is an internal step name. Drop "Step: \(step)." from speech; keep it in the log.
- AVM/USBHelperClient.swift:993 and AVM/USBRedirectController.swift:474, AVM/BluetoothDevices.swift:721: "Reason: \(error)" prints a Swift error value, not a sentence.
- views/SettingsView.swift:679: "\(name)'s disk couldn't be checked. \(output.suffix(200))" and :694 "The repair didn't finish. \(words.suffix(200)) Next: …": the last 200 characters of qemu-img's output, which can start mid-word. Replace the raw part with "The details are in the diagnostic log."
- app/AVMApp.swift:318, 324, 331 (Debug menu): "USB helper answered: \(version)", "USB helper did not answer. Step: XPC call. Reason: \(error)…", "USB helper status: \(s.rawValue)." Hand check 6: confirm the Debug menu is not in release builds.
- AVM/WindowsApps.swift:828: "\(name) didn't open: \(error.localizedDescription)."
- VM/WindowsInstallPipeline.swift:346-352: "\(stage.label) is not implemented yet.", "\(stage.label) failed. \(reason)", "\(stage.label) did not produce the expected result. \(reason)", spoken after "Install media build failed." (VM/VMManager.swift:1318, 1389) with no "Next:".

4b. Failure lines that name a problem and stop. 40 of the 198 failure-tone lines have no next step. Each with the words to add:

| File:line | Text now | Add |
|---|---|---|
| VM/VMManager.swift:3307 | "\(machineName) stopped unexpectedly." | " Next: start it again. If it happens again, choose Help, then Report a Problem." |
| VM/VMManager.swift:3319 | "\(machineName) stopped unexpectedly while it was shutting down." | " Next: start it once to check it's well." |
| VM/VMManager.swift:1318, 1389 | "Install media build failed. \(error…)" | " Next: choose Start to try again. If it fails again, choose Help, then Report a Problem." |
| VM/VMManager.swift:5247 | "\(guest) was turned off before its save finished, so the session wasn't saved. Its disk is as it was when it stopped." | " Next: start it; it starts as after a power cut." |
| VM/VMManager.swift:5795 | "\(machine) isn't running, so nothing was sent." | " Next: start it, then send the file again." |
| VM/VMManager.swift:6120 | "\(machine) asked for the camera, but your Mac has no camera connected." | " Next: connect a camera, then try again in \(machine)." |
| VM/VMManager.swift:6122 | "\(machine) couldn't open your Mac's camera. Another app may be using it." | " Next: quit the other app, then try again in \(machine)." |
| VM/VMManager.swift:3762, 3799 | "Guest House couldn't save the Fresh install restore point. Reason: …" / "…this week's automatic restore point. Reason: …" | " Next: free some space on your Mac, or save one yourself in Settings, Startup and Recovery." |
| VM/VMManager.swift:5754 | "Guest House couldn't turn on Save with open apps for \(guest). Nothing was changed. Reason: …" | " Next: choose Turn On Save with Open Apps again in its Settings." |
| VM/VMSession.swift:295; views/SettingsView.swift:854 | "The restore point was not saved. Reason: …" | " Next: free some space, then try again." |
| views/SettingsView.swift:1104, 1270, 1301, 1344, 1972 | "…was not reinstalled / restored / renamed / deleted. Reason: …" | " Next: try again; if it fails again, choose Help, then Report a Problem." |
| views/SettingsView.swift:682 | "\(name) started, so its disk wasn't repaired." | " Next: shut it down, then choose Check the Disk again." |
| views/ContentView.swift:1140, 1154 | "\(name) couldn't be paused / resumed. Reason: …" | " Next: try again, or use Force Stop." |
| views/ContentView.swift:158, 321, 333 | "That virtual machine is no longer in your list. Nothing was started / exported." | " Next: choose a machine in the list." |
| views/ContentView.swift:904, 907 | "Deleting \(name) failed. The machine was not deleted… \(error…)" | " Next: quit apps that may be using its files, then delete it again." |
| AVM/MacGuest.swift:481, 657, 748 | "…could not start / couldn't be saved / couldn't be turned off yet. Reason: …" | " Next: try again. If it fails again, choose Help, then Report a Problem." |
| AVM/MacSetupView.swift:229 | "The macOS machine was not made. Reason: …" | " Next: check your internet connection and free space, then try again." |
| AVM/MachineArchivePanels.swift:387, 509 | "\(name) wasn't backed up. Reason: … Its older backups are still there." / "Duplicating \(name) failed… Reason: …" | " Next: free some space, then try again." |
| AVM/ProblemReporter.swift:149; DiagnosticLogExporter.swift:148 | "The log couldn't be prepared. Reason: …" / "Saving the diagnostic log failed. …" | " Next: choose another folder, such as Desktop." |
| VM/VMStore.swift:257 | "The list wasn't restored. Reason: …" | " Next: choose Help, then Report a Problem." |
| AVM/WindowsApps.swift:812 | "\(name) didn't open: \(machineName) wasn't ready in time." | " Next: wait until you're signed in to Windows, then open it again." |
| AVM/WindowsKeyboard.swift:212, 367 | "\(keyboard) can't be used for Windows. Reason: … It still types on the Mac." (367 can say "Reason: unknown.") | " Next: unplug it and plug it in again, or choose Restart USB Helper." |
| input/CapsLockRemapper.swift:190, 251, 277 | "Caps Lock setup failed. Screen reader commands may not work." | " Next: return to the Mac with Control-Command-Escape and enter the machine again. Until then, use Insert as the screen reader key if your keyboard has one." |
| AVM/MachineDrives.swift:260, 262 | "…The README's section on making a disk larger says what to do next." | Say the step itself: " Next: choose Help, then Report a Problem; don't delete partitions yourself." (That is what README.md:164-166 says.) |
| AVM/ControlServer.swift:236; AVM/MachineSessions.swift:539 | "\(name) didn't shut down. Reason: …" | " Next: choose Shut Down again, or Force Stop." |
| app/AVMApp.swift:547 | "It stopped after \(typed) of \(count) characters." | " Next: check what was typed in \(machine), then type the rest yourself." |

Who is affected: everyone, most of all users with cognitive disabilities and users who cannot glance at a screen for more clues.

#### 5. Documents describe things the app no longer does, or does differently (3.2.4 AA)

Every shortcut named in README.md and AVM-TESTER-GUIDE.md matches the code (app/AVMApp.swift:346-625 and 1633; views/ContentView.swift:540; views/VMView.swift:624; the download windows). The stale or wrong statements are these:

| # | Document and line | Text | What the code has | Fix |
|---|---|---|---|---|
| 5.1 | README.md:59 | "in four categories in the same kind of toolbar" followed by five names | Five (views/AppPreferencesView.swift:22-26) | "in five categories" |
| 5.2 | AVM-TESTER-GUIDE.md:751-755 | "General (updates, What's New), Startup and Background, Keyboard … and Devices … or Command-1 to Command-4" | Five categories; Watching Machines is missing | Add "Watching Machines" after Startup and Background; "Command-1 to Command-5" |
| 5.3 | AVM-TESTER-GUIDE.md:44-46, 130-131 | "Downloading the ISO is the one step of the process that happens outside Guest House." / "A future version of Guest House may fetch and verify the image for you directly" | The app downloads Windows itself (views/ISODownloadView.swift:43-46; README.md:136-140) | Replace section 2's opening with: "Guest House can download Windows for you: in the Setup Wizard choose Download Windows 11 for ARM. This section is for getting the ISO yourself from Microsoft's page." Delete lines 130-131 |
| 5.4 | AVM-TESTER-GUIDE.md:341-351 | "Download Windows 11 for ARM opens a window that opens Microsoft's download page in your browser." | The window's main button is "Download Windows 11"; the page is the second choice, "Use Microsoft's Page Instead" | Rewrite the bullet from the window's own text at ISODownloadView.swift:46, then describe the page route as the second choice |
| 5.5 | AVM-TESTER-GUIDE.md:1190-1192 | "The ISO download is still yours to start. Guest House opens Microsoft's page…" | Same as 5.3 | Delete the bullet |
| 5.6 | ROADMAP.md:99-106 | "Fetching the image without Microsoft's page stays behind" (under Open) | Shipped | Move item 9 to Done |
| 5.7 | ROADMAP.md:89-97 | "Windows is the open part: its virtio-gpu drivers give it no 3D" | 3D graphics in Windows ships as an experimental setting (README.md:492-494; views/SettingsView.swift:563-570) | Say so, and keep the item open as experimental |
| 5.8 | ROADMAP.md:115-120 | "Done so far: Ubuntu… Debian… Fedora… and macOS" | Kali, AlmaLinux, Rocky Linux and openSUSE are also done | Add them |
| 5.9 | AVM-TESTER-GUIDE.md:1194-1199 | "Next is the rest of the firmware work… After that comes graphics acceleration." | Out of date against 5.7 | Rewrite or delete |
| 5.10 | README.md:290-295; AVM-TESTER-GUIDE.md:550-554 | "can install NVDA and JAWS for ARM" / "If you choose both, NVDA starts at sign-in" / "NVDA, JAWS for ARM, or both" | Choosing one turns the other off (views/SetupView.swift:565, 569, 575) | "Guest House can install NVDA or JAWS for ARM. Choose one; you can install the other yourself in Windows later." Remove both "if you choose both" sentences |
| 5.11 | AVM-TESTER-GUIDE.md:1210-1211 | "**Enter Ubuntu**, **Stop Ubuntu**, "Ubuntu keyboard on"" | Spoken: "Entering Ubuntu" (focus/FocusLockManager.swift:585). No "keyboard on" line exists. The dashboard button is "Shut Down" | "**Enter Ubuntu**, **Shut Down**, "Entering Ubuntu"" |
| 5.12 | AVM-TESTER-GUIDE.md:1525-1526 | "open Finder, Locations, My Shared Files, Guest House Clipboard" | The folder is "AVM Clipboard" (AVM/MacClipboard.swift:24; AVM/MacSetupView.swift:435) | Change the guide to "AVM Clipboard" (or rename the folder and the Settings text together) |
| 5.13 | views/SettingsView.swift:952 (on-screen) | "Switch to one and press Command-Shift-E: it comes forward and your keyboard goes into \(guest)." | Since 0.4.63, switching goes straight in (README.md:402-406; release note 0.4.63) | "Switch to one with Command-Tab and let go: it comes forward and your keyboard goes into \(guest)." |
| 5.14 | views/SetupView.swift:316 (on-screen) | "Required: an ISO file with the Windows 11 for ARM installer, Ubuntu Desktop for ARM, the Debian arm64 installer, or the Fedora Everything netinstall for aarch64." | Seven Linux systems are accepted | "Required: an installer file (ISO) for Windows 11 for ARM or one of the Linux systems under Download Linux." |
| 5.15 | AVM/Tour.swift:49 (spoken and shown) | "Report a Problem, in the Help menu, sends Guest House's log to the Guest House team." | It copies a report to the clipboard and opens a GitHub page; nothing is sent until the user sends it (AVM/ProblemReporter.swift:35) | "Report a Problem, in the Help menu, puts a report on the clipboard and opens a page to paste it into. Nothing is sent until you send it." |
| 5.16 | AVM-TESTER-GUIDE.md:403-404 | "the new machine now has its own heading, its specifications, and its Start and Delete buttons" | Row is in a table; buttons are under "Controls for" (guide's own section 5) | "the new machine is a row in the table, with its buttons under Controls for its name" |
| 5.17 | README.md:640 against 586-596 | "applies the eight patches" | The same file lists thirteen (seven QEMU, one each GStreamer, usbredir, libslirp, GLib, two for ANGLE and libepoxy) | Make the number match (developer text) |
| 5.18 | appcast.xml:4-5 | "AVM Updates" / "Update feed for AVM, the Accessible Virtual Machine." | The app is Guest House | "Guest House Updates" / "Update feed for Guest House." |
| 5.19 | README.md:30; file name | `AVM-TESTER-GUIDE.md` | The guide's own title is "Guest House Tester Guide" | Rename to GUEST-HOUSE-TESTER-GUIDE.md when convenient, and fix the three places that name it |
| 5.20 | README.md:688 | "`Tools/test-linux-install.sh …` does the same for Ubuntu, Debian…" | "The same" points at nothing: the Windows section it referred to now comes after it (README.md:694) | "runs a complete Linux install with no one at the screen" |

Not stale, checked: no mention of the iPhone receiver or the key-layout remaps remains in the three documents. README.md:350-355 correctly says Option and Command are sent as printed.

Who is affected: every reader; most of all a blind tester who follows a written step to a control that is not there and cannot scan the window to find where it went.

#### 6. The same thing has different names (3.2.4 AA)

| Thing | Names found, with one place each | Use everywhere |
|---|---|---|
| Ending a machine normally | "Shut Down" (dashboard button); "Stop \(guest)" (views/VMView.swift button); "try Stop again" (VMView.swift:646, spoken); "Stop the virtual machine first" (ContentView.swift:816); "Stop \(guest) to make the disk larger." (SettingsView.swift:354, also 387, 738, 1039, 1529); "is stopped" (ContentView.swift:1634, Speak Status) against the table's "Shut down"; "Stop Ubuntu" and "**Stop** shuts Ubuntu down" (guide:1211, 1301); "ordinary Stop" (release note 0.4.61) | "Shut Down" for the button and the act; "shut down" for the state |
| Ending it at once | "Force Stop" (buttons); "turned off" (ContentView.swift:1222); "Quit and Stop" (app/AVMApp.swift); "turns Windows off at once" (guide:674) | "Force Stop" as the name; "turns it off at once" as the explanation |
| The main window | "dashboard" (README, guide, MacSetupView.swift:223); "Virtual Machines List" (menu, AVMApp.swift:1625); "Guest House's list" (MachineSessions.swift:120, 439); "Guest House's main window" (MachineSessions.swift:519); "Your Virtual Machines" (heading, ContentView.swift:448); "Virtual machines" (README.md:43) | One name. "the Virtual Machines list" matches the menu |
| Putting the keyboard in a machine | "Enter" / "Enter Windows" / "Enter macOS"; "Give macOS the Keyboard" (AVM/MacGuest.swift); "Type in \(appName)" (AVMWindowsApp/main.swift:208); spoken "Entering Windows" | Keep "Enter"; rename the macOS bar button "Enter macOS" |
| Turning on the guest's VoiceOver | "Turn On VoiceOver in macOS" (bar button); "Pass Command-F5 to macOS" (menu, AVMApp.swift:396) | One name for both |
| Coming back | "Return to Mac" (VMView button); "Entering Mac" (spoken); "the escape hatch" (guide, 6 times) | Keep the button and the spoken line; define "escape hatch" once or drop it |
| Restore point | "Save a Restore Point…" (SettingsView); "Save Restore Point…" (dashboard row, and spoken at SettingsView.swift:840); "Take Restore Point" (MacSetupView); "takes a restore point" (many) | "Save a Restore Point…" |
| A machine | "virtual machine", "machine" (most text); "VM" (VMManager.swift:4717 "A VM is already running"; guide:911 "the VM is booting"; ROADMAP.md:33); "guest" (ROADMAP.md:24-27, 75, 89; guide:456, 1108, 1578) | "virtual machine" first, "machine" after; never "VM" or "guest" in user text |
| The wizard | "Setup Wizard" (button, guide); "setup wizard" (README.md:136, 313) | "Setup Wizard" |
| Login setting | "Open Guest House when you log in" (toggle); "Open at Login" (BackgroundMode.swift:249, spoken); "Open Guest House When You Log In" (Tour.swift:53); "opening Guest House at login" (README.md:61) | The toggle's own words |
| Menu paths | "Help > Report a Problem" (README.md:34, 613); "choose File, then Save Diagnostic Log" (README.md:552); "Virtual Machine > Enter macOS" (guide:1484); "choose Help, then Report a Problem" (spoken) | "choose Help, then Report a Problem": it is also what a screen reader says well |
| Key names in documents | "VO-Command-H" (README.md:46) / "VoiceOver-F8", "VoiceOver-Space", "VoiceOver-M" (guide:163, 364, 762); "Windows+X" (guide:1157) against hyphens elsewhere; "Ctrl-Alt-Delete" (menu and guide:634) against "Control-Alt-Delete" (guide:635, 703); "Fn with Backspace" (guide:724) against "Function-Delete" (guide:698) | "VO-" after one expansion; hyphens; "Control"; "Fn" |
| Key names in speech | With hyphens: "Command-Shift-E" (GuestRepair.swift:96), "Command-F5" (MacGuest.swift:705, 891), "Control-Command-Escape" (FocusLockManager.swift wayOut), "Command-Shift-V" (AVMApp.swift:540). With spaces: "Command Shift E" (MachineSessions.swift:443, 452; FocusLockManager.swift:280, 373), "Command F5" (InputMonitoring.swift:75; USBHelperClient.swift:375), "Control Command Return" (VMManager.swift:1047, 1055, 2375), "Command Shift L" (AVMApp.swift:1031), "Ctrl Alt Delete" (AVMApp.swift:507) | One form in speech. Spaces are safest (finding 9) |
| System Settings pane | "Privacy & Security" (InputMonitoring.swift:44, spoken; README.md:347) against "Privacy and Security" (LocalNetworkAccess.swift:76; VMManager.swift:6118; WindowsISODownloader.swift:99) | "Privacy and Security" in speech; Apple's own "Privacy & Security" in print |
| Login Items path | "In Login Items in System Settings" (BackgroundMode.swift:256); "in System Settings, General, Login Items" (BackgroundMode.swift:412); "under General, then Login Items and Extensions" (USBHelperClient.swift:367, 642) | "in System Settings, under General, then Login Items and Extensions" |
| Spelling | "licence" (README.md:277, 323; guide:389; notices) against "license" (README.md:23, 294, 604-613); "colour" (AppPreferencesView.swift:189) | "license", "color", as the rest of the app |

Who is affected: users with cognitive disabilities, and screen reader users who search a window or menu for the exact word a message used.

#### 7. Reading level (3.1.5 AAA)

Flesch-Kincaid grade, computed over the text with code, links and headings removed. Lower secondary is taken as grade 9 or below.

| Text | Grade | Words per sentence | Sentences of 30 words or more |
|---|---|---|---|
| Spoken lines (515 literals) | 4.4 | 9.2 | 6 |
| Alerts (92 texts) | 5.8 | 12.7 | 6 |
| Tester guide | 7.6 | 15.4 | 41 of 467 |
| Release notes, newest 10 | 8.1 | 19.3 | 12 of 84 |
| README, user sections (lines 1-555) | 9.4 | 20.2 | 44 of 252 |

Spoken lines and alerts pass comfortably. The guide and the notes pass on average but have long sentences. The README's user sections are just above the line. The 165 release-note list items average 43 words; 10 are over 80 words, the longest 109.

The ten hardest sentences, with plainer versions:

1. README.md:339-344, 64 words. "macOS lets only a privileged process take a keyboard over, so Guest House's helper (the one that connects USB devices) holds it and passes its keys to Guest House alone; it never takes the built-in keyboard or your only keyboard, gives it back when Windows stops or Guest House quits, takes it again if it disconnects and comes back, and never records a key."
   Plainer: "macOS only lets a trusted helper take over a keyboard. Guest House's helper, the one that connects USB devices, holds the keyboard and passes its keys to Guest House only. It never takes the built-in keyboard or your only keyboard. It gives the keyboard back when Windows stops or Guest House quits. If the keyboard disconnects and comes back, the helper takes it again. It never records a key."
2. AVM-TESTER-GUIDE.md:1549-1555, 79 words. "A second switch, **Include features used, install results and unexpected quits**, adds a little more, and is asked about separately if you had already said yes: which features were used since the last message, by fixed names only (a shared folder, Save, Install Apps and so on); whether installs of Windows or Linux started, finished or failed; which screen readers your machines were set up with; whether Guest House closed unexpectedly; and roughly how long you have used it."
   Plainer: "A second switch, **Include features used, install results and unexpected quits**, adds a little more. If you had already said yes to the first, Guest House asks about this one separately. It adds:" then five list items: "Which features were used since the last message, by fixed names only, such as a shared folder, Save or Install Apps." "Whether installs of Windows or Linux started, finished or failed." "Which screen readers your machines were set up with." "Whether Guest House closed unexpectedly." "Roughly how long you have used it."
3. README.md:58-64, 72 words. "Guest House's own Settings are Command-Comma from any Guest House window, or **Guest House Settings…** on the dashboard, in four categories in the same kind of toolbar: **General** (checking for updates, What's New), **Startup and Background** (opening Guest House at login, running in the background with a keyboard for Windows, the second monitor), **Watching Machines** (see below), **Keyboard** (Caps Lock as the screen reader key in Windows) and **Devices** (Restart USB Helper)."
   Plainer: "To open Guest House's own Settings, press Command-Comma in any Guest House window, or choose **Guest House Settings…** on the dashboard. They have five categories, in the same kind of toolbar:" then a list: "**General**: checking for updates, What's New." "**Startup and Background**: opening at login, running in the background, the second monitor." "**Watching Machines**: see below." "**Keyboard**: Caps Lock as the screen reader key in Windows." "**Devices**: Restart USB Helper."
4. README.md:34-39, 58 words. "**Help > Report a Problem** asks which machine it's about and three short questions, all optional, then puts a report on the clipboard (your answers, the machine's system and version, Guest House's and the Mac's versions, and the end of the diagnostic log, without your user name) and opens a new issue for you to paste it into."
   Plainer: "Choose Help, then **Report a Problem**. It asks which machine the problem is about, and three short questions. You can leave any of them empty. Guest House then puts a report on the clipboard and opens a new issue for you to paste it into. The report has your answers, the versions of the machine's system, Guest House and your Mac, and the end of the diagnostic log. It never has your user name."
5. AVM-TESTER-GUIDE.md:285-289, 55 words. "Guest House refuses, and says why, if the machine is running, if a macOS machine is **saved** rather than shut down (start it and shut it down from macOS first), if Windows or Linux hasn't finished installing (start it once, let it reach the desktop, shut it down), or if the drive doesn't have room."
   Plainer: "Guest House refuses to export, and says why, in four cases:" then a list: "The machine is running." "A macOS machine is saved, not shut down. Start it, then shut it down from macOS." "Windows or Linux hasn't finished installing. Start it once, let it reach the desktop, then shut it down." "The drive doesn't have room."
6. README.md:250-254, 55 words. "A Windows machine also takes the contents of its security chip, the TPM, so a PIN keeps working; if that can't be copied, Guest House says so when the export ends, and Windows may then ask for your PIN to be set up again, or for a BitLocker recovery key if its drive is encrypted."
   Plainer: "A Windows machine also takes the contents of its security chip, the TPM, so your PIN keeps working. If the chip's contents can't be copied, Guest House says so when the export ends. Windows may then ask you to set up your PIN again. If its drive is encrypted, it may ask for your BitLocker recovery key."
7. README.md:136-140, 54 words. "The setup wizard downloads installers too: **Download Windows 11 for ARM…** gets Windows straight from Microsoft's servers, the way Microsoft's Media Creation Tool does, with no web page to use, and makes it into an installer (about 4.5 GB to download, 20 GB free while it works; **Use Microsoft's Page Instead** is still there)."
   Plainer: "The Setup Wizard can download installers too. **Download Windows 11 for ARM…** gets Windows straight from Microsoft, with no web page to use, and makes it into an installer. The download is about 4.5 gigabytes, and your Mac needs 20 gigabytes free while it works. To use Microsoft's web page yourself, choose **Use Microsoft's Page Instead**."
8. README.md:454-458, 54 words. "Choose Kali's arm64 installer (Download Linux… gets the netinstaller from cdimage.kali.org) and Guest House installs Kali the way it installs Debian, whose installer Kali uses: Kali's own mirror, the GNOME desktop rather than Kali's default Xfce (GNOME's sign-in screen speaks with Orca), and Kali's default tool set, with Orca speaking from the first boot."
   Plainer: "Choose Kali's installer for ARM. **Download Linux…** gets it for you. Guest House installs Kali the way it installs Debian. You get the GNOME desktop, not Kali's usual Xfce, because GNOME's sign-in screen speaks with Orca. Kali's usual tools are installed, and Orca speaks from the first start."
9. AVM-TESTER-GUIDE.md:853-856, 41 words. "If you give the name of an account the machine already has, that account's password becomes the one you typed, once; a password you change later inside the machine is left alone unless you type a new one in Guest House."
   Plainer: "If the machine already has an account with that name, Guest House changes that account's password to the one you typed. It does this once. If you later change the password inside the machine, Guest House leaves it alone, unless you type a new one in Guest House."
10. views/SetupView.swift:508 (spoken), 36 words. "That folder is synced by iCloud, so Guest House won't keep a virtual machine there: iCloud can move the machine's disk off this Mac to make room, and copies of it would upload as it runs."
    Plainer: "iCloud syncs that folder, so Guest House won't keep a virtual machine there. iCloud could move the machine's disk off this Mac, and would upload it again and again while it runs."

Who is affected: readers with cognitive or learning disabilities, people reading in a second language, and braille readers, for whom a 60-word sentence is several display lines with no place to rest.

#### 8. Jargon and abbreviations with no definition, and no glossary (3.1.3 AAA, 3.1.4 AAA)

No glossary exists in the app or in any document. Defined well where first used: ISO ("installation disc image (ISO)", guide:30), TPM ("its security chip, the TPM", README.md:251), IPSW ("an installer file (IPSW)", guide:1475), Orca ("Ubuntu's screen reader", guide:1264), UTM (guide:270), checksum is not defined but its use is explained.

Used in text an end user meets, never defined:

| Word | Where (one example each) |
|---|---|
| QEMU | Spoken: "part of Guest House is missing (QEMU)" (VMManager.swift:1449). On screen: "QEMU can't save 3D graphics yet" (SettingsView.swift:575, 615), "a faster connection that QEMU can save" (SettingsView.swift:626). README.md:265 "QEMU arguments"; release note 0.4.58 |
| QMP, XPC, swtpm | Spoken errors, finding 4 |
| guest agent, agent | Spoken: "\(machine)'s guest agent isn't answering" (GuestRepair.swift:60; Windows3D.swift:59; VMManager.swift:5707); "its agent" (VMSession.swift:235-247) |
| helper, USB helper | Spoken about 20 times; explained only in Settings, Devices (AppPreferencesView.swift:263) |
| avmctl | Spoken (ControlServer.swift:44, 54) and on screen (SettingsView.swift:438). Not in the README or the guide at all |
| SPICE, spice-webdavd, SPICE agent | README.md:284, 480; guide:1291; SettingsView.swift:1493 |
| ARM64, Arm64, arm64, aarch64, x64, amd64, x86_64 | README.md:4; guide:20, 41; spoken "ISO for Arm64" (WindowsISODownloader.swift:107). Five spellings of two ideas |
| virtio, vioserial, UEFI, edk2, firmware | README.md:277; guide:1161-1164 |
| xrdp, SELinux, LVM, XFS, btrfs, EPEL, YaST, AutoYaST, wheel group, zsh, netinst | Guide:1344-1460; README.md:472, 508 |
| SHA-256, checksum | README.md:103 |
| HID | Guide:808, 816 |
| VO | README.md:46 and guide throughout ("VO-Command-H"); never expanded as "the VoiceOver keys, Control-Option" |
| VM | Guide:911; ROADMAP.md:33, 77; VMManager.swift:4717 |
| API key | AppPreferencesView.swift:194, 204 |
| Secure Boot, BitLocker, Insider builds | README.md:270-276 (explained by use only) |
| Idioms | "the escape hatch" (guide:489 and five more); "like pulling the plug" (alerts; clear in context); "a dice roll" (guide:1106); "pegging the processor" (guide:984); "stranded in recovery" (guide:1014); "behind Guest House's back" (guide:942) |

Smallest fix: add a section "Words used in Guest House" at the end of the tester guide with one line each for: virtual machine, installer file (ISO), ARM, helper, guest agent, QEMU, TPM, Secure Boot, restore point, checksum, VO keys, HID, Remote Desktop, avmctl. In speech and on screen, replace "QEMU" with "Guest House" or "the machine's engine", and "guest agent" with "Guest House's agent in the machine" the first time in each message. Expand "VO" once per document: "VO means the VoiceOver keys, Control and Option held together".

#### 9. Words a speech synthesizer will say badly, in spoken lines (3.1.6 AAA)

Good: units are spelled out in speech ("gigabytes", "percent", "minutes") while the screen shows "GB" (AVM/DiskWatch.swift:122-128 keeps separate shown and spoken forms). No symbols, arrows, slashes or "⌘" were found in any spoken literal. "Command-Grave, the key above Tab" (Tour.swift:29) is a model.

To fix:

| File:line | Spoken text | Problem | Say instead |
|---|---|---|---|
| app/AVMApp.swift:507 | "Ctrl Alt Delete didn't reach \(machine)." | "Ctrl" is read letter by letter or as "control" depending on the voice | "Control Alt Delete" |
| AVM/ControlServer.swift:44, 54 | "…can't be reached by avmctl or Send to Virtual Machine" | "avmctl" is unpronounceable | "the avmctl command", or "the command line tool, A V M control" |
| app/AVMUpdater.swift:222 | "Guest House \(version) is available." | "0.4.64" may be read "zero point four point sixty-four" | "Guest House version 0 point 4 point 64" built for speech |
| VM/VMManager.swift:1519; views/SettingsView.swift:1454 | "use \(addresses.name), or \(addresses.ip)" | A host name with a hyphen and ".local", then an IP address and port, read at speed | Speak the name only, then "The address is also in its Settings, under Remote Desktop." |
| VM/VMStore.swift:264 | "The list you had is kept as configurations-before-restore-\(stamp).json." | A file name with a time stamp | "The list you had is kept beside it, as a file whose name starts configurations before restore." |
| VM/WindowsISODownloader.swift:337-342; views/WindowsAutoDownload.swift:322; views/SetupView.swift:801; AVM/MacSetupView.swift:143 | "\(iso.lastPathComponent) is ready…" | Names such as "Win11_25H2_English_Arm64_v2.iso" | "The Windows installer is ready." Keep the file name on screen |
| VM/VMManager.swift:6092 | "they're named with (Mac) at the end" | Brackets are silent at most punctuation levels | "they're named with the word Mac at the end" |
| AVM/InputMonitoring.swift:44 | "under Privacy & Security" | "&" depends on the voice | "Privacy and Security" |
| VM/WindowsISODownloader.swift:107 | "Choose Windows 11 multi-edition ISO for Arm64, then your language, then the 64-bit download." | "Arm64" may be read "arm sixty-four" or spelled | Acceptable; hand check 3 |
| AVM/MachineDrives.swift:260, 262 | "The README's section on making a disk larger" | "README" is read "read me" by most voices, but it points to a document outside the app | See finding 4b |
| AVM/USBHelperClient.swift:919, 960; USBRedirectController.swift:626; VMManager.swift:1449 | "XPC call", "QMP device delete", "(QEMU)" | Letter strings with no meaning to the listener | Remove (finding 4a) |
| Mixed "Command-Shift-E" and "Command Shift E" | 11 lines with spaces, about 25 with hyphens | With VoiceOver punctuation set to All, the hyphen form is read "Command dash Shift dash E" | Use spaces in spoken strings |
| AVM/GuestWatch.swift:166 | "\(machine) stopped with an error. On its screen: \(lines)" | Text recognised from a blue screen, including stop codes | Fine as information; add "Next:" (finding 4b style) |

"Read Screen" and "couldn't be read" are clear from context. Times and dates are not spoken in any literal I found; restore-point dates are shown, not spoken.

#### 10. Structure of the documents and release notes (1.3.1 A, 2.4.6 AA, 2.4.10 AAA)

Good: all three Markdown files have one level-1 heading and no skipped level. Lists are real Markdown lists. No tables are faked with spaces, no ASCII art, no emoji, no images. Release notes in the appcast are real `<ul><li>` lists. Quoted announcements use block quotes.

To fix:

- 10.1 What's New window (app/AVMUpdater.swift:634-652). The window title and each "Guest House \(version)" line are both marked as headings with no level, so VoiceOver gives them the same rank. The bullet is a hidden "•" beside a plain text, so the changes are not a list and VoiceOver gives no count. Fix: `.accessibilityHeading(.h1)` on the title and `.h2` on the version; wrap each version's changes so they are one group labelled "Changes in \(version)", or prefix each change's accessibility label "\(n) of \(count)".
- 10.2 Bold text standing in for headings. Tester guide: about 45 bold run-in heads, for example "**Updates.**" (150), "**Delete asks first.**" (243), "**Export and Import: backing a machine up, or moving it.**" (254), "**Copying and pasting.**" (669), "**Getting the Fedora ISO.**" (1326). They cannot be reached by heading navigation. Section 11 "Connecting devices" is one bulleted list 128 lines long (708-835), with single bullets of 20 lines (712-732, 804-823). Section 5 runs 105 lines with no subheading. README "The dashboard and Settings" (41-146) covers eleven topics under one heading. Fix: turn each bold run-in head into a level-3 heading, and split section 11's list into level-3 headings: Keyboards, Command-Tab, Guest House's own Settings, Background and login, Monitors, Mouse and trackpad, Sound, USB devices, Bluetooth devices, Microphone and camera, USB storage.
- 10.3 A heading that does not describe its content. AVM-TESTER-GUIDE.md:609 "Guest House's own commands (Mac side)" begins with two bullets about the Disk column and Install Apps (611-618) before any command. Move them to section 5.
- 10.4 Headings out of place. "### Remote Desktop from the Windows App" (839), "### Sharing a folder" (867) and "### When the Mac sleeps" (875) sit under "11. Connecting devices" after a rule; "### If speech lags behind your keys" (931) sits under "12. Sounds and announcements" after a rule. Each is reachable but its parent does not describe it. "### Fedora Workstation", "### Kali Linux" and the rest (1315-1427) sit under "16. Ubuntu instead of Windows". Rename section 16 "Linux instead of Windows".
- 10.5 Appcast. 31 older items (0.4.15 down to 0.2.0) have no description. A user more than 49 versions behind sees blank notes for those. Low; no fix needed unless old notes are wanted.
- 10.6 Release-note list items are paragraphs: 10 of 165 are over 80 words. Split an item when it changes subject.
- 10.7 Resources/THIRD-PARTY-NOTICES.txt: plain text with underlined headings and hanging indents for continuation lines. Reads in order; acceptable for a notices file.

#### 11. Links and titles (2.4.9 AAA Fail; 2.4.2 A Partly)

- Bare URLs as the only link text: AVM-TESTER-GUIDE.md:13, 14, 52, 122, 1151, 1153, 1604; ROADMAP.md:17; README.md:600, 601. Each has its purpose in the sentence before it, so 2.4.4 passes. Out of context, a links list reads ten raw addresses; lines 1151 and 1153 are 120 and 90 characters. Fix: `[Microsoft's Windows 11 for ARM download page](https://…)`, `[CrystalFetch on GitHub](…)`, `[the virtio-win 0.1.285 driver disc, 700 MB](…)`, `[the SPICE agent installer 0.10.0, 2 MB](…)`, `[Guest House issues](…)`.
- README.md:30: link text is the file name "AVM-TESTER-GUIDE.md". Fix: "[Guest House Tester Guide](AVM-TESTER-GUIDE.md)".
- README.md:33: link text "issues" is acceptable.
- appcast.xml:4: channel title "AVM Updates" (finding 5.18). Item titles "Version 0.4.64" are fine.

#### 12. A 15-second limit that cannot be extended (2.2.1 A)

Where: VM/VMSession.swift:232. Spoken: "\(name) is still shutting down. It may be asking whether to save your work; enter it to answer. In 15 seconds Guest House makes it shut down, closing its apps without saving."

The user is told, has 15 seconds, and has no way to ask for more time. Entering the machine and answering a save question by screen reader in 15 seconds is not realistic. 2.2.1 asks for at least 20 seconds' warning and a simple way to extend.

Other limits found, lower risk: Command-F5 passes to macOS "within 10 seconds" (guide:1508; the user starts it and can start it again); a Windows app that "wasn't signed in within ten minutes" (WindowsApps.swift:854; can be opened again).

Smallest fix: make it 30 seconds and add "Press Command-Shift-E to enter it; Guest House then waits." Cancel the forced step when the user enters the machine.

#### 13. Instructions that lean on position or sound (1.3.3 A, minor)

- README.md:190: "There are three choices. From left to right, they are:". The names follow, so nothing is lost. Fix: "There are three choices, in this order:".
- views/SettingsView.swift:1612 (hint): "Guest House will follow the setting above for this device again." Fix: "…follow the When plugged in setting for this device again."
- AVM-TESTER-GUIDE.md:480-490, 895-898 and Tour.swift:36: rising and falling notes. Always paired with the words "Entering Windows" and "Entering Mac". Pass.
- AVM-TESTER-GUIDE.md:455-460: the Windows startup sound "is your cue", then "its absence proves nothing" and the same steps either way. Pass.
- AVM-TESTER-GUIDE.md:926: "A Basso alarm with recovery guidance". The guidance is in words. Pass.

#### 14. Where to get help is said in different ways, and help is not in the app (3.2.6 A Partly; 3.3.5 AAA Partly)

- The Help menu is in one place with a steady order (app/AVMApp.swift:698-735): Take the Guest House Tour, What's New in Guest House, Control-Alt Keys with VoiceOver On, Restore the Machine List from a Copy…, Report a Problem…, Guest House README on GitHub, Open Source Licenses.
- Failure messages point to help in seven ways: "report the problem from the Help menu" (ControlServer.swift:54; GuestRepair.swift:81; VMStore.swift:390; ContentView.swift:193; VMManager.swift:2375); "choose Help, then Report a Problem, to send the details" (QuietFailureLogic.swift); "report it with the diagnostic log" (VMManager.swift:2474, 3394); "save the diagnostic log and report the problem" (VMManager.swift:1949); "check the diagnostic log and report this" (USBHelperClient.swift:311); "check Login Items, then the diagnostic log" (USBHelperClient.swift:919); "save the diagnostic log from the File menu, then stop the virtual machine" (VMManager.swift:2502). The README says "Please open an issue" (165, 552); the guide gives a URL (1604). Fix: one sentence everywhere: "choose Help, then Report a Problem."
- Context help: the app has no tooltips (`.help(` is never used) and no Help book. It has 128 accessibility hints and a caption under most settings, which is good. "Guest House README on GitHub" opens a web page: it needs the internet and leaves the app, and the README is not the user guide (the tester guide is). Fix: add "Guest House Tester Guide" to the Help menu, and ship a copy of the guide inside the app so help works offline.

#### 15. A raw shell command is typed in front of the user (advisory under 3.3.2 A, which passes; guest text)

Where: AVM/GuestRepair.swift:37-38. Guest House types into a Linux terminal: `pkexec sh -c 'printf "(typepermissive virt_qemu_ga_t)\n" > /tmp/avm.cil && semodule -i /tmp/avm.cil'`, and Orca reads it before a password prompt. The Mac alert first says "Guest House will type one command in \(machine), and \(machine) will ask for your password." (GuestRepair.swift:70), which is enough to pass. A user asked for an administrator password right after hearing that line has no plain statement of what it does. Fix: add to the alert: "The command lets Guest House's agent in \(machine) run commands, which Send File and Remote Desktop need."

Other guest text read and found clear: "Clipboard sharing with your Mac is on. You can close this window." (AVM/MacClipboard.swift:186-187, spoken and printed). The Windows helper shows no window; its six reply strings (Resources/windows-apps/AVMWindowsApps.cs:166-253) reach the user only through `spokenReason` (AVM/WindowsApps.swift:936-942), which turns unknown ones into "something in Windows stopped it; the details are in Guest House's log". autounattend.xml shows the user nothing.

### (c) Hand checks a person must do

1. Braille. With a braille display and VoiceOver on, trigger an announcement with Guest House in front and one with it behind (Command-Shift-I works with the keyboard in a machine). Does the text appear on the display, and for how long? Then turn off "Allow VoiceOver to be controlled with AppleScript" and repeat from behind: I expect nothing on the display (finding 1).
2. Sound and speech together. Listen to a failure with VoiceOver speaking: does Basso mask the first word? Listen to "Entering Windows" with NVDA starting to talk.
3. Pronunciation by ear, in the user's own VoiceOver voice and in the system voice: every line in finding 9, plus "Guest House 0.4.64 is available", "amena-pc.local", "Arm64", "README", "(Mac)", and one hyphenated shortcut with punctuation set to All.
4. 1.4.7-style check: is any Guest House sound still playing when speech begins, at the user's usual speech rate?
5. Language. In Sparkle's update window, inspect whether the release-note web view has `lang="en"`; check the built app's Info.plist for `CFBundleDevelopmentRegion`; with VoiceOver's language detection on, confirm the notes are read with an English voice on a Mac set to another language.
6. Debug menu. Confirm the "Debug" menu (app/AVMApp.swift:312-340) is absent from the release build; if present, its three spoken lines belong in finding 4a.
7. 3.3.6. For each window that saves or sends something, confirm it can be undone, checked or confirmed. Not done here.
8. The 70 or so spoken lines that pass a variable and were not traced (for example VM/VMManager.swift:1024, 1173, 1236, 1436, 1461, 1749, 2394; views/SettingsView.swift:1715-1881, 2035; views/SetupView.swift:826, 833; views/LinuxISODownload.swift:208; views/WindowsAutoDownload.swift:144, 340): read each source string for a next step and for raw text.
9. The 93 accessibility hints not read.
10. Rendered documents. Open README.md and the guide on GitHub with VoiceOver: confirm heading levels, list counts and that the `fork-only` comments are silent.
11. README.md:212 and AVM-TESTER-GUIDE.md:833-835 say of USB drives "I'm working with Apple on a fix." Confirm this is still true before the next release; I could not check it from the code.
12. Reading level with real readers: ask one tester who reads braille to follow section 11 of the guide and say where they lost their place.

