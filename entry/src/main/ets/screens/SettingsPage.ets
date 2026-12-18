// Screen "Settings": Feeder's reading settings, in the original's order and with its labels: the article list
// (style, max lines, titles only, swipe, mark read on scroll, thumbnails, reading time, the floating button),
// the reader (what articles and links open with, the in-app audio player, the adjacent article, paging and
// justification), image loading (Wi-Fi only) and the way to the text settings. A setting is written as it is
// changed, so it survives a restart. Slice 4 adds the theme, sync, sort/limits and blocklist groups here.
// Keep the root id 'page_Settings', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. Overlay parts go last in the Stack.
import { AppColors, Size, Space, Type } from '../theme/Theme';
import { AppBar, BottomSheet, ChoiceRow, ContentDialog, IconButton, Icons, ListRow, SectionHeader, Snackbar, TextField, ToggleRow } from '../kit/Kit';
import {
  DARK_THEME_BLACK, DARK_THEME_DARK, FEED_ITEM_STYLE_CARD, FEED_ITEM_STYLE_COMPACT, FEED_ITEM_STYLE_COMPACT_CARD,
  FEED_ITEM_STYLE_SUPER_COMPACT, FeederSettings, FONT_SYSTEM, ITEM_OPENER_BROWSER, ITEM_OPENER_CUSTOM_TAB,
  ITEM_OPENER_READER, LINK_OPENER_BROWSER, LINK_OPENER_CUSTOM_TAB, SettingsStore, SORT_NEWEST_FIRST, SORT_OLDEST_FIRST,
  SWIPE_DISABLED, SWIPE_FROM_ANYWHERE, SWIPE_ONLY_FROM_END, THEME_DAY, THEME_E_INK, THEME_NIGHT, THEME_SYSTEM
} from '../model/SettingsStore';
import { applyTheme } from '../model/ThemeMode';
import { FeedStore } from '../model/FeedStore';
import { Feed } from '../model/Feed';
import { notificationsEnabled, requestNotifications } from '../model/Notifications';
import { rescheduleSync } from '../model/SyncScheduler';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'SettingsPage';

const PICKER_NONE = '';
const PICKER_STYLE = 'style';
const PICKER_MAX_LINES = 'maxLines';
const PICKER_SWIPE = 'swipe';
const PICKER_ITEM_OPENER = 'itemOpener';
const PICKER_LINK_OPENER = 'linkOpener';
const PICKER_THEME = 'theme';
const PICKER_DARK_THEME = 'darkTheme';
const PICKER_SYNC_FREQ = 'syncFreq';
const PICKER_SORT = 'sort';
const PICKER_MAX_ITEMS = 'maxItems';

// The sync frequencies the original offers (SyncFrequency): minutes, and the string it shows.
const SYNC_FREQUENCIES: number[] = [-1, 15, 30, 60, 180, 360, 720, 1440];
const MAX_ITEM_CHOICES: number[] = [50, 100, 200, 500, 1000];

