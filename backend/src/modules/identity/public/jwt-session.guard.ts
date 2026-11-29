import { ExecutionContext, ForbiddenException, Injectable } from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import type { AuthenticatedUser } from './identity-session.types';

/** Authenticates a structurally valid access JWT without selecting its realm. */
@Injectable()
export class JwtSessionGuard extends AuthGuard('jwt') {}

@Injectable()
export class AdminJwtGuard extends JwtSessionGuard {
  handleRequest<TUser = AuthenticatedUser>(
    error: unknown,
    user: AuthenticatedUser | false | null,
    info: unknown,
    context: ExecutionContext,
    status?: unknown,
  ): TUser {
    const authenticated = super.handleRequest<AuthenticatedUser>(error, user, info, context, status);
    if (authenticated.sessionScope !== 'admin' || authenticated.adminMfa !== true) {
      throw new ForbiddenException('Admin session is required');
    }
    return authenticated as TUser;
  }
}
