import 'dart:convert' show utf8;
import 'dart:io';
import 'dart:math' show Random;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_kids_code_admin/main.dart';
import 'package:mm_kids_code_admin/src/ed25519.dart';
import 'package:mm_kids_code_admin/src/licence.dart';
import 'package:mm_kids_code_admin/src/pin.dart';
import 'package:mm_kids_code_admin/src/sha512.dart';

/// Throwaway seed generated in-test — never the real licence seed.
String throwawaySeedHex() {
  final r = Random.secure();
  return hexEncode(List<int>.generate(32, (_) => r.nextInt(256)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
  });

  test('SHA-512 abc FIPS vector', () {
    expect(
      hexEncode(sha512(utf8.encode('abc'))),
      'ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a'
      '2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f',
    );
  });

  test('RFC 8032 TEST 1 (public test vector)', () {
    final seed = hexDecode(
      '9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60',
    );
    expect(
      hexEncode(ed25519PublicKey(seed)),
      'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a',
    );
    final sig = ed25519Sign(seed, const []);
    expect(
      hexEncode(sig),
      'e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e06522490155'
      '5fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b',
    );
    expect(ed25519Verify(ed25519PublicKey(seed), const [], sig), isTrue);
  });

  test('key round-trip with throwaway seed, format, wrong device, tamper', () {
    final seedHex = throwawaySeedHex();
    final pub = hexDecode(publicKeyHexFromSeed(seedHex));
    expect(pub.length, 32);
    expect(
      publicKeyHexFromSeed(seedHex),
      hexEncode(ed25519PublicKey(hexDecode(seedHex))),
    );

    const device = 'K7XF-H5CO-KCUW-UIQP';
    final key = buildLicenceKey(
      seedHex: seedHex,
      serial: 'TEST1234',
      deviceCode: device,
    );
    // MMKIDS-PRO-<SERIAL8>-<DEV8>-<base32 sig grouped by 4>
    expect(
      RegExp(
        r'^MMKIDS-PRO-TEST1234-[A-Z2-7]{8}(-[A-Z2-7]{4})+(-[A-Z2-7]{1,4})?$',
      ).hasMatch(key),
      isTrue,
      reason: key,
    );
    expect(key.split('-')[3], deviceTag(device));

    final check = checkLicenceKeyWith(key, pub, deviceCode: device);
    expect(check.verdict, LicenceVerdict.valid);
    expect(check.scope, LicenceScope.pro);
    expect(check.serial, 'TEST1234');
    expect(check.ok, isTrue);

    // Case/whitespace/dash-spacing in the device code do not matter.
    expect(
      checkLicenceKeyWith(
        key.toLowerCase(),
        pub,
        deviceCode: 'k7xf h5co kcuw uiqp',
      ).verdict,
      LicenceVerdict.valid,
    );

    // Wrong device: clear verdict, no entitlement.
    const otherDevice = 'AAAA-BBBB-CCCC-DDDD';
    final wrong = checkLicenceKeyWith(key, pub, deviceCode: otherDevice);
    expect(wrong.verdict, LicenceVerdict.wrongDevice);
    expect(wrong.scope, LicenceScope.none);

    // Tampered signature char -> invalid.
    final parts = key.split('-');
    final sigGroup = parts[4];
    parts[4] = (sigGroup[0] == 'A' ? 'B' : 'A') + sigGroup.substring(1);
    final tampered = parts.join('-');
    expect(
      checkLicenceKeyWith(tampered, pub, deviceCode: device).verdict,
      LicenceVerdict.invalid,
    );

    // Tampered serial -> signature no longer covers it -> invalid.
    expect(
      checkLicenceKeyWith(
        key.replaceFirst('TEST1234', 'TEST9999'),
        pub,
        deviceCode: device,
      ).verdict,
      LicenceVerdict.invalid,
    );

    // Garbage / wrong prefix / empty -> invalid, never throws.
    for (final bad in ['', 'hello', 'MMKIDS-PRO', 'MMLANG-PRO-TEST1234-X-Y']) {
      expect(
        checkLicenceKeyWith(bad, pub, deviceCode: device).verdict,
        LicenceVerdict.invalid,
      );
    }

    // A key from a throwaway seed must NOT verify against the real
    // embedded public key.
    expect(
      checkLicenceKey(key, deviceCode: device).verdict,
      LicenceVerdict.invalid,
    );
    expect(verifyLicenceKey(key, deviceCode: device), LicenceScope.none);
  });

  test('buildLicenceKey / publicKeyHexFromSeed reject bad seed hex', () {
    expect(() => publicKeyHexFromSeed('xyz'), throwsArgumentError);
    expect(() => publicKeyHexFromSeed('abcd'), throwsArgumentError);
    expect(
      () => buildLicenceKey(
        seedHex: 'zz' * 32,
        serial: 'TEST1234',
        deviceCode: 'K7XF-H5CO-KCUW-UIQP',
      ),
      throwsArgumentError,
    );
  });

  test('device code generate/format/normalize/validate', () {
    final code = generateDeviceCode(random: Random(42));
    expect(RegExp(r'^[A-Z2-7]{4}(-[A-Z2-7]{4}){3}$').hasMatch(code), isTrue);
    expect(isValidDeviceCode(code), isTrue);
    expect(isValidDeviceCode(code.toLowerCase()), isTrue);
    expect(normalizeDeviceCode(' k7xf-h5co '), 'K7XFH5CO');
    expect(formatDeviceCode(List<int>.filled(10, 0)), 'AAAA-AAAA-AAAA-AAAA');
    expect(isValidDeviceCode(''), isFalse);
    expect(isValidDeviceCode('SHORT'), isFalse);
    expect(isValidDeviceCode('!!!!-!!!!-!!!!-!!!!'), isFalse);
  });

  test('price, telegram, buy message', () {
    expect(kPriceProMmk, 19000);
    expect(kLicenceBuyTelegram, '@hidecard1');
    expect(priceMmkForScope(LicenceScope.pro), 19000);
    expect(priceMmkForScope(LicenceScope.none), 0);
    final msg = licenceBuyMessage('K7XF-H5CO-KCUW-UIQP');
    expect(msg, contains('19000'));
    expect(msg, contains('K7XF-H5CO-KCUW-UIQP'));
    expect(licencePublicKeyHex.length, 64);
  });

  test('seed hex parsing (paste/file content)', () {
    final seedHex = throwawaySeedHex();
    expect(parseSeedHex(seedHex), hexDecode(seedHex));
    expect(parseSeedHex('  ${seedHex.toUpperCase()}\n'), hexDecode(seedHex));
    expect(parseSeedHex('abcd'), isNull);
    expect(parseSeedHex('z' * 64), isNull);
    expect(parseSeedHex(''), isNull);
  });

  test('PIN record hash/verify + lockout schedule', () {
    final record = createPinRecord('1234', salt: List<int>.filled(16, 7));
    expect(record.verify('1234'), isTrue);
    expect(record.verify('9999'), isFalse);
    expect(record.verify('12'), isFalse);
    expect(isValidPin('1234'), isTrue);
    expect(isValidPin('123456'), isTrue);
    expect(isValidPin('123'), isFalse);
    expect(isValidPin('12a4'), isFalse);
    expect(pinLockoutSeconds(0), 0);
    expect(pinLockoutSeconds(3), 1);
    expect(pinLockoutSeconds(10), 30);
  });

  test('sales CSV export/import roundtrip with escaping', () {
    final sales = [
      Sale(
        date: '2026-12-25T10:00:00',
        serial: 'TEST1234',
        scope: 'PRO',
        deviceCode: 'K7XF-H5CO-KCUW-UIQP',
        priceMmk: 19000,
        buyer: 'Aung, "Ko"',
        note: 'KPay',
        key: 'MMKIDS-PRO-TEST1234-XXXXXXXX-AAAA',
      ),
    ];
    final parsed = parseSalesCsv(salesCsv(sales));
    expect(parsed.length, 1);
    expect(parsed.single.serial, 'TEST1234');
    expect(parsed.single.scope, 'PRO');
    expect(parsed.single.priceMmk, 19000);
    expect(parsed.single.buyer, 'Aung, "Ko"');
    expect(parsed.single.key, sales.single.key);
    expect(csvFilename(DateTime(2026, 12, 25)), 'mm-kids-code-sales-20261225.csv');
    expect(randomSerial().length, 8);
  });

  testWidgets('admin app shows PIN lock screen', (tester) async {
    await tester.pumpWidget(
      AdminApp(initialPinRecord: createPinRecord('1234')),
    );
    await tester.pump();
    expect(find.text('Mm Kids Code Admin'), findsWidgets);
    expect(find.text('PIN'), findsOneWidget);
  });
}
