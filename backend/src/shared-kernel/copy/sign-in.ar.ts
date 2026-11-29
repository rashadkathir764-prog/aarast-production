import { gendered, type GenderedText } from '../voice/address-form';

/**
 * D129 (docs/project/LANGUAGE.md), D139: every word the account's sign-in
 * methods say, one catalog. A refusal does not know its reader (who signs
 * in has not said yet whether they are the groom or the bride), so it gives
 * no command in either gender: it says what happened and what follows, in
 * the passive or as a plain statement. A notice is written to the account's
 * owner, so it comes in both forms. Google and Apple keep their names
 * (LANGUAGE §7), as their own sign-in buttons write them.
 */

/** A sign-in method as a sentence names it: «رُبط Google بحسابك». */
export type SignInMethodName = 'phone' | 'google' | 'apple' | 'email';

const METHOD_NAMES: Readonly<Record<SignInMethodName, string>> = {
  phone: 'رقم الجوال',
  google: 'Google',
  apple: 'Apple',
  email: 'البريد',
};

/** What an email code is for, after «رمز»: «رمز الدخول». */
export type AccountEmailCodeUse = 'login' | 'delete' | 'link' | 'admin-login' | 'admin-link';

const EMAIL_CODE_USES: Readonly<Record<AccountEmailCodeUse, string>> = {
  login: 'الدخول',
  delete: 'طلب حذف الحساب',
  link: 'ربط البريد بالحساب',
  'admin-login': 'دخول لوحة الإدارة',
  'admin-link': 'ربط البريد بحساب الإدارة',
};

/** Every method and every use, for the catalog's own test to read each line. */
export const SIGN_IN_METHOD_NAMES = Object.keys(METHOD_NAMES) as SignInMethodName[];
export const ACCOUNT_EMAIL_CODE_USES = Object.keys(EMAIL_CODE_USES) as AccountEmailCodeUse[];

