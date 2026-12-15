import { DEFAULT_HOME_URL, sanitizeNavigationInput } from '../config/defaults';

export type UserAgentMode = 'mobile' | 'desktop';

export interface NavigationState {
  currentUrl: string;
  canGoBack: boolean;
  canGoForward: boolean;
  isLoading: boolean;
  isNativeCarPlay: boolean;
  userAgentMode: UserAgentMode;
  zoomPercent: number;
}

declare global {
  interface Window {
    webkit?: {
      messageHandlers?: {
        beeBridge?: {
          postMessage: (payload: Record<string, unknown>) => void;
        };
      };
    };
  }
}

type Listener = (state: NavigationState) => void;

class BeeNativeBridge {
  private state: NavigationState = {
    currentUrl: DEFAULT_HOME_URL,
    canGoBack: false,
    canGoForward: false,
    isLoading: false,
    isNativeCarPlay: Boolean(window.webkit?.messageHandlers?.beeBridge),
    userAgentMode: 'mobile',
    zoomPercent: 100,
  };

  private history: string[] = [DEFAULT_HOME_URL];
  private historyIndex = 0;
  private listeners = new Set<Listener>();

  public getState(): NavigationState {
    return { ...this.state };
  }

  public subscribe(listener: Listener): () => void {
    this.listeners.add(listener);
    listener(this.getState());
    return () => this.listeners.delete(listener);
  }

  private emit(): void {
    const snapshot = this.getState();
    this.listeners.forEach((fn) => fn(snapshot));
  }

  private postNative(action: string, data: Record<string, unknown> = {}): void {
    window.webkit?.messageHandlers?.beeBridge?.postMessage({ action, ...data });
  }

  public bootDefaultHome(): void {
    this.navigate(DEFAULT_HOME_URL);
  }

  public navigate(rawUrl: string): string {
    const cleanUrl = sanitizeNavigationInput(rawUrl);
    if (this.history[this.historyIndex] !== cleanUrl) {
      this.history = this.history.slice(0, this.historyIndex + 1);
      this.history.push(cleanUrl);
      this.historyIndex = this.history.length - 1;
    }

    this.state = {
      ...this.state,
      currentUrl: cleanUrl,
      canGoBack: this.historyIndex > 0,
      canGoForward: false,
      isLoading: true,
    };
    this.emit();
    this.postNative('navigate', { url: cleanUrl });
    return cleanUrl;
  }

  public goHome(): void {
    this.navigate(DEFAULT_HOME_URL);
  }

  public goBack(): void {
    if (this.historyIndex > 0) {
      this.historyIndex -= 1;
      this.state = {
        ...this.state,
        currentUrl: this.history[this.historyIndex],
        canGoBack: this.historyIndex > 0,
        canGoForward: true,
      };
      this.emit();
    }
    this.postNative('goBack');
  }

  public goForward(): void {
    if (this.historyIndex < this.history.length - 1) {
      this.historyIndex += 1;
      this.state = {
        ...this.state,
        currentUrl: this.history[this.historyIndex],
        canGoBack: true,
        canGoForward: this.historyIndex < this.history.length - 1,
      };
      this.emit();
    }
    this.postNative('goForward');
  }

  public reload(): void {
    this.state = { ...this.state, isLoading: true };
    this.emit();
    this.postNative('reload');
  }

  public setZoom(zoomPercent: number): void {
    this.state = { ...this.state, zoomPercent };
    this.emit();
    this.postNative('setZoom', { zoomPercent });
  }

  public setUserAgent(mode: UserAgentMode): void {
    this.state = { ...this.state, userAgentMode: mode };
    this.emit();
    this.postNative('setUserAgent', { mode });
  }
}

export const beeBridge = new BeeNativeBridge();
