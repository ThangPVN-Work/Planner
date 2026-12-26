import { Type } from 'class-transformer';
import { IsInt, IsNotEmpty, IsString, Min } from 'class-validator';

export class GithubSetupQueryDto {
  @IsString()
  @IsNotEmpty()
  state!: string;

  @IsString()
  @IsNotEmpty()
  installationId!: string;
}

export class GithubInstallationQueryDto {
  @IsString()
  @IsNotEmpty()
  installationId!: string;
}

export class ConnectRepositoryDto {
  @IsString()
  @IsNotEmpty()
  githubId!: string;

  @IsString()
  @IsNotEmpty()
  installationId!: string;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  expectedVersion!: number;
}

export class UnlinkRepositoryQueryDto {
  @Type(() => Number)
  @IsInt()
  @Min(1)
  expectedVersion!: number;
}
