// The one preferences file the app keeps, opened once per process and shared by every store that reads it. A
// second handle on the same file can lose the other's writes, so the handle is cached here.
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const SETTINGS_NAME = 'feeder_settings';

let cached: preferences.Preferences | null = null;

export function sharedPreferences(context: common.Context): preferences.Preferences {
  if (cached === null) {
    cached = preferences.getPreferencesSync(context, { name: SETTINGS_NAME });
  }
  return cached;
}
