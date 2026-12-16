/-
  Content and geometry, part 2: salience, the choice rule, learning and the look-ahead recursion.
-/
import ContentGeometry.Basic

open Finset

namespace ContentGeometry

variable {S O : Type*} [Fintype S] [Fintype O]

/-- A finite sum of quotients by one number is the quotient of the sum. -/
theorem sum_div_const {α : Type*} [Fintype α] (f : α → ℝ) (c : ℝ) :
    ∑ a, f a / c = (∑ a, f a) / c := by
  simp_rw [div_eq_mul_inv]; rw [Finset.sum_mul]

/-! ## §4  Salience: two forms of the same quantity -/

/-- Shannon entropy (natural log). -/
noncomputable def entropy {α : Type*} [Fintype α] (p : α → ℝ) : ℝ := - ∑ a, p a * Real.log (p a)

/-- The posterior over the parent after outcome `o`, by Bayes' rule. -/
noncomputable def posterior (Q : Dist S) (A : Link S O) (o : O) (s : S) : ℝ :=
  Q.p s * A.k s o / (A.push Q).p o

/-- Salience as expected information gain:
    `𝔼_{Q(o)} KL[ Q(s | o) ‖ Q(s) ]`. -/
noncomputable def salienceKL (Q : Dist S) (A : Link S O) : ℝ :=
  ∑ o, (A.push Q).p o * ∑ s, posterior Q A o s * (Real.log (posterior Q A o s) - Real.log (Q.p s))

/-- Salience in closed form: `H[Q(o)] − 𝔼_{Q(s)} H[A(· | s)]`. -/
noncomputable def salience (Q : Dist S) (A : Link S O) : ℝ :=
  entropy (A.push Q).p - ∑ s, Q.p s * entropy (A.k s)

