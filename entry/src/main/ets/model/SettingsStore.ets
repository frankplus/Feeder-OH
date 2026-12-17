// The app's settings, kept in one preferences file under the original's PREF_* keys (archmodel/SettingsStore.kt).
// A single cached object is read synchronously by the screens; every change writes the key and flushes, so a
// setting survives a restart. Slice 3 owns the reading settings (article list, reader, text, images); slice 4
// adds the theme, sync, sort/limits and blocklist keys to the same store.
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { sharedPreferences } from './Prefs';

const TAG = 'SettingsStore';

// The original's PREF_* keys, verbatim.
const PREF_FEED_ITEM_STYLE = 'pref_feed_item_style';
const PREF_IMG_SHOW_THUMBNAILS = 'pref_img_show_thumbnails';
const PREF_IMG_ONLY_WIFI = 'pref_img_only_wifi';
const PREF_MAX_LINES = 'pref_max_lines';
const PREF_LIST_SHOW_ONLY_TITLES = 'prefs_list_show_only_titles';
const PREF_LIST_SHOW_READING_TIME = 'pref_show_reading_time';
const PREF_IS_MARK_AS_READ_ON_SCROLL = 'pref_is_mark_as_read_on_scroll';
const PREF_SHOW_FAB = 'pref_show_fab';
const PREF_PAGING_MODE = 'pref_paging_mode';
const PREF_SWIPE_AS_READ = 'pref_swipe_as_read';
const PREF_SHOW_TITLE_UNREAD_COUNT = 'pref_show_title_unread_count';
const PREF_TEXT_SCALE = 'pref_body_text_scale';
const PREF_FONT = 'pref_font';
const PREF_JUSTIFY_TEXT = 'pref_justify_text';
const PREF_DEFAULT_OPEN_ITEM_WITH = 'pref_default_open_item_with';
const PREF_OPEN_LINKS_WITH = 'pref_open_links_with';
const PREF_OPEN_ADJACENT = 'pref_open_adjacent';
const PREF_USE_IN_APP_AUDIO_PLAYER = 'pref_use_in_app_audio_player';

// The values of the choices, as the original names them (FeedItemStyle, SwipeAsRead, ItemOpener, LinkOpener).
export const FEED_ITEM_STYLE_CARD = 'CARD';
export const FEED_ITEM_STYLE_COMPACT_CARD = 'COMPACT_CARD';
export const FEED_ITEM_STYLE_COMPACT = 'COMPACT';
export const FEED_ITEM_STYLE_SUPER_COMPACT = 'SUPER_COMPACT';

export const SWIPE_DISABLED = 'DISABLED';
export const SWIPE_ONLY_FROM_END = 'ONLY_FROM_END';
export const SWIPE_FROM_ANYWHERE = 'FROM_ANYWHERE';

export const FONT_ROBOTO = 'Roboto';
export const FONT_SYSTEM = 'System default';

export const ITEM_OPENER_READER = '0';
export const ITEM_OPENER_CUSTOM_TAB = '3';
export const ITEM_OPENER_BROWSER = '2';

export const LINK_OPENER_CUSTOM_TAB = '3';
export const LINK_OPENER_BROWSER = '2';

function oneOf(value: string, allowed: string[], fallback: string): string {
  return allowed.indexOf(value) >= 0 ? value : fallback;
}

/** The settings as the screens read them. */
export class FeederSettings {
  feedItemStyle: string = FEED_ITEM_STYLE_CARD;
  showThumbnails: boolean = true;
  loadImageOnlyOnWifi: boolean = false;
  maxLines: number = 2;
  showOnlyTitles: boolean = false;
  showReadingTime: boolean = false;
  markAsReadOnScroll: boolean = false;
  showFab: boolean = true;
  pagingMode: boolean = false;
  swipeAsRead: string = SWIPE_ONLY_FROM_END;
  showTitleUnreadCount: boolean = false;
  textScale: number = 1;
  font: string = FONT_ROBOTO;
  justifyText: boolean = false;
  itemOpener: string = ITEM_OPENER_READER;
  linkOpener: string = LINK_OPENER_CUSTOM_TAB;
  openAdjacent: boolean = true;
  useInAppAudioPlayer: boolean = true;

