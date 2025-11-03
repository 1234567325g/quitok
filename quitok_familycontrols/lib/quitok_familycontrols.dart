
import 'quitok_familycontrols_platform_interface.dart';

class QuitokFamilycontrols {
  Future<String?> getPlatformVersion() {
    return QuitokFamilycontrolsPlatform.instance.getPlatformVersion();
  }
}
