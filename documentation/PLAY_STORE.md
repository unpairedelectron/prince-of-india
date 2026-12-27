# Google Play release guide - AJEYA
For 1.3.1 (code 35). **YOU** marks what needs your Google account, your key or your decision.

## Where it stands
| Item | State |
|---|---|
| Android version | Built for Android 16 (API 36), which Play asks of new apps since 31 August 2026; runs from Android 7 |
| Bundle | `.aab`, arm64 and armv7, filed as a game; permissions: internet, vibration |
| For sale | Nothing. The billing plugin is not in the build. Gold in the game comes from playing only. A design for later: `BILLING_DESIGN.md` |
| Back, calls, app switching | Back pauses a fight; leaving the game pauses it |
| Weaker phones | Settings > Picture; "Automatic" lowers the 3D picture when a phone cannot keep up |
| Listing, icon, wide picture, screenshots, privacy text | `documentation/store/` and `assets/ui/store/` |
| Tried on phones | One: the owner's Galaxy S24 Ultra |
| Key, Play account, closed test | **YOU**, below |

## 1. YOU: the Play account
play.google.com/console, one payment of USD 25, and a check of your identity that can take days. A new
personal account must first run a **closed test: at least 12 testers, opted in for 14 days without a
break**, and can then apply for production. So start it early.

## 2. YOU: the package name, for ever
`in.ajeya.game`. It cannot be changed after the first upload.

## 3. YOU: your key, once
On your own computer, with a Java JDK (17 or newer) installed:
```bash
keytool -genkeypair -v -keystore ajeya-upload.keystore -alias upload -keyalg RSA -keysize 2048 -validity 10000
```
Keep the file and its password safe, twice. Never commit it, never send it.

## 4. Sign the bundle
The bundle is handed over unsigned, so that the key never leaves your computer:
```bash
jarsigner -keystore ajeya-upload.keystore ajeya-unsigned.aab upload
```
Then upload that file. Play signs the app itself afterwards (Play App Signing).

## 5. YOU: in the Play Console
1. Create the app: name, English, Game, **Free**.
2. App content: privacy policy address (put `documentation/store/privacy_policy.md`, filled in, on a public
   page), ads **no**, login **no**, audience 13 and over, content rating and data safety as below.
3. Store listing from `documentation/store/listing.md` with the pictures named there.
4. Testing > Closed testing: upload the bundle, add 12 or more testers by email. After 14 days: apply for production.

## Data safety answers
Data collected: **none**. Data shared: **none**. The only connection fetches chapters 2 to 7 from a public
GitHub release. These files hold pictures, models and music and no program code. Internet addresses seen by
GitHub are not received by us. Answer again if analytics, ads or accounts are ever added.

## Content rating answers
Fighting with swords and bows against human characters; no blood, no gore (a blow raises pale dust); the beaten fall or kneel. No sexual
content, gambling, chat, location, or purchases. Real historical persons and events, labelled.

## Building
Godot 4.5.2 with its export templates, JDK 17, Android SDK platforms 35 and 36, build-tools 35.0.1.
Once after "Install Android Build Template": `python3 tools/android/patch_godot_app.py` (API 36, Back, exit recorder).
Raise `version/code` for every upload.
```bash
godot --headless --path . --export-release "Android Unsigned" build/ajeya-unsigned.aab
```
Preset "Android" makes the same bundle signed, if the key is given by `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`,
`_USER` and `_PASSWORD`.

## Still open before a public launch
- Phones other than the S24 Ultra, above all a cheap one with 3-4 GB of memory.
- An academic check of the points marked in `HISTORICAL_REFERENCES.md`.
- The download depends on the GitHub release `extras` staying public. Never remove its files while a version uses them.
- English only.
