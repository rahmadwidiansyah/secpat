import { describe, expect, it } from 'vitest';
import { apiPathFromDownloadPath, resolveApiBaseUrl } from './client';

describe('apiPathFromDownloadPath', () => {
  it('membuang prefix /api/v1 sekali saja', () => {
    expect(apiPathFromDownloadPath('/api/v1/evidences/abc/download')).toBe('/evidences/abc/download');
  });

  it('membiarkan path tanpa prefix', () => {
    expect(apiPathFromDownloadPath('/evidences/abc/download')).toBe('/evidences/abc/download');
  });
});

describe('resolveApiBaseUrl', () => {
  it('menambahkan /api/v1 bila belum ada', () => {
    expect(resolveApiBaseUrl('https://secpat.widify.cyou')).toBe('https://secpat.widify.cyou/api/v1');
  });
});
