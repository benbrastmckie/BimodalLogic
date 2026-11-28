import FormalSystem.Syntax.Formula
import FormalSystem.PlusLanguage.Formula

namespace FormalSystem.Syntax.Formula

theorem diamond_expand (A : Formula) : A.diamond = A.neg.box.neg := sorry

theorem next_expand (A : Formula) : A.next = Formula.untl Formula.bot A := sorry

theorem prev_expand (A : Formula) : A.prev = Formula.snce Formula.bot A := sorry

theorem after_expand (A B : Formula) : A.after B = Formula.untl A.neg (A.and B) := sorry

theorem neg_expand (A : Formula) : A.neg = sig% Sig.neg A := sorry

theorem top_expand : Formula.top = sig% Sig.top := sorry

theorem and_expand (A B : Formula) : A.and B = sig% Sig.and A B := sorry

theorem or_expand (A B : Formula) : A.or B = sig% Sig.or A B := sorry

theorem someFuture_expand (A : Formula) : A.someFuture = sig% Sig.someFuture A := sorry

theorem allFuture_expand (A : Formula) : A.allFuture = sig% Sig.allFuture A := sorry

theorem somePast_expand (A : Formula) : A.somePast = sig% Sig.somePast A := sorry

theorem allPast_expand (A : Formula) : A.allPast = sig% Sig.allPast A := sorry

theorem kPlus_expand (A : Formula) : A.kPlus = sig% Sig.kPlus A := sorry

theorem kMinus_expand (A : Formula) : A.kMinus = sig% Sig.kMinus A := sorry

theorem always_expand (A : Formula) : A.always = sig% Sig.always A := sorry

theorem sometimes_expand (A : Formula) : A.sometimes = sig% Sig.sometimes A := sorry

theorem weakFuture_expand (A : Formula) : A.weakFuture = A.and A.allFuture := sorry

theorem weakPast_expand (A : Formula) : A.weakPast = A.and A.allPast := sorry

theorem co_expand (A : Formula) :
    A.co = (Formula.always (A.allPast.imp A.allPast.someFuture)).imp
      (A.allPast.imp A.allFuture) := sorry


theorem diamond_expand (A : PlusFormula) : A.diamond = A.neg.box.neg := sorry

theorem dstab_expand (A : PlusFormula) : A.dstab = A.neg.stab.neg := sorry

theorem next_expand (A : PlusFormula) : A.next = PlusFormula.untl PlusFormula.bot A := sorry

theorem prev_expand (A : PlusFormula) : A.prev = PlusFormula.snce PlusFormula.bot A := sorry

theorem after_expand (A B : PlusFormula) :
    A.after B = PlusFormula.untl A.neg (A.and B) := sorry

theorem neg_expand (A : PlusFormula) : A.neg = sig% FormalSystem.Syntax.Sig.neg A := sorry

theorem top_expand : PlusFormula.top = sig% FormalSystem.Syntax.Sig.top := sorry

theorem and_expand (A B : PlusFormula) :
    A.and B = sig% FormalSystem.Syntax.Sig.and A B := sorry

theorem or_expand (A B : PlusFormula) :
    A.or B = sig% FormalSystem.Syntax.Sig.or A B := sorry

theorem iff_expand (A B : PlusFormula) : A.iff B = (A.imp B).and (B.imp A) := sorry

theorem someFuture_expand (A : PlusFormula) :
    A.someFuture = sig% FormalSystem.Syntax.Sig.someFuture A := sorry

theorem allFuture_expand (A : PlusFormula) :
    A.allFuture = sig% FormalSystem.Syntax.Sig.allFuture A := sorry

theorem somePast_expand (A : PlusFormula) :
    A.somePast = sig% FormalSystem.Syntax.Sig.somePast A := sorry

theorem allPast_expand (A : PlusFormula) :
    A.allPast = sig% FormalSystem.Syntax.Sig.allPast A := sorry

theorem kPlus_expand (A : PlusFormula) :
    A.kPlus = sig% FormalSystem.Syntax.Sig.kPlus A := sorry

theorem kMinus_expand (A : PlusFormula) :
    A.kMinus = sig% FormalSystem.Syntax.Sig.kMinus A := sorry

theorem always_expand (A : PlusFormula) :
    A.always = sig% FormalSystem.Syntax.Sig.always A := sorry

theorem sometimes_expand (A : PlusFormula) :
    A.sometimes = sig% FormalSystem.Syntax.Sig.sometimes A := sorry

theorem Will_expand (A : PlusFormula) : A.Will = PlusFormula.stab A.allFuture := sorry

theorem will_expand (A : PlusFormula) : A.will = PlusFormula.stab A.someFuture := sorry

theorem Could_expand (A : PlusFormula) : A.Could = PlusFormula.dstab A.allFuture := sorry

theorem could_expand (A : PlusFormula) : A.could = PlusFormula.dstab A.someFuture := sorry

