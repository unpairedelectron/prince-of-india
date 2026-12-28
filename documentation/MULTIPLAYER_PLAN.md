# The Arena: duels between players

Written 28 Dec 2026. **Built and tested here: the duel, and finding an opponent anywhere over a server (`server/`).** No server is rented yet, and no two real phones have played. The rest is a plan. GAMEPLAY - FICTIONAL: the men of the arena never met like this.
Not legal or tax advice.

## In short
- **One against one, first to win two rounds**, about 80 seconds. Not four, not teams: a duel is what this game does best, and what a phone line can carry well.
- **Money never buys a win.** Everybody is equally strong. Gear, skills, spear and bow from the story do not count here. What is sold is how a man looks.
- **It must feel as if the other one stood in the same room.** Each phone runs the whole duel and corrects itself when news comes late.
- **The server keeps the score, not the phones.** It replays every ranked duel with the same rules and only believes its own result.
- **No chat, no voice, no names typed freely, no stakes.** That removes most of what goes wrong between strangers, and most of the law's worries.

## 1. The duel
| Button | Does | Beaten by |
|---|---|---|
| Cut (up to three in a row) | quick, little harm | a shield raised in the last moment: it throws him back and leaves him open |
| Shield | holds a cut, costs wind | the great blow, and patience: whoever hides runs out of wind |
| Great blow | goes through a shield | a quick cut into its long wind-up, or a dodge |
| Dodge | slips anything, even through him | whoever waits for its end |
| The sun | the blow of courage, once the ring is full | shield, dodge |

Eight men: Pratap, Amar Singh, Jhala Man, Rana Punja, Bahlol Khan, the Faujdar, the Qafila-Salar, the Harawal-Sardar. Who reaches further is slower; who hits harder tires sooner.
All eight are free from the first day. In 1,344 computer duels each man won between 43% and 60%. People will find what a computer does not: these numbers are changed from real results later (stage 3).

## 2. How two phones play one duel
1. `DuelCore` is the duel in whole numbers only: no physics, no chance, no clock of its own. The same presses give the same duel on every phone.
2. A phone sends only what its thumb did, one byte a tick, 60 times a second, with everything the other one has not confirmed yet. A lost packet costs nothing: the next one carries it too.
3. It does not wait. It assumes that the other one goes on as before, and shows that. When the truth differs, it goes back to that moment and plays it again before the next picture (`Rollback`).
4. A press takes effect 1 to 4 ticks later, by the line (17 to 67 ms).
5. If nothing is heard for a sixth of a second, the duel waits; after eight seconds the other one counts as gone.
6. Twice a second both compare a checksum. If they differ, the duel is broken off and counts for nobody. Never hidden.

**Measured** (two simulated phones, 40 s each, `duel_core_test`):

| Line | Taken back at most | Stood still |
|---|---|---|
| 60 ms there and back | 1 tick | never |
| about 120 ms, 3% lost | 4 ticks | never |
| about 200 ms, 3% lost | 7 ticks | never |
| 200 ms, uneven by another 100 ms, every fifth packet lost | 9 ticks | 0.7 s of 40 |
| one phone's clock 2% slow | 5 ticks | 0.8 s of 40 |

On every line both phones saw exactly the same duel. It takes 2 to 3 KB a second each way, about 0.3 MB for a duel. One step of the duel takes 4 millionths of a second on this computer.
**Not measured:** two real phones, a real mobile network, a warm phone after twenty duels.

Indian mobile lines are the reason for this care: Ookla is quoted with the highest jitter of all markets for India [1].

## 3. What stands between the phones
Phones on mobile networks can hardly reach each other directly [2], so a machine in between is needed.

| Part | What it does | Proposal |
|---|---|---|
| **Desk** | guest account, rating, matching, seasons, reports, what one owns | Nakama: open source, may be run on one's own server; has accounts, matching, leaderboards [3] |
| **Post** | passes the packets on, UDP, keeps the presses | a small program of our own |
| **Referee** | plays the presses again and says who has won | the game itself without a picture: the same `DuelCore`, so it cannot disagree with the phones |

