"""Consistency check for the 20 'who' lines in "Who's on First".

Two candidate lexicons:
  N  'who' is a NAME:      "who's on first" = the proposition on(Who, 1B)
  Q  'who' is a WH-WORD:   "who's on first" = the question ?x. on(x, 1B)

A world assigns a distinct name to each position. Propositions are sets of
worlds; a wh-question is "settled" when every live world gives one answer.

Rules:
  tell / confirm / correct / name   need a proposition (or a name) to work on.
                                    "Yes" cannot answer a wh-question.
  seek (stated ignorance)           needs the position NOT to be settled.
  ask                               always well-formed; a settled one is redundant.
  say (flat declarative)            needs a proposition.
"""
from itertools import permutations, product

POS = ("1B", "2B", "LF")
WORLDS = frozenset(permutations(("Who", "What", "Why", "Smith", "Jones"), 3))


def on(name, pos):
    return frozenset(w for w in WORLDS if w[POS.index(pos)] == name)


def settled(state, pos):
    return len({w[POS.index(pos)] for w in state}) == 1


# (line number or context label, speaker, move, position, words)
# For confirm/correct, the position is that of the line being replied to.
SCRIPT = [
    (1, "A", "tell", "1B", "Who's on first"),
    ("a", "C", "seek", "1B", "I want you to tell me the names"),
    (2, "A", "tell", "1B", "I'm telling you. Who's on first"),
    (3, "C", "ask", "1B", "who's playing first?"),
    ("3r", "A", "confirm", "1B", "Yes."),
    ("b", "C", "seek", "1B", "I mean the fellow's name"),
    (4, "A", "name", "1B", "Who."),
    (5, "A", "name", "1B", "Who."),
    (6, "A", "tell", "1B", "Who is on first."),
    (7, "A", "tell", "1B", "I'm telling you. Who is on first."),
    (8, "C", "ask", "1B", "who's on first?"),
    ("8r", "A", "confirm", "1B", "That's the man's name."),
    (9, "C", "ask", "1B", "That's who's name?"),
    ("9r", "A", "confirm", "1B", "Yes."),
    (10, "C", "ask", "1B", "who gets the money?"),
    ("10r", "A", "confirm", "1B", "Every dollar of it."),
    (11, "C", "ask", "1B", "Who is?"),
    ("11r", "A", "confirm", "1B", "Yes."),
    (12, "C", "ask", "1B", "So who gets it?"),
    ("12r", "A", "confirm", "1B", "Why shouldn't he?"),
    (13, "C", "ask", "1B", "Who's wife?"),
    ("13r", "A", "confirm", "1B", "Yes."),
    (14, "C", "ask", "1B", "Who does?"),
    ("14r", "A", "confirm", "1B", "Absolutely."),
    ("c", "C", "seek", "1B", "all I'm trying to find out is ... name"),
    (15, "C", "mention", "2B", "I'm not asking you who's on second."),
    (16, "A", "correct", "2B", "Who's on first!"),
    (17, "C", "ask", "LF", "tell me who's playing left field?"),
    (18, "A", "correct", "LF", "Who's playing first."),
    (19, "C", "ask", "1B", "throw it to who?"),
    ("19r", "A", "confirm", "1B", "first thing you've said right"),
    ("d", "C", "seek", "1B", "whoever it is grabs the ball"),
    (20, "C", "ask", "1B", "Who picks up the ball (and throws it to what)"),
    ("20r", "A", "confirm", "1B", "Yeah, it could be."),
]


def run(lex, script=SCRIPT):
    """Replay the dialogue through one lexicon. Returns failures by speaker,
    redundant questions, and the final information state."""
    state, fails, redundant = WORLDS, {"A": [], "C": []}, []
    for tag, who, move, pos, words in script:
        ok = True
        if move in ("tell", "name", "confirm", "correct", "say"):
            ok = lex == "N"
            if ok and move == "correct":          # the thing corrected must be false
                ok = not (state & on("Who", pos))
            if ok and who == "A":
                state &= on("Who", "1B")
                ok = bool(state)
        elif move == "seek":
            ok = not settled(state, pos)
        elif move == "ask" and (
            settled(state, pos) or (lex == "N" and not state & on("Who", pos))
        ):
            redundant.append(tag)
        if not ok:
            fails[who].append((tag, words))
    return fails, redundant, state


if __name__ == "__main__":
    nums = [s[0] for s in SCRIPT if isinstance(s[0], int)]
    assert nums == list(range(1, 21))
    for label, script in (
        ("ALL 20 LINES", SCRIPT),
        ("LINES 1-19", [s for s in SCRIPT if s[0] not in (20, "20r")]),
    ):
        print(f"\n== {label}: each speaker's own lines, by lexicon pair")
        for a, c in product("NQ", repeat=2):
            fa, fc = run(a, script)[0]["A"], run(c, script)[0]["C"]
            verdict = "CONSISTENT" if not fa and not fc else "fails"
            print(f"Abbott={a} Costello={c}: {verdict}; "
                  f"A fails {[t for t, _ in fa]}, C fails {[t for t, _ in fc]}")
    print("\n== How each man's lexicon scores the OTHER man's lines")
    f, r, s = run("N")
    print("Abbott (N) hears Costello: ill-formed/contradictory", f["C"],
          "| already answered:", r, "| 1B settled:", settled(s, "1B"))
    f, r, s = run("Q")
    n = sum(x[1] == "A" for x in SCRIPT)
    print(f"Costello (Q) hears Abbott: {len(f['A'])} of {n} moves fail",
          "| 1B settled:", settled(s, "1B"))
