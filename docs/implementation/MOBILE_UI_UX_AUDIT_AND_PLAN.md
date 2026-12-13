# Mobile UI/UX Audit & Improvement Plan

Date: 2026-12-10
Evidence: source code (`apps/mobile/lib`), manual review, existing test suite. No per-screen Lighthouse/axe claims.
Skills used: `ui-ux-pro-max` (design intelligence), `ux-audit-skill` (severity model).

## Audit target

Flutter guard app `apps/mobile`: login, shell/bottom nav, duty home, schedule list, patrol execution, QR scanner, checklist sheet, checkpoint camera, incident report/inbox, profile, face verification, sync status.

Design-system recommendation from `ui-ux-pro-max`: style **Accessible & Ethical**, security blue + protected green, body font Inter, 44×44 minimum touch targets, full light/dark support. The current app already uses a blue seed (`#1565C0`).

## Severity matrix

| # | Severity | Finding | Evidence | Expected |
|---|---|---|---|---|
| 1 | Critical | Checklist defaults every item to **Lulus** and allows saving without review | `qr_scanner_widget.dart` | Required items start unanswered; save blocked until answered |
| 2 | Critical | Sync failure is an icon-only orange/red state; recovery requires knowing to tap it | `sync_status_action.dart` | Persistent banner: what failed, last sync, retry button, auto-retry |
| 3 | Critical | Duty screen stacks 4 equal-weight actions; destructive check-out is not visually separated | `duty_home_screen.dart` | One primary CTA per state, destructive action isolated + confirmed |
| 4 | High | Patrol flow exists both as a bottom tab and as pushed screens; back behavior differs | `main_shell.dart`, `patrol_screen.dart` | One entry point per task; predictable back stack |
| 5 | High | Camera screen has no explicit close/done at zero photos; shutter has no semantic label | `checkpoint_camera_screen.dart` | AppBar close, "Selesai" always visible, labelled controls |
| 6 | High | Random selfie opens with no explanation and no retry/error state | `qr_scanner_widget.dart`, `checkpoint_camera_screen.dart` | Explain why, allow retry, handle camera failure |
| 7 | High | Incident photo errors are swallowed (`catch (_)`); field errors only in snackbar | `incident_photo_section.dart`, `incident_report_screen.dart` | Inline error near field + retry |
| 8 | High | Users see raw UUIDs (session id, checkpoint id) in info rows/dialogs | `duty_session_card.dart`, `patrol_screen.dart` | Human labels: shift, route, time window, checkpoint name |
| 9 | High | Inconsistent async states: some screens spin forever on unknown state, some empty states are grey text without retry | `schedule_list_screen.dart`, `urgent_inbox_screen.dart` | Shared loading/empty/error components with retry |
| 10 | Medium | Default M3 theme only; no typography scale, status tokens, or dark mode | `app.dart` | Tokenized color/typography, light+dark, status colors with icon/text |
| 11 | Medium | Small chip text (10–11px) and some compact controls below 44dp | `priority_chip.dart`, status chips | ≥12px labels, ≥44dp touch area |
| 12 | Medium | No badge for urgent inbox; inbox count invisible from shell | `bottom_nav_bar.dart` | Badge for unread urgent items |
| 13 | Medium | Login offline hint and password toggle lack tooltips/semantics | `login_screen.dart` | Accessible labels, clearer offline copy |
| 14 | Medium | Mixed date/number formatting (`intl` vs `toLocaleString`) | multiple screens | One Indonesian formatter |
| 15 | Low | Profile shows raw role and "fase 2" copy; no app version | `profile_screen.dart` | Localized role, app version, build info |
| 16 | Low | No haptic feedback on capture/confirm; no press feedback on some cards | camera, checklist | Light haptics on capture/confirm |

Already fixed in this session (mark done): dead "Kembali ke Tugas" button, non-tappable "Jadwal hari ini" tile, duplicate active patrol runs blocking check-out.

