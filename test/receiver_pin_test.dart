import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mazda3_cockpit/services/link_receiver.dart';

void main() {
  test('receiver rejects links without PIN and accepts after unlock', () async {
    final receiver = LinkReceiver(pinProvider: () => '123456');
    receiver.port = 8799;
    await receiver.start();
    addTearDown(receiver.dispose);

    final client = HttpClient();
    addTearDown(() => client.close(force: true));

    final denied = await client.postUrl(Uri.parse('http://127.0.0.1:8799/send'));
    denied.headers.contentType = ContentType('application', 'x-www-form-urlencoded');
    denied.write('url=${Uri.encodeComponent('https://youtu.be/dQw4w9WgXcQ')}');
    final deniedResponse = await denied.close();
    expect(deniedResponse.statusCode, 401);

    final unlock = await client.postUrl(Uri.parse('http://127.0.0.1:8799/unlock'));
    unlock.headers.contentType = ContentType('application', 'x-www-form-urlencoded');
    unlock.write('pin=123456');
    final unlockResponse = await unlock.close();
    expect(unlockResponse.statusCode, 200);
    final cookie = unlockResponse.cookies.firstWhere((item) => item.name == 'mazda3_session');

    final received = receiver.events.first;
    final send = await client.postUrl(Uri.parse('http://127.0.0.1:8799/send'));
    send.headers.contentType = ContentType('application', 'x-www-form-urlencoded');
    send.cookies.add(Cookie('mazda3_session', cookie.value));
    send.write('url=${Uri.encodeComponent('https://youtu.be/dQw4w9WgXcQ')}');
    final sendResponse = await send.close();
    final body = jsonDecode(await utf8.decoder.bind(sendResponse).join()) as Map;
    expect(sendResponse.statusCode, 200);
    expect(body['ok'], isTrue);
    expect((await received).url, 'https://youtu.be/dQw4w9WgXcQ');
  });
}
