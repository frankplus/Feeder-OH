// One article in the list: Feeder's FeedItemCard and its four styles (Card, Compact Card, Compact, Super compact).
// The card's display follows the reading settings: whether the image is shown, how many lines the title keeps,
// whether only the title is shown, and whether the estimated reading time is under the byline. A saved article
// carries a bookmark. The whole card is the tap target.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';
import { Icons } from '../../kit/Kit';
import { FEED_ITEM_STYLE_CARD, FEED_ITEM_STYLE_COMPACT, FEED_ITEM_STYLE_COMPACT_CARD, FEED_ITEM_STYLE_SUPER_COMPACT } from '../../model/SettingsStore';

@ComponentV2
export struct ArticleCard {
  @Param eid: string = '';
  @Param titleId: string = '';
  @Param unreadId: string = '';
  @Param imageId: string = '';
  @Param title: string = '';
  @Param summary: string = '';
  @Param image: string = '';
  @Param feedName: string = '';
  @Param date: string = '';
  @Param readingTime: string = '';
  @Param unread: boolean = false;
  @Param bookmarked: boolean = false;
  @Param style: string = FEED_ITEM_STYLE_CARD;
  @Param showThumbnail: boolean = true;
  @Param maxLines: number = 2;
  @Param showOnlyTitle: boolean = false;
  @Param showReadingTime: boolean = false;
  @Event onTap: () => void = () => {
  };

  private titleLines(): number {
    if (this.showOnlyTitle) {
      return 1;
    }
    return this.maxLines > 0 ? this.maxLines : 1;
  }

  @Builder
  titleRow() {
    Row() {
      Text(this.title)
        .fontSize(Type.body)
        .fontWeight(this.unread ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(AppColors.textPrimary)
        .maxLines(this.titleLines())
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .id(this.titleId)
      if (this.bookmarked) {
        SymbolGlyph(Icons.bookmarkFilled)
          .fontSize(Size.icon)
          .fontColor([AppColors.brand])
          .margin({ left: Space.s })
      }
      if (this.unread) {
        Text('•')
          .fontSize(Type.body)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.brand)
          .margin({ left: Space.s })
          .id(this.unreadId)
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  summaryText() {
    if (!this.showOnlyTitle && this.summary !== '') {
      Text(this.summary)
        .fontSize(Type.body)
        .fontColor(AppColors.textSecondary)
        .maxLines(this.maxLines > 0 ? this.maxLines : 2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
    }
  }

  @Builder
  metaRow() {
    Row() {
      Text(this.feedName)
        .fontSize(Type.secondary)
        .fontColor(AppColors.textTertiary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      if (this.showReadingTime && this.readingTime !== '') {
        Text(this.readingTime)
          .fontSize(Type.secondary)
          .fontColor(AppColors.textTertiary)
          .margin({ right: Space.s })
      }
      Text(this.date)
        .fontSize(Type.secondary)
        .fontColor(AppColors.textTertiary)
    }
    .width('100%')
  }

  @Builder
  thumbnail(width: Length) {
    Image(this.image)
      .width(width)
      .height(72)
      .objectFit(ImageFit.Cover)
      .borderRadius(Radius.s)
      .alt($r('app.string.article_image'))
      .id(this.imageId)
  }

  build() {
    if (this.style === FEED_ITEM_STYLE_COMPACT || this.style === FEED_ITEM_STYLE_SUPER_COMPACT) {
      Row({ space: Space.m }) {
        Column({ space: Space.xs }) {
          this.titleRow()
          this.metaRow()
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        if (this.style === FEED_ITEM_STYLE_COMPACT && this.showThumbnail && this.image !== '') {
          this.thumbnail(64)
        }
      }
      .width('100%')
      .padding(this.style === FEED_ITEM_STYLE_SUPER_COMPACT
        ? { left: Space.l, right: Space.l, top: Space.s, bottom: Space.s }
        : { left: Space.l, right: Space.l, top: Space.m, bottom: Space.m })
      .id(this.eid)
      .onClick(() => {
        this.onTap();
      })
    } else {
      Column() {
        if (this.showThumbnail && this.image !== '') {
          Image(this.image)
            .width('100%')
            .height(this.style === FEED_ITEM_STYLE_COMPACT_CARD ? 120 : 170)
            .objectFit(ImageFit.Cover)
            .borderRadius({ topLeft: Radius.l, topRight: Radius.l })
            .alt($r('app.string.article_image'))
            .id(this.imageId)
        }
        Column({ space: Space.s }) {
          this.titleRow()
          this.summaryText()
          this.metaRow()
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding(Space.l)
      }
      .width('100%')
      .backgroundColor(AppColors.surface)
      .borderRadius(Radius.l)
      .id(this.eid)
      .onClick(() => {
        this.onTap();
      })
    }
  }
}
