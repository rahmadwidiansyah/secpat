import axios, { type AxiosInstance } from 'axios';

export function resolveApiBaseUrl(raw?: string | null): string {
  const fallback = 'http://localhost:8000/api/v1';
  if (!raw || raw.trim() === '') return fallback;
  let base = raw.trim().replace(/\/+$/, '');
  // .env.example historically set http://localhost:8000; code must add /api/v1
  if (!/\/api\/v1$/i.test(base)) base = `${base}/api/v1`;
  return base;
}

export function apiBaseUrl(): string {
  const env = (import.meta as { env?: { VITE_API_BASE_URL?: string } }).env;
  return resolveApiBaseUrl(env?.VITE_API_BASE_URL);
}

export function sanctumCsrfUrl(base = apiBaseUrl()): string {
  try {
    const u = new URL(base);
    return `${u.origin}/sanctum/csrf-cookie`;
  } catch {
    return '/sanctum/csrf-cookie';
  }
}

export function readXsrfToken(cookieString: string): string | null {
  const parts = cookieString.split(';');
  for (const part of parts) {
    const trimmed = part.trim();
    if (trimmed.startsWith('XSRF-TOKEN=')) {
      try {
        return decodeURIComponent(trimmed.slice('XSRF-TOKEN='.length));
      } catch {
        return trimmed.slice('XSRF-TOKEN='.length);
      }
    }
  }
  return null;
}

export const api: AxiosInstance = axios.create({
  baseURL: apiBaseUrl(),
  withCredentials: true,
  headers: { Accept: 'application/json', 'X-Requested-With': 'XMLHttpRequest' },
});

export function apiUrl(path: string | null | undefined): string {
  if (!path) return '';
  const base = api.defaults.baseURL;
  if (!base) return path;
  try {
    return new URL(path, new URL(base).origin).toString();
  } catch {
    // Relative API base (same-origin deployment): keep the API path as-is.
    return path;
  }
}

/**
 * `download_path` dari API sudah memuat `/api/v1`, sedangkan baseURL axios
 * juga memuatnya; potong satu agar tidak menjadi `/api/v1/api/v1/...`.
 */
export function apiPathFromDownloadPath(path: string): string {
  return path.replace(/^\/api\/v1(?=\/)/, '');
}

api.interceptors.request.use((config) => {
  const token = readXsrfToken(document.cookie);
  if (token) config.headers['X-XSRF-TOKEN'] = token;
  return config;
});

export async function ensureCsrfCookie(): Promise<void> {
  await axios.get(sanctumCsrfUrl(apiBaseUrl()), { withCredentials: true });
}
