import { common } from '@kit.AbilityKit';
import {
  COLOR_BG,
  COLOR_PANEL,
  COLOR_TEXT_MUTED,
  COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY
} from '../constants/MediaConfig';
import { ClipEntry } from '../model/ClipEntry';
import { ClipRepository } from '../services/ClipRepository';

@Builder
export function GalleryPageBuilder() {
  GalleryPage()
}

@Component
struct GalleryPage {
  @Consume('pathStack') pathStack: NavPathStack;
  @State clips: ClipEntry[] = [];

  aboutToAppear(): void {
    this.refresh();
  }

  build() {
    NavDestination() {
      Column({ space: 8 }) {
        Text('Gallery')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ top: 12, bottom: 4 })

        List({ space: 6 }) {
          ForEach(this.clips, (clip: ClipEntry) => {
            ListItem() {
              this.ClipRow(clip)
            }
          }, (clip: ClipEntry) => clip.id)
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 12, right: 12, bottom: 8 })
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(COLOR_BG)
    }
    .hideTitleBar(true)
    .backgroundColor(COLOR_BG)
    .onShown(() => {
      this.refresh();
    })
  }

  @Builder
  ClipRow(clip: ClipEntry) {
    Row({ space: 8 }) {
      Text(clip.kind === 'video' ? '▷' : '♪')
        .fontSize(18)
        .fontColor(COLOR_TEXT_PRIMARY)
        .width(24)
        .textAlign(TextAlign.Center)
      Column({ space: 2 }) {
        Text(clip.name)
          .fontSize(12)
          .fontColor(COLOR_TEXT_PRIMARY)
        Text(this.subtitle(clip))
          .fontSize(10)
          .fontColor(COLOR_TEXT_SECONDARY)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (clip.source === 'sandbox') {
        Text('Delete')
          .fontSize(10)
          .fontColor(COLOR_TEXT_MUTED)
          .padding({ left: 6, right: 6, top: 4, bottom: 4 })
          .onClick(() => {
            this.removeClip(clip);
          })
      }
    }
    .width('100%')
    .padding(8)
    .borderRadius(10)
    .backgroundColor(COLOR_PANEL)
    .onClick(() => {
      this.openClip(clip);
    })
  }

  private subtitle(clip: ClipEntry): string {
    if (clip.source === 'rawfile') {
      return 'Bundled · tap for thumbnails';
    }
    const kb = Math.max(1, Math.round(clip.sizeBytes / 1024));
    return `${kb} KB · audio`;
  }

  private refresh(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.clips = ClipRepository.list(context);
  }

  private removeClip(clip: ClipEntry): void {
    if (ClipRepository.delete(clip)) {
      this.refresh();
    }
  }

  private openClip(clip: ClipEntry): void {
    if (clip.kind === 'video') {
      this.pathStack.pushPathByName('ThumbnailsPage', null);
    }
  }
}
