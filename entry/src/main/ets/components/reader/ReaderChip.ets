// A reader chip: the original's Save article / Mark as unread chips (Material's FilterChip and SuggestionChip).
// The kit has no chip, so it is this component: a rounded, tappable row with a symbol and a label. The selected
// state (a saved article) is tinted with the accent; an unselected one keeps a neutral outline.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';

@ComponentV2
export struct ReaderChip {
  @Param label: ResourceStr = '';
  @Param @Require symbol: Resource;
  @Param eid: string = '';
  @Param selected: boolean = false;
  @Event onTap: () => void = () => {
  };

  build() {
    Row({ space: Space.xs }) {
      SymbolGlyph(this.symbol)
        .fontSize(Size.icon)
        .fontColor([this.selected ? AppColors.brand : AppColors.icon])
      Text(this.label)
        .fontSize(Type.body)
        .fontColor(this.selected ? AppColors.brand : AppColors.textPrimary)
        .maxLines(1)
    }
    .height(Size.tap)
    .padding({ left: Space.m, right: Space.m })
    .borderRadius(Radius.pill)
    .border({ width: 1, color: this.selected ? AppColors.brand : AppColors.divider })
    .backgroundColor(this.selected ? AppColors.brandSoft : Color.Transparent)
    .id(this.eid)
    .onClick(() => {
      this.onTap();
    })
  }
}