## Plan

### Phase 1 — Safety and clarity (critical)
1. **Checklist answer model**: no default result. Each required item must be answered (Lulus/Temuan/Tidak berlaku). "Tidak ada temuan" is an explicit bulk action with confirmation. Save disabled until required items answered; failing items require a note.
2. **Sync banner**: replace icon-only state with a dismissible banner under the app bar: "Belum tersinkron (n) — coba lagi", last successful sync time, retry action. Keep auto-retry with backoff. Icons keep tooltips.
3. **Duty home hierarchy**: state summary first (shift, window, route, checkpoint progress), then one primary action per state (`Mulai Patroli` or `Lanjutkan Patroli`), with `Selesai Tugas` in a separated danger zone behind confirmation.
4. **Camera polish**: close button, always-visible `Selesai (n)`/`Batal`, labelled shutter/flash/switch controls, photo counter and delete, camera-unavailable error with retry.

### Phase 2 — Flow and feedback (high)
5. Consolidate patrol entry: remove the duplicate `Mulai Patroli` from duty home or the Patroli tab; keep one, with the other linking to it.
6. Selfie challenge: explain "Selfie acak untuk verifikasi", retry on failure, and never leave a loading spinner without an error after timeout.
7. Incident form: inline validation on blur, visible required markers, photo error message with retry, priority empty-state hint ("Prioritas belum tersinkron").
8. Replace raw IDs with labels; keep technical IDs behind an expandable "Detail teknis".
9. Shared state widgets: `LoadingList`, `EmptyState(action)`, `ErrorState(retry)`; remove `_ => spinner` fallbacks.
10. Add urgent badge to the Inbox destination.

### Phase 3 — Visual system (medium/low)
11. Theme tokens: color scheme (primary/success/warning/danger/neutral), typography scale (Inter if bundled locally), spacing 4/8 dp, radius and elevation tokens; light + dark.
12. Status chips: icon + text + color; verify contrast ≥4.5:1.
13. Haptics on capture/confirm; press feedback on cards.
14. Profile/localized copy and app version.

### Phase 4 — Verification
- Widget tests: checklist required-gating, sync banner states, camera zero-photo state, incident inline error, duty state hierarchy.
- Device screenshots at 360×800 and 390×844, text scale 1.3, dark mode.
- Manual contrast check for every status color pair.
- No horizontal overflow; all primary actions reachable in ≤2 taps.

## Out of scope

- Redesign of the dashboard (already audited separately).
- Backend feature changes beyond what the flows already expose.
- Brand identity/logo work.

## Residual risk

Source-only audit: rendered layout and contrast are inferred from code, not measured on every screen. Phase 4 adds screenshot and test evidence before implementation is declared done.

## Implementation status (2026-12-10)

- Phase 1: done. Checklist tanpa default + validasi wajib/catatan, banner sync + retry, hierarki halaman Tugas + zona bahaya, polish kamera, tema light/dark.
- Phase 2: done. Badge Inbox urgent, validasi inline form insiden + error foto, penjelasan selfie acak + timeout kamera, label manusia + detail teknis, komponen `LoadingList`/`EmptyView`/`ErrorView`, konsolidasi navigasi menjadi 4 tab (Patroli lewat halaman Tugas).
- Phase 3: done. Token `AppSpacing`/`AppRadius`/`AppDuration`, `StatusChip` berbasis ikon+teks+warna semantik, `PriorityChip` berkontras aman, haptic pada capture/simpan/check-out, lokalisasi peran dan versi aplikasi di profil.
- Phase 4: sebagian. Kontras otomatis lulus untuk 16 pasangan warna light/dark (`test/core/theme/contrast_test.dart`). APK debug sudah di-build. Screenshot perangkat 360/390px, text scale 1.3, dan uji visual dark mode belum bisa dijalankan karena perangkat tidak terhubung ke adb.
- Test: 242 test mobile lulus, `flutter analyze` bersih.
