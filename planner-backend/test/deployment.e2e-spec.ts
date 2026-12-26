import 'reflect-metadata';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import express from 'express';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose from 'mongoose';
import request from 'supertest';
import { ENV } from '../src/common/constants/environment.constants.js';
import { validateEnvironment } from '../src/config/environment.validation.js';

const execFileAsync = promisify(execFile);

describe('Deployment bootstrap', () => {
  it('preserves client IP behind the Coolify and Nginx proxy chain', async () => {
    const environment = validateEnvironment({
      CORS_ORIGINS: 'https://planner.example.com',
      TRUST_PROXY_HOPS: '2',
      MONGODB_URI: 'mongodb://localhost/planner',
      REDIS_URL: 'redis://localhost:6379',
      FIREBASE_PROJECT_ID: 'planner-test',
      GOOGLE_APPLICATION_CREDENTIALS: '/unused/firebase.json',
      R2_ACCOUNT_ID: 'test-account',
      R2_ACCESS_KEY_ID: 'test-access',
      R2_SECRET_ACCESS_KEY: 'test-secret',
      R2_BUCKET: 'test-bucket',
      GITHUB_APP_ID: '1',
      GITHUB_PRIVATE_KEY_PATH: '/unused/github.pem',
      GITHUB_WEBHOOK_SECRET: 'test-webhook-secret-at-least-32-characters',
    });
    const app = express();
    app.set('trust proxy', environment.TRUST_PROXY_HOPS);
    app.get('/', (req, res) => res.json({ ip: req.ip }));

    // The local socket represents Nginx, the nearest forwarded address Coolify.
    await request(app)
      .get('/')
      .set('X-Forwarded-For', '198.51.100.23, 172.18.0.2')
      .expect(200, { ip: '198.51.100.23' });
  });

  it('prepares standalone MongoDB and preserves existing indexes on restart', async () => {
    const server = await MongoMemoryServer.create();
    const uri = server.getUri('planner_deployment_test');
    const connection = await mongoose.createConnection(uri).asPromise();
    try {
      const runBootstrap = () =>
        execFileAsync(process.execPath, ['scripts/prepare-database.mjs'], {
          cwd: process.cwd(),
          env: { ...process.env, [ENV.MONGODB_URI]: uri },
        });

      await runBootstrap();
      const db = connection.db;
      if (!db) throw new Error('Test database connection is not ready');
      const collections = await db.listCollections().toArray();
      expect(collections).toHaveLength(9);

      const users = collections.find((collection) =>
        /user/i.test(collection.name),
      );
      if (!users) throw new Error('User collection was not created');
      const collection = db.collection(users.name);
      const indexes = await collection.indexes();
      expect(indexes).toEqual(
        expect.arrayContaining([
          expect.objectContaining({ key: { firebaseUid: 1 }, unique: true }),
        ]),
      );
      await collection.createIndex({ deploymentMarker: 1 });

      await runBootstrap();
      expect(await collection.indexes()).toEqual(
        expect.arrayContaining([
          expect.objectContaining({ key: { deploymentMarker: 1 } }),
        ]),
      );

      expect((await db.admin().command({ hello: 1 })).setName).toBeUndefined();
      await collection.insertOne({ firebaseUid: 'deployment-test-user' });
      expect(await collection.countDocuments()).toBe(1);
    } finally {
      await connection.close();
      await server.stop();
    }
  }, 120_000);
});
