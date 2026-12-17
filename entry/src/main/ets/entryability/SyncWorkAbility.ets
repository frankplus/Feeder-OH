// The WorkScheduler job behind the scheduled sync: the system starts it when the registered work fires (Feeder's
// FeederJobService). It opens the data layer and fetches every feed, then stops.
import { WorkSchedulerExtensionAbility, workScheduler } from '@kit.BackgroundTasksKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { FeedStore } from '../model/FeedStore';

const TAG = 'FeederSync';

export default class SyncWorkAbility extends WorkSchedulerExtensionAbility {
  onWorkStart(work: workScheduler.WorkInfo): void {
    hilog.info(0x0001, TAG, 'sync work started: %{public}d', work.workId);
    FeedStore.getInstance().init(this.context).then(() => {
      return FeedStore.getInstance().syncAll();
    }).then((count: number) => {
      hilog.info(0x0001, TAG, 'sync finished: %{public}d feeds', count);
    }).catch((e: Object) => {
      hilog.error(0x0001, TAG, 'sync work failed: %{public}s', JSON.stringify(e));
    });
  }

  onWorkStop(work: workScheduler.WorkInfo): void {
    hilog.info(0x0001, TAG, 'sync work stopped: %{public}d', work.workId);
  }
}
