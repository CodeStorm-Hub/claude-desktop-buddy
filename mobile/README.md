# Claude Buddy (Mobile)

Flutter Android/iOS companion that acts as a **Claude Desktop Hardware Buddy** over Bluetooth LE.

The phone is the **BLE peripheral** (Nordic UART Service). Claude for macOS/Windows is the **BLE central**. This is the same wire protocol as the ESP32 reference firmware — see [`../REFERENCE.md`](../REFERENCE.md).

## What it does

- Advertises as `ClaudeXX` (NUS service UUID `6e400001-…`)
- Receives heartbeat snapshots, transcript lines, and permission prompts
- Sends approve/deny decisions back to Claude Desktop
- Answers `status` / `name` / `owner` / `unpair` commands
- Accepts character folder push (GIF packs) from the Hardware Buddy window
- Includes a demo mode for UI without Desktop

## Pairing

1. On the phone: open **Claude Buddy** → **Start advertising** (grant Bluetooth permissions).
2. On Claude Desktop: **Help → Troubleshooting → Enable Developer Mode**.
3. **Developer → Open Hardware Buddy…** → **Connect**.
4. Pick the phone (`Claude` + two characters) from the list.
5. Complete any OS pairing prompt. Keep the phone app in the foreground for reliable approvals.

Once paired, Desktop auto-reconnects when both sides are awake.

## Platform notes

| Topic | Android | iOS |
|-------|---------|-----|
| Role | GATT server / peripheral | GATT server / peripheral |
| Advertise name | Max 8 chars with service UUID (`Claude` + 2) | Local name + service UUID |
| Bonding | `requireBonding: true` best-effort | OS-managed; often Just Works |
| `unpair` | Restarts advertising; bond wipe limited | Forget device in **Settings → Bluetooth** |
| Background | Foreground service (`connectedDevice`) | `bluetooth-peripheral` mode; keep app open for approvals |
| Emulator | No BLE radio — use a physical device | Simulator has no BLE peripheral |

`"sec": true` in status is only reported when the OS indicates a bond/encrypted link. Mobile stacks may not match ESP32 DisplayOnly passkey UX.

## Project layout

```
lib/
  ble/           NUS GATT server, NDJSON framing, Android FGS helper
  protocol/      REFERENCE.md message handling
  state/         Session, mood, stats
  character/     GIF pack receive + load
  ui/            Home, permission, transcript, settings
```

## Develop

Requires Flutter 3.32+ and a physical phone.

```bash
cd mobile
flutter pub get
flutter test
flutter run
```

Debug the GATT layer with **nRF Connect**: connect to the phone, enable notify on TX (`6e400003-…`), write UTF-8 NDJSON lines ending in `\n` to RX (`6e400002-…`).

### Manual E2E checklist

- [ ] Phone appears in Claude Desktop Hardware Buddy scan list
- [ ] Connect succeeds; home mood leaves Sleep
- [ ] Heartbeat `msg` / transcript entries update within ~1s
- [ ] Permission prompt shows Approve / Deny; Desktop session continues
- [ ] Hardware Buddy status panel shows name / battery / stats
- [ ] Stop Desktop traffic ~30s → phone returns to Sleep / “No Claude connected”
- [ ] Folder-drop character pack switches face to GIF mode
- [ ] Demo mode cycles moods without Desktop

## Dependencies

- `ble_peripheral_plus` — GATT server
- `permission_handler` — Android 12+ Bluetooth runtime permissions
- `flutter_foreground_task` — keep advertising alive on Android
- `battery_plus`, `shared_preferences`, `path_provider`, `google_fonts`

## Out of scope

- Claude cloud APIs / replacing Claude Desktop
- Using the phone as BLE central to an ESP32 stick (Desktop needs that link)
- Perfect iOS DisplayOnly passkey parity with the ESP32 firmware
