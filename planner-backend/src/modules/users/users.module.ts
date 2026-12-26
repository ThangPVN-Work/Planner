import { Module } from '@nestjs/common';
import { UsersService } from './application/users.service.js';
import { USERS_REPOSITORY } from './domain/users.repository.js';
import { MongooseUsersRepository } from './infrastructure/mongoose-users.repository.js';
import { UsersController } from './presentation/users.controller.js';

@Module({
  controllers: [UsersController],
  providers: [
    UsersService,
    MongooseUsersRepository,
    { provide: USERS_REPOSITORY, useExisting: MongooseUsersRepository },
  ],
  exports: [UsersService, USERS_REPOSITORY],
})
export class UsersModule {}
