import {
  BadRequestException,
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  HttpStatus,
  Post,
  Req,
  Res,
  UnauthorizedException,
  UseGuards,
} from "@nestjs/common";
import { Throttle } from "@nestjs/throttler";
import { routeLimit } from "../../../platform/http/route-throttle";
import type { Request, Response } from "express";
import { isProductionEnvironment } from "../../../platform/config/runtime-environment";
import { clientRateContext } from "../../../platform/http/client-device";
import { AuthService } from "../internal/auth/auth.service";
import {
  AccountEmailCodeDto,
  AccountEmailDto,
  AccountEmailLinkDto,
  AccountMethodConfirmDto,
  AccountMethodRemovalDto,
  AccountProviderDto,
  AccountProviderLinkDto,
  AdminEmailLinkDto,
  AdminMethodRemovalDto,
  AdminProviderLinkDto,
} from "./auth-dto/account-methods.dto";
import { AdminJwtGuard } from "../public/jwt-session.guard";
import { RegisterDto } from "./auth-dto/register.dto";
import { CompleteRegistrationDto } from "./auth-dto/complete-registration.dto";
import { LoginDto } from "./auth-dto/login.dto";
import { RequestOtpDto } from "./auth-dto/request-otp.dto";
import { VerifyOtpDto } from "./auth-dto/verify-otp.dto";
import { ConfirmPhoneChangeDto, RequestPhoneChangeDto } from "./auth-dto/change-phone.dto";
import { AllowedWhileDeletionPending, JwtAuthGuard } from "../public/jwt-auth.guard";
import { CurrentUser } from "../public/current-user.decorator";
import { AuthenticatedUser } from "../public/identity-session.types";
import { toSafeUser } from "../internal/safe-user.presenter";
import { LogoutDto } from "./auth-dto/logout.dto";
import { RefreshDto } from "./auth-dto/refresh.dto";
import { SetPasswordDto } from "./auth-dto/set-password.dto";
import { PasswordResetRequestDto } from "./auth-dto/password-reset-request.dto";
import { PasswordResetConfirmDto } from "./auth-dto/password-reset-confirm.dto";
import { CompleteAdminLoginDto } from "./auth-dto/complete-admin-login.dto";
import { AdminPasswordResetRequestDto } from "./auth-dto/admin-password-reset-request.dto";
import { AdminPasswordResetConfirmDto } from "./auth-dto/admin-password-reset-confirm.dto";
import { AdminPasswordResetVerifyDto } from "./auth-dto/admin-password-reset-verify.dto";
import { ADMIN_TRUSTED_DEVICE_COOKIE } from "../internal/auth/admin-trusted-device";

const ADMIN_REFRESH_COOKIE = "aarast_admin_refresh";

