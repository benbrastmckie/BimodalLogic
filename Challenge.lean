import FormalSystem.Semantics.TruthClauses
import FormalSystem.Semantics.PointTransport
import FormalSystem.StarLanguage.StarTruth
import FormalSystem.StarLanguage.StarStateLocal

namespace FormalSystem.Semantics.TemporalIntervals

open TruthClauses

theorem release_iff_forall {L : Type} [TruthEnv L] [BotClause L] [ImpClause L] [UntlClause L]
    {F : TaskFrame} (M : TaskModel F) (τ : WorldHistory F) (t : F.Duration)
    (e : TruthEnv.Env L F) (event guard : L) :
    TruthEnv.T M τ t e (neg (UntlClause.untl (neg guard) (neg event))) ↔
      ∀ s : F.Duration, t < s → TruthEnv.T M τ s e event ∨
        ∃ r : F.Duration, t < r ∧ r < s ∧ TruthEnv.T M τ r e guard := sorry


theorem trigger_iff_forall {L : Type} [TruthEnv L] [BotClause L] [ImpClause L] [SnceClause L]
    {F : TaskFrame} (M : TaskModel F) (τ : WorldHistory F) (t : F.Duration)
    (e : TruthEnv.Env L F) (event guard : L) :
    TruthEnv.T M τ t e (neg (SnceClause.snce (neg guard) (neg event))) ↔
      ∀ s : F.Duration, s < t → TruthEnv.T M τ s e event ∨
        ∃ r : F.Duration, s < r ∧ r < t ∧ TruthEnv.T M τ r e guard := sorry


theorem allFuture_persist_of_tense {L : Type} [TruthEnv L] [AllFutureClause L]
    {F : TaskFrame} {M : TaskModel F} {τ : WorldHistory F} {e : TruthEnv.Env L F}
    {t s : F.Duration} {P : L}
    (h : TruthEnv.T M τ t e (AllFutureClause.allFuture P)) (hts : t < s) :
    TruthEnv.T M τ s e (AllFutureClause.allFuture P) := sorry


theorem allPast_persist_of_tense {L : Type} [TruthEnv L] [AllPastClause L]
    {F : TaskFrame} {M : TaskModel F} {τ : WorldHistory F} {e : TruthEnv.Env L F}
    {t s : F.Duration} {P : L}
    (h : TruthEnv.T M τ t e (AllPastClause.allPast P)) (hst : s < t) :
    TruthEnv.T M τ s e (AllPastClause.allPast P) := sorry


def SameStateNowEnv {L : Type} [TruthEnv L] {F : TaskFrame} (p q : Point L F) : Prop := sorry


def ShiftedEnv {L : Type} [TruthEnv L] {F : TaskFrame} (Δ : F.Duration)
    (shift : TruthEnv.Env L F → TruthEnv.Env L F) (p q : Point L F) : Prop := sorry


theorem SameStateNowEnv.intro {L : Type} [TruthEnv L] {F : TaskFrame} (τ σ : WorldHistory F)
    (t : F.Duration) {e : TruthEnv.Env L F} (h : τ.state t = σ.state t) :
    SameStateNowEnv (⟨τ, t, e⟩ : Point L F) ⟨σ, t, e⟩ := sorry


theorem ShiftedEnv.intro {L : Type} [TruthEnv L] {F : TaskFrame} (σ : WorldHistory F)
    (t Δ : F.Duration) (shift : TruthEnv.Env L F → TruthEnv.Env L F)
    (e : TruthEnv.Env L F) :
    ShiftedEnv Δ shift (⟨σ.timeShift Δ, t, e⟩ : Point L F) ⟨σ, t + Δ, shift e⟩ := sorry


theorem star_iffTransport_timeShift {F : TaskFrame} (M : TaskModel F) (Δ : F.Duration)
    (φ : StarFormula) :
    IffTransport (ShiftedEnv (L := StarFormula) Δ (fun v i => v i + Δ)) M M φ φ := sorry


theorem star_iffTransport_stateLocal {F : TaskFrame} {φ : StarFormula} (hφ : φ.StateLocal)
    (M : TaskModel F) :
    IffTransport (SameStateNowEnv (L := StarFormula)) M M φ φ := sorry

