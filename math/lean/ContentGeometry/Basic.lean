/-
  Content and geometry: the core definitions and lemmas of the model, checked by Lean 4 + Mathlib.

  Everything is over finite state spaces with real-valued probabilities.
  Section numbers refer to the paper "Content and Geometry: a generative model over parents and children".
-/
import Mathlib.Analysis.SpecialFunctions.Log.Basic
import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Data.Fintype.BigOperators

open Finset

namespace ContentGeometry

/-! ## §2  Distributions and links -/

/-- A probability distribution on a finite type. -/
structure Dist (α : Type*) [Fintype α] where
  p : α → ℝ
  nonneg : ∀ a, 0 ≤ p a
  sum_one : ∑ a, p a = 1

/-- A link (Markov kernel) from a parent space `S` to a child space `O`:
    for each state of the parent, a distribution over the child's outcomes. -/
structure Link (S O : Type*) [Fintype O] where
  k : S → O → ℝ
  nonneg : ∀ s o, 0 ≤ k s o
  sum_one : ∀ s, ∑ o, k s o = 1

variable {S O X : Type*} [Fintype S] [Fintype O] [Fintype X]

/-- The joint of a parent belief and a link: `p(s, o) = P(s) A(o | s)`. -/
def joint (P : Dist S) (A : Link S O) : Dist (S × O) where
  p x := P.p x.1 * A.k x.1 x.2
  nonneg x := mul_nonneg (P.nonneg _) (A.nonneg _ _)
  sum_one := by
    rw [Fintype.sum_prod_type]
    simp_rw [← Finset.mul_sum, A.sum_one, mul_one, P.sum_one]

/-- The predicted outcome: a belief over the parent pushed through the link. -/
def Link.push (A : Link S O) (P : Dist S) : Dist O where
  p o := ∑ s, P.p s * A.k s o
  nonneg o := sum_nonneg fun s _ => mul_nonneg (P.nonneg s) (A.nonneg s o)
  sum_one := by
    rw [Finset.sum_comm]
    simp_rw [← Finset.mul_sum, A.sum_one, mul_one, P.sum_one]

/-- Stacking two links: the outcome of the upper link is the state of the lower one. -/
def Link.comp (A : Link S O) (B : Link O X) : Link S X where
  k s x := ∑ o, A.k s o * B.k o x
  nonneg s x := sum_nonneg fun o _ => mul_nonneg (A.nonneg s o) (B.nonneg o x)
  sum_one s := by
    rw [Finset.sum_comm]
    simp_rw [← Finset.mul_sum, B.sum_one, mul_one, A.sum_one]

/-- Proposition 2.3: pushing through a stack of links is pushing through each in turn. -/
theorem push_comp (A : Link S O) (B : Link O X) (P : Dist S) :
    ((A.comp B).push P).p = (B.push (A.push P)).p := by
  funext x
  simp only [Link.push, Link.comp, Finset.mul_sum, Finset.sum_mul]
  rw [Finset.sum_comm]
  exact Finset.sum_congr rfl fun o _ => Finset.sum_congr rfl fun s _ => by ring

/-! ## §1  Roles are per edge -/

/-- A directed graph on nodes; `edge p c` reads "`p` is a parent of `c`". -/
structure Graph (V : Type*) where
  edge : V → V → Prop
  irrefl : ∀ v, ¬ edge v v

/-- The role a node plays on one edge. -/
inductive Role | state | outcome
  deriving DecidableEq

/-- The role a node `v` plays on an edge `p → c`: the state if it is the parent,
    the outcome if it is the child, none otherwise. Roles are attached to edges. -/
def Graph.role {V : Type*} [DecidableEq V] (G : Graph V) {p c : V} (_ : G.edge p c) (v : V) :
    Option Role :=
  if v = p then some Role.state else if v = c then some Role.outcome else none

/-- Proposition 3.3 (a): on any edge the parent is the state and the child is the outcome;
    they are different nodes, so the roles on one edge never clash. -/
theorem Graph.role_parent_child {V : Type*} [DecidableEq V] (G : Graph V) {p c : V}
    (h : G.edge p c) : G.role h p = some Role.state ∧ G.role h c = some Role.outcome ∧ p ≠ c := by
  have hpc : c ≠ p := fun e => G.irrefl p (e ▸ h)
  refine ⟨?_, ?_, fun e => hpc e.symm⟩
  · simp [Graph.role]
  · simp [Graph.role, hpc]

/-- Proposition 3.3 (b): a node with a parent and a child is the outcome on the first edge
    and the state on the second. -/
theorem Graph.both_roles {V : Type*} [DecidableEq V] (G : Graph V) {a v c : V}
    (h₁ : G.edge a v) (h₂ : G.edge v c) :
    G.role h₁ v = some Role.outcome ∧ G.role h₂ v = some Role.state :=
  ⟨(G.role_parent_child h₁).2.1, (G.role_parent_child h₂).1⟩

/-! ## §2  One link, split into geometry and content -/

/-- The four kinds of edge between the parts of a parent and the parts of a child. -/
inductive Part | geo | con
  deriving DecidableEq

