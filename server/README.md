# The arena's server

Finds two players who fit, passes on what their thumbs do, plays the same duel along and alone says who has won.
One small program (the duel's own rules, run by Godot without a picture), one UDP port, one file with the players.

**Needs:** a small Linux machine (Ubuntu 24.04, 1 GB of memory) with a public address, near the players: Mumbai first. UDP port 47800 open.
Web hosts that only take web requests (Vercel, Cloudflare Workers, Replit and the like) cannot run it.

1. Rent the machine. Allow **UDP 47800** in its firewall. Best also a name for its address (`arena.yourname.com`), so that the machine can be changed later without a new game.
2. On it, as one command:
```bash
curl -fsSL https://raw.githubusercontent.com/unpairedelectron/prince-of-india/claude/sharp-albattani-8tljcb/server/install.sh | sudo BRANCH=claude/sharp-albattani-8tljcb bash
```
3. Put `name:47800` into `ajeya/arena_server` in `project.godot` and build the game. Only then does it show "Find an opponent" in place of "coming soon". What else belongs to that update: `documentation/PLAY_STORE.md`, Data safety.

**Bring up to date:** the same command. It throws running duels away: do it when few play. When `DuelMen.RULES` has gone up, players with the old game are told to update.
**What it does now:** `journalctl -u ajeya-arena -n 20` (a line a minute: waiting, duels, fought, void).
**The players:** `/var/lib/ajeya-arena/players.json`: random number, strength, duels. Copy it away once a day; whoever deletes his record must vanish from the copies too.
**Try it at home:** `sh server/pack.sh /tmp/arena`, then `godot --headless --path /tmp/arena --import` and `godot --headless --path /tmp/arena`; a debug build of the game finds it with `ARENA_SERVER=127.0.0.1:47800`.
