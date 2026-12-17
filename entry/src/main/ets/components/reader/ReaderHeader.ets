// The reader's native header, above the HTML body: the article title, the feed it is from, the author and date,
// the Save article chip, the Mark as unread chip and the estimated reading time. It is fixed; only the body below
// it scrolls (in the Web view). Elements the spec names keep their ids: article_title, article_byline,
// reading_time, reader_save, mark_unread. Each value's Text keeps a min height so it stays in the layout dump
// while it is still empty.
import { AppColors, Size, Space, Type } from '../../theme/Theme';
import { Icons } from '../../kit/Kit';
import { ReaderChip } from './ReaderChip';

@ComponentV2
export struct ReaderHeader {
  @Param title: string = '';
  @Param feedName: string = '';
  @Param byline: ResourceStr = '';
  @Param readingTime: ResourceStr = '';
  @Param saved: boolean = false;
  @Param unread: boolean = false;
  @Event onToggleSave: () => void = () => {
  };
  @Event onMarkUnread: () => void = () => {
  };

  build() {
    Column({ space: Space.s }) {
      Text(this.title)
        .id('article_title')
        .fontSize(Type.display)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.textPrimary)
        .width('100%')
        .constraintSize({ minHeight: 24 })
      Text(this.feedName)
        .fontSize(Type.body)
        .fontColor(AppColors.textPrimary)
        .decoration({ type: TextDecorationType.Underline })
        .width('100%')
        .constraintSize({ minHeight: 24 })
      Text(this.byline)
        .id('article_byline')
        .fontSize(Type.body)
        .fontColor(AppColors.textSecondary)
        .width('100%')
        .constraintSize({ minHeight: 24 })
      Row({ space: Space.s }) {
        ReaderChip({
          label: this.saved ? $r('app.string.saved_adjective') : $r('app.string.save_article'),
          symbol: this.saved ? Icons.bookmarkFilled : Icons.bookmark,
          selected: this.saved,
          eid: 'reader_save',
          onTap: () => {
            this.onToggleSave();
          }
        })
        if (!this.unread) {
          ReaderChip({
            label: $r('app.string.mark_as_unread'),
            symbol: Icons.hidden,
            eid: 'mark_unread',
            onTap: () => {
              this.onMarkUnread();
            }
          })
        }
      }
      .width('100%')
      Row({ space: Space.xs }) {
        SymbolGlyph(Icons.timer)
          .fontSize(Size.icon)
          .fontColor([AppColors.textSecondary])
        Text(this.readingTime)
          .id('reading_time')
          .fontSize(Type.body)
          .fontColor(AppColors.textSecondary)
          .layoutWeight(1)
          .constraintSize({ minHeight: 24 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Space.l, right: Space.l, top: Space.m, bottom: Space.m })
  }
}
