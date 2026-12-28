# Selling something: a design, nothing built

Written 27 Dec 2026 for version 1.3.1. **There is no billing in the game**: no plugin, no permission, no shop for
money. Changed 28 Dec 2026 (1.8.4): the owner decided that the spear and the bow are to be had for money only.
This page is for the owner to decide on. Prices and names are proposals. Not legal or tax advice.

## In short
- Five things, each at a fixed price, bought once, kept for ever. No loot boxes, no gold for money, no timers, no ads.
- The story is played to its end without paying. The bot results in `TEST_RESULTS.md` are all without any purchase.
- **The Spear and the Bow is the one thing that helps in a fight and cannot be earned by playing.** That is a sale of an advantage, if a small one, and the shop and the
  listing have to say so plainly. What keeps it fair: the sword wins every fight without it, and nobody plays against anybody.
- **Advice:** hold the closed test without billing. Add it afterwards, in a version of its own, if the testers like the game.

## 1. What could be sold

| Id | Name (fictional) | What it is | Helps in a fight? | Proposed price |
|---|---|---|---|---|
| `spear_and_bow` | The Spear and the Bow | The bhala from chapter 2, the bow from chapter 3, with all their forms, once and for good | Yes: another way to fight, and slightly stronger than the sword (Attack +4 with either, Stamina +6 or Force +6) | Rs 199 |
| `royal_wardrobe` | The Royal Wardrobe | Four more robes for Pratap, two for Amar Singh | No, looks only | Rs 149 |
| `armourers_chest` | The Armourer's Chest | All seven pieces of the gold armoury at once | Yes: exactly the pieces sold for 2,600 gold | Rs 249 |
| `masters_teachings` | The Master's Teachings | The skills of all eight blades and shields at once (`data/arm_skills.gd`) | Yes: exactly the skills sold for 2,600 gold | Rs 199 |
| `golden_strokes` | Strokes of Gold | A second colour for the sword strokes and sun forms, a gold frame on the map | No, looks only | Rs 99 |

**The Spear and the Bow** are sold together: the bow uses the spear's grip and streaks in the code, one button goes round all three weapons, and one price is easier to understand than two.
Built already (1.8.4): the question "is it his?" in `data/premium.gd`. While `Premium.selling` is false everybody has both, so that testers can try them, and no page speaks of money. Once it is
true, a player without the pack gets neither, no message about them, and the arms page says "Not his"; `prizes_test` tries both ways. **Not built:** the purchase itself, the shop page, the price.
`selling` may only be set to true in the version in which the purchase works; before that nobody could get them at all. Testers of the closed test will find them gone unless they buy them: tell
them before, or give them promo codes from the Play Console.

**The Armourer's Chest** holds nothing of its own. One run through the story
brings about 1,450 gold (reckoned in `GOLD.md` from seven measured chapters, not from one played-through story); the armoury costs 2,600 in all. The page must say so where it is sold: "Everything in it
can also be bought with gold you earn." Gold already spent on a piece is given back when the chest is bought, so nobody pays twice.

**The Master's Teachings** (proposed 28 Dec 2026, on the owner's idea that skills could be sold). Each talwar and each dhal has one skill. They are **built, and sold for
gold only**: 200 to 500 each, 2,600 for all eight, on the page of his arms. With the armoury that is 5,200 gold, and one run through the story buys a bit more than a
quarter of it (`GOLD.md`), so there is something to choose, to come back for, and to buy. The pack would hold nothing that gold does not buy, and the page must say so. A skill for a piece he has not won yet
stays asleep until he wins it. Gold already spent on a skill is given back. **Not built:** the pack, its button, its price.

Not to be sold: gold itself, extra tries, healing in a fight, the help after three falls, chapters, or any of the seven
rewards of the commanders. Suns and the ring's record stay untouched by purchases.

To begin with: the Spear and the Bow alone. The others can follow if it is bought.

**Where it stands in the game.** A third page in the armoury on the map, called "Support the game". Never during a fight, never
on the page after a defeat, never opened by itself. The help card after three falls suggests only things for gold.

## 2. Google Play Billing

What Google asks, from its own pages (read 27 Dec 2026):
- Newest library 9.2.1 (8 Dec 2026) [1]. New apps and updates must use a supported version; the table's last date for
  version 7 was 31 Aug 2026 and for version 8 it is 31 Aug 2027 [2]. **So: 8 or newer, better 9.**
- Digital goods sold inside the game go through Play's billing. In India Google also lets another method be offered *beside* it; for
  a few small items that is not worth the work.
- A product bought once for good must be **acknowledged within three days**, or Google refunds it and takes it back [3][4].
- Slow payments (cash, some UPI) come first as *pending*: give nothing until the state is *purchased* [3][4].
- Ask for what the player owns at every connection and every return to the game, `queryPurchasesAsync()` [3].
- Google strongly advises checking purchases on a server [3][4]. We have none.