- Nakama's own way of passing messages runs over a connection that waits for lost packets; for blows that is too slow. Hence our own post beside it.
- First place: **Mumbai**. A second one (Singapore, Europe) only when there are players.
- An old measurement of Nakama's makers: about 20,000 open connections on one processor with 3 GB [4]. The arena will not begin with a tenth of that. Prices of servers change: **I have not checked any**, and rent nothing without your word.

### As built
Smaller than the proposal: **one program** does all three (no Nakama), because a random number, a strength and a count are all it has to keep. Nakama or the like comes back into question with seasons and a shop.
Who presses "Find an opponent" waits in a queue. Every quarter of a second the server pairs the closest in strength: within 120 points at once, 20 more for every second, after 45 s anybody. Up to 200 ms from phone to phone counts for rank; up to 320 ms is matched after 10 s but does not count; beyond that nobody is matched, so **players on opposite sides of the world meet only if their line is good enough**. After 30 s alone the computer is offered, and called the computer.
Not built: eight phrases, reports, "never again", friends' codes, watching for programs that parry, first ten duels among the new, coming back after the app was closed (within 8 s the duel simply goes on).

## 4. Who meets whom
- **Rating** (Glicko-2): one number for strength, one for how sure it is. It is not shown; shown are ranks: Sipahi, Sowar, Naik, Jamadar, Sardar, Rawat, each in three steps. (Ranks fictional in their order.)
- Matching looks for a near rating **and** a good line. It widens slowly: after 10 s a little, after 30 s more, after 45 s it offers a duel with the computer, **and says that it is the computer**. Never a computer posing as a person.
- Ranked only under about 200 ms there and back. Across the globe: friendly duels with a code for a friend, with a warning if the line is bad.
- The first ten duels only against others who are new.
- **Leaving** counts as lost. Whoever drops out may come back within 15 s (the duel is played forward from the kept presses); three drops in an hour: ten minutes without ranked duels.
- Nobody meets the same person more than three times in an hour for rank: that stops arranged wins.

## 5. Cheats
| Trick | Answer |
|---|---|
| More health, faster blows | impossible to send: only presses are sent, the referee reckons the rest; the checksum shows it at once |
| Program that parries by itself | the referee sees how fast every answer came; nobody answers within 100 ms every time. First watched, then matched among themselves, then shut out by a person's decision |
| Slowing the line to escape a loss | the post measures the line of both; who stops sending loses, not who waits |
| Rubbish packets | every packet is measured before it is read (built: 700 of 900 rubbish packets in the test, no harm) |
| Several accounts | the first ranked duels only after ten friendly ones |

## 6. Strangers and safety
Eight fixed phrases ("Well fought", "Again?" ...), can be switched off. A name is put together from two lists, never typed. No chat, pictures, friends lists or places. Report and "never again" after each duel.
From 13 years as in the store now; see children below.

## 7. The law, as far as I could read it
- **India's Online Gaming Act 2025**, in force with its rules since 1 May 2026: games for money are forbidden, social games allowed; approval is normally not needed, but **is** where a game is offered as an e-sport or the authority asks for it [5][6]. So: no entry fees, no prizes of money, no tradeable goods, no way to turn anything back into money. A tournament with prizes: ask a lawyer first.
- **Children's data** (DPDP rules, November 2025): under 18 a parent's checkable consent is needed before personal data are used; most duties begin 18 months later, about May 2027 [7]. So: guest accounts without name, e-mail or phone, as little as possible kept, no tracking, no advertising. Whether a guest number already needs that consent: **ask a lawyer before stage 3.**
- **Google Play:** a game with accounts must let the player delete the account in the game and on a web page [8]. Data safety, privacy policy and content rating are to be answered anew: today they say "nothing collected", "no internet".

