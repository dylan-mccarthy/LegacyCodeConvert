export interface VarResult { var95: number; var99: number }

export function computeVarFromArray(pnl: Float64Array, alpha95: number, alpha99: number): VarResult {
    const values = Array.from(pnl).sort((a, b) => a - b);
    const n = values.length;
    const k95 = Math.max(0, Math.floor((1 - alpha95) * n));
    const k99 = Math.max(0, Math.floor((1 - alpha99) * n));
    return { var95: -values[k95], var99: -values[k99] };
}
