(** * Who's on First, in Rocq

    A port of [handoff/whos_on_first_check.py], line for line the same model
    as [lean/WhosOnFirst.lean]. Every "who" line of the script, plus the
    context lines around them, is replayed through one of two lexicons:

    - [N] (Abbott):   "who" is a name.     "Who's on first" = on(Who, 1B).
    - [Q] (Costello): "who" is a wh-word.  "who's on first" = ?x. on(x, 1B).

    A world assigns distinct names to 1B, 2B and LF; an information state is
    the list of worlds still live.

    - tell / name / confirm / correct / say need a proposition, so they fail
      under [Q]. A correction also needs the thing corrected to be false.
      When Abbott makes such a move, the state shrinks to on(Who, 1B).
    - seek (stated ignorance of a name) fails if the position is settled.
    - ask never fails; it is redundant if settled, or false under [N].
    - mention does nothing. *)

From Stdlib Require Import List Bool String.
Import ListNotations.
Open Scope string_scope.

Inductive name := Who | What | Why | Smith | Jones.
Inductive pos := First | Second | Left.
Inductive lexicon := N | Q.
Inductive speaker := Abbott | Costello.
Inductive move := Tell | NameIt | Confirm | Correct | Say | Seek | Ask | Mention.

(** A line label: [L k] is "who" line k, [R k] the reply to it, and
    [Ca] to [Cd] the context lines where Costello says he lacks the name. *)
Inductive tag := L (k : nat) | R (k : nat) | Ca | Cb | Cc | Cd.

Scheme Equality for name.
Scheme Equality for lexicon.
Scheme Equality for speaker.
Scheme Equality for move.

Definition tag_beq (x y : tag) : bool :=
  match x, y with
  | L i, L j | R i, R j => Nat.eqb i j
  | Ca, Ca | Cb, Cb | Cc, Cc | Cd, Cd => true
  | _, _ => false
  end.

Definition needs_prop (m : move) : bool :=
  match m with
  | Tell | NameIt | Confirm | Correct | Say => true
  | Seek | Ask | Mention => false
  end.

Record world := mk_world { w1b : name; w2b : name; wlf : name }.

Definition at_pos (w : world) (p : pos) : name :=
  match p with First => w1b w | Second => w2b w | Left => wlf w end.

Definition names := [Who; What; Why; Smith; Jones].

(** All 60 ways to put three distinct names on 1B, 2B and LF. *)
Definition worlds : list world :=
  flat_map (fun a => flat_map (fun b => flat_map (fun c =>
    if negb (name_beq a b) && negb (name_beq a c) && negb (name_beq b c)
    then [mk_world a b c] else []) names) names) names.

Definition state := list world.

(** Intersect a state with the proposition on(n, p). *)
Definition restrict (s : state) (n : name) (p : pos) : state :=
  filter (fun w => name_beq (at_pos w p) n) s.

Definition is_empty {A} (l : list A) : bool :=
  match l with [] => true | _ => false end.

(** Settled: non-empty, and every live world agrees on position [p]. *)
Definition settled (s : state) (p : pos) : bool :=
  match s with
  | [] => false
  | w :: ws => forallb (fun v => name_beq (at_pos v p) (at_pos w p)) ws
  end.

Record line := mk_line
  { tg : tag; spk : speaker; mv : move; ps : pos; words : string }.

(** The 20 "who" lines, the replies to them and the context lines. For
    confirm/correct, the position is that of the line replied to. *)