## 8. What it may earn
Sold: looks for the eight men (robes, blades, strokes in another colour, banners, a bow before the duel). Once each, at a fixed price, shown before buying. Later a **season** of eight weeks: a free row of rewards for everyone and a second row, looks only, for a fixed price.
Not sold: strength, men, second tries, rank, chances. No loot boxes.
Why this earns more than selling strength: a duel somebody can buy is left by those who lose, and then by those who have nobody to beat.
Prices and income: **no numbers from me until testers have played**; everything else would be invented. To be measured in the closed test: how many come back the next day and after a week, duels a day, wait for an opponent.
An honest risk: a duel needs somebody at the other end at the same minute. With few players the arena stands empty. That is why the computer is there from the start, and why it should open with fixed hours ("every evening at eight") and not at once all day.

## 9. Stages
| | What | Done when | Needs you |
|---|---|---|---|
| **1. The duel** | Rules, two phones over a bad line, real UDP between two ends, duels against the computer at four levels, from the map | **Built.** `duel_core_test`, `arena_test`. Still to do: feel on a real phone | Play it, say what feels wrong |
| **2. Find an opponent, anywhere** | Button "Find an opponent"; server that matches by strength and line, passes on, judges, keeps rank; leaving, bad lines, cheats; deleting the record | **Built.** `arena_server_test`, `arena_line_test`. The Wi-Fi-with-a-code step was dropped: the user wants automatic matching | - |
| **3. Online, closed** | The server in Mumbai; two phones, then 20 testers; reports; encryption | 1,000 duels: under 1% broken off, 9 of 10 within 200 ms, the referee agrees with the phones every time | Server account and its cost, an APK with its address, privacy policy, lawyer on children's data |
| **4. Open** | Seasons, ranks, eight phrases, watched cheats, a second place | A month without a day of standing still | Store texts, who answers reports |
| **5. Shop** | Looks | Test purchases as in `BILLING_DESIGN.md` | Payments profile, prices |

Each stage is worth having alone. After stage 1 the game has an arena even if no server is ever rented.

## 10. YOU decide
1. Is "money buys looks, never strength" right for the arena? Everything above rests on it.
2. ~~Network permission~~: decided: on with the update that switches online play on. Until then the game says "coming soon" (`PLAY_STORE.md`).
3. Who pays for and owns the server account? How it is set up: `server/README.md`.

## What is where
`scripts/arena/`: `duel_men` (the eight, numbers), `duel_core` (the rules), `rollback` (two phones), `meeting` (hello), `udp_link` (the line; not reachable from the game yet), `bad_line` (a bad line for tests), `duel_mind` (the computer), `arena`, `arena_man`, `arena_board`, `arena_page`, `arena_seek` (what is seen), `arena_net`, `server_wire`, `arena_words` (phone and server), `arena_rank` (Glicko-2). `server/`: the server and how it is set up.
`DuelMen.RULES` must go up with every change of rule or number: two phones only fight if it is the same.

## Sources
1. https://telecomlead.com/5g/jio-leads-india-mobile-network-reliability-and-5g-download-speed-airtel-maintains-narrow-lead-in-5g-availability-128758 and the search's extract of Ookla (72 ms idle jitter); not read in the original
2. https://forum.godotengine.org/t/is-webrtc-connection-worked-on-mobile-phone/70233
3. https://crux.supercraft.host/blog/nakama-open-source-vs-managed-backend/
4. https://heroiclabs.com/docs/nakama/getting-started/benchmarks/ (read as a search extract)
5. https://pib.gov.in/PressReleasePage.aspx?PRID=2254606
6. https://www.khaitanco.com/sites/default/files/2026-04/29%20April%202026_ERGO_Online%20Gaming%20Rules_2026.pdf (extract)
7. https://www.livelaw.in/amp/top-stories/digital-personal-data-protection-rules-2025-notified-309928 ; "about May 2027" is my own reckoning of 18 months
8. https://support.google.com/googleplay/android-developer/answer/13327111
