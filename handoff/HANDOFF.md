# Handoff: formalizing "Who's on First"

Context from a claude.ai chat (2026-12-19). Read this, then continue from here.

## Goal
Take every line with "who" in the script, formalize it, and test whether
Abbott's and Costello's readings are each internally consistent but not shared.

## Files
- `CONVERSATION.md`: the chat so far, including the full 20-line formalization table.
- `script_transcript.txt`: corrected text of the script, all 3 pages.
- `Whos_on_First.pdf`: the original scan (3 pages, no text layer, abridged script).
- `whos_on_first_check.py`: current encoding and checker. Standard library only.
- `whos_on_first_check_v1.py`: the first version, with line 20 as a flat statement. Superseded.
- `build_side_by_side.py`: turns the PDF into `script_transcript.txt` and the image.
- `Whos_on_First_side_by_side.png`: scan next to corrected text.
- `reproduce.sh`: reruns everything into `rebuilt/` and compares it with the saved results.
- `expected/`: saved output of both checkers.

## Recreate it
Run `bash reproduce.sh`. The checkers need only Python 3. The image step also needs
Pillow, tesseract, poppler (`pdftoppm`), fontconfig and the Liberation fonts.
Built with Python 3.13.18, Pillow 13.0.0, tesseract 5.3.4 and poppler 24.02.0. Other versions
can change pixels or OCR output, and the corrections in `build_side_by_side.py` match
this OCR output, so check the text against `script_transcript.txt`.

## Model
- Lexicon N (Abbott): "who" is a name. "Who's on first" = the proposition on(Who, 1B).
- Lexicon Q (Costello): "who" is a wh-word. The same words = the question ?x. on(x, 1B).
- A world assigns distinct names to 1B, 2B and LF. Propositions are sets of worlds.
- Telling, confirming, naming and correcting need a proposition. "Yes" cannot answer a wh-question.
- Stated ignorance of the name requires that it is not already settled.

## Result (20 "who" lines)
| Abbott / Costello | Outcome |
|---|---|
| N / Q | consistent (the only pair that is) |
| N / N | Costello fails: he keeps asking for a name he has been told |
| Q / Q | Abbott fails: his "yes" replies and "I'm telling you" misfire |
| Q / N | both fail |

So the hypothesis holds: each is consistent, and the readings are not shared.

## Decisions made
- Line 20 ("Who picks up the ball and throws it to what") was first encoded as a
  flat statement, which made Costello fail. The user pointed out that it is a
  separate sentence and can be a question. It is now encoded as `ask`.
- The strain on Costello's reading comes after that, in "I don't know throws it
  back to tomorrow", where "I don't know" must be a name. It contains no "who",
  so it is outside the checked set.
- "Every dollar of it" and "Why shouldn't he?" are treated as yes-type replies.

## Known limits
- Only "who" is modeled. Abbott uses "why" and "what" as ordinary question words
  too ("Why shouldn't he?", "What was that?"), so a name-only lexicon would fail for those.
- Transcript spelling and punctuation ("who's name", final periods) are the transcriber's.

## Possible next steps
- Extend the lexicon to What, I Don't Know, Why, Because, Tomorrow and I Don't Care.
- Allow a speaker to switch lexicon mid-dialogue and find the fewest switches needed.
