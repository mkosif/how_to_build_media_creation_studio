import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  CHUNK_INTERVAL_MS,
  CHUNK_SIZE,
  SAMPLE_MIME_TYPE,
  SAMPLE_RAWFILE
} from '../constants/MediaConfig';

const STREAM_KEY: string = 'memory://sample.mp4';
const READAHEAD_BYTES: number = 64 * 1024;

interface PendingRange {
  uuid: number;
  offset: number;
  length: number;
  sent: number;
  done: boolean;
}

export interface StreamEvents {
  onStatus: (status: string, message?: string) => void;
  onDownload: (pct: number) => void;
  onPlayback: (pct: number) => void;
  onDuration: (durationMs: number) => void;
}

export class StreamSourceService {
  private player: media.AVPlayer | null = null;
  private mediaSource: media.MediaSource | null = null;
  private buffer: Uint8Array | null = null;
  private totalLength: number = 0;
  private pumpHandle: number = -1;
  private pending: PendingRange[] = [];
  private requests: Map<number, media.MediaSourceLoadingRequest> = new Map();
  private deliveredMax: Map<number, number> = new Map();
  private nextUuid: number = 1;
  private events: StreamEvents | null = null;

  async load(context: common.UIAbilityContext, events: StreamEvents): Promise<boolean> {
    this.events = events;
    try {
      await this.loadBuffer(context);
      const player: media.AVPlayer = await media.createAVPlayer();
      this.player = player;
      this.attachPlayerListeners(events);
      const source = this.createMediaSource();
      await player.setMediaSource(source);
      this.startPump();
      events.onStatus('loading');
      return true;
    } catch (err) {
      const e = err as BusinessError;
      events.onStatus('failed', `${e.code} ${e.message}`);
      await this.release();
      return false;
    }
  }

  async play(): Promise<void> {
    const player = this.player;
    if (player === null) {
      return;
    }
    try {
      await player.play();
      if (this.events !== null) {
        this.events.onStatus('playing');
      }
    } catch (err) {
      const e = err as BusinessError;
      if (this.events !== null) {
        this.events.onStatus('failed', `play: ${e.code} ${e.message}`);
      }
    }
  }

  async pause(): Promise<void> {
    const player = this.player;
    if (player === null) {
      return;
    }
    try {
      await player.pause();
      if (this.events !== null) {
        this.events.onStatus('paused');
      }
    } catch (err) {
      const e = err as BusinessError;
      if (this.events !== null) {
        this.events.onStatus('failed', `pause: ${e.code} ${e.message}`);
      }
    }
  }

  async release(): Promise<void> {
    this.stopPump();
    this.pending = [];
    this.requests.clear();
    this.deliveredMax.clear();
    const player = this.player;
    this.player = null;
    this.mediaSource = null;
    this.buffer = null;
    this.events = null;
    if (player !== null) {
      try {
        await player.release();
      } catch (err) {
        const e = err as BusinessError;
        console.warn(`StreamSource.release failed: ${e.code} ${e.message}`);
      }
    }
  }

  private async loadBuffer(context: common.UIAbilityContext): Promise<void> {
    const data: Uint8Array = await context.resourceManager.getRawFileContent(SAMPLE_RAWFILE);
    this.buffer = data;
    this.totalLength = data.byteLength;
  }

  private createMediaSource(): media.MediaSource {
    const source: media.MediaSource = media.createMediaSourceWithUrl(STREAM_KEY, {
      'Content-Type': SAMPLE_MIME_TYPE
    });
    source.setMediaResourceLoaderDelegate(this.buildLoader());
    this.mediaSource = source;
    return source;
  }

  private buildLoader(): media.MediaSourceLoader {
    const open = (request: media.MediaSourceLoadingRequest): number => this.handleOpen(request);
    const read = (uuid: number, offset: number, length: number): void => {
      this.handleRead(uuid, offset, length);
    };
    const close = (uuid: number): void => {
      this.handleClose(uuid);
    };
    return { open, read, close } as media.MediaSourceLoader;
  }

  private handleOpen(request: media.MediaSourceLoadingRequest): number {
    const uuid = this.nextUuid++;
    this.requests.set(uuid, request);
    this.deliveredMax.set(uuid, 0);
    this.respondHeader(uuid, request);
    return uuid;
  }

  private handleRead(uuid: number, offset: number, length: number): void {
    if (this.totalLength === 0) {
      return;
    }
    const maxSent = this.deliveredMax.get(uuid) ?? 0;
    const start = Math.max(offset, maxSent);
    const end = Math.min(this.totalLength, offset + length + READAHEAD_BYTES);
    if (end <= start) {
      return;
    }
    const range: PendingRange = {
      uuid,
      offset: start,
      length: end - start,
      sent: 0,
      done: false
    };
    this.pending.push(range);
  }

  private handleClose(uuid: number): void {
    const kept: PendingRange[] = [];
    for (const range of this.pending) {
      if (range.uuid !== uuid) {
        kept.push(range);
      }
    }
    this.pending = kept;
    this.requests.delete(uuid);
    this.deliveredMax.delete(uuid);
  }

  private respondHeader(uuid: number, request: media.MediaSourceLoadingRequest): void {
    try {
      request.respondHeader(uuid, {
        'Content-Type': SAMPLE_MIME_TYPE,
        'Content-Length': `${this.totalLength}`,
        'Accept-Ranges': 'bytes'
      });
    } catch (err) {
      const e = err as BusinessError;
      console.warn(`StreamSource.respondHeader failed: ${e.code} ${e.message}`);
    }
  }

