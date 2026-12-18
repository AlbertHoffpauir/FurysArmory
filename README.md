This addon's code was written with the assistance of an AI coding assistant (Claude by Anthropic), working from my designs and instructions. I test every release in game on my own characters before it goes up, and I maintain it. Please report any problem in the comments.

**Requires:** LibAddonMenu-2.0, LibFury (2026.12.15.01 or newer) and LibAsync (LibFury needs it). In Minion, search for each name.

**Download:** [Fury's Armory on ESOUI](https://www.esoui.com/downloads/info5236.html), or in Minion search for Fury's Armory.

# Fury's Armory (alpha)

More builds than the armory has slots. Your armory keeps only what nothing else can change: your curse and your mundus (your "base"). Fury's Armory keeps everything else as variations: skills and morphs, all your bars (werewolf bar too), attributes, gear and the champion bar. Pick one and a checklist walks you through the load, using the game's own free respec.

And no champion point respec fees\*: save your bases with no champion points spent, and every variation gets its own stars for free.

**Video tutorial:** new to Fury's Armory? See how it works in my video. [Watch it on YouTube](https://youtube.com/live/IZMRIGZ4n1k).

**Alpha:** this is the first public test. Press Back up armory before anything else, and please report anything odd in the comments.

## How it works
- Save as many variations as you like. Each one remembers the base it was made on.
- Pick a variation and a load checklist opens: Armory, Curse, Mundus, Champion points, Skills and bars, Gear, Attributes. Steps that are already right tick themselves. The next step is lit up with what to do, and waits count down where the game makes you wait.
- Same base: the load starts at once. Other base: load its armory build (or follow the curse and mundus steps), and the rest starts by itself as soon as the base is right.
- If a variation only uses skills, morphs and passive ranks you have, the swap is bars only: no respec, instant. Handy for swaps between trial pulls. When a respec is needed, you get exactly the variation's skills, and the checklist says when a variation needs more skill points than you have.
- The game allows one respec every few seconds, and loading an armory build counts as one. Fury's Armory waits that out by itself.
- Attributes: when a variation only adds your unspent points, they are spent with no respec and no wait.
- Skip: each checklist step (except Skills) has a Skip button, to load the rest as it is.

## Bases
One armory slot per base is enough. The Bases list shows which bases your variations use, which armory build holds each one, which slots you could free up, and whether a base still has champion points spent in it. Spare slots go to Clean bases too, so you only use the Crown Store cure and a mundus stone when you run out of slots.

## No champion point respec fees, ever\*
Bases hold no champion points. Save each base at the armory with none spent (a new character starts that way; otherwise one Redistribute before you save it). Loading a base gives you every point back unspent, for free.
- Each variation keeps its champion points star by star, and the champion bar.
- Loading spends your unspent points on exactly the stars that variation uses, for free. Points are never taken off, since that costs gold.
- Same stars, other bar? Bar swaps of stars you own are free and instant.
- Works with any number of champion points: a new player with a DPS and a crafting variation can start on day one.
*\* Once your bases are set up. If you already have champion points spent, that takes one Redistribute (3,000 gold) before you save each base with none spent. A new character pays nothing.*

## Already using the armory? You lose nothing.
One click on **From armory** turns every armory build you have into a variation. When you load an armory build, Fury's Armory keeps a full copy of it a few seconds later, every passive included. (The armory doesn't tell addons which passives a build bought any other way.)

## Also
- Update shows what changed and can add new skills to your other variations (class skills only where that class line is on, Class Mastery passives only to pure class builds).
- Undo puts back what you had before the last load.
- Back up armory: a written copy of every armory build; your first copy is always kept. Copy it as text you can paste into a spreadsheet.
- Gear comes from your bag, or from your bank with Gear storage (below).
- Favorites: click the star at the front of a row. Favorites show in gold and sort first.
- Auto load the base (setting, off): open the armory and the base the checklist needs loads by itself. Summon my armory assistant (setting, off) calls yours when a load waits on the armory; there is a button for it on the checklist too.
- Vampire or werewolf cure: when a variation needs Clean and no armory build holds it, the checklist opens the Crown Store at the cure. You buy it yourself; addons never buy anything.
- Base check: the checklist says when an armory base holds more than a curse and mundus (skills, champion points, attributes or gear) and what to take off.
- Coming from Fury's Account Sync? Its saved builds come over by themselves the first time, as shared builds (bars, champion bar, quickslots, gear by description; attributes aren't in them). Settings > Account Sync builds > Import from Account Sync runs it again.

