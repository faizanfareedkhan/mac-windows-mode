# Troubleshooting

Always start with:

```bash
./doctor.sh
```

Every ✘ line comes with the fix. The cases below explain the common ones.

---

## No key is remapped at all

Karabiner-Elements needs its virtual keyboard driver and three permissions.

1. System Settings → General → Login Items & Extensions:
   - App Background Activity: turn on **Karabiner-Elements Non-Privileged Agents** and
     **Karabiner-Elements Privileged Daemons**.
   - Extensions → Driver Extensions (ⓘ): turn on **.Karabiner-VirtualHIDDevice-Manager**.
2. Privacy & Security → Input Monitoring: **Karabiner-Core-Service** and **karabiner_grabber**.
3. Privacy & Security → Accessibility: **Karabiner-Core-Service**.

Then run `./doctor.sh` again. The line *"Karabiner is reading: …"* should list your keyboard.

## Driver is "activated enabled" but not loaded (stale driver)

`./doctor.sh` says *"The driver is approved but not loaded"* and keeps saying so after a restart.

**Cause:** an older Karabiner-Elements install left its driver behind with the same version number.
macOS keeps the old copy instead of the new one, and the old copy fails the signature check, so
it never starts. `log show` reports *"Authenticating extension failed: Bad code signature"*.

**Fix:**

```bash
./doctor.sh --fix-driver
```

This removes the old driver (macOS may ask for your password) and requests the new one. Then:
System Settings → General → Login Items & Extensions → Driver Extensions (ⓘ) → turn on
**.Karabiner-VirtualHIDDevice-Manager** → Done. Run `./doctor.sh`. If the driver is still not
loaded, restart the Mac once more.

To see the details yourself:

```bash
systemextensionsctl list | grep -i karabiner
/usr/bin/log show --last 15m --predicate 'process == "kernelmanagerd"' | grep -i pqrs
```

(In zsh, `log` is a built-in command, so use `/usr/bin/log`.)

## Win and Alt are swapped

Symptoms: Alt opens Search, Win+Tab switches windows, Win+←/→ does nothing.

Your keyboard is in the other keyboard mode. Run:

```bash
./install.sh --reconfigure
```

and pick the other answer. Keyboards with a Win/Mac switch (often Fn + a key) change mode when
you flip it, so pick the mode that matches the switch position you normally use.

## Win+←/→ does not snap windows

Rectangle does the snapping. Check that it is running and allowed:

```bash
pgrep -x Rectangle || open -a Rectangle
```

and System Settings → Privacy & Security → Accessibility → **Rectangle** on.
The installer adds a login item (`~/Library/LaunchAgents/com.mac-windows-mode.rectangle.plist`)
so Rectangle starts after every restart. Some apps have a maximum window width (System Settings,
for example); they move to the correct side but don't fill the whole half.

## Alt+Tab does nothing, or shows no previews

- Privacy & Security → Accessibility → **AltTab** on.
- For window thumbnails: Privacy & Security → Screen & System Audio Recording → **AltTab** on.
- `pgrep -x AltTab || open -a AltTab`

## Win+Tab / Win+D / Win+Ctrl+arrows do nothing

These send hidden Ctrl+Option+Shift+Cmd combos that macOS must know about. Check:

```bash
python3 scripts/apply_system_shortcuts.py --check
```

If it lists anything, run `./install.sh --yes`. If shortcuts still don't react, log out and back in
(macOS sometimes reloads system shortcuts only at login).

## Ctrl+Click does nothing with my mouse

Karabiner only changes clicks from mice it is told to watch. Plug the mouse in and run
`./install.sh --yes`; it detects new mice. Or: Karabiner-Elements → Settings → Devices → turn on
"Modify events" for the mouse.

## Home / End jump to the top / bottom

Apps read `~/Library/KeyBindings/DefaultKeyBinding.dict` when they start. Quit and reopen the app.
Apps with their own text engine (VS Code, terminals, some Electron apps) ignore this file.

## A game, virtual machine or remote desktop gets the wrong keys

Add its bundle id to `VMS` in `scripts/make_karabiner.py`, then `./install.sh --yes`. Find the id with:

```bash
osascript -e 'id of app "App Name"'
```

Or switch the Karabiner menu bar icon to another profile while you use that app.

## I had my own modifier-key remaps

Remaps in System Settings → Keyboard → Keyboard Shortcuts → Modifier Keys don't apply while
Karabiner runs, but they return whenever Karabiner is off, which can be confusing. Remove them
with `./install.sh --reset-modifier-keys` (backed up; `./uninstall.sh` brings them back).

## Undo everything

```bash
./uninstall.sh            # settings back to how they were before the first install
./uninstall.sh --remove-apps
```
