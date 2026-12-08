import { describe, expect, it } from 'vitest';
import { readXsrfToken, resolveApiBaseUrl, sanctumCsrfUrl } from '../../src/api/client';

describe('api base url', () => {
  it('appends /api/v1 when only origin is given', () => {
    expect(resolveApiBaseUrl('http://localhost:8000')).toBe('http://localhost:8000/api/v1');
  });
  it('keeps a full /api/v1 base', () => {
    expect(resolveApiBaseUrl('http://localhost:8000/api/v1')).toBe('http://localhost:8000/api/v1');
  });
  it('defaults to local server with /api/v1', () => {
    expect(resolveApiBaseUrl(undefined)).toBe('http://localhost:8000/api/v1');
  });
});

describe('sanctum', () => {
  it('csrf endpoint is on origin, not /api/v1', () => {
    expect(sanctumCsrfUrl('http://localhost:8000/api/v1')).toBe('http://localhost:8000/sanctum/csrf-cookie');
  });
  it('reads + decodes XSRF-TOKEN cookie', () => {
    expect(readXsrfToken('XSRF-TOKEN=abc%20def; other=x')).toBe('abc def');
    expect(readXsrfToken('')).toBeNull();
  });
});
