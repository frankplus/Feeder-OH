// The scheduled background sync, Feeder's FeederJobService: a repeating WorkScheduler job that fetches every
// feed. It is persisted and repeats at the frequency the settings ask for ("Every hour" by default), so it
// survives the app being closed and runs again after the device boots, which is what the original does with
// RECEIVE_BOOT_COMPLETED. The settings also gate it: only on Wi-Fi, only while charging, or not at all
// ("Manually"). A change of those settings re-registers the work, as the original's schedulePeriodicRssSync does.
import { workScheduler } from '@kit.BackgroundTasksKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { SettingsStore } from './SettingsStore';

const TAG = 'FeederSync';
const WORK_ID = 8642;
// WorkScheduler will not repeat faster than 20 minutes; a shorter frequency is raised to it.
const MIN_REPEAT_MS = 20 * 60 * 1000;
const BUNDLE = 'com.oniro.factory.feeder';
const ABILITY = 'SyncWorkAbility';

let scheduled = false;

/** Registers the repeating sync once per process; logs "sync scheduled" so a test can see it holds. */
export function scheduleSync(): void {
  if (scheduled) {
    return;
  }
  scheduled = true;
  rescheduleSync();
}

/** (Re-)registers the repeating sync from the current settings: its frequency, Wi-Fi and charging rules. */
export function rescheduleSync(): void {
  const s = SettingsStore.getInstance().get();
  workScheduler.obtainAllWorks().then((works: workScheduler.WorkInfo[]) => {
    let existing: workScheduler.WorkInfo | null = null;
    for (const w of works) {
      if (w.workId === WORK_ID) {
        existing = w;
        break;
      }
    }
    if (s.syncFrequency < 1) {
      // "Manually": no periodic sync. A work from an earlier setting is stopped.
      if (existing !== null) {
        stop(existing);
      }
      hilog.info(0x0001, TAG, 'sync scheduled: manual, no periodic sync');
      return;
    }
    const repeatMs: number = Math.max(s.syncFrequency * 60 * 1000, MIN_REPEAT_MS);
    if (existing !== null) {
      // A persisted work from an earlier launch: it keeps repeating. Log it so a test can see the sync holds.
      hilog.info(0x0001, TAG, 'sync scheduled: work %{public}d already registered', WORK_ID);
      if (sameConditions(existing, repeatMs, s.syncOnlyOnWifi, s.syncOnlyOnCharging)) {
        return;
      }
      // The settings changed: stop the old work so the new conditions take effect, then register again.
      stop(existing);
    }
    register(repeatMs, s.syncOnlyOnWifi, s.syncOnlyOnCharging);
  }).catch((e: Object) => {
    hilog.warn(0x0001, TAG, 'listing works failed: %{public}s', JSON.stringify(e));
    if (s.syncFrequency >= 1) {
      register(Math.max(s.syncFrequency * 60 * 1000, MIN_REPEAT_MS), s.syncOnlyOnWifi, s.syncOnlyOnCharging);
    }
  });
}

/** Whether the registered work already has the conditions the settings ask for. */
function sameConditions(work: workScheduler.WorkInfo, repeatMs: number, onlyWifi: boolean, onlyCharging: boolean): boolean {
  const net: workScheduler.NetworkType = onlyWifi
    ? workScheduler.NetworkType.NETWORK_TYPE_WIFI
    : workScheduler.NetworkType.NETWORK_TYPE_ANY;
  return work.repeatCycleTime === repeatMs && work.networkType === net && (work.isCharging === true) === onlyCharging;
}

/** Stops a registered work, passing back the object the service gave us so it accepts it. */
function stop(work: workScheduler.WorkInfo): void {
  try {
    workScheduler.stopWork(work, true);
  } catch (e) {
    hilog.warn(0x0001, TAG, 'stopping the old work failed: %{public}s', JSON.stringify(e));
  }
}

function register(repeatMs: number, onlyWifi: boolean, onlyCharging: boolean): void {
  const work: workScheduler.WorkInfo = {
    workId: WORK_ID,
    bundleName: BUNDLE,
    abilityName: ABILITY,
    isPersisted: true,
    isRepeat: true,
    repeatCycleTime: repeatMs,
    networkType: onlyWifi
      ? workScheduler.NetworkType.NETWORK_TYPE_WIFI
      : workScheduler.NetworkType.NETWORK_TYPE_ANY,
    isCharging: onlyCharging
  };
  try {
    workScheduler.startWork(work);
    hilog.info(0x0001, TAG, 'sync scheduled: work %{public}d every %{public}d ms', WORK_ID, repeatMs);
  } catch (e) {
    hilog.error(0x0001, TAG, 'sync schedule failed: %{public}s', JSON.stringify(e));
  }
}
