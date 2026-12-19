# mac-windows-mode

**Use your Mac with Windows keyboard shortcuts.** Ctrl+C / Ctrl+V, Alt+Tab, Alt+F4, Win+Tab,
Win+D, Win+←/→ window snapping, Win+Ctrl+←/→ for virtual desktops, File Explorer–style Finder,
and Windows keybindings in VS Code. One command sets it all up, and one command undoes it.

Built for people who move between Windows and macOS, or who use a PC keyboard on a Mac.

---

## Contents

- [What you get](#what-you-get)
- [Requirements](#requirements)
- [Install on a new Mac (one command)](#install-on-a-new-mac-one-command)
- [Install from a clone](#install-from-a-clone)
- [After installing: allow permissions](#after-installing-allow-permissions)
- [Check that everything works](#check-that-everything-works)
- [Keyboard modes: Windows or Mac](#keyboard-modes-windows-or-mac)
- [Most-used shortcuts](#most-used-shortcuts)
- [Update, re-run, change settings](#update-re-run-change-settings)
- [Uninstall](#uninstall)
- [What exactly the installer changes](#what-exactly-the-installer-changes)
- [Repository layout](#repository-layout)
- [Customizing](#customizing)
- [Troubleshooting](#troubleshooting)
- [Roman Urdu quick guide](#roman-urdu-quick-guide)
- [Credits and license](#credits-and-license)

---

## What you get

| Area | Windows behaviour on your Mac |
|---|---|
| Everyday keys | Ctrl+C/X/V/Z/Y/A/S/F/P/N/O/T/W/R/L, Ctrl+1–9, Ctrl+=/− zoom, Ctrl+Click |
| Text editing | Ctrl+←/→ word jump, Ctrl+Backspace/Delete, Home/End, Ctrl+Home/End |
| Windows | **Alt+Tab** window switcher, **Alt+F4**, **Win+←/→/↑/↓** snap and maximize |
| Desktops | **Win+Tab** Task View, **Win+Ctrl+←/→** switch desktops, Win+D show desktop |
| System | Win key = Start search, Win+E Explorer, Win+L lock, Win+I Settings, Win+Shift+S snip, PrtSc, Ctrl+Shift+Esc Task Manager, Ctrl+Alt+Del, Win+Space language |
| Finder | Enter opens, F2 renames, Delete to Trash, Ctrl+X → Ctrl+V moves files, Alt+↑ parent folder |
| Browsers | F5 / Ctrl+F5, F11, F12 / Ctrl+Shift+I DevTools, Alt+←/→, Alt+D, Ctrl+H, Ctrl+J |
| Terminals | Ctrl+Shift+C/V copy/paste, Ctrl+C still stops a process (like Windows Terminal) |
| VS Code | The full Windows default keymap (Ctrl+Shift+P, Ctrl+`, Ctrl+D, Ctrl+/, Alt+↑/↓, …) |

Full list: [docs/SHORTCUTS.md](docs/SHORTCUTS.md)

## Requirements

| | |
|---|---|
| macOS | 13 Ventura or newer (tested on macOS 26 Tahoe), Apple Silicon or Intel |
| Account | An administrator account (you type your password while installing) |
| Internet | To download the apps |
| Keyboard | Any. PC keyboards (Ctrl \| Win \| Alt) and Mac keyboards both work, see [Keyboard modes](#keyboard-modes-windows-or-mac) |

The installer gets everything else for you:

| Software | Why | Installed with |
|---|---|---|
| Apple Command Line Tools | `git` and `python3` for the scripts | macOS prompt (`xcode-select --install`) |
| [Homebrew](https://brew.sh) | Installs the three apps below | Official install script (asks first) |
| [Karabiner-Elements](https://karabiner-elements.pqrs.org) | Remaps the keys | `brew install --cask karabiner-elements` |
| [AltTab](https://alt-tab-macos.netlify.app) | Windows-style Alt+Tab with previews | `brew install --cask alt-tab` |
| [Rectangle](https://rectangleapp.com) | Win+arrow window snapping | `brew install --cask rectangle` |
| [Windows Default Keybindings](https://marketplace.visualstudio.com/items?itemName=smcpeak.default-keys-windows) | Windows keymap in VS Code (only if VS Code is installed) | `code --install-extension` |

All of them are free.

## Install on a new Mac (one command)

Open **Terminal** and paste:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/faizanfareedkhan/mac-windows-mode/main/bootstrap.sh)"
```

This installs the Command Line Tools if they are missing, clones this repo to `~/mac-windows-mode`
and runs `install.sh`. If a window asks you to install the Command Line Tools, finish that and
paste the command again.

> Using your own fork? Replace `faizanfareedkhan` with your GitHub username here and in `bootstrap.sh`.

## Install from a clone

```bash
git clone https://github.com/faizanfareedkhan/mac-windows-mode.git
cd mac-windows-mode
./install.sh
```

The installer asks at most three things: whether to install Homebrew, how your keyboard sends
Win/Alt, and whether to remove old modifier-key remaps. Everything it changes is backed up first.

Options:

```text
./install.sh --keyboard mac      # or windows: skip the keyboard question
./install.sh --yes               # no questions, use defaults and saved answers
./install.sh --reconfigure       # ask the keyboard question again
./install.sh --skip-apps         # don't install apps (they are already there)
./install.sh --no-vscode         # leave VS Code alone
./install.sh --reset-modifier-keys   # remove remaps from System Settings > Keyboard > Modifier Keys
```

## After installing: allow permissions

macOS lets only you approve these. The Karabiner-Elements window has buttons for steps 1–3.

| # | Where | Turn on |
|---|---|---|
| 1 | System Settings → General → **Login Items & Extensions** → App Background Activity | Karabiner-Elements Non-Privileged Agents, Karabiner-Elements Privileged Daemons |
| 2 | Same page → Extensions → **Driver Extensions** (ⓘ) | .Karabiner-VirtualHIDDevice-Manager (asks for your password) |
| 3 | Privacy & Security → **Input Monitoring** | Karabiner-Core-Service, karabiner_grabber |
| 4 | Privacy & Security → **Accessibility** | Karabiner-Core-Service, AltTab, Rectangle |
| 5 | Privacy & Security → Screen & System Audio Recording (optional) | AltTab, for window previews |

Restart apps that were already open (Home/End and VS Code pick up the change on restart).

## Check that everything works

```bash
./doctor.sh
```

It checks each piece (apps, Karabiner driver, which keyboards Karabiner is reading, AltTab,
Rectangle, system shortcuts, F-keys, Home/End, VS Code) and prints the fix for anything missing:

```text
==> Karabiner-Elements
  ✔ Virtual keyboard driver is loaded
  ✔ Profile "Windows Mode" is selected
  ✔ Karabiner is reading: USB Keyboard, USB Mouse
==> Window switching and snapping
  ✔ AltTab is running (Alt+Tab)
  ✔ Rectangle is running (Win+arrows)
...
All good. Try Ctrl+C / Ctrl+V, Alt+Tab, Win+Tab, Win+Left.
```

## Keyboard modes: Windows or Mac

PC keyboards send the bottom-row keys in one of two ways, and the installer asks which one yours uses:

| Mode | Key labelled **Win** sends | Key labelled **Alt** sends | Typical keyboards |
|---|---|---|---|
| **windows** | Command | Option | Most PC keyboards |
| **mac** | Option | Command | Gaming keyboards with a Win/Mac switch, keys printed with ⌥ / ⌘ |

**Quick test before installing:** press Win+Space. If Spotlight opens, choose *windows*. If
Spotlight opens with Alt+Space instead, choose *mac*.

**After installing:** if Alt opens Search and Win+Tab switches windows, the mode is the wrong way round:

```bash
./install.sh --reconfigure
```

On a Mac's built-in keyboard, Control = Ctrl, Option = Alt and Command = Win.

## Most-used shortcuts

| Keys | Does |
|---|---|
| Ctrl+C / Ctrl+V / Ctrl+Z | Copy / Paste / Undo (everywhere except terminals) |
| Alt+Tab | Switch windows (tap = last window, hold Alt = previews) |
| Win+Tab | Task View: all desktops and windows |
| Win+Ctrl+← / → | Previous / next desktop |
| Win+← / → / ↑ / ↓ | Snap left / right, maximize, restore |
| Win | Search (Spotlight) |
| Win+D / Win+E / Win+L | Show desktop / File Explorer (Finder) / Lock |
| Alt+F4 | Close the app |
| Ctrl+Shift+Esc | Task Manager (Activity Monitor) |

Everything else: [docs/SHORTCUTS.md](docs/SHORTCUTS.md)

## Update, re-run, change settings

`install.sh` is safe to run any number of times. Run it again after you:

- pull a newer version of this repo (`git pull && ./install.sh --yes`),
- plug in a new mouse (it is added for Ctrl+Click) or keyboard,
- install VS Code,
- want to change the keyboard mode (`--reconfigure`).

Your first backup is never overwritten, and each run also saves a dated snapshot in
`~/.mac-windows-mode/backups/`.

## Uninstall

```bash
./uninstall.sh                 # restore the settings from before the first install
./uninstall.sh --remove-apps   # ...and uninstall Karabiner-Elements, AltTab, Rectangle
./uninstall.sh --purge         # ...and delete ~/.mac-windows-mode (backups included)
```

## What exactly the installer changes

| What | Where | Restored by uninstall |
|---|---|---|
| Karabiner profile "Windows Mode" (other profiles are kept) | `~/.config/karabiner/karabiner.json` | yes |
| System shortcuts: Mission Control, desktops, Show Desktop, Spotlight, input source; Ctrl+arrow/Ctrl+Space/Ctrl+F1–F8 defaults turned off | `com.apple.symbolichotkeys` | yes |
| F1–F12 as standard function keys | `NSGlobalDomain com.apple.keyboard.fnState` | yes |
| Home/End move within the line | `~/Library/KeyBindings/DefaultKeyBinding.dict` | yes |
| Finder: path bar, status bar, folders first, search current folder, new window = Home | `com.apple.finder` | yes |
| AltTab shortcut Alt+Tab | `com.lwouis.alt-tab-macos` | yes |
| Rectangle default shortcuts + start at login | `com.knollsoft.Rectangle`, `~/Library/LaunchAgents/com.mac-windows-mode.rectangle.plist` | yes |
| VS Code extension `smcpeak.default-keys-windows` | VS Code | yes (if it was not there before) |
| Modifier-key remaps removed (only if you agree) | `-currentHost NSGlobalDomain` | yes |

**Why "hidden" shortcuts?** macOS uses Ctrl+←/→ to switch desktops and Ctrl+Space to switch
language, which would steal Windows text-editing keys from your apps. The installer moves those
macOS actions to Ctrl+Option+Shift+Cmd combos that only Karabiner sends (when you press
Win+Ctrl+←/→, Win+Space, Win+Tab, Win+D), so Ctrl+arrows and Ctrl+Space reach your apps.

## Repository layout

```text
mac-windows-mode/
├── bootstrap.sh                  # one-line installer for a new Mac (clone + install)
├── install.sh                    # installs apps, backs up, applies everything
├── doctor.sh                     # checks everything; --fix-driver repairs a stuck Karabiner driver
├── uninstall.sh                  # restores the backup
├── config/
│   └── DefaultKeyBinding.dict    # Home/End bindings for macOS text fields
├── scripts/
│   ├── lib.sh                    # shared shell helpers and paths
│   ├── make_karabiner.py         # generates the Karabiner "Windows Mode" profile
│   ├── apply_system_shortcuts.py # sets / checks the macOS system shortcuts
│   ├── detect_devices.py         # finds external keyboards and mice
│   └── backup.py                 # saves / restores every setting the installer touches
└── docs/
    ├── SHORTCUTS.md
    └── TROUBLESHOOTING.md
```

State on your Mac lives in `~/.mac-windows-mode/` (your answers in `config.json`, backups in `backups/`).

## Customizing

- **Shortcuts:** edit `scripts/make_karabiner.py` (each rule is one line), then `./install.sh --yes`.
  App lists at the top decide where rules apply: `TERMINALS` and `CODE_EDITORS` keep their own
  Ctrl keys, `VMS` (Parallels, VMware, UTM, Remote Desktop, …) get no remapping at all.
- **Turn a group off for a while:** Karabiner-Elements → Settings → Complex Modifications.
- **System shortcuts:** `scripts/apply_system_shortcuts.py`.

## Troubleshooting

Start with `./doctor.sh`. Common cases (details in [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)):

| Symptom | Fix |
|---|---|
| Nothing is remapped; doctor says the driver is approved but not loaded | Restart the Mac; if still not loaded: `./doctor.sh --fix-driver`, approve the driver, check again |
| Alt opens Search, Win+Tab switches windows | `./install.sh --reconfigure` and pick the other keyboard mode |
| Win+←/→ does nothing | Rectangle is not running or lacks Accessibility: `open -a Rectangle` |
| Alt+Tab does nothing | Allow AltTab in Privacy & Security → Accessibility |
| Ctrl+Click doesn't work with a new mouse | Plug it in and run `./install.sh --yes` |
| Home/End jump to the top/bottom | Restart that app (it reads the bindings at launch) |
| A game or virtual machine gets wrong keys | Add its bundle id to `VMS` in `scripts/make_karabiner.py` and re-run |

## Roman Urdu quick guide

**Naye Mac par:** Terminal kholein aur [Install on a new Mac](#install-on-a-new-mac-one-command)
wali command paste karein. Installer Homebrew, Karabiner, AltTab aur Rectangle khud install
karega, aapki purani settings ka backup lega aur sab settings laga dega. Karabiner install
ke waqt Mac ka password maangega.

**Keyboard ka sawal:** Win+Space dabane se Spotlight khule to **1** chunein. Alt+Space se khule
to **2** chunein. Baad mein Win aur Alt ulte chalein to `./install.sh --reconfigure` chalayein.

**Install ke baad:** System Settings mein upar wali table ki permissions on karein, phir
`./doctor.sh` chalayein. Har line par ✔ aana chahiye. ✘ aaye to uske neeche fix likha hota hai.

**Wapas pehle jaisa:** `./uninstall.sh`

## Credits and license

Uses [Karabiner-Elements](https://github.com/pqrs-org/Karabiner-Elements),
[AltTab](https://github.com/lwouis/alt-tab-macos), [Rectangle](https://github.com/rxhanson/Rectangle) and
[Windows Default Keybindings](https://marketplace.visualstudio.com/items?itemName=smcpeak.default-keys-windows), each under its own license.
This repo is MIT licensed, see [LICENSE](LICENSE).
