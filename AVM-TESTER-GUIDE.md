# Guest House Tester Guide

Guest House lets you install and run Windows 11 on your
Mac entirely with VoiceOver. No sighted help is needed at any step. This
guide covers what you need, what you will hear, and what to do when
something seems wrong.

Windows runs in a virtual machine: a computer made of software, running
in a window on your Mac. This guide calls it a machine for short.
Section 19 explains the other technical words in this guide.

This is a tester build. It works end to end on my own hardware, but you are
the first people to run it anywhere else. Everything you notice is worth
reporting, especially anything that happens silently.

Guest House is free software under the GNU General Public License, version 2. The
project lives at [Guest House on GitHub](https://github.com/amenathomas1997/guest-house).<!-- fork-only --> It is a fork of
[Allison Meloy's original, Accessible Virtual Machine](https://github.com/allisonfm85/accessible-virtual-machine).<!-- /fork-only -->

---

## 1. What you need before you start

- **An Apple Silicon Mac.** Guest House runs Windows 11 for ARM, using
  Apple's hardware virtualization. ARM, also written ARM64, is the kind
  of processor in an Apple Silicon Mac. Intel Macs cannot run Guest
  House.
- **macOS 13 Ventura or later.** macOS virtual machines (section 17)
  want macOS 14 Sonoma or later. They need it for Save and Quit, and for
  a Setup Assistant with no keyboard dialog in the way.
- **At least 80 gigabytes of free disk space.** A Windows 11
  installation grows to roughly 40 gigabytes. The virtual disk needs
  room to grow beyond that, and the install needs working room of its
  own. The virtual disk file starts small and grows as Windows uses it.
  So choosing a large disk size does not spend that space up front.
- **A Windows 11 installer file for ARM.** This is an installation disc
  image, called an ISO file. Guest House can download it for you
  (section 6), or you can get it yourself (section 2).
- **Time and quiet.** Plan on an uninterrupted stretch for your first
  install. Most of the work happens without speech, and you will want to be
  listening.

---

## 2. Getting the Windows 11 ISO

Guest House can download Windows for you. In the Setup Wizard, choose
**Download Windows 11 for ARM…** (section 6). This section is for
getting the ISO file yourself, from Microsoft's own download page.

You need the **ARM64** image, not the x64 one. x64 is the kind for Intel
and AMD PCs. Guest House cannot use an x64 image, and it will tell you
so instead of failing quietly.

Microsoft's page works with a screen reader, but the controls appear in
stages. Each one you use reveals the next, so it helps to know what is
coming.

### The download page

Go to
[Microsoft's Windows 11 for ARM download page](https://www.microsoft.com/software-download/windows11arm64).

Work through it in this order:

1. Find the combo box labeled **Select Download** and choose
   **Windows 11 (multi-edition ISO for Arm64)**. It is the only choice.
2. Activate the **Download Now** button.
3. A new section appears, headed "Select the product language". Find the
   combo box labeled **Choose one** and pick your language. For most
   testers that is **English (United States)**.
4. Activate the **Confirm** button.
5. After a few seconds a link appears reading
   **Download - Windows 11 Arm64 English** (the language will match what you
   chose), followed by a second **Download Now** button. Activate that button
   to start the download.

#### A warning about step 5

At that point there are two buttons on the page called "Download Now".
One is the button you already used in step 2. The real one is the last
one on the page. If you navigate by button, the first one you land on is
the old one. Activating it again just shows the language picker again.
The quickest way to land on the right one is to go to the end of the
page and work backwards.

### What you should end up with

A single `.iso` file of about eight gigabytes. The English 25H2 image is
7,994,415,104 bytes. So budget more than the "about 5 gigabytes" figure
that circulates in older write-ups.

The build I validated during development was:

    Win11_25H2_English_Arm64_v2.iso
    Windows 11, version 25H2, build 26200

At the time of writing, the download page serves this same version. Other
ARM64 images are expected to work. If yours does not, that is exactly the
kind of thing to report.

Note that this is a multi-edition image. It contains Home, Pro and the
rest. The edition is settled during installation, not by which file you
download. You do not need to hunt for a Pro-specific ISO.

#### Checking you got the ARM64 one

The filename is the first clue: it should have `Arm64` in it. If the
file has been renamed, or you want to be certain before starting an
install, open Terminal and run:

    file ~/Downloads/Win11_25H2_English_Arm64_v2.iso

Adjust the path to match yours. The reply includes a volume name. If it
reads `A64FRE`, you have the ARM64 image. If it reads `X64FRE`, that is the
x64 one and Guest House will refuse it.

### The link expires

The download link Microsoft builds for you is good for 24 hours from the
moment you press Confirm. The page states the exact expiry time. If your
download is interrupted and the link has gone stale, go back to the page and
walk through the steps again. You will get a fresh link. Nothing is wrong,
and you have not used anything up.

Put the ISO somewhere you can find it again. Your Downloads folder is fine.

### If the page gives you trouble

There is another route. **CrystalFetch** is a free Mac app that builds a
Windows 11 ARM64 ISO for you, from the same Microsoft sources, without the
staged web form. It comes from Turing Software, the people behind UTM.
You can get it from
[CrystalFetch on GitHub](https://github.com/TuringSoftware/CrystalFetch).

It is a native Mac application instead of a web page, which some testers
may find easier. I have not tested CrystalFetch with VoiceOver yet, so this
is an alternative to try, not a recommendation. If you use it, please
report which of the two routes worked better for you. That report will
decide what this section says in the future.

*This section was substantially improved by a detailed walkthrough and
proposed rewrite contributed by Kelly Ford. Thank you, Kelly!*

---

## 3. Installing Guest House

Guest House arrives as a disk image. Open it, put Guest House in your Applications
folder, and eject the disk image. Launch Guest House the way you launch anything
else.

The first time Windows starts, your Mac will ask whether Guest House can find
devices on your local network. This is macOS asking, because Windows needs
a network connection. Choose Allow. If VoiceOver is off when the question
appears, Guest House will announce that another window took the keyboard. Turn
VoiceOver on, read the dialog, and choose Allow.

### Updates

When Guest House first wants to check for updates, it asks your
permission. Say yes and this is the last version you'll ever install by
hand. When a new version is ready, Guest House offers it, downloads it,
and relaunches itself. While your keyboard is in a machine whose screen
reader is running, the line that says a new version is available waits.
Guest House says it when you come back to the Mac. You can also check
any time with **Check for Updates…** in the Guest House menu. Everything is a normal dialog and
reads with VoiceOver.

### Letting Guest House speak through VoiceOver

Guest House's announcements are spoken by VoiceOver when it's on, in
your own voice and at your own rate. Examples are "Entering Windows",
how an install is going, and a failure and what to do next.

While Guest House is in front, that needs nothing from you. While you're
in another app, Guest House asks VoiceOver to speak them, and that takes
two one-time steps:

1. Open VoiceOver Utility with VO-F8. VO means the VoiceOver keys:
   Control and Option held together. Under General, turn on **Allow
   VoiceOver to be controlled with AppleScript**.
2. The first time Guest House asks VoiceOver to speak, macOS asks whether Guest House
   may control VoiceOver. Choose OK. If you missed it, it's in System
   Settings, Privacy & Security, Automation, under Guest House.

Until both are done, Guest House says those lines in the Mac's system voice
instead, and tells you once how to turn the setting on. With VoiceOver
off, the system voice speaks every announcement. So you hear Guest House
either way.

---

## 4. Before your first install: three Mac keyboard settings

Windows needs keys that macOS normally keeps for itself. Three settings,
all in System Settings, make sure your keystrokes actually reach Windows.
Set them once before your first install.

1. **Use F1, F2, and so on as standard function keys: ON.** In System
   Settings, go to Keyboard, and turn on "Use F1, F2, etc. keys as
   standard function keys." Windows screen readers lean on the function
   keys, and this setting hands them over cleanly.
2. **Mission Control's Control-arrow shortcuts: OFF.** In System
   Settings, go to Keyboard, then Keyboard Shortcuts, then Mission
   Control, and turn off the shortcuts for "Move left a space" and "Move
   right a space." Otherwise the Mac grabs Control with the arrow keys,
   which in Windows is how you move word by word through text.
   Guest House reminds you once each time it opens, as a Windows machine starts,
   and Check This Machine says so too.
3. **The Show Desktop shortcut: OFF.** In the same Keyboard Shortcuts
   window, under Mission Control, turn off "Show Desktop." Otherwise the
   Mac takes F11, which your Windows screen reader needs.

### The general rule

Here's the general rule, and it's worth remembering past these three.
If Windows never reacts to a key, no matter how many times you press it,
the Mac probably took it first. Check System Settings, Keyboard, Keyboard
Shortcuts for a shortcut using that key, and turn it off.

---

## 5. The Virtual Machines list

The first thing you meet is Guest House's main window, the Virtual
Machines list. Older release notes call it the dashboard. To come back
to it at any time, choose Window, then Virtual Machines List, or press
Command-Shift-L.

With VoiceOver's heading navigation, the window reads in this order:

- **Guest House** is the app title, a level-one heading.
- **Virtual machines** is a table, one row for each machine. Its columns
  are Name, Status, System, Cores, Memory, Disk and Drive.
- **Each machine's name is a heading**, in the table's Name column.
- **"Controls for" the chosen machine** is a level-three heading, after
  the table.
- **Status** is a level-three heading, after the controls. It describes
  what Guest House is currently doing. It also shows the last thing
  Guest House said, as "Last message:" and the words. So you can read a
  message you missed.

The window can be made narrow, down to 480 points wide. Long names wrap
onto more lines, and the rows are taller than before.

### The table

VoiceOver reads it as a table. VO-Up and VO-Down go by row. VO-Left and
VO-Right go by cell, and each cell is read with its column.

The Status column says how the machine is: "Shut down", "Saved",
"Template", "Running", "Running, keyboard in Windows", "Paused",
"Starting" or "Shutting down".

Return, or a double-click, starts the chosen machine, or enters it when
it's running. To enter a machine means to put your keyboard into it.

VO-Shift-M, or a right-click, opens the machine's menu. It has Start or
Enter, Settings, Shut Down, Duplicate, Export and Delete, as they apply.

Because each machine's name is a heading, VO-Command-H goes from machine
to machine. VO-Space on a name chooses that machine.

### Controls for the chosen machine

Under the "Controls for" heading is a line that says what the machine
has, then all its buttons. Each button is labeled with its name. While
the machine is shut down, they are Start, Settings, Export, Duplicate
and Delete. While it runs, they are Enter, Shut Down and the rest.
Choose another row, and the controls are that machine's.

### The Disk column

The **Disk** column says how full each machine's disk is. When you make
a disk larger, the new space goes to drive C by itself at the next
Windows start. A machine's Settings can also add a **second drive**.

### Making a new machine

The Virtual Machines list also has a **Setup Wizard** button
(Command-S). That is how you create a new virtual machine. See section
6. If you have no machines yet, the list is empty and that button is
your first stop.

### Settings come in categories

A machine's Settings open on **General**. The first thing in the window
is a toolbar, "Categories". Interact with it (VO-Shift-Down), and move
through its tabs with VO-Right and VO-Left. Press VO-Space to show
**General**, **Sharing**, **Devices**, **Display and Sound** or
**Startup and Recovery**. The one showing says "selected". Command-1 to
Command-5 do the same from anywhere in Settings, and VoiceOver says
which one you chose: "Sharing settings".

The heading after the toolbar says whose settings these are and which
category is showing: "Settings for Work PC: Sharing". Close and Save
Settings are always the last two buttons in the window. Save Settings
keeps the changes made in every category.

### Delete asks first

Deleting a virtual machine moves its disk, and everything on it, to the
Trash. So Guest House puts up a confirmation. Cancel is the default
button, so pressing Return backs out safely. You have to deliberately
choose Delete. If you change your mind afterward, the machine's folder
is in the Trash until you empty it.

### Reclaim Disk Space

The Virtual Machine menu has a **Reclaim Disk Space…** command. It looks
for machine folders on disk that no longer appear in your list. It tells
you how much space each one holds, and moves the ones you pick to the
Trash.

### Install Apps

**Install Apps…**, in the Virtual Machine menu, installs apps you tick
from a list into a running Windows or Linux machine. They install one at
a time, with no questions. In Linux they come from the system's own
software sources, and only the apps those sources have are listed.

### Export and Import: backing a machine up, or moving it

Shut the machine down. Then press its **Export…** button, or choose
**Export Virtual Machine…** in the Virtual Machine menu. With several
machines, the menu command is a submenu of their names.

Pick a folder or an external drive. Guest House saves the machine there
as one folder named after it, ending in **.avmvm**. Guest House says how
big the copy is when it starts, and when it has finished. For anything
over 2 gigabytes, it also says how far along it is every 10 percent.

To bring the machine back, on this Mac or another, choose **Import
Virtual Machine…** in the same menu, or the button of that name in the
Virtual Machines list. Then pick the .avmvm folder. The machine comes
back as a new entry in your list. So importing next to the original, or
importing twice, is safe. If the name is taken, Guest House adds a
number and says so.

An imported machine brings nothing of the other Mac's with it. Its
shared folder, microphone, camera, printers, keyboard for Windows and
monitor are off until you choose them again in its Settings. So a
package from someone else can't reach into your Mac.

Things to know:

- Guest House checks the space before it copies anything. It refuses to
  export, and says why, in four cases:
  - The machine is running.
  - A macOS machine is saved, not shut down. Start it, then shut it down
    from macOS.
  - Windows or Linux hasn't finished installing. Start it once, let it
    reach the desktop, then shut it down.
  - The drive doesn't have room.
- No passwords travel. The Windows account password Guest House kept for setup,
  and the Ubuntu or Debian password, are left out.
- On an external drive formatted **ExFAT** or **MS-DOS (FAT)**, a disk
  takes its full size, even the parts Windows or macOS haven't used. So
  the copy can be much bigger than the machine is on your Mac. A drive
  formatted **APFS** or **Mac OS Extended** keeps it small.
- For a macOS machine with restore points, Guest House asks whether to
  include them. On another drive each one is a full copy of the disk.
- An imported macOS machine is the same Mac to macOS as the original.
  Guest House says so if the original is on this Mac too. Run only one
  of them at a time.
- While the copy runs, that machine's Start, Settings and Delete say to
  wait. Quitting Guest House asks first.

### Export for UTM: taking a machine to another app

UTM is a free virtual machine app for the Mac. Shut a Windows or Linux
machine down. Then choose **Export for UTM…** in the Virtual Machine
menu. With several machines, it is a submenu of their names. The same
command is in the machine's actions menu, VO-Shift-M on its row, as
**Export** and the machine's name, then **for UTM…**.

Pick a folder or a drive. Guest House saves a copy there named after the
machine, ending in **.utm**. It says how the export is going and when it
is done.

In UTM, choose File, then Open, and choose that folder. UTM runs the
machine from where it is, so don't move or remove it afterwards.

The copy has the disk and the same virtual hardware. It doesn't have the
machine's restore points, or Guest House's own settings for it. Your
machine in Guest House stays as it was. macOS machines can't be exported
for UTM.

### Where your machines are kept

Your machines live in your Library folder, under Application Support, in a
folder named com.fullcircleat.GuestHouse, and inside it a folder named
VMs. To go there, press Command-Shift-G in Finder and type:

`~/Library/Application Support/com.fullcircleat.GuestHouse/VMs`

Each machine has a folder of its own there. The folder is named with a
long ID, not the machine's name. The machine's disk is the file
disk.qcow2 inside it.

The exception is a machine for which you chose another folder or drive
in the Setup Wizard. It is in a folder called Guest House Virtual
Machines in the place you chose.

You do not need to go there, but that is where the space is going. To
move or copy a machine, use Export, which a later section describes. It
is safer than copying the folder by hand.

---

## 6. Creating your first virtual machine

Press the **Setup Wizard** button in the Virtual Machines list. When the
wizard opens, your cursor is placed in the name field for you.

The window reads in this order:

- **Setup Wizard** is the title, a heading.
- **Virtual machine name** is a text field. Any name you like. The suggested
  example is "My Windows 11".
- **CPU cores** is a stepper, starting at 4. Adjust it with the arrow keys.
  The minimum is 2, and the maximum is half the cores your Mac has.
- **Memory** is a stepper, starting at 8 gigabytes, moving in steps of 2.
  The minimum is 4, and the maximum is half your Mac's memory.
- **Disk size** is a stepper, starting at 64 gigabytes, moving in steps of
  10. The minimum is 40. The maximum is based on your free disk space, and
  it always leaves your Mac roughly 20 gigabytes of headroom. Remember, the
  disk file starts small and grows as Windows uses it.
- **Where to Store It**, described next.
- **Installer Image**, with the buttons that choose or download an
  installer.
- **Windows Edition**, **Screen Readers** and **Windows Setup Answers**,
  which appear once you've chosen a Windows installer.
- **Cancel** and **Create Virtual Machine**.

### Where to Store It

**Where to Store It** is a heading. After it, the window says where the
machine will live: "On this Mac" unless you change it.

**Choose a Folder or Drive…** opens a folder picker, so you can keep the
machine on an external drive instead. Guest House makes a folder called
"Guest House Virtual Machines" there. The Virtual Machines list then
says which drive each machine is on. If that drive isn't connected, the
list says so, and Start and Delete refuse, out loud, until you connect
it.

During installation Guest House still needs about 8 gigabytes free on
your Mac for a short while, to build the install disc.

### Choosing an installer you already have

**Installer Image** is a heading. After it, the window says "No
installer selected" until you choose one. The **Choose Installer Image**
button opens a standard file picker. Navigate to your ISO file and
choose it. The window then shows the file's name, and VoiceOver reads it
as "Selected installer". Guest House says what kind of installer it is,
and what to fill in next.

### Download Windows 11 for ARM

**Download Windows 11 for ARM…** opens a window. Its main button is
**Download Windows 11** (Command-Return).

Guest House gets Windows 11 for ARM straight from Microsoft's servers,
in your Mac's language. There is no web page to use. Guest House says
how far along it is every 10 percent. It checks that the download
arrived undamaged, makes it into an installer, and chooses it for you.
The download is about 4.5 gigabytes. Your Mac needs about 20
gigabytes free while it works.

- **Speak Progress** (Command-P) says how far it has got at any time.
- **Keep Going in Background** (Escape) closes the window. The download
  goes on, and the installer is chosen when it's ready.
- **Cancel Download** asks first: "Cancel the Windows 11 download?"
  **Keep Downloading** is the default. If you cancel, nothing is kept.

The second choice in that window is **Use Microsoft's Page Instead**.
The download then happens on Microsoft's own page, in your browser.

- **Open Microsoft's Download Page** (Command-Return) opens the page.
  You choose the download on Microsoft's page. Section 2 walks through
  it.
- Guest House watches your Downloads folder. It says how the download is
  going every gigabyte, and checks the file when it's done. **Use This
  Installer** then picks it for you.
- **Speak Progress** (Command-P) says how far it has got at any time.
- **Keep Watching in Background** (Escape) closes the window. Guest
  House goes on telling you every gigabyte. Then it checks the file and
  chooses it as the installer by itself.
- **Stop Watching** stops Guest House telling you. Your browser keeps
  downloading. When it's done, choose the file with **Choose Installer
  Image**.

### Download Linux

**Download Linux…** opens a window where you choose Ubuntu Desktop,
Debian, Fedora, Kali Linux, AlmaLinux, Rocky Linux or openSUSE
Tumbleweed. The choices are a radio group, "Distribution to download".
Then press the Download button (Command-Return), which names your
choice.

Guest House downloads the current release from the distribution's own
server into Downloads. It says how far along it is every 10 percent. It
checks that the file arrived undamaged, and chooses it as the installer.
For the check it uses the checksum the distribution publishes. A
checksum is a long number that proves a file arrived unchanged.

- **Speak Progress** (Command-P) says how far it has got at any time.
- **Keep Downloading in Background** (Escape) closes the window and lets
  the download finish.
- **Cancel Download** asks first, with **Keep Downloading** as the
  default. What has downloaded so far isn't kept.

If the installer is already in Downloads and checks out, Guest House
uses it without downloading again.

### Windows Edition

**Windows Edition** appears once you've chosen a Windows ISO. It is a
pop-up button with Pro, Home, or Home Single Language. VoiceOver says
"Windows edition, Windows 11 Pro, pop-up button". Press VO-Space to open
it, then choose the edition your Windows license is for. Pro is chosen
to start with.

### Screen Readers

**Screen Readers** has checkboxes for NVDA and JAWS for ARM. NVDA is
checked to start with. Guest House downloads the one you choose from its
maker and installs it with Windows. Checking one unchecks the other. You
can install the other one yourself in Windows later.

With NVDA checked, **NVDA uses its laptop keyboard layout** is checked
too. On a Mac keyboard, NVDA's key is then Caps Lock.

### Windows Setup Answers

**Windows Setup Answers** holds what Windows Setup won't ask you,
because Guest House writes it into this machine's answer file. Each
answer is filled in from your Mac. Choose **Let Windows ask** on any of
them to answer it in Windows instead.

- **Region**, **Keyboard** and **Time zone** are pop-up menus. Type a
  few letters to jump to a choice.
- **Computer name** is a text field. Leave it empty to use the name
  shown, made from the machine's name.
- **Privacy** is a pop-up button. It has the most private choice, which
  is the default, or Windows' recommended settings.
- **Windows account** is a pop-up button with two choices.
  - **Microsoft account** means you sign in during setup.
  - **Local account on this PC** asks for your name, a user name and a
    password. The password can be empty. Windows then skips its sign-in
    screens and signs in by itself the first time. So NVDA installs and
    starts with nothing for you to do. You can add a Microsoft account
    later in Windows' Settings.

Two things are answered without asking. The answer file accepts
Microsoft's license terms for the edition you chose, as a PC maker's
install does. And it turns off Setup's hardware checks (TPM, Secure
Boot, memory, processor and storage), so a virtual machine isn't refused
on them.

### Cancel and Create Virtual Machine

Escape cancels, and Command-Return creates. While the machine is being
created the button reads "Creating virtual machine, please wait". It
takes a moment, because Guest House builds the machine's disk file right
then.

If you press Create before the form is complete, the wizard tells you, on
screen and out loud, what is still needed. That is guidance, not an error.
Nothing is broken. The form just isn't finished yet.

When creation finishes, the wizard closes and you are back in the
Virtual Machines list. The new machine is a row in the table, with its
buttons under "Controls for" and its name.

---

## 7. The install: what you will hear

Start the machine. Section 8 covers the keyboard steps, so read it
first.

Guest House begins by opening your ISO and reading the list of Windows editions
inside it. If that check fails, you get a spoken explanation of what was
wrong with the file. That is on purpose. A bad ISO caught in seconds is
much kinder than one caught forty minutes into an install.

Then Guest House builds custom installation media on your disk and starts the
virtual machine. The build is fast, just seconds on a fast Mac.

### The first announcement

> Install media ready. Windows Setup is starting, and it runs by itself:
> about 20 to 40 minutes, with a few restarts. Windows doesn't speak while
> it installs, so long silences are normal. Guest House will tell you how it's
> going every 10 minutes.

Guest House's announcements come through VoiceOver when it's on, in your
own VoiceOver voice, whether or not Guest House is the app in front.
Section 3 has the one-time setting that needs. With VoiceOver off, the
Mac's system voice says them instead. Either way you hear them. Section
12 lists them all.

### The milestone announcement

A few minutes later, Guest House says:

> Windows Setup is underway and will restart the virtual machine a few times.
> This takes a while.

What it says next depends on the screen reader you chose in the Setup
Wizard. With NVDA chosen, it says:

> Windows doesn't speak while it installs; NVDA talks once Windows signs
> in. If nothing talks then, enter Windows and press
> Control-Command-Return to turn on Narrator.

With no screen reader chosen, it says:

> Windows will not speak on its own. When Setup is done, enter Windows
> and press Control-Command-Return to turn on Narrator.

This is the part people get wrong: **Windows does not talk while it
installs.** Silence after this point is normal and expected. It does not
mean the install failed. Your Mac's fans may run hard the whole time.
That is also normal.

### Updates every 10 minutes

Every 10 minutes Guest House says how the install is going, for example
"Windows is still installing, 20 minutes so far."

With a Microsoft account, Windows stops at its sign-in pages and waits
for you. So once Setup is underway, those updates also say to enter
Windows and turn on Narrator to hear where it is.

When Windows reaches its first sign-in, Guest House says "Windows is
installed and signed in." Then it says either that your screen reader is
talking, or how to turn on Narrator.

### How long is "a while"?

It varies a lot between Macs. On fast hardware it has been under a
minute. On slower machines it can be much longer. Do not treat any
particular length of time as wrong.

### The Windows startup sound

You may hear a Windows startup sound. When Setup reaches the setup
screen, Windows sometimes plays its own startup chime. If you hear it,
Setup has got that far. But it does not play every time, so not hearing
it proves nothing. Either way the steps are the same: wait, then try the
Narrator shortcut. If nothing happens, leave Windows, wait longer, enter
it again, and try again.

---

## 8. The keyboard model: when to turn VoiceOver off

This is the most important section in the guide. Please read it before your
first install, not after.

Here's the main idea. While your keyboard is in Windows, you are a Windows
user. VoiceOver should be off. If two screen readers are running at once,
they fight over the same keystrokes, and neither one works right.

### Starting a machine

1. In the Virtual Machines list, press **Command-F5** to turn VoiceOver
   off first, while the keyboard still belongs to the Mac.
2. Press **Command-Shift-S** to start the virtual machine, or use the
   machine's Start button.
3. As soon as the Windows view appears, your keyboard is in Windows. You
   don't have to do anything else. You will hear two rising notes and
   then **"Entering Windows"**. The Mac's system voice says it, since
   VoiceOver is off at this point. That's how you know the handover
   happened.

From here, every keystroke goes to Windows.

### Leaving Windows

1. Press **Control-Command-Escape**. This always brings your keyboard
   back to the Mac.
2. You will hear two falling notes and **"Entering Mac."**
3. Press **Command-F5** to turn VoiceOver back on.

The pointer can do it too. Push it against the top edge of the machine's
screen and keep pushing up for about a second and a half. Guest House
says why the keyboard came back. A quick flick to the top doesn't count,
and nor does a drag. This is off while the machine's trackpad and mouse
are off, and while the machine uses 3D graphics. You can turn it off in Guest House's Settings, under Keyboard.

### The bar in a machine's window

A Windows or Linux machine's window has a bar before the machine's
screen. It says where your keyboard is, and how to change that:

> Your keyboard is in Windows. Control-Command-Escape returns to the
> Mac. So does pushing the pointer against the top edge of Windows's
> screen and keeping on pushing for a moment.

or, with the keyboard on the Mac:

> Your keyboard is on the Mac. To go into Windows, press Command-Shift-E
> or use the Enter Windows button.

Guest House uses the machine's name where these say Windows.

- **Enter**, with the machine's name, is on the bar while your keyboard
  is on the Mac.
- **Return to Mac**, **Save**, **Shut Down** and **Force Stop** are on
  the bar too.
- While the machine has your keyboard, a frame shows round its screen.
- **Hide this bar while the keyboard is in the machine** is a checkbox
  on the bar. VoiceOver can still reach the bar while it's hidden. The
  same choice is in Guest House's Settings, under Keyboard.

### Going back into Windows

Turn VoiceOver off, then press **Command-Shift-E** (Enter Windows).
That's the only thing Command-Shift-E does. It sends your keyboard back
to a running machine after Control-Command-Escape brought it to the Mac.
You never need it when starting a machine, because starting puts you in
Windows on its own.

### Two rules that follow from this

#### Control-Command-Escape only goes one way

That's on purpose. Control-Command-Escape always brings the keyboard
back to the Mac. It never sends it to Windows. Going into Windows is
always something you do on purpose: by starting a machine, by choosing
Enter Windows, or by switching to the machine with Command-Tab. Guest
House will never hand your keyboard to Windows without you asking.

#### Guest House's shortcuts never use Control-Option

Control-Option is VoiceOver's own pair of keys, so Guest House stays
away from it everywhere.

### If you keep VoiceOver on

You can leave VoiceOver on while your keyboard is in Windows. Most keys
reach Windows anyway. The ones that don't are keys held with
Control-Option, because VoiceOver keeps those for itself. In Windows,
Control-Option is Control-Alt. So two kinds of key do nothing:
Control-Alt with the arrows, which moves around a table in NVDA or JAWS,
and Control-Alt-N, which starts NVDA.

For those, hold **Command-Option** instead. While VoiceOver is on, Guest
House sends Command-Option with a key to Windows as Control-Alt with that
key. Command-Option-Right Arrow is Control-Alt-Right Arrow. Add Shift for
Control-Alt-Shift. The Start menu doesn't open when you let go.

Guest House tells you this the first time your keyboard goes into a
machine with VoiceOver on. And if you turn VoiceOver off with Command-F5
while you are in the machine, Guest House turns it back on when you
return to the Mac.

### Two quirks worth knowing in advance

#### Command-F5 may open the Start menu

Pressing Command-F5 while your keyboard is in Windows may open the Start
menu. Windows sees part of the shortcut as a plain tap of the Windows
key. If that happens, press Escape to close Start. This is also why the
steps in this section turn VoiceOver off before the keyboard changes
sides.

#### The Windows key toggles Start

The Windows key doesn't just open Start. It opens and closes it. If you
leave Windows with the Start menu open, it's still open when you come
back. Your first tap of the Windows key will then close Start instead of
opening it. A sighted person would glance at the screen and catch this,
but blind users can't. So if a tap seems to do nothing, it may have
actually done the opposite of what you expected.

---

## 9. Screen readers in Windows

Narrator gets you through Windows setup, because it is built in. When
you make the machine, Guest House can also install NVDA or JAWS for ARM,
so one of them is talking when you first sign in. Choose one. NVDA is on
by default. JAWS needs your own license. Without one, it runs for 40
minutes at a time. You can install the other one yourself in Windows
later. Use whichever screen reader you use.

### Narrator

Once your keyboard is in Windows, press:

**Control-Command-Return**

On a Mac keyboard, Command acts as the Windows key, so this is Windows'
standard Narrator toggle. Narrator will introduce itself. From that point
Windows speaks for itself and you are using Narrator, not VoiceOver. The
same shortcut turns Narrator back off.

### Windows setup and your account

Which account Windows signs in with is settled in the Setup Wizard,
under Windows Setup Answers (section 6). There are two choices:

- A Microsoft account, which you sign in to during setup with Narrator.
- A local account, from the name and password you typed there. It skips
  Microsoft's sign-in screens altogether.

There are no tricks to play in Windows Setup itself.

### JAWS and NVDA

Set your screen reader to laptop layout, unless your keyboard really has
the keys for desktop layout. Desktop layout leans on the number pad and
the Insert key. MacBook keyboards and most Apple keyboards have neither,
and laptop layout is made for exactly that. If you use a full PC-style
USB keyboard that does have a number pad and an Insert key, desktop
layout should work too. If you are coming from a PC, this is easy to
forget, so please check it before you blame anything else.

### Caps Lock

In Windows, Caps Lock does everything it does on a PC. That includes
acting as your screen reader's key, whichever screen reader you use. macOS
normally insists on handling Caps Lock itself. So Guest House asks macOS
to stop doing that while your keyboard is in Windows. When you take your
keyboard back to the Mac, Caps Lock goes back to normal Mac behavior.

The change is temporary. It disappears when you leave Windows or quit
Guest House. In the unlikely event it ever seems stuck, restarting your Mac
undoes it completely.

On the Mac side, Caps Lock behaves the way it always does on a Mac. With
VoiceOver running, press it twice quickly to toggle caps. With VoiceOver
off, a single press works. macOS also has a built-in short delay on
engaging Caps Lock, so a firm press works better than a quick tap. None
of this is Guest House.

---

## 10. Keyboard reference

### Guest House's own commands (Mac side)

These commands work with your keyboard on the Mac or in the machine:

- **Command-Shift-I** is Speak Status. Guest House says which machine is
  running, paused or shut down. It says whether your keyboard is on the
  Mac or in Windows, and which USB devices are attached. It speaks
  through VoiceOver when VoiceOver is on, and in the system voice when
  it's off. So it works either way.
- **Command-Shift-O** is Read Screen. It reads the machine's screen
  aloud. Use it while no screen reader runs in the machine: during
  Setup, a restart, or a blue screen.
- **Command-Option-Shift-O** is Describe Screen. It says what the
  machine's screen looks like.
- **Command-Option-Shift-I** is Speak Updates and Disk. It says how full
  the machine's disk is and how many updates are waiting.
- **Command-Option-Shift-C** is Check This Machine. It checks what you
  rely on in the machine, such as sign-in, the screen reader, sound, the
  clipboard and the shared folder. It says what's wrong and what to do.
- **Command-Shift-V** is Type Clipboard into Windows. It types the
  clipboard's text as key presses.
- **Command-Shift-D** is Send Ctrl-Alt-Delete. It sends
  Control-Alt-Delete to Windows.
- **Command-Option-Shift-A** is Say Last Message Again. It repeats the
  last thing Guest House said.
- **Command-Option-Shift-N** is Say Held Messages. It says the notices
  that were held back (section 12).
- **Command-Option-Shift-X** is Stop Speaking. It stops Guest House's
  own voice, and drops the lines waiting behind it. It can't stop what
  VoiceOver is already saying. Press Control for that.

The other commands need your keyboard back on the Mac, since Command is
the Windows key in a machine:

- **Command-Shift-S** starts the virtual machine. Your keyboard is in
  Windows automatically once the machine's view appears.
- **Command-Shift-E** is Enter Windows. It returns the keyboard to a
  running machine after Control-Command-Escape.
- **Command-Shift-F** is the Send File command. Its menu item names the
  machine's system, such as Send File to Windows. Pick a file on your
  Mac, and it lands in the
  machine's Downloads folder. It goes through the agent Guest House
  installs with Windows. In Finder, the right-click menu's **Send to
  Virtual Machine** (under Quick Actions or Services) does the same for
  the selected files.
- **Command-Shift-L** is Virtual Machines List, in the Window menu. It
  brings the Virtual Machines list back, or opens it, while a machine's
  window is in front.
- **Command-Shift-J** is Recent Messages, in the Window menu (section
  12).
- **Command-Shift-R** resets the virtual machine (see section 13).
- **Pause**, **Resume**, **Save**, **Shut Down** and **Force Stop…** are
  in the Virtual Machine menu, each with the machine's name. They act on
  the machine in front, as the buttons in the Virtual Machines list do.
  They have no keys of their own, so one wrong key can't end a machine.
  Resume also sets the machine's clock from the Mac's.
- **Control-Command-Escape** brings the keyboard back to the Mac.
- **Command-F5** turns VoiceOver on and off. This is macOS, not Guest House, but
  it is half the routine.

### Screen readers that stop

If NVDA or JAWS stops, Guest House presses its start key in Windows and
tells you. You can turn that off in Guest House's Settings
(Command-Comma), under Watching Machines.

The restore point before updates is there too. It is off unless you turn
it on. In testing, Windows sometimes didn't come back from the restart
after one of these restore points.

### Commands that are dimmed

Commands that can't do anything right now are dimmed in the Virtual
Machine menu, and VoiceOver reads them as "dimmed". Examples:

- Enter Windows, when nothing is running.
- Send Ctrl-Alt-Delete, Send File and Reset, when Windows isn't running.
- Return Devices to Mac, when nothing is in a machine.

Pressing a dimmed command's keys only beeps. Speak Status is never
dimmed, so it can always tell you why. While Windows is installing,
Speak Status also says how long Setup has been running and how much it
has written to the disk so far.

### Copying and pasting

Copy on the Mac, enter Windows, and paste. What you copy in Windows is
ready to paste on the Mac at once. Each machine's Settings has a **Share
the clipboard** switch to turn this off.

### Force Stop asks first

Force Stop asks first, with Cancel as the default, wherever you find it.
It asks because it turns Windows off at once. It is also offered while
Windows is shutting down, in case Windows stops answering.

### Quitting with Windows running

If you quit Guest House, or close its window, while Windows is running,
Guest House asks first. Cancel is the default, so Return keeps you where
you are.

- **Shut Down Windows and Quit** shuts Windows down properly, and quits
  Guest House when it has finished. You can keep using Guest House
  meanwhile.
- **Quit Now** turns Windows off at once, like pulling the plug.

Either way, any USB devices go back to your Mac first.

### A note on Command-Shift-S

In this build, Command-Shift-S starts a machine only when you have
exactly one machine and nothing is running. With no machines, or more
than one, you get a beep and an explanation instead of a guess.

With more than one machine, the Virtual Machine menu has a Start submenu
that lists each machine by name. Choose the one you want. The Start
buttons in the Virtual Machines list work too.

### Mac keys inside Windows

- **Command** acts as the **Windows key**.
- **Command-Option** with a key is **Control-Alt** with that key, while
  the Mac's VoiceOver is on. See section 8, "If you keep VoiceOver on".
- **Caps Lock** is your screen reader key. See section 9.
- **Control-Escape** opens Start, a useful alternative route.
- **Fn-Delete** is **forward delete**.
- **Shift-Delete** is **permanent delete**. It deletes without going to
  the Recycle Bin.
- **Shift-F10** opens the **context menu** in Windows applications.
- **Control-Command-Return** toggles **Narrator**.
- **Control-Alt-Delete** cannot be typed directly. Use Command-Shift-D
  from the Mac side, which sends it to the machine's virtual hardware.

---

## 11. Devices, Command-Tab, Settings and sharing

### Keyboards

USB keyboards work. Type on whatever keyboard you like. Guest House
forwards keys the same way no matter which keyboard you use.

### A keyboard for Windows

In a Windows machine's Settings, under Keyboard for Windows, you can
choose a second keyboard, USB or Bluetooth. It types only into Windows
while Windows runs, whichever app is in front. Your Mac's own keyboard
stays with the Mac and VoiceOver, so there's nothing to switch. Guest
House never takes the Mac's built-in keyboard or its only one.

Things to know:

- Your Mac's own keyboard may not be connected yet when Windows starts:
  a Bluetooth keyboard at login, say. Guest House says so and waits.
  It takes the keyboard for Windows as soon as the Mac has another.
- If the Mac's other keyboard goes away for more than a few seconds, the
  keyboard for Windows types on the Mac until it's back.
- A machine with a keyboard for Windows may start when Guest House
  opens. It then leaves your Mac's keyboard on the Mac. Enter it from
  the list if you want this keyboard in it too.
- Pause works. On an Apple keyboard, Fn with Delete, the arrows or
  Return gives forward delete, Page Up and Down, Home, End and keypad
  Enter, as on a Mac.
- For an Apple keyboard with a § key, turn on "It's an Apple keyboard
  with a § key (ISO)". Then § and the grave accent come out where
  they're printed.

The first time, Guest House asks for Input Monitoring, since macOS lets
Guest House's helper take a keyboard only then. Choose Open Input
Monitoring. Then turn on Guest House in System Settings, under Privacy &
Security, then Input Monitoring. If macOS then offers to quit and reopen
Guest House, choose Later.

### Virtual machines in Command-Tab

Start two machines. Each is in Command-Tab under its own name. Press
Control-Command-Escape to come back to the Mac, then Command-Tab to one.
Its window comes forward with your keyboard in it.

Shut one down, and it leaves the Command-Tab list. Turn off **This
machine in Command-Tab** in one's Settings, and it leaves the list at
once.

### Windows apps in Command-Tab

While Windows runs, each app open in it is in your Mac's Command-Tab
list, and in the Dock. It is named for the app and the machine.

Press Command-Tab to choose one, and let go. The app comes forward in
Windows with your keyboard in it, for NVDA, JAWS or Narrator. A click on
its Dock icon does the same. Control-Command-Escape comes back.

If Guest House can't bring the app forward, for example while the
machine is still starting, the app's small window on the Mac says why.
Command-Shift-E in that window tries again.

A switch alone doesn't start a machine that is shut down. The small
window says the machine is shut down. Command-Shift-E there starts it
and opens the app.

The first time, Guest House puts a small helper program in Windows for
this, which takes a few seconds. The list is on unless you turn it off
in the machine's Settings.

### Keeping a Windows app in the Dock and Applications

Choose **Keep in Dock and Applications** for a Windows app. It is in
two places:

- The app's Dock menu. Go to the app in the Dock, then press VO-Shift-M
  or Control-click.
- Guest House's **Virtual Machine** menu, under **Windows Apps in the
  Dock**. Each open or kept app has its own item there.

The app is then in the Dock, and in Applications (Command-Shift-A in
Finder), in Guest House Windows Apps. **Remove from Dock and
Applications** is in the same two places.

To test it, quit Guest House and open the app from there. Check that
Guest House opens and the machine starts. After you sign in, the app
should open with your keyboard in Windows. Try two at once, too.

### Guest House's own Settings

Command-Comma in any Guest House window opens them. So does **Guest
House Settings…** in the Virtual Machines list. They have five
categories:

- **General**: updates, What's New, text size, and speech and sounds.
- **Startup and Background**.
- **Watching Machines**.
- **Keyboard**: Caps Lock as the screen reader key.
- **Devices**: Restart USB Helper.

The categories are the same toolbar of tabs as in a machine's Settings,
and work the same way. Press VO-Shift-Down to go into it, and VO-Left
and VO-Right to move through it. Command-1 to Command-5 choose a category
from anywhere in Settings, and VoiceOver says which.

A machine's own Settings are Command-Option-Comma in the Virtual
Machines list.

Under General, these are new:

- **Text size** makes the text in Guest House's own windows larger, from
  100 to 200 percent. Windows that are open change when you open them
  again.
- **Volume of Guest House's own voice** is a slider, from 10 to 100
  percent, with a **Try It** button. It is for the voice Guest House
  uses when VoiceOver is off. It doesn't change VoiceOver's volume.
- **Play sounds** turns the short sounds on or off. The words are still
  said.
- **Speak progress automatically** is on to begin with. With it off,
  Guest House says how far a download, an export or a long copy has got
  only when you ask, for example with Speak Progress (Command-P). The
  start, the end and any problem are still said.
- **Hold notices that can wait until I ask** is off to begin with. With
  it on, notices that need nothing from you are kept and not spoken,
  until you choose Say Held Messages. Problems are always said at once.

To test them, change one, then do something that speaks: start a
download, or finish a backup.

The Help menu has two new items. **Words Guest House Uses** lists the
technical words Guest House shows or says, with a search field. **Guest
House Guide** opens this guide in your browser, so it needs the
internet.

### Guest House in the background, and at login

Startup and Background, in Guest House's Settings, has three choices.
All are off until you turn them on.

- **Open Guest House when you log in.**
- **Run in the background with a keyboard for Windows.** While a machine
  with a keyboard for Windows runs, switching away from Guest House
  takes it out of Command-Tab and the Dock and hides it. Windows keeps
  its keyboard. To bring Guest House back, use Guest House's item in the
  menu bar, or open Guest House again. Pressing VO-M twice reaches the
  menu bar item.
- **Show machines on the second monitor.** With two monitors, a
  machine's window opens on the one without the menu bar. It stays there
  in the background for someone sighted to watch.

To have a machine start whenever Guest House opens, turn on **Start When
Guest House Opens** in its row while it's shut down. Only one machine
can have it.

With all of these on, your Mac logs in, Guest House opens out of the
way, and Windows starts, ready for its keyboard.

### A monitor for a machine

In a machine's Settings, under Monitor, choose the monitor its window
always opens on. The window fills that monitor every time the machine
starts, the way a keyboard for Windows always belongs to it.

Guest House remembers that monitor, so it's the same one after a
restart. If it isn't connected, Guest House says so and opens the window
on another monitor. The window moves back as soon as you connect it. In
the background, a window on a monitor without the menu bar stays up.

### Mice and trackpads

Mice and trackpads work. On machines installed with Guest House 0.1.1 or
later, the Windows pointer follows your finger exactly. Clicks land
where the pointer is, from the very first start.

Machines installed with an earlier Guest House need two small pieces of
software added inside Windows first. That is a one-time job of about ten
minutes, described at the end of section 14.

### Sound

Headsets and speakers work for listening. Windows audio plays through
whatever output your Mac is using.

If sound crackles, open the machine's Settings, then Sound, and in
**Sound smoothness** choose **Smoothest sound**. **Balanced** is the default. **Fastest speech**
gets speech to you about 40 milliseconds sooner, but it can crackle
while your Mac is busy. The change takes effect at the next Start.

### USB devices

Other USB devices can go straight to Windows. When you plug one in while
Windows is running, Guest House sends it or asks first, depending on
your USB Devices setting. Braille displays and USB microphones work this
way. The README's USB devices section explains the choices.

A device that stayed on the Mac can be sent without unplugging it.
Choose **Attach USB Device…** (Command-Shift-U) in the Virtual Machines
list or in the Virtual Machine menu.

If a device still won't go across, choose **Restart USB Helper**. It
returns every device to the Mac and starts Guest House's helper again.
The helper is the part of Guest House that sends devices to a machine.

### Getting devices back

**Return Devices to Mac…** (Command-Shift-M) is in the Virtual Machines
list and in the Virtual Machine menu. It lists every USB and Bluetooth
device in Windows, each with a **Return to Mac** button. **Return All to
Mac** gives them all back.

A Bluetooth device waiting to reconnect is listed too, with **Keep on
Mac** if you'd rather it stayed. The keyboard for Windows is shown with
where to change it in Settings.

### Bluetooth devices

Bluetooth devices can go to Windows too, with no USB port. Choose
**Bluetooth Devices…** (Command-Shift-B) in the Virtual Machines list or
in the Virtual Machine menu. Then choose the **Send to** button beside
a braille display, game controller or other device. The button names the
machine.

Windows sees it as a USB device of the same kind. A Bluetooth braille
display shows up as a standard HID braille display, which NVDA and
Narrator find by themselves. HID means human interface device: the
standard way keyboards, braille displays and game controllers talk to a
computer.

Your Mac doesn't use the device while it's in Windows. **Return to Mac**
gives it back, and so do saving or shutting down Windows.

Things to know:

- The device may disconnect while it's in Windows: a braille display
  going to sleep, say. It's then on the Mac until it reconnects. Then it
  goes back to Windows by itself, as long as Windows is still running.
- Wake a sleeping device by pressing a key on it first.
- A braille display that uses Bluetooth serial, not HID, won't show up.
- A keyboard is better chosen as Keyboard for Windows, in Settings.
- A device with keys, like a braille display whose keys type, needs
  Guest House allowed under Input Monitoring. The first time, Guest
  House says why and macOS asks. Turn on Guest House in System Settings,
  under Privacy & Security, then Input Monitoring. Guest House sends the
  device as soon as it's on. If macOS then offers to quit and reopen
  Guest House, choose Later.
- A braille display sent through its USB cable doesn't need this.

### The USB helper's first set-up

The first time a device goes to Windows, Guest House sets up its USB
helper. macOS may ask you to allow it, or it may not. If it asks, the
request reads fine with VoiceOver. If you aren't an administrator on
your Mac, allowing it may need an administrator's name and password.

### Microphone and camera

Your Mac's own microphone and camera can reach Windows. Turn each on in
the machine's Settings, in the Devices category, under Microphone and
Camera. They take effect at the next Start. macOS asks once for
permission for each.

Each is only on while an app in Windows uses it. Guest House says when
the camera turns on and off. In Windows the camera is called Mac Camera.

The microphone is off until you turn on **Let Windows use your Mac's
microphone**. While it is off, an app that records in Windows, such as a
call in Zoom, hears only silence. When something in Windows tries to
record, Guest House says the microphone is off for that machine and how
to turn it on. It says this once each time the machine runs. It doesn't
count the first two minutes after a start or restart, because Windows
opens the microphone by itself as it starts.

### USB storage

Thumb drives and other USB storage don't reach Windows yet. macOS 27
blocks it, and I'm working with Apple on a fix. Guest House tells you
when you plug one in.

### Remote Desktop from the Windows App

Remote Desktop lets you use a machine from another app or device, over
the network. Microsoft's **Windows App** is the Remote Desktop client.
It is free on the App Store for Mac, iPad and iPhone. It can open a
Windows or Linux machine running in Guest House.

To set it up:

1. Open the machine's Settings. Under Remote Desktop, turn on **Let the
   Windows App connect**.
2. Choose a user name and a password.
3. Choose whether only this Mac or your whole network may connect.
4. Choose Save Settings.

Guest House keeps the password in your Mac's keychain. It makes the
account in the machine and turns the machine's Remote Desktop host on.
Windows 11 Pro has its own host. Linux gets a program named xrdp.

Guest House then tells you the address to type. It is the machine's name
with .local, such as amena-pc.local, or the Mac's address with a port.
The name works while the machine is running. In the Windows App, add a
PC with that name, and sign in with the user name and password you
chose.

Things to know:

- Windows 11 Home has no Remote Desktop host, so Guest House says so
  there. macOS machines don't do Remote Desktop.
- If the machine already has an account with that name, Guest House
  changes that account's password to the one you typed. It does this
  once. If you later change the password inside the machine, Guest House
  leaves it alone, unless you type a new one in Guest House.
- On Linux the remote session goes through xrdp. Guest House installs
  the distribution's xrdp sound module where there is one: Debian 13,
  Ubuntu 24.04 and newer. The session has sound there and is silent
  elsewhere. Guest House says which when it sets the machine up.
- On Linux, use a different account from the one signed in at the
  machine's own screen.
- The port Guest House chose may be in use on your Mac when the machine
  starts. Guest House then moves to the next free one and tells you the
  new address.
- The first time a machine is reachable from your whole network, macOS
  may ask whether to allow incoming connections to qemu-system-aarch64.
  Allow it. That is the name of the program that runs the machine.

### Sharing a folder

To open a Mac folder in Windows, open the machine's Settings and choose
**Choose Folder to Share…**, then Save Settings. The folder is a network
drive in File Explorer. If Windows is running, it gets the folder as
soon as you save, with no restart. Press F5 in File Explorer if it still
shows the old contents. Turn on the read-only option if Windows should
only read the folder.

### When the Mac sleeps

If the Mac sleeps with Windows running, Guest House pauses Windows
first. It resumes Windows when the Mac wakes, and tells you. It also
sets Windows' clock from the Mac's. If it still can't set the clock
after two minutes, it says so, and says how to set it in Windows.

Resume does the same after you paused a machine yourself: it sets the
machine's clock from the Mac's.

---

## 12. Sounds and announcements

Guest House's announcements are spoken by VoiceOver when it's on, in
your own voice and at your own rate.

- While Guest House is in front, each one is an accessibility
  announcement, spoken after whatever VoiceOver is saying.
- While you're in another app, Guest House asks VoiceOver to speak them.
  Section 3 has the one-time setting that needs.
- With VoiceOver off, or until that setting is on, the Mac's system
  voice speaks them.

Either way, Guest House plays these sounds:

- **Glass** means something succeeded.
- **Basso** means something failed.
- **Tink** is a neutral change of state, or guidance. It is not a verdict,
  just information: a form needs one more field, say.
- **Two rising notes** mean the keyboard just went to a virtual machine.
- **Two falling notes** mean it just came back to the Mac. These two are
  Guest House's own, so you can tell where the keyboard is even while a screen
  reader is talking over the words.

**Play sounds**, in Guest House's Settings under General, turns these
sounds off. The words are still said.

The sound always plays immediately. Speech waits its turn. Nothing Guest
House says interrupts anything else, failures included, and nothing is
dropped. If two announcements land within a second of each other, the
second one queues behind the first.

A failure's Basso sound still plays the instant it happens. So you know
something went wrong before its words arrive. The lines come in the
order things happened. So a success you hear before a failure is
history, not a claim.

### Hearing a message again

- **Say Last Message Again** (Command-Option-Shift-A) repeats the last
  thing Guest House said.
- **Recent Messages** (Command-Shift-J, in the Window menu) lists
  everything Guest House has said since it opened, newest first, up to
  100 messages. Each starts with its time and its kind: Success, Failure
  or Information. Read it line by line with VoiceOver or a braille
  display. **Copy All** copies the list.
- **Say Held Messages** (Command-Option-Shift-N) says the notices that
  were held: while a machine's screen reader was talking, or because
  **Hold notices that can wait until I ask** is on.
- **Stop Speaking** (Command-Option-Shift-X) stops Guest House's own
  voice.

All but Recent Messages work with your keyboard in a Windows or Linux
machine too. The last message is also shown in the Virtual Machines
list, under Status.

### Announcements you may hear, and what they mean

- **"Install media ready. Windows Setup is starting…"** The media
  build finished, and the virtual machine is starting.
- **"Windows Setup is underway…"** The milestone in section 7.
- **"Windows is still installing, 20 minutes so far."** Said every 10
  minutes until Windows is installed, so a silent install never sounds
  like a stuck one.
- **"Windows is installed and signed in."** Windows reached its first
  sign-in.
- **"Entering Windows"** and **"Entering Mac"**. The keyboard changed
  sides. The rising or falling notes say which way. Guest House uses the
  name of the machine's system, so you may hear "Entering Ubuntu" or
  "Entering macOS".
- **"Another window took the keyboard. Turn VoiceOver on to check."** See
  section 13.
- **"Entering Windows" again, after that.** The window that took the
  keyboard went away, and the keyboard is back in the machine. You will
  usually not hear this one. By then VoiceOver is normally back on, and
  this line stays quiet while VoiceOver is running.
- **A Basso sound with advice on what to do** means Guest House's
  watchdog believes the virtual machine is stuck during installation.
  See section 13.

### If speech lags behind your keys

In the machine's Settings, under Sound, choose Fastest speech, then
start the machine again. It keeps less sound waiting on the Mac. If the
sound crackles, go back to Balanced, and please tell us.

---

## 13. When something seems wrong

### Your keystrokes stop reaching Windows

Some other window on your Mac has taken the keyboard. Commonly it is a
dialog that appeared without you knowing. With VoiceOver off, you have
no way to notice it, so Guest House tells you:

> Another window took the keyboard. Turn VoiceOver on to check.

What to do:

1. Press **Command-F5** to turn VoiceOver on.
2. Find the window that took the keyboard and deal with it: read it,
   answer it, or close it. It already has your keystrokes, so you can
   type into it directly.
3. Press **Control-Command-Escape** to bring the keyboard back to the
   Mac, and check that nothing else is waiting.
4. Turn VoiceOver off, then enter Windows again with **Command-Shift-E**.
5. One cleanup note: turning VoiceOver on in step 1 may have opened the
   Start menu in Windows. Once you are back in Windows, press Escape to
   close it.

Even if you hear no announcement, apply the same reasoning. Keys that do
nothing are much more likely to mean a window on the Mac took the
keyboard than a crashed virtual machine. Check the Mac before assuming
the worst.

Guest House announces this instead of fixing it, on purpose. It will not fight
another application for your keyboard. A program that fights for your
keyboard is a program you can't escape from.

### One key never reaches Windows, everything else works

The Mac took it. See the general rule at the end of section 4: find the
macOS keyboard shortcut using that key and turn it off.

### Caps Lock stopped working on my Mac

Quit and relaunch Guest House, or restart your Mac. Either one fully restores
normal Mac Caps Lock behavior. See section 9 for what Guest House does with Caps
Lock and why.

### Frozen, silent, and the fans are roaring

This is very often Windows working, not Windows dying. Windows performs
update and repair passes with no video output and no sound at all. One
of those passes during development ran for roughly an hour. It was black
and silent, and used the whole processor the whole time. Then it
finished perfectly normally.

So please do not reset a machine just because it has gone quiet. Give a
silent stretch up to an hour before you conclude anything. Guest House's
watchdog applies the same rule itself. It checks whether the virtual
disk is still being written to, and stays quiet when it is. That way it
never nudges you into interrupting a healthy repair.

If Guest House does raise the alarm, it has already established that the disk is
not moving either.

### Shut Down takes a long time

Shut Down presses the machine's power button, and Windows can ignore
that. It does so at its lock screen, or when an app is asking whether to
save your work.

After 45 seconds without a shutdown, Guest House tells you. Windows may
be asking whether to save your work. Half a minute later, Guest House
asks Windows again through the agent it installed. That closes open
apps without saving, the way Windows' own Shut Down does.

To answer Windows first, press Command-Shift-E to enter the machine.
Guest House waits for as long as you are in it. When you return to the
Mac and Windows still has not shut down, Guest House gives you another
half minute, and says so. You can enter the machine again as often as
you like.

After two minutes it reminds you that Force Stop is there.

Force Stop turns the machine off at once, like pulling the plug. So give
the agent its chance first. A Windows update can take several minutes to
finish.

### Windows is silent and does not respond, but the machine seems alive

Windows recovery screens, like Startup Repair and the recovery
environment, have no screen reader at all. Silence there is not a dead
machine. It is a screen you cannot hear.

If you suspect you are on one, press Command-Shift-O. Read Screen reads
the machine's screen aloud. A phone camera app that reads text out loud,
such as Seeing AI, pointed at the screen will also tell you what is
there. Report what you find. A machine stuck in recovery is something I
want to know about.

### The Windows window looks black but Windows is clearly running

If sound works and Windows responds to keys, but a sighted person would
see a black window, report it. This was a real bug. Windows sometimes
drew to a display output the window wasn't watching. It was found and
fixed before your build, and it should not happen anymore. That is
exactly why I want to hear about it if it happens again.

### If the virtual machine is completely frozen

Before you force-quit anything, capture the evidence. It only exists
while the freeze is happening. Paste this into Terminal and press Return:

    sample $(pgrep qemu-system) 10 -file ~/Desktop/avm-freeze-sample.txt

It runs for about ten seconds and writes a file called
avm-freeze-sample.txt on your Desktop. Attach it to your report along with
the diagnostic log. If Guest House itself is frozen too (no speech, no response to
its own commands), run it a second time with Guest House in place of qemu-system.

Then force-quit and report what happened.

### Secure Boot and Insider builds

Secure Boot is a check, made as a computer starts, that its system
hasn't been tampered with. Insider builds are Microsoft's test versions
of Windows.

Machines made with this version have Secure Boot, with Microsoft's keys.
Windows needs it before it offers Insider preview builds. For a machine
made earlier, shut it down, open its Settings, turn on **Secure Boot**,
and choose Save Settings.

Guest House asks first, because it resets the machine's firmware
settings, keeping a copy. Firmware is the small program that starts a
computer before its system loads. Windows normally starts again on its
own.

If BitLocker or device encryption is on in Windows, it may ask for your
recovery key, so have it ready. Turning Secure Boot off again puts the
old settings back. If Windows doesn't start after the switch, turn
Secure Boot off and report it, with a diagnostic log.

### Restore points

A restore point saves a machine as it is, so you can put it back later.

Before something risky, such as a big update or Insider builds, open the
machine's Settings and choose **Save a Restore Point…**. It is in the
Startup and Recovery category. Give it a name you'll recognize.

The machine can be shut down. A Windows or Linux machine can also be
running, and its restore point then keeps open apps too. If a machine
can't save one while it runs, Guest House says so and asks you to shut
it down first.

If things go wrong, choose **Restore** beside that restore point. Guest
House asks first, with Cancel as the default, because everything since
that restore point is lost.

The disk, the firmware settings and the TPM all go back together. The
TPM is the machine's security chip. So BitLocker and Windows Hello keep
working. A restore point made with Secure Boot on can only be restored
with Secure Boot on, and the other way round. Guest House says so if
they differ.

Guest House saves a restore point called **Fresh install** by itself, the first
time you start a machine after Windows is set up. Restoring it gives you a
brand-new Windows in a minute or two.

Guest House also saves an **Automatic** restore point by itself, as the
machine starts. It does this at most once a week, and keeps the two
newest. Your own restore points are never touched. If a Windows update
breaks something, a screen reader most often, the automatic restore
point from before it is at most a week old.

Windows installs updates while it runs and as it shuts down. So this
weekly restore point can't be from the exact moment before an update.
But one saved at Start is always from before the updates installed after
it.

### Reinstalling Windows

To start over completely, choose **Reinstall Windows…** in Settings
while the machine is shut down. Guest House asks first, because it
erases everything in Windows on that machine. If you chose a local
account, it asks for the Windows password again, twice. **Show the
password** shows what you typed. If the two passwords differ, the
question stays open and says so, and you can fix them there. It installs
Windows again from the same installer the next time you choose Start.

### Telling us about a problem

Choose Help, then Report a Problem, right after the problem if you can.
Section 18 says what it asks and what it sends.

### Resetting a virtual machine

**Command-Shift-R** resets the machine. It is the equivalent of the reset
button on a physical PC. A confirmation appears with Cancel as the
default, so Return backs out.

Three things to know:

1. **Reset is a last resort, not a troubleshooting step.** During
   development, a reset at a desktop that seemed idle is what set off
   the hour-long repair pass described earlier in this section.
   Resetting is a gamble even when things look calm.
2. **After a reset, the keyboard does not automatically return to
   Windows.** Use Command-Shift-E again.
3. **Silence after a reset is expected.** See "Frozen, silent, and the
   fans are roaring" in this section.

### A known problem that is not Guest House's

Once in a while a virtual machine can hang at firmware startup after one
of Windows Setup's own restarts. No display, no progress, no sound. This
is a confirmed bug in the firmware that Guest House uses, not in Guest
House itself, and its makers have not fixed it yet. It is uncommon and
unpredictable. If you hit it, Command-Shift-R is the recovery attempt,
and please report it.

---

## 14. Starting Windows again after the install

Start the machine as normal. Guest House checks whether that machine's Windows
installation already completed. If it has, it starts straight from the
disk. It does not rebuild installation media or reattach the ISO. You do
not have to do anything to make this happen, and you cannot accidentally
reinstall over a working Windows.

Remember the routine each time: turn VoiceOver off, then start. The
keyboard is in Windows automatically.

### Adding mouse support to a machine installed before version 0.1.1

Machines created with Guest House 0.1.1 or later get working mouse support
automatically. The installer adds two small pieces of software during
Windows Setup, and there is nothing for you to do.

A machine installed with an earlier Guest House is missing those two
pieces. Adding them takes about ten minutes, and is a one-time job. It
happens entirely inside Windows, with your screen reader. They are the
same two pieces, the same versions, that Guest House installs
automatically on fresh installs.

One warning before the steps, because it is the one way this goes wrong.
The driver disc you are about to download also contains an installer
called virtio-win-guest-tools. Do not run it. On ARM64 Windows it fails
partway through and undoes itself, leaving you where you started. The
order of the steps that follow is the one that works.

1. **Download two files in Windows.** In your browser inside Windows,
   download
   [the virtio-win 0.1.285 driver disc image, about 700 megabytes](https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/archive-virtio/virtio-win-0.1.285-1/virtio-win-0.1.285.iso)
   and
   [the SPICE agent installer 0.10.0, about 2 megabytes](https://www.spice-space.org/download/windows/vdagent/vdagent-win-0.10.0/spice-vdagent-x64-0.10.0.msi).
2. **Mount the disc image.** In your Downloads folder, press Enter on
   virtio-win-0.1.285.iso. Windows mounts it as a DVD drive.
3. **Install the driver first. The order matters.** Open Device Manager:
   press Windows-X, then M. Under "Other devices" you will find a
   device named "PCI Simple Communications Controller" with a warning.
   That is the mouse channel waiting for its driver. Open its context
   menu, choose "Update driver," then "Browse my computer for drivers."
   Browse to the folder vioserial\w11\ARM64 on the mounted DVD drive. So
   if Windows gave the disc the letter D, the full path is
   D:\vioserial\w11\ARM64. Continue, and Windows installs the VirtIO
   serial driver from that folder.
4. **Install the agent.** In Downloads, press Enter on
   spice-vdagent-x64-0.10.0.msi and let it complete. It has no questions
   to ask.
5. **Restart Windows.**

That's the whole job. After the restart, the Windows pointer follows your
Mac trackpad or mouse exactly, and a click lands where the pointer is.
The mounted disc image does not survive the restart, and both downloaded
files can be deleted afterward.

---

## 15. Known limitations

- **You can have more than one machine.** The Virtual Machines list
  handles any number, and each machine has its own Start button. The
  limit is only in the Command-Shift-S shortcut. It starts a machine
  only when you have exactly one, because with several it would have to
  guess which one you meant. With more than one machine, use the Start
  submenu in the Virtual Machine menu, which names each machine, or the
  Start buttons in the list.
- **Microsoft's sign-in screens are Microsoft's.** With a Microsoft
  account, Windows Setup stops at them and you go through them with
  Narrator. A local account chosen in the Setup Wizard (section 6)
  skips them.
- **USB drives don't reach a machine yet.** Other USB devices do.
  Sending a USB device to a machine is called USB passthrough.
- **3D graphics in Windows is experimental.** It is a setting in the
  machine's Settings, off unless you turn it on. The README's section
  "3D graphics in Windows" says what to expect.

New machines have Secure Boot, and older ones can turn it on in Settings
(see section 13).

If a USB device you need doesn't work in Windows, please report it, with
its name and a diagnostic log.

---

## 16. Linux instead of Windows

This section starts with Ubuntu. Fedora, Kali Linux, AlmaLinux, Rocky
Linux and openSUSE Tumbleweed follow, each under its own heading.

Guest House can also install **Ubuntu Desktop for ARM**, version 26.04
LTS or later. 26.04 is the version this has been tested with.

Everything else in this guide works the same way: the Virtual Machines
list, the keyboard model, Caps Lock, Control-Command-Escape and the
announcements. Where the guide says "Windows", the app says "Ubuntu" for
an Ubuntu machine. Examples are the **Enter Ubuntu** command and the
words "Entering Ubuntu".

### Getting the Ubuntu ISO

**Download Linux…** in the Setup Wizard gets it for you (section 6). By
hand: download **Ubuntu Desktop for ARM** from ubuntu.com. The file is
named like `ubuntu-26.04.1-desktop-arm64.iso` and is about 4 gigabytes.

Two other Ubuntu downloads look similar and will not work. One is the
version for Intel and AMD PCs, whose name ends in `amd64.iso`. The other
is Ubuntu Server. If you choose either, Guest House tells you which one
you picked and which one it needs.

### Creating an Ubuntu machine

In the Setup Wizard, choose the Ubuntu ISO as the installer image. Guest House
reads it and says:

> Ubuntu 26.04.1 LTS desktop installer selected. Next: fill in the
> Ubuntu account.

An **Ubuntu Account** section then appears after the installer. Ubuntu
installs with no questions, so it needs your account up front:

- **Your name**, filled in from your Mac account. It is shown at the
  Ubuntu login screen.
- **User name**, filled in from your Mac's short user name. Lower-case
  letters, digits, hyphens and underscores, starting with a letter.
- **Password** and **Confirm password.** You will use it to sign in and
  to make changes to Ubuntu.
- **Sign in automatically**, on to begin with. Ubuntu then starts
  straight to the desktop with no password prompt.

Guest House never stores the password itself. It keeps only a scrambled
form, the hash that Ubuntu's installer asks for. It keeps that first in
the machine's own folder, and then inside the install media it builds.
It deletes the install media once Ubuntu is installed.

### The Ubuntu install: what you will hear

Start the machine. Guest House builds the install media in a few seconds, then
says:

> Install media ready. Ubuntu is installing now, with no questions. This
> takes about 15 to 40 minutes, and Ubuntu doesn't speak until it's done,
> so long silences are normal. Guest House will tell you how it's going every 10
> minutes, and when Ubuntu is installed.

Silence between those updates is expected. The installer runs with no screen reader,
because there is nothing to answer. When it finishes, the virtual machine
turns itself off, and Guest House says:

> Ubuntu is installed. Starting it now. Orca will speak when the desktop
> is ready, in about a minute. Orca's key is Caps Lock.

Guest House then starts the machine again by itself. Orca is Ubuntu's
screen reader. It speaks at the login screen or, with Sign in
automatically, on the desktop.

If the install fails, the machine turns off and Guest House says so:

> Ubuntu's install stopped with an error, and the virtual machine turned
> off. Next: press Start to try the install again. If it stops again,
> choose Help, then Report a Problem.

### Orca

- **Orca is on from the start**, at the login screen and after.
- **Orca's key is Caps Lock.** Guest House sets Orca's laptop layout, whose Orca
  key is Caps Lock, because a Mac keyboard has no Insert key. Guest House hands
  Caps Lock to Ubuntu the same way it does for Windows (section 9).
- Press **Caps Lock and H** for Orca's learn mode, and Escape to leave it.

### What Guest House sets up in Ubuntu

- No screen lock and no automatic suspend. A locked or sleeping machine
  is silent, and silence reads as broken.
- No first-run welcome screens or welcome tour, and no crash-report
  prompts.
- Guest House's small UNATTEND disk, which stays attached to the machine, is
  hidden from the desktop, so it doesn't show up as a USB drive.
- Your Mac's time zone, US English, and a US keyboard layout.
- The SPICE agent, a small program that makes the mouse work.
- Ubuntu's sound tuned for Guest House: the same sample rate as Guest
  House's audio, 48,000 Hz in a new machine, and a larger buffer, which
  removed crackling in Orca's speech.

### Known limitations for Ubuntu

- **ARM desktop images only**, Ubuntu 26.04 or later.
- **English and a US keyboard only** for now.
- **A larger disk is not used automatically.** After you make the disk
  larger in Settings, Ubuntu's main partition has to be made larger too.
- **Shut Down** shuts Ubuntu down normally, which has taken about 15
  seconds.
- **One of the first seven test installs stalled** early in the installer's
  start-up, before anything was written to the disk. Shutting the
  machine down and starting it again ran the install normally. Guest
  House watches for this. If nothing changes for 15 minutes, it says:

  > Ubuntu's install seems to have stopped. Nothing has changed for 15
  > minutes. Next: choose Help, then Report a Problem, to send the
  > details. Then shut the virtual machine down, or use Force Stop if it
  > doesn't shut down, and start it again.

  Report it while the machine is still running (section 18). For
  Ubuntu, the machine's startup log records the installer's own start-up
  messages, and the next start replaces it. Then please report it.

### Fedora Workstation

Guest House can install **Fedora Workstation** the same way, Fedora 44
or later. It has:

- The same account section, titled **Fedora Account**.
- The same announcements, with "Fedora" in place of "Ubuntu".
- Orca on at the login screen and after, with Caps Lock as its key.
- Everything listed under What Guest House sets up in Ubuntu.

Fedora 44 is the version this has been tested with. So far it has been
tested with Guest House's unattended install test only. It installed and
signed in to the desktop by itself, but Orca's speech has not yet been
listened to in the app. Please report what you hear.

#### Getting the Fedora ISO

**Download Linux…** in the Setup Wizard gets it for you. By hand: on
fedoraproject.org, go to Fedora Everything. It is under Other downloads,
or Fedora's alternative downloads. Choose **aarch64**, which is Fedora's
name for ARM, and download the **Netinstall ISO**. A netinstall is a
small installer that downloads the rest while it installs. The file is
named like `Fedora-Everything-netinst-aarch64-44-1.7.iso` and is about
1.2 gigabytes.

Two other downloads look similar and will not work. One is the
Workstation live image, whose name has `Live` in it. The other is the
version for Intel and AMD PCs, `x86_64`. If you choose either, Guest
House tells you which one you picked and which one it needs. The Fedora
Server netinstall for aarch64 also works.

#### The install downloads Fedora

The netinstall disc holds only the installer. The Workstation desktop,
about 2 gigabytes, comes from Fedora's servers with that day's updates.
The Mac needs a working internet connection. Guest House says the
install takes about 20 to 60 minutes.

#### How Fedora differs from Ubuntu

- Your account can make changes with your password. It is in Fedora's
  wheel group, which is Fedora's group of administrators. The root
  account is locked.
- Fedora's welcome tour is not installed, and its first-run screens are
  skipped.
- SELinux stays on, as Fedora ships it. SELinux is a security system
  that limits what each program may do.
- A larger disk is not used automatically, as for Ubuntu.

### Kali Linux

Guest House can install **Kali Linux** the same way (added 2026-10-30).
It has the same account section, titled **Kali Linux Account**. Orca is
on at the login screen and after, with Caps Lock as its key. It has
everything listed under What Guest House sets up in Ubuntu. Kali's
installer is Debian's, so it goes the way Debian does.

#### Getting the Kali ISO

**Download Linux…** in the Setup Wizard gets it for you. By hand: on
kali.org, under Installer Images, choose Apple Silicon (ARM64) and
download the **netinstaller**. It is named like
`kali-linux-2026.3-installer-netinst-arm64.iso`, and is about 600
megabytes. The version for Intel and AMD PCs (`amd64`) won't work, and
Guest House says so.

#### The install downloads Kali

The disc holds only the installer. The desktop and Kali's tools come
from Kali's own server, http.kali.org.

#### How Kali differs from Debian

- The desktop is GNOME, not Kali's default Xfce. GNOME's sign-in screen
  speaks with Orca, and it's the desktop Guest House's Orca settings are
  made for.
- Kali's default tools are installed, about 14 gigabytes on the disk in
  all. They are the package kali-linux-default, which is what Kali's own
  installer picks.
- Kali sets things up its own way at the end, as its own installer does.
  Your account's shell is zsh. The account is in Kali's groups,
  wireshark among them, as well as sudo.

Tested so far with Guest House's unattended install test only (Kali
2026.3, from Download Linux). It installed in 7 minutes. It signed in to
a GNOME desktop by itself, with Orca and the SPICE agent running. Orca's
speech has not yet been listened to in the app. Please report what you
hear.

### AlmaLinux and Rocky Linux

Guest House can install **AlmaLinux** and **Rocky Linux**, version 10 or
later (added 2026-10-30), the way it installs Fedora. They have the same
account section. Orca is on at the login screen and after, with Caps
Lock as its key. They have everything listed under What Guest House sets
up in Ubuntu. Both are rebuilds of Red Hat Enterprise Linux and install
with Fedora's installer.

#### Getting the AlmaLinux or Rocky Linux ISO

**Download Linux…** in the Setup Wizard gets the newest one for you. By
hand: from almalinux.org or rockylinux.org, download version 10 for
ARM64 (aarch64), the **boot ISO**. It is named like
`AlmaLinux-10.2-aarch64-boot.iso` or `Rocky-10.2-aarch64-boot.iso`, and
is about 1.1 gigabytes. Only the boot ISO has been tried. Versions for
Intel and AMD PCs (`x86_64`) and version 9 won't work, and Guest House
says so.

#### The install downloads the rest

The boot ISO holds only the installer. The desktop comes from the
distribution's own servers (BaseOS and AppStream for version 10) with
that day's updates.

#### How AlmaLinux and Rocky Linux differ from Fedora

- The desktop is **Server with GUI**: GNOME on the server base, the
  desktop both offer on ARM. Orca is version 48.
- The disk uses LVM with XFS, as these distributions do, and not btrfs.
  These are ways of laying out a disk.
- Their guest agent is set to answer everything Guest House asks. The
  guest agent is a small program in the machine that Guest House talks
  to. As it comes, it refuses to run commands, which Send File and the
  disk check need. SELinux stays on, with the guest agent left free to
  do what Guest House asks.
- A machine installed before 2026-10-31 can't receive files. To fix it,
  choose the Repair for Guest House command in the Virtual Machine menu
  while the machine is signed in. The command names the machine. Type
  your password when it asks.
- Neither has xrdp, even in EPEL 10, their extra software source. So
  Remote Desktop uses GNOME's own Remote Desktop instead. A client gets
  the sign-in screen and signs in with the Remote Desktop account.
- Rocky Linux has no package for the Mac shared folder service,
  spice-webdavd. So Guest House installs AlmaLinux's, checked against
  AlmaLinux's signing key. A Rocky machine installed before 2026-10-31
  gets it from the Repair for Guest House command.

Tested so far with Guest House's unattended install test only (AlmaLinux
10.2 and Rocky Linux 10.2, from Download Linux's files). Each installed
in about 5 minutes and signed in to a GNOME desktop by itself. Orca was
running and the SPICE agent's channel was open. Orca's speech has not
yet been listened to in the app. Please report what you hear.

### openSUSE Tumbleweed

Guest House can install **openSUSE Tumbleweed** (added 2026-10-30). It
has the same account section. Orca is on at the login screen and after,
with Caps Lock as its key. It has everything listed under What Guest
House sets up in Ubuntu. openSUSE's own installer, YaST, does the work,
with Guest House's answers.

#### Getting the openSUSE ISO

**Download Linux…** in the Setup Wizard gets the current snapshot for
you. By hand: on get.opensuse.org, choose Tumbleweed, then aarch64, and
download the **Network Image**. It is named like
`openSUSE-Tumbleweed-NET-aarch64-Snapshot20261020-Media.iso`, and is
about 450 megabytes.

Three kinds of download won't work, and Guest House says so: live
images, the version for Intel and AMD PCs, and openSUSE Leap. Guest
House doesn't answer Leap's newer installer yet.

#### The install downloads Tumbleweed

The network image holds only the installer. GNOME and everything else
come from openSUSE's repository.

#### At the end of the install

YaST restarts the machine instead of switching it off. The installer
disc then switches it off itself, and Guest House starts it again from
its disk, as for the other distributions. The first start after that
takes a little longer while SELinux labels the files.

#### How openSUSE differs from Ubuntu

- The system administrator (root) has your password, as openSUSE's own
  installer sets it by default. So YaST and sudo ask for the password
  you know.
- The disk uses btrfs with snapshots, as openSUSE sets it up.
- openSUSE's welcome window and GNOME's welcome tour don't open.
- The guest agent is set to answer everything Guest House asks. As it
  comes, it refuses to run commands. SELinux stays on, and as on Fedora
  it limits what the guest agent can see.

Tested so far with Guest House's unattended install test only (snapshot
20261020, from Download Linux). It installed in 8 minutes and switched
itself off. Then it signed in to a GNOME desktop by itself, with Orca
running and the SPICE agent's channel open. Orca's speech has not yet
been listened to in the app. Please report what you hear.

---

## 17. macOS instead of Windows

Guest House can run macOS too, on Apple's own virtualization. Choose
**New macOS Virtual Machine…** in the Virtual Machines list. Guest House
downloads the newest macOS your Mac supports from Apple. The download is
about 26 gigabytes, and is kept for your next macOS machine. Or Guest
House uses a macOS installer file that you have, called an IPSW file. It
installs macOS in a few minutes, saying how far it has got.

### The keyboard

A macOS machine opens in its own window. Before the machine's screen,
the window has a bar that VoiceOver can read. The bar says where the
keyboard is. It has three buttons: **Enter macOS**, **Turn On VoiceOver
in macOS**, and **Shut Down**.

- **Command-Shift-E** gives macOS the keyboard. It is Enter macOS, in
  the Virtual Machine menu. You hear the rising notes and "Entering
  macOS".
- **Control-Command-Escape** gives it back to the Mac.
- Command-Tab and Command-F5 stay your Mac's.
- On macOS 14 Sonoma or later, the machine gets a Mac keyboard, which
  macOS knows. On macOS 13 it gets a generic USB keyboard. macOS may
  then open Keyboard Setup Assistant ("your keyboard can't be
  identified") over Setup Assistant. That window takes Return and
  Escape, and VoiceOver in the machine doesn't reach it.

#### Your Mac's VoiceOver and the machine's

With both on, they fight over your keys. When you enter macOS with your
Mac's VoiceOver on, Guest House asks you to press Command-F5 to turn it
off. Guest House can't do that for you, because macOS starts VoiceOver
again by itself if a program stops it.

When you return to the Mac, Guest House turns your Mac's VoiceOver back
on by itself. If Guest House ever quits unexpectedly while you're in
macOS, it turns VoiceOver back on the next time it opens.

### Turning on VoiceOver inside macOS

Command-F5 is your Mac's. So to start macOS's own VoiceOver, use **Turn
On VoiceOver in macOS** on the bar, or press **Command-Option-Shift-V**.
Guest House asks you to press Command-F5, and sends that one to macOS.

For those few seconds every key goes to macOS. So Control-Command-Escape
waits until Guest House says Command-F5 is your Mac's again, within 10
seconds.

A new machine's first start does this by itself, about three minutes in,
when Setup Assistant is up. macOS keeps VoiceOver on afterwards.

### Saving, restore points and the clipboard

- **Save and Quit, and Save and Close.** Quitting Guest House, or
  closing the machine's window, offers to save the machine as it is,
  open apps and all. Its next Start carries on from there in seconds,
  instead of a three-minute start. Saving needs macOS 14 Sonoma or later
  on your Mac. On macOS 13 a macOS machine can only be shut down.
- **Restore points.** In a macOS machine's Settings, with it shut down,
  choose **Save a Restore Point**. Each restore point then has **Restore**
  and **Delete** buttons beside it. Restore points are instant, and use
  space only for what changes afterwards. Every new machine has a
  **Fresh install** restore point.
- **Copy and paste.** With **Share the clipboard** on in its Settings,
  which it is by default, text copied on the Mac can be pasted in macOS,
  and the other way round. Do this once, in macOS: open Finder,
  Locations, My Shared Files, AVM Clipboard, and open **Install
  Clipboard Sharing**. It says when it's on. Text only, for now.
- **Shared folder.** A folder shared in Settings appears in macOS's Finder
  under Locations, My Shared Files.

---

## 18. The diagnostic log, your privacy, and reporting a problem

<!-- fork-only -->
### Anonymous usage counts

The first time you use Guest House after it gains this, it asks one
question: **Share anonymous usage counts with Full Circle AT?** Nothing is
shared unless you choose Share Anonymous Counts. You can change your answer
any time in Guest House's Settings (Command-Comma), under General, with
**Share anonymous usage counts with Full Circle AT**.

With it on, Guest House sends one small message a day, and only this:

- Its version, your macOS version and your language.
- How many Windows, Linux and macOS machines you have.
- Whether it is this copy's first message ever, this week and this
  month.

A second switch, **Include features used, install results and unexpected
quits**, adds a little more. If you had already said yes to the first,
Guest House asks about this one separately. It adds:

- Which features were used since the last message, by fixed names only,
  such as a shared folder, Save or Install Apps.
- Whether installs of Windows or Linux started, finished or failed.
- Which screen readers your machines were set up with.
- Whether Guest House closed unexpectedly.
- Roughly how long you have used it.

It never sends your name, an install number, your machines' names,
anything you type, or any files. The website keeps daily totals only,
not your internet address. Settings shows what today's message would
hold, and every message sent is written to the diagnostic log in full.

<!-- /fork-only -->
### What Guest House records, and what it never records

Guest House keeps a diagnostic log of what Guest House itself did:
machines starting and shutting down, install stages completing, the
keyboard changing sides, failures and their reasons.

**It never records what you type.** There is no code path in Guest House
that captures your keystrokes into any file. Not filtered, not scrubbed.
The code just isn't there. Your Mac user name is replaced with a tilde
wherever a file path would have contained it. You can check both claims
by reading the log yourself. It is plain text, and you are encouraged
to.

A diagnostic keyboard mode exists for development, but only in developer
builds of Guest House. In the build you are testing it does not exist at all, and
no setting or command can turn it on.

During installation, Guest House also samples the machine's screen
image, but only to detect a frozen installer. Each sample replaces the
previous one in the machine's folder, and the last one is deleted when
the watching ends. No sample goes into the diagnostic log.

One small note, for when your Mac user name is an ordinary English
word. The log may occasionally show a tilde in place of that word inside
unrelated text. That is over-caution, not an error.

### Saving the log

In Guest House, choose File, then Save Diagnostic Log. A standard save
dialog asks where to put it. The result is a plain folder, never an
archive, named "Guest House Diagnostic Log" with the date. Inside are
Guest House's own recent activity logs and a short firmware startup log
for each virtual machine. Every file is plain text. Read anything you
like with VoiceOver before you send it. The folder exists so you can
inspect exactly what you are sharing.

If there is nothing to save yet, Guest House says so: "There is no diagnostic log
to save yet." That is information, not an error.

### Getting help

Help is in Guest House's Help menu:

- **Take the Guest House Tour** walks you through Guest House one step
  at a time. It takes about ten minutes.
- **What's New in Guest House** says what changed in recent versions.
- **Control-Alt Keys with VoiceOver On** says how to press Control-Alt
  keys in a machine while VoiceOver is on.
- **Report a Problem…** makes a report for you, as described next.
- **Guest House README on GitHub** opens the README, which describes
  each feature.

### Reporting a problem

To report a problem, choose Help, then Report a Problem. Do it right
after the problem if you can.

It asks which machine the problem is about. Then it asks three short
questions: what you were doing, what you expected, and what happened
instead. Answer what you can. Each can be left empty.

Guest House then copies a report to the clipboard. The report has:

- Your answers.
- The machine's system and, if it's running, its exact version, such as
  Ubuntu 26.04.1 or Windows 11 24H2.
- Whether VoiceOver is on.
- Your Guest House, macOS and Mac versions.
- The end of the diagnostic log, which never has your user name or
  anything you typed.

It opens a new GitHub issue. You need to be signed in to GitHub. Paste
the report with Command-V, add a title, and submit. Nothing is sent
until you do.

Or choose **Email the Whole Log…** in the same window. It puts the same
report in a new email, with every log file attached.

You can also write an issue yourself, at
[Guest House issues on GitHub](https://github.com/amenathomas1997/guest-house/issues).
The most useful report is a plain story of what you heard and when. The
issue form will prompt you for:

- What you were doing, in order.
- **What Guest House said, as close to word for word as you can manage.** Just as
  important, **tell me where you expected speech and got silence.** In
  this project, silence is always a bug.
- Whether VoiceOver was on or off at the time.
- Roughly what time it happened, so it can be matched against the log.
- Your Mac model and macOS version.
- The diagnostic log folder, compressed and attached.

Thank you for testing! Every problem you catch now is one that future
users will never have to deal with.

---

## 19. Words used in this guide

- **Answer file**: a file of answers that an installer reads, so it
  doesn't have to ask you.
- **ARM, ARM64**: the kind of processor in an Apple Silicon Mac. Also
  written Arm64, arm64 and aarch64. The other kind, for Intel and AMD
  PCs, is written x64, amd64 or x86_64. Guest House can't use that kind.
- **BitLocker**: Windows' disk encryption. Its recovery key is a long
  number that unlocks the disk.
- **Checksum**: a long number worked out from a file. If it matches the
  one the maker publishes, the file arrived unchanged.
- **Diagnostic log**: Guest House's record of what it did. Section 18
  says what is in it.
- **Distribution**: one maker's version of Linux, such as Ubuntu or
  Fedora.
- **Enter**: to put your keyboard into a running machine.
  Control-Command-Escape brings it back to the Mac.
- **Firmware**: the small program that starts a computer before its
  system loads.
- **GNOME**: a Linux desktop. Orca works with it.
- **Guest agent, agent**: a small program that Guest House installs in a
  machine. Through it Guest House sets the clock, shuts the machine down
  and sends files.
- **Helper, USB helper**: the part of Guest House that sends USB
  devices, Bluetooth devices and a keyboard for Windows to a machine.
- **HID**: human interface device. The standard way keyboards, braille
  displays and game controllers talk to a computer.
- **Insider builds**: Microsoft's test versions of Windows.
- **Install media, install disc**: the installer that Guest House builds
  from your ISO file and your answers.
- **IPSW file**: Apple's installer file for macOS.
- **ISO file, installer image**: one file that holds a whole
  installation disc. Its name ends in .iso.
- **JAWS, Narrator, NVDA**: screen readers for Windows. Narrator is part
  of Windows.
- **Netinstall, network image**: a small installer that downloads the
  rest of the system while it installs.
- **Orca**: the screen reader for the GNOME desktop on Linux.
- **QEMU**: the open-source program inside Guest House that runs Windows
  and Linux machines. Its program is named qemu-system-aarch64.
- **Remote Desktop**: a way to use a machine from another app or device
  over the network. Microsoft's app for it is called Windows App. xrdp
  is a Remote Desktop program for Linux.
- **Restore point**: a saved copy of a machine as it was at one moment,
  which you can put back later.
- **Saved**: a machine that was saved is kept as it is, open apps and
  all, and its next Start carries on from there. A machine that was shut
  down starts from the beginning.
- **Secure Boot**: a check, made as a computer starts, that its system
  hasn't been tampered with.
- **SELinux**: a Linux security system that limits what each program may
  do.
- **Setup Wizard**: the Guest House window where you make a new machine.
- **SPICE agent**: a small program in the machine that makes the mouse
  and the clipboard work. spice-webdavd is the service that shares a Mac
  folder with the machine.
- **TPM**: Trusted Platform Module, a computer's security chip. Windows
  keeps PINs and encryption keys in it. A machine's TPM is made of
  software.
- **USB passthrough**: sending a USB device that is plugged into the Mac
  to a machine, as if it were plugged into that machine.
- **UTM**: another free app for running virtual machines on a Mac.
- **Virtual machine, machine**: a computer made of software, running in
  a window on your Mac.
- **Virtual Machines list**: Guest House's main window. Older release
  notes call it the dashboard.
- **virtio, vioserial**: drivers that let a system run well in a virtual
  machine. vioserial is the one the mouse channel needs.
- **VO**: the VoiceOver keys, Control and Option held together. VO-Space
  means Control-Option-Space.
- **VoiceOver**: the screen reader that is part of macOS.
- **Watchdog**: the part of Guest House that watches an install and
  warns you if it seems stuck.
- **YaST**: openSUSE's installer and settings program.