  private startPump(): void {
    if (this.pumpHandle !== -1) {
      return;
    }
    this.pumpHandle = setInterval(() => {
      this.pumpOnce();
    }, CHUNK_INTERVAL_MS);
  }

  private stopPump(): void {
    if (this.pumpHandle !== -1) {
      clearInterval(this.pumpHandle);
      this.pumpHandle = -1;
    }
  }

  private pumpOnce(): void {
    const buffer = this.buffer;
    if (buffer === null) {
      return;
    }
    const total = this.totalLength;
    if (this.pending.length === 0) {
      return;
    }
    const next: PendingRange[] = [];
    for (const range of this.pending) {
      this.deliverChunk(buffer, total, range);
      if (!range.done) {
        next.push(range);
      }
    }
    this.pending = next;
    const events = this.events;
    if (events !== null && total > 0) {
      const pct = Math.min(100, Math.round((this.computeMaxDelivered() / total) * 100));
      events.onDownload(pct);
    }
  }

  private computeMaxDelivered(): number {
    let top = 0;
    for (const value of this.deliveredMax.values()) {
      if (value > top) {
        top = value;
      }
    }
    return top;
  }

  private deliverChunk(buffer: Uint8Array, total: number, range: PendingRange): void {
    const request = this.requests.get(range.uuid);
    if (request === undefined) {
      range.done = true;
      return;
    }
    const frontier = this.deliveredMax.get(range.uuid) ?? 0;
    const naiveStart = range.offset + range.sent;
    if (naiveStart < frontier) {
      const skip = Math.min(range.length - range.sent, frontier - naiveStart);
      range.sent += skip;
    }
    const remaining = range.length - range.sent;
    if (remaining <= 0) {
      range.done = true;
      return;
    }
    const chunkLen = Math.min(CHUNK_SIZE, remaining);
    const start = range.offset + range.sent;
    if (start >= total) {
      this.finish(request, range);
      return;
    }
    const end = Math.min(total, start + chunkLen);
    const data = StreamSourceService.sliceToArrayBuffer(buffer, start, end);
    try {
      const written = request.respondData(range.uuid, start, data);
      if (written === -3) {
        return;
      }
      if (written < 0) {
        range.done = true;
        this.requests.delete(range.uuid);
        return;
      }
      const advanced = written > 0 ? written : end - start;
      range.sent += advanced;
      const newEnd = start + advanced;
      const prevMax = this.deliveredMax.get(range.uuid) ?? 0;
      if (newEnd > prevMax) {
        this.deliveredMax.set(range.uuid, newEnd);
      }
      if (newEnd >= total) {
        this.finish(request, range);
      } else if (range.sent >= range.length) {
        range.done = true;
      }
    } catch (err) {
      const e = err as BusinessError;
      console.warn(`StreamSource.respondData failed: ${e.code} ${e.message}`);
      range.done = true;
    }
  }

  private static sliceToArrayBuffer(source: Uint8Array, start: number, end: number): ArrayBuffer {
    const view = source.subarray(start, end);
    const out = new ArrayBuffer(view.byteLength);
    new Uint8Array(out).set(view);
    return out;
  }

  private finish(request: media.MediaSourceLoadingRequest, range: PendingRange): void {
    if (range.done) {
      return;
    }
    try {
      request.finishLoading(range.uuid, media.LoadingRequestError.LOADING_ERROR_SUCCESS);
    } catch (err) {
      const e = err as BusinessError;
      console.warn(`StreamSource.finishLoading failed: ${e.code} ${e.message}`);
    }
    range.done = true;
  }

  private attachPlayerListeners(events: StreamEvents): void {
    const player = this.player;
    if (player === null) {
      return;
    }
    player.on('stateChange', (state: string) => {
      console.info(`AVPlayer state: ${state}`);
      if (state === 'initialized') {
        void this.preparePlayer();
      } else if (state === 'completed') {
        events.onPlayback(100);
        events.onStatus('completed');
      }
    });
    player.on('durationUpdate', (durationMs: number) => {
      events.onDuration(durationMs);
    });
    player.on('timeUpdate', (positionMs: number) => {
      const current = this.player;
      if (current === null) {
        return;
      }
      const dur = current.duration;
      if (dur > 0) {
        const pct = Math.min(100, Math.round((positionMs / dur) * 100));
        events.onPlayback(pct);
      }
    });
    player.on('error', (err: BusinessError) => {
      events.onStatus('failed', `player: ${err.code} ${err.message}`);
    });
    player.on('audioInterrupt', (event: audio.InterruptEvent) => {
      this.handleAudioInterrupt(event, events);
    });
    player.on('audioOutputDeviceChangeWithInfo', () => {
      events.onStatus('paused', 'Output device changed');
      void this.pause();
    });
  }

  private handleAudioInterrupt(event: audio.InterruptEvent, events: StreamEvents): void {
    const force = event.forceType === audio.InterruptForceType.INTERRUPT_FORCE;
    const shouldPause = event.hintType === audio.InterruptHint.INTERRUPT_HINT_PAUSE ||
      event.hintType === audio.InterruptHint.INTERRUPT_HINT_STOP;
    if (shouldPause) {
      events.onStatus('paused', force ? 'Interrupted' : 'Interrupt hint');
      void this.pause();
    }
  }

  private async preparePlayer(): Promise<void> {
    const player = this.player;
    if (player === null) {
      return;
    }
    try {
      await player.prepare();
      if (this.events !== null) {
        this.events.onStatus('ready');
      }
    } catch (err) {
      const e = err as BusinessError;
      if (this.events !== null) {
        this.events.onStatus('failed', `prepare: ${e.code} ${e.message}`);
      }
    }
  }
}
