import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import type { Model } from 'mongoose';
import { UserRole, UserStatus } from '../../../common/domain/planner.enum.js';
import type { User } from '../../../common/domain/planner.types.js';
import {
  MODEL_NAMES,
  type UserDb,
} from '../../../infrastructure/database/planner.schemas.js';
import type { UsersRepository } from '../domain/users.repository.js';

@Injectable()
export class MongooseUsersRepository implements UsersRepository {
  constructor(
    @InjectModel(MODEL_NAMES.USER)
    private readonly users: Model<UserDb>,
  ) {}

  async findByFirebaseUid(firebaseUid: string): Promise<User | null> {
    const user = await this.users.findOne({ firebaseUid }).lean().exec();
    return user ? this.toDomain(user) : null;
  }

  async findById(id: string): Promise<User | null> {
    const user = await this.users.findById(id).lean().exec();
    return user ? this.toDomain(user) : null;
  }

  async createFromIdentity(input: {
    firebaseUid: string;
    email: string;
    displayName: string;
  }): Promise<User> {
    try {
      const created = await this.users.create({
        ...input,
        role: UserRole.USER,
        status: UserStatus.ACTIVE,
        workspace_owner: [],
        workspace_member: [],
      });
      return this.toDomain(created.toObject());
    } catch (error: unknown) {
      if (!this.isDuplicateKey(error)) throw error;
      const existing = await this.findByFirebaseUid(input.firebaseUid);
      if (!existing) throw error;
      return existing;
    }
  }

  async updateDisplayName(
    id: string,
    displayName: string,
  ): Promise<User | null> {
    const user = await this.users
      .findByIdAndUpdate(id, { $set: { displayName } }, { new: true })
      .lean()
      .exec();
    return user ? this.toDomain(user) : null;
  }

  async updateStatus(id: string, status: UserStatus): Promise<User | null> {
    const user = await this.users
      .findByIdAndUpdate(id, { $set: { status } }, { new: true })
      .lean()
      .exec();
    return user ? this.toDomain(user) : null;
  }

  private toDomain(user: UserDb): User {
    return {
      id: user._id.toHexString(),
      firebaseUid: user.firebaseUid,
      email: user.email,
      displayName: user.displayName,
      role: user.role,
      status: user.status,
      workspace_owner: user.workspace_owner.map((id) => id.toHexString()),
      workspace_member: user.workspace_member.map((id) => id.toHexString()),
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
    };
  }

  private isDuplicateKey(error: unknown): boolean {
    return (
      typeof error === 'object' &&
      error !== null &&
      'code' in error &&
      error.code === 11_000
    );
  }
}
