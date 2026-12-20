import { describe, expect, it, vi } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { createSSRApp } from 'vue';
import { renderToString } from '@vue/server-renderer';
import ApkDownloadLink from '../../src/components/layout/ApkDownloadLink.vue';
import {
  FALLBACK_APK_RELEASE,
  fetchLatestApkRelease,
  resolveLatestApkRelease,
} from '../../src/lib/apkRelease';

const apiUrl = 'https://api.github.com/repos/rahmadwidiansyah/secpat/releases/latest';

describe('latest APK release resolver', () => {
  it('selects the Android APK asset from the latest GitHub release', () => {
    const release = resolveLatestApkRelease({
      tag_name: 'v0.2.0',
      published_at: '2026-12-20T03:00:00Z',
      assets: [
        { name: 'secpat-v0.2.0-android.apk.sha256', browser_download_url: 'https://example.test/checksum' },
        { name: 'secpat-v0.2.0-android.apk', browser_download_url: 'https://example.test/secpat.apk' },
      ],
    });

    expect(release).toEqual({
      tag: 'v0.2.0',
      url: 'https://example.test/secpat.apk',
      publishedAt: '2026-12-20T03:00:00Z',
    });
  });

  it('falls back to the known release when GitHub has no Android APK', () => {
    expect(resolveLatestApkRelease({ tag_name: 'v9.9.9', assets: [] })).toEqual(FALLBACK_APK_RELEASE);
    expect(resolveLatestApkRelease(null)).toEqual(FALLBACK_APK_RELEASE);
  });

  it('fetches the latest release and falls back when the request fails', async () => {
    const fetcher = vi.fn().mockResolvedValue({
      ok: true,
      json: async () => ({
        tag_name: 'v0.3.0',
        assets: [{ name: 'secpat-v0.3.0-android.apk', browser_download_url: 'https://example.test/v0.3.0.apk' }],
      }),
    });

    const fresh = await fetchLatestApkRelease(fetcher as unknown as typeof fetch);
    expect(fresh.url).toBe('https://example.test/v0.3.0.apk');
    expect(fetcher).toHaveBeenCalledWith(apiUrl, expect.objectContaining({ headers: expect.any(Object) }));

    const failing = vi.fn().mockRejectedValue(new Error('offline'));
    expect(await fetchLatestApkRelease(failing as unknown as typeof fetch)).toEqual(FALLBACK_APK_RELEASE);
  });
});

describe('ApkDownloadLink', () => {
  it('renders a downloadable link with the fallback release immediately', async () => {
    const html = await renderToString(createSSRApp(ApkDownloadLink));

    expect(html).toContain('Unduh APK Android');
    expect(html).toContain(FALLBACK_APK_RELEASE.url);
    expect(html).toContain(FALLBACK_APK_RELEASE.tag);
  });

  it('is linked from the bottom of the admin dashboard', () => {
    const overview = readFileSync(resolve(process.cwd(), 'src/pages/OverviewPage.vue'), 'utf8');
    const shell = readFileSync(resolve(process.cwd(), 'src/layouts/AppShell.vue'), 'utf8');

    expect(overview).toContain('ApkDownloadLink');
    expect(shell).toContain('ApkDownloadLink');
  });
});
