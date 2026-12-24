# Google Play release guide - AJEYA

Everything in the repository that can be prepared for Play is prepared. The steps
marked **YOU** need your Google account, money, or legal decisions, so only you can do them.

## Status

| Item | State |
|---|---|
| Engine | Godot 4.5.1 (target SDK 35, min SDK 24, arm64 + armv7) |
| Build format | Android App Bundle (.aab) via Gradle; `export_presets.cfg`, preset "Android" |
| Billing | Google Play Billing Library 8 via the official Godot plugin 3.1 (`addons/GodotGooglePlayBilling`, built from source) and `scripts/managers/store.gd` |
| Signing | Release keystore is **not** in the repo. Passed in at export time by environment variables (below) |
| Store listing text, privacy policy draft, data safety answers, content rating notes | This file + `documentation/store/` |
| Tested on a real phone | **No.** Nothing has run on a device yet. Do the internal-testing step before any public release |

## 1. YOU: decide the package name (permanent)
The preset uses `in.ajeya.game`. Once you upload the first build, the package name can
never change. If you own a domain, use it reversed (for example `com.yourstudio.ajeya`).
Change `package/unique_name` in `export_presets.cfg` before the first upload.

## 2. YOU: create your upload key (once, keep it safe)
```bash
keytool -genkeypair -v -keystore ajeya-upload.keystore -alias upload -keyalg RSA -keysize 2048 -validity 10000
```
Keep the file and both passwords in a password manager and a backup. Never commit it.
With Play App Signing (the default), Google holds the real app signing key and this
is only the upload key; if you lose it, Play support can reset it.

## 3. Build the release bundle
Requirements on the build machine: Godot 4.5.1 + its export templates, JDK 17, Android SDK
(platform 35, build-tools 35.0.0, NDK 28.1.13356709). In Godot: Editor Settings >
Export > Android: set the SDK and JDK paths. Then:
```bash
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/ajeya-upload.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=upload
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD='your password'
godot --headless --path . --export-release Android build/ajeya.aab
```
(First time only, in the editor: Project > Install Android Build Template.)
Raise `version/code` by 1 for every upload.

## 4. YOU: Play Console
1. Create a developer account (one-time USD 25; identity verification takes days).
   New personal accounts must run a **closed test with at least 12 testers for 14 days**
   before they can apply for production access.
2. Create app: name "AJEYA: Legends Who Never Bowed", default language, Game, Paid or Free:
   **Free** (with in-app purchases).
3. App content: privacy policy URL (host `documentation/store/privacy_policy.md` as a web
   page), ads = **No**, app access = no login, content rating questionnaire (notes below),
   target audience, data safety (answers below), government apps = no, financial features = no.
4. Store listing: texts from `documentation/store/listing.md`, icon 512x512, feature graphic
   1024x500 and at least 2 phone screenshots (`documentation/store/` has drafts).
5. Monetise > Products > In-app products: create the four products below, set prices,
   activate them.
6. Testing > Internal testing: upload the .aab, add your Gmail as tester, add yourself as a
   licence tester (Setup > Licence testing) so purchases are free test purchases.
   Install from the opt-in link and test every purchase and "Restore purchases".
7. Closed test (12+ testers, 14 days) > apply for production > release.

## In-app products (one-time, non-consumable)
| Product ID | Gives | Suggested price |
|---|---|---|
| `weapon_urumi` | Urumi | INR 149 |
| `weapon_agni_khanda` | Agni Khanda | INR 199 |
| `weapon_suvarna_talwar` | Suvarna Talwar | INR 249 |
| `armoury_bundle` | all three | INR 399 |

IDs must match `scripts/managers/store.gd` and `data/armoury.gd`. Purchases are
acknowledged by the game (Play refunds unacknowledged purchases after 3 days).
Balance rule kept in code: every level can be won with the free Talwar.

## Data safety answers (as the game is built today)
- Data collected: **none**. Data shared: **none**. The game has no analytics, no ads, no
  accounts and no internet permission of its own; progress is saved only on the device.
- Purchases are handled by Google Play. The game stores which products you own on the device.
- If you add analytics, ads, crash reporting or cloud saves later, these answers change.

## Content rating notes (questionnaire)
- Violence: fantasy/historical combat with swords, **no blood or gore**; defeated enemies
  kneel and fade. Expect IARC 12+ / PEGI 12 (stylised violence against human characters).
- No sexual content, no gambling, no user-generated content, no chat, no location.
- In-app purchases: yes (digital items).
- Historical figures and events, with labels separating history, tradition and fiction.

## Known gaps before a public launch
- No device testing (performance of the 3D preview on low-end phones is unknown; the 2D
  game should run well).
- App icon and store art are placeholders made from in-game art.
- Historical text for three heroes is not source-checked (`HISTORICAL_REFERENCES.md`).
- Placeholder audio. No localisation (Hindi and others).
- The 3D mode is a one-level preview, clearly labelled as such in game.

## Play Games Services (achievements, leaderboards) - optional, recommended
The game already tracks 23 achievements and Endless / Daily Raid scores on the device.
To show them in Google Play Games (and give players leaderboards to compete on):
1. Play Console > Play Games Services > Setup: create the project (OAuth consent screen,
   Android credential with your app signing SHA-1 from Play Console > App integrity).
2. Create 2 leaderboards ("Endless Valour" - high score; "Daily Raid" - high score, optionally
   reset daily) and 23 achievements named as in `scripts/managers/meta.gd` (ACHIEVEMENTS).
3. Paste the Play ids into `PLAY_IDS` in `scripts/managers/play_games.gd`.
4. Move `tools/play_games_addon/GodotPlayGameServices` to `addons/`, enable it in Project
   Settings > Plugins, and set Export > Android > `godot_play_game_services/game_id`
   (the numeric project id). **Do not enable it without the id: the Android build fails.**
5. Data safety: Play Games collects data under Google's own policy; declare
   "App interactions / In-game achievements & leaderboards (via Google Play Games)".

## Daily reminders (not built yet)
A local "your daily reward is ready" notification would help retention. The open-source
plugin found (kyoz/godot-local-notification, MIT) uses Godot's older plugin format, so it
was not added. A small Godot 4.5 v2 plugin (or a newer release of that one) is the next step.