@ComponentV2
export struct SettingsPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local settings: FeederSettings = new FeederSettings();
  @Local picker: string = PICKER_NONE;
  @Local filtersShown: boolean = false;
  @Local filterInput: string = '';
  @Local filters: string[] = [];
  @Local errorShown: boolean = false;
  @Local notificationsOn: boolean = false;
  @Local notifyFeeds: Feed[] = [];
  @Local notifyShown: boolean = false;
  private settingsStore: SettingsStore = SettingsStore.getInstance();
  private store: FeedStore = FeedStore.getInstance();

  aboutToAppear(): void {
    this.load();
  }

  private load(): void {
    this.settings = this.settingsStore.get();
    this.notificationsOn = notificationsEnabled();
    this.store.blocklist().then((patterns: string[]) => {
      this.filters = patterns;
    }).catch((e: Object) => {
      hilog.warn(0x0001, TAG, 'blocklist read failed: %{public}s', JSON.stringify(e));
      this.errorShown = true;
    });
    this.store.listFeeds().then((feeds: Feed[]) => {
      this.notifyFeeds = feeds;
    }).catch((e: Object) => {
      hilog.warn(0x0001, TAG, 'feeds read failed: %{public}s', JSON.stringify(e));
      this.errorShown = true;
    });
  }

  private context(): common.Context {
    return this.getUIContext().getHostContext() as common.Context;
  }

  private styleName(): ResourceStr {
    switch (this.settings.feedItemStyle) {
      case FEED_ITEM_STYLE_COMPACT_CARD:
        return $r('app.string.feed_item_style_compact_card');
      case FEED_ITEM_STYLE_COMPACT:
        return $r('app.string.feed_item_style_compact');
      case FEED_ITEM_STYLE_SUPER_COMPACT:
        return $r('app.string.feed_item_style_super_compact');
      default:
        return $r('app.string.feed_item_style_card');
    }
  }

  private swipeName(): ResourceStr {
    switch (this.settings.swipeAsRead) {
      case SWIPE_DISABLED:
        return $r('app.string.disabled');
      case SWIPE_FROM_ANYWHERE:
        return $r('app.string.from_anywhere');
      default:
        return $r('app.string.only_from_end');
    }
  }

  private itemOpenerName(): ResourceStr {
    switch (this.settings.itemOpener) {
      case ITEM_OPENER_CUSTOM_TAB:
        return $r('app.string.open_in_custom_tab');
      case ITEM_OPENER_BROWSER:
        return $r('app.string.open_in_default_browser');
      default:
        return $r('app.string.open_in_reader');
    }
  }

  private linkOpenerName(): ResourceStr {
    return this.settings.linkOpener === LINK_OPENER_BROWSER
      ? $r('app.string.open_in_default_browser')
      : $r('app.string.open_in_custom_tab');
  }

  private themeName(): ResourceStr {
    switch (this.settings.theme) {
      case THEME_DAY:
        return $r('app.string.theme_day');
      case THEME_NIGHT:
        return $r('app.string.theme_night');
      case THEME_E_INK:
        return $r('app.string.theme_e_ink');
      default:
        return $r('app.string.theme_system');
    }
  }

  private darkThemeName(): ResourceStr {
    return this.settings.darkTheme === DARK_THEME_DARK
      ? $r('app.string.dark_theme_preference_dark')
      : $r('app.string.dark_theme_preference_black');
  }

  private syncFreqName(): ResourceStr {
    switch (this.settings.syncFrequency) {
      case 15:
        return $r('app.string.sync_option_every_15min');
      case 30:
        return $r('app.string.sync_option_every_30min');
      case 60:
        return $r('app.string.sync_option_every_hour');
      case 180:
        return $r('app.string.sync_option_every_3_hours');
      case 360:
        return $r('app.string.sync_option_every_6_hours');
      case 720:
        return $r('app.string.sync_option_every_12_hours');
      case 1440:
        return $r('app.string.sync_option_every_day');
      default:
        return $r('app.string.sync_option_manually');
    }
  }

  private syncFreqLabel(minutes: number): ResourceStr {
    switch (minutes) {
      case 15:
        return $r('app.string.sync_option_every_15min');
      case 30:
        return $r('app.string.sync_option_every_30min');
      case 60:
        return $r('app.string.sync_option_every_hour');
      case 180:
        return $r('app.string.sync_option_every_3_hours');
      case 360:
        return $r('app.string.sync_option_every_6_hours');
      case 720:
        return $r('app.string.sync_option_every_12_hours');
      case 1440:
        return $r('app.string.sync_option_every_day');
      default:
        return $r('app.string.sync_option_manually');
    }
  }

  private sortName(): ResourceStr {
    return this.settings.sort === SORT_OLDEST_FIRST
      ? $r('app.string.sort_oldest_first')
      : $r('app.string.sort_newest_first');
  }

  @Builder
  stylePicker() {
    Column({ space: Space.s }) {
      ChoiceRow({
        title: $r('app.string.feed_item_style_card'), selected: this.settings.feedItemStyle === FEED_ITEM_STYLE_CARD,
        eid: 'feed_style_0', onTap: () => {
          this.settingsStore.setFeedItemStyle(FEED_ITEM_STYLE_CARD);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.feed_item_style_compact_card'), selected: this.settings.feedItemStyle === FEED_ITEM_STYLE_COMPACT_CARD,
        eid: 'feed_style_1', onTap: () => {
          this.settingsStore.setFeedItemStyle(FEED_ITEM_STYLE_COMPACT_CARD);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.feed_item_style_compact'), selected: this.settings.feedItemStyle === FEED_ITEM_STYLE_COMPACT,
        eid: 'feed_style_2', onTap: () => {
          this.settingsStore.setFeedItemStyle(FEED_ITEM_STYLE_COMPACT);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.feed_item_style_super_compact'), selected: this.settings.feedItemStyle === FEED_ITEM_STYLE_SUPER_COMPACT,
        eid: 'feed_style_3', onTap: () => {
          this.settingsStore.setFeedItemStyle(FEED_ITEM_STYLE_SUPER_COMPACT);
          this.closePicker();
        }
      })
    }
    .width('100%')
  }

  @Builder
  maxLinesPicker() {
    Column({ space: Space.s }) {
      ForEach([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], (n: number, i: number) => {
        ChoiceRow({
          title: n.toString(), selected: this.settings.maxLines === n,
          eid: 'max_lines_' + i, onTap: () => {
            this.settingsStore.setMaxLines(n);
            this.closePicker();
          }
        })
      }, (n: number, i: number) => i + '_' + n)
    }
    .width('100%')
  }

  @Builder
  swipePicker() {
    Column({ space: Space.s }) {
      ChoiceRow({
        title: $r('app.string.disabled'), selected: this.settings.swipeAsRead === SWIPE_DISABLED,
        eid: 'swipe_0', onTap: () => {
          this.settingsStore.setSwipeAsRead(SWIPE_DISABLED);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.only_from_end'), selected: this.settings.swipeAsRead === SWIPE_ONLY_FROM_END,
        eid: 'swipe_1', onTap: () => {
          this.settingsStore.setSwipeAsRead(SWIPE_ONLY_FROM_END);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.from_anywhere'), selected: this.settings.swipeAsRead === SWIPE_FROM_ANYWHERE,
        eid: 'swipe_2', onTap: () => {
          this.settingsStore.setSwipeAsRead(SWIPE_FROM_ANYWHERE);
          this.closePicker();
        }
      })
    }
    .width('100%')
  }

  @Builder
  itemOpenerPicker() {
    Column({ space: Space.s }) {
      ChoiceRow({
        title: $r('app.string.open_in_reader'), selected: this.settings.itemOpener === ITEM_OPENER_READER,
        eid: 'item_opener_0', onTap: () => {
          this.settingsStore.setItemOpener(ITEM_OPENER_READER);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.open_in_custom_tab'), selected: this.settings.itemOpener === ITEM_OPENER_CUSTOM_TAB,
        eid: 'item_opener_1', onTap: () => {
          this.settingsStore.setItemOpener(ITEM_OPENER_CUSTOM_TAB);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.open_in_default_browser'), selected: this.settings.itemOpener === ITEM_OPENER_BROWSER,
        eid: 'item_opener_2', onTap: () => {
          this.settingsStore.setItemOpener(ITEM_OPENER_BROWSER);
          this.closePicker();
        }
      })
    }
    .width('100%')
  }

  @Builder
  linkOpenerPicker() {
    Column({ space: Space.s }) {
      ChoiceRow({
        title: $r('app.string.open_in_custom_tab'), selected: this.settings.linkOpener === LINK_OPENER_CUSTOM_TAB,
        eid: 'link_opener_0', onTap: () => {
          this.settingsStore.setLinkOpener(LINK_OPENER_CUSTOM_TAB);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.open_in_default_browser'), selected: this.settings.linkOpener === LINK_OPENER_BROWSER,
        eid: 'link_opener_1', onTap: () => {
          this.settingsStore.setLinkOpener(LINK_OPENER_BROWSER);
          this.closePicker();
        }
      })
    }
    .width('100%')
  }

  @Builder
  themePicker() {
    Column({ space: Space.s }) {
      ChoiceRow({
        title: $r('app.string.theme_system'), selected: this.settings.theme === THEME_SYSTEM,
        eid: 'theme_0', onTap: () => {
          this.chooseTheme(THEME_SYSTEM);
        }
      })
      ChoiceRow({
        title: $r('app.string.theme_day'), selected: this.settings.theme === THEME_DAY,
        eid: 'theme_1', onTap: () => {
          this.chooseTheme(THEME_DAY);
        }
      })
      ChoiceRow({
        title: $r('app.string.theme_night'), selected: this.settings.theme === THEME_NIGHT,
        eid: 'theme_2', onTap: () => {
          this.chooseTheme(THEME_NIGHT);
        }
      })
      ChoiceRow({
        title: $r('app.string.theme_e_ink'), selected: this.settings.theme === THEME_E_INK,
        eid: 'theme_3', onTap: () => {
          this.chooseTheme(THEME_E_INK);
        }
      })
    }
    .width('100%')
  }

  private chooseTheme(theme: string): void {
    this.settingsStore.setTheme(theme);
    applyTheme(this.context(), theme);
    this.closePicker();
  }

  @Builder
  darkThemePicker() {
    Column({ space: Space.s }) {
      ChoiceRow({
        title: $r('app.string.dark_theme_preference_black'), selected: this.settings.darkTheme === DARK_THEME_BLACK,
        eid: 'dark_theme_0', onTap: () => {
          this.settingsStore.setDarkTheme(DARK_THEME_BLACK);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.dark_theme_preference_dark'), selected: this.settings.darkTheme === DARK_THEME_DARK,
        eid: 'dark_theme_1', onTap: () => {
          this.settingsStore.setDarkTheme(DARK_THEME_DARK);
          this.closePicker();
        }
      })
    }
    .width('100%')
  }

  @Builder
  syncFreqPicker() {
    Column({ space: Space.s }) {
      ForEach(SYNC_FREQUENCIES, (minutes: number, i: number) => {
        ChoiceRow({
          title: this.syncFreqLabel(minutes), selected: this.settings.syncFrequency === minutes,
          eid: 'sync_freq_' + i, onTap: () => {
            this.settingsStore.setSyncFrequency(minutes);
            rescheduleSync();
            this.closePicker();
          }
        })
      }, (minutes: number, i: number) => i + '_' + minutes)
    }
    .width('100%')
  }

  @Builder
  sortPicker() {
    Column({ space: Space.s }) {
      ChoiceRow({
        title: $r('app.string.sort_newest_first'), selected: this.settings.sort === SORT_NEWEST_FIRST,
        eid: 'sort_0', onTap: () => {
          this.settingsStore.setSort(SORT_NEWEST_FIRST);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.sort_oldest_first'), selected: this.settings.sort === SORT_OLDEST_FIRST,
        eid: 'sort_1', onTap: () => {
          this.settingsStore.setSort(SORT_OLDEST_FIRST);
          this.closePicker();
        }
      })
    }
    .width('100%')
  }

  @Builder
  maxItemsPicker() {
    Column({ space: Space.s }) {
      ForEach(MAX_ITEM_CHOICES, (count: number, i: number) => {
        ChoiceRow({
          title: count.toString(), selected: this.settings.maxItemCountPerFeed === count,
          eid: 'max_items_' + i, onTap: () => {
            this.settingsStore.setMaxItemCountPerFeed(count);
            this.closePicker();
          }
        })
      }, (count: number, i: number) => i + '_' + count)
    }
    .width('100%')
  }

  @Builder
  pickerContent() {
    if (this.picker === PICKER_STYLE) {
      this.stylePicker();
    } else if (this.picker === PICKER_MAX_LINES) {
      this.maxLinesPicker();
    } else if (this.picker === PICKER_SWIPE) {
      this.swipePicker();
    } else if (this.picker === PICKER_ITEM_OPENER) {
      this.itemOpenerPicker();
    } else if (this.picker === PICKER_LINK_OPENER) {
      this.linkOpenerPicker();
    } else if (this.picker === PICKER_THEME) {
      this.themePicker();
    } else if (this.picker === PICKER_DARK_THEME) {
      this.darkThemePicker();
    } else if (this.picker === PICKER_SYNC_FREQ) {
      this.syncFreqPicker();
    } else if (this.picker === PICKER_SORT) {
      this.sortPicker();
    } else if (this.picker === PICKER_MAX_ITEMS) {
      this.maxItemsPicker();
    }
  }

  private pickerTitle(): ResourceStr {
    switch (this.picker) {
      case PICKER_STYLE:
        return $r('app.string.feed_item_style');
      case PICKER_MAX_LINES:
        return $r('app.string.max_lines');
      case PICKER_SWIPE:
        return $r('app.string.swipe_to_mark_as_read');
      case PICKER_ITEM_OPENER:
        return $r('app.string.open_item_by_default_with');
      case PICKER_THEME:
        return $r('app.string.theme');
      case PICKER_DARK_THEME:
        return $r('app.string.dark_theme_preference');
      case PICKER_SYNC_FREQ:
        return $r('app.string.check_for_updates');
      case PICKER_SORT:
        return $r('app.string.sort');
      case PICKER_MAX_ITEMS:
        return $r('app.string.max_feed_items');
      default:
        return $r('app.string.open_links_with');
    }
  }

  private closePicker(): void {
    this.picker = PICKER_NONE;
    this.load();
  }

  @Builder
  groupCard() {
    Column({ space: Space.xs }) {
      ListRow({
        title: $r('app.string.theme'), value: this.themeName(), chevron: true,
        eid: 'settings_theme', valueId: 'settings_theme_value',
        onTap: () => {
          this.picker = PICKER_THEME;
        }
      })
      ToggleRow({
        title: $r('app.string.dynamic_theme_use'), isOn: this.settings.dynamicTheme, eid: 'settings_dynamic_theme',
        onChange: (on: boolean) => {
          this.settingsStore.setDynamicTheme(on);
          this.settings.dynamicTheme = on;
        }
      })
      ListRow({
        title: $r('app.string.dark_theme_preference'), value: this.darkThemeName(), chevron: true,
        eid: 'settings_dark_theme', valueId: 'settings_dark_theme_value',
        onTap: () => {
          this.picker = PICKER_DARK_THEME;
        }
      })

      // New-article notifications: the original's NotificationsSetting, right after the dark theme.
      ListRow({
        title: $r('app.string.notify_for_new_items'), subtitle: this.notifySubtitle(), chevron: true,
        eid: 'settings_notify', subtitleId: 'settings_notify_hint',
        onTap: () => {
          this.openNotifications();
        }
      })

      SectionHeader({ title: $r('app.string.block_list') })
      ListRow({
        title: $r('app.string.filters'),
        value: this.filters.length > 0 ? this.filters.join(' ') : '',
        chevron: true,
        eid: 'settings_filters', valueId: 'settings_filters_value',
        onTap: () => {
          this.filterInput = '';
          this.filtersShown = true;
        }
      })
      ToggleRow({
        title: $r('app.string.apply_blocklist_to_summaries'), isOn: this.settings.blocklistApplyToSummaries, eid: 'settings_apply_summaries',
        onChange: (on: boolean) => {
          this.settingsStore.setBlocklistApplyToSummaries(on);
          this.settings.blocklistApplyToSummaries = on;
          this.reapplyBlocklist();
        }
      })
      ToggleRow({
        title: $r('app.string.apply_blocklist_to_links'), isOn: this.settings.blocklistApplyToLinks, eid: 'settings_apply_links',
        onChange: (on: boolean) => {
          this.settingsStore.setBlocklistApplyToLinks(on);
          this.settings.blocklistApplyToLinks = on;
          this.reapplyBlocklist();
        }
      })

      SectionHeader({ title: $r('app.string.text_section') })
      ListRow({
        title: $r('app.string.text_settings'),
        value: this.settings.font === FONT_SYSTEM ? $r('app.string.system_default') : $r('app.string.font_roboto'),
        chevron: true,
        eid: 'settings_text_settings',
        valueId: 'settings_text_settings_value',
        onTap: () => {
          this.pathStack.pushPathByName('TextSettings', '');
        }
      })

      SectionHeader({ title: $r('app.string.synchronization') })
      ListRow({
        title: $r('app.string.check_for_updates'), value: this.syncFreqName(), chevron: true,
        eid: 'settings_sync_freq', valueId: 'settings_sync_freq_value',
        onTap: () => {
          this.picker = PICKER_SYNC_FREQ;
        }
      })
      ToggleRow({
        title: $r('app.string.on_startup'), isOn: this.settings.syncOnResume, eid: 'settings_sync_on_start',
        onChange: (on: boolean) => {
          this.settingsStore.setSyncOnResume(on);
          this.settings.syncOnResume = on;
        }
      })
      ToggleRow({
        title: $r('app.string.only_on_wifi'), isOn: this.settings.syncOnlyOnWifi, eid: 'settings_sync_wifi',
        onChange: (on: boolean) => {
          this.settingsStore.setSyncOnlyOnWifi(on);
          this.settings.syncOnlyOnWifi = on;
          rescheduleSync();
        }
      })
      ToggleRow({
        title: $r('app.string.only_when_charging'), isOn: this.settings.syncOnlyOnCharging, eid: 'settings_sync_charging',
        onChange: (on: boolean) => {
          this.settingsStore.setSyncOnlyOnCharging(on);
          this.settings.syncOnlyOnCharging = on;
          rescheduleSync();
        }
      })
      ListRow({
        title: $r('app.string.max_feed_items'), value: this.settings.maxItemCountPerFeed.toString(), chevron: true,
        eid: 'settings_max_items', valueId: 'settings_max_items_value',
        onTap: () => {
          this.picker = PICKER_MAX_ITEMS;
        }
      })

      SectionHeader({ title: $r('app.string.article_list_settings') })
      ListRow({
        title: $r('app.string.sort'), value: this.sortName(), chevron: true,
        eid: 'settings_sort', valueId: 'settings_sort_value',
        onTap: () => {
          this.picker = PICKER_SORT;
        }
      })
      ListRow({
        title: $r('app.string.feed_item_style'), value: this.styleName(), chevron: true,
        eid: 'settings_feed_item_style', valueId: 'settings_feed_item_style_value',
        onTap: () => {
          this.picker = PICKER_STYLE;
        }
      })
      ListRow({
        title: $r('app.string.max_lines'), value: this.settings.maxLines.toString(), chevron: true,
        eid: 'settings_max_lines', valueId: 'settings_max_lines_value',
        onTap: () => {
          this.picker = PICKER_MAX_LINES;
        }
      })
      ToggleRow({
        title: $r('app.string.show_only_title'), isOn: this.settings.showOnlyTitles, eid: 'settings_show_only_title',
        onChange: (on: boolean) => {
          this.settingsStore.setShowOnlyTitles(on);
          this.settings.showOnlyTitles = on;
        }
      })
      ListRow({
        title: $r('app.string.swipe_to_mark_as_read'), value: this.swipeName(), chevron: true,
        eid: 'settings_swipe', valueId: 'settings_swipe_value',
        onTap: () => {
          this.picker = PICKER_SWIPE;
        }
      })
      ToggleRow({
        title: $r('app.string.mark_as_read_on_scroll'), isOn: this.settings.markAsReadOnScroll, eid: 'settings_mark_as_read_on_scroll',
        onChange: (on: boolean) => {
          this.settingsStore.setMarkAsReadOnScroll(on);
          this.settings.markAsReadOnScroll = on;
        }
      })
      ToggleRow({
        title: $r('app.string.show_thumbnails'), isOn: this.settings.showThumbnails, eid: 'settings_show_thumbnails',
        onChange: (on: boolean) => {
          this.settingsStore.setShowThumbnails(on);
          this.settings.showThumbnails = on;
        }
      })
      ToggleRow({
        title: $r('app.string.show_reading_time'), isOn: this.settings.showReadingTime, eid: 'settings_show_reading_time',
        onChange: (on: boolean) => {
          this.settingsStore.setShowReadingTime(on);
          this.settings.showReadingTime = on;
        }
      })
      ToggleRow({
        title: $r('app.string.show_fab'), isOn: this.settings.showFab, eid: 'settings_show_fab',
        onChange: (on: boolean) => {
          this.settingsStore.setShowFab(on);
          this.settings.showFab = on;
        }
      })

      SectionHeader({ title: $r('app.string.reader_settings') })
      ListRow({
        title: $r('app.string.open_item_by_default_with'), value: this.itemOpenerName(), chevron: true,
        eid: 'settings_item_opener', valueId: 'settings_item_opener_value',
        onTap: () => {
          this.picker = PICKER_ITEM_OPENER;
        }
      })
      ListRow({
        title: $r('app.string.open_links_with'), value: this.linkOpenerName(), chevron: true,
        eid: 'settings_link_opener', valueId: 'settings_link_opener_value',
        onTap: () => {
          this.picker = PICKER_LINK_OPENER;
        }
      })
      ToggleRow({
        title: $r('app.string.use_in_app_audio_player'),
        subtitle: $r('app.string.use_in_app_audio_player_description'),
        isOn: this.settings.useInAppAudioPlayer, eid: 'settings_audio_player',
        onChange: (on: boolean) => {
          this.settingsStore.setUseInAppAudioPlayer(on);
          this.settings.useInAppAudioPlayer = on;
        }
      })
      ToggleRow({
        title: $r('app.string.open_browser_in_split_screen'), isOn: this.settings.openAdjacent, eid: 'settings_open_adjacent',
        onChange: (on: boolean) => {
          this.settingsStore.setOpenAdjacent(on);
          this.settings.openAdjacent = on;
        }
      })
      ToggleRow({
        title: $r('app.string.pref_paging_mode_title'),
        subtitle: $r('app.string.pref_paging_mode_description'),
        isOn: this.settings.pagingMode, eid: 'settings_paging_mode',
        onChange: (on: boolean) => {
          this.settingsStore.setPagingMode(on);
          this.settings.pagingMode = on;
        }
      })
      ToggleRow({
        title: $r('app.string.justify_article_text'),
        subtitle: $r('app.string.justify_article_text_description'),
        isOn: this.settings.justifyText, eid: 'settings_justify_text',
        onChange: (on: boolean) => {
          this.settingsStore.setJustifyText(on);
          this.settings.justifyText = on;
        }
      })

      SectionHeader({ title: $r('app.string.image_loading') })
      ToggleRow({
        title: $r('app.string.only_on_wifi'), isOn: this.settings.loadImageOnlyOnWifi, eid: 'settings_image_wifi',
        onChange: (on: boolean) => {
          this.settingsStore.setLoadImageOnlyOnWifi(on);
          this.settings.loadImageOnlyOnWifi = on;
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Space.l, right: Space.l, bottom: Space.xl })
  }

  private addFilter(): void {
    const pattern: string = this.filterInput.trim();
    if (pattern === '') {
      return;
    }
    this.store.addBlocklistRule(pattern).then(() => {
      this.filterInput = '';
      this.load();
    }).catch((e: Object) => {
      hilog.warn(0x0001, TAG, 'adding a filter failed: %{public}s', JSON.stringify(e));
      this.errorShown = true;
    });
  }

  private removeFilter(pattern: string): void {
    this.store.removeBlocklistRule(pattern).then(() => {
      this.load();
    }).catch((e: Object) => {
      hilog.warn(0x0001, TAG, 'removing a filter failed: %{public}s', JSON.stringify(e));
      this.errorShown = true;
    });
  }

  /** Re-marks every article against the blocklist after the apply-to rules changed. */
  private reapplyBlocklist(): void {
    this.store.applyBlocklist().catch((e: Object) => {
      hilog.warn(0x0001, TAG, 'applying the blocklist failed: %{public}s', JSON.stringify(e));
      this.errorShown = true;
    });
  }

  /**
   * The notification row's second line, as the original shows it: the permission hint while notifications cannot
   * arrive (the permission is off, or no feed is set to notify), else the titles of the feeds that are set to
   * notify (at most three, as the original).
   */
  private notifySubtitle(): ResourceStr {
    const names: string[] = [];
    for (const f of this.notifyFeeds) {
      if (f.notify) {
        names.push(f.title);
      }
    }
    if (!this.notificationsOn || names.length === 0) {
      return $r('app.string.explanation_permission_notifications');
    }
    const shown: string = names.slice(0, 3).join(', ');
    return names.length > 3 ? shown + '\u2026' : shown;
  }

  /**
   * Opens the per-feed notification choice. When notifications are not enabled the app asks for them first,
   * where the original requests POST_NOTIFICATIONS; the choice is then shown either way, so it can be made
   * before the permission is granted.
   */
  private openNotifications(): void {
    if (notificationsEnabled()) {
      this.notificationsOn = true;
      this.notifyShown = true;
      return;
    }
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    requestNotifications(ctx).then((on: boolean) => {
      this.notificationsOn = on;
      this.notifyShown = true;
    }).catch((e: Object) => {
      hilog.warn(0x0001, TAG, 'requesting notifications failed: %{public}s', JSON.stringify(e));
      this.notifyShown = true;
    });
  }

  /** Turns one feed's new-article notifications on or off and keeps the choice. */
  private toggleFeedNotify(feedId: string, on: boolean): void {
    for (const f of this.notifyFeeds) {
      if (f.id === feedId) {
        f.notify = on;
      }
    }
    this.store.setFeedNotify(feedId, on).catch((e: Object) => {
      hilog.warn(0x0001, TAG, 'saving the notify choice failed: %{public}s', JSON.stringify(e));
      this.errorShown = true;
    });
  }

  /** The blocklist dialog: what the filters do, the example, the filters with a delete each, and a field to add one. */
  @Builder
  filtersDialog() {
    Column({ space: Space.m }) {
      Text($r('app.string.block_list_description'))
        .fontSize(Type.secondary)
        .fontColor(AppColors.textSecondary)
        .width('100%')
      Text($r('app.string.block_list_example'))
        .fontSize(Type.secondary)
        .fontColor(AppColors.textTertiary)
        .width('100%')
      ForEach(this.filters, (pattern: string, i: number) => {
        Row({ space: Space.m }) {
          Text(pattern)
            .fontSize(Type.body)
            .fontColor(AppColors.textPrimary)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          IconButton({
            symbol: Icons.delete, label: $r('app.string.remove'), eid: 'filter_delete_' + i,
            onTap: () => {
              this.removeFilter(pattern);
            }
          })
        }
        .width('100%')
        .constraintSize({ minHeight: Size.row })
      }, (pattern: string, i: number) => i + '_' + pattern)
      TextField({
        text: this.filterInput, eid: 'filter_input',
        onChange: (v: string) => {
          this.filterInput = v;
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** The per-feed notification choice, as the original's FeedNotificationsDialog: one feed per row, with a switch. */
  @Builder
  notifyDialog() {
    Column({ space: Space.s }) {
      ForEach(this.notifyFeeds, (feed: Feed, i: number) => {
        ToggleRow({
          title: feed.title,
          isOn: feed.notify,
          eid: 'notify_feed_' + i,
          onChange: (on: boolean) => {
            this.toggleFeedNotify(feed.id, on);
          }
        })
      }, (feed: Feed, i: number) => i + '_' + feed.id)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: $r('app.string.title_Settings'),
            backId: 'nav_back',
            onBack: () => {
              this.pathStack.pop();
            }
          })
          Scroll() {
            this.groupCard();
          }
          .id('settings_list')
          .layoutWeight(1)
          .width('100%')
          .align(Alignment.Top)
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .height('100%')

        BottomSheet({
          shown: this.picker !== PICKER_NONE,
          title: this.pickerTitle(),
          eid: 'settings_picker',
          onClose: () => {
            this.closePicker();
          },
          content: () => {
            this.pickerContent();
          }
        })

        ContentDialog({
          shown: this.filtersShown,
          title: $r('app.string.block_list'),
          confirmLabel: $r('app.string.add_item'),
          confirmEnabled: this.filterInput.trim() !== '',
          confirmId: 'filter_add',
          showCancel: false,
          eid: 'filter_dialog',
          onConfirm: () => {
            this.addFilter();
          },
          onClose: () => {
            this.filtersShown = false;
          },
          content: () => {
            this.filtersDialog();
          }
        })

        ContentDialog({
          shown: this.notifyShown,
          title: $r('app.string.notify_for_new_items'),
          confirmLabel: $r('app.string.kit_ok'),
          confirmId: 'notify_ok',
          showCancel: false,
          eid: 'notify_dialog',
          onConfirm: () => {
            this.notifyShown = false;
            this.load();
          },
          onClose: () => {
            this.notifyShown = false;
          },
          content: () => {
            this.notifyDialog();
          }
        })

        if (this.errorShown) {
          Snackbar({
            message: $r('app.string.error'),
            actionLabel: $r('app.string.kit_ok'),
            eid: 'settings_error',
            actionId: 'settings_error_dismiss',
            lifted: false,
            onAction: () => {
              this.errorShown = false;
            }
          })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .backgroundColor(AppColors.background)
    .id('page_Settings')
    .onShown(() => {
      this.load();
    })
  }
}
