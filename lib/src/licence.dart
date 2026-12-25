/// Ed25519 signed, DEVICE-BOUND licence keys (1 device = 1 key).
///
/// Key format:
///   `MMKIDS-PRO-<SERIAL8>-<DEV8>-<base32 signature, grouped by 4>`
/// DEV8 is the first 8 base32 chars of SHA-512(device code); the signature
/// is Ed25519 over the UTF-8 message
///   `"MMKIDS|v1|PRO|<SERIAL8>|<sha512(device code) hex, 32 chars>"`
/// made with Smith's private seed (offline only, never in this repo/app).
/// The app shows a stable Device code (persisted random ID — reinstalling
/// the app generates a NEW code, so a key must be re-issued after reinstall;
/// no hardware fingerprinting). Buyer sends the Device code to Smith on
/// Telegram (@hidecard1), who issues a key bound to it; the key verifies
/// only on that device.
///
/// Price: 19,000 MMK lifetime for Pro. An invalid / tampered /
/// wrong-device key keeps the user on the free core, data untouched.
///
/// This file is copied verbatim into the admin app's `lib/src/` (same
/// pattern as the other Mm apps) — keep the two copies in sync.
/// Pure Dart (vendored ed25519.dart + sha512.dart), no pub dependencies,
/// fully offline. Verification is synchronous.
library;

import 'dart:convert' show utf8;
import 'dart:math' show Random;

import 'ed25519.dart';
import 'sha512.dart';

/// Entitlement scopes: free core, or Pro (all chapters) for life.
enum LicenceScope { none, pro }

/// Pro lifetime price in MMK.
const kPriceProMmk = 19000;

/// Where buyers send their Device code to buy a key.
const kLicenceBuyTelegram = '@hidecard1';
const kLicenceBuyTelegramUrl = 'https://t.me/hidecard1';

/// Mm Kids Code licence public key (Ed25519, 32 bytes hex).
/// Generated 2026-12-25; private seed held by Smith outside this repo.
const licencePublicKeyHex =
    'c89cde635d877bf8531797093a42cff86a9acad465ec312f8be830d71266723e';

const _base32Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

/// List price in MMK for [scope] (0 for none).
int priceMmkForScope(LicenceScope scope) =>
    scope == LicenceScope.pro ? kPriceProMmk : 0;

/// Message a buyer can paste to Smith on Telegram to buy Pro.
String licenceBuyMessage(String deviceCode) =>
    'Mm Kids Code Pro ဝယ်ချင်ပါတယ် — Lifetime ($kPriceProMmk MMK)\n'
    'Device code: $deviceCode';

// --- Device code -----------------------------------------------------------

/// Normalizes a Device code for hashing: uppercase, alphanumerics only,
/// so dashes/spaces/case typed by the buyer do not matter.
String normalizeDeviceCode(String code) =>
    code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// Formats raw device bytes as a copyable Device code, e.g.
/// `K7XF-H5CO-KCUW-UIQP` (10 bytes -> 16 base32 chars, grouped by 4).
String formatDeviceCode(List<int> bytes) {
  final encoded = base32Encode(bytes);
  return [
    for (var i = 0; i < encoded.length; i += 4)
      encoded.substring(i, i + 4 > encoded.length ? encoded.length : i + 4),
  ].join('-');
}

/// A fresh random Device code (10 secure-random bytes). Generate once,
/// persist it, and reuse it forever — see [DeviceCodeStore].
String generateDeviceCode({Random? random}) {
  final r = random ?? Random.secure();
  return formatDeviceCode(List<int>.generate(10, (_) => r.nextInt(256)));
}

bool isValidDeviceCode(String code) {
  final clean = normalizeDeviceCode(code);
  return clean.length >= 12 &&
      clean.length <= 32 &&
      base32Decode(clean) != null;
}

/// Persistence interface for the Device code. The user app implements this
/// over its existing local JSON state (a persisted `deviceCode` field);
/// the code must survive restarts and only change on reinstall/data-clear.
abstract interface class DeviceCodeStore {
  Future<String?> readDeviceCode();
  Future<void> writeDeviceCode(String code);
}

/// In-memory [DeviceCodeStore] for tests and previews.
class MemoryDeviceCodeStore implements DeviceCodeStore {
  MemoryDeviceCodeStore([this._code]);
  String? _code;
  @override
  Future<String?> readDeviceCode() async => _code;
  @override
  Future<void> writeDeviceCode(String code) async => _code = code;
}

/// Returns the persisted Device code, generating + persisting a new one
/// on first run (or if the stored value is missing/corrupt).
Future<String> loadOrCreateDeviceCode(
  DeviceCodeStore store, {
  Random? random,
}) async {
  final saved = await store.readDeviceCode();
  if (saved != null && isValidDeviceCode(saved)) {
    return formatDeviceCode(base32Decode(normalizeDeviceCode(saved))!);
  }
  final code = generateDeviceCode(random: random);
  await store.writeDeviceCode(code);
  return code;
}

/// First 16 bytes of SHA-512(device code), hex — bound into the signature.
String deviceCodeHash(String deviceCode) => hexEncode(
  sha512(utf8.encode(normalizeDeviceCode(deviceCode))).sublist(0, 16),
);

