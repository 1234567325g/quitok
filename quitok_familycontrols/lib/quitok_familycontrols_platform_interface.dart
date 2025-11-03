import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'quitok_familycontrols_method_channel.dart';

abstract class QuitokFamilycontrolsPlatform extends PlatformInterface {
  /// Constructs a QuitokFamilycontrolsPlatform.
  QuitokFamilycontrolsPlatform() : super(token: _token);

  static final Object _token = Object();

  static QuitokFamilycontrolsPlatform _instance = MethodChannelQuitokFamilycontrols();

  /// The default instance of [QuitokFamilycontrolsPlatform] to use.
  ///
  /// Defaults to [MethodChannelQuitokFamilycontrols].
  static QuitokFamilycontrolsPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [QuitokFamilycontrolsPlatform] when
  /// they register themselves.
  static set instance(QuitokFamilycontrolsPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