## Gear storage (optional, off until you turn it on)
Keep your sets in the bank instead of your bag.
- Load a variation at your bank or a storage chest in your house: its gear comes out and goes on, and the gear of the variation you just left goes back in.
- Load away from the bank: gear in your bag goes on, and the checklist says what is waiting. The next time you open your bank or the chest, a pop-up asks whether to finish it; nothing moves until you say so. A button calls your banker assistant if you own one.
- The same side window can open next to your inventory (its own setting, off until you turn it on), so your gear sets, groups and variations are in view while you go through your bag.
- "Full window" in the side window (or /farmory) opens the whole Fury's Armory window right there, without closing the bank or the inventory, to make and change gear sets, groups and variations.
- Saved gear, both optional: the game's own lock on every piece saved in a gear set or variation, and the armory icon (in violet) on those pieces in your bag and bank lists.
- Look, optional: each variation can keep your skill styles, outfit, title, costume, mount, pet and the rest of your look, and put them back when it loads.
- Quickslots, optional: each variation can keep its own quickslot wheel.
- Duplicate sets: keep as many copies of a set in the bank as you like, so several characters can use the same build. The copy that was saved is used if it is there, otherwise any copy with the same item, trait, quality, enchant and level. Two identical rings take two copies.
- No exact copy? A near match (same item and trait, another enchant or quality) is used and named.
- The side panel shows where each piece is: worn, bag, bank (with the number of copies), a chest you opened, or not found.
- Side window at the bank: with Gear storage on, a small Fury's Armory window opens next to your bank or a storage chest. Pick a gear set, a group or a variation there and it goes on without leaving the bank. Store puts a set's pieces into the bank, from your bag and, after a warning, the ones you wear. It has its own tick if you don't want it.
- Only the gear of the variation you left is ever put back. What doesn't fit stays where it is and is named.
- Keep in: Bank or Bag, per variation, under the side panel. Bag keeps that variation's gear in your bag for fast swaps; Bank puts it back. New variations start at Bag.

## Gear sets (the Gear sets tab)
Swap one set without making a new variation, for example when another tank in your trial wears the same sets as you.
- A gear set is a name plus the pieces for one set location: Body, Jewelry, Monster, Back bar, Mythic or One off. It belongs to the character, not to a variation, so any set goes over whatever you have on.
- Set locations: Body starts as chest, hands, waist, legs and feet; Jewelry as neck, both rings and the front bar weapons; Monster as head and shoulders. Move any slot to another location, the same on all your characters.
- Making a set: pick one piece and the other slots fill in with pieces of the same set you own. It is only a suggestion; change any slot. Or fill it from what you wear.
- Pieces are picked from what you wear and your bag, and from your bank and opened storage chests with Gear storage on.
- Weapons: a set with weapons says which bars it goes on. Both bars (the usual case), only the back bar (a set you keep there) or only the front bar.
- Wear puts the set's pieces on and leaves the rest alone. With Gear storage on, pieces come out of your open bank and the ones they replace go back in.
- Set check: before anything moves, the outfit you would end up in is counted. A set that is short or over is named, and you choose to put it on anyway or cancel.
- Mythic: picked on its own. A mythic takes a slot from a 5-piece set, so a piece of that set you own goes on your shoulders (your head when the mythic is the shoulders) to keep it whole.
- Groups (the Groups tab): one gear set per set location under a name, for example your off tank outfit. Wear puts all of them on in one go, with one set check for the whole outfit. A group points at your sets, so changing a set changes every group that holds it.
- DPS, Heal and Tank are tags to keep the list in order. Any set can have any of them.

## Shared builds
One build for all your characters, on every account on this PC. Pick a variation and press Share: it moves to "Shared with all characters" at the top of the list. There is one build, no copies.
- A shared build loads on the base it was made on (shown in the list and on the checklist). One saved with no curse goes on any base. Its gear is found by description, so each character uses its own copies.
- Change it on another character and press Save new: it saves as a variation of it ("Build 1 - Sorcerer"), listed under it, and is its own build from then on.
- Update on a shared build asks first, because every character gets the change.
- Made on another class? Before it loads, a pop-up says which class skills are left off and which gear was found. A build with more lines of other classes than your character may use lets you pick which of its lines come along.
- Unshare moves a shared build back into one character's list.
- A Class column shows what each build was made on; other classes are dimmed but still load.

