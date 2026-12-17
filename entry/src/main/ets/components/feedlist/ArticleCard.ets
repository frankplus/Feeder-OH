// One article in the list: the feed's image (when it has one), the title with an unread dot, the summary, and a
// line with the feed's name and the date. Feeder's FeedItemCard. The whole card is the tap target.
import { AppColors, Radius, Space, Type } from '../../theme/Theme';

@ComponentV2
export struct ArticleCard {
  @Param eid: string = '';
  @Param titleId: string = '';
  @Param unreadId: string = '';
  @Param title: string = '';
  @Param summary: string = '';
  @Param image: string = '';
  @Param feedName: string = '';
  @Param date: string = '';
  @Param unread: boolean = false;
  @Event onTap: () => void = () => {
  };

  build() {
    Column() {
      if (this.image !== '') {
        Image(this.image)
          .width('100%')
          .height(170)
          .objectFit(ImageFit.Cover)
          .borderRadius({ topLeft: Radius.l, topRight: Radius.l })
          .alt($r('app.string.article_image'))
      }
      Column({ space: Space.s }) {
        Row() {
          Text(this.title)
            .fontSize(Type.body)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
            .id(this.titleId)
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

        if (this.summary !== '') {
          Text(this.summary)
            .fontSize(Type.body)
            .fontColor(AppColors.textSecondary)
            .maxLines(3)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
        }

        Row() {
          Text(this.feedName)
            .fontSize(Type.secondary)
            .fontColor(AppColors.textTertiary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          Text(this.date)
            .fontSize(Type.secondary)
            .fontColor(AppColors.textTertiary)
        }
        .width('100%')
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
