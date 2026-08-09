/// Nordic UART Service UUIDs used by Claude Desktop Hardware Buddy.
/// See repo REFERENCE.md.
abstract final class NusUuids {
  static const service = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';
  // Desktop → device (central writes)
  static const rx = '6e400002-b5a3-f393-e0a9-e50e24dcca9e';
  // Device → desktop (peripheral notifies)
  static const tx = '6e400003-b5a3-f393-e0a9-e50e24dcca9e';
}
