// The scheduled background sync, Feeder's FeederJobService: a repeating WorkScheduler job that fetches every
// feed. It is persisted and repeats every hour (Feeder's default "Every hour"), so it survives the app being
// closed and runs again after the device boots, which is what the original does with RECEIVE_BOOT_COMPLETED.
import { workScheduler } from '@kit.BackgroundTasksKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'FeederSync';
const WORK_ID = 8642;
const HOUR_MS = 60 * 60 * 1000;
const BUNDLE = 'com.oniro.factory.feeder';
const ABILITY = 'SyncWorkAbility';

let scheduled = false;

/** Registers the repeating sync once per process; logs "sync scheduled" so a test can see it holds. */
export function scheduleSync(): void {
  if (scheduled) {
    return;
  }
  scheduled = true;
  workScheduler.obtainAllWorks().then((works: workScheduler.WorkInfo[]) => {
    for (const w of works) {
      if (w.workId === WORK_ID) {
        // A persisted work from an earlier launch is still registered: nothing to do, it keeps repeating.
        hilog.info(0x0001, TAG, 'sync scheduled: work %{public}d already registered', WORK_ID);
        return;
      }
    }
    register();
  }).catch((e: Object) => {
    hilog.warn(0x0001, TAG, 'listing works failed: %{public}s', JSON.stringify(e));
    register();
  });
}

function register(): void {
  const work: workScheduler.WorkInfo = {
    workId: WORK_ID,
    bundleName: BUNDLE,
    abilityName: ABILITY,
    isPersisted: true,
    isRepeat: true,
    repeatCycleTime: HOUR_MS,
    networkType: workScheduler.NetworkType.NETWORK_TYPE_ANY
  };
  try {
    workScheduler.startWork(work);
    hilog.info(0x0001, TAG, 'sync scheduled: work %{public}d every %{public}d ms', WORK_ID, HOUR_MS);
  } catch (e) {
    hilog.error(0x0001, TAG, 'sync schedule failed: %{public}s', JSON.stringify(e));
  }
}
