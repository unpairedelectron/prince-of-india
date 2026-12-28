# Gold: where it comes from and what things cost

Set 28 Dec 2026, after 1.8.4. All of it GAMEPLAY - FICTIONAL. Numbers live in `data/gear.gd` and `data/arm_skills.gd`; `gold_test` checks the reckoning below.

## What it is meant to do
1. Gold is scarce: every purchase is a choice.
2. It cannot be farmed: no loop pays well, and most of what there is can be had only once.
3. The story is won without buying anything (bots, below). Gold makes it easier or different, never possible.
4. Everything that costs gold can still be earned by playing. A pack for money saves time, it does not hold anything of its own.
5. Gold itself is never sold.

## What a march brings
Counted by a bot that plays each chapter once from beginning to end (the pay before this change is in brackets).

| Chapter | Small men, counted | It holds at most | Officers | Commander | Won | Three suns |
|---|---|---|---|---|---|---|
| Haldighati | 64 (149) | 70 | 10 | 25 | 60 | 60 |
| Aravalli hills | 44 (102) | 50 | 20 | 25 | 60 | 60 |
| Dewair | 56 (135) | 60 | 20 | 25 | 60 | 60 |
| Kumbhalgarh | 50 (122) | 55 | 20 | 25 | 60 | 60 |
| Udaipur | 82 (199) | 85 | 20 | 25 | 60 | 60 |
| Chavand | 81 (192) | 85 | 20 | 25 | 60 | 60 |
| Amar Singh | 71 (170) | 75 | 20 | 25 | 60 | 60 |
| **All** | **448 (1,069)** | **480** | **130** (260) | **175** (280) | **420** (1,050) | **420** (1,050) |

Small soldier 1 (2), trained soldier, archer or spearman 2 (5), great soldier 5 (15), officer 10 (20), commander 25 (40), chapter 60 (150), sun 20 (50).

- **A perfect first march:** 480 + 130 + 175 + 420 + 420 = **1,625** (before: 3,709).
- **An ordinary one**, with two suns of three: 448 + 130 + 175 + 420 + 280 = **1,453**.
- **Every later one:** only officers and commanders pay, 130 + 175 = **305** (before: 1,609).
- Won and suns pay once. A chapter's small men hold a fixed sum, noted on disk, so neither playing it again nor beginning it anew without finishing it brings more.
- The ring and a commander fought again from the map pay nothing.

## What things cost: 5,200 in all (before: 4,400)

| Armoury | Gold | | Skills of his arms | Gold |
|---|---|---|---|---|
| Desert Quilt | 150 | | Old Companion (first talwar) | 200 |
| Thunder Wheel | 200 | | Sentinel's Breath (first dhal) | 200 |
| Sash of the Long Breath | 250 | | Gathering Storm | 250 |
| Last Well Flask | 350 | | Second Fang | 300 |
| Heart of the Nagara | 400 | | Thunder on the Shield | 350 |
| Blade of Seven Folds | 600 | | Sun in Their Eyes | 350 |
| Iron-Rain Mail | 650 | | The Last Harvest | 450 |
| | | | Unbroken Wall | 500 |
| **Together** | **2,600** | | **Together** | **2,600** |

- The first chapter, won, brings about 180: enough for the Quilt. Nobody waits long for a first purchase.
- An ordinary first march buys 28% of everything, a perfect one 31%.
- For the rest, 3,575 gold, it takes about 12 more marches through all seven chapters. The bot needs a little over an hour for one, so **about 12 hours**; a person needs longer.
- That is what a pack saves: the Chest or the Teachings, 2,600 gold each, is some 8 to 9 hours of playing again. Packs and prices in rupees are proposals in `BILLING_DESIGN.md`. **Nothing is sold in the game.**

## Old saves
Gold already earned stays. What a chapter has already paid is not paid again. The small men of chapters won before hold their (new, smaller) sum once more.

## If testers find it too hard or too easy
Change one number first: `PAY.boss`. It moves the later marches (each 10 more is 70 gold a march) and hardly the first.
