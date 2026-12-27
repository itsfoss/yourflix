import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yourflix/core/image_cache.dart';

void main() {
  test('a failed download completes with null instead of hanging', () async {
    // Grab a free port, then close it, so the request is refused straight away.
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();

    final url = 'http://127.0.0.1:$port/t/p/w342/missing.jpg';
    final file = await DiskImageCache.get(url).timeout(const Duration(seconds: 10));
    expect(file, isNull);

    // A second request for the same URL starts a fresh attempt and completes too.
    expect(await DiskImageCache.get(url).timeout(const Duration(seconds: 10)), isNull);
  });
}
