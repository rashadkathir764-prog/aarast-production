import type { NextFunction, Request, Response } from 'express';

/**
 * RA-BE-01: the app sends the number of the API contract it was built for.
 * After the store, old versions stay on people's phones, and their offline
 * queue drops a write the server refuses with a 4xx: a change that broke an
 * old version would lose its writes in silence. So every deploy adds and
 * never breaks a contract, and when a break cannot be avoided, the app's
 * contract number goes up and MIN_CLIENT_CONTRACT tells older versions to
 * update (426, APP_UPDATE_REQUIRED) instead of answering them.
 */
export const CLIENT_CONTRACT_HEADER = 'x-aarast-contract';
export const APP_UPDATE_REQUIRED = 'APP_UPDATE_REQUIRED';
export const UPGRADE_REQUIRED_STATUS = 426;

/**
 * D174-3 (docs/project/money/MODEL.md R3): the first app contract that reads
 * the money with two horizons. The money summary's `funding.shortfall` is
 * what the money in hand lacks by the wedding (it was the deepest point with
 * the promised money counted), its verdict may be NOTHING_DUE_BY_WEDDING,
 * and `coverage.withoutPledges` / `withPledges` stop at the wedding day. An
 * app below it would say the old meanings with the new numbers. The server's
 * default floor stays 0: once the app built for this contract is in the
 * store, the owner raises MIN_CLIENT_CONTRACT to it on the live server (a
 * deploy step, docs/backend/API_CONTRACT.md «Money Summary»).
 */
export const MONEY_HORIZONS_CLIENT_CONTRACT = 2;

/** The oldest app contract this server serves; 0 (the default) serves all. */
export function minClientContract(
  environment: NodeJS.ProcessEnv = process.env,
): number {
  const raw = environment.MIN_CLIENT_CONTRACT?.trim();
  const minimum = raw ? Number(raw) : 0;
  if (!Number.isInteger(minimum) || minimum < 0 || minimum > 1_000_000) {
    throw new Error('MIN_CLIENT_CONTRACT must be an integer from 0 to 1000000');
  }
  return minimum;
}

/**
 * Answers an app older than [minimum] with 426 before any route runs. A
 * request without the header passes: the admin panel, the web pages, the
 * health checks and the pilot builds made before the header existed.
 */
export function clientContractGate(minimum: number) {
  return (request: Request, response: Response, next: NextFunction): void => {
    if (minimum <= 0) return next();
    const raw = request.header(CLIENT_CONTRACT_HEADER);
    if (raw === undefined) return next();
    const contract = Number(raw.trim());
    if (Number.isInteger(contract) && contract >= minimum) return next();
    response.status(UPGRADE_REQUIRED_STATUS).json({
      statusCode: UPGRADE_REQUIRED_STATUS,
      code: APP_UPDATE_REQUIRED,
      message: 'نسخة التطبيق قديمة. تحديث التطبيق من المتجر يحلّ ذلك.',
    });
  };
}
