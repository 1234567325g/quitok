import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quitok_familycontrols/quitok_familycontrols_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MethodChannelQuitokFamilycontrols platform = MethodChannelQuitokFamilycontrols();
  const MethodChannel channel = MethodChannel('quitok_familycontrols');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async {
        return '42';
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('getPlatformVersion', () async {
    expect(await platform.getPlatformVersion(), '42');
  });
}
