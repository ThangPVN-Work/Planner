export interface ApplicationCache {
  getOrLoad<T>(
    key: string,
    ttlSeconds: number,
    loader: () => Promise<T>,
  ): Promise<T>;
  invalidate(...keys: string[]): Promise<void>;
}
