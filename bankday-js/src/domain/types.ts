// Refined domain types based on Fortran structures in io_mod, pricing, risk modules.
// Fortran TradeRec fields mapped:
// trade_id,type,ccy,notional,spot,strike,rate,vol,tenor_years, base_pv (computed, not in CSV)

export type TradeType = 'EQ_CALL' | 'ZCB';

export interface TradeRec {
    tradeId: string;
    ttype: TradeType;
    ccy: string;
    notional: number; // Fortran real(real64)
    spot: number; // For EQ_CALL only (NA -> 0)
    strike: number; // For EQ_CALL only
    rate: number; // Interest rate / discount rate
    vol: number; // For EQ_CALL only
    tenor: number; // Years
    basePv: number; // Pre-computed base present value per Fortran logic
}

// Scenario arrays come as dS (spot shock in relative terms) and dr (rate additive shock)
export interface ScenarioVector {
    id: string; // scenario_id
    dS: number; // relative spot change (e.g., 0.01 = +1%)
    dr: number; // additive rate shift
}

export interface PricingResult {
    tradeId: string;
    scenarioId: string;
    pv: number; // present value under scenario
}

export interface PnLResult {
    scenarioId: string;
    pnl: number; // portfolio pnl vs base
}

export interface VarResult {
    var95: number;
    var99: number;
}

export interface BatchReport {
    portfolioPv: number;
    var95: number;
    var99: number;
    trades: number;
    scenarios: number;
}
