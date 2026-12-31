# Google Play release guide - AJEYA
For 1.11.1 (code 55). **YOU** marks what needs your Google account, your key or your decision.

## Where it stands
| Item | State |
|---|---|
| Android version | Built for Android 16 (API 36), which Play asks of new apps since 31 August 2026; runs from Android 7 |
| Bundle | `.aab`, arm64 and armv7, filed as a game; **all seven chapters inside**; permission: vibration only |
| For sale | Nothing. The billing plugin is not in the build. Gold in the game comes from playing only. A design for later: `BILLING_DESIGN.md` |
| Back, calls, app switching | Back pauses a fight; leaving the game pauses it |
| Weaker phones | Settings > Picture and Detail; "Automatic" drops the costly things step by step when a phone cannot keep up |
| Listing, icon, wide picture, screenshots, privacy text | `documentation/store/` and `assets/ui/store/` |
| Tried on phones | The owner's Galaxy S24 Ultra; a moto g34 5G closed 1.10.1 once, and 1.10.2 was then played without a crash (30 Dec 2026). 1.11.0 works on the owner's phone (31 Dec 2026). 1.11.1 differs from it only in the privacy page |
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
2. App content: privacy policy address https://www.globalainews.in/ajeya/privacy-policy/ (its text: `documentation/store/privacy_policy.md`), ads **no**, login **no**, audience 13 and over, content rating and data safety as below.
3. Developer page: icon and header in `documentation/store/developer_page/`.
4. Store listing from `documentation/store/listing.md` with the pictures named there.
5. Testing > Closed testing: upload the bundle, add 12 or more testers by email. After 14 days: apply for production.

## Data safety answers
**First release, online duels "coming soon":** data collected **none**, shared **none**, no internet permission; privacy policy `store/privacy_policy.md`;
"users interact" **no**. The store page (text, pictures, video) must not mention online play: it is not there yet.

**The update that switches it on**, all together: server running, `ajeya/arena_server` in `project.godot`, `permissions/internet=true` in presets
"Android" and "Android Unsigned", `store/privacy_policy_online.md` in place of the other, the answers below, "users interact" **yes**.

With the arena online (my reading of the form; YOU check it):
- Collected: **User IDs** (a random number) and **other actions in the game** (strength, number of duels). Purpose: app functionality. Optional: yes, only for who looks for an opponent.
- Shared: **none**. Encrypted in transit: **no** (signed, not encrypted).
- Deletion: in the game, Arena > Delete my arena record; the web page for it is **YOU**.

## Content rating answers
Fighting with swords and bows against human characters; no blood, no gore (a blow raises pale dust); the beaten fall or kneel. No sexual
content, gambling, chat, location, or purchases. "Users interact": see Data safety; players could send each other nothing but the fight. Real historical persons and events, labelled.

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
- The small test APK (not the bundle) still downloads chapters 2 to 7 from the GitHub release `extras`. Keep its files while anyone uses such an APK.
- **YOU:** the Hindi (1,449 lines, about 12,800 words, `data/hindi.json`) was written by the developer's assistant and has not been read by a native speaker. Have it read before the public release; `documentation/hindi/hindi_review.csv` has both languages side by side. The history lines matter most.
- The licences stay in English, on purpose.
- **YOU: Kling's terms** (Paid Service and User Policy, on kling.ai): may pictures from the paid plan be sold in a game, must their name or mark stay, and what holds after the plan ends? Not readable from the build machine. Keep a copy of the terms and the receipt of the plan.
- The privacy text also stands in the game (Credits > Privacy), as Google asks. Change both together.