Definition script : list line :=
  [ mk_line (L 1)  Abbott   Tell    First  "Who's on first";
    mk_line Ca     Costello Seek    First  "I want you to tell me the names";
    mk_line (L 2)  Abbott   Tell    First  "I'm telling you. Who's on first";
    mk_line (L 3)  Costello Ask     First  "who's playing first?";
    mk_line (R 3)  Abbott   Confirm First  "Yes.";
    mk_line Cb     Costello Seek    First  "I mean the fellow's name";
    mk_line (L 4)  Abbott   NameIt  First  "Who.";
    mk_line (L 5)  Abbott   NameIt  First  "Who.";
    mk_line (L 6)  Abbott   Tell    First  "Who is on first.";
    mk_line (L 7)  Abbott   Tell    First  "I'm telling you. Who is on first.";
    mk_line (L 8)  Costello Ask     First  "who's on first?";
    mk_line (R 8)  Abbott   Confirm First  "That's the man's name.";
    mk_line (L 9)  Costello Ask     First  "That's who's name?";
    mk_line (R 9)  Abbott   Confirm First  "Yes.";
    mk_line (L 10) Costello Ask     First  "who gets the money?";
    mk_line (R 10) Abbott   Confirm First  "Every dollar of it.";
    mk_line (L 11) Costello Ask     First  "Who is?";
    mk_line (R 11) Abbott   Confirm First  "Yes.";
    mk_line (L 12) Costello Ask     First  "So who gets it?";
    mk_line (R 12) Abbott   Confirm First  "Why shouldn't he?";
    mk_line (L 13) Costello Ask     First  "Who's wife?";
    mk_line (R 13) Abbott   Confirm First  "Yes.";
    mk_line (L 14) Costello Ask     First  "Who does?";
    mk_line (R 14) Abbott   Confirm First  "Absolutely.";
    mk_line Cc     Costello Seek    First  "all I'm trying to find out is ... name";
    mk_line (L 15) Costello Mention Second "I'm not asking you who's on second.";
    mk_line (L 16) Abbott   Correct Second "Who's on first!";
    mk_line (L 17) Costello Ask     Left   "tell me who's playing left field?";
    mk_line (L 18) Abbott   Correct Left   "Who's playing first.";
    mk_line (L 19) Costello Ask     First  "throw it to who?";
    mk_line (R 19) Abbott   Confirm First  "first thing you've said right";
    mk_line Cd     Costello Seek    First  "whoever it is grabs the ball";
    mk_line (L 20) Costello Ask     First  "Who picks up the ball (and throws it to what)";
    mk_line (R 20) Abbott   Confirm First  "Yeah, it could be." ].

(** Version 1 of the encoding read line 20 as a flat statement. *)
Definition script_v1 : list line :=
  map (fun l => if tag_beq (tg l) (L 20)
                then mk_line (L 20) Costello Say First "Who picks up the ball"
                else l) script.

(** Lines 1-19 only. *)
Definition script19 : list line :=
  filter (fun l => negb (tag_beq (tg l) (L 20) || tag_beq (tg l) (R 20))) script.

Record run := mk_run
  { st : state; fails_a : list tag; fails_c : list tag; redundant : list tag }.

Definition init : run := mk_run worlds [] [] [].

Definition fail (r : run) (s : speaker) (t : tag) : run :=
  match s with
  | Abbott => mk_run (st r) (fails_a r ++ [t]) (fails_c r) (redundant r)
  | Costello => mk_run (st r) (fails_a r) (fails_c r ++ [t]) (redundant r)
  end.

