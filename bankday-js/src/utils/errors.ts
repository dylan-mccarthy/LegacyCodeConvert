export class DataLoadError extends Error {
    constructor(message: string) {
        super(message);
        this.name = 'DataLoadError';
    }
}

export class CalculationError extends Error {
    constructor(message: string) {
        super(message);
        this.name = 'CalculationError';
    }
}

export class InvariantError extends Error {
    constructor(message: string) {
        super(message);
        this.name = 'InvariantError';
    }
}
