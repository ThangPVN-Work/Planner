import {
  CopyObjectCommand,
  DeleteObjectCommand,
  GetObjectCommand,
  HeadObjectCommand,
  PutObjectCommand,
  type S3Client,
} from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { Inject, Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ENV } from '../../../common/constants/environment.constants.js';
import { INJECTION_TOKENS } from '../../../common/constants/injection-tokens.constants.js';
import { ApiErrorCode } from '../../../common/domain/planner.enum.js';
import { ensure } from '../../../common/domain/planner-error.js';
import type { AssetStorage } from '../domain/assets.port.js';

@Injectable()
export class R2AssetStorageAdapter implements AssetStorage {
  private readonly bucket: string;

  constructor(
    @Inject(INJECTION_TOKENS.R2_CLIENT) private readonly client: S3Client,
    config: ConfigService,
  ) {
    this.bucket = config.getOrThrow<string>(ENV.R2_BUCKET);
  }

  createUploadUrl(
    key: string,
    mimeType: string,
    ttlSeconds: number,
  ): Promise<string> {
    return getSignedUrl(
      this.client,
      new PutObjectCommand({
        Bucket: this.bucket,
        Key: key,
        ContentType: mimeType,
      }),
      { expiresIn: ttlSeconds },
    );
  }

  async verifyAndFinalize(
    stagingKey: string,
    finalKey: string,
    mimeType: string,
    byteSize: number,
  ): Promise<void> {
    const head = await this.client.send(
      new HeadObjectCommand({ Bucket: this.bucket, Key: stagingKey }),
    );
    ensure(head.ContentLength === byteSize, ApiErrorCode.EVIDENCE, 422);
    ensure(head.ContentType === mimeType, ApiErrorCode.EVIDENCE, 422);
    const prefix = await this.client.send(
      new GetObjectCommand({
        Bucket: this.bucket,
        Key: stagingKey,
        Range: 'bytes=0-15',
      }),
    );
    const bytes = await prefix.Body?.transformToByteArray();
    ensure(
      bytes && this.matchesImageSignature(bytes, mimeType),
      ApiErrorCode.EVIDENCE,
      422,
    );
    await this.client.send(
      new CopyObjectCommand({
        Bucket: this.bucket,
        Key: finalKey,
        CopySource: `${this.bucket}/${encodeURIComponent(stagingKey)}`,
        ContentType: mimeType,
        MetadataDirective: 'REPLACE',
      }),
    );
    await this.client.send(
      new DeleteObjectCommand({ Bucket: this.bucket, Key: stagingKey }),
    );
  }

  createDownloadUrl(key: string, ttlSeconds: number): Promise<string> {
    return getSignedUrl(
      this.client,
      new GetObjectCommand({ Bucket: this.bucket, Key: key }),
      { expiresIn: ttlSeconds },
    );
  }

  async remove(key: string): Promise<void> {
    await this.client.send(
      new DeleteObjectCommand({ Bucket: this.bucket, Key: key }),
    );
  }

  private matchesImageSignature(bytes: Uint8Array, mimeType: string): boolean {
    if (mimeType === 'image/jpeg') {
      return bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;
    }
    if (mimeType === 'image/png') {
      const signature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
      return signature.every((value, index) => bytes[index] === value);
    }
    if (mimeType === 'image/webp') {
      return (
        String.fromCharCode(...bytes.slice(0, 4)) === 'RIFF' &&
        String.fromCharCode(...bytes.slice(8, 12)) === 'WEBP'
      );
    }
    return false;
  }
}
