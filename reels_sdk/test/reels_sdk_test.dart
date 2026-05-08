import 'package:flutter_test/flutter_test.dart';
import 'package:reels_sdk/reels_sdk.dart';

void main() {
  test('config buildPath supports version and no-version', () {
    const configV1 =
        ReelsSdkConfig(baseUrl: 'https://api.example.com', apiVersion: 'v1');
    expect(configV1.buildPath('reels/feed'),
        'https://api.example.com/v1/reels/feed');

    const configLegacy =
        ReelsSdkConfig(baseUrl: 'https://api.example.com', apiVersion: '');
    expect(configLegacy.buildPath('client/video/getAllVideos'),
        'https://api.example.com/client/video/getAllVideos');
  });
}
