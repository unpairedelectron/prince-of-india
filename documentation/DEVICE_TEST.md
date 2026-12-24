# Device test: AJEYA 0.4.1-debug on the Galaxy S24 Ultra

Status: **nothing has been confirmed on a phone yet.** The build is
`build/ajeya-debug.apk` (not in git). It installs beside the normal game as
"AJEYA Debug" (`in.ajeya.game.debug`), so do **not** uninstall 0.4.0 first:
Android may still hold the record of why it crashed.

## 1. What 0.4.0 changed (commit 1063e4a, compared with 0.3.1)

38 files, +2308 lines. It added the 2.5D Haldighati chapter (`scripts/side/`),
the Chetak model, the painted, ink-outline and flag shaders, mounted combat in
`hero3d.gd`, a breadcrumb heartbeat every 5 s in `crash_guard.gd`, and one
"Play: Haldighati" button in the menu. **It did not change `audio.gd`.**

## 2. The crash

### Confirmed
- The S24 Ultra report shows 0.4.0 at 60 fps at 22.8 s, then nothing. The next
  5 s heartbeat never came and no pause/close was logged, so the process died
  between 22.8 s and about 27.8 s. That is all the phone has told us.
- `audio.gd` set each music loop's end one sample too far, so the engine read
  2 bytes past the end of the music **each time a track repeated**. A memory
  checker reported this read on the real 0.4.0 files and engine (4.5.1).
- With memory arranged so that nothing readable follows a large block, 0.4.0's
  music code crashes (signal 11) at the first repeat. The same code with the
  loop end one sample earlier does not, and nor does the current Ogg music.
- The bug dates from the first version (14 November), so every APK had it.
- Every looping track is 16 s long. The ride music starts just after 6.4 s, so
  its first repeat is just after 22.4 s, next to the last heartbeat.

### Strong hypothesis, not confirmed
- That bad read is what killed 0.4.0 on the phone. Android's allocator is
  designed to put large blocks next to a protected page, but whether it did so
  for this block on this phone is not known. The crash was reproduced on a PC
  with an imitation of that layout, not on Android.
- The 0.3.1 report (died in the menu, which also plays a 16 s loop) would fit.
  It has no heartbeat, so its time of death is unknown.

### Still open if the new build also dies
Graphics driver fault, memory kill, app not responding, or a fault on arrival
at one place in the level. The logs below tell these apart.

### Other defects found on the way and changed in this build
- 0.4.1 never declared the vibration permission. The engine would have asked
  Android for it on hits. Introduced after 0.4.0, so not the old crash.
- After dying to Bahlol Khan you came back outside the closed arena, stuck.
- Three sound names had no file; they now use the nearest existing sound.

### What was run on the PC
| Check | Result |
|---|---|
| Duel bots (2), start to finish, strict memory layout | both win in about 51 s, dying twice each on the way |
| Whole-chapter bots (2), strict memory layout | both reach the end (157 s and 161 s of game time) |
| `smoke`, `meta_test`, `combat_test` | 0 bad, 20/20, 28/28 |
| `physics3d` | **11/12**: the test expects captains to block at random; since 0.4.1 they block by a rule |
| Crash report after a forced kill | keeps everything up to the last second |
| Android side (exit reasons, Java crash file, performance) | **not run: needs the phone** |

## 3. Test A: no computer needed (about 10 minutes)

1. **Old game first.** Open the *old* AJEYA (0.4.0), close any pop-up, and leave
   the menu alone for 60 seconds. Note whether it closes, and after how many
   seconds. If the music theory is right it should die about 16 s after the
   music starts. If it survives 60 s, the theory is weaker.
2. **Install** `ajeya-debug.apk`: open it in My Files and allow installs from that app.
   If Samsung refuses: Settings > Security and privacy > Auto Blocker > off.
   Turn it back on afterwards.
3. Open **AJEYA Debug**:
   - T1: leave the menu alone for 60 s.
   - T2: tap **TEST: Duel** and fight for at least 60 s. Do it three times, and
     let Bahlol Khan beat you once: you must come back inside the arena.
   - T3: tap **Play: Haldighati** and play for 3 minutes or to the end.
   - T4: during a fight press Home, wait 10 s, and return.
4. **If it closes:** note the test and roughly what was happening. Open AJEYA
   Debug again *once*, tap **Copy crash report**, and paste it to me.

## 4. Test B: with a computer and USB cable (best evidence)

1. Phone: Settings > About phone > Software information > tap **Build number**
   7 times. Then Settings > Developer options > **USB debugging** on.
   (Auto Blocker must be off, or this is greyed out.)
2. Computer: download "SDK Platform-Tools" from
   <https://developer.android.com/tools/releases/platform-tools>, unzip it, put
   `ajeya-debug.apk` in that folder and open a terminal there. On Mac or Linux,
   and in Windows PowerShell, type `./adb` instead of `adb`.
3. Plug in the phone, accept "Allow USB debugging?", and check that it is listed
   as `device`:

```bash
adb devices
```

4. **Before anything else**, save Android's record of the old crashes:

```bash
adb shell dumpsys activity exit-info in.ajeya.game > old_exit.txt
```

5. Install, then enlarge and clear the log:

```bash
adb install -r ajeya-debug.apk
```

```bash
adb logcat -G 16M
```

```bash
adb logcat -b all -c
```

6. Do T1 to T4 above. While a duel is running, also save:

```bash
adb shell dumpsys meminfo in.ajeya.game.debug > memory.txt
```

7. Right after a crash, or at the end if there is none, and **before reopening the game**:

```bash
adb logcat -d -b main,system,crash > log.txt
```

```bash
adb shell dumpsys activity exit-info in.ajeya.game.debug > new_exit.txt
```

```bash
adb exec-out run-as in.ajeya.game.debug cat files/breadcrumbs.txt > breadcrumbs.txt
```

`log.txt` covers other apps on the phone too. Send it to me here only; do not
post it publicly.

## 5. What to send back
- Old game: closed after __ s, or survived 60 s.
- T1, T2 (three runs), T3, T4: OK, or closed after about __ s.
- Smooth or jerky? Did the phone get hot?
- The five files, or the pasted crash report.
- One screenshot of the duel.

The crash counts as fixed only when T1 to T4 all pass on the phone.