variable {G C G' C' : Type*} [Fintype G] [Fintype C] [Fintype G'] [Fintype C']

/-- A link whose child parts are conditionally independent given the parent:
    `A((g', c') | (g, c)) = A^geo(g' | g, c) · A^con(c' | g, c)`. -/
def Link.split (Ag : Link (G × C) G') (Ac : Link (G × C) C') : Link (G × C) (G' × C') where
  k s o := Ag.k s o.1 * Ac.k s o.2
  nonneg s o := mul_nonneg (Ag.nonneg _ _) (Ac.nonneg _ _)
  sum_one s := by
    rw [Fintype.sum_prod_type, ← Finset.sum_mul_sum, Ag.sum_one, Ac.sum_one, one_mul]

/-- A link into a child part "has no edge from the parent's content" when it ignores it. -/
def NoEdgeFromCon {Y : Type*} [Fintype Y] (K : Link (G × C) Y) : Prop :=
  ∀ g c c', K.k (g, c) = K.k (g, c')

/-- The geometry marginal of a belief over a node. -/
def Dist.geo (P : Dist (G × C)) : Dist G where
  p g := ∑ c, P.p (g, c)
  nonneg g := sum_nonneg fun c _ => P.nonneg _
  sum_one := by rw [← Fintype.sum_prod_type]; exact P.sum_one

/-- Proposition 2.5: if there is no content-to-geometry edge, the child's geometry is predicted
    from the parent's geometry alone (here through the link at any fixed content `c₀`). -/
theorem geo_closed (P : Dist (G × C)) (Ag : Link (G × C) G') (Ac : Link (G × C) C')
    (h : NoEdgeFromCon Ag) (c₀ : C) (g' : G') :
    ((Ag.split Ac).push P).geo.p g' = ∑ g, P.geo.p g * Ag.k (g, c₀) g' := by
  simp only [Dist.geo, Link.push, Link.split]
  have : ∀ s : G × C, ∑ c', P.p s * (Ag.k s g' * Ac.k s c') = P.p s * Ag.k s g' := by
    intro s; rw [← Finset.mul_sum, ← Finset.mul_sum, Ac.sum_one, mul_one]
  rw [Finset.sum_comm]; simp_rw [this]
  rw [Fintype.sum_prod_type]
  refine Finset.sum_congr rfl fun g _ => ?_
  rw [Finset.sum_mul]
  exact Finset.sum_congr rfl fun c _ => by rw [h g c c₀]

/-! ## §2  Moves: transitions of a node under an act -/

/-- A transition of a node under acts `U`: content and place to content and place. -/
abbrev Trans (U : Type*) (G C : Type*) [Fintype G] [Fintype C] := U → Link (G × C) (G × C)

/-- A move that acts on geometry only and keeps content: `T_u = B_u ⊗ id`. -/
def geoMove [DecidableEq C] {U : Type*} (B : U → Link G G) : Trans U G C := fun u =>
  { k := fun s s' => (B u).k s.1 s'.1 * (if s'.2 = s.2 then 1 else 0)
    nonneg := fun s s' => mul_nonneg ((B u).nonneg _ _) (by split_ifs <;> norm_num)
    sum_one := fun s => by
      rw [Fintype.sum_prod_type]
      dsimp only
      have h : ∀ x, ∑ y : C, (B u).k s.1 x * (if y = s.2 then (1:ℝ) else 0) = (B u).k s.1 x := by
        intro x; rw [← Finset.mul_sum]; simp
      simp_rw [h]; exact (B u).sum_one _ }

/-- The content marginal of a belief over a node. -/
def Dist.con (P : Dist (G × C)) : Dist C where
  p c := ∑ g, P.p (g, c)
  nonneg c := sum_nonneg fun g _ => P.nonneg _
  sum_one := by rw [Finset.sum_comm, ← Fintype.sum_prod_type]; exact P.sum_one

/-- Proposition 2.7: a geometry-only move leaves the content belief unchanged
    (going somewhere cannot change which context holds; opening a bottle needs a general `T_u`). -/
theorem geoMove_keeps_con [DecidableEq C] {U : Type*} (B : U → Link G G) (u : U) (P : Dist (G × C)) :
    ((geoMove (C := C) B u).push P).con.p = P.con.p := by
  funext c
  simp only [Dist.con, Link.push, geoMove]
  rw [Finset.sum_comm]
  rw [Fintype.sum_prod_type]
  refine Finset.sum_congr rfl fun g _ => ?_
  have : ∀ c₀ : C, ∑ g' : G, P.p (g, c₀) * ((B u).k (g, c₀).1 g' * (if c = c₀ then 1 else 0))
      = if c = c₀ then P.p (g, c₀) else 0 := by
    intro c₀
    split_ifs with hc
    · simp only [mul_one]; rw [← Finset.mul_sum, (B u).sum_one, mul_one]
    · simp
  simp_rw [this]
  simp

/-- Proposition 4.5 (a): a geometry-only move acts on the geometry belief alone:
    the geometry marginal after the move is the geometry marginal pushed through `B u`. -/
