import type { Request } from 'express';

export type AuthenticatedUserType = {
  firebaseUid: string;
  email: string | null;
  emailVerified: boolean;
  name: string | null;
  picture: string | null;
  signInProvider: string | null;
  authTime: number | null;
};

export type AuthenticatedUserRequest = Request & {
  user?: AuthenticatedUserType;
};