/-- Proposition 4.2: the two forms agree when the belief and the link are positive. -/
theorem salienceKL_eq_salience [Nonempty S] (Q : Dist S) (A : Link S O)
    (hQ : ∀ s, 0 < Q.p s) (hA : ∀ s o, 0 < A.k s o) :
    salienceKL Q A = salience Q A := by
  have hQo : ∀ o, 0 < (A.push Q).p o := fun o =>
    Finset.sum_pos (fun s _ => mul_pos (hQ s) (hA s o)) Finset.univ_nonempty
  have step : ∀ o s, (A.push Q).p o * (posterior Q A o s *
      (Real.log (posterior Q A o s) - Real.log (Q.p s)))
      = Q.p s * A.k s o * Real.log (A.k s o) - Q.p s * A.k s o * Real.log ((A.push Q).p o) := by
    intro o s
    have h1 := hQo o; have h2 := hQ s; have h3 := hA s o
    unfold posterior
    rw [Real.log_div (by positivity) h1.ne', Real.log_mul h2.ne' h3.ne']
    field_simp
    ring
  have hlast : ∀ o, ∑ s, Q.p s * A.k s o * Real.log ((A.push Q).p o)
      = (A.push Q).p o * Real.log ((A.push Q).p o) := by
    intro o; rw [← Finset.sum_mul]; rfl
  unfold salienceKL salience entropy
  have hL : ∑ o, (A.push Q).p o * ∑ s, posterior Q A o s *
      (Real.log (posterior Q A o s) - Real.log (Q.p s))
      = ∑ s, ∑ o, Q.p s * (A.k s o * Real.log (A.k s o))
        - ∑ o, (A.push Q).p o * Real.log ((A.push Q).p o) := by
    simp_rw [Finset.mul_sum, step, Finset.sum_sub_distrib, hlast]
    rw [Finset.sum_comm]; simp_rw [mul_assoc]
  have hR : ∑ s, Q.p s * -∑ o, A.k s o * Real.log (A.k s o)
      = - ∑ s, ∑ o, Q.p s * (A.k s o * Real.log (A.k s o)) := by
    simp_rw [mul_neg, Finset.mul_sum, Finset.sum_neg_distrib]
  rw [hL, hR]; ring

/-! ## §4  Expected free energy and the choice rule -/

/-- One-step expected free energy of a move: minus salience, minus expected log preference. -/
noncomputable def efe1 (Q : Dist S) (A : Link S O) (lnC : O → ℝ) : ℝ :=
  - salience Q A - ∑ o, (A.push Q).p o * lnC o

/-- The choice rule: a softmax over minus expected free energy with precision `γ`. -/
noncomputable def softmax {U : Type*} [Fintype U] [Nonempty U] (γ : ℝ) (Gf : U → ℝ) : Dist U where
  p u := Real.exp (-γ * Gf u) / ∑ v, Real.exp (-γ * Gf v)
  nonneg u := div_nonneg (Real.exp_pos _).le (sum_nonneg fun v _ => (Real.exp_pos _).le)
  sum_one := by
    rw [sum_div_const]
    exact div_self (ne_of_gt (Finset.sum_pos (fun v _ => Real.exp_pos _) Finset.univ_nonempty))

/-- Proposition 4.4: with `γ ≥ 0`, a move with lower expected free energy is at least as likely. -/
theorem softmax_anti {U : Type*} [Fintype U] [Nonempty U] {γ : ℝ} (hγ : 0 ≤ γ)
    (Gf : U → ℝ) {u v : U} (h : Gf u ≤ Gf v) : (softmax γ Gf).p v ≤ (softmax γ Gf).p u := by
  have hZ : 0 < ∑ w, Real.exp (-γ * Gf w) :=
    Finset.sum_pos (fun w _ => Real.exp_pos _) Finset.univ_nonempty
  have hle : -γ * Gf v ≤ -γ * Gf u := by nlinarith
  simp only [softmax]
  exact div_le_div_of_nonneg_right (Real.exp_le_exp.mpr hle) hZ.le

/-- The look-ahead recursion (sophisticated inference), by recursion on the depth:
    the value of a move is its one-step value plus the expected value of the next choice,
    each next move weighted by the choice rule. -/
noncomputable def soph {B U : Type*} [Fintype U] [Nonempty U] (γ : ℝ) (G1 : B → U → ℝ)
    (pred : B → U → Dist O) (next : B → U → O → B) : ℕ → B → U → ℝ
  | 0, b, u => G1 b u
  | n + 1, b, u => G1 b u + ∑ o, (pred b u).p o *
      ∑ u', (softmax γ (soph γ G1 pred next n (next b u o))).p u' * soph γ G1 pred next n (next b u o) u'

theorem soph_zero {B U : Type*} [Fintype U] [Nonempty U] (γ : ℝ) (G1 : B → U → ℝ)
    (pred : B → U → Dist O) (next : B → U → O → B) (b : B) (u : U) :
    soph γ G1 pred next 0 b u = G1 b u := rfl

/-! ## §5  Learning the links -/

/-- Dirichlet counts behind a link. -/
structure Counts (S O : Type*) where
  a : S → O → ℝ
  pos : ∀ s o, 0 < a s o

/-- The link learned from counts: each column normalised. -/
noncomputable def Counts.link [Nonempty O] (c : Counts S O) : Link S O where
  k s o := c.a s o / ∑ o', c.a s o'
  nonneg s o := div_nonneg (c.pos s o).le (sum_nonneg fun o' _ => (c.pos s o').le)
  sum_one s := by
    rw [sum_div_const]
    exact div_self (ne_of_gt (Finset.sum_pos (fun o' _ => c.pos s o') Finset.univ_nonempty))

/-- The end-of-trial update: add the outer product of the end-of-trial beliefs. -/
def Counts.update (c : Counts S O) (qs : Dist S) (qo : Dist O) : Counts S O where
  a s o := c.a s o + qs.p s * qo.p o
  pos s o := add_pos_of_pos_of_nonneg (c.pos s o) (mul_nonneg (qs.nonneg s) (qo.nonneg o))

/-- Proposition 5.2: each update adds exactly one unit of evidence in total. -/
theorem Counts.update_total (c : Counts S O) (qs : Dist S) (qo : Dist O) :
    ∑ s, ∑ o, (c.update qs qo).a s o = ∑ s, ∑ o, c.a s o + 1 := by
  simp only [Counts.update, Finset.sum_add_distrib]
  rw [← Finset.sum_mul_sum, qs.sum_one, qo.sum_one, mul_one]

/-! ## §7  Worked example: the learned cue link of the white pyramid game -/

/-- After game 1 the cue counts at C were (7.939, 1.032) under "food in A"; the learned chance of
    cue group 1 there is above 0.88. -/
example : (0.88 : ℝ) < 7.939 / (7.939 + 1.032) := by norm_num

/-- ... and (1.061, 4.968) under "food in B"; the chance of cue group 2 there is above 0.82. -/
example : (0.82 : ℝ) < 4.968 / (1.061 + 4.968) := by norm_num

end ContentGeometry