theorem geoMove_geo [DecidableEq C] {U : Type*} (B : U → Link G G) (u : U) (P : Dist (G × C)) :
    ((geoMove (C := C) B u).push P).geo.p = ((B u).push P.geo).p := by
  funext g'
  simp only [Dist.geo, Link.push, geoMove]
  have h : ∀ s : G × C, ∑ c' : C, P.p s * ((B u).k s.1 g' * (if c' = s.2 then (1:ℝ) else 0))
      = P.p s * (B u).k s.1 g' := by
    intro s; rw [← Finset.mul_sum, ← Finset.mul_sum]; simp
  rw [Finset.sum_comm]
  simp_rw [h]
  rw [Fintype.sum_prod_type]
  refine Finset.sum_congr rfl fun g _ => ?_
  rw [Finset.sum_mul]

/-- Proposition 4.5 (b): a move at the parent reaches the child's geometry through the
    geometry-to-geometry edge. With no content-to-geometry edge, the child's predicted geometry
    after a geometry-only move is the parent's geometry belief pushed through the move and then
    through the edge. -/
theorem move_then_edge [DecidableEq C] {U : Type*} (B : U → Link G G) (u : U) (P : Dist (G × C))
    (Ag : Link (G × C) G') (Ac : Link (G × C) C') (h : NoEdgeFromCon Ag) (c₀ : C) (g'' : G') :
    ((Ag.split Ac).push ((geoMove (C := C) B u).push P)).geo.p g''
      = ∑ g', ((B u).push P.geo).p g' * Ag.k (g', c₀) g'' := by
  rw [geo_closed _ Ag Ac h c₀ g'', geoMove_geo]

/-! ## §3  Inference: free energy -/

/-- Variational free energy of a belief `Q` about the parent after reading outcome `o`. -/
noncomputable def freeEnergy (Q P : Dist S) (A : Link S O) (o : O) : ℝ :=
  ∑ s, Q.p s * (Real.log (Q.p s) - Real.log (P.p s * A.k s o))

/-- The evidence `p(o)`. -/
def evidence (P : Dist S) (A : Link S O) (o : O) : ℝ := (A.push P).p o

/-- Proposition 3.2: with everything positive, free energy is an upper bound on surprise,
    `F[Q] ≥ − ln p(o)`. -/
theorem freeEnergy_ge (Q P : Dist S) (A : Link S O) (o : O)
    (hQ : ∀ s, 0 < Q.p s) (hP : ∀ s, 0 < P.p s) (hA : ∀ s, 0 < A.k s o) :
    - Real.log (evidence P A o) ≤ freeEnergy Q P A o := by
  have hne : Nonempty S := by
    by_contra h
    rw [not_nonempty_iff] at h
    have := Q.sum_one; simp at this
  set e := evidence P A o with he
  have he0 : 0 < e := by
    simp only [he, evidence, Link.push]
    exact Finset.sum_pos (fun s _ => mul_pos (hP s) (hA s)) Finset.univ_nonempty
  -- r s := posterior / Q, and ln r ≤ r - 1
  have key : ∀ s, Q.p s * (Real.log (P.p s * A.k s o) - Real.log e - Real.log (Q.p s))
      ≤ P.p s * A.k s o / e - Q.p s := by
    intro s
    have hq := hQ s
    have hpa : 0 < P.p s * A.k s o := mul_pos (hP s) (hA s)
    have hr : 0 < P.p s * A.k s o / e / Q.p s := div_pos (div_pos hpa he0) hq
    have h1 := Real.log_le_sub_one_of_pos hr
    rw [Real.log_div (div_pos hpa he0).ne' hq.ne', Real.log_div hpa.ne' he0.ne'] at h1
    have := mul_le_mul_of_nonneg_left h1 hq.le
    calc Q.p s * (Real.log (P.p s * A.k s o) - Real.log e - Real.log (Q.p s))
        ≤ Q.p s * (P.p s * A.k s o / e / Q.p s - 1) := this
      _ = P.p s * A.k s o / e - Q.p s := by field_simp
  have hsum := Finset.sum_le_sum fun s (_ : s ∈ Finset.univ) => key s
  have hpost : ∑ s, P.p s * A.k s o / e = 1 := by
    simp_rw [div_eq_mul_inv]
    rw [← Finset.sum_mul]
    show (∑ s, P.p s * A.k s o) * e⁻¹ = 1
    rw [he]; exact mul_inv_cancel₀ he0.ne'
  rw [Finset.sum_sub_distrib, hpost, Q.sum_one, sub_self] at hsum
  have hF : - ∑ s, Q.p s * (Real.log (P.p s * A.k s o) - Real.log e - Real.log (Q.p s))
      - freeEnergy Q P A o = ∑ s, Q.p s * Real.log e := by
    simp only [freeEnergy]
    rw [← Finset.sum_neg_distrib, ← Finset.sum_sub_distrib]
    exact Finset.sum_congr rfl fun s _ => by ring
  rw [← Finset.sum_mul, Q.sum_one, one_mul] at hF
  linarith

end ContentGeometry
