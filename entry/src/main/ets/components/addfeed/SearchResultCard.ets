// One feed a search found, shown on AddFeed: the feed's title, its description and its URL, in a card. Feeder's
// SearchResultView. The card is data the flow reads (id=result_card_<n>), not a tap target: the feed is saved from
// the form below it.
import { AppColors, Radius, Space, Type } from '../../theme/Theme';

@ComponentV2
export struct SearchResultCard {
  @Param eid: string = '';
  @Param title: string = '';
  @Param description: string = '';
  @Param url: string = '';

  build() {
    Column({ space: Space.xs }) {
      Text(this.title)
        .fontSize(Type.subtitle)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textPrimary)
        .width('100%')
        .constraintSize({ minHeight: 24 })
      if (this.description !== '') {
        Text(this.description)
          .fontSize(Type.body)
          .fontColor(AppColors.textSecondary)
          .width('100%')
      }
      Text(this.url)
        .fontSize(Type.secondary)
        .fontColor(AppColors.textTertiary)
        .width('100%')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.l)
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.l)
    .id(this.eid)
  }
}
