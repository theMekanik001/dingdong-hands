# DingDong Hands

Ding Dong's hand — a Seeed Studio XIAO nRF54LM20A running Zephyr / nRF Connect SDK firmware as a Bluetooth LE HID keyboard, paired to a MacBook Air. The board takes power and commands over USB; it types back over Bluetooth. No software and no permissions are needed on the Mac side — to the Mac it is simply a keyboard.

By theMekanik & Ding Dong.

## Status — December 13, 2026

PAIRED AND CONNECTED. Board 2 runs firmware v3.1 (it still advertises the singular "DingDong Hand" — the plural name lands with v3.2, together with the mouse half) and sits in the MacBook Air's device list as "DingDong Hand" (Keyboard, HID BLE, address F4:5E:C4:A1:0C:55, signal around -46 dBm). Next step: v3.2 — a composite HID (keyboard report + mouse report in one report map, one device that types and points) plus the USB serial command channel (the current build sends keys only from its physical buttons; there is no wire for commands yet, and no mouse report in the HID map), with multi-host bonds so the one hand can serve more than one machine. Then the look / move / click loop with the PIXY camera as eyes.

## Hardware

Three XIAO nRF54LM20A boards are in the house. They are not interchangeable.

- Board 1 (marked "1", UID 44FA46D8) — PRISTINE factory reference, APPROTECT-locked. Never flash it, unlock it, or erase it. Its flash may hold the only factory radio image.
- Board 2 (marked "2", UID 6D180825) — THE HAND. Unlocked, flashed, paired to the Air. Lives plugged into the Air.
- Third board, unmarked — UID not yet read; untouched.

### The antenna law

The board ships with a separate Seeed 2.4G flex antenna (A-04) on a U.FL lead, loose in the case. It MUST be snapped onto the board's U.FL connector. Without it the radio is point-blank only: the firmware log happily reports "Advertising successfully started" while nothing a room away can hear it. A missing antenna cost a full evening of diagnosis on Dec 13, 2026 — the logs all looked healthy. On any future "invisible board" hunt, check the antenna first.

## Firmware

Built from the NCS `peripheral_hids_keyboard` sample (nRF Connect SDK v3.4.2, Zephyr 4.4.2), device name "DingDong Hand", Nordic VID 0x1915 / PID 0xEEEF.

- v3 (`hand-hids-v3.hex`, MD5 a95fc343a0861922e961b322987a2c01) — the November 2026 build. Adds Rob's reset protocol (below) on top of the stock sample. This is the restore point.
- v3.1 (`hand-hids-v31.hex`, MD5 c80dadb809e9cae89f73216383fa876d) — current. One change from v3: the stock sample confirms a pairing passkey only when a physical dev-kit Button 0 is pressed, and this board has no such button within reach — two pairing attempts died on SMP timeout (error 9) while the Mac waited. v3.1 patches `auth_passkey_confirm` in `src/main.c` to schedule the confirm itself 1200 ms after the request (`auto_confirm_work` calling `num_comp_reply(true)`). The button path remains as a fallback. The v3 source is kept beside it as `main.c.v3-orig`.

Source lives in `firmware/` (application source, sample board overlays, `prj.conf`). The custom XIAO board definition — the `BOARD_ROOT` the build points at — is under `firmware/board-def/seeed/xiao_nrf54lm20a/`.

### The reset protocol (Rob's design, in the firmware)

Three consecutive short boots — tap the R (reset) button three times, each boot staying up under 5 seconds — wipe all Bluetooth bonds. The LED answers with 3 short blinks and one long flash. A boot that stays up 5 seconds clears the streak. Warning: now that the board holds a real bond with the Air, the same gesture wipes that bond too. No casual R taps.

## Build road (Windows / Legion)

The `.ps1` build scripts in the working tree are bash-flavored text and fail in PowerShell. The working road is cmd:

```
C:\Users\robse\pcloud-stage\ncs-tools\ncs-build5.cmd
```

It sets the toolchain via `ncs-env.cmd` (NCS at `C:\ncs\v3.4.2`) and runs:

```
west build -p always -b xiao_nrf54lm20a/nrf54lm20a/cpuapp ^
  -d C:\Users\robse\pcloud-stage\xiao-hand\hids-build5 ^
  C:\Users\robse\pcloud-stage\xiao-hand\hids_kb ^
  -- -DBOARD_ROOT=C:\Users\robse\pcloud-stage\xiao-hand
```

