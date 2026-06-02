import { COLOR_ACCENT, COLOR_ACCENT_DIM, COLOR_TEXT_PRIMARY } from '../constants/MediaConfig';

@Component
export struct PrimaryActionButton {
  @Prop label: string = '';
  @Prop glyph: string = '●';
  @Prop active: boolean = false;
  onTap: () => void = () => {};

  build() {
    Button() {
      Column({ space: 4 }) {
        Text(this.glyph)
          .fontSize(34)
          .fontColor(COLOR_TEXT_PRIMARY)
        Text(this.label)
          .fontSize(11)
          .fontColor(COLOR_TEXT_PRIMARY)
          .letterSpacing(1)
      }
    }
    .width(108)
    .height(108)
    .borderRadius(54)
    .backgroundColor(this.active ? COLOR_ACCENT : COLOR_ACCENT_DIM)
    .shadow({ radius: 8, color: '#44000000', offsetX: 0, offsetY: 2 })
    .onClick(() => {
      this.onTap();
    })
  }
}
