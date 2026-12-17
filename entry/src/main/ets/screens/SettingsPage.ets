// Screen "Settings": Feeder's reading settings, in the original's order and with its labels: the article list
// (style, max lines, titles only, swipe, mark read on scroll, thumbnails, reading time, the floating button),
// the reader (what articles and links open with, the in-app audio player, the adjacent article, paging and
// justification), image loading (Wi-Fi only) and the way to the text settings. A setting is written as it is
// changed, so it survives a restart. Slice 4 adds the theme, sync, sort/limits and blocklist groups here.
// Keep the root id 'page_Settings', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. Overlay parts go last in the Stack.
import { AppColors, Space } from '../theme/Theme';
import { AppBar, BottomSheet, ChoiceRow, ListRow, SectionHeader, ToggleRow } from '../kit/Kit';
import {
  FEED_ITEM_STYLE_CARD, FEED_ITEM_STYLE_COMPACT, FEED_ITEM_STYLE_COMPACT_CARD, FEED_ITEM_STYLE_SUPER_COMPACT,
  FeederSettings, FONT_SYSTEM, ITEM_OPENER_BROWSER, ITEM_OPENER_CUSTOM_TAB, ITEM_OPENER_READER,
  LINK_OPENER_BROWSER, LINK_OPENER_CUSTOM_TAB, SettingsStore, SWIPE_DISABLED, SWIPE_FROM_ANYWHERE, SWIPE_ONLY_FROM_END
} from '../model/SettingsStore';

const PICKER_NONE = '';
const PICKER_STYLE = 'style';
const PICKER_MAX_LINES = 'maxLines';
const PICKER_SWIPE = 'swipe';
const PICKER_ITEM_OPENER = 'itemOpener';
const PICKER_LINK_OPENER = 'linkOpener';

@ComponentV2
export struct SettingsPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local settings: FeederSettings = new FeederSettings();
  @Local picker: string = PICKER_NONE;
  private settingsStore: SettingsStore = SettingsStore.getInstance();

  aboutToAppear(): void {
    this.load();
  }

  private load(): void {
    this.settings = this.settingsStore.get();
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

      SectionHeader({ title: $r('app.string.article_list_settings') })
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
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .id('page_Settings')
    .onShown(() => {
      this.load();
    })
  }
}
