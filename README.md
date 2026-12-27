# AJEYA: Legends Who Never Bowed
A 2.5D sword-fighting game for Android about Maharana Pratap of Mewar: 3D fighters on a 2D path.
Godot 4.5.2, GDScript. ("Ajeya" means unconquered.)

Seven chapters (six of Pratap, one of his son Amar Singh), played in order or picked from a map: Haldighati (1576), the Aravalli hills, Dewair (1582), Kumbhalgarh,
Udaipur, Chavand. Each ends in a duel with its commander and has events of its own: Chetak against a war elephant, a raft
on a flooded river, a chase over the roofs, a ford held with a bow. After Haldighati there is an endless ring.
Free, no ads, nothing for sale.

- `scripts/side/`: the game. `scripts/3d/`: fighters and combat. `scripts/ui/`, `scripts/managers/`: menu, map, saving, download.
- `documentation/CAMPAIGN_PLAN.md`: chapter by chapter. `TEST_RESULTS.md`: what was tested and what was not.
- `documentation/HISTORICAL_REFERENCES.md`: what is record, what is tradition, what is invented.
- `documentation/DOWNLOADS.md`: the Play bundle holds every chapter; only the small test APK (under 80 MB) downloads chapters 2 to 7.
- `documentation/PLAY_STORE.md`: the way to Google Play. `ASSET_MANIFEST.md`, `AUDIO_CREDITS.md`: sources and licences.

Open the folder in Godot and press F5. Keys: A/D move, Space jump, J attack (hold: heavy), K block, L dodge, Esc pause.
Tests: `godot --headless --fixed-fps 60 res://tests/<name>.tscn`.

The earlier 2D game (29 levels, four heroes) is still in the code (`scripts/environments/`, `data/campaigns.gd`) but is not
offered in the menu.
