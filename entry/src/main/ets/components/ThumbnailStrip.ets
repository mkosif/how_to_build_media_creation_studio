import { image } from '@kit.ImageKit';
import { COLOR_PANEL, COLOR_TEXT_SECONDARY } from '../constants/MediaConfig';

export interface FrameItem {
  id: string;
  pixelMap: image.PixelMap;
}

@Component
export struct ThumbnailStrip {
  @Prop frames: FrameItem[] = [];

  build() {
    if (this.frames.length === 0) {
      Row() {
        Text('No frames')
          .fontSize(12)
          .fontColor(COLOR_TEXT_SECONDARY)
      }
      .height(56)
      .width('100%')
      .justifyContent(FlexAlign.Center)
    } else {
      Row({ space: 6 }) {
        ForEach(this.frames, (frame: FrameItem) => {
          Image(frame.pixelMap)
            .width(40)
            .height(40)
            .borderRadius(6)
            .backgroundColor(COLOR_PANEL)
            .objectFit(ImageFit.Cover)
        }, (frame: FrameItem) => frame.id)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
    }
  }
}
