import { abilityDelegatorRegistry } from '@kit.TestKit';
import { describe, expect, it } from '@ohos/hypium';
import { readingTimeSeconds, readingTimeText } from '../../../../main/ets/model/ReadingTime';
import { FeederSettings, SettingsStore, FEED_ITEM_STYLE_COMPACT, FONT_SYSTEM } from '../../../../main/ets/model/SettingsStore';

// The reading settings: the values the store writes are read back by a fresh store (as after a restart), and the
// reading-time helper the list and the reader show is pinned to its format.
export default function settingsTest() {
  describe('SettingsTest', () => {
    it('readingTimeText_formats', 0, () => {
      expect(readingTimeText('')).assertEqual('0:00');
      expect(readingTimeText('one')).assertEqual('0:00');
      // 220 words is one minute; 221 rounds up to 1:00; 220*1.5 = 330 words is 1:30.
      const words220 = 'w '.repeat(220).trim();
      expect(readingTimeSeconds(words220)).assertEqual(60);
      expect(readingTimeText(words220)).assertEqual('1:00');
      const words330 = 'w '.repeat(330).trim();
      expect(readingTimeText(words330)).assertEqual('1:30');
      const words1000 = 'w '.repeat(1000).trim();
      expect(readingTimeText(words1000)).assertEqual('4:33');
    })

    it('settings_survive_read_back', 0, () => {
      const ctx = abilityDelegatorRegistry.getAbilityDelegator().getAppContext();
      const store = new SettingsStore();
      store.init(ctx);
      store.setShowThumbnails(false);
      store.setMaxLines(7);
      store.setFeedItemStyle(FEED_ITEM_STYLE_COMPACT);
      store.setFont(FONT_SYSTEM);
      store.setShowOnlyTitles(true);
      store.setTextScale(1.5);

      // A fresh store reads what was written: the settings are on disk, not only in memory.
      const fresh = new SettingsStore();
      fresh.init(ctx);
      const s: FeederSettings = fresh.get();
      expect(s.showThumbnails).assertFalse();
      expect(s.maxLines).assertEqual(7);
      expect(s.feedItemStyle).assertEqual(FEED_ITEM_STYLE_COMPACT);
      expect(s.font).assertEqual(FONT_SYSTEM);
      expect(s.showOnlyTitles).assertTrue();
      expect(s.textScale).assertEqual(1.5);

      // Put back a useful default for the screens that read them afterwards.
      fresh.setShowThumbnails(true);
      fresh.setMaxLines(2);
      fresh.setShowOnlyTitles(false);
      fresh.setTextScale(1);
    })

    it('unknown_values_fall_back', 0, () => {
      const ctx = abilityDelegatorRegistry.getAbilityDelegator().getAppContext();
      const store = new SettingsStore();
      store.init(ctx);
      // A value that is not one of the choices is not written; the stored one stays.
      store.setMaxLines(-3);
      expect(store.get().maxLines > 0).assertTrue();
    })
  })
}
