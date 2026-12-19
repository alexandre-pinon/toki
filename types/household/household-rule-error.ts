const frenchMessageByHouseholdFunctionSqlState = {
  TK001: "Ce code n'existe pas. Vérifiez-le ou demandez un nouveau code.",
  TK002: "Ce code a déjà été utilisé. Demandez un nouveau code.",
  TK003: "Ce code a expiré. Demandez un nouveau code.",
  TK004: "Vous faites déjà partie de ce foyer.",
  TK005: "Vous êtes le seul membre de ce foyer, vous ne pouvez pas le quitter.",
} as const;

type HouseholdFunctionSqlState = keyof typeof frenchMessageByHouseholdFunctionSqlState;

const isHouseholdFunctionSqlState = (code: string): code is HouseholdFunctionSqlState => code in frenchMessageByHouseholdFunctionSqlState;

export class HouseholdRuleError extends Error {
  readonly code: HouseholdFunctionSqlState;

  constructor(code: HouseholdFunctionSqlState) {
    super(frenchMessageByHouseholdFunctionSqlState[code]);
    this.name = "HouseholdRuleError";
    this.code = code;
  }

  static fromSqlState(code: string | undefined): HouseholdRuleError | null {
    return code && isHouseholdFunctionSqlState(code) ? new HouseholdRuleError(code) : null;
  }
}
