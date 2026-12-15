export interface BookmarkItem {
  id: string;
  title: string;
  url: string;
  category: 'video' | 'music' | 'custom';
}

export const DEFAULT_HOME_URL = 'https://www.youtube.com';

export const DEFAULT_BOOKMARKS: BookmarkItem[] = [
  { id: 'yt', title: 'YouTube', url: 'https://www.youtube.com', category: 'video' },
  { id: 'ytm', title: 'YouTube Music', url: 'https://music.youtube.com', category: 'music' },
  { id: 'twitch', title: 'Twitch', url: 'https://www.twitch.tv', category: 'video' },
  { id: 'plex', title: 'Plex Web', url: 'https://app.plex.tv', category: 'video' },
];

const BLOCKED_SCHEMES = ['javascript:', 'data:', 'file:', 'vbscript:'];

export function sanitizeNavigationInput(rawInput: string): string {
  const trimmed = rawInput.trim();
  if (!trimmed) {
    return DEFAULT_HOME_URL;
  }

  const lower = trimmed.toLowerCase();
  if (BLOCKED_SCHEMES.some((scheme) => lower.startsWith(scheme))) {
    return DEFAULT_HOME_URL;
  }

  if (lower.startsWith('http://') || lower.startsWith('https://')) {
    return trimmed;
  }

  // Domain-like input without spaces (e.g., "youtube.com" or "m.youtube.com/feed")
  if (!trimmed.includes(' ') && trimmed.includes('.')) {
    return `https://${trimmed}`;
  }

  // Treat plain text queries as YouTube searches
  return `https://www.youtube.com/results?search_query=${encodeURIComponent(trimmed)}`;
}
