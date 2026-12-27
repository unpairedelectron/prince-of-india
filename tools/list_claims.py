#!/usr/bin/env python3
"""Writes documentation/HISTORY_REVIEW.md: every statement about history that a
player can read, word for word with its place in the code, for an expert to
check. Run it again after changing any of the texts."""
import os, re
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
STR = r'"((?:[^"\\]|\\.)*)"'
LABELS = ("HISTORICAL RECORD", "INSPIRED BY HISTORY", "TRADITIONAL ACCOUNT", "GAMEPLAY - FICTIONAL")

# where we know that sources differ, or where a mistake would hurt most
DOUBT = [
 (r"held the field|kept the field|did not end the conflict", "**PRIORITY.** Who held the field at Haldighati, and in what words. Publicly argued over in Rajasthan"),
 (r"Jagannath Kachhwaha|Man Singh of Amber|great houses of Rajputana", "Role of Amber and the other houses; wording sensitive to their descendants"),
 (r"Punja", "**PRIORITY.** Bhil or Solanki Rajput: publicly disputed. Is the wording fair to both?"),
 (r"Both armies said|claimed the day|Both sides said", "Dewair 1606: check the Tuzuk-i-Jahangiri and Mewar's chronicles"),
 (r"Sultan Khan", "Told of 1582 by some, of 1606 by others"),
 (r"Bahlol Khan", "Did he exist, and where did he die (Haldighati or Dewair)?"),
 (r"Jhala Man|umbrella", "Name (Man Singh, Bida), seat (Sadri or Delwara), and the umbrella itself"),
 (r"Mihtar Khan|kettledrums", "Badauni and the Akbarnama on the reserve and the cry"),
 (r"Hakim Khan", "Community and name; that he led the vanguard and died in the battle"),
 (r"Bhamashah|fortune", "Own fortune or state treasure (G. N. Sharma); Tod's figure"),
 (r"grass seed", "Told as a ballad; is 'doubted by historians' fair?"),
 (r"1578|Shahbaz", "Month and manner of the fall of Kumbhalgarh"),
 (r"Kumbhalgarh again|great fort again|won it back in the years|Kumbhalgarh won", "Year (1583 or 1585), and whether there was a fight"),
 (r"Udaipur|Gogunda", "When and how Mewar lost and held them again"),
 (r"1582|Dewair", "Course of the attack, its commander, and which posts were given up"),
 (r"Chetak|leapt the stream", "Tradition; no witness of 1576 is known to us to name the horse"),
 (r"1597|hunting|Chavand", "Date (19 or 29 January 1597), cause of death, year of the capital"),
 (r"1615|peace", "Terms of the peace: the Maharana excused from court, his heir not"),
 (r"standard|banner|sun is on their flag|line from the sun", "Tod's banner; no cloth of 1576 survives"),
 (r"thick run for miles", "Thickness and length of the wall"),
]
FACT = re.compile(r"(1[0-9]{3})|HISTORICAL RECORD|INSPIRED BY HISTORY|TRADITIONAL ACCOUNT|Akbar|Jahangir|Man Singh|Hakim Khan|Udai Singh|Rana Kumbha|tradition|Mihtar|Jhala|Bhamashah|Punja|Chetak still|he carries his master|thick run|Sultan Khan|NEVER BOWED", re.I)

def plain(t):
    return re.sub(r"\s+", " ", t.replace("\\n", " ").replace('\\"', '"').replace("|", "/")).strip()

rows = {"menu": [], "map": [], "play": [], "old": []}
def add(part, where, label, text):
    text = plain(text)
    why = "; ".join(d for p, d in DOUBT if re.search(p, text))
    rows[part].append((where, label, text, why))

for n, l in enumerate(open("scripts/ui/main_menu.gd"), 1):
    m = re.match(r"\t\[" + STR + ", " + STR + ", " + STR + r"\],?$", l)
    if m: add("menu", "Codex, main_menu.gd:%d" % n, m[2], m[1] + ": " + m[3])
