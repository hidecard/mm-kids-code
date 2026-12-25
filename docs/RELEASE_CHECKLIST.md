# Release Checklist — Mm Kids Code

No release is "done" on CI green alone. Every item below is checked on
the actual artifact a user will install, and anything not checked is
written down as not checked in the release report.

## Before tagging

- [ ] `flutter analyze` clean and `flutter test` green in CI
      (`.github/workflows/build.yml`: analyze-test, android, windows,
      macos jobs).
- [ ] Version in `pubspec.yaml` bumped and named by the owner
      (e.g. `1.0.0+1`); release tag matches (`v1.0.0`).
- [ ] README lesson count filled with the real count from
      `assets/content/lessons.json` (no `{{LESSON_COUNT}}` token left).
- [ ] Content counts verified against the shipped JSON (chapters,
      lessons, challenges, checkpoints) — no invented numbers.

## Phone gate (Redmi Note 13 Pro, real device)

Install the exact release APK and check, in order:

- [ ] **Icon**: launcher shows the blocks + rocket icon (not the default
      Flutter icon), sharp at home-screen size, adaptive-icon mask does
      not crop the rocket or blocks.
- [ ] **First frame**: app opens to a rendered home screen — no black
      screen, no white flash hang, Burmese text renders in
      NotoSansMyanmar (no tofu boxes).
- [ ] **Core loop**: open a free lesson → starter blocks load → press
      Run → sprite moves/draws on the stage and the running block
      highlights → challenge check passes/fails honestly → checkpoint
      quiz answers and records progress.
- [ ] **Playground**: add blocks from the palette, reorder, edit a
      number, Run/Stop, save a project, close and reopen the app,
      project and progress still there.
- [ ] **Free/Pro gate**: Move + Draw open without a key; a Pro chapter
      shows the lifetime screen (19,000 MMK, Telegram @hidecard1,
      device code visible); a valid key unlocks, a wrong key is
      rejected with a clear message.
- [ ] Language toggle MY/EN switches the whole UI; dark mode follows
      the system setting; layout checked at phone width in both.
- [ ] Airplane mode: everything above still works (offline claim).

## Desktop artifacts

- [ ] Windows zip: exe starts, icon shows in Explorer/taskbar, core
      loop (lesson + Run) works with mouse.
- [ ] macOS zip (when the runner provides it): app starts, icon shows
      in Dock/Finder, core loop works. If macOS was skipped/failed in
      CI, the release notes say so plainly.

## Publish

- [ ] Tag `v*` pushed (or release workflow run manually with the tag);
      `.github/workflows/release.yml` publish job green.
- [ ] GitHub Release assets downloaded back and sizes sanity-checked
      (APK / Windows zip / macOS zip present as claimed).
- [ ] Release notes state what is new, what is free vs Pro, and any
      honest limitations (e.g. macOS asset pending, phone QA status).
