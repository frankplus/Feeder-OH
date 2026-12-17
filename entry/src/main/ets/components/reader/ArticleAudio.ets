// The article's audio enclosure played inside the app (the reader's in-app audio player). A play/pause chip; the
// platform's media engine does the streaming, so an unreachable file reports an error instead of a silent button.
import { media } from '@kit.MediaKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Size, Space, Type } from '../../theme/Theme';
import { Icons } from '../../kit/Kit';

const TAG = 'Reader';

@ComponentV2
export struct ArticleAudio {
  @Param url: string = '';
  @Local playing: boolean = false;
  @Local failed: boolean = false;
  private player: media.AVPlayer | null = null;

  aboutToDisappear(): void {
    this.release();
  }

  private release(): void {
    const p = this.player;
    this.player = null;
    if (p !== null) {
      p.release().catch((e: Error) => {
        hilog.warn(0x0001, TAG, 'audio release failed: %{public}s', JSON.stringify(e));
      });
    }
  }

  private async toggle(): Promise<void> {
    if (this.player === null) {
      try {
        const p: media.AVPlayer = await media.createAVPlayer();
        p.on('error', (e: Error) => {
          hilog.error(0x0001, TAG, 'audio error: %{public}s', JSON.stringify(e));
          this.failed = true;
          this.playing = false;
        });
        p.on('stateChange', (state: string) => {
          if (state === 'initialized') {
            p.prepare().catch((e: Error) => {
              hilog.error(0x0001, TAG, 'audio prepare failed: %{public}s', JSON.stringify(e));
              this.failed = true;
            });
          } else if (state === 'prepared') {
            p.play().catch((e: Error) => {
              hilog.error(0x0001, TAG, 'audio play failed: %{public}s', JSON.stringify(e));
              this.failed = true;
            });
            this.playing = true;
          } else if (state === 'completed' || state === 'stopped') {
            this.playing = false;
          }
        });
        p.url = this.url;
        this.player = p;
      } catch (e) {
        hilog.error(0x0001, TAG, 'audio create failed: %{public}s', JSON.stringify(e));
        this.failed = true;
      }
      return;
    }
    if (this.playing) {
      this.player.pause();
      this.playing = false;
    } else {
      this.player.play();
      this.playing = true;
    }
  }

  build() {
    Row({ space: Space.xs }) {
      SymbolGlyph(this.playing ? Icons.pause : Icons.play)
        .fontSize(Size.icon)
        .fontColor([AppColors.brand])
      Text(this.playing ? $r('app.string.pause_audio') : $r('app.string.play_audio'))
        .fontSize(Type.body)
        .fontColor(AppColors.brand)
    }
    .height(Size.tap)
    .padding({ left: Space.m, right: Space.m })
    .borderRadius(24)
    .border({ width: 1, color: AppColors.brand })
    .backgroundColor(AppColors.brandSoft)
    .id('reader_audio')
    .onClick(() => {
      this.toggle();
    })
  }
}
