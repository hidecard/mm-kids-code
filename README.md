# Mm Kids Code

**Block coding for Myanmar kids aged 7–12** — tap colourful blocks to add
them (no dragging needed), press **Run**, and watch the sprite move, draw,
talk and play on the stage.
Burmese first (English toggle), step-by-step lessons, and a free Playground
for making your own projects. Fully **offline**: no account, no ads, no
internet needed. Android + Windows + macOS (Flutter).

> မြန်မာအကျဉ်း: အသက် ၇–၁၂ နှစ် မြန်မာကလေးများအတွက် block coding app ဖြစ်သည်။
> အရောင်စုံ block များကို နှိပ်ထည့်ပြီး **Run** နှိပ်လိုက်လျှင် sprite က ရွေ့၊ ပုံဆွဲ၊
> စကားပြော၊ ကစားပြသည်။ မြန်မာဘာသာ အဓိက (English ပြောင်းလို့ရ)၊ အဆင့်ဆင့်
> သင်ခန်းစာများ ပါပြီး ကိုယ်ပိုင် project လုပ်ရန် Playground အခမဲ့ ပါသည်။
> လုံးဝ **Offline** — account မလို၊ ကြော်ငြာ မပါ၊ internet မလိုပါ။


## What's inside

- **8 chapters, 128 lessons** — every lesson is step by step,
  with starter blocks loaded into the editor, a **challenge** to solve and a
  **checkpoint quiz** at the end:

  | # | Chapter | | # | Chapter |
  |---|---|---|---|---|
  | 1 | Move (free) | | 5 | Variables |
  | 2 | Draw (free) | | 6 | Animation |
  | 3 | Loops | | 7 | Games |
  | 4 | If / decisions | | 8 | Art & Music |

- **26 block types**: move, turn, go to x/y, set x, set y, glide, bounce if
  on edge, say, wait, pen down/up, pen colour, pen size, clear, repeat,
  forever, if touching edge, if x greater than (with else), set variable,
  change variable, show, hide, set size, next costume, beep.
- **Playground editor (always free)**: tap blocks to add them, reorder with
  up/down, edit numbers and text, Run/Stop, and watch each running block
  light up while the sprite acts it out on the stage.
- **Projects**: save, load and delete your own creations on the device;
  export/import as JSON.
- **Progress** is kept on the device only — chapters done, lessons done,
  simple streak. No account, nothing leaves the phone/computer.
- **Parent report + certificates** (Settings, behind a grown-up arithmetic
  check — no PIN stored): progress for each of the 8 chapters
  (passed / practice needed / not started, with checkpoint-quiz %), an
  optional child name kept only on the device, and an offline completion
  certificate per chapter plus a final certificate for all 128 lessons.
  Certificates export as a PNG file and as copyable text, only when the
  parent taps export; the app uploads nothing. A certificate only records
  completion inside Mm Kids Code — it is not an accredited qualification.
- **Burmese UI by default**, English toggle. Dark mode follows the system.

## Free vs Pro

| Tier | Price | Includes |
|---|---|---|
| Free | Free forever | Move + Draw chapters, the full Playground with all 26 blocks, projects |
| Pro | **19,000 MMK lifetime** | All 8 chapters and every lesson |

Pro is a one-time lifetime licence, **1 device 1 key**: the app shows a
device code, you send it on Telegram to **[@hidecard1](https://t.me/hidecard1)**,
and you get back a key for that device. Activation is fully offline (type the
key into the app). Note: reinstalling the app or changing device creates a
new device code, so a new key is needed — keep your purchase message.

**Families / siblings:** one key covers one device, and every child in the
family may use Pro on that same device (progress is shared on that device).
A second phone/computer needs its own key.

> မြန်မာ: Move + Draw chapter နှင့် Playground (block ၂၆ မျိုးလုံး) ကို ထာဝရ
> အခမဲ့ သုံးနိုင်သည်။ Chapter ၈ ခုလုံး ဖွင့်ရန် Pro **19,000 MMK** (lifetime
> တစ်ခါဝယ်၊ 1 device 1 key) ဖြစ်သည်။ App ထဲက device code ကို Telegram
> **@hidecard1** သို့ ပို့ပြီး key ရယူပါ။ App ပြန်တင်လျှင်/ဖုန်းပြောင်းလျှင်
> device code အသစ် ဖြစ်သောကြောင့် key အသစ် လိုပါသည်။
> မောင်နှမများ တူတဲ့စက်မှာ Pro ကို အတူ သုံးနိုင်ပါသည် (တိုးတက်မှုက
> အဲဒီစက်ထဲမှာ မျှဝေထားပါသည်)။ စက်မတူလျှင် key သီးခြား လိုပါသည်။

## AtuThin Ecosystem

Mm Kids Code is the first step of the AtuThin learning ladder:

**Mm Kids Code** (blocks, ages 7–12) → **Mm Code** (real Python / JavaScript /
HTML-CSS / SQL with Burmese exercises) → **[atuthin.com](https://www.atuthin.com/)**
(free step-by-step courses for everyone).

See [docs/ECOSYSTEM.md](docs/ECOSYSTEM.md) for the full picture and
[docs/PRIVACY.md](docs/PRIVACY.md) for privacy (short version: the app
collects nothing).

## Changelog

- **v1.2.0** — Parent report + certificates (Settings, behind a grown-up
  arithmetic check): per-chapter progress with checkpoint-quiz %, optional
  child name kept on-device, offline completion certificate per chapter
  plus a final certificate for all 128 lessons (PNG / copyable text export).
  Android + Windows; macOS remains v1.1.0 until a macOS build is published.
- **v1.1.0** — 8 chapters, 128 lessons, 26 block types, tap-to-add blocks
  (no dragging), free Playground, Pro 19,000 MMK lifetime (1 device 1 key).

## Build

```bash
flutter pub get
flutter analyze
flutter test
flutter run                 # Android / Windows / macOS device
flutter build apk --release
flutter build appbundle --release
flutter build windows --release
flutter build macos --release
```

CI (`.github/workflows/build.yml`) runs analyze + test, then builds Android
APK/AAB, Windows and macOS artifacts. Releases are published from
`.github/workflows/release.yml` on a `v*` tag (or manual run).

Content is data, not code: chapters and lessons live in `assets/content/`
(`chapters.json`, `lessons.json`) and are own-written for Myanmar kids.

## Licence

MIT — see [LICENSE](LICENSE). The block/sprite artwork in this app is
original to Mm Kids Code.
