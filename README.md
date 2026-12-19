# Who's on First, formalized

Abbott and Costello's "Who's on First" works because the two men read the word
*who* differently. Here that claim is made precise and machine-checked in
four languages: **Lean 4**, **Rocq**, **Bend** and **Rattle** (with AnTT, its
proof assistant).

The claim: take every line containing "who", formalize it under two
lexicons, and show that each man is internally consistent on his own reading,
and that the readings are not shared.

| Folder | Language | Status |
|---|---|---|
| [`handoff/`](handoff/) | Python | The original model and checker from the claude.ai chat, with the script transcript and scan. See [`handoff/HANDOFF.md`](handoff/HANDOFF.md). |
| [`lean/`](lean/) | Lean 4.37.1 | **Checked.** Standard axioms only: no `sorry`, no `native_decide`. |
| [`rocq/`](rocq/) | Rocq 9.1 | **Checked.** `Print Assumptions`: closed under the global context (no axioms). |
| [`bend/`](bend/) | Bend (bend2) | To do, on the Linux machine. See [`BRIEF.md`](BRIEF.md). |
| [`rattle/`](rattle/) | Rattle + AnTT | To do, on the Linux machine. See [`BRIEF.md`](BRIEF.md). |

## The model

- **Lexicon N (Abbott):** "who" is a name. "Who's on first" is the proposition on(Who, 1B).
- **Lexicon Q (Costello):** "who" is a wh-word. The same words are the question ?x. on(x, 1B).
- A **world** assigns distinct names (Who, What, Why, Smith, Jones) to 1B, 2B and LF: 60 worlds.
  An **information state** is the set of worlds still live.
- **tell / name / confirm / correct / say** need a proposition, so they fail under Q.
  A correction also needs the thing corrected to be false. When Abbott makes
  such a move, the state shrinks to on(Who, 1B).
- **seek** (Costello saying he doesn't know the name) fails if the position is already settled.
- **ask** never fails; under N it can be redundant (already answered, or false).
- **mention** does nothing.

The script is 34 moves: the 20 "who" lines, Abbott's replies to them, and the
four context lines where Costello says he still lacks the name. Each speaker's
lines are judged by his own lexicon.

## The result

| Abbott / Costello | Outcome |
|---|---|
| **N / Q** | **consistent**, the only pair that is |
| N / N | Costello fails at a, b, c, d: he keeps asking for a name he has been told |
| Q / Q | Abbott fails on all 18 of his "who" moves: "yes" can't answer a wh-question |
| Q / N | both fail |

In Lean and Rocq this is `only_NQ_consistent : consistent script a c = true ↔ a = N ∧ c = Q`,
together with `table`, which pins down every failure list exactly. There are also
general lemmas that hold for any state and line, and explain *why*: under Q every
assertion fails (`q_rejects_assertions`), and under N, once Abbott has said
"Who's on first", Costello can no longer claim not to know (`seek_fails_once_told`).

See [`BRIEF.md`](BRIEF.md) for the full list of theorems that every
formalization proves.

## Checking

```sh
bash tools/check.sh        # checks every language whose toolchain is installed
```

Or one at a time:

```sh
cd lean && lake build                                  # Lean (elan picks the version)
cd rocq && coqc -Q . WhosOnFirst WhosOnFirst.v         # Rocq
```

Setting up the Linux machine for Bend and Rattle: [`docs/REMOTE_SETUP.md`](docs/REMOTE_SETUP.md).

## Note on the script

`handoff/Whos_on_First.pdf` and `handoff/script_transcript.txt` are a scan and
a transcription of an abridged version of the routine taken from a website. Keep
this repository private unless you have the right to publish them.
