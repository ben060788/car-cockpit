import 'package:flutter_test/flutter_test.dart';
import 'package:mazda3_cockpit/services/link_receiver.dart';
import 'package:qr/qr.dart';

void main() {
  test('LAN receiver URLs are ranked ahead of other addresses', () {
    expect(
      rankReceiverUrls([
        'http://8.8.8.8:8787',
        'http://10.0.0.8:8787',
        'http://172.16.4.2:8787',
        'http://192.168.43.1:8787',
      ]),
      [
        'http://192.168.43.1:8787',
        'http://10.0.0.8:8787',
        'http://172.16.4.2:8787',
        'http://8.8.8.8:8787',
      ],
    );
  });

  test('receiver QR encodes the local URL without a network service', () {
    final image = QrImage(
      QrCode(payload: QrPayload.fromString('http://192.168.43.1:8787')),
    );
    expect(image.moduleCount, greaterThan(20));
    expect(image.isDark(0, 0), isTrue);
    // 4 quiet modules on each side, at least 4 pixels per module.
    final side = (image.moduleCount + 8) * 4;
    expect(side, greaterThanOrEqualTo(132));
  });
}