## ESO-Hub builds
The ESO-Hub button at the top of the window:
- Import a build from ESO-Hub: on ESO-Hub press Copy to Clipboard under Addon Export, paste it, and the window shows what the build holds checked against your character (class, skills, both bars, attributes, champion, gear, mundus). Save as variation adds it as a new variation on the base you are on now. Nothing changes on your character until you load it.
- Skills on lines you haven't unlocked, class skills you can't use and scribed skills with other scripts are listed and left out, never guessed.
- Short on champion points: the slotted stars go in first, then the rest in ESO-Hub's order until your points run out. The load says what is still missing.
- Gear by description: ESO-Hub names a piece (slot, weight or weapon, set, trait, enchant), not an item. Any matching piece of yours is used, best quality and level first. Close matches (another trait, weight or enchant) are used and named. Missing pieces stay as they are.
- Open a variation on ESO-Hub: the game asks first, then ESO-Hub's build editor opens with the variation filled in. Copy as ESO-Hub text gives you the build string to copy.

The ESO-Hub string format: thanks to Caro's Skill Point Saver (Irniben) and Combat Metrics (Solinur), where I learned it. Fury's Armory's code is its own.

## Armory style (optional, off until you turn it on)

For the game's own armory builds. This used to be in Fury's Quality of Life; it moved here in 2026.12.16.10.

- Your look goes with each variation (Look, above), not with the armory build: an armory base holds no skills, so it can't keep skill styles. Loading an armory build leaves your look as it is.
- On the armory screen, each with its own switch: "Current build" (the build you have on now, or UNK), a lock so a build can't be saved over by accident, a sort order, and "Suggest a name".
- Coming from Quality of Life? The first time Fury's Armory is on, your Armory style settings come over by themselves, each saved armory look goes to the variations on that armory build, and Quality of Life's copy steps aside. Quality of Life's own copy is never changed. Settings > Armory style > Import from Quality of Life runs it again.
- `/farmory armorycheck` says why a build does or doesn't count as the one you have on.

Idea from [Armory Style Manager](https://www.esoui.com/downloads/info3949-ArmoryStyleManagerforUpdate44.html) by @CyberOnEso, @Dekakaruk and loosej. Fury's Armory's code is its own.

## Start
It starts turned off. Settings > Addons > Fury's Armory > Start here opens a short guide; its first step turns Fury's Armory on. /farmory opens the window.

Keyboard and mouse only for now.

## Other build addons
Fury's Armory is not based on Wizard's Wardrobe or LarvalTear. I used Wizard's Wardrobe for a while, found it more than I needed, and went back to the game's Armory until I ran out of slots. I only read LarvalTear's description page, after someone suggested it on the ESO Addons channel, and it didn't cover what I had in mind.

Once ZOS made most build changes free, I had the idea: keep a few base builds in the game's Armory and save unlimited variations on top. Maybe someone thought of it first, but I didn't get it from anywhere else.

Both are great addons. If you need more than Fury's Armory offers, start there. If you want a simple, step-by-step way to save unlimited builds, this is it.

## More from Fury

- [Fury's Account Sync](https://www.esoui.com/downloads/info5106.html): make your other accounts on this PC match your main one: settings, keybinds, addon settings and builds.
- [Fury's Character Tracker](https://www.esoui.com/downloads/info5078.html): every character on one board: skill lines, crafting, research, daily writs, wallet and gear.
- [Fury's Command Center](https://www.esoui.com/downloads/info5131.html): a small strip of live counts from all your Fury addons (applications, bank alerts, writs, bag space and more), and one window with a card for each.
- [Fury's Guild Toolset](https://www.esoui.com/downloads/info5063.html): an officer's toolkit: bank alerts, member and inactivity reports, trader week totals, raffles, event sign-ups and recruiting.
- [Fury's Inventory Ledger](https://www.esoui.com/downloads/info5099.html): every item you own in one list, across all your characters, the bank and your houses, with export to Excel.
- [Fury's Quality of Life](https://www.esoui.com/downloads/info5115.html): small comforts for everyday play: Select all when you deconstruct, a fishing bite alert with the right bait, a queue alert and a lock for everything you wear.
- [Fury's Tank Tools](https://www.esoui.com/downloads/info5134-FurysTankTools.html): for tanks: a warning when your target isn't taunted, a taunt list with timers, a meter, a page with your mitigation against the caps, and a full breakdown of every fight you can save.

All free on ESOUI and in Minion.

## License
PolyForm Noncommercial 1.0.0. Source: https://github.com/AlbertHoffpauir/FurysArmory
