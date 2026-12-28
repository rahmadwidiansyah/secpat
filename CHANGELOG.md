# Changelog

## [0.5.2](https://github.com/rahmadwidiansyah/secpat/compare/v0.5.1...v0.5.2) (2026-12-28)

### Perbaikan bug

* **mobile:** handle sos recipient count and emergency fallback ([0cfd154](https://github.com/rahmadwidiansyah/secpat/commit/0cfd154b2d16bd0a946ca1e3d3456573ec87822d))
* **security:** add ip backstop for api auth sos rate limits ([9806f2a](https://github.com/rahmadwidiansyah/secpat/commit/9806f2a4fd269ed10881ab0eb20b31a4c6bebf45))
* **security:** isolate api auth and sos rate limits ([fa0d5a5](https://github.com/rahmadwidiansyah/secpat/commit/fa0d5a50b3616a94587fc1df23f5ff1e5f45c413))
* **sos:** re-alert repeated sos with cooldown and recipient reset ([8ea9dc2](https://github.com/rahmadwidiansyah/secpat/commit/8ea9dc2e95104aee4348364639b87b41e6c24c4d))

### Pengujian

* **mobile:** stabilize task history date filter test ([6ea8232](https://github.com/rahmadwidiansyah/secpat/commit/6ea82321efeea607ab270278e24b55bf8f2da8fa))

### CI

* add required checks before release ([c9911fc](https://github.com/rahmadwidiansyah/secpat/commit/c9911fc88c42457332fe6cf85deea0cb5515654c))
* create laravel cache directories before composer install ([638fd0d](https://github.com/rahmadwidiansyah/secpat/commit/638fd0d7519b77122ed70496ba86378e61911443))
* use php 8.4 for server checks ([72164c1](https://github.com/rahmadwidiansyah/secpat/commit/72164c1372d347f07b817cd7f85ffdd4a9bdaff5))

## [0.5.1](https://github.com/rahmadwidiansyah/secpat/compare/v0.5.0...v0.5.1) (2026-12-28)

### Perbaikan bug

* **dashboard:** correct beranda urgent counts and sidebar layout ([64d3b00](https://github.com/rahmadwidiansyah/secpat/commit/64d3b00f9ee5ef14f41801b47c7b6d5c4aeb9d3f))

## [0.5.0](https://github.com/rahmadwidiansyah/secpat/compare/v0.4.0...v0.5.0) (2026-12-28)

### Fitur baru

* **mobile:** add actionable background urgent notifications ([05367f2](https://github.com/rahmadwidiansyah/secpat/commit/05367f239063fe4a9de4053d177cdd4cfab7056f))

### Perbaikan bug

* address pre-merge config and assignment review ([4f6ca81](https://github.com/rahmadwidiansyah/secpat/commit/4f6ca81fb5ea54775426b8ed9a24cace246587c2))
* **dashboard:** clean up config inconsistencies ([76de7ea](https://github.com/rahmadwidiansyah/secpat/commit/76de7ea910622730e4cd0db6d6ec5aa83714d8b7))
* **dashboard:** clean up patrol detail and incident labels ([9b7daab](https://github.com/rahmadwidiansyah/secpat/commit/9b7daab7137a1ba8b51124e5b3c6a0737c127706))
* **dashboard:** harden config access and patrol validity ([abf90bd](https://github.com/rahmadwidiansyah/secpat/commit/abf90bd99b037819115a6d9c0c255e8c9c68113c))
* **dashboard:** improve UI UX accessibility and identity ([bde3099](https://github.com/rahmadwidiansyah/secpat/commit/bde30997d515af2ff7f20218fcc9cf341da8f870))
* **dashboard:** reduce duplicate schedule actions ([eb21d4c](https://github.com/rahmadwidiansyah/secpat/commit/eb21d4c82a3168028668f0b5a1e7c07bdb2c33fd))
* **dashboard:** simplify supervisor incident and patrol views ([54a2240](https://github.com/rahmadwidiansyah/secpat/commit/54a22409fdd9045ed6f6890d3066f03bcf80df31))
* **dashboard:** surface urgent and patrol attention issues ([e80b0eb](https://github.com/rahmadwidiansyah/secpat/commit/e80b0eb4a6bb39d7862c3579592a21e5084d2ea6))
* **mobile:** cache reporter name and align task and header status ([2532a9a](https://github.com/rahmadwidiansyah/secpat/commit/2532a9add8f07490313f7414d25f4f515f05dd3b))
* **mobile:** improve recap, sync, notifications, and task status UI ([f7c894f](https://github.com/rahmadwidiansyah/secpat/commit/f7c894f1993a8c9c2ec796a3e27f2fbfc1868ebf))
* **mobile:** polish profile, priority badge, and Indonesian dates ([8ab6c3c](https://github.com/rahmadwidiansyah/secpat/commit/8ab6c3c9d0678ae056c620d8c16805244afcefb6))
* **mobile:** unify incident page and finish P2 polish ([70f58f2](https://github.com/rahmadwidiansyah/secpat/commit/70f58f2c69a20a5332d0a82148ef349381ce1b92))
* **sos:** dedupe urgent alerts and throttle repeated sos ([fa7c200](https://github.com/rahmadwidiansyah/secpat/commit/fa7c2000e95a1f60efdf17f5de3972a77a195f9a))

### Housekeeping

* **mobile:** align default API base URL ([3f84cf7](https://github.com/rahmadwidiansyah/secpat/commit/3f84cf76556ad38a5736c3618c8439208072790e))

## [0.4.0](https://github.com/rahmadwidiansyah/secpat/compare/v0.3.1...v0.4.0) (2026-12-27)

### Fitur baru

* **dashboard:** show checkpoint evidence and tab alerts in patrol detail ([5d55e43](https://github.com/rahmadwidiansyah/secpat/commit/5d55e431a5165b2c815ab46cb085ea616212dd8d))
* **infra:** enable automatic pending migrations on container boot ([29d882d](https://github.com/rahmadwidiansyah/secpat/commit/29d882d203e7e2c61fa4c7fc9ee90266e9cb9af1))
* **infra:** merge auto-migration at container startup ([59eaf6f](https://github.com/rahmadwidiansyah/secpat/commit/59eaf6ff915fab161c4b3d3a99b2fae1047ac51d))
* **release:** unify monorepo semantic release pipeline ([e306691](https://github.com/rahmadwidiansyah/secpat/commit/e3066912d79177d865db656a8aff35e56fd09c65))
* **server:** accept unified v tag in Android updater ([42602d8](https://github.com/rahmadwidiansyah/secpat/commit/42602d85dcea2cbcd31023bb27dbad5665991235))
* **server:** add idempotent db:auto-migrate artisan command ([b7c386e](https://github.com/rahmadwidiansyah/secpat/commit/b7c386e664f2c375e893c144f38d4730a5caa1cd))

### Perbaikan bug

* **ci:** skip merge commits in commit lint ([9339826](https://github.com/rahmadwidiansyah/secpat/commit/9339826612da90b1dc135bb18cad6f2c71840466))
* **dashboard:** clarify admin forms and checkbox choices ([0b16c5f](https://github.com/rahmadwidiansyah/secpat/commit/0b16c5f399d7c65f7244425ddf888be7293b0c1c))
* **dashboard:** clarify route editor form and checkbox labels ([6d337b4](https://github.com/rahmadwidiansyah/secpat/commit/6d337b45ed542e49f59b6f19f94fc8c4b9d388c2))

### Dokumentasi

* **release:** add monorepo semantic release design and plan ([857beee](https://github.com/rahmadwidiansyah/secpat/commit/857beeeb7ade4bdabb819405c2a93c68970353af))

### Pengujian

* **mobile:** align shell tab semantics assertions ([907ea69](https://github.com/rahmadwidiansyah/secpat/commit/907ea69f92f24aeac1d1da19b7e8f2f7bdd413d4))
* **server:** verify advisory lock ordering, non-pgsql skip, and unlock error handling ([c27bd8c](https://github.com/rahmadwidiansyah/secpat/commit/c27bd8ca70b05d916fec3cdb5c39c97375968632))

### Gaya

* **mobile:** apply updated glass theme ([bb0c0ef](https://github.com/rahmadwidiansyah/secpat/commit/bb0c0ef3365fd2efdde6b831402a7a572be26b82))
* **mobile:** refresh shell top tabs ([7706844](https://github.com/rahmadwidiansyah/secpat/commit/7706844c06ce3b660805a8a22f74880a6df1d4ea))
* **mobile:** refresh tasks tab layout ([06fc966](https://github.com/rahmadwidiansyah/secpat/commit/06fc96629a9b52ba5af5ded8644f89d66bcd0451))