@Controller("api/v1/auth")
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Get("methods")
  accountSignInOptions() {
    return this.authService.accountSignInOptions();
  }

  @Post("provider")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(20))
  signInWithProvider(@Body() dto: AccountProviderDto) {
    return this.authService.signInWithAccountProvider(dto);
  }

  @Post("email/code")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(8))
  requestEmailCode(@Body() dto: AccountEmailDto, @Req() request: Request) {
    return this.authService.requestAccountEmailCode(dto.email, "login", clientRateContext(request));
  }

  @Post("email/verify")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(15))
  verifyEmailCode(@Body() dto: AccountEmailCodeDto) {
    return this.authService.signInWithEmail(dto.email, dto.code);
  }

  // D139: the signed-in account's own methods.
  @Get("methods/linked")
  @UseGuards(JwtAuthGuard)
  linkedAccountMethods(@CurrentUser() user: AuthenticatedUser) {
    return this.authService.linkedAccountMethods(user);
  }

  @Post("methods/proof/code")
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(8))
  requestAccountMethodProofCode(@CurrentUser() user: AuthenticatedUser, @Req() request: Request) {
    return this.authService.requestAccountMethodProofCode(user, clientRateContext(request));
  }

  @Post("methods/provider")
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  linkAccountProvider(@CurrentUser() user: AuthenticatedUser, @Body() dto: AccountProviderLinkDto) {
    const { phoneCode, ...provider } = dto;
    return this.authService.linkAccountProvider(user, provider, phoneCode);
  }

  @Post("methods/confirm")
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  confirmAccountSignIn(@CurrentUser() user: AuthenticatedUser, @Body() dto: AccountMethodConfirmDto) {
    const byProvider = dto.provider !== undefined;
    if (byProvider === (dto.email !== undefined)) {
      throw new BadRequestException("Provide exactly one sign-in method");
    }
    return this.authService.confirmAccountSignIn(
      user,
      byProvider
        ? { provider: dto.provider!, credential: dto.credential!, name: dto.name }
        : { email: dto.email!, code: dto.code! },
    );
  }

  @Post("methods/remove")
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  removeAccountMethod(@CurrentUser() user: AuthenticatedUser, @Body() dto: AccountMethodRemovalDto) {
    return this.authService.removeAccountMethod(user, dto.method, dto.phoneCode);
  }

  @Post("methods/email/code")
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(8))
  requestLinkEmailCode(@CurrentUser() user: AuthenticatedUser, @Body() dto: AccountEmailDto, @Req() request: Request) {
    return this.authService.requestAccountEmailCode(dto.email, user, clientRateContext(request));
  }

  @Post("methods/email/verify")
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(15))
  linkAccountEmail(@CurrentUser() user: AuthenticatedUser, @Body() dto: AccountEmailLinkDto) {
    return this.authService.linkAccountEmail(user, dto.email, dto.code, dto.phoneCode);
  }

  @Post("methods/phone/code")
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(8))
  requestFirstPhoneCode(@CurrentUser() user: AuthenticatedUser, @Body() dto: RequestPhoneChangeDto, @Req() request: Request) {
    return this.authService.requestFirstPhoneCode(user, dto.phone, clientRateContext(request));
  }

  @Post("methods/phone/verify")
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(15))
  verifyFirstPhoneCode(@CurrentUser() user: AuthenticatedUser, @Body() dto: ConfirmPhoneChangeDto) {
    return this.authService.linkFirstPhone(user, dto.phone, dto.code);
  }

  @Post("register")
  @Throttle(routeLimit(10))
  register(@Body() dto: RegisterDto, @Req() request: Request) {
    return this.authService.startRegistration(dto, clientRateContext(request));
  }

  @Post("register/complete")
  @Throttle(routeLimit(20))
  completeRegistration(@Body() dto: CompleteRegistrationDto) {
    return this.authService.completeRegistration(dto);
  }

  @Post("login")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(20))
  login(@Body() dto: LoginDto, @Req() request: Request) {
    return this.authService.login(dto, clientRateContext(request));
  }

  @Get("admin/methods")
  adminSignInMethods() {
    return this.authService.adminSignInMethods();
  }

  @Post("admin/login/provider")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  startAdminProviderLogin(@Body() dto: AccountProviderDto, @Req() request: Request) {
    return this.authService.startAdminProviderLogin(dto, { ip: request.ip });
  }

  @Post("admin/login/email/code")
  @HttpCode(HttpStatus.ACCEPTED)
  @Throttle(routeLimit(8))
  requestAdminLoginEmailCode(@Body() dto: AccountEmailDto, @Req() request: Request) {
    return this.authService.requestAdminLoginEmailCode(dto.email, { ip: request.ip });
  }

  @Post("admin/login/email")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  startAdminEmailLogin(@Body() dto: AccountEmailCodeDto, @Req() request: Request) {
    return this.authService.startAdminEmailLogin(dto.email, dto.code, { ip: request.ip });
  }

  @Get("admin/methods/linked")
  @UseGuards(AdminJwtGuard)
  linkedAdminMethods(@CurrentUser() user: AuthenticatedUser) {
    return this.authService.linkedAdminMethods(user);
  }

  @Post("admin/methods/phone/code")
  @UseGuards(AdminJwtGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(8))
  requestAdminLinkPhoneCode(@CurrentUser() user: AuthenticatedUser, @Req() request: Request) {
    return this.authService.requestAdminLinkPhoneCode(user, { ip: request.ip });
  }

  @Post("admin/methods/email/code")
  @UseGuards(AdminJwtGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(8))
  requestAdminLinkEmailCode(@CurrentUser() user: AuthenticatedUser, @Body() dto: AccountEmailDto, @Req() request: Request) {
    return this.authService.requestAdminLinkEmailCode(user, dto.email, { ip: request.ip });
  }

  @Post("admin/methods/email")
  @UseGuards(AdminJwtGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  linkAdminEmail(@CurrentUser() user: AuthenticatedUser, @Body() dto: AdminEmailLinkDto) {
    return this.authService.linkAdminEmail(user, dto.email, dto.code, dto.phoneCode);
  }

  @Post("admin/methods/provider")
  @UseGuards(AdminJwtGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  linkAdminProvider(@CurrentUser() user: AuthenticatedUser, @Body() dto: AdminProviderLinkDto) {
    return this.authService.linkAdminProvider(user, dto, dto.phoneCode);
  }

  @Post("admin/methods/remove")
  @UseGuards(AdminJwtGuard)
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  removeAdminMethod(@CurrentUser() user: AuthenticatedUser, @Body() dto: AdminMethodRemovalDto) {
    return this.authService.removeAdminMethod(user, dto.provider, dto.phoneCode);
  }

  @Post("admin/login")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  async startAdminLogin(
    @Body() dto: LoginDto,
    @Req() request: Request,
    @Headers("cookie") cookieHeader: string | undefined,
    @Res({ passthrough: true }) response: Response,
  ) {
    const result = await this.authService.startAdminLogin(
      dto,
      { ip: request.ip },
      this.readCookie(cookieHeader, ADMIN_TRUSTED_DEVICE_COOKIE),
    );
    if (result.mfaRequired) return result;
    // A remembered device: the session starts now, no code needed.
    this.setAdminRefreshCookie(
      response,
      result.auth.refreshToken,
      result.auth.refreshTokenExpiresAt,
    );
    return {
      mfaRequired: false,
      user: result.auth.user,
      accessToken: result.auth.accessToken,
      accessTokenExpiresIn: process.env.JWT_ACCESS_EXPIRES_IN || "15m",
    };
  }

  @Post("admin/login/complete")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  async completeAdminLogin(
    @Body() dto: CompleteAdminLoginDto,
    @Res({ passthrough: true }) response: Response,
  ) {
    const auth = await this.authService.completeAdminLogin(
      dto.challengeToken,
      dto.code,
      dto.rememberDevice === true,
    );
    this.setAdminRefreshCookie(
      response,
      auth.refreshToken,
      auth.refreshTokenExpiresAt,
    );
    if (auth.adminTrustedDevice) {
      response.cookie(ADMIN_TRUSTED_DEVICE_COOKIE, auth.adminTrustedDevice.token, {
        httpOnly: true,
        secure: isProductionEnvironment(),
        sameSite: "strict",
        path: "/api/v1/auth/admin",
        expires: auth.adminTrustedDevice.expiresAt,
      });
    }
    return {
      user: auth.user,
      accessToken: auth.accessToken,
      accessTokenExpiresIn: process.env.JWT_ACCESS_EXPIRES_IN || "15m",
    };
  }

  @Post("admin/password-reset/request")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  requestAdminPasswordReset(
    @Body() dto: AdminPasswordResetRequestDto,
    @Req() request: Request,
  ) {
    return this.authService.requestAdminPasswordReset(
      dto,
      clientRateContext(request),
    );
  }

  @Post("admin/password-reset/verify")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  verifyAdminPasswordReset(@Body() dto: AdminPasswordResetVerifyDto) {
    return this.authService.verifyAdminPasswordReset(dto);
  }

  @Post("admin/password-reset/confirm")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  confirmAdminPasswordReset(@Body() dto: AdminPasswordResetConfirmDto) {
    return this.authService.confirmAdminPasswordReset(dto);
  }

  @Post("admin/refresh")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(30))
  async refreshAdmin(
    @Headers("cookie") cookieHeader: string | undefined,
    @Res({ passthrough: true }) response: Response,
  ) {
    const refreshToken = this.readCookie(cookieHeader, ADMIN_REFRESH_COOKIE);
    if (!refreshToken) {
      throw new UnauthorizedException("Admin session is invalid or expired");
    }
    const auth = await this.authService.refreshAdmin(refreshToken);
    this.setAdminRefreshCookie(
      response,
      auth.refreshToken,
      auth.refreshTokenExpiresAt,
    );
    return {
      user: auth.user,
      accessToken: auth.accessToken,
      accessTokenExpiresIn: process.env.JWT_ACCESS_EXPIRES_IN || "15m",
    };
  }

  @Post("admin/logout")
  @HttpCode(HttpStatus.OK)
  async logoutAdmin(
    @Headers("cookie") cookieHeader: string | undefined,
    @Res({ passthrough: true }) response: Response,
  ) {
    const refreshToken = this.readCookie(cookieHeader, ADMIN_REFRESH_COOKIE);
    const result = refreshToken
      ? await this.authService.logoutAdminRefreshToken(refreshToken)
      : { revoked: 0 };
    response.clearCookie(ADMIN_REFRESH_COOKIE, {
      httpOnly: true,
      secure: isProductionEnvironment(),
      sameSite: "strict",
      path: "/api/v1/auth/admin",
    });
    return result;
  }

  @Post("refresh")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(30))
  refresh(@Body() dto: RefreshDto) {
    return this.authService.refresh(dto);
  }

  @Post("logout")
  @HttpCode(HttpStatus.OK)
  @UseGuards(JwtAuthGuard)
  @AllowedWhileDeletionPending()
  logout(@CurrentUser() user: AuthenticatedUser, @Body() dto: LogoutDto) {
    return this.authService.logout(user.id, dto);
  }

  @Post("logout-all")
  @HttpCode(HttpStatus.OK)
  @UseGuards(JwtAuthGuard)
  // RA-BE-56: signing out everywhere is open while an account waits out its
  // deletion, as signing out is.
  @AllowedWhileDeletionPending()
  logoutAll(@CurrentUser() user: AuthenticatedUser) {
    return this.authService.logoutAll(user.id);
  }

  // RA-BE-141: a code to the account's current number, the proof a phone
  // change (or the password instead) and the first password need.
  @Post("current-phone-code")
  @HttpCode(HttpStatus.OK)
  @UseGuards(JwtAuthGuard)
  @Throttle(routeLimit(5))
  requestCurrentPhoneCode(
    @CurrentUser() user: AuthenticatedUser,
    @Req() request: Request,
  ) {
    return this.authService.requestCurrentPhoneCode(
      user,
      clientRateContext(request),
    );
  }

  // D75: add the app password, or change it with the current one.
  @Post("password")
  @HttpCode(HttpStatus.OK)
  @UseGuards(JwtAuthGuard)
  @Throttle(routeLimit(10))
  setPassword(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: SetPasswordDto,
  ) {
    return this.authService.setApplicationPassword(user, dto);
  }

  // V1 checklist 4.14: move the account to a new phone it proves by OTP.
  @Post("phone-change/request")
  @HttpCode(HttpStatus.OK)
  @UseGuards(JwtAuthGuard)
  @Throttle(routeLimit(5))
  requestPhoneChange(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: RequestPhoneChangeDto,
    @Req() request: Request,
  ) {
    return this.authService.requestPhoneChange(
      user,
      dto.phone,
      clientRateContext(request),
    );
  }

  @Post("phone-change/confirm")
  @HttpCode(HttpStatus.OK)
  @UseGuards(JwtAuthGuard)
  @Throttle(routeLimit(10))
  confirmPhoneChange(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: ConfirmPhoneChangeDto,
    @Req() request: Request,
  ) {
    return this.authService.confirmPhoneChange(
      user,
      dto.phone,
      dto.code,
      { currentCode: dto.currentCode, currentPassword: dto.currentPassword },
      clientRateContext(request),
    );
  }

  @Post("otp/request")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(20))
  requestOtp(@Body() dto: RequestOtpDto, @Req() request: Request) {
    return this.authService.requestOtp(dto, clientRateContext(request));
  }

  @Post("otp/verify")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(30))
  verifyOtp(@Body() dto: VerifyOtpDto) {
    return this.authService.verifyOtp(dto);
  }

  @Post("password-reset/request")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  requestPasswordReset(
    @Body() dto: PasswordResetRequestDto,
    @Req() request: Request,
  ) {
    return this.authService.requestPasswordReset(
      dto,
      clientRateContext(request),
    );
  }

  @Post("password-reset/confirm")
  @HttpCode(HttpStatus.OK)
  @Throttle(routeLimit(10))
  confirmPasswordReset(
    @Body() dto: PasswordResetConfirmDto,
    @Req() request: Request,
  ) {
    return this.authService.confirmPasswordReset(
      dto,
      clientRateContext(request),
    );
  }

  @Get("me")
  @UseGuards(JwtAuthGuard)
  @AllowedWhileDeletionPending()
  me(@CurrentUser() user: AuthenticatedUser) {
    return toSafeUser(user);
  }

  private setAdminRefreshCookie(
    response: Response,
    token: string,
    expiresAt: Date,
  ): void {
    response.cookie(ADMIN_REFRESH_COOKIE, token, {
      httpOnly: true,
      secure: isProductionEnvironment(),
      sameSite: "strict",
      path: "/api/v1/auth/admin",
      expires: expiresAt,
    });
  }

  private readCookie(header: string | undefined, name: string): string | null {
    if (!header) return null;
    for (const part of header.split(";")) {
      const separator = part.indexOf("=");
      if (separator < 0 || part.slice(0, separator).trim() !== name) continue;
      const value = part.slice(separator + 1).trim();
      try {
        return decodeURIComponent(value);
      } catch {
        return null;
      }
    }
    return null;
  }
}
