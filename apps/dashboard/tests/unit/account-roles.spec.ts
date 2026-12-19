import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const guardPage = readFileSync(resolve(process.cwd(), 'src/pages/admin/GuardAdmin.vue'), 'utf8');
const loginPage = readFileSync(resolve(process.cwd(), 'src/pages/LoginPage.vue'), 'utf8');

describe('account role management', () => {
  it('offers Admin and Security roles on create and edit and sends the role on create', () => {
    expect(guardPage).toContain('<option value="supervisor">Admin</option>');
    expect(guardPage).toContain('<option value="guard">Security</option>');
    expect(guardPage).not.toContain('<label v-if="editor" class="form-field">');
    expect(guardPage).not.toContain('if (!isCreate) payload.role');
    expect(guardPage).toContain('payload.role = form.value.role');
    expect(guardPage).toContain('Tambah Akun');
    expect(guardPage).toContain('Admin');
    expect(guardPage).toContain('Security');
  });

  it('shows both account roles in the account list', () => {
    expect(guardPage).toContain("guard.role === 'supervisor' ? 'Admin' : 'Security'");
  });

  it('fixes the dashboard login placeholder and shows the backend error', () => {
    expect(loginPage).not.toContain('placeholder="supervisor"');
    expect(loginPage).toContain('placeholder="Masukkan username atau email"');
    expect(loginPage).toContain('Hanya akun Admin');
    expect(loginPage).toContain('auth.error');
    expect(loginPage).not.toContain('Supervisor menggunakan sesi Sanctum');
  });
});
