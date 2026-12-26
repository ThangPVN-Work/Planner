export interface UploadIntent {
  token: string;
  assetId: string;
  actorId: string;
  taskId: string;
  stagingKey: string;
  finalKey: string;
  fileName: string;
  mimeType: string;
  byteSize: number;
  expiresAt: string;
}

export interface AssetStorage {
  createUploadUrl(
    key: string,
    mimeType: string,
    ttlSeconds: number,
  ): Promise<string>;
  verifyAndFinalize(
    stagingKey: string,
    finalKey: string,
    mimeType: string,
    byteSize: number,
  ): Promise<void>;
  createDownloadUrl(key: string, ttlSeconds: number): Promise<string>;
  remove(key: string): Promise<void>;
}

export interface UploadIntentStore {
  put(intent: UploadIntent, ttlSeconds: number): Promise<void>;
  get(token: string): Promise<UploadIntent | null>;
  remove(token: string): Promise<void>;
}