/// Short device tag embedded in the key text (first 8 base32 chars of
/// SHA-512(device code)) so a wrong-device key can be reported clearly.
String deviceTag(String deviceCode) => base32Encode(
  sha512(utf8.encode(normalizeDeviceCode(deviceCode))),
).substring(0, 8);

// --- Encoding helpers --------------------------------------------------------

String base32Encode(List<int> bytes) {
  final out = StringBuffer();
  var buffer = 0, bits = 0;
  for (final byte in bytes) {
    buffer = (buffer << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      out.write(_base32Alphabet[(buffer >> bits) & 31]);
    }
  }
  if (bits > 0) out.write(_base32Alphabet[(buffer << (5 - bits)) & 31]);
  return out.toString();
}

/// Returns null on any invalid character / impossible length.
List<int>? base32Decode(String text) {
  final out = <int>[];
  var buffer = 0, bits = 0;
  for (final unit in text.codeUnits) {
    final value = _base32Alphabet.indexOf(String.fromCharCode(unit));
    if (value < 0) return null;
    buffer = (buffer << 5) | value;
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      out.add((buffer >> bits) & 0xff);
    }
  }
  return out;
}

List<int> hexDecode(String hex) => [
  for (var i = 0; i + 1 < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
];

String hexEncode(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

// --- Issue (admin only) + verify (user app) ----------------------------------

List<int> _licenceMessage(String serial, String deviceCode) =>
    utf8.encode('MMKIDS|v1|PRO|$serial|${deviceCodeHash(deviceCode)}');

/// Parses a 32-byte seed from hex (whitespace/case tolerated).
/// Throws [ArgumentError] unless the text is exactly 64 hex chars.
List<int> _seedBytesFromHex(String seedHex) {
  final clean = seedHex.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
  if (clean.length != 64 || !RegExp(r'^[0-9a-f]{64}$').hasMatch(clean)) {
    throw ArgumentError('seed must be 64 hex chars (32 bytes)');
  }
  return hexDecode(clean);
}

/// Public key hex derived from a private [seedHex] — the admin app uses
/// this to check a pasted seed against [licencePublicKeyHex] and reject
/// a wrong seed before issuing any key.
String publicKeyHexFromSeed(String seedHex) =>
    hexEncode(ed25519PublicKey(_seedBytesFromHex(seedHex)));

/// Builds a signed, device-bound Pro licence key. [seedHex] is Smith's
/// private 32-byte seed as hex — this runs in the admin app (and tests
/// with a throwaway seed), never in the user-app UI. [serial] is issued
/// as 8 chars by the admin app.
String buildLicenceKey({
  required String seedHex,
  required String serial,
  required String deviceCode,
}) {
  final cleanSerial = serial.trim().toUpperCase();
  final signature = ed25519Sign(
    _seedBytesFromHex(seedHex),
    _licenceMessage(cleanSerial, deviceCode),
  );
  final encoded = base32Encode(signature);
  final groups = <String>[
    for (var i = 0; i < encoded.length; i += 4)
      encoded.substring(i, i + 4 > encoded.length ? encoded.length : i + 4),
  ];
  return 'MMKIDS-PRO-$cleanSerial-${deviceTag(deviceCode)}-${groups.join('-')}';
}

enum LicenceVerdict { valid, invalid, wrongDevice }

class LicenceCheck {
  const LicenceCheck(this.scope, this.verdict, [this.serial = '']);
  final LicenceScope scope;
  final LicenceVerdict verdict;
  final String serial;
  bool get ok => verdict == LicenceVerdict.valid;
}

/// Verify against an explicit public key (tests / key rotation) for the
/// device identified by [deviceCode].
LicenceCheck checkLicenceKeyWith(
  String key,
  List<int> publicKey, {
  required String deviceCode,
}) {
  const invalid = LicenceCheck(LicenceScope.none, LicenceVerdict.invalid);
  final cleaned = key.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
  final parts = cleaned.split('-');
  if (parts.length < 5 || parts[0] != 'MMKIDS' || parts[1] != 'PRO') {
    return invalid;
  }
  final serial = parts[2];
  if (!RegExp(r'^[A-Z0-9]{4,16}$').hasMatch(serial)) return invalid;
  final tag = parts[3];
  if (tag.length != 8) return invalid;
  if (tag != deviceTag(deviceCode)) {
    return const LicenceCheck(LicenceScope.none, LicenceVerdict.wrongDevice);
  }
  final signature = base32Decode(parts.sublist(4).join());
  if (signature == null || signature.length != 64) return invalid;
  final ok = ed25519Verify(
    publicKey,
    _licenceMessage(serial, deviceCode),
    signature,
  );
  return ok
      ? LicenceCheck(LicenceScope.pro, LicenceVerdict.valid, serial)
      : invalid;
}

/// Verify against the embedded Mm Kids Code public key for this device.
LicenceCheck checkLicenceKey(String key, {required String deviceCode}) =>
    checkLicenceKeyWith(
      key,
      hexDecode(licencePublicKeyHex),
      deviceCode: deviceCode,
    );

/// Convenience scope-only verify (none unless valid for this device).
/// A key only verifies on its own device, so [deviceCode] is required.
LicenceScope verifyLicenceKey(String key, {required String deviceCode}) =>
    checkLicenceKey(key, deviceCode: deviceCode).scope;
