# Guest House Roadmap

This is the working roadmap for Guest House. It is a living document.
Its order and content will change as tester feedback comes in.

Section "Words used in this roadmap", at the end, explains the technical
words.

## How this list is ordered

Quickest first. Items that can be built and shipped soonest come before
larger ones. Frequent releases keep the project moving, and get
improvements to testers sooner. Effort estimates are provisional until
an item gets a proper scoping pass, so items may move as we learn more.
Items keep their original numbers, so earlier discussions still point at
the right one.

## Requests and problems

Have a request, or want to influence priorities? Open an issue at
[Guest House issues on GitHub](https://github.com/amenathomas1997/guest-house/issues).

To report a problem with the app, choose Help, then Report a Problem, in
Guest House.

## Done

These items have shipped. The README and the tester guide describe them.
The version in brackets is the one each shipped in.

### 1. Display scaling and mouse input in a machine (0.1.1)

Reported by a tester: the machine's display was very small, and the
mouse did not work in the machine (issues 3 and 4). The display now
fills the window. The Windows pointer follows the Mac's exactly, through
the SPICE agent and the vioserial driver that Windows setup installs.
Machines made before 0.1.1 get them with the steps at the end of section
14 of the tester guide.

### 2. Deleting a virtual machine deletes its files (0.1.2)

Reported by a tester (issue 5). Delete asks first, with Cancel as the
default button. It moves the machine's folder, disk and all, to the
Trash. Reclaim Disk Space, in the Virtual Machine menu, finds machine
folders that are no longer in the list and offers to move them to the
Trash too.

### 3. Virtual machines on external drives (0.2.0)

Requested by a tester. Choose a Folder or Drive, in the Setup Wizard,
keeps a machine on an external drive. The Virtual Machines list says
which drive each machine is on. Start and Delete refuse, out loud, while
that drive isn't connected. Export and Import move a machine between
Macs.

### 4. Automatic updates for Guest House (0.1.2)

Updates use Sparkle, with this fork's own update feed and signing key.
The README's section "Publishing an update" has the details. Every stage
is a normal dialog that reads with VoiceOver.

### 6. USB passthrough (0.1.3)

USB passthrough means sending a USB device that is plugged into the Mac
to a machine. It is the feature blind musicians were waiting for.

- Devices go to Windows automatically or after asking, as the machine's
  USB Devices setting says.
- Braille displays always ask.
- Bluetooth devices such as braille displays and game controllers go
  through Guest House's helper, with no USB port.
- A second keyboard can belong to Windows alone.

USB storage is the exception. macOS 27 blocks it, and the maintainer is
working with Apple on it. See the README's section "USB devices".

### 8. Secure Boot, the rescoped Insider item (0.2.0)

The scoping pass found that Insider enrollment worked, but preview
builds refused to install without Secure Boot. New machines now have
UTM's Secure Boot build of the firmware, with Microsoft's keys. An older
machine turns Secure Boot on in Settings. Its firmware settings are kept
in case Secure Boot is turned off again. Whether to enroll a machine in
preview builds remains each tester's own choice.

### 9. Windows download in the Setup Wizard (0.4.16)

Download Windows 11 for ARM, in the Setup Wizard, gets Windows straight
from Microsoft's servers, with no web page to use. Guest House says how
far along it is every 10 percent. It checks that the download arrived
undamaged, against Microsoft's checksum, makes it into an installer, and
chooses it.

Use Microsoft's Page Instead is still there. Guest House then opens
Microsoft's page and watches the download. It says how it is going every
gigabyte, checks the file, and picks it as the installer. Section 6 of
the tester guide describes both ways.

## Open

### 5. Audio latency

Latency is the delay between a key press and the sound that answers it.
Testers report that audio latency in a machine is acceptable but could
be better. Parallels sets the benchmark here, and Guest House should
meet or beat it.

Latency matters more in Guest House than in a typical virtual machine
product, because a screen reader's responsiveness is the interface.
Every extra millisecond between a keystroke and JAWS, NVDA or Narrator
speaking is felt on every single interaction.

The measurement half exists. `Tools/measure-speech-latency.sh` times a
key press to the first sound, the same way for any virtual machine app.
Each machine's Sound setting trades about 40 milliseconds against
crackle. See the README's section "Sound".

What remains is the measured comparison with Parallels on the same Mac,
and whatever it points at: buffer tuning, or deeper pipeline work.

### 7. 3D graphics in a machine

Reported by a tester (issue 7): games and other 3D applications in
Windows fall back to its software renderer, which crashes some titles
and makes others stutter.

Linux machines got OpenGL acceleration in 0.3.0, through virtio-gpu-gl
with ANGLE and virglrenderer from UTM's build.

Windows machines have had 3D graphics as an experimental setting since
0.4.21. It lets apps that use Direct3D 11 draw with the Mac's graphics
chip, through the same driver as UTM. It is off unless turned on, and a
machine with it on may freeze or stop. See the README's section "3D
graphics in Windows".

This item stays open until 3D graphics in Windows is stable. No version
or date is promised.

### 10. More operating systems

Requested by a tester. Each system brings its own accessibility story:
which screen reader runs during the install, and how. Each is held to
the same standard as Windows. A blind user must be able to complete the
entire install without sighted assistance.

Done so far:

- Ubuntu Desktop for ARM, 26.04 and later.
- Debian with GNOME.
- Fedora Workstation, 44 and later.
- Kali Linux, AlmaLinux, Rocky Linux and openSUSE Tumbleweed, since
  0.4.19.
- macOS, on Apple's Virtualization framework.

Each Linux system installs with no questions, and Orca speaks from the
first start. Section 16 of the tester guide covers Linux, and section 17
covers macOS.

Still open: other versions and editions of Windows, and Linux desktops
other than GNOME.

## Words used in this roadmap

- **ANGLE, virglrenderer, virtio-gpu-gl**: open-source parts that let a
  machine draw 3D graphics with the Mac's graphics chip.
- **Checksum**: a long number worked out from a file. If it matches the
  one the maker publishes, the file arrived unchanged.
- **Direct3D, OpenGL**: two ways that programs draw 3D graphics.
  Direct3D is Windows' own.
- **Firmware**: the small program that starts a computer before its
  system loads.
- **Fork**: a copy of a software project that goes its own way.
- **GNOME**: a Linux desktop. The Orca screen reader works with it.
- **Helper**: the part of Guest House that sends USB devices, Bluetooth
  devices and a keyboard for Windows to a machine.
- **Insider builds, preview builds**: Microsoft's test versions of
  Windows.
- **JAWS, Narrator, NVDA**: screen readers for Windows.
- **Orca**: the screen reader for the GNOME desktop on Linux.
- **Parallels**: another app that runs virtual machines on a Mac.
- **Secure Boot**: a check, made as a computer starts, that its system
  hasn't been tampered with.
- **Setup Wizard**: the Guest House window where you make a new machine.
- **Sparkle**: the open-source software that updates Guest House.
- **SPICE agent**: a small program in the machine that makes the mouse
  and the clipboard work.
- **USB passthrough**: sending a USB device that is plugged into the Mac
  to a machine, as if it were plugged into that machine.
- **UTM**: another free app for running virtual machines on a Mac.
- **vioserial**: a driver the SPICE agent needs in Windows.
- **Virtual machine, machine**: a computer made of software, running in
  a window on your Mac.
- **Virtual Machines list**: Guest House's main window. Older release
  notes call it the dashboard.
