# Translator brief: Stone Age Village (isometric stone-age village builder, phone, landscape)

Source: `/tmp/olc/dil/ct/1.txt … 8.txt`, one line per text: `id|English text   ◄hints`.
Everything from `◄` on is a hint, never part of the text: `TR:` the Turkish original (short texts, use it to settle the meaning),
`SLOTS:` the code that fills the slots, `NUM:` which slots are always numbers.

Write `/home/user/-lk-ocak/tools/dil/<lang>/1.txt … 8.txt`: `id|translation`, same ids, one line each, same order, no hints, no blank lines, no comments.
Translate EVERY id. Never copy English unless the word really is the same in your language.

## Hard rules (a checker tests them)
- Slots `{1}`, `{y}` … must all appear, spelled the same, no new ones. You may reorder them. `{1}` names are positional.
- Plural: `{1:day|days}` prints only the word, chosen by the number in slot 1. Give the forms your language needs, separated by `|`:
  de es it: one|many · fr pt: 0-1|many · ru: 1|2-4|5+ · pl: 1|2-4|5+ · ar: zero|one|two|few(3-10)|many(11+) · id ja ko zh: no plural form, simply write the word.
  Use it wherever a NUM slot is followed by a noun or a verb that must agree, even if English did not.
- `\n` (backslash n) stays, the same number of times. If the English text starts or ends with a space, so does yours. Keep `·`, `›`, `•`, `×`, `“ ”` signs as they are (use “ ” for quotes in every language).
- Where English has `: ` between a label and the rest, keep an ASCII colon and one space (also in Chinese and Japanese; French writes no space before it). Keep the same number of sentences in the same order: the game sometimes shows only the first sentence.
- The percent sign goes where your language puts it, next to the number slot (`{1}%`, French `{1} %`).
- No em dashes unless the English line has them. No emoji. Only characters found in ordinary fonts.

## Slots are filled with finished words
A slot receives a villager's Turkish first name (Aras, Elif, …; gender unknown), or another translated text in its dictionary form (building, animal, goods, place, tribe name), or a number.
So write sentences that stay correct when the slot is an uninflected dictionary form and the person's gender is unknown: use the slot as the subject, or put it after a colon, in brackets or after a preposition that needs no ending ("Building done: {1}"), prefer present tense, impersonal or noun phrases ("{1} starb" is fine, "{1} est mort(e)" is not: "Décès de {1}"). Do not put an article that depends on the gender of the slot's word in front of it.

## Style
- Address the player as an informal singular "you" (du, tu, ты; ja: です・ます; ko: 해요체/plain labels; zh: 你; pt: você, Brazilian Portuguese; es: tú, neutral Latin American + Spain; zh: Simplified).
- Warm, plain, short. A family can read it aloud. Natural sentences, not word-for-word English. Prehistoric world: no modern words.
- LENGTH MATTERS: phone screen. Buttons, tabs, names and lines under about 30 characters must not be longer than the English text plus 15%. Choose the shorter common word. Long description texts may be up to 20% longer.
- Labels in the normal capitalization of your language (not English Title Case).
- Be consistent. Before translating, fix your glossary for: hearth (the central village fire, "Ocak"), tribe, village, hut, longhouse, storehouse, granary, animal pen, field, well, woodshed, firewood, wood, stone, food, grain, flour, raw hide, leather, bone, flint, clay, pottery, wool, fibre, cloth, clothes, winter clothes, copper ore, copper, tin, bronze, healing herbs; jobs (gatherer, hunter, woodcutter, stonecutter, fisher, farmer, herder, builder, water carrier, healer, herbalist, shaman, tailor, toolmaker, potter, guard, forester, wood splitter, miller, baker, meat dryer, tanner, smelter worker, weaver); Middle/New/Old Stone Age, Copper Age, Bronze Age; Progress, Discoveries, Pursuits, Traditions, laws (tribe customs, "töre"), Shared work, Neighbours, raiders, wolf pit, standing stone, totem, shaman's tent, grave, chief, mood, knowledge, culture. Use the same word everywhere.
- The game's name "Stone Age Village: Tribe Sim" and "Godot" stay as they are. Licence and font names stay.

## Working order
Read one source file, write its translation file with the Write tool (UTF-8), go to the next. Do not write scripts that translate. No web access needed.
At the end run `cd /home/user/-lk-ocak/tools/dil && python3 -I denet.py <lang>` and fix everything it prints (`YOK` missing, `YUVA` slots differ, `BOŞLUK` leading/trailing space differs, `SATIR` \n count differs); ids that are missing from the source files too are fine (`-` texts).
Touch nothing except your own folder. Do not run git. Report in two or three lines: done or not, checker result, ids you were unsure of.
