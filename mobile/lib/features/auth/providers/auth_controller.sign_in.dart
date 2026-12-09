part of 'auth_controller.dart';

// Sign-in, registration, OTP and profile updates.
mixin _AuthSignIn on _AuthControllerCore {
  /// D139: the ways in this phone shows under the phone sign-in.
  Future<AccountOptions> accountSignInOptions() =>
      _authRepository.accountSignInOptions();

  /// The ways in the server last said, shown before its fresh answer.
  AccountOptions? get knownAccountSignInOptions =>
      _authRepository.knownAccountSignInOptions();

  /// A code to [email] (to sign in, or with [link] to add it to this
  /// account): true when the mail server took it, false when it could not
  /// say, null when it was not sent ([errorMessage] says why).
  Future<bool?> requestAccountEmailCode(
    String email, {
    bool link = false,
  }) async {
    bool? accepted;
    await _submit(() async {
      accepted = await _authRepository.requestAccountEmailCode(
        email,
        link: link,
      );
    }, measuredCause: true);
    return accepted;
  }

  Future<bool> signInWithAccountEmail(
    String email,
    String code, {
    String? successLocation,
    bool savesKeptPlan = false,
  }) => _enterWithAccountMethod(
    () => _authRepository.signInWithAccountEmail(
      email,
      code,
      admit: _admitSession,
    ),
    successLocation: successLocation,
    savesKeptPlan: savesKeptPlan,
  );

  /// Google's or Apple's own window, then the sign-in (one button both
  /// signs in and makes the account, D139). Closing the window says nothing.
  Future<bool> signInWithAccountProvider(
    String provider, {
    String? successLocation,
    bool savesKeptPlan = false,
  }) {
    String? shownEmail;
    return _enterWithAccountMethod(
      () async {
        try {
          return await _authRepository.signInWithAccountProvider(
            provider,
            admit: _admitSession,
            chosen: (proof) => shownEmail = proof.email,
          );
        } on ApiException catch (error) {
          if (error.serverCode == 'AUTH_LINK_FROM_EMAIL') {
            _linkFromEmail = shownEmail;
          }
          rethrow;
        }
      },
      successLocation: successLocation,
      savesKeptPlan: savesKeptPlan,
    );
  }

  /// D139, Google's recommendation on Android: when the sign-in opens, a
  /// Google account this phone already gave this app signs in without a
  /// chooser, by the Google button's own path (the unsent-changes question
  /// included). Nothing comes back: nothing happens, nothing is said.
  Future<bool> signInWithReturningGoogle({String? successLocation}) async {
    if (_status != AuthStatus.unauthenticated || _isSubmitting) return false;
    final proof = await _authRepository.returningGoogle();
    if (proof == null || _status != AuthStatus.unauthenticated) return false;
    return _enterWithAccountMethod(
      () async {
        try {
          return await _authRepository.signInWithAccountCredential(
            proof,
            admit: _admitSession,
          );
        } on ApiException catch (error) {
          if (error.serverCode == 'AUTH_LINK_FROM_EMAIL') {
            _linkFromEmail = proof.email;
          }
          rethrow;
        }
      },
      successLocation: successLocation,
      savesKeptPlan: false,
    );
  }

  /// D139 (5): the ways in tied to this account. A read, not a change: it
  /// takes no part in [isSubmitting], and a failure is the caller's to say
  /// (an [ApiException] carries the measured cause, D84).
  Future<LinkedAccountMethods> loadLinkedMethods() =>
      _authRepository.linkedAccountMethods();

  /// D139 (5): a WhatsApp code to this account's number, the proof a change
  /// to its ways in needs. Null when it was not sent.
  Future<OtpRequestResult?> requestAccountMethodProof() async {
    OtpRequestResult? result;
    await _submit(() async {
      result = await _authRepository.requestAccountMethodProof();
    }, measuredCause: true);
    return result;
  }

  /// Ties Google or Apple to this account; false when it was not tied
  /// (the window closed, or [errorMessage] says why).
  Future<bool> linkAccountProvider(String provider, {String? phoneCode}) async {
    var linked = false;
    await _submit(() async {
      linked = await _authRepository.linkAccountProvider(
        provider,
        phoneCode: phoneCode,
      );
      if (linked) await _refreshAccount();
    }, measuredCause: true);
    return linked;
  }

  Future<bool> linkAccountEmail(
    String email,
    String code, {
    String? phoneCode,
  }) => _submit(() async {
    await _authRepository.linkAccountEmail(email, code, phoneCode: phoneCode);
    await _refreshAccount();
  }, measuredCause: true);

  /// D139 (5): «تأكيد الحساب» with Google or Apple; true once the server
  /// took it. Nothing is saved on the phone: the session stays as it is.
  Future<bool> confirmAccountWithProvider(String provider) async {
    var confirmed = false;
    await _submit(() async {
      confirmed = await _authRepository.confirmAccountWithProvider(provider);
    }, measuredCause: true);
    return confirmed;
  }

  /// «تأكيد الحساب» with the code sent to the account's own email.
  Future<bool> confirmAccountByEmail(String email, String code) => _submit(
    () => _authRepository.confirmAccountByEmail(email, code),
    measuredCause: true,
  );

  /// Unties [method]; the server ends this account's other sessions.
  Future<bool> removeAccountMethod(String method, {String? phoneCode}) =>
      _submit(() async {
        await _authRepository.removeAccountMethod(method, phoneCode: phoneCode);
        await _refreshAccount();
      }, measuredCause: true);

  /// A code to the first number of an account that has none: true when
  /// WhatsApp took it, false when it could not say, null when not sent.
  Future<bool?> requestFirstPhoneCode(String phone) async {
    bool? confirmed;
    await _submit(() async {
      final result = await _authRepository.requestFirstPhoneCode(phone);
      confirmed = result.isDeliveryConfirmed || result.isLocalDev;
    }, measuredCause: true);
    return confirmed;
  }

  Future<bool> linkFirstPhone(String phone, String code) => _submit(() async {
    final operation = _sessionOperationGeneration;
    final account = await _authRepository.linkFirstPhone(phone, code);
    if (!_isCurrentSessionOperation(operation)) return;
    _user = account;
    await _offlineSyncService?.cacheCurrentUser(account);
  }, measuredCause: true);

  /// The account as the server has it after a change to its ways in.
  Future<void> _refreshAccount() async {
    final operation = _sessionOperationGeneration;
    final account = await _authRepository.me();
    if (!_isCurrentSessionOperation(operation)) return;
    _user = account;
    await _offlineSyncService?.cacheCurrentUser(account);
  }

  /// D139 (6): the account a sign-in reached, before its session is saved.
  /// The changes this phone holds for another account are wiped by the
  /// sign-in ([OfflineSyncService.ensureCacheOwner], which keeps one
  /// account's data from the next): the person is asked first, with their
  /// number, and may go back. With no one to ask, nothing is wiped.
  Future<bool> _admitSession(SafeUser account) async {
    final sync = _offlineSyncService;
    if (sync == null) return true;
    final lost = await sync.unsentLostBySigningInAs(account.id);
    if (lost == 0) return true;
    final ask = unsentChangesPrompt;
    final admitted = ask != null && await ask(lost);
    appLogEvent(
      admitted ? 'SIGN_IN_DROPS_UNSENT' : 'SIGN_IN_KEPT_UNSENT',
      category: AppLogCategory.auth,
      level: AppLogLevel.warning,
      reason: ask == null ? 'no_prompt' : 'person_chose',
      source: 'AuthController.admitSession',
      attributes: {'unsent': lost},
    );
    return admitted;
  }

  /// The server signed [user] in and the phone keeps their tokens: the
  /// phone's own steps (the cache's owner, the kept profile) come before
  /// «داخل». False when a newer operation took over.
  ///
  /// NEW-954: a failed step left [user] in memory without its status, the
  /// page saying «الخلل من عندنا», and the kept tokens entering on the next
  /// start: a half sign-in. A failed step now undoes the sign-in on the
  /// phone and with the server (as a sign-out does), then the failure is
  /// said as before.
  Future<bool> _bindSignedInUser(
    SafeUser user,
    int operation, {
    bool sessionKept = true,
  }) async {
    _user = user;
    _authRepository.bindClientSession(user.id);
    try {
      await _offlineSyncService?.ensureCacheOwner(user.id);
      if (!_isCurrentSessionOperation(operation)) return false;
      await _offlineSyncService?.cacheCurrentUser(user);
    } catch (_) {
      if (_isCurrentSessionOperation(operation)) {
        _user = null;
        _authRepository.bindClientSession(null);
        if (sessionKept) {
          try {
            await _authRepository.logout();
          } on Object {
            // Local tokens are cleared before the server is told; the
            // failure the person reads is the step's, not this.
          }
        }
      }
      rethrow;
    }
    return _isCurrentSessionOperation(operation);
  }

  Future<bool> _enterWithAccountMethod(
    Future<AuthResponse?> Function() authenticate, {
    String? successLocation,
    required bool savesKeptPlan,
  }) async {
    if (_status != AuthStatus.unauthenticated || _isSubmitting) return false;
    AppLogger.global?.startSessionCorrelation();
    final operation = ++_sessionOperationGeneration;
    var entered = false;
    _accountMethodInFlight = true;
    final bool completed;
    try {
      completed = await _submit(() async {
        final response = await authenticate();
        if (response == null || !_isCurrentSessionOperation(operation)) return;
        if (!await _bindSignedInUser(response.user, operation)) return;
        _status = AuthStatus.authenticated;
        _accountJustCreated = savesKeptPlan && !response.existingAccount;
        _signUpFoundAccount = false;
        _signUpFoundAccountNoticePending = false;
        _loginRequestedAfterLogout = false;
        _clearPendingInviteResume();
        _queueAuthenticatedEntry(successLocation);
        unawaited(_offlineSyncService?.syncPendingChanges());
        entered = true;
      }, measuredCause: true);
    } finally {
      _accountMethodInFlight = false;
    }
    return completed && entered && _isCurrentSessionOperation(operation);
  }

  Future<bool> login({
    required String phone,
    required String password,
    String? successLocation,
  }) async {
    if (_status != AuthStatus.unauthenticated) {
      appLogEvent(
        'LOGIN_FAILED',
        category: AppLogCategory.auth,
        level: AppLogLevel.warning,
        reason: 'session_not_unauthenticated',
        source: 'AuthController.login',
        attributes: {'authStatus': _status.name},
      );
      return false;
    }
    AppLogger.global?.startSessionCorrelation();
    final operation = ++_sessionOperationGeneration;
    appLogEvent(
      'LOGIN_STARTED',
      category: AppLogCategory.auth,
      reason: 'password_login_requested',
      source: 'AuthController.login',
    );
    final success = await _submit(() async {
      final response = await _authRepository.login(
        phone: phone.trim(),
        password: password,
        admit: _admitSession,
      );
      if (!_isCurrentSessionOperation(operation)) return;
      if (!await _bindSignedInUser(response.user, operation)) return;
      _status = AuthStatus.authenticated;
      _accountJustCreated = false;
      _signUpFoundAccount = false;
      _signUpFoundAccountNoticePending = false;
      _loginRequestedAfterLogout = false;
      _queueAuthenticatedEntry(successLocation);
      unawaited(_offlineSyncService?.syncPendingChanges());
    }, unauthorizedMessage: _safeLoginFailureMessage);
    final completed = success && _isCurrentSessionOperation(operation);
    appLogEvent(
      completed ? 'LOGIN_SUCCEEDED' : 'LOGIN_FAILED',
      category: AppLogCategory.auth,
      level: completed ? AppLogLevel.info : AppLogLevel.warning,
      userId: completed ? _user?.id : null,
      reason: completed
          ? 'authenticated_session_established'
          : success
          ? 'stale_session_operation'
          : 'authentication_rejected',
      source: 'AuthController.login',
      attributes: {'authStatus': _status.name, 'errorCode': ?_errorCode},
    );
    return completed;
  }

  /// [otpCode] is the sign-up code; or [phoneProof], what a sign-in code
  /// for this number proved (D75), so no second code is sent. [password]
  /// is the one the account is signed in to with (D194).
  Future<bool> register({
    required String name,
    required String phone,
    required String password,
    String? otpCode,
    String? phoneProof,
    String? resumeInviteToken,
    String? successLocation,
    bool savesKeptPlan = false,
  }) async {
    if (_status != AuthStatus.unauthenticated) {
      return false;
    }
    AppLogger.global?.startSessionCorrelation();
    final cleanResumeToken = _validInviteToken(resumeInviteToken);
    final operation = ++_sessionOperationGeneration;
    final success = await _submit(() async {
      final response = await _authRepository.register(
        name: name.trim(),
        phone: phone.trim(),
        password: password,
        otpCode: otpCode,
        phoneProof: phoneProof,
        admit: _admitSession,
      );
      if (!_isCurrentSessionOperation(operation)) return;
      if (!await _bindSignedInUser(response.user, operation)) return;
      _status = AuthStatus.authenticated;
      // A number that already had an account signed in to it (D75).
      // Saved at once only when this new account was made to save the plan
      // on this phone; a provider's sign-up never takes it in (D75).
      _accountJustCreated = savesKeptPlan && !response.existingAccount;
      _signUpFoundAccount = response.existingAccount;
      // The server answers with the account it signed in to, so its name
      // is the one on that account, not the one typed here.
      final foundName = response.user.name.trim();
      _signUpFoundAccountName = response.existingAccount && foundName.isNotEmpty
          ? foundName
          : null;
      _signUpFoundAccountNoticePending = response.existingAccount;
      _loginRequestedAfterLogout = false;
      if (cleanResumeToken != null) {
        _pendingInviteResumeToken = cleanResumeToken;
        _pendingInviteRouteClaimed = false;
      } else {
        _clearPendingInviteResume();
        _queueAuthenticatedEntry(successLocation);
      }
      unawaited(_offlineSyncService?.syncPendingChanges());
    }, networkFailureMessage: _signUpOfflineMessage);
    // RA-MO-308: the sign-up code was taken; it opens nothing again.
    if (success && otpCode != null) _forgetCodeSent();
    return success && _isCurrentSessionOperation(operation);
  }

  /// A lost connection while the account is being made is not a failed
  /// sign-in. The screens say it in the reader's own words.
  static String get _signUpOfflineMessage => ReaderVoice.say(
    'لم نتمكن من إنشاء حسابك الآن. تحقّق من الاتصال ثم أعد المحاولة.',
    'لم نتمكن من إنشاء حسابك الآن. تحقّقي من الاتصال ثم أعيدي المحاولة.',
  );

  Future<OtpRequestResult?> startRegistration({
    required String name,
    required String phone,
  }) {
    return _requestCode(
      phone: phone,
      purpose: 'REGISTER',
      send: () => _authRepository.startRegistration(
        name: name.trim(),
        phone: phone.trim(),
      ),
      networkFailureMessage: ReaderVoice.say(
        'لم نتمكن من إرسال رمز الحساب الجديد. تحقّق من الاتصال ثم أعد المحاولة.',
        'لم نتمكن من إرسال رمز الحساب الجديد. تحقّقي من الاتصال ثم أعيدي المحاولة.',
      ),
    );
  }

  /// Every flow that asks for a code: the request is noted on this phone
  /// before it is sent ([AuthRepository.noteCodeRequest]), so a code that
  /// reached WhatsApp can still be typed when its answer did not reach the
  /// phone.
  ///
  /// RA-MO-109: the system closed the app while the person was in WhatsApp
  /// reading the code, and the server refused a second code within the
  /// minute (`OTP_LIMIT_COOLDOWN`), though the first was still good. That
  /// refusal opens the code screen for the code already sent; a new one can
  /// be asked there once the minute is over. RA-MO-308: only for a code this
  /// phone itself asked for, for the same number and purpose, within the
  /// minute ([CodeRequestNote.settle]); otherwise the server's refusal is
  /// shown as it is, as the screen would refuse the code in WhatsApp.
  ///
  /// A request that left without an answer opens the code screen with a
  /// notice that the code may have arrived; one that never left says so.
  Future<OtpRequestResult?> _requestCode({
    required String phone,
    required String purpose,
    required Future<OtpRequestResult> Function() send,
    required String networkFailureMessage,

    /// What the server ties the code to beyond number and purpose (an
    /// invite): the cooldown never reopens it for another one.
    String? boundTo,
  }) async {
    final typed = phone.trim();
    final earlierResult = _otpRequest;
    CodeRequestNote? note;
    Object? failure;
    OtpRequestResult? result;
    final success = await _submit(() async {
      note = _authRepository.noteCodeRequest(
        phone: typed,
        purpose: purpose,
        at: _now(),
        boundTo: boundTo,
      );
      try {
        result = await send();
      } on Object catch (error) {
        failure = error;
        rethrow;
      }
      _otpRequest = result;
    }, networkFailureMessage: networkFailureMessage);
    if (success) return result;
    final sent = note;
    final error = failure;
    // A second tap while the first waits: nothing was sent.
    if (sent == null || error == null) return null;
    final reopened = sent.settle(error, earlierResult: earlierResult);
    if (reopened == null) return null;
    _errorMessage = null;
    _errorCode = null;
    _failedOffline = false;
    _otpRequest = reopened;
    notifyListeners();
    return reopened;
  }

  /// The server took the code: nothing reopens it again (RA-MO-308).
  void _forgetCodeSent() {
    unawaited(_authRepository.forgetCodeRequest());
  }

  Future<OtpRequestResult?> requestOtp({
    required String phone,
    required String purpose,
  }) {
    return _requestCode(
      phone: phone,
      purpose: purpose,
      send: () =>
          _authRepository.requestOtp(phone: phone.trim(), purpose: purpose),
      networkFailureMessage: ReaderVoice.say(
        'لم نتمكن من إرسال الرمز. تحقّق من الاتصال ثم أعد المحاولة.',
        'لم نتمكن من إرسال الرمز. تحقّقي من الاتصال ثم أعيدي المحاولة.',
      ),
    );
  }

  /// RA-MO-98: an invite opened with another number, on a phone signed in to
  /// an account, signs the phone in as that other account, and the phone
  /// then drops everything of the first account, its unsent changes with it.
  /// While such changes wait, the switch is refused with its reason, before
  /// any code is sent; null when nothing would be lost.
  ///
  /// D112 (Q-9), the owner's word: the phone never changes its account
  /// under the person. An invite for another number always asks them to
  /// sign out first; with changes waiting, it says those would be lost.
  ({String message, String code})? _inviteSwitchRefusal(String phone) {
    if (_status != AuthStatus.authenticated) return null;
    String digits(String? value) =>
        (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    final current = digits(_user?.phone);
    final entered = digits(phone);
    // The same person, written with or without the country code.
    final same =
        current.isNotEmpty &&
        entered.isNotEmpty &&
        (current.endsWith(entered) || entered.endsWith(current));
    if (same) return null;
    if ((_offlineSyncService?.unsyncedCount ?? 0) > 0) {
      return (
        message: ReaderVoice.say(
          'على هذا الجوال تغييرات لحسابك لم تُرسل بعد، والدخول برقم آخر '
              'يمسحها. انتظر حتى تُرسل، ثم اخرج من حسابك من «حسابي» '
              'وافتح الدعوة.',
          'على هذا الجوال تغييرات لحسابك لم تُرسل بعد، والدخول برقم آخر '
              'يمسحها. انتظري حتى تُرسل، ثم اخرجي من حسابك من «حسابي» '
              'وافتحي الدعوة.',
        ),
        code: 'INVITE_SWITCH_WOULD_DROP_UNSENT',
      );
    }
    return (
      message: ReaderVoice.say(
        'هذه الدعوة لرقم غير رقم الحساب المفتوح على هذا الجوال. '
            'اخرج من الحساب من «حسابي» أولًا، ثم افتح الدعوة.',
        'هذه الدعوة لرقم غير رقم الحساب المفتوح على هذا الجوال. '
            'اخرجي من الحساب من «حسابي» أولًا، ثم افتحي الدعوة.',
      ),
      code: 'INVITE_NEEDS_SIGN_OUT',
    );
  }

  Future<OtpRequestResult?> requestInviteOtp({
    required String token,
    required String phone,
  }) async {
    final refusal = _inviteSwitchRefusal(phone);
    if (refusal != null) {
      _errorMessage = refusal.message;
      _errorCode = refusal.code;
      notifyListeners();
      return null;
    }
    return _requestCode(
      phone: phone,
      // The server's purpose for an invite's code, which is this invite's
      // alone.
      purpose: 'INVITE_ACCESS',
      boundTo: token.trim(),
      send: () => _authRepository.requestInviteOtp(
        token: token.trim(),
        phone: phone.trim(),
      ),
      networkFailureMessage: ReaderVoice.say(
        'لم نتمكن من التحقق من الدعوة. تحقّق من الاتصال ثم أعد المحاولة.',
        'لم نتمكن من التحقق من الدعوة. تحقّقي من الاتصال ثم أعيدي المحاولة.',
      ),
    );
  }

  Future<bool> verifyOtp({
    required String phone,
    required String purpose,
    required String code,
    String? resumeInviteToken,
    String? accountName,
    String? accountPassword,
    String? successLocation,
  }) async {
    final cleanResumeToken = _validInviteToken(resumeInviteToken);
    final establishesSession = purpose == 'LOGIN' || cleanResumeToken != null;
    final privateInviteAccountSwitch =
        cleanResumeToken != null && _status == AuthStatus.authenticated;
    if (establishesSession &&
        _status != AuthStatus.unauthenticated &&
        !privateInviteAccountSwitch) {
      return false;
    }
    if (privateInviteAccountSwitch) {
      final refusal = _inviteSwitchRefusal(phone);
      if (refusal != null) {
        _errorMessage = refusal.message;
        _errorCode = refusal.code;
        notifyListeners();
        return false;
      }
    }
    if (establishesSession) {
      AppLogger.global?.startSessionCorrelation();
    }
    final operation = ++_sessionOperationGeneration;
    final proofBefore = _phoneProofAt;
    // An invite's first code with a name makes the account (D75).
    final offline = accountName != null ? _signUpOfflineMessage : null;
    final success = await _submit(() async {
      final response = cleanResumeToken == null
          ? await _authRepository.verifyOtp(
              phone: phone.trim(),
              purpose: purpose,
              code: code,
              admit: _admitSession,
            )
          : await _authRepository.verifyInviteOtp(
              token: cleanResumeToken,
              phone: phone.trim(),
              code: code,
              name: accountName,
              password: accountPassword,
              admit: _admitSession,
            );
      if (!_isCurrentSessionOperation(operation)) return;
      if (response.user case final user?) {
        final bound = await _bindSignedInUser(
          user,
          operation,
          sessionKept: response.accessToken != null,
        );
        if (!bound) return;
      }
      if (response.accessToken != null) {
        _status = AuthStatus.authenticated;
        _loginRequestedAfterLogout = false;
        if (purpose == 'LOGIN' && cleanResumeToken != null) {
          _pendingInviteResumeToken = cleanResumeToken;
          _pendingInviteRouteClaimed = false;
        } else {
          _clearPendingInviteResume();
          _queueAuthenticatedEntry(successLocation);
        }
        unawaited(_offlineSyncService?.syncPendingChanges());
      }
    }, networkFailureMessage: offline);
    // RA-MO-308: the server took the code; it opens nothing again.
    if (success) _forgetCodeSent();
    // The number this code proved goes with its proof (D75): only a proof
    // this code brought; one kept from another number is never given to
    // this one (RA-MO-111 keeps a proof across a failed request).
    if (_phoneProofAt != proofBefore) {
      _phoneProofPhone = _phoneProof == null ? null : phone.trim();
    }
    return success && _isCurrentSessionOperation(operation);
  }

  Future<bool> updateAvatar({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) {
    return _submit(() async {
      _user = await _authRepository.updateAvatar(
        bytes: bytes,
        fileName: fileName,
        contentType: contentType,
      );
      if (_user != null) {
        _authRepository.bindClientSession(_user!.id);
        await _offlineSyncService?.cacheCurrentUser(_user!);
      }
    });
  }

  /// [measuredCause]: a lost connection says what was measured (D84: no
  /// network, a slow or refused server), as the network layer wrote it,
  /// instead of one sentence for every failure.
  Future<bool> _submit(
    Future<void> Function() action, {
    String? unauthorizedMessage,
    String? networkFailureMessage,
    bool measuredCause = false,
  }) async {
    // One request at a time, whichever button or key asked for it: a second
    // tap, the keyboard's done, or the proof button never sends twice.
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _errorMessage = null;
    _errorCode = null;
    _failedOffline = false;
    _linkFromEmail = null;
    // RA-MO-111: the proof that a code proved this number stays until a
    // request goes through. It was dropped as every request began, so a
    // save that failed (a password refused, the network) took it with it,
    // and «احفظ خطتي بهذا الرقم» left for a new code.
    notifyListeners();

    try {
      await action();
      _phoneProof = null;
      _phoneProofAt = null;
      return true;
    } on FormatException catch (error) {
      appLogEvent(
        'AUTH_INPUT_REJECTED',
        category: AppLogCategory.auth,
        level: AppLogLevel.warning,
        reason: 'invalid_phone_format',
        source: 'AuthController.submit',
        attributes: {'errorType': error.runtimeType.toString()},
      );
      _errorMessage = 'رقم الجوال غير صحيح';
      return false;
    } on SessionDeclined {
      // D139 (6): the person kept the unsent changes; nothing to say.
      return false;
    } on NativeSignInFailure catch (failure) {
      // Google's or Apple's own refusal on the phone: no request reached the
      // server, so it is never «الخلل من عندنا».
      _errorCode = 'NATIVE_SIGN_IN_FAILED';
      _errorMessage = _nativeFailureMessage(failure);
      return false;
    } on ApiException catch (error) {
      _errorCode = error.serverCode;
      // A new proof replaces the old; a refusal without one keeps it.
      // Its age is counted from when the phone got it (J1-06).
      if (error.phoneProof case final proof?) {
        _phoneProof = proof;
        _phoneProofAt = _now();
      }
      final translatedMessage =
          _methodMessage(error.serverCode) ??
          _messageForServerCode(error.serverCode);
      if (translatedMessage != null) {
        _errorMessage = translatedMessage;
      } else if (error.isUnauthorized && unauthorizedMessage != null) {
        _errorMessage = unauthorizedMessage;
      } else if (error.isNetworkFailure) {
        _failedOffline = true;
        _errorMessage = measuredCause
            ? error.message
            : networkFailureMessage ??
                  ReaderVoice.say(
                    'لم نتمكن من تسجيل دخولك. تحقّق من الاتصال ثم أعد المحاولة.',
                    'لم نتمكن من تسجيل دخولك. تحقّقي من الاتصال ثم أعيدي المحاولة.',
                  );
      } else {
        _errorMessage = error.message;
      }
      return false;
    } catch (error) {
      appLogEvent(
        'AUTH_UNEXPECTED_FAILURE',
        category: AppLogCategory.auth,
        level: AppLogLevel.error,
        reason: 'unexpected_auth_exception',
        source: 'AuthController.submit',
        attributes: {'errorType': error.runtimeType.toString()},
      );
      _errorMessage = ReaderVoice.say(
        'الخلل من عندنا. أعد المحاولة.',
        'الخلل من عندنا. أعيدي المحاولة.',
      );
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  static String get _safeLoginFailureMessage => ReaderVoice.say(
    'الرقم أو كلمة المرور غير صحيحة. تحقّق منهما، أو استعمل «نسيت كلمة المرور؟»، أو أنشئ حسابًا جديدًا.',
    'الرقم أو كلمة المرور غير صحيحة. تحقّقي منهما، أو استعملي «نسيت كلمة المرور؟»، أو أنشئي حسابًا جديدًا.',
  );

  /// The brand names as their owners write them (LANGUAGE.md §7: never
  /// translated).
  static String _brand(String provider) =>
      provider == 'apple' ? 'Apple' : 'Google';

  static String _nativeFailureMessage(NativeSignInFailure failure) {
    final provider = _brand(failure.provider);
    final text = aarastText;
    final gender = voiceGender;
    return switch (failure.kind) {
      NativeSignInFailureKind.noAccount => text.signInNativeNoAccount(
        gender,
        provider,
      ),
      NativeSignInFailureKind.offline => text.signInNativeOffline(
        gender,
        provider,
      ),
      NativeSignInFailureKind.notConfigured => text.signInNativeNotConfigured(
        gender,
        provider,
      ),
      NativeSignInFailureKind.unsupported => text.signInNativeUnsupported(
        gender,
        provider,
      ),
      NativeSignInFailureKind.interrupted => text.signInNativeInterrupted(
        gender,
        provider,
      ),
      NativeSignInFailureKind.unreadable => text.signInNativeUnreadable(
        gender,
        provider,
      ),
      NativeSignInFailureKind.failed =>
        failure.provider == 'apple'
            ? text.signInAppleFailed(gender, provider)
            : text.signInNativeFailed(gender, provider),
    };
  }

  /// D139: the server's codes for the ways in, in the app's words (the
  /// app reads the code, never the server's sentence).
  String? _methodMessage(String? code) {
    final text = aarastText;
    final gender = voiceGender;
    return switch (code) {
      'AUTH_LINK_FROM_EMAIL' => switch (_linkFromEmail) {
        final email? => text.authLinkFromEmail(gender, email, _brand('google')),
        null => text.authLinkFromEmailUnknown(gender, _brand('google')),
      },
      'AUTH_EMAIL_UNAVAILABLE' => text.authEmailUnavailable(gender),
      'ACCOUNT_LAST_METHOD' => text.accountLastMethod(gender),
      'PHONE_IN_USE' => text.phoneInUse(gender),
      'ACCOUNT_SIGN_IN_AGAIN' => text.accountConfirmNeeded,
      'ACCOUNT_CONFIRM_MISMATCH' => text.accountConfirmMismatch(gender),
      'AUTH_PROVIDER_UNAVAILABLE' => text.authProviderUnavailable(gender),
      'OTP_CHANNEL_UNAVAILABLE' => text.otpChannelUnavailable(gender),
      'ACCOUNT_METHOD_ALREADY_LINKED' => text.accountMethodTaken,
      'PHONE_ALREADY_LINKED' => text.phoneAlreadyLinked(gender),
      'ADMIN_ACCOUNT_METHODS_REFUSED' => text.adminAccountMethodsRefused,
      // AUTH_EMAIL_CODE_LIMIT keeps the server's own words, which name the
      // wait (ApiException.fromDio).
      _ => null,
    };
  }

  static String? _messageForServerCode(String? code) {
    return switch (code) {
      'INVALID_CREDENTIALS' => _safeLoginFailureMessage,
      'OTP_DELIVERY_UNAVAILABLE' => aarastOtpDeliveryUnavailableMessage,
      // D194: no sign-in by code is offered any more; the sign-in screen
      // sends the one confirming code itself on this answer.
      'PHONE_VERIFICATION_REQUIRED' =>
        'حساب التطبيق يحتاج تأكيد رقم الجوال مرة واحدة برمز على واتساب.',
      'ACCOUNT_ALREADY_EXISTS' => ReaderVoice.say(
        'لهذا الرقم حساب من قبل. ادخل إليه بكلمة المرور، أو من «نسيت كلمة المرور؟».',
        'لهذا الرقم حساب من قبل. ادخلي إليه بكلمة المرور، أو من «نسيت كلمة المرور؟».',
      ),
      'ADMIN_APP_PASSWORD_ALREADY_SET' => ReaderVoice.say(
        'حساب التطبيق لهذا الرقم جاهز من قبل. سجّل الدخول، أو استرجع كلمة مرور التطبيق.',
        'حساب التطبيق لهذا الرقم جاهز من قبل. سجّلي الدخول، أو استرجعي كلمة مرور التطبيق.',
      ),
      'OTP_INVALID_OR_EXPIRED' => ReaderVoice.say(
        'الرمز غير صحيح أو انتهى وقته. اكتبه مجددًا أو اطلب رمزًا جديدًا.',
        'الرمز غير صحيح أو انتهى وقته. اكتبيه مجددًا أو اطلبي رمزًا جديدًا.',
      ),
      'ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF' => ReaderVoice.say(
        'تأكدنا من رقمك، وليس له حساب في التطبيق. أنشئ حسابًا جديدًا وأكمل.',
        'تأكدنا من رقمك، وليس له حساب في التطبيق. أنشئي حسابًا جديدًا وأكملي.',
      ),
      'ACCOUNT_DISABLED_AFTER_PHONE_PROOF' => ReaderVoice.say(
        'تأكدنا من رقمك، لكن الحساب موقوف الآن. تواصل مع الدعم.',
        'تأكدنا من رقمك، لكن الحساب موقوف الآن. تواصلي مع الدعم.',
      ),
      'INVITE_NOT_FOUND_FOR_PHONE' => ReaderVoice.say(
        'لا دعوة سارية لهذا الرقم. تحقّق من الرقم، أو اطلب دعوة جديدة.',
        'لا دعوة سارية لهذا الرقم. تحقّقي من الرقم، أو اطلبي دعوة جديدة.',
      ),
      'INVITE_ACCOUNT_SETUP_REQUIRED' => ReaderVoice.say(
        'هذه أول مرة تدخل أعرست: اكتب اسمك، والرمز نفسه ينشئ حسابك.',
        'هذه أول مرة تدخلين أعرست: اكتبي اسمك، والرمز نفسه ينشئ حسابك.',
      ),
      'ADMIN_APP_PASSWORD_REQUIRED' => adminAppPasswordRequiredMessage,
      _ => null,
    };
  }
}
