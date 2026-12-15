# Guest House — accessible virtual machines

Guest House is a Mac app for blind and low-vision people. It installs and
runs Windows 11 on your Mac, and you do every step with VoiceOver. No
sighted help is needed. When something fails, Guest House says what
failed and what to do next.

Windows runs in a virtual machine: a computer made of software, running
in a window on your Mac. Guest House uses Windows 11 for ARM. ARM, also
written ARM64, is the kind of processor in an Apple Silicon Mac.

Guest House can also install Ubuntu Desktop for ARM, Debian, Fedora
Workstation, Kali Linux, AlmaLinux, Rocky Linux or openSUSE Tumbleweed.
Each installs with no installer questions, and the Orca screen reader
speaks from the first start. Section 16 of the tester guide has the
details. Guest House can also run macOS itself, from Apple.

Guest House is in early testing. Testers get it as a disk image, a DMG
file, that Apple has checked.

<!-- fork-only -->
## About this repository

Guest House is a fork of Allison Meloy's Accessible Virtual Machine,
[allisonfm85/accessible-virtual-machine](https://github.com/allisonfm85/accessible-virtual-machine).
A fork is a copy of a project that goes its own way. Amena Thomas (Full
Circle AT LLC) maintains Guest House. It has its own name, builds, issues
and updates, so that nobody takes one app for the other. Until November
2026 this fork was released under the original's name. Allison designed
and built the original. Guest House adds to it under the same license,
the GNU General Public License (GPL) version 2. A copy installed under
the old name updates to Guest House from inside the app. It brings its
machines and settings with it.
<!-- /fork-only -->

## For testers

Start with the [Guest House Tester Guide](AVM-TESTER-GUIDE.md). It covers
everything from getting a Windows installer to reporting problems.

## Getting help and reporting a problem

Help is in Guest House's Help menu:

- **Take the Guest House Tour** walks you through Guest House one step at
  a time. It takes about ten minutes.
- **What's New in Guest House** says what changed in recent versions.
- **Control-Alt Keys with VoiceOver On** says how to press Control-Alt
  keys in a machine while VoiceOver is on.
- **Restore the Machine List from a Copy…** brings back your list of
  machines from a copy that Guest House kept.
- **Report a Problem…** makes a report for you, as described next.
- **Guest House README on GitHub** opens this document.
- **Open Source Licenses** opens the folder of license texts.

To report a problem, choose Help, then Report a Problem. It asks which
machine the problem is about, and three short questions. You can leave
any of them empty. Guest House then puts a report on the clipboard and
opens a new GitHub issue for you to paste it into. You need to be signed
in to GitHub. The report has your
answers, the versions of the machine's system, Guest House and your Mac,
and the end of the diagnostic log. It never has your user name. Nothing
is sent until you send it. To send every log file by email instead,
choose **Email the Whole Log…** in the same window.

To keep a copy of the log yourself, choose File, then Save Diagnostic
Log.

If Guest House fails without saying anything, the silence itself is a
bug worth reporting.

## The Virtual Machines list and Settings

### The Virtual Machines list

Guest House's main window is the Virtual Machines list. To open it,
choose Window, then Virtual Machines List, or press Command-Shift-L.
Older release notes call it the dashboard.

Your virtual machines are in a table, named "Virtual machines". Its
columns are Name, Status, System, Cores, Memory, Disk and Drive.
VoiceOver reads it as a table. Each machine's name is a heading, so
VO-Command-H goes from machine to machine. VO means the VoiceOver keys:
Control and Option held together.

Return, or a double-click, starts the chosen machine. If the machine is
running, Return enters it: your keyboard goes into the machine.
VO-Shift-M opens the machine's other actions. All its buttons come after
the table, under the heading "Controls for" and its name.

After the controls is the **Status** heading. It says what Guest House
is doing. It also shows the last thing Guest House said, as "Last
message:" and the words. So a message you missed can be read there.

The window can be made narrow, down to 480 points wide. Long names wrap
onto more lines, and each row is tall enough to click or tap easily.

### A machine's Settings

A machine's Settings come in five categories: **General**, **Sharing**,
**Devices**, **Display and Sound** and **Startup and Recovery**. The
categories are in a toolbar named "Categories", at the start of the
window. Interact with it, then press VO-Right and VO-Space to choose
one; the one showing says "selected". Command-1 to Command-5 choose one
too, and VoiceOver says which. Save Settings keeps the
changes made in every category. In the Virtual Machines list,
Command-Option-Comma opens the selected machine's Settings.

### Guest House's own Settings

To open Guest House's own Settings, press Command-Comma in any Guest
House window, or choose **Guest House Settings…** in the Virtual Machines
list. They have five categories, in the same kind of toolbar:

- **General**: checking for updates, What's New, text size, and speech
  and sounds. The sections after this list describe the last two.
- **Startup and Background**: Open Guest House when you log in, running
  in the background with a keyboard for Windows, and the second monitor.
- **Watching Machines**: described in the next section.
- **Keyboard**: Caps Lock as the screen reader key in Windows.
- **Devices**: Restart USB Helper.

### Text size

**Text size**, under General, makes the text in Guest House's own
windows larger. The choices go from 100 to 200 percent. Windows that are
open change when you open them again. It doesn't change the text inside
a virtual machine.

### Speech and sounds

These are under General too.

- **Volume of Guest House's own voice** is a slider, from 10 to 100
  percent. This is the voice Guest House uses when VoiceOver is off.
  **Try It** speaks a line at that volume. It doesn't change VoiceOver's
  volume.
- **Play sounds** turns the short sounds with each message on or off.
  With it off, Guest House still says the words.
- **Speak progress automatically** is on to begin with. Guest House then
  says how far a download, an export or a long copy has got. With it
  off, it says progress only when you ask, for example with Speak
  Progress (Command-P) in a download window. The start, the end and any
  problem are still said.
- **Hold notices that can wait until I ask** is off to begin with. With
  it on, notices that need nothing from you are kept and not spoken. A
  finished backup is one, and a new version being available is another.
  **Say Held Messages** says them. Problems, and anything you must act
  on, are always said at once.

### Hearing a message again, and stopping speech

Three commands are in the **Virtual Machine** menu. They work with your
keyboard on the Mac or in a Windows or Linux machine.

- **Say Last Message Again** (Command-Option-Shift-A) repeats the last
  thing Guest House said.
- **Say Held Messages** (Command-Option-Shift-N) says the notices that
  were held.
- **Stop Speaking** (Command-Option-Shift-X) stops Guest House's own
  voice and drops the lines waiting behind it. A failure that has not
  been said yet is kept, and said. It can't stop what VoiceOver is
  already saying. VoiceOver's Control key does that.

**Recent Messages** (Command-Shift-J) is in the Window menu. It lists
everything Guest House has said since it opened, newest first, up to 100
messages. Each starts with its time and its kind: Success, Failure or
Information. VoiceOver and a braille display read it line by line.
**Copy All** copies the list. This one needs your keyboard on the Mac.

### Watching machines

While a Windows or Linux machine runs, Guest House watches it. The
settings are in Guest House's Settings, under **Watching Machines**.

- **A screen reader that stops is started again.** Guest House presses
  the screen reader's own start key: Control-Alt-N for NVDA,
  Control-Alt-J for JAWS, Super-Alt-S for Orca in GNOME. The Windows
  screen reader chosen at setup is also started if it hasn't started a
  minute after sign-in. Guest House says when it does this. This is on
  unless you turn it off.
- **A restore point before updates.** A restore point saves a machine as
  it is, so you can put it back later. When updates are waiting, Guest
  House saves one with the machine running. It does this once a day at
  most, and keeps only the newest. If the machine doesn't come back from
  its restart within 20 minutes, Guest House says how to go back. It
  doesn't save one while devices are sent to the machine. This is off
  unless you turn it on. In testing, Windows sometimes didn't come back
  from the restart after one of these restore points.
- **Disk space.** Guest House warns when a machine's disk, or the Mac's,
  is nearly full.

### Sending a file from Finder

**Send to Virtual Machine** is in Finder's right-click menu, under Quick
Actions or Services, for any file. The file goes to the Downloads folder
in the running Windows or Linux machine. When several machines are
running, Guest House asks which one.

### The Virtual Machine menu

The **Virtual Machine** menu can also do these things:

- **Read Screen** (Command-Shift-O) reads the machine's screen aloud,
  using the Mac's text recognition. It is for screens that no screen
  reader in the machine reads yet, such as Windows Setup, startup and
  recovery pages.
- **Type Clipboard into Windows** (Command-Shift-V) types the
  clipboard's text as key presses. Use it for a sign-in box or product
  key field that won't take a paste. It types a US keyboard's
  characters. The menu item names the machine's system.
- **Install Apps…** works in Windows and Linux machines.
  - In Linux, tick from up to 17 apps that the system's own software
    sources have, such as Firefox, Thunderbird, LibreOffice, VLC and
    Audacity. The system's own package manager installs them.
  - In Windows, tick any of 39 apps. They are under headings that
    VoiceOver can move between. The first is web browsers: Chrome,
    Firefox, Brave and Vivaldi. Then come email, documents and notes,
    meetings and voice chat, and music and video. Recording and audio
    editing has Audacity, REAPER and GoldWave. The rest are reading,
    files and passwords, remote access and networks, and tools for
    developers.
  - Apps install one at a time, with no questions. Each Windows app
    comes from its maker. Guest House checks it against the checksum in
    Microsoft's public package list. A checksum is a long number that
    proves a file arrived unchanged. An app that's already installed is
    marked.
- **Speak Updates and Disk** (Command-Option-Shift-I) says how full the
  machine's disk is and how many updates are waiting.
- **Pause**, **Resume**, **Save**, **Shut Down** and **Force Stop…** act
  on the machine in front. Each menu item names the machine. They do
  what the same buttons in the Virtual Machines list do, and have no
  keys of their own, so one wrong key can't end a machine. Force Stop
  asks first. Resume also sets the machine's clock from the Mac's.
- **Windows Apps in the Dock** keeps a Windows app in the Dock and
  Applications, or removes it. A later section describes it.

The **Help** menu has **Words Guest House Uses**, a list of the
technical words Guest House uses, with a search field. It also has
**Guest House Guide**, which opens the tester guide in a window of its
own, with no internet needed. The Up and Down Arrow keys move through
it, and with VoiceOver, VO-Command-H moves to the next heading.

### A machine's window

A Windows or Linux machine's window has a bar before the machine's
screen. The bar says where your keyboard is: "Your keyboard is in
Windows", with the machine's name, or "Your keyboard is on the Mac". It
also says how to change that.

- **Enter**, with the machine's name, is on the bar while your keyboard
  is on the Mac. It puts the keyboard in the machine, as Command-Shift-E
  does.
- While the machine has your keyboard, a frame shows round its screen.
- **Control-Command-Escape** returns to the Mac. So does the pointer:
  push it against the top edge of the machine's screen and keep pushing
  for a moment.
  Guest House says why the keyboard came back. This is off when the
  machine's trackpad and mouse are off, and while the machine uses 3D
  graphics.
- **Hide this bar while the keyboard is in the machine** is a checkbox
  on the bar. VoiceOver can still reach the bar when it's hidden.
- Both are also in Guest House's Settings, under Keyboard: you can turn
  the pointer's way back off there, and hide or show the bar.
- **Shut Down** on the bar shuts the machine down normally.

The Disk column in the Virtual Machines list also shows how full each
disk is. For a machine that is shut down, the figure is from when it
last ran. A machine that hasn't reported yet, and any macOS machine,
shows how much room its disk takes on your Mac instead. That figure
includes restore points. It doesn't shrink when you delete files in the
machine.

### Sound output, and a keyboard offered once

A machine's Settings, under Display and Sound, has **Sound Output**. It
plays the machine through its own output, such as headphones. Then the
machine's screen reader and VoiceOver don't talk in the same ear.

When a Windows machine starts with a second keyboard connected, and no
keyboard is chosen for it, Guest House offers that keyboard once.

### Removing Guest House

**Remove Guest House…** in the Guest House menu removes Guest House, its
USB helper and its login item. If you choose, it removes your machines
too. Everything goes to the Trash.

### Permissions

Choose Guest House, then **Permissions…**, for a list of everything
macOS has to allow for Guest House. The list has the USB helper, Input
Monitoring, VoiceOver control, the microphone, the camera and the local
network. For each one, the window says what it is for and whether it's
allowed, and has a button to allow it. The window opens by itself only
when Guest House opens and something your setup needs isn't allowed.

### macOS set up for you

**New macOS Virtual Machine…** can set macOS up for you. Turn on **Set
up macOS for me**, and type your full name and a password. **Show the
password** shows what you typed. The first
start then goes through macOS's Setup Assistant by itself, signs in and
turns on VoiceOver. It skips the Apple Account, Siri, Screen Time and
location. You can turn any of them on later. If a screen stops it, Guest
House reads that screen aloud so you can finish.

### Opening at login

When Guest House opens at login to start a machine, only that machine
shows. Guest House stays out of Command-Tab, and the Virtual Machines
list stays hidden. They come back when you open Guest House from
Applications, the Dock or Spotlight.

### Downloading installers

The Setup Wizard is where you make a new machine. It can download
installers too.

- **Download Windows 11 for ARM…** gets Windows straight from
  Microsoft, with no web page to use, and makes it into an installer.
  The download is about 4.5 gigabytes. Your Mac needs 20 gigabytes free
  while it works. To use Microsoft's web page yourself, choose **Use
  Microsoft's Page Instead**.
- **Download Linux…** gets Ubuntu Desktop, Debian, Fedora, Kali Linux,
  AlmaLinux, Rocky Linux or openSUSE Tumbleweed from its own server.

Guest House checks that each download arrived undamaged, against its
published checksum, then chooses it as the installer. **Cancel
Download** asks first, and **Keep Downloading** is the default.

### What's New

After an update, **What's New in Guest House** says what changed. It's
in the Help menu too.

## Making a virtual machine's disk larger

A virtual machine's disk only takes up as much space on your Mac as
Windows has actually used. The disk size you choose is a ceiling. When
Windows starts running out of room, you can raise it.

1. Shut down Windows. The virtual machine must be shut down.
2. In Guest House, find your virtual machine in the list and choose its
   Settings button.
3. Raise Disk Size with the Up Arrow key, then choose Save Settings.
   Guest House makes the disk larger, checks that it worked, and tells
   you the new size. A disk can grow but never shrink.

The next time Windows starts, Guest House gives drive C the new space
and tells you its new size. On Linux, make the main partition larger
yourself.

If drive C can't take the space, Guest House says so. A recovery
partition may be in the way if you installed Windows some other way.
Don't delete partitions yourself. Choose Help, then Report a Problem.

## Adding a second drive

This is like putting another drive in a PC. The drive takes only as much
space on your Mac as you use on it.

1. Shut down the virtual machine.
2. In its Settings, under General, turn on **Add a second drive**.
   Choose a size, then choose Save Settings. If the machine was saved
   with its apps open, Guest House asks first, because its next Start is
   then a normal start.
3. Start the machine. Guest House makes the drive ready and tells you
   where it is. In Windows it is the next free letter, such as D. On
   Linux it is `/mnt/avm-data`.

Restore points put the second drive back too, along with the rest of the
machine. A restore point from before you added the drive leaves the
drive as it is. If that restore point was saved with apps open, the
machine starts as after a power cut. The drive goes along when you
duplicate or export the machine. It can't be removed yet, except by
deleting the machine. macOS machines can't have one.

## USB devices

When you plug in a USB device while Windows is running, Guest House
decides what to do from that machine's USB Devices setting. It's in the
machine's Settings, in the Devices category, under the USB Devices
heading. The setting is named **When plugged in**. Each virtual machine
keeps its own setting and its own remembered devices.

There are three choices, in this order:

- **Ask each time.** Guest House asks before sending a device to
  Windows.
- **Always use in Windows.** Devices go straight to Windows. Keyboards,
  braille displays, and other input devices still ask.
- **Keep on the Mac.** Devices stay on the Mac.

When Guest House asks, you can check "Remember my choice for this
device" so it won't ask about that device again.

You can also send a device or take it back yourself at any time. In the
Virtual Machine menu, choose **Attach USB Device…** (Command-Shift-U) or
**Return Devices to Mac…** (Command-Shift-M). Return Devices to Mac
lists every USB and Bluetooth device in the machine, each with a Return
to Mac button. Return All to Mac gives them all back. The window also
lists a Bluetooth device that is waiting to reconnect, with Keep on Mac
to stop it going back.

### What to expect

Guest House always tells you when it sends a device to Windows, even
when it does it automatically. You're never left wondering where a
device went.

If you plug in a device while you're working in Windows, or while Guest
House is in the background, Guest House lets you know it's there. It
waits to ask until you're back in Guest House on the Mac, so you aren't
pulled out of what you're doing.

If Windows is paused, Guest House holds on to the device and sends it as
soon as Windows resumes.

Some devices disconnect and reconnect when you change their mode. If a
device you sent to Windows comes back within a minute, Guest House sends
it right back to Windows without asking. The minute gives you time to
make the switch without rushing.

When Windows starts, Guest House waits until Windows has finished
starting up. Then it sends the devices you've chosen to remember for
Windows. During Windows setup, Guest House waits until setup is almost
done, since that's when most people are ready to use their devices.

### USB flash drives

USB flash drives don't work yet. macOS 27 blocks Guest House from
sending a USB storage device to Windows. I'm working with Apple on a
fix.

## Keeping a virtual machine on an external drive

In the Setup Wizard, under Where to Store It, choose **Choose a Folder
or Drive…**, then pick the drive. Guest House keeps everything for that
machine there, in a folder named Guest House Virtual Machines. The
Virtual Machines list says which drive each machine is on.

If the drive isn't connected, the list says so, and Start and Delete
refuse until you connect it. So a machine is never quietly made again on
your Mac, or forgotten while its files are on the drive.

While Windows installs, Guest House still needs about 8 gigabytes free
on the Mac itself for a short while.

## Backing up and moving a virtual machine

Shut a machine down. Then choose **Export…** among its buttons in the
Virtual Machines list, or **Export Virtual Machine…** in the Virtual
Machine menu, and pick a folder or drive. Guest House saves the whole
machine there as one folder ending in .avmvm. It says how big the copy
is, how far along it is, and when it's done.

**Import Virtual Machine…** brings it back, on this Mac or another. It
comes back as a new entry in your list, so it never collides with the
original.

Things to know:

- Passwords that Guest House kept for setup are left out.
- Guest House refuses to export a machine that is running, still
  installing, or saved and not shut down. It says the reason.
- On a drive formatted ExFAT or FAT, a disk takes its full size. A drive
  formatted APFS or Mac OS Extended keeps it small.
- An imported macOS machine keeps its identity, so it is the same Mac to
  macOS as the original. Run only one of them at a time.

## Taking a machine to UTM

[UTM](https://mac.getutm.app) is another free virtual machine app for
the Mac. **Export for UTM…** saves a copy of a Windows or Linux machine
that UTM opens: a folder ending in .utm. The command is in the Virtual
Machine menu and in a machine's actions menu.

Shut the machine down first, then choose where to save the copy. In UTM,
choose File, then Open, and choose the folder. UTM runs the machine from
where it is, so save it somewhere it can stay.

The copy has the machine's disk, its second drive if it has one, its
firmware settings, and the same virtual hardware. Firmware is the small
program that starts a computer before its system loads. So Windows and
Linux start as they did in Guest House.

A Windows machine also takes the contents of its security chip, the TPM,
so your PIN keeps working. If the chip's contents can't be copied, Guest
House says so when the export ends. Windows may then ask you to set up
your PIN again. If its drive is encrypted, it may ask for your BitLocker
recovery key.

Some things are left behind: restore points, and everything that is
Guest House's own. That includes the shared folder you chose, Remote
Desktop, the keyboard for Windows and the sound choices. The machine in
Guest House isn't changed. macOS machines can't be exported for UTM.

### Sound in UTM

The copy asks UTM to play at 48,000 samples a second. That is what Mac
speakers, AirPods and USB headsets run at. Without that, UTM assumes
44,100, and a headset that can only do 48,000 plays speech fast and
high.

For that reason, UTM's own settings for the machine show no sound card.
The sound card is in the machine's QEMU arguments instead. QEMU is the
open-source program that runs the machine, in UTM and in Guest House.
The microphone isn't passed on.

If speech is still at the wrong speed on your output device, change two
things in UTM's settings for the machine. Under Sound, choose "SPICE
with GStreamer". Then add an Intel HDA sound card, in place of the
arguments.

## Secure Boot

Secure Boot is a check, made as a computer starts, that its system
hasn't been tampered with. New Windows machines have Secure Boot, with
Microsoft's keys, so Windows Update offers Insider preview builds.
Insider builds are Microsoft's test versions of Windows.

For an older machine, shut it down, open its Settings, and turn on
Secure Boot. Guest House asks first. It keeps a copy of the old firmware
settings, and puts them back if you turn Secure Boot off. If BitLocker,
Windows' disk encryption, is on, Windows may ask for its recovery key
after the switch.

The firmware is UTM's Secure Boot build of edk2, an open-source
firmware. Its licenses ship with it, in edk2-licenses.txt.

## Copying between the Mac and Windows

Copy something on the Mac, enter Windows, and paste: it's there. What
you copy in Windows is ready to paste on the Mac straight away. This
works for text, rich text and pictures. It works through the SPICE
agent, a small program that Guest House installs in Windows. Guest House
never records what is copied. To keep the two clipboards apart, turn off
**Share the clipboard** in that machine's Settings.

## Screen readers from the first sign-in

When you make a Windows machine, Guest House can install NVDA or JAWS
for ARM, so a screen reader is talking the moment you first sign in.
Choose one. Choosing one turns the other off, because installed
together, both started at every sign-in and talked over each other. You
can install the other one yourself in Windows later.

NVDA is chosen by default. JAWS is your choice, because it needs your
own license. Without a license, JAWS runs for 40 minutes at a time.
Activate it in Windows.

JAWS installs during Windows setup. NVDA installs at your first sign-in,
as you, which is what its installer needs. Narrator speaks through setup
itself.

Guest House doesn't ship either one. It downloads each from its maker.
NVDA's newest release comes from NV Access's own update feed. JAWS's
comes from winget's public package list. winget is Microsoft's package
manager for Windows. If those can't be reached, Guest House uses a known
version.

A download is used only if it comes from the maker's own server and
matches the checksum its maker publishes. Guest House keeps the
downloads, so your next machine doesn't download them again. If a
download fails, Guest House says so, and Windows installs without that
screen reader.

## Windows in other languages

Windows Setup runs in the language of the installer file you give it.
Guest House reads the language from the file. So a French or German
installer works as an English one does.

## Answers for Windows Setup

Windows Setup has screens you can only get through with Narrator. The
Setup Wizard asks those questions instead, and writes your answers into
that machine's own answer file. They are region, keyboard, time zone,
computer name, privacy settings, and the account. Each answer is filled
in from your Mac.

The account can be a Microsoft account, which you sign in to during
setup. Or it can be a local account, made from a name and password you
type. A local account skips the sign-in screens and signs in once by
itself.

Guest House keeps the password only in Windows' scrambled form, and only
until the install disc is built. It removes the answer file once Windows
is installed. It then also deletes its copy of the install disc, about
8.5 gigabytes.

The answer file also accepts Microsoft's license terms for the edition
you chose, as a PC maker's install does. And it turns off Setup's
hardware checks (TPM, Secure Boot, memory, processor and storage), so a
virtual machine isn't refused on them.

NVDA starts with its laptop keyboard layout, since a Mac keyboard has no
Insert key or number pad. The wizard has a checkbox for it.

The first time a machine starts after Windows is installed, Guest House
says what setup installed. If something didn't install, it names it and
says how to install it.

## A keyboard for Windows

If you have a second keyboard, USB or Bluetooth, you can give it to
Windows. Choose it under **Keyboard for Windows** in the machine's
Settings, in the Devices category. While Windows runs, that keyboard
types only into Windows, whichever app is in front. Your Mac's keyboard
stays with the Mac and VoiceOver, so there is nothing to switch.

macOS only lets a trusted helper take over a keyboard. Guest House's
helper, the one that connects USB devices, holds the keyboard and passes
its keys to Guest House only. It never takes the built-in keyboard or
your only keyboard. It gives the keyboard back when Windows shuts down
or Guest House quits. If the keyboard disconnects and comes back, the
helper takes it again. It never records a key.

macOS lets even the helper take a keyboard only when Guest House is
allowed under Input Monitoring. So the first time, Guest House says so
and macOS asks. Turn on Guest House in System Settings, under Privacy &
Security, then Input Monitoring. If macOS then offers to quit and reopen
Guest House, choose Later. The keyboard goes to Windows without that.

## Option and Command in Windows

On a Mac keyboard, Option is where a PC's Windows key is, and Command is
where its Alt is. Guest House sends them as printed: Option is Alt, and
Command is the Windows key. To put them in a PC's order, remap them
inside Windows, with SharpKeys for example.

## Control-Alt keys with VoiceOver on

Your Mac's VoiceOver keeps every key held with Control-Option for
itself. In Windows and Linux, Control-Option is Control-Alt. So with
VoiceOver on, those keys never reach the machine. Examples are
Control-Alt with the arrows, to move around a table in NVDA or JAWS, and
Control-Alt-N, to start NVDA.

While VoiceOver is on and your keyboard is in a machine, hold
Command-Option instead. Guest House sends Command-Option with a key to
the machine as Control-Alt with that key:

- Command-Option-Right Arrow is Control-Alt-Right Arrow.
- Command-Option-N is Control-Alt-N.
- Add Shift for Control-Alt-Shift.

The Start menu doesn't open when you let go. With VoiceOver off, nothing
changes: Control-Option reaches the machine by itself, and
Command-Option is the Windows key with Alt, as printed.

The other way is to turn VoiceOver off with Command-F5 once your
keyboard is in the machine. Guest House turns it back on when you return
to the Mac with Control-Command-Escape.

Guest House says this the first time your keyboard goes into a machine
with VoiceOver on. It is also in Guest House's Settings, under Keyboard,
and in the Help menu, as Control-Alt Keys with VoiceOver On.

## Virtual machines in Command-Tab

Each running virtual machine is in your Mac's Command-Tab list as an app
of its own. It is named for the machine, such as "Amena-PC". It is in
the Dock too while it runs.

Press Command-Tab to switch to one, and you're in it: its window comes
forward with your keyboard in the machine. Control-Command-Escape brings
you back to the Mac, where Command-Tab takes you to another. The machine
leaves the Command-Tab list when it shuts down.

To leave a machine out, turn off **This machine in Command-Tab** in its
Settings. It's in the General category, under Command-Tab.

A Windows machine with a **Keyboard for Windows** starts out of
Command-Tab, and so do its apps. With a keyboard of its own, Command-Tab
stays the Mac's, so the Mac's keyboard never lands in Windows by
accident. You can turn either back on in the machine's Settings, in the
General category.

## Windows apps in Command-Tab

While a Windows machine runs, every app with a window open in it is in
your Mac's Command-Tab list as an app of its own. It is named for the
app and the machine, such as "Microsoft Word (Amena-PC)". It is added
when the app opens, and goes when the app closes.

Press Command-Tab to choose one, and let go. The app comes forward in
Windows, and your keyboard goes into the machine. NVDA, JAWS or Narrator
read the app as usual. A click on the app's Dock icon does the same.

If Guest House can't bring the app forward, the app's small window on
the Mac says why. Command-Shift-E in that window tries again.

A switch alone doesn't start a machine that is shut down. The app's
small window says the machine is shut down. Press Command-Shift-E there
to start it and open the app.

Control-Command-Escape brings you back to the Mac, where Command-Tab
takes you to the next app. While your keyboard is in Windows,
Command-Tab stays off, as it always has.

macOS puts these apps in the Dock too. It has no way to list an app in
Command-Tab without the Dock.

For this, Guest House puts a small helper program in Windows. It lists
the open apps and brings one forward. It shows no window. It is in
`C:\ProgramData\AVM`, and the scheduled task `\AVM\Windows Apps` starts
it at sign-in. To turn the list off, turn off **Windows apps in
Command-Tab** in the machine's Settings. It's in the General category,
under Windows Apps on the Mac.

### Keeping a Windows app in the Dock and Applications

To keep a Windows app, choose **Keep in Dock and Applications**. It is
in two places you can reach from the keyboard:

- The app's Dock menu. Go to the app in the Dock, then press VO-Shift-M
  or Control-click.
- Guest House's **Virtual Machine** menu, under **Windows Apps in the
  Dock**. It lists every Windows app that is open or kept, as "Keep
  Microsoft Word in Dock and Applications".

It is also a button in the app's small window on the Mac, when that
window shows. The app goes in the Dock, and in Applications, in the
Guest House Windows Apps folder.

You can open it from there, the Dock, Launchpad or Spotlight, even when
Guest House or the machine isn't running. Guest House opens, and the
machine starts. Once you're signed in to Windows, the app opens there
with your keyboard in it.

**Remove from Dock and Applications**, in the same places, undoes it,
and moves the app to the Trash.

## macOS virtual machines

**New macOS Virtual Machine…** in the Virtual Machines list makes a
macOS machine. Guest House gets the newest macOS your Mac supports from
Apple, or uses an installer file you have. A macOS installer file is
called an IPSW file. Guest House downloads and installs macOS, and says
how far it has got throughout.

macOS runs on Apple's own Virtualization framework. It has its own
window, with sound and a shared folder. The shared folder is My Shared
Files in the machine's Finder.

macOS's Setup Assistant offers VoiceOver itself: press Escape when it
speaks. To use VoiceOver inside the machine, turn your Mac's VoiceOver
off with Command-F5 while you work there. Command-Tab returns to your
Mac's apps.

## Debian

Choose a Debian installer for ARM, which Debian calls arm64, in the
Setup Wizard. The small network installer (netinst) from debian.org
works. Guest House installs Debian with the GNOME desktop and Orca,
exactly as it installs Ubuntu. There are no questions, and Orca speaks
from the first start.

## Fedora

Choose the Fedora Everything network installer for ARM, Fedora 44 or
later, from fedoraproject.org. Fedora calls ARM aarch64. Guest House
installs Fedora Workstation, with GNOME and Orca, the same way. It
downloads Fedora from Fedora's servers during the install.

The Workstation live image is not used. If you choose it, Guest House
says so and names the download it needs. Section 16 of the tester guide
has more.

## Kali Linux

Choose Kali's installer for ARM. **Download Linux…** gets it for you,
from cdimage.kali.org. Guest House installs Kali the way it installs
Debian, because Kali uses Debian's installer. It installs from Kali's
own server.

You get the GNOME desktop, not Kali's usual Xfce, because GNOME's
sign-in screen speaks with Orca. Kali's usual tools are installed, and
Orca speaks from the first start.

## AlmaLinux and Rocky Linux

Choose the AlmaLinux or Rocky Linux 10 boot installer for ARM
(aarch64). **Download Linux…** gets the newest one, from
repo.almalinux.org or download.rockylinux.org. Guest House installs it
the way it installs Fedora, because they use Fedora's installer.

You get Server with GUI, which is the GNOME desktop, and Orca. They are
downloaded from the distribution's own servers during the install.

## openSUSE Tumbleweed

Choose Tumbleweed's network image for ARM (aarch64). **Download Linux…**
gets the current snapshot, from download.opensuse.org. Guest House
installs it with YaST, openSUSE's own installer, and an AutoYaST
profile, which is a file of answers for YaST.

You get GNOME and Orca from openSUSE's own repository, and your account.
Orca speaks from the first start.

## Sharing a folder with Windows

In a Windows machine's Settings, in the Sharing category, choose
**Choose Folder to Share…**. Windows shows that Mac folder in File
Explorer as a network drive. You can let Windows only read it. The
change takes effect the next time the machine starts.

Guest House installs the service that does this during Windows setup.
The service is named spice-webdavd. A Windows installed by an older
Guest House needs it installed from spice-space.org first.

## When the Mac sleeps

Before the Mac sleeps, Guest House pauses a running machine. When the
Mac wakes, Guest House resumes the machine and tells you. It also sets
Windows' clock to the Mac's. It does that through the QEMU guest agent,
a small program that Guest House installs with Windows.

A machine you paused yourself stays paused. A Windows installed by an
older Guest House has no guest agent, so its clock catches up at its
next time sync.

## 3D graphics in Windows

3D graphics in Windows is experimental. It lets apps that use Direct3D
11 draw with your Mac's graphics chip, through the same driver as UTM.
Direct3D is the part of Windows that games and other 3D apps draw with.

It's off unless you turn it on in a machine's Settings. A machine with
it on may freeze or stop, so don't turn it on for a machine you rely on.
Guest House saves a restore point first. It does little for a screen
reader user unless an app needs DirectX 11.

## Sound

Each machine's Settings has a Sound smoothness choice, in the Display
and Sound category. Balanced is the default. Fastest speech gets speech to you
about 40 milliseconds sooner, but can crackle while your Mac is busy.
Smoothest sound is for when Balanced crackles. A change takes effect at
the machine's next Start.

## The microphone

A machine can't hear your Mac's microphone until you allow it. Until
then, an app in the machine that records, such as a call in Zoom, hears
only silence.

When something in Windows tries to record and the microphone is off for
that machine, Guest House says so. It says it once each time the machine
runs, and says how to turn the microphone on. It doesn't count the first
two minutes after a start or restart, because Windows opens the
microphone by itself as it starts.

To turn it on, shut the machine down and open its Settings. In the
Devices category, under Microphone, turn on **Let Windows use your Mac's
microphone**. Then start the machine again. macOS asks once whether
Guest House may use the microphone.

Guest House says this for Windows machines only. Linux opens the
microphone by itself when its desktop starts, so Guest House can't tell
when an app in Linux really wants it.

## Remote Desktop

Remote Desktop lets you use a machine from another app or another
device, over the network. A machine's Settings has Remote Desktop, in
the Sharing category. It has a user name, a password, and whether only
this Mac or the whole network may connect.

Guest House then does four things:

- It makes the account in the machine.
- It turns on the machine's Remote Desktop host. In Windows 11 Pro that
  is Windows' own. On Linux it is a program named xrdp.
- It forwards a port on the Mac to the machine.
- It publishes the machine's name on the local network while it runs.

In Microsoft's Windows App, add a PC named like amena-pc.local, and sign
in with that account. The password is kept in the Mac's keychain.

On Linux, Guest House also installs the distribution's xrdp sound module
where there is one: Debian 13, Ubuntu 24.04 and newer. The remote
session has sound there and is silent elsewhere. On Linux, use an
account other than the one signed in at the machine's own screen.

## Restore points

A restore point saves a virtual machine as it is, so you can put it back
later. Save one before a big Windows update, or before trying Insider
builds. Restore points are in the machine's Settings, in the Startup and
Recovery category.

To save one, choose **Save a Restore Point…**. A Windows or Linux
machine can be running, and its restore point then keeps open apps too.

To go back, choose **Restore** beside the restore point you want. Guest
House asks first, because everything since then is lost.

Before it goes back, Guest House saves the machine as it is now, as
"Before going back to" and the restore point's name. So a restore can be
undone. Untick the box to skip this. Guest House keeps the two newest of
those.

A running machine is turned off, put back, and started again.
**Rename…** gives a restore point a name you'll recognize.

A restore point keeps the disk, the firmware settings and the TPM. So
BitLocker and Windows Hello still match afterwards. Each restore point
takes more disk space as Windows changes after it, so delete the ones
you no longer need.

Guest House saves one called **Fresh install** by itself, the first time
a machine starts after Windows is set up. So a clean Windows is always
minutes away.

### Reinstall Windows

**Reinstall Windows**, in the same category of Settings, erases Windows
on a machine that is shut down. It installs Windows again at the next
Start, from the same installer and with the same setup answers. It asks
first.

For a local Windows account, it asks for the password twice. **Show the
password** shows what you typed. If the two differ, the question stays
open and says so, so you can fix them there.

## Braille displays

When you plug in a USB device while Windows is running, Guest House
checks whether it's a braille display before doing anything with it. A
braille display is never sent to Windows without asking, even when
"Always use in Windows" is chosen in Settings. If you check "Remember my
choice for this device," Guest House uses your choice from then on.

Guest House recognizes a braille display in three ways:

- It identifies itself as a braille display. Most newer displays, like
  the Monarch, do this.
- Its model is in the list of USB braille displays kept by the BRLTTY
  project.
- It comes from a company that makes braille and low-vision products:
  HumanWare, Freedom Scientific, Baum, Handy Tech, EuroBraille, or
  Optelec.

Some displays use common USB chips that other gadgets also use. Guest
House treats those as possible braille displays, so it asks about them
too.

### If Guest House doesn't recognize your display

Choose Help, then Report a Problem, and include the display's name and
model. Include its USB IDs too, if you can. To get them, plug in the
display while Windows is running. Then, in Guest House, choose File,
then Save Diagnostic Log, and attach the log to your report. Guest House
records the IDs of each device plugged in, but never what you type.

### Using a Monarch with Windows

Open Braille Terminal, choose USB, and then plug in the Monarch. After
you return it to the Mac, you may need to restart the Monarch before the
Mac can use it again.

## What's in this repository

The complete Guest House application source (Swift/SwiftUI), the Xcode project,
and the install-media resources: the unattended-install answer file
template; the virtio ARM64 drivers for the network (NetKVM), the memory
balloon, the serial channel (vioserial) and the disk (viostor), version
0.1.285 from the Fedora virtio-win project, signed by Microsoft; and
three Windows installers that new installs place inside the machine
during Windows setup. The SPICE guest agent (the standalone
spice-vdagent for Windows 0.10.0, from the SPICE project) gives
absolute mouse positioning from the very first out-of-box-experience
screen; spice-webdavd 2.4, from the phodav project, serves shared
folders; and the QEMU guest agent (qemu-ga, the virtio-win project's
build) sets Windows' clock after the Mac sleeps and shuts Windows down
cleanly. All of them are redistributed unmodified. The drivers are Red
Hat's, under the 3-clause BSD license; spice-vdagent and qemu-ga are
under the GPL version 2, and spice-webdavd under the LGPL. See the
section Licenses and source code.

Ubuntu needs nothing extra in the repository: its answer file is
written by `VM/UbuntuInstallPipeline.swift` and added to a copy of the
user's own Ubuntu ISO with the bundled xorriso, and the SPICE guest
agent comes from Ubuntu's own archive during the install.

Deliberately not in this repository: the binary dependencies. They are
QEMU, SPICE, GStreamer, the OpenGL stack (ANGLE, libepoxy and
virglrenderer, for Linux machines' 3D acceleration) and related
frameworks, plus EFI firmware images. These are staged at build time
from the sysroot that `Tools/build-sysroot.sh` builds from source with
UTM's dependency build, with the 18 patches in `Tools/sysroot-patches`:

- Twelve to QEMU:
  - CoreAudio output and the microphone.
  - A machine's own output device.
  - A level for each ear.
  - A Metal build fix.
  - The Mac's camera as a USB webcam.
  - The Bluetooth HID bridge. HID means human interface device: a
    keyboard, braille display or game controller.
  - The USB keyboard's F13 to F24 and keypad keys.
  - The UEFI variable flash kept read-only after a save. Without it,
    Windows didn't come back from a restart after a restore point saved
    while it ran.
  - A message that says where a machine stopped on one kind of memory
    fault.
  - Machines can't reach the Mac's own loopback addresses.
  - As many open files as the Mac allows one process.
  - The TPM's physical presence interface, which Windows 11 looks for.
- One to GStreamer: an osxaudio deadlock fix, backported from upstream.
- One to usbredir: the USB helper sends a device's output reports longer
  than one USB packet, which a USB braille display needs.
- One to libslirp: a machine can't reach the Mac's own loopback
  addresses.
- One to GLib: no limit on the number of files its poll watches.
- Two to the clones of ANGLE and libepoxy.

The staging steps live in the Run Script build phase inside
`AVM.xcodeproj/project.pbxproj`, which also stages every package's
license text as `Resources/Licenses`. The SPICE display layer comes from
a pinned fork of CocoaSpice,
[amenathomas1997/CocoaSpice on GitHub](https://github.com/amenathomas1997/CocoaSpice).
It is a copy of
[Allison's CocoaSpice, allisonfm85/CocoaSpice on GitHub](https://github.com/allisonfm85/CocoaSpice),
at the same commit, so builds don't depend on another account.

## Licenses and source code

Guest House is under the GPL version 2. It bundles QEMU (GPL version 2), xorriso,
mtools and wimlib (GPL version 3), the SPICE, GStreamer, GLib, usbredir,
libusb and gettext libraries and others under the LGPL, OpenSSL 1.1.1b
under the OpenSSL and SSLeay licenses, the Windows virtio drivers under
Red Hat's 3-clause BSD license, and more. `Resources/THIRD-PARTY-NOTICES.txt`
names every bundled component, its version and its license, and the
license texts themselves ship in the app, in `Resources/Licenses`. To
open that folder, choose Help, then Open Source Licenses.

The complete corresponding source for every GPL and LGPL component is
the pinned source tarball named in `Tools/build-sysroot.sh` (checked
against `Tools/sysroot-sources.sha256` when it is downloaded), or the
git commit named there, plus the patches in `Tools/sysroot-patches`,
which are the only changes Guest House makes; for the Windows installers it is
the upstream release named in the notices file. The project will
provide any of it to anyone who asks at this repository (open an issue,
or write to the maintainer), for three years from each Guest House
release, for no more than the cost of the copy.

## Building from source

Building requires Xcode on Apple Silicon, the UTM sysroot, and macOS 13
Ventura or later as the deployment target. The sysroot location is one
build setting, `AVM_SYSROOT`. It defaults to
`$(HOME)/Developer/sysroot-3d/sysroot-macOS-arm64`. Keep the
sysroot there and the project builds as is. Keep it somewhere else and
override the setting, either in Xcode's build settings or on the
command line with `xcodebuild AVM_SYSROOT=/your/path`.
The bundled xorriso must be 1.5.8.pl02 or later. Earlier versions
produce install ISOs the Windows boot loader cannot read.

To build the sysroot from source, run `Tools/build-sysroot.sh`. It
runs UTM's own dependency build at a pinned UTM commit. Of UTM's GPU
stack it builds ANGLE, libepoxy and virglrenderer, and for Windows 3D
Neptune, DXMT and LLVM 15. It leaves out Vulkan, Mesa, MoltenVK and
D3DMetal. It applies the 18 patches in `Tools/sysroot-patches`, and adds
xorriso 1.5.8.pl02, wimlib, mtools and swtpm. It collects every package's license text into the sysroot's
`share/licenses` (`--licenses-only` does just that, for a sysroot built
before this step existed). It then checks the result against every
framework and library the Xcode project links. It builds into the
default `AVM_SYSROOT` location, so Xcode finds it with no changes. It
takes most of an hour and about 20 gigabytes of disk space.

To make the installer, run `Tools/build-installer.sh`. It archives the
Release build, signs every bundled binary with your Developer ID
Application identity, notarizes and staples the app, makes a DMG from
it, and notarizes and staples the DMG too. It also makes the zip that
Sparkle updates use, from the stapled app. Both files land in
`build/installer`. Notarizing needs a notarytool keychain profile;
`Tools/build-installer.sh --help` explains how to make one, and
`--skip-notarize` makes a DMG that opens only on your own Mac. The
script checks the sysroot and its xorriso version first, prints one
plain-text line per step, and says out loud whether the build worked.

## Tests

`swift test` runs the logic tests: password hashing, the log sanitizer,
saved settings, the Ubuntu account checks, the root USB helper's socket
check, and the screen reader download checks. They need no sysroot, so
they run on any Mac with Xcode 26 or later (the package needs Swift
6.2). GitHub Actions runs them on every push,
along with checks of the build scripts and the update feed. If you
build in a folder under ~/Documents, add
`--scratch-path ~/Library/Caches/AVM-build/swiftpm`: file syncing adds
file attributes there that stop the tests from being signed.

## Running every test

`Tools/run-all-tests.sh` runs everything Guest House can test by itself, one
after another, and prints one report: the logic tests, the
accessibility audit, and the machine tests (save and resume, two
machines at once, the shared folder, Send File, printers, the camera,
the Bluetooth bridge, background mode, Shut Down through the agent,
Remote Desktop, and more) on the Windows, Debian and Fedora test
machines that the install tests, described in the next two sections,
leave in `~/Library/Caches/AVM-build`.
It takes about 45 minutes in full; `--only` and `--skip` pick tests by
name, `--list` shows what would run, and `--out` keeps every test's
output. It uses the Debug build unless `--app` says otherwise, and runs
one machine at a time.

## Testing an install

`Tools/test-linux-install.sh --guest debian --iso <ISO>` runs a complete
Linux install with no one at the screen. It works for Ubuntu, Debian,
Fedora, Kali, AlmaLinux, Rocky and openSUSE (`--guest ubuntu`,
`--guest fedora`, `--guest kali`, `--guest almalinux`, `--guest rocky`,
`--guest opensuse`). It waits for the install-complete marker and the
installer's power-off.

## Testing a Windows install

`Tools/test-windows-install.sh` runs a complete Windows install with no
one at the screen: it builds fresh install media with Guest House's own pipeline
(`Guest House --build-install-media`), boots a Secure Boot machine with a TPM
the way Guest House does, and reads the report the answer file writes
(`AVMSTATUS.TXT` on the UNATTEND volume) until the first sign-in is done.
It then says which of JAWS, NVDA, the SPICE agent, the shared-folder
service and the guest agent installed. If Windows stops on a screen, it
saves a screenshot of it. It takes 30 to 90 minutes; `--help` lists the
options.

<!-- fork-only -->
## Keeping the original project's branch in step

`Tools/sync-allison-branch.sh` rebuilds `for-allison`, the branch offered
to Allison's repository, from this fork's `main`, with her app's
identity, update feed, key and version numbers in place of this fork's.
Text between `fork-only` markers in the docs is left out of her branch.
Run it without options to review the result, and with `--push` to update
her pull request.
<!-- /fork-only -->

## Publishing an update

<!-- fork-only -->
This fork has its own update feed and signing key. The app checks
`appcast.xml` in this repository, and accepts only updates signed with
the key stored in the Mac's keychain as `fullcircleat-avm`.
`Tools/build-installer.sh` signs the update zip with it, and
`Tools/publish-release.sh` puts the DMG and zip on a GitHub release and
adds the update to the feed. Back up the private key:
`generate_keys --account fullcircleat-avm -x <file>`, kept somewhere
safe. Without it, no future update can reach anyone who has the app.
<!-- /fork-only -->
<!-- upstream-only
The app checks `appcast.xml` in this repository, and accepts only
updates signed with the Sparkle key whose public half is
`SUPublicEDKey` in `AVM/Info.plist`. `Tools/build-installer.sh` signs
the update zip with that key from the Mac's keychain (Sparkle's default
account; set `AVM_SPARKLE_ACCOUNT` for another), and
`Tools/publish-release.sh` puts the DMG and zip on a GitHub release and
adds the update to the feed. Back up the private key:
`generate_keys -x <file>`, kept somewhere
safe. Without it, no future update can reach anyone who has the app.
-->

## Measuring speech latency

`Tools/measure-speech-latency.sh` measures how long a screen reader in a
virtual machine takes to start speaking after a key press. It presses a
key the way a person would and listens to the Mac's output, so it
measures any virtual machine app the same way: run it once with Guest House and once with
Parallels on the same Mac to compare. Run it with `--help` for the setup
it needs; the first run asks for Accessibility and audio recording
permission.

## Privacy

Guest House cannot capture what you type into Windows: the code path for
logging keystroke contents does not exist. The diagnostic log never
records your user name: paths are sanitized at the point of writing.
These are design commitments, and this repository is where you can
verify them.

<!-- fork-only -->
### Anonymous usage counts

Guest House asks once whether it may share anonymous counts with Full
Circle AT. It shares nothing until you say yes. With a yes, it sends one
small message a day to fullcircleat.com. The message has:

- Guest House's version, your macOS version and your language.
- How many Windows, Linux and macOS machines you have.
- Whether this is its first message ever, this week and this month.

A second yes, asked for separately, adds:

- Which features were used since the last message, by fixed names only,
  such as a shared folder, Save or Install Apps.
- Whether installs of Windows or Linux started, finished or failed.
- Which screen readers your machines were set up with.
- Whether Guest House closed unexpectedly.
- Roughly how long you have used it, in four bands.

That is all. There is no name, no install number, no machine names,
nothing you type and no files. The website keeps daily totals only, not
your internet address. Every message is written to the diagnostic log.
The switch is in Guest House's Settings, under General.

The code is `UsageCounts` in
[the file AVM/GuestWatchLogic.swift](AVM/GuestWatchLogic.swift) and
[the file AVM/UsageCountsSender.swift](AVM/UsageCountsSender.swift). The
website's side is public too, in `lib/appstats.php` of its repository.
`Tools/usage-report.sh` prints GitHub's download and visitor numbers.
<!-- /fork-only -->

## Words used in this document

- **Answer file**: a file of answers that an installer reads, so it
  doesn't have to ask you.
- **ARM, ARM64**: the kind of processor in an Apple Silicon Mac. Also
  written Arm64, arm64 and aarch64. Windows and Linux for ARM are the
  ones Guest House runs.
- **avmctl**: a command-line tool, in this repository's Tools folder. It
  lists, starts, saves and shuts down machines from Terminal. A
  machine's Settings name it under Window.
- **BitLocker**: Windows' disk encryption. Its recovery key is a long
  number that unlocks the disk.
- **Checksum**: a long number worked out from a file. If it matches the
  one the maker publishes, the file arrived unchanged. SHA-256 is one
  kind.
- **Direct3D, DirectX**: the parts of Windows that games and other 3D
  apps draw with.
- **DMG**: a Mac disk image file, the usual way to hand out a Mac app.
- **Enter**: to put your keyboard into a running machine.
  Control-Command-Escape brings it back to the Mac.
- **Firmware, UEFI, edk2**: firmware is the small program that starts a
  computer before its system loads. UEFI is the standard kind. edk2 is
  an open-source UEFI firmware.
- **Fork**: a copy of a software project that goes its own way.
- **GNOME**: a Linux desktop. Orca works with it.
- **GPL, LGPL**: the GNU General Public License and the GNU Lesser
  General Public License, two free software licenses.
- **Guest agent**: the QEMU guest agent, a small program that runs
  inside a machine. Through it Guest House sets the clock, shuts the
  machine down and sends files.
- **Helper, USB helper**: the part of Guest House that sends USB
  devices, Bluetooth devices and a keyboard for Windows to a machine.
- **HID**: human interface device. A keyboard, mouse, braille display or
  game controller.
- **Insider builds**: Microsoft's test versions of Windows.
- **Installer file, ISO file**: one file that holds a whole installation
  disc. Its name ends in .iso.
- **IPSW file**: Apple's installer file for macOS.
- **JAWS, Narrator, NVDA**: screen readers for Windows. Narrator is part
  of Windows.
- **Netinst, network installer**: a small installer that downloads the
  rest of the system while it installs.
- **Notarized**: checked by Apple, so macOS opens the app without a
  warning.
- **Orca**: the screen reader for the GNOME desktop on Linux.
- **QEMU**: the open-source program inside Guest House that runs Windows
  and Linux machines.
- **Remote Desktop**: a way to use a machine from another app or device
  over the network. Microsoft's app for it is called Windows App. xrdp
  is a Remote Desktop program for Linux.
- **Restore point**: a saved copy of a machine as it was at one moment,
  which you can put back later.
- **Saved**: a machine that was saved is kept as it is, open apps and
  all, and its next Start carries on from there. A machine that was
  shut down starts from the beginning.
- **Secure Boot**: a check, made as a computer starts, that its system
  hasn't been tampered with.
- **SPICE, SPICE agent**: SPICE is the open-source software that shows a
  machine's screen and carries its mouse and clipboard. The SPICE agent
  is its small program inside the machine. spice-webdavd is the service
  that shares a Mac folder with the machine.
- **Sparkle**: the open-source software that updates Guest House.
- **Sysroot**: the folder of built libraries and programs that Guest
  House is built with.
- **TPM**: Trusted Platform Module, a computer's security chip. Windows
  keeps PINs and encryption keys in it. A machine's TPM is made of
  software. swtpm is the program that provides it.
- **USB passthrough**: sending a USB device that is plugged into the Mac
  to a machine, as if it were plugged into that machine.
- **UTM**: another free app for running virtual machines on a Mac.
- **Virtual machine, machine**: a computer made of software, running in
  a window on your Mac.
- **Virtual Machines list**: Guest House's main window. Older release
  notes call it the dashboard.
- **virtio**: a family of drivers that let a system run well in a
  virtual machine.
- **VO**: the VoiceOver keys, Control and Option held together. VO-Space
  means Control-Option-Space.
- **VoiceOver**: the screen reader that is part of macOS.
- **winget**: Microsoft's package manager for Windows.
- **xorriso**: a program that makes installation disc files.
- **YaST**: openSUSE's installer and settings program.

## License

GPL version 2. See [the LICENSE file](LICENSE). The section Licenses and
source code says what Guest House bundles.
