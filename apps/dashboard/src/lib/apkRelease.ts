export type ApkRelease = {
  tag: string;
  url: string;
  publishedAt: string | null;
};

export const APK_RELEASE_API_URL =
  'https://api.github.com/repos/rahmadwidiansyah/secpat/releases/latest';

export const FALLBACK_APK_RELEASE: ApkRelease = {
  tag: 'v0.5.2',
  url: 'https://github.com/rahmadwidiansyah/secpat/releases/download/v0.5.2/tvri-security-android-universal.apk',
  publishedAt: null,
};

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null;
}

export function resolveLatestApkRelease(payload: unknown): ApkRelease {
  if (!isRecord(payload)) return FALLBACK_APK_RELEASE;

  const tag = typeof payload.tag_name === 'string' ? payload.tag_name.trim() : '';
  if (!tag) return FALLBACK_APK_RELEASE;

  const expectedAssetName = `secpat-${tag.toLowerCase()}-android.apk`;
  const assets = Array.isArray(payload.assets)
    ? payload.assets.filter(
        (asset): asset is { name: string; browser_download_url: string } =>
          isRecord(asset) &&
          typeof asset.name === 'string' &&
          typeof asset.browser_download_url === 'string' &&
          asset.browser_download_url !== '',
      )
    : [];
  const apkAsset =
    assets.find((asset) => asset.name.toLowerCase() === expectedAssetName) ??
    assets.find((asset) => asset.name.toLowerCase().endsWith('.apk'));

  if (!apkAsset) return FALLBACK_APK_RELEASE;

  return {
    tag,
    url: apkAsset.browser_download_url,
    publishedAt: typeof payload.published_at === 'string' ? payload.published_at : null,
  };
}

export async function fetchLatestApkRelease(
  fetcher: typeof fetch = fetch,
): Promise<ApkRelease> {
  try {
    const response = await fetcher(APK_RELEASE_API_URL, {
      headers: { Accept: 'application/vnd.github+json' },
    });

    if (!response.ok) return FALLBACK_APK_RELEASE;

    return resolveLatestApkRelease(await response.json());
  } catch {
    return FALLBACK_APK_RELEASE;
  }
}

let cachedRelease: Promise<ApkRelease> | null = null;

export function fetchLatestApkReleaseCached(): Promise<ApkRelease> {
  if (cachedRelease === null) {
    cachedRelease = fetchLatestApkRelease().catch(() => FALLBACK_APK_RELEASE);
  }
  return cachedRelease;
}
