# Brief: what every formalization proves

The Lean ([`lean/WhosOnFirst.lean`](lean/WhosOnFirst.lean)) and Rocq
([`rocq/WhosOnFirst.v`](rocq/WhosOnFirst.v)) files are the reference: they are
checked, and they agree with the saved Python output in
[`handoff/expected/check_output.txt`](handoff/expected/check_output.txt).
The Bend and Rattle versions should encode the **same model** (same 34 moves
in the same order, same rules) and prove the **same theorems**, so that all four can be
compared side by side. Names below are the Lean ones.

## The model, exactly

Types: `Name = who | what | why | smith | jones`, `Pos = first | second | left`,
`Lexicon = N | Q`, `Speaker = abbott | costello`,
`Move = tell | name | confirm | correct | say | seek | ask | mention`,
`Tag = n k | r k | a | b | c | d`.

- `worlds`: all `(1B, 2B, LF)` triples of pairwise distinct names, 60 of them.
- `restrict s n p`: the worlds of `s` with name `n` at `p`.
- `settled s p`: `s` is non-empty and every world in it has the same name at `p`.
  An **empty** state is **not** settled.
- `step lex r l`, with `r = (state, failsA, failsC, redundant)`:
  - If `l.move` is tell, name, confirm, correct or say:
    `ok := lex = N ∧ (l.move ≠ correct ∨ restrict state who l.pos = [])`.
    If `ok` and the speaker is Abbott, set `state := restrict state who first`,
    and fail if that is empty. Otherwise fail iff `¬ok`.
  - `seek`: fail iff `settled state l.pos`.
  - `ask`: never fails. Append to `redundant` iff
    `settled state l.pos ∨ (lex = N ∧ restrict state who l.pos = [])`.
  - `mention`: nothing.
  - "Fail" appends the line's tag to `failsA` or `failsC` by speaker.
- `run lex s`: left fold of `step lex` over `s`, from `(worlds, [], [], [])`.
- `consistent s a c := (run a s).failsA = [] ∧ (run c s).failsC = []`.

The script is the 34-entry list in either reference file (copy it verbatim,
including order). `scriptV1` replaces line 20's move with `say`; `script19`
drops `n 20` and `r 20`.

## Theorems

| Name | Statement |
|---|---|
| `worlds_length` | `worlds` has 60 elements |
| `script_who_lines` | the `n k` tags in `script` are exactly `n 1 … n 20`, in order |
| `table` | `(run N).failsA = []`, `(run Q).failsA = abbottAssertions` (the 18 tags `n1 n2 r3 n4 n5 n6 n7 r8 r9 r10 r11 r12 r13 r14 n16 n18 r19 r20`), `(run N).failsC = [a,b,c,d]`, `(run Q).failsC = []` |
| `only_NQ_consistent` | `∀ a c, consistent script a c ↔ a = N ∧ c = Q` **(the main result)** |
| `abbott_hears_costello` | `(run N).redundant = [n3 n8 n9 n10 n11 n12 n13 n14 n17 n19 n20]` and 1B is settled at the end |
| `costello_hears_abbott` | 18 Abbott moves fail under Q, and 1B is not settled at the end |
| `only_NQ_consistent_19` | the same as the main result, for `script19` |
| `v1_breaks_at_20` | `(run Q scriptV1).failsC = [n 20]` and no pair is consistent on `scriptV1` |
| `q_rejects_assertions` | for **any** run state and line whose move needs a proposition, `step Q r l = fail r` |
| `restrict_settles` | for **any** state, if `restrict s n p ≠ []` then it settles `p` |
| `seek_fails_once_told` | for **any** lexicon, if the state is `restrict s who first ≠ []`, a seek on first fails |

The first eight are finite computations (proved by `decide +kernel` in Lean
and `reflexivity` in Rocq). The last three are general and need a real proof
(induction or case analysis on lists).

## Bend

Bend 2 is dependently typed: a `law` is a claim, and a `def` of the same
name proves it. The convention is `LAWS.bend` (claims, which a person writes) and
`PROOF.bend` (proofs), checked with `bend PROOF.bend`, then rechecked with
`bend PROOF.bend --verdict`, which uses the BendTT kernel that has a proof in Lean.

- Put the model in `bend/WhosOnFirst.bend`, the theorems above as laws in
  `bend/LAWS.bend`, and their proofs in `bend/PROOF.bend`. Done means
  `bend PROOF.bend --verdict` prints ALL PROOFS CHECK.
- Finite facts should be `{==}` (both sides compute to the same term). If the
  checker's normalizer is slow on 60 worlds, say so, and don't shrink the model silently.
- Mind Bend's rules: affine by default (`+x` for reuse, `is Data` types),
  no `if` (match on `True{}`/`False{}`), `match` only on parameters or pattern
  variables, structural recursion, no mutual recursion, very little inference.
  Equality of values is `T.is_eq(a, b)`; `==` is only the type.
- Strings aren't needed in the proofs. Keep `words` out of the model, or as a
  comment, if it gets in the way.
- Run `bend guide` and read `tests/` and `demos/` in the Bend repo for working proofs.

## Rattle (and AnTT)

Rattle's contracts and proofs are written in AnTT. Read `skills/rattle/SKILL.md`
and `skills/antt/SKILL.md` in the Rattle repo first. They are required, since neither
language is Rust, Lean or Agda.

- **AnTT** (`rattle/antt/WhosOnFirst.antt` or as the crate's `specs/`): the
  model as pure definitions, and the theorems above as AnTT proofs.
- **Rattle** (`rattle/src/main.rt`): an executable implementation of `step` / `run`
  over concrete data (for example a bitmask of live worlds), with
  `ensures` contracts saying it agrees with the AnTT spec, and a `main` that
  prints the four-pair table in the same format as the Python checker.
  Done means it builds *with* proofs (not `--unproved`), and its output matches
  `handoff/expected/check_output.txt` for the table lines.
- Build it as a Bazel target following `rattle/tests/outside` in the Rattle repo.
