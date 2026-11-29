(** * SystemProfile.v – system profiles (QUANTUM, DETERMINISTIC, BCI_OPEN) with mode‑specific parameters *)
Require Import Coq.Reals.Reals.
Open Scope R_scope.

Section SystemProfile.
  Inductive SystemProfile := QUANTUM | DETERMINISTIC | BCI_OPEN.
  Parameter active_profile : SystemProfile.
  Parameter profile_quarantine_mode : SystemProfile -> Type.

  (* Fixed profile values: configuration, not axioms. *)
  Definition profile_rho_max (p : SystemProfile) : R :=
    match p with
    | QUANTUM => 0.85
    | DETERMINISTIC => 0.92
    | BCI_OPEN => 0.95
    end.

  Definition profile_H_min (p : SystemProfile) : R :=
    match p with
    | QUANTUM => 0.08
    | DETERMINISTIC => 0.05
    | BCI_OPEN => 0.03
    end.

  Parameter A2_quantum : Prop.
  Parameter A4_no_transfer : Prop.
  Axiom A2_holds : active_profile = QUANTUM -> A2_quantum.
  Axiom A4_holds : active_profile = BCI_OPEN -> (~ A4_no_transfer).

  (* Convenience getters *)
  Definition get_rho_max : R := profile_rho_max active_profile.
  Definition get_H_min : R := profile_H_min active_profile.
End SystemProfile.