name = ""
for n, l in enumerate(open("data/mewar_campaign.gd"), 1):
    at = "mewar_campaign.gd:%d" % n
    m = re.search(r'"id": "(\w+)"', l)
    if m: name = m[1]
    m = re.match(r"\s*\[" + STR + ", " + STR, l)
    if m and m[1] in LABELS: add("map", "Story page (%s), %s" % (name, at), m[1], m[2])
    for k, what in (("text", "Map, before"), ("won", "Map, after winning"), ("tag", "Map, label")):
        m = re.search(r'"%s": ' % k + STR, l)
        if m: add("map", "%s (%s), %s" % (what, name, at), "-" if k != "tag" else "label", m[1])
for f in sorted(os.listdir("scripts/side")):
    if not f.endswith(".gd"): continue
    for n, l in enumerate(open("scripts/side/" + f), 1):
        if l.lstrip().startswith("#") or not re.search(r"caption\(|complete\(|\[\d+\.0, \"", l): continue
        parts = re.findall(STR, l)
        text = ": ".join(p for p in parts if len(p) > 3)
        if len(text) > 25 and FACT.search(text):
            label = next((x for x in LABELS if x in text), "none")
            add("play", "In play, %s:%d" % (f, n), label, text)
for f in ("scripts/systems/story_text.gd", "data/campaigns.gd"):
    s = open(f).read()
    for m in re.finditer(r'"tag": (\w+),\s*"title": ' + STR + r',\s*"body": ' + STR, s):
        if m[1] in ("FICTION", "F"): continue
        kind = "TRADITIONAL ACCOUNT" if m[1] in ("T", "TRADITION") else "INSPIRED BY HISTORY"
        add("old", "%s:%d" % (os.path.basename(f), s.count("\n", 0, m.start()) + 1), kind, m[2] + ": " + m[3])

o = ["# Statements about history, for an expert to check", "",
 "Made by `tools/list_claims.py` from the game's own files: the words are exactly what the player reads.",
 "Everything rests on short search extracts so far. **No page, book or chronicle has been opened** (see",
 "`HISTORICAL_REFERENCES.md`), so since 1.3.1 the game says INSPIRED BY HISTORY where it said HISTORICAL RECORD.", "",
 "**For the expert:** please write in the last column: right, wrong or disputed, with the source and page. Entries marked",
 "PRIORITY come first. First books to look at: G. N. Sharma, *Mewar and the Mughal Emperors*; Badauni, vol. 2; the Akbarnama;",
 "the Tuzuk-i-Jahangiri; Shyamaldas, *Vir Vinod*; the Amar Kavya and the Raj Prashasti.", "",
 "A label may go back to HISTORICAL RECORD only when a named source has been opened and says it.", ""]
o += ["## The outcome of Haldighati: two neutral wordings (proposal, not in the game)", "",
 "The game now says that the imperial army \"held the field\" (map, after winning) and \"kept the field\" (story page before",
 "the hills). Neither has been checked. Until an expert has decided, one of these could stand in both places:", "",
 "1. \"The Rana was not taken. He got away to the hills, and the war for Mewar went on.\"",
 "2. \"Who had the better of that day is argued over to this day. The Rana was not captured, and he did not give up.\"", "",
 "The first tells only what followed. The second says openly that there is an argument. Neither names a winner.", ""]
i = 0
for part, head, note in (("menu", "A. Historical Codex", ""), ("map", "B. Story pages and map", ""), ("play", "C. Captions and end cards in play", "Label \"none\": the player sees no label beside these words."),
        ("old", "D. Stories of the earlier game", "In the package, but no menu leads to them. Review only if they are used again.")):
    o += ["## " + head, ""] + ([note, ""] if note else [])
    o += ["| No. | Where | Label | Words in the game | What to look at | Expert: verdict and source |", "|---|---|---|---|---|---|"]
    for where, label, text, why in rows[part]:
        i += 1
        o.append("| %d | %s | %s | %s | %s | |" % (i, where, label, text, why))
    o.append("")
open("documentation/HISTORY_REVIEW.md", "w").write("\n".join(o))
print({k: len(v) for k, v in rows.items()}, i)
