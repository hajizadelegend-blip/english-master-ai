export const MAX_HEARTS = 5;
export const HEART_GEM_COST = 20;

export type WalletBalance = { hearts: number; gems: number };

export function normalizeWallet(value: unknown): WalletBalance {
  const data = value && typeof value === "object" && !Array.isArray(value)
    ? value as Record<string, unknown> : {};
  const hearts = typeof data.hearts === "number" && Number.isInteger(data.hearts)
    ? Math.max(0, Math.min(MAX_HEARTS, data.hearts)) : MAX_HEARTS;
  const gems = typeof data.gems === "number" && Number.isInteger(data.gems)
    ? Math.max(0, Math.min(Number.MAX_SAFE_INTEGER, data.gems)) : 0;
  return { hearts, gems };
}

export function canSpendHeart(wallet: WalletBalance): boolean {
  return wallet.hearts > 0;
}

export function buyHeart(wallet: WalletBalance): WalletBalance | null {
  if (wallet.hearts >= MAX_HEARTS || wallet.gems < HEART_GEM_COST) return null;
  return { hearts: wallet.hearts + 1, gems: wallet.gems - HEART_GEM_COST };
}
