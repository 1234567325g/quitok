import 'package:flutter_test/flutter_test.dart';
import 'package:quitok_familycontrols/quitok_familycontrols.dart';
import 'package:quitok_familycontrols/quitok_familycontrols_platform_interface.dart';
import 'package:quitok_familycontrols/quitok_familycontrols_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockQuitokFamilycontrolsPlatform
    with MockPlatformInterfaceMixin
    implements QuitokFamilycontrolsPlatform {

  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final QuitokFamilycontrolsPlatform initialPlatform = QuitokFamilycontrolsPlatform.instance;

  test('$MethodChannelQuitokFamilycontrols is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelQuitokFamilycontrols>());
  });

  test('getPlatformVersion', () async {
    QuitokFamilycontrols quitokFamilycontrolsPlugin = QuitokFamilycontrols();
    MockQuitokFamilycontrolsPlatform fakePlatform = MockQuitokFamilycontrolsPlatform();
    QuitokFamilycontrolsPlatform.instance = fakePlatform;

    expect(await quitokFamilycontrolsPlugin.getPlatformVersion(), '42');
  });
}
