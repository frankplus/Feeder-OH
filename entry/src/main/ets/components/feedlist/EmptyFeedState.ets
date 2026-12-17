// The home screen before any feed has articles: Feeder's "Nothing to read here" with the two things a user can
// do about it. The kit's EmptyState has no room for actions, so this is the same layout with two text buttons.
import { AppColors, Size, Space, Type } from '../../theme/Theme';
import { Icons, TextButton } from '../../kit/Kit';

@ComponentV2
export struct EmptyFeedState {
  @Event onOpenFeed: () => void = () => {
  };
  @Event onAddFeed: () => void = () => {
  };

  build() {
    Column({ space: Space.s }) {
      SymbolGlyph(Icons.document)
        .fontSize(Size.icon * 2)
        .fontColor([AppColors.iconSecondary])
        .margin({ bottom: Space.s })
      Text($r('app.string.empty_feed_top'))
        .id('empty_state')
        .fontSize(Type.subtitle)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textPrimary)
        .textAlign(TextAlign.Center)
      TextButton({
        label: $r('app.string.empty_feed_open'),
        eid: 'empty_open',
        onTap: () => {
          this.onOpenFeed();
        }
      })
      TextButton({
        label: $r('app.string.empty_feed_add'),
        eid: 'empty_add',
        onTap: () => {
          this.onAddFeed();
        }
      })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .padding(Space.xxl)
  }
}
