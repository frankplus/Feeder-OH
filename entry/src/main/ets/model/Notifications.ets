// New-article notifications, a port of the original's model/RssNotifications.kt: after a sync, every article
// that is unread and has not been notified yet, in a feed the user asked to be notified about, gets one
// notification. The permission is the platform's: requestNotifications shows the system's enable dialog where
// the original asks for POST_NOTIFICATIONS, and notificationsEnabled reads whether publishing is allowed. The
// item selection lives in FeedStore (notified = 0, read = 0, blocked = 0, in a feed with notify = 1), as the
// original's FeedDao/FeedItemDao queries do.
import { notificationManager } from '@kit.NotificationKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'FeederNotify';

/** Whether the app may publish notifications now (the original's POST_NOTIFICATIONS check). */
export function notificationsEnabled(): boolean {
  try {
    return notificationManager.isNotificationEnabledSync();
  } catch (e) {
    hilog.warn(0x0001, TAG, 'notification state read failed: %{public}s', JSON.stringify(e));
    return false;
  }
}

/** Asks the user to allow notifications, as the original launches its permission request; returns the new state. */
export async function requestNotifications(context: common.UIAbilityContext): Promise<boolean> {
  try {
    await notificationManager.requestEnableNotification(context);
  } catch (e) {
    // 1600004: the user already refused; the dialog cannot be shown again. The state is read below either way.
    hilog.warn(0x0001, TAG, 'requestEnableNotification failed: %{public}s', JSON.stringify(e));
  }
  return notificationsEnabled();
}

/**
 * A stable positive notification id for an article, so re-notifying the same one replaces it instead of stacking.
 * Pure.
 */
export function notificationIdFor(itemId: string): number {
  let h: number = 0;
  for (let i = 0; i < itemId.length; i++) {
    h = (h * 31 + itemId.charCodeAt(i)) & 0x7fffffff;
  }
  return h === 0 ? 1 : h;
}

/** The notification's title: the article's title, or its link when it has none. Pure (the original's plainTitle). */
export function notificationTitle(title: string, url: string): string {
  const t: string = title.trim();
  return t !== '' ? t : url;
}

/** The notification's text and label: the feed's title (the original sets the feed title as the text). Pure. */
export function notificationText(feedTitle: string): string {
  return feedTitle;
}

/** What one notification needs: the article's id, title and link, and the title of its feed. */
export interface NotifyItem {
  id: string;
  title: string;
  url: string;
  feedId: string;
  feedTitle: string;
}

/** Posts one notification for an article. Rejects when the platform refuses it. */
export async function publishArticleNotification(item: NotifyItem): Promise<void> {
  const feedTitle: string = notificationText(item.feedTitle);
  const request: notificationManager.NotificationRequest = {
    id: notificationIdFor(item.id),
    // The label is what `anm dump` reports, and how the notification is found again to cancel it.
    label: feedTitle,
    notificationSlotType: notificationManager.SlotType.SOCIAL_COMMUNICATION,
    content: {
      notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
      normal: {
        title: notificationTitle(item.title, item.url),
        text: feedTitle,
        additionalText: item.url
      }
    },
    badgeNumber: 1
  };
  await notificationManager.publish(request);
}