  copy(): FeederSettings {
    const c = new FeederSettings();
    c.feedItemStyle = this.feedItemStyle;
    c.showThumbnails = this.showThumbnails;
    c.loadImageOnlyOnWifi = this.loadImageOnlyOnWifi;
    c.maxLines = this.maxLines;
    c.showOnlyTitles = this.showOnlyTitles;
    c.showReadingTime = this.showReadingTime;
    c.markAsReadOnScroll = this.markAsReadOnScroll;
    c.showFab = this.showFab;
    c.pagingMode = this.pagingMode;
    c.swipeAsRead = this.swipeAsRead;
    c.showTitleUnreadCount = this.showTitleUnreadCount;
    c.textScale = this.textScale;
    c.font = this.font;
    c.justifyText = this.justifyText;
    c.itemOpener = this.itemOpener;
    c.linkOpener = this.linkOpener;
    c.openAdjacent = this.openAdjacent;
    c.useInAppAudioPlayer = this.useInAppAudioPlayer;
    return c;
  }
}

export class SettingsStore {
  private static instance: SettingsStore | null = null;
  private prefs: preferences.Preferences | null = null;
  private settings: FeederSettings = new FeederSettings();

  static getInstance(): SettingsStore {
    if (SettingsStore.instance === null) {
      SettingsStore.instance = new SettingsStore();
    }
    return SettingsStore.instance;
  }

  /** Opens the preferences file and reads every setting once. Safe to call more than once. */
  init(context: common.Context): void {
    if (this.prefs !== null) {
      return;
    }
    try {
      this.prefs = sharedPreferences(context);
      this.readAll();
    } catch (e) {
      hilog.error(0x0001, TAG, 'open failed: %{public}s', JSON.stringify(e));
    }
  }

  private readAll(): void {
    const p = this.prefs;
    if (p === null) {
      return;
    }
    const s = new FeederSettings();
    try {
      s.feedItemStyle = oneOf(
        p.getSync(PREF_FEED_ITEM_STYLE, FEED_ITEM_STYLE_CARD) as string,
        [FEED_ITEM_STYLE_CARD, FEED_ITEM_STYLE_COMPACT_CARD, FEED_ITEM_STYLE_COMPACT, FEED_ITEM_STYLE_SUPER_COMPACT],
        FEED_ITEM_STYLE_CARD);
      s.showThumbnails = p.getSync(PREF_IMG_SHOW_THUMBNAILS, true) as boolean;
      s.loadImageOnlyOnWifi = p.getSync(PREF_IMG_ONLY_WIFI, false) as boolean;
      s.maxLines = p.getSync(PREF_MAX_LINES, 2) as number;
      s.showOnlyTitles = p.getSync(PREF_LIST_SHOW_ONLY_TITLES, false) as boolean;
      s.showReadingTime = p.getSync(PREF_LIST_SHOW_READING_TIME, false) as boolean;
      s.markAsReadOnScroll = p.getSync(PREF_IS_MARK_AS_READ_ON_SCROLL, false) as boolean;
      s.showFab = p.getSync(PREF_SHOW_FAB, true) as boolean;
      s.pagingMode = p.getSync(PREF_PAGING_MODE, false) as boolean;
      s.swipeAsRead = oneOf(
        p.getSync(PREF_SWIPE_AS_READ, SWIPE_ONLY_FROM_END) as string,
        [SWIPE_DISABLED, SWIPE_ONLY_FROM_END, SWIPE_FROM_ANYWHERE],
        SWIPE_ONLY_FROM_END);
      s.showTitleUnreadCount = p.getSync(PREF_SHOW_TITLE_UNREAD_COUNT, false) as boolean;
      s.textScale = p.getSync(PREF_TEXT_SCALE, 1) as number;
      s.font = p.getSync(PREF_FONT, FONT_ROBOTO) as string;
      s.justifyText = p.getSync(PREF_JUSTIFY_TEXT, false) as boolean;
      s.itemOpener = oneOf(
        p.getSync(PREF_DEFAULT_OPEN_ITEM_WITH, ITEM_OPENER_READER) as string,
        [ITEM_OPENER_READER, ITEM_OPENER_CUSTOM_TAB, ITEM_OPENER_BROWSER],
        ITEM_OPENER_READER);
      s.linkOpener = oneOf(
        p.getSync(PREF_OPEN_LINKS_WITH, LINK_OPENER_CUSTOM_TAB) as string,
        [LINK_OPENER_CUSTOM_TAB, LINK_OPENER_BROWSER],
        LINK_OPENER_CUSTOM_TAB);
      s.openAdjacent = p.getSync(PREF_OPEN_ADJACENT, true) as boolean;
      s.useInAppAudioPlayer = p.getSync(PREF_USE_IN_APP_AUDIO_PLAYER, true) as boolean;
      this.settings = s;
    } catch (e) {
      hilog.error(0x0001, TAG, 'read failed: %{public}s', JSON.stringify(e));
    }
  }

