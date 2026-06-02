import { GalleryPageBuilder } from './GalleryPage';
import { RecordPageBuilder } from './RecordPage';
import { StreamPageBuilder } from './StreamPage';
import { ThumbnailsPageBuilder } from './ThumbnailsPage';
import {
  COLOR_BG,
  COLOR_PANEL,
  COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY
} from '../constants/MediaConfig';

@Builder
function HomePageBuilder() {
  HomePage()
}

@Component
struct HomePage {
  @Consume('pathStack') pathStack: NavPathStack;
  private scroller: Scroller = new Scroller();

  build() {
    Scroll(this.scroller) {
      Column({ space: 12 }) {
        Text('Media Studio')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ top: 16, bottom: 4 })

        Text('Record, preview, stream')
          .fontSize(11)
          .fontColor(COLOR_TEXT_SECONDARY)
          .margin({ bottom: 12 })

        this.HomeButton('Record', '●', () => {
          this.pathStack.pushPathByName('RecordPage', null);
        })
        this.HomeButton('Gallery', '▦', () => {
          this.pathStack.pushPathByName('GalleryPage', null);
        })
        this.HomeButton('Stream', '▶', () => {
          this.pathStack.pushPathByName('StreamPage', null);
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 16 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  HomeButton(label: string, glyph: string, action: () => void) {
    Button() {
      Row({ space: 10 }) {
        Text(glyph)
          .fontSize(18)
          .fontColor(COLOR_TEXT_PRIMARY)
        Text(label)
          .fontSize(14)
          .fontColor(COLOR_TEXT_PRIMARY)
      }
    }
    .width('80%')
    .height(44)
    .borderRadius(22)
    .backgroundColor(COLOR_PANEL)
    .onClick(() => {
      action();
    })
  }
}

@Entry
@Component
struct Index {
  @Provide('pathStack') pathStack: NavPathStack = new NavPathStack();

  @Builder
  PagesMap(name: string) {
    if (name === 'RecordPage') {
      RecordPageBuilder()
    } else if (name === 'GalleryPage') {
      GalleryPageBuilder()
    } else if (name === 'ThumbnailsPage') {
      ThumbnailsPageBuilder()
    } else if (name === 'StreamPage') {
      StreamPageBuilder()
    }
  }

  build() {
    Navigation(this.pathStack) {
      HomePageBuilder()
    }
    .navDestination(this.PagesMap)
    .hideTitleBar(true)
    .mode(NavigationMode.Stack)
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
  }
}
