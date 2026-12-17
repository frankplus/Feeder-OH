// The app's own theme choice, applied on top of the system's light/dark mode. The original stores the choice
// under PREF_THEME as one of system/day/night/e_ink (SettingsStore.ThemeOptions) and switches the whole app's
// colour scheme; the port does the same with the application context's colour mode. The dark-theme preference
// (black vs dark) and Material You dynamic colour have no equivalent on OpenHarmony, so they are stored and
// shown but do not repaint the palette.
import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'ThemeMode';

export const THEME_SYSTEM = 'system';
export const THEME_DAY = 'day';
export const THEME_NIGHT = 'night';
export const THEME_E_INK = 'e_ink';

/** The colour mode a theme asks for: Day and E Ink are light, Night is dark, System follows the device. */
export function colorModeFor(theme: string): ConfigurationConstant.ColorMode {
  if (theme === THEME_DAY || theme === THEME_E_INK) {
    return ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
  }
  if (theme === THEME_NIGHT) {
    return ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
  }
  return ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
}

/** Applies the theme to the whole app. A failure is logged; the app keeps the system's mode. */
export function applyTheme(context: common.Context, theme: string): void {
  try {
    context.getApplicationContext().setColorMode(colorModeFor(theme));
  } catch (e) {
    hilog.error(0x0001, TAG, 'setColorMode failed: %{public}s', JSON.stringify(e));
  }
}
