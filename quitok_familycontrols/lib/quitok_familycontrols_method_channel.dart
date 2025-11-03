import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'quitok_familycontrols_platform_interface.dart';

/// An implementation of [QuitokFamilycontrolsPlatform] that uses method channels.
class MethodChannelQuitokFamilycontrols extends QuitokFamilycontrolsPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('quitok_familycontrols');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }
}
