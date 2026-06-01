@Entry
@Component
struct Index {
  private readonly message: string = 'Media Creation Studio';
  private readonly subtitle: string = 'Hello World';

  build() {
    Column({ space: 8 }) {
      Text(this.message)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor('#F5F7FA')
        .textAlign(TextAlign.Center)

      Text(this.subtitle)
        .fontSize(14)
        .fontColor('#AAB3BE')
        .textAlign(TextAlign.Center)
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .width('100%')
    .height('100%')
    .padding(24)
    .backgroundColor('#101418')
  }
}
