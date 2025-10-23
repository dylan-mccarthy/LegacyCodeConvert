import { describe, it, expect } from 'vitest';
import { computeScenarioTotals } from '../../src/services/pricingService.js';
import { TradeRec, ScenarioVector } from '../../src/domain/types.js';

const trades: TradeRec[] = [
    { tradeId: 'T001', ttype: 'EQ_CALL', ccy: 'USD', notional: 1_000_000, spot: 100, strike: 100, rate: 0.02, vol: 0.20, tenor: 0.5, basePv: 0 },
    { tradeId: 'T002', ttype: 'ZCB', ccy: 'USD', notional: 500_000, spot: 0, strike: 0, rate: 0.03, vol: 0, tenor: 2.0, basePv: 0 }
];

const scenarios: ScenarioVector[] = [
    { id: 'S000', dS: 0, dr: 0 },
    { id: 'S001', dS: -0.02, dr: 0.001 }
];

describe('pricingService (streaming)', () => {
    it('computes base PVs and scenario PnL vector with correct lengths', () => {
        const totals = computeScenarioTotals(trades, scenarios);
        expect(totals.baseTradePvs.length).toBe(trades.length);
        expect(totals.scenarioPortfolioPnL.length).toBe(scenarios.length);
    });
});