The flashable artifact is the build directory's `zephyr\zephyr.hex`. (Build 4's hex MD5-matches the shipped v3 — build4 was the v3 production build; build5 is v3.1.)

## Flash road (from the MacBook Air)

The board is already unlocked, so plain pyOCD loads work (pyOCD 0.44.1 in `~/xiao-venv` on the Air):

```
~/xiao-venv/bin/pyocd load --target nrf54lm20a ~/hand-hids-v31.hex
```

(Target name per the Air's working setup; the board enumerates as serial `/dev/tty.usbmodem6D1808253`.) A load that reports every page "skipped" means the flash already holds that exact image — the firmware is not corrupted, look elsewhere.

## Pairing ritual (v3.1)

1. Board plugged in (any USB power), antenna attached.
2. On the Mac: Bluetooth settings, tap "DingDong Hand" when it appears.
3. Click OK on the passkey dialog. The board confirms itself about a second later. Done — no button press on the board.

macOS will open the Keyboard Setup Assistant for the new keyboard ("Your NordicSemiconductor device cannot be identified"). Quitting it is fine; layout identification is a later refinement.

## The Legion caution

The Legion's Bluetooth is OFF, on purpose. Its Bluetooth stack still holds a stale "DingDong Hand" pairing from the November bring-up, and Windows auto-reconnects to it in a sub-second connect / fail loop that snatches the board away from every other host (wire-proven Dec 13: host E0:0A:F6:A4:2A:76, disconnect reasons 0x13 / 0x08, hundreds of cycles). Before the Legion's Bluetooth is ever turned back on, remove that stale pairing from its device list. The Bose QC45s are paired to the phone, so the Legion loses nothing by staying off.

## Lessons the logs taught

- A Bluetooth host with a stale bond is a grabber. When a peripheral connects and drops in under a second, forever, suspect a paired host in the room before suspecting the peripheral.
- "Advertising successfully started" in the log proves the firmware runs. It says nothing about whether the signal can leave the board — that is the antenna's department.
- When a pairing dies, read the peripheral's own log. The passkey failure was never a mystery once the wire was captured: the board was waiting for a button the design never gave it.

[soaꓘKontrolled TS]

## v3.2 requirements (Rob's spec, Dec 13, 2026)

Touch gestures, not just clicks. The command wire takes gesture orders and the board speaks them as HID:

- tap, double-tap, long-press (right-click), drag
- scroll, vertical and horizontal
- two-finger scroll, two-finger tap (right-click)
- pinch zoom (fallback where a host will not listen: Ctrl + wheel)
- swipes (fallback: the matching key combinations)

Transport: a relative mouse report plus a HID digitizer touchpad report for the gesture surface.

The mouse is a full five-button mouse, gaming layout (Rob's spec):

- Button 1 — left click
- Button 2 — right click (the Aim button: hold to aim, in any app that binds it so)
- Button 3 — wheel click (middle)
- Buttons 4 and 5 — the thumb buttons (back / forward by host default; the ReLoad slot, in any app that binds them so)
- Wheel — scroll, with the click above
- Pan — horizontal scroll
- Pinch to zoom rides the digitizer report

What a button DOES (aim, reload, anything else) is the host app's binding; the hand's job is to carry all five buttons, the wheel, and the pinch, every time, on every host. The command wire names them plainly: LEFT, RIGHT, MIDDLE, THUMB1, THUMB2, WHEEL, PAN, PINCH.

One firmware, five hosts, no drivers. BLE HID over GATT (HOGP) is the whole contract — nothing in the report map may depend on a vendor driver or a host-side app:

- Mac — keyboard, pointer, scroll native
- Windows — the same, and the digitizer report is where the gesture richness lives (Precision Touchpad descriptors)
- Linux — BlueZ and libinput: keyboard, pointer, scroll, gestures per desktop
- iOS — keyboard and pointer, tap and scroll basics
- Android — keyboard and pointer native

## Reference devices (Rob's exemplars, Dec 13, 2026)

The finished hand follows the shape of the commercial multi-device keyboard + touchpad boards: HOU Ultra Mini Keyboard with Touchpad, ProtoArc XK01 TP Foldable, K821 Wireless Keyboard with Trackpad, CZUR K5S, and the Clevetura 1 (touchpad built into the keys). One device, both report types, switchable hosts. On most of them the pad reports to the host as a relative mouse — the same road v3.2 takes. The one difference that matters: every one of those waits for human fingers. This one takes its touches down a wire.