export const SIGN_IN_COPY = {
  /** The name a new account takes until its owner gives one. */
  defaultAccountName: 'مستخدم اعّرست',

  /** Google or Apple refused the credential, or it did not pass the check. */
  providerRejected: 'لم نتمكن من التحقق من تسجيل الدخول. المحاولة مجددًا تنجح غالبًا.',
  /** The method is not configured on this server. */
  providerUnavailable: 'طريقة الدخول هذه غير متاحة الآن.',
  /** The mailbox Google verified already belongs to an account (D139: no automatic merge). */
  linkFromEmail:
    'هذا البريد مرتبط بحساب في اعّرست، فالدخول إليه يكون بالبريد، ثم يُربط Google من «حسابي».',

  /** No mail can be sent from this server now. */
  emailUnavailable: 'لم نتمكن من إرسال الرمز بالبريد الآن.',
  /** A new email code waits a minute after the last one. */
  emailCodeWait: 'يتاح رمز جديد بعد دقيقة.',
  /** The limit reached, before «يتاح رمز جديد بعد …» (D112: the refusal names it). */
  emailLimit: {
    mailbox: 'طلبات رموز كثيرة لهذا البريد.',
    network: 'طلبات رموز كثيرة من هذه الشبكة.',
    service: 'نفدت رموز البريد اليوم عندنا للجميع.',
  },
  email: {
    /** The mail's subject. */
    subject: (use: AccountEmailCodeUse): string => `اعّرست · رمز ${EMAIL_CODE_USES[use]}`,
    /** The mail's text: the code, how long it lasts, and that nobody asks for it. */
    body: (use: AccountEmailCodeUse, code: string): string =>
      `رمز ${EMAIL_CODE_USES[use]} في اعّرست: ${code}\n` +
      'الرمز صالح 10 دقائق، ولا يطلبه منك أحد من فريق اعّرست.',
  },

  /**
   * A change of methods on an account without a number needs its sign-in of
   * the last 10 minutes; `POST /auth/methods/confirm` renews it in place.
   */
  signInAgain: 'تغيير طرق الدخول في حساب بلا رقم جوال يحتاج تأكيد الحساب أولًا بإحدى طرقه المربوطة.',
  /** The confirming method is not one of this account's. */
  confirmMismatch: 'طريقة الدخول هذه ليست من طرق هذا الحساب.',
  /** An administrator's application identity keeps its methods with the administration. */
  adminMethodsRefused: 'طرق دخول حساب الإدارة تُدار من لوحة الإدارة، لا من التطبيق.',
  /** The method belongs to another account. */
  methodOfAnotherAccount: 'طريقة الدخول هذه مرتبطة بحساب آخر في اعّرست.',
  /** The account already holds another method of the same kind. */
  methodKindTaken: 'بالحساب طريقة دخول من النوع نفسه، وتُفك أولًا قبل ربط غيرها.',
  /** The account already has its number; it changes by the phone change. */
  phoneAlreadyLinked: 'للحساب رقم جوال مربوط من قبل.',
  /** A code to the account's number is asked, and the account has none. */
  accountHasNoPhone: 'ليس للحساب رقم جوال يصله الرمز.',
  /** The change needs the code sent to the account's number. */
  proofRequired: 'هذا التغيير يحتاج الرمز الذي يصل إلى رقم الحساب على واتساب.',
  /** The method is the account's only way in. */
  lastMethod: 'هذه آخر طريقة دخول للحساب، فلا تُفك قبل ربط طريقة أخرى.',

  /** D139 (4): a verified number is asked only where it is needed. */
  phoneRequired: {
    invite: 'قبول الدعوة يحتاج رقم جوال موثّقًا في حسابك.',
    quoteRequest: 'طلب العرض يحتاج رقم جوال موثّقًا في حسابك، ليتواصل معك المزوّد.',
  },

  /**
   * What a WhatsApp code that proves a method linked or removed is for, in
   * the code's message (`openwa-otp.channel.ts`): «رمز اعّرست لتغيير …».
   */
  methodCodeAction: {
    account: 'لتغيير طرق دخول حسابك',
    admin: 'لتغيير طرق دخول الإدارة',
  },

  /** The administration could not verify the sign-in method. */
  adminRejected: 'لم نتمكن من التحقق من طريقة دخول الإدارة.',

  /** D139 (5): the account's owner is told of every method linked or removed. */
  notice: {
    linkedTitle: 'رُبطت طريقة دخول بحسابك',
    linkedBody: (method: SignInMethodName): GenderedText =>
      method === 'phone'
        ? gendered(
            'رُبط رقم الجوال بحسابك. إن لم تكن أنت من ربطه، فادخل بطريقة أخرى وغيّر الرقم من حسابي.',
            'رُبط رقم الجوال بحسابك. إن لم تكوني أنتِ من ربطه، فادخلي بطريقة أخرى وغيّري الرقم من حسابي.',
          )
        : gendered(
            `رُبط ${METHOD_NAMES[method]} بحسابك. إن لم تكن أنت من ربطه، فُكّه من حسابي ← طرق الدخول.`,
            `رُبط ${METHOD_NAMES[method]} بحسابك. إن لم تكوني أنتِ من ربطه، فُكّيه من حسابي ← طرق الدخول.`,
          ),
    removedTitle: 'فُكّت طريقة دخول من حسابك',
    removedBody: (method: SignInMethodName): GenderedText =>
      gendered(
        `فُكّ ${METHOD_NAMES[method]} من حسابك، وخرجت أجهزتك الأخرى منه. إن لم تكن أنت من فكّه، فاربطه من جديد من حسابي ← طرق الدخول.`,
        `فُكّ ${METHOD_NAMES[method]} من حسابك، وخرجت أجهزتك الأخرى منه. إن لم تكوني أنتِ من فكّه، فاربطيه من جديد من حسابي ← طرق الدخول.`,
      ),
  },
} as const;