  /** The settings as they are now. A fresh copy each time, so a screen that binds it re-renders when a
   *  setting changes (a plain class is not observed: handing back the same object would leave the row stale). */
  get(): FeederSettings {
    return this.settings.copy();
  }

  private write(key: string, value: preferences.ValueType): void {
    const p = this.prefs;
    if (p === null) {
      return;
    }
    try {
      p.putSync(key, value);
      p.flush();
    } catch (e) {
      hilog.error(0x0001, TAG, 'write failed: %{public}s', JSON.stringify(e));
    }
  }

  setFeedItemStyle(value: string): void {
    this.settings.feedItemStyle = value;
    this.write(PREF_FEED_ITEM_STYLE, value);
  }

  setShowThumbnails(value: boolean): void {
    this.settings.showThumbnails = value;
    this.write(PREF_IMG_SHOW_THUMBNAILS, value);
  }

  setLoadImageOnlyOnWifi(value: boolean): void {
    this.settings.loadImageOnlyOnWifi = value;
    this.write(PREF_IMG_ONLY_WIFI, value);
  }

  setMaxLines(value: number): void {
    if (value > 0) {
      this.settings.maxLines = value;
      this.write(PREF_MAX_LINES, value);
    }
  }

  setShowOnlyTitles(value: boolean): void {
    this.settings.showOnlyTitles = value;
    this.write(PREF_LIST_SHOW_ONLY_TITLES, value);
  }

  setShowReadingTime(value: boolean): void {
    this.settings.showReadingTime = value;
    this.write(PREF_LIST_SHOW_READING_TIME, value);
  }

  setMarkAsReadOnScroll(value: boolean): void {
    this.settings.markAsReadOnScroll = value;
    this.write(PREF_IS_MARK_AS_READ_ON_SCROLL, value);
  }

  setShowFab(value: boolean): void {
    this.settings.showFab = value;
    this.write(PREF_SHOW_FAB, value);
  }

  setPagingMode(value: boolean): void {
    this.settings.pagingMode = value;
    this.write(PREF_PAGING_MODE, value);
  }

  setSwipeAsRead(value: string): void {
    this.settings.swipeAsRead = value;
    this.write(PREF_SWIPE_AS_READ, value);
  }

  setShowTitleUnreadCount(value: boolean): void {
    this.settings.showTitleUnreadCount = value;
    this.write(PREF_SHOW_TITLE_UNREAD_COUNT, value);
  }

  setTextScale(value: number): void {
    this.settings.textScale = value;
    this.write(PREF_TEXT_SCALE, value);
  }

  setFont(value: string): void {
    this.settings.font = value;
    this.write(PREF_FONT, value);
  }

  setJustifyText(value: boolean): void {
    this.settings.justifyText = value;
    this.write(PREF_JUSTIFY_TEXT, value);
  }

  setItemOpener(value: string): void {
    this.settings.itemOpener = value;
    this.write(PREF_DEFAULT_OPEN_ITEM_WITH, value);
  }

  setLinkOpener(value: string): void {
    this.settings.linkOpener = value;
    this.write(PREF_OPEN_LINKS_WITH, value);
  }

  setOpenAdjacent(value: boolean): void {
    this.settings.openAdjacent = value;
    this.write(PREF_OPEN_ADJACENT, value);
  }

  setUseInAppAudioPlayer(value: boolean): void {
    this.settings.useInAppAudioPlayer = value;
    this.write(PREF_USE_IN_APP_AUDIO_PLAYER, value);
  }
}