Definition step (lex : lexicon) (r : run) (l : line) : run :=
  if needs_prop (mv l) then
    let ok := lexicon_beq lex N &&
              (negb (move_beq (mv l) Correct) || is_empty (restrict (st r) Who (ps l))) in
    if ok && speaker_beq (spk l) Abbott then
      let r' := mk_run (restrict (st r) Who First) (fails_a r) (fails_c r) (redundant r) in
      if is_empty (st r') then fail r' (spk l) (tg l) else r'
    else if ok then r else fail r (spk l) (tg l)
  else
    match mv l with
    | Seek => if settled (st r) (ps l) then fail r (spk l) (tg l) else r
    | Ask =>
      if settled (st r) (ps l) ||
         (lexicon_beq lex N && is_empty (restrict (st r) Who (ps l)))
      then mk_run (st r) (fails_a r) (fails_c r) (redundant r ++ [tg l])
      else r
    | _ => r
    end.

(** Replay a whole script through one lexicon. *)
Definition run_script (lex : lexicon) (s : list line) : run :=
  fold_left (step lex) s init.

(** Abbott's lines are judged by Abbott's lexicon, Costello's by his. *)
Definition consistent (s : list line) (a c : lexicon) : bool :=
  is_empty (fails_a (run_script a s)) && is_empty (fails_c (run_script c s)).

(** ** Sanity checks *)

Lemma worlds_length : List.length worlds = 60.
Proof. reflexivity. Qed.

Lemma script_who_lines :
  filter (fun t => match t with L _ => true | _ => false end) (map tg script) =
  map (fun k => L (S k)) (seq 0 20).
Proof. reflexivity. Qed.

(** ** The results for all 20 lines *)

(** Abbott's 18 "who" statements and replies, which misfire under [Q]. *)
Definition abbott_assertions : list tag :=
  [L 1; L 2; R 3; L 4; L 5; L 6; L 7; R 8; R 9; R 10; R 11; R 12;
   R 13; R 14; L 16; L 18; R 19; R 20].

(** The four facts that decide every lexicon pair. *)
Theorem table :
  fails_a (run_script N script) = [] /\
  fails_a (run_script Q script) = abbott_assertions /\
  fails_c (run_script N script) = [Ca; Cb; Cc; Cd] /\
  fails_c (run_script Q script) = [].
Proof. repeat split; reflexivity. Qed.

Lemma bool_spec_iff (a c : lexicon) (b : bool) :
  b = lexicon_beq a N && lexicon_beq c Q -> (b = true <-> a = N /\ c = Q).
Proof.
  intros ->. destruct a, c; simpl; split; intro H;
    solve [ split; reflexivity | reflexivity | discriminate
          | destruct H as [H1 H2]; discriminate ].
Qed.

(** The hypothesis: each man is internally consistent on his own reading,
    and that is the only pairing that works, so the readings are not shared. *)
Theorem only_NQ_consistent (a c : lexicon) :
  consistent script a c = true <-> a = N /\ c = Q.
Proof. apply bool_spec_iff. destruct a, c; reflexivity. Qed.

(** Under Abbott's lexicon, Costello's questions are well-formed but already
    answered, and first base ends up settled. *)
Theorem abbott_hears_costello :
  redundant (run_script N script) =
    [L 3; L 8; L 9; L 10; L 11; L 12; L 13; L 14; L 17; L 19; L 20] /\
  settled (st (run_script N script)) First = true.
Proof. split; reflexivity. Qed.

(** Under Costello's lexicon, all 18 of Abbott's moves fail and nothing is settled. *)
Theorem costello_hears_abbott :
  List.length abbott_assertions = 18 /\ settled (st (run_script Q script)) First = false.
Proof. split; reflexivity. Qed.

(** ** The earlier encodings *)

Theorem only_NQ_consistent_19 (a c : lexicon) :
  consistent script19 a c = true <-> a = N /\ c = Q.
Proof. apply bool_spec_iff. destruct a, c; reflexivity. Qed.

(** Reading line 20 as a flat statement breaks Costello's reading at line 20
    only, and then no pairing is consistent. *)
Theorem v1_breaks_at_20 :
  fails_c (run_script Q script_v1) = [L 20] /\
  forall a c, consistent script_v1 a c = false.
Proof. split; [reflexivity | destruct a, c; reflexivity]. Qed.

(** ** Why: general facts, for any state and line *)

(** Under [Q], every move that needs a proposition fails, whatever the state. *)
Theorem q_rejects_assertions (r : run) (l : line) :
  needs_prop (mv l) = true -> step Q r l = fail r (spk l) (tg l).
Proof. intro H. unfold step. rewrite H. reflexivity. Qed.

Lemma name_beq_true (a b : name) : name_beq a b = true -> a = b.
Proof. destruct a, b; simpl; congruence. Qed.

Lemma name_beq_refl (a : name) : name_beq a a = true.
Proof. destruct a; reflexivity. Qed.

(** Once a state has been narrowed to on(n, p), position [p] is settled. *)
Theorem restrict_settles (s : state) (n : name) (p : pos) :
  restrict s n p <> [] -> settled (restrict s n p) p = true.
Proof.
  intro Hne.
  assert (Hall : forall v, In v (restrict s n p) -> at_pos v p = n).
  { intros v Hv. apply filter_In in Hv. apply name_beq_true, Hv. }
  destruct (restrict s n p) as [| w ws] eqn:E; [contradiction |].
  simpl. apply forallb_forall. intros v Hv.
  rewrite (Hall v (in_cons _ _ _ Hv)), (Hall w (in_eq _ _)).
  apply name_beq_refl.
Qed.

(** So under any lexicon, once the state has been narrowed to on(Who, 1B),
    a statement that the first baseman's name is unknown fails. *)
Theorem seek_fails_once_told (lex : lexicon) (s : state) (r : run) (l : line) :
  st r = restrict s Who First -> st r <> [] -> mv l = Seek -> ps l = First ->
  step lex r l = fail r (spk l) (tg l).
Proof.
  intros Hs Hne Hm Hp.
  pose proof (restrict_settles s Who First) as Hset.
  rewrite <- Hs in Hset. specialize (Hset Hne).
  unfold step. rewrite Hm. simpl. rewrite Hp, Hset. reflexivity.
Qed.

Print Assumptions table.
Print Assumptions only_NQ_consistent.
Print Assumptions seek_fails_once_told.
