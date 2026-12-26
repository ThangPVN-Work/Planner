// Production disables Mongoose autoIndex. Create collections before the first
// write and add declared indexes without dropping existing indexes.
import mongoose from 'mongoose';
import { ENV } from '../dist/common/constants/environment.constants.js';
import * as schemas from '../dist/infrastructure/database/planner.schemas.js';

const uri = process.env[ENV.MONGODB_URI];
if (!uri) throw new Error('MONGODB_URI is required');

const connection = await mongoose
  .createConnection(uri, {
    autoIndex: false,
    autoCreate: false,
    serverSelectionTimeoutMS: 30000,
  })
  .asPromise();

try {
  for (const [key, name] of Object.entries(schemas.MODEL_NAMES)) {
    const schemaName = `${key.split('_').map(part => part[0]+part.slice(1).toLowerCase()).join('')}Schema`;
    const schema = schemas[schemaName];
    if (!(schema instanceof mongoose.Schema)) {
      throw new Error(`Missing schema for ${name}`);
    }
    const model = connection.model(name, schema);
    await model.createCollection();
    await model.createIndexes();
  }
  console.log('Planner database collections and indexes are ready.');
} finally {
  await connection.close();
}
