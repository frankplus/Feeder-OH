import { describe, expect, it } from '@ohos/hypium';
import { notificationIdFor, notificationTitle, notificationText } from '../../../../main/ets/model/Notifications';

// The pure part of the new-article notifications: the id an article's notification carries (stable, so a second
// notification for the same article replaces the first, and distinct per article), and the two texts, which come
// from the article and its feed as the original's singleNotification does.
export default function notificationsTest() {
  describe('NotificationsTest', () => {
    it('notificationIdFor_is_stable_and_distinct', 0, () => {
      const a: string = 'http://localhost:8765/rss-news.xml|item-1';
      const b: string = 'http://localhost:8765/rss-news.xml|item-2';
      expect(notificationIdFor(a)).assertEqual(notificationIdFor(a));
      expect(notificationIdFor(a) === notificationIdFor(b)).assertFalse();
      expect(notificationIdFor('')).assertEqual(1);
      expect(notificationIdFor(a) > 0).assertTrue();
      expect(notificationIdFor(b) > 0).assertTrue();
    })

    it('notificationTitle_falls_back_to_the_link', 0, () => {
      expect(notificationTitle('Hello', 'http://example.com/a')).assertEqual('Hello');
      expect(notificationTitle('  ', 'http://example.com/a')).assertEqual('http://example.com/a');
      expect(notificationTitle('', 'http://example.com/b')).assertEqual('http://example.com/b');
    })

    it('notificationText_is_the_feed_title', 0, () => {
      expect(notificationText('Oniro Atom Journal')).assertEqual('Oniro Atom Journal');
      expect(notificationText('')).assertEqual('');
    })
  });
}
