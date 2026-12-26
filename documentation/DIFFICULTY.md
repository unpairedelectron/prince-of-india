# Difficulty: how it works and how it was tuned

## What the player sees
- **Settings > Difficulty** and a button on every hero's level list: **Easy / Normal / Hard**. A change applies from the
  next checkpoint or level.
- Within each hero, Level 1 is a tutorial and every later level is harder than the one before.

## The rules that shape combat (all in code, not in level data)
| Rule | Where | Why |
|---|---|---|
| **One threat at a time.** On every difficulty only one enemy may be winding up or attacking the player at once. Archers and musketeers count until their shot lands. The boss always may attack, and its helpers wait for it. | `Soldier._may_attack()` | Crowds stay readable. Before this, a practised player died 30 times in a row at Shivaji's last wave fight. |
| **Breather between attacks.** After one enemy starts a wind-up, the next must wait (Easy 1.3 s, Normal 0.9 s, Hard 0.75 s), a little longer in early levels and a little shorter in finales. | `Soldier.attack_gap`, `MissionBase._ready()` | Taking turns back to back still let three enemies hit within two seconds. |
| **Wind-ups stay readable.** Later levels shorten wind-ups, but never below 75% of the base time. The boss's chained second blow always gives at least 0.42 s of warning. | `Soldier.apply_tier()`, champion chain | The boss's follow-up used to give about 0.25 s, faster than anyone can react. |
| **Won waves stay won.** Dying in a multi-wave fight restarts the wave you were on, not the first one. | `MissionCampaign._start_arena()` | Less repetition at the hardest points. |
| **Soldier scaling per level** (tier 1-5, plus 0.15 per hero in unlock order): +6% damage, +8% health, ~3.5% faster wind-ups per tier. | `Soldier.apply_tier()` | Was +7% / +12% / 4-5% before tuning; long fights against spongy enemies caused most deaths. |

## Difficulty settings
| | Easy | Normal | Hard |
|---|---|---|---|
| Enemy damage | x0.3 (x0.6 until 1.1.0) | x1 | x1.3 |
| Enemy wind-up and cooldown | x1.4 | x1 | x0.9 |
| Enemy and boss health (in the side chapters: commanders only) | x0.55 | x1 | x1.1 |
| Traps, falling stones, volleys | x0.6 | x1 | x1.3 |
| Enemies attacking at once | 1 | 1 | 1 (2 was tried: the practised bot could not finish two finales) |
| Breather between attacks | 1.3 s | 0.9 s | 0.75 s |
| Healing from water pots | x1.5 | x1 | x0.8 |

The table lives in `Game.DIFFICULTY` (`scripts/managers/game.gd`). Change numbers there.

## How it was measured
No human has played these levels yet, so tuning used a bot that plays like a person in one important way: it does
not see the future. `tests/playtest_campaign.tscn` takes `BOT_SKILL`:
- `good`: reacts 0.28 s after an enemy starts winding up, answers 75% of wind-ups (blocks; keeps the shield up for
  arrows in flight), never heals itself.
- `casual`: reacts after 0.42 s, answers 45%, never heals itself.
- `perfect` (default for the regular test): blocks everything and heals; only proves a level can be finished.

`BOT_DIFF` picks easy / normal / hard and `BOT_SEED` changes the bot's luck. Each level prints a `difficulty:` line
(deaths, falls, which checkpoint section it died in, damage per section) and a `damage_by_source:` line (which enemy
type dealt the damage).

```bash
BOT_SKILL=good BOT_DIFF=normal BOT_SEED=1 godot --path . res://tests/playtest_campaign.tscn -- shivaji_5
```

## Results after tuning (bot deaths per level; falls were 0 except one on Lachit 5)
Practised bot (`good`), Normal, seed 4 - the final check:

| Hero | L1 | L2 | L3 | L4 | L5 |
|---|---|---|---|---|---|
| Maharana Pratap | (hand-built) | (hand-built) | (hand-built) | 0 | 2 |
| Shivaji Maharaj | 0 | 0 | 0 | 0 | 3 |
| Rani Lakshmibai | 0 | 1 | 0 | 0 | 2 |
| Lachit Borphukan | 0 | 0 | 2 | 0 | 2 |

Before tuning, the same bot died 30 times without finishing Shivaji 5, 17 times on Shivaji 4 and 11 on Lachit 5.
- **Easy**, first-time-player bot (`casual`): all 17 levels finished, never more than 1 death in a level.
- **Normal**, first-time-player bot: all 17 finished, at most 2 deaths in a level.
- **Hard**, practised bot, the four finales checked: 3-4 deaths each, plus Pratap 4 with 0. Not every Hard level was run.

## Limits of this tuning - read before trusting it
- **Bots are not people.** The bot never dodges, never uses a hero's special move on purpose, never misjudges a jump,
  and knows the level. A real first-time player will take more damage and fall more often. Easy exists for that.
- **The bot's skill barely changes the result.** The `good` and `casual` bots finished with similar deaths, and
  results vary as much between random seeds as between skill levels. So the numbers can find walls (30 deaths in a row)
  and order levels roughly, but they cannot set the fine feel. That needs real players.
- Pratap's first three missions are hand-built and were not retuned, apart from benefiting from the same combat rules.
- Platforming difficulty (jumps, traps, rafts) was not tuned. The bot clears it with near-perfect timing.

## Next step: a human playtest
Five to ten people who have not seen the game, on phones, each playing one hero from Level 1. Record per level:
deaths, where, time, and whether they quit. Raise or lower the per-level content (wave lists and boss health in
`data/campaigns.gd`) where people get stuck, not the global rules.
