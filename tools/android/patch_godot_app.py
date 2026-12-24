#!/usr/bin/env python3
"""Adds AJEYA's exit recorder to the Godot Android build template.

android/build/ is generated (and gitignored), so run this once after
"Install Android Build Template":  python3 tools/android/patch_godot_app.py

At launch the app asks Android why its previous processes died
(ApplicationExitInfo: native crash, Java crash, low memory, not responding...)
and writes the answer to files/exit_info.txt (user://exit_info.txt), with the
readable part of the native crash trace. Uncaught Java exceptions are written
to files/java_crash.txt. CrashGuard adds both to the crash report.
"""
import pathlib, sys

p = pathlib.Path(__file__).resolve().parents[2] / "android/build/src/com/godot/game/GodotApp.java"
s = p.read_text()
if "recordExits" in s:
    sys.exit("already patched")
s = s.replace("	@Override\n	public void onCreate(Bundle savedInstanceState) {\n", '''	private void write(String name, String text) {
		try (java.io.FileOutputStream f = new java.io.FileOutputStream(new java.io.File(getFilesDir(), name))) {
			f.write(text.getBytes("UTF-8"));
		} catch (Throwable ignored) {
		}
	}

	/** Why did the last processes die? Android keeps the answer (API 30+). */
	private void recordExits() {
		if (android.os.Build.VERSION.SDK_INT < 30) {
			return;
		}
		try {
			android.app.ActivityManager am = (android.app.ActivityManager)getSystemService(ACTIVITY_SERVICE);
			StringBuilder out = new StringBuilder();
			int n = 0;
			for (android.app.ApplicationExitInfo i : am.getHistoricalProcessExitReasons(getPackageName(), 0, 4)) {
				out.append("reason=").append(i.getReason()).append(" status=").append(i.getStatus())
						.append(" pss=").append(i.getPss() / 1024).append("MB time=").append(i.getTimestamp())
						.append(" ").append(i.getDescription()).append("\\n");
				if (n++ == 0) {
					try (java.io.InputStream in = i.getTraceInputStream()) {
						if (in != null) {
							out.append(readable(in));
						}
					}
				}
			}
			write("exit_info.txt", out.toString());
		} catch (Throwable t) {
			write("exit_info.txt", "exit info unavailable: " + t);
		}
	}

	/** Native traces are a binary protobuf: keep its readable strings. */
	private static String readable(java.io.InputStream in) throws java.io.IOException {
		StringBuilder out = new StringBuilder();
		StringBuilder run = new StringBuilder();
		int c;
		int read = 0;
		while ((c = in.read()) != -1 && read++ < 400000 && out.length() < 7000) {
			if (c >= 32 && c < 127) {
				run.append((char)c);
			} else {
				if (run.length() >= 5) {
					out.append(run).append("\\n");
				}
				run.setLength(0);
			}
		}
		return out.toString();
	}

	@Override
	public void onCreate(Bundle savedInstanceState) {
		recordExits();
		final Thread.UncaughtExceptionHandler previous = Thread.getDefaultUncaughtExceptionHandler();
		Thread.setDefaultUncaughtExceptionHandler((t, e) -> {
			write("java_crash.txt", "thread " + t.getName() + "\\n" + Log.getStackTraceString(e));
			if (previous != null) {
				previous.uncaughtException(t, e);
			}
		});
''')
assert "recordExits" in s
p.write_text(s)
print("patched", p)
