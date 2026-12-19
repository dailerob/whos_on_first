/-!
# Who's on First, in Lean 4

A port of `handoff/whos_on_first_check.py`. Every "who" line of the script,
plus the context lines around them, is replayed through one of two lexicons:

* `N` (Abbott):   "who" is a name.     "Who's on first" = the proposition on(Who, 1B).
* `Q` (Costello): "who" is a wh-word.  "who's on first" = the question ?x. on(x, 1B).

A world assigns distinct names to 1B, 2B and LF. An information state is the
list of worlds still live. The rules:

* tell / name / confirm / correct / say need a proposition, so they fail under `Q`.
  A correction also needs the thing corrected to be false. When Abbott makes
  such a move, the state shrinks to the worlds where Who is on first.
* seek (stated ignorance of a name) fails if that position is already settled.
* ask never fails; it is *redundant* if already settled, or false under `N`.
* mention does nothing.

The main results are `table`, which pins down every failure under all four
lexicon pairs, and `only_NQ_consistent`.
-/
namespace WhosOnFirst

inductive Name where
  | who | what | why | smith | jones
  deriving DecidableEq, Repr

inductive Pos where
  | first | second | left
  deriving DecidableEq, Repr

inductive Lexicon where
  /-- "who" is a name (Abbott's reading). -/
  | N
  /-- "who" is a question word (Costello's reading). -/
  | Q
  deriving DecidableEq, Repr

inductive Speaker where
  | abbott | costello
  deriving DecidableEq, Repr

inductive Move where
  | tell | name | confirm | correct | say | seek | ask | mention
  deriving DecidableEq, Repr

/-- Moves that need a proposition (or a name) to work on. -/
def Move.needsProp : Move → Bool
  | .tell | .name | .confirm | .correct | .say => true
  | .seek | .ask | .mention => false

structure World where
  first : Name
  second : Name
  left : Name
  deriving DecidableEq, Repr

def World.at (w : World) : Pos → Name
  | .first => w.first
  | .second => w.second
  | .left => w.left

def names : List Name := [.who, .what, .why, .smith, .jones]

/-- All 60 ways to put three distinct names on 1B, 2B and LF. -/
def worlds : List World :=
  names.flatMap fun a => names.flatMap fun b => names.filterMap fun c =>
    if a ≠ b ∧ a ≠ c ∧ b ≠ c then some ⟨a, b, c⟩ else none

abbrev State := List World

/-- Intersect a state with the proposition on(n, p). -/
def restrict (s : State) (n : Name) (p : Pos) : State :=
  s.filter fun w => decide (w.at p = n)

/-- Position `p` is settled when the state is non-empty and every live world
agrees on who plays there. (An empty state settles nothing, as in the Python.) -/
def settled : State → Pos → Bool
  | [], _ => false
  | w :: ws, p => ws.all fun v => decide (v.at p = w.at p)

/-- A line label: `n k` is "who" line k, `r k` is the reply to it, and
`a` to `d` are context lines (Costello saying he does not know the name). -/
inductive Tag where
  | n (k : Nat)
  | r (k : Nat)
  | a | b | c | d
  deriving DecidableEq, Repr

structure Line where
  tag : Tag
  speaker : Speaker
  move : Move
  pos : Pos
  words : String

/-- The 20 "who" lines (`.n 1` to `.n 20`), the replies to them (`.r 3` …) and
the context lines (`.a` … `.d`). For confirm/correct, the position is that of
the line replied to. -/
def script : List Line :=
  let A := Speaker.abbott
  let C := Speaker.costello
  [ ⟨.n 1,   A, .tell,    .first,  "Who's on first"⟩,
    ⟨.a,   C, .seek,    .first,  "I want you to tell me the names"⟩,
    ⟨.n 2,   A, .tell,    .first,  "I'm telling you. Who's on first"⟩,
    ⟨.n 3,   C, .ask,     .first,  "who's playing first?"⟩,
    ⟨.r 3,  A, .confirm, .first,  "Yes."⟩,
    ⟨.b,   C, .seek,    .first,  "I mean the fellow's name"⟩,
    ⟨.n 4,   A, .name,    .first,  "Who."⟩,
    ⟨.n 5,   A, .name,    .first,  "Who."⟩,
    ⟨.n 6,   A, .tell,    .first,  "Who is on first."⟩,
    ⟨.n 7,   A, .tell,    .first,  "I'm telling you. Who is on first."⟩,
    ⟨.n 8,   C, .ask,     .first,  "who's on first?"⟩,
    ⟨.r 8,  A, .confirm, .first,  "That's the man's name."⟩,
    ⟨.n 9,   C, .ask,     .first,  "That's who's name?"⟩,
    ⟨.r 9,  A, .confirm, .first,  "Yes."⟩,
    ⟨.n 10,  C, .ask,     .first,  "who gets the money?"⟩,
    ⟨.r 10, A, .confirm, .first,  "Every dollar of it."⟩,
    ⟨.n 11,  C, .ask,     .first,  "Who is?"⟩,
    ⟨.r 11, A, .confirm, .first,  "Yes."⟩,
    ⟨.n 12,  C, .ask,     .first,  "So who gets it?"⟩,
    ⟨.r 12, A, .confirm, .first,  "Why shouldn't he?"⟩,
    ⟨.n 13,  C, .ask,     .first,  "Who's wife?"⟩,
    ⟨.r 13, A, .confirm, .first,  "Yes."⟩,
    ⟨.n 14,  C, .ask,     .first,  "Who does?"⟩,
    ⟨.r 14, A, .confirm, .first,  "Absolutely."⟩,
    ⟨.c,   C, .seek,    .first,  "all I'm trying to find out is ... name"⟩,
    ⟨.n 15,  C, .mention, .second, "I'm not asking you who's on second."⟩,
    ⟨.n 16,  A, .correct, .second, "Who's on first!"⟩,
    ⟨.n 17,  C, .ask,     .left,   "tell me who's playing left field?"⟩,
    ⟨.n 18,  A, .correct, .left,   "Who's playing first."⟩,
    ⟨.n 19,  C, .ask,     .first,  "throw it to who?"⟩,
    ⟨.r 19, A, .confirm, .first,  "first thing you've said right"⟩,
    ⟨.d,   C, .seek,    .first,  "whoever it is grabs the ball"⟩,
    ⟨.n 20,  C, .ask,     .first,  "Who picks up the ball (and throws it to what)"⟩,
    ⟨.r 20, A, .confirm, .first,  "Yeah, it could be."⟩ ]

/-- Version 1 of the encoding, which read line 20 as a flat statement. -/
def scriptV1 : List Line :=
  script.map fun l =>
    if l.tag = .n 20 then { l with move := .say, words := "Who picks up the ball" } else l

/-- Lines 1–19 only: drop line 20 and its reply. -/
def script19 : List Line :=
  script.filter fun l => !(decide (l.tag = .n 20) || decide (l.tag = .r 20))

structure Run where
  state : State := worlds
  failsA : List Tag := []
  failsC : List Tag := []
  redundant : List Tag := []

def Run.fail (r : Run) : Speaker → Tag → Run
  | .abbott, t => { r with failsA := r.failsA ++ [t] }
  | .costello, t => { r with failsC := r.failsC ++ [t] }

def step (lex : Lexicon) (r : Run) (l : Line) : Run :=
  if l.move.needsProp then
    let ok := decide (lex = .N) &&
      (decide (l.move ≠ .correct) || (restrict r.state .who l.pos).isEmpty)
    if ok && decide (l.speaker = .abbott) then
      let r' := { r with state := restrict r.state .who .first }
      if r'.state.isEmpty then r'.fail l.speaker l.tag else r'
    else if ok then r else r.fail l.speaker l.tag
  else
    match l.move with
    | .seek => if settled r.state l.pos then r.fail l.speaker l.tag else r
    | .ask =>
      if settled r.state l.pos || (decide (lex = .N) && (restrict r.state .who l.pos).isEmpty)
      then { r with redundant := r.redundant ++ [l.tag] } else r
    | _ => r

/-- Replay a whole script through one lexicon. -/
def run (lex : Lexicon) (s : List Line) : Run := s.foldl (step lex) {}

/-- Abbott's own lines are judged by Abbott's lexicon, and Costello's by his. -/
def consistent (s : List Line) (a c : Lexicon) : Bool :=
  (run a s).failsA.isEmpty && (run c s).failsC.isEmpty

/-! ## Sanity checks on the model -/

theorem worlds_length : worlds.length = 60 := by decide +kernel

theorem script_who_lines :
    (script.map (·.tag)).filter (fun | .n _ => true | _ => false) =
      (List.range 20).map fun k => .n (k + 1) := by decide +kernel

/-! ## The results for all 20 lines -/

/-- Abbott's "who" statements and replies: the 18 that misfire under `Q`. -/
def abbottAssertions : List Tag :=
  [.n 1, .n 2, .r 3, .n 4, .n 5, .n 6, .n 7, .r 8, .r 9, .r 10, .r 11, .r 12,
   .r 13, .r 14, .n 16, .n 18, .r 19, .r 20]

/-- The four numbers that decide every lexicon pair. -/
theorem table :
    (run .N script).failsA = [] ∧
    (run .Q script).failsA = abbottAssertions ∧
    (run .N script).failsC = [.a, .b, .c, .d] ∧
    (run .Q script).failsC = [] := by decide +kernel

/-- **The hypothesis.** Each man is internally consistent on his own reading,
and that is the only pairing that works, so the readings are not shared. -/
theorem only_NQ_consistent (a c : Lexicon) :
    consistent script a c = true ↔ a = .N ∧ c = .Q := by
  cases a <;> cases c <;> decide +kernel

/-- Under Abbott's lexicon, Costello's questions are well-formed but already
answered, and first base ends up settled. -/
theorem abbott_hears_costello :
    (run .N script).redundant =
      [.n 3, .n 8, .n 9, .n 10, .n 11, .n 12, .n 13, .n 14, .n 17, .n 19, .n 20] ∧
    settled (run .N script).state .first = true := by decide +kernel

/-- Under Costello's lexicon, nothing is ever settled. -/
theorem costello_hears_abbott :
    (abbottAssertions.length = 18) ∧ settled (run .Q script).state .first = false := by
  decide +kernel

/-! ## The earlier encodings -/

/-- Lines 1–19 give the same verdict. -/
theorem only_NQ_consistent_19 (a c : Lexicon) :
    consistent script19 a c = true ↔ a = .N ∧ c = .Q := by
  cases a <;> cases c <;> decide +kernel

/-- Reading line 20 as a flat statement (version 1) breaks Costello's reading,
at line 20 only, and then no pairing is consistent. -/
theorem v1_breaks_at_20 :
    (run .Q scriptV1).failsC = [.n 20] ∧
    ∀ a c, consistent scriptV1 a c = false := by
  refine ⟨by decide +kernel, ?_⟩
  intro a c; cases a <;> cases c <;> decide +kernel

/-! ## Why: two general facts, for any state

These hold for every state and line, not just the script. -/

/-- Under `Q`, every move that needs a proposition fails, whatever the state. -/
theorem q_rejects_assertions (r : Run) (l : Line) (h : l.move.needsProp = true) :
    step .Q r l = r.fail l.speaker l.tag := by
  simp [step, h]

theorem settled_of_all {s : State} {p : Pos} {n : Name}
    (hne : s ≠ []) (h : ∀ v ∈ s, v.at p = n) : settled s p = true := by
  match s, hne with
  | w :: ws, _ =>
    simp only [settled, List.all_eq_true, decide_eq_true_eq]
    intro v hv
    rw [h v (by simp [hv]), h w (by simp)]

/-- Once a state has been narrowed to on(n, p), position `p` is settled. -/
theorem restrict_settles (s : State) (n : Name) (p : Pos)
    (hne : restrict s n p ≠ []) : settled (restrict s n p) p = true :=
  settled_of_all hne fun v hv => by
    simpa [restrict] using (List.mem_filter.mp hv).2

/-- So under `N`, once Abbott has said "Who's on first", any later statement
by Costello that he doesn't know the first baseman's name fails. -/
theorem seek_fails_once_told (lex : Lexicon) (s : State) (r : Run) (l : Line)
    (hs : r.state = restrict s .who .first) (hne : r.state ≠ [])
    (hm : l.move = .seek) (hp : l.pos = .first) :
    step lex r l = r.fail l.speaker l.tag := by
  have h := restrict_settles s .who .first (hs ▸ hne)
  rw [← hs] at h
  simp [step, hm, hp, Move.needsProp, h]

end WhosOnFirst
