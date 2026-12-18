// Screen "TextSettings": the reader's article text. The font family (Roboto or the system's) and a text scale
// from 1x to 2x, then a preview shown with the chosen font, weight (bold) and slant (italic). Every choice is
// saved as it is made; the reader's article body takes the same text scale, font and justification.
// Keep the root id 'page_TextSettings', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. Overlay parts go last in the Stack.
import { AppColors, Radius, Size, Space, Type } from '../theme/Theme';
import { AppBar, BottomSheet, ChoiceRow, ListRow, SectionHeader } from '../kit/Kit';
import { FeederSettings, FONT_ROBOTO, FONT_SYSTEM, SettingsStore } from '../model/SettingsStore';

const PICKER_NONE = '';

@ComponentV2
export struct TextSettingsPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local settings: FeederSettings = new FeederSettings();
  @Local picker: string = PICKER_NONE;
  @Local previewBold: boolean = false;
  @Local previewItalic: boolean = false;
  private settingsStore: SettingsStore = SettingsStore.getInstance();

  aboutToAppear(): void {
    this.load();
  }

  private load(): void {
    this.settings = this.settingsStore.get();
  }

  private fontName(): ResourceStr {
    return this.settings.font === FONT_SYSTEM ? $r('app.string.system_default') : $r('app.string.font_roboto');
  }

  private previewSize(): number {
    return 16 * this.settings.textScale;
  }

  @Builder
  fontPicker() {
    Column({ space: Space.s }) {
      ChoiceRow({
        title: $r('app.string.font_roboto'), selected: this.settings.font === FONT_ROBOTO, eid: 'text_font_0',
        onTap: () => {
          this.settingsStore.setFont(FONT_ROBOTO);
          this.closePicker();
        }
      })
      ChoiceRow({
        title: $r('app.string.system_default'), selected: this.settings.font === FONT_SYSTEM, eid: 'text_font_1',
        onTap: () => {
          this.settingsStore.setFont(FONT_SYSTEM);
          this.closePicker();
        }
      })
    }
    .width('100%')
  }

  private closePicker(): void {
    this.picker = PICKER_NONE;
    this.load();
  }

  @Builder
  previewText(text: ResourceStr) {
    Text(text)
      .fontSize(this.previewSize())
      .fontWeight(this.previewBold ? FontWeight.Bold : FontWeight.Normal)
      .fontStyle(this.previewItalic ? FontStyle.Italic : FontStyle.Normal)
      .fontColor(AppColors.textPrimary)
      .width('100%')
      .padding(Space.xs)
  }

  @Builder
  previewContent() {
    Column({ space: Space.xs }) {
      this.previewText($r('app.string.text_preview_latin'))
      this.previewText($r('app.string.text_preview_cyrillic'))
      this.previewText($r('app.string.text_preview_greek'))
      this.previewText($r('app.string.text_preview_arabic'))
      this.previewText($r('app.string.text_preview_hebrew'))
      this.previewText($r('app.string.text_preview_hindi'))
      this.previewText($r('app.string.text_preview_chinese'))
      this.previewText($r('app.string.text_preview_japanese'))
      this.previewText($r('app.string.text_preview_korean'))
      this.previewText($r('app.string.text_preview_thai'))
    }
    .id('text_preview')
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.s })
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.l)
  }

  @Builder
  content() {
    Column({ space: Space.s }) {
      ListRow({
        title: $r('app.string.font'), value: this.fontName(), chevron: true,
        eid: 'text_font_row', valueId: 'text_font_value',
        onTap: () => {
          this.picker = 'font';
        }
      })

      SectionHeader({ title: $r('app.string.text_scale') })
      Row({ space: Space.m }) {
        Text('A')
          .fontSize(Type.body)
          .fontColor(AppColors.textSecondary)
        Slider({
          value: this.settings.textScale,
          min: 1,
          max: 2,
          step: 0.1,
          style: SliderStyle.OutSet
        })
          .id('text_scale')
          .layoutWeight(1)
          .selectedColor(AppColors.brand)
          .trackColor(AppColors.field)
          .onChange((value: number, mode: SliderChangeMode) => {
            this.settings.textScale = Math.round(value * 10) / 10;
            if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
              this.settingsStore.setTextScale(this.settings.textScale);
            }
          })
        Text('A')
          .fontSize(Type.display)
          .fontColor(AppColors.textSecondary)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: Space.l, right: Space.l })

      SectionHeader({ title: $r('app.string.text_preview') })
      Row({ space: Space.s }) {
        PreviewToggle({
          label: $r('app.string.bold'), selected: this.previewBold, eid: 'text_bold',
          onTap: () => {
            this.previewBold = !this.previewBold;
          }
        })
        PreviewToggle({
          label: $r('app.string.italic'), selected: this.previewItalic, eid: 'text_italic',
          onTap: () => {
            this.previewItalic = !this.previewItalic;
          }
        })
      }
      .width('100%')
      .padding({ left: Space.l, right: Space.l })

      this.previewContent()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Space.l, right: Space.l, bottom: Space.xxl })
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: $r('app.string.title_TextSettings'),
            backId: 'nav_back',
            onBack: () => {
              this.pathStack.pop();
            }
          })
          Scroll() {
            this.content();
          }
          .layoutWeight(1)
          .width('100%')
          .align(Alignment.Top)
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .height('100%')

        BottomSheet({
          shown: this.picker !== PICKER_NONE,
          title: $r('app.string.font'),
          eid: 'text_font_picker',
          onClose: () => {
            this.closePicker();
          },
          content: () => {
            this.fontPicker();
          }
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .backgroundColor(AppColors.background)
    .id('page_TextSettings')
    .onShown(() => {
      this.load();
    })
  }
}

/** One of the preview's two style toggles: bold or italic. */
@ComponentV2
struct PreviewToggle {
  @Param label: ResourceStr = '';
  @Param selected: boolean = false;
  @Param eid: string = '';
  @Event onTap: () => void = () => {
  };

  build() {
    Text(this.label)
      .fontSize(Type.body)
      .fontWeight(this.selected ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(this.selected ? AppColors.onBrand : AppColors.textPrimary)
      .textAlign(TextAlign.Center)
      .layoutWeight(1)
      .height(Size.button)
      .borderRadius(Radius.pill)
      .backgroundColor(this.selected ? AppColors.brand : AppColors.field)
      .id(this.eid)
      .onClick(() => {
        this.onTap();
      })
  }
}