**How it would work here**
1. The shop page connects to Play. No connection: the page says so, everything already owned stays.
2. Prices are shown as Play returns them, in the player's currency, never written into the game.
3. Bought -> state is *purchased* -> check the signature with the app's public key -> write the item to the save in one
   writing (`Game.save_together`, as for gold) -> acknowledge. Closed in between: the next start finds it again and finishes.
4. Items are products bought once. They are **never consumed**: a consumed one could not be found again on a new phone.
5. Owned items live in their own list (`owned_iap`), separate from `bought` (gold), so a refund can take back the one without the other.

**Without a server** a determined cheat can unlock a robe for themselves. In a game for one player with no ranking against others that
harms nobody else. A server would mean accounts or stored tokens, and so a longer Data safety answer. Advice: no server.

**The plugin.** The game already has old code for it (`scripts/managers/store.gd`), written for the plugin
`GodotGooglePlayBilling` and switched off. That code belongs to the earlier game with its coins and would be written anew. **Open:** which
library version the plugin's newest release holds. The search named release 3.0.0 as the newest; Godot's page and the plugin's notes could not be opened from here.
If it holds less than version 8 it cannot be used as it is.

## 3. A new phone
**Purchases.** Play ties them to the Google account. On a new phone with the same account the game asks Play at its first start,
finds the products and gives them back by itself. The shop page also gets a button **Restore purchases** which does the same and
says in words what it found. Another Google account finds nothing: the page must explain that.

**Gold, gear, chapters and suns do not come along.** They live on the phone only. For somebody who paid for the Chest that is no
loss, the Chest comes back; for somebody who earned everything it is a real one. Before anything is sold, choose one:
- *Android's own backup* (`user_data_backup/allow` in the export settings): no code, no server, tied to the Google account; Android
  decides when it runs. The privacy text must name it. **Advice: this one.**
- *Play Games saved games*: more reliable, but needs sign-in, and a new Data safety answer.

**A refund.** Google tells of it through its server interfaces [5]. What the game itself is told on the phone is not stated on the pages
read; to be tried with a test purchase. Until then: an item leaves only if Play answers without error and no longer lists it, never while offline.

## 4. What changes in the Play Console and the texts
| Where | Now | With billing |
|---|---|---|
| Payments profile | None | **YOU:** needed before a product can be made; name, address and bank account. Google shows some of these to buyers: look at the preview before you confirm |
| App content / listing | Nothing for sale | "In-app purchases" is shown by Play with the price range |
| Permission | vibration | plus `com.android.vending.BILLING`, brought in by the library |
| Data safety | Nothing collected, nothing shared | **Look again at "Purchase history"** (Google: "Information about purchases or transactions a user has made" [6]). Without a server nothing reaches us from the game, but the order list in the Play Console does. Google's pages read here do not settle this case and makers of other billing tools answer it differently, so answer it with the form's own help text open. If in doubt, declare it: *collected, not shared, for app functionality* |
| Content rating | No purchases | Fill in the questionnaire again: digital purchases yes, random items no |
| Audience 13 and over | - | Stays. Do not add younger ages with purchases |
| Fee | - | Google keeps 15% of the first USD 1 million a year after enrolling [7]. A newer fee scheme exists for some programmes: check the current page |

**Privacy policy**, in place of "no purchases":
> **Purchases.** The game offers a few items that are bought once. Google Play handles the payment; we never see your card, bank or UPI
> details. Google shows us that an order was made (order number, item, price, country), and we use that only for refunds and accounts. The game
> remembers on your phone what you own and asks Google Play for it again on a new one.

**Listing**, in place of "Free. No ads, nothing to buy, no account.":
> The whole story is free to play to the end with the sword. No ads, no account, no loot boxes. The spear and the bow can be bought once, if you like
> another way to fight.

The Settings page then needs the links to the privacy policy and to a support address, for questions about refunds.

## 5. Tests before a release
On a real phone, from a closed test track, with licence testers (no money is taken [8]): bought; cancelled; declined; pending then paid; pending
then declined; app killed right after paying; no network; bought already; refund; the game removed and installed again; a second phone
with the same account; another account. For each: the item is there exactly when it is paid for, once.

## 6. YOU decide
1. Sell anything at all? 2. The Spear and the Bow alone, or others too, and at what price? 3. Android backup on? 4. Payments profile under your own name or a firm's?

## Sources
1. https://developer.android.com/google/play/billing/release-notes
2. https://developer.android.com/google/play/billing/deprecation-faq (the reading "8 or newer" is mine, from its table)
3. https://developer.android.com/google/play/billing/integrate
4. https://developer.android.com/google/play/billing/security
5. https://developer.android.com/google/play/billing/lifecycle/one-time
6. https://developer.android.com/privacy-and-security/declare-data-use
7. https://support.google.com/googleplay/android-developer/answer/112622 (read as a search extract only)
8. https://developer.android.com/google/play/billing/test
