import 'package:flutter/material.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/widgets/aarast_loading_state.dart';
import '../../../core/widgets/aarast_pressable.dart';

/// The brand as its owner writes it (never translated).
String providerBrand(String provider) =>
    provider == 'apple' ? 'Apple' : 'Google';

/// D139: «المتابعة باستخدام Google» or «… Apple» as the wide button under
/// «أو», as the big apps draw it (X, Uber, Airbnb): the brand's own logo then
/// its words, centred, nothing decorative. In each brand's own terms:
/// - Google's light theme: white, a 1px edge in its grey, its near-black
///   words, the standard G (Google's branding guidelines);
/// - Apple's «white with outline»: black logo, words and edge on white
///   (Apple's HIG: black or white only inside the button).
/// The main button's height and corner, the same size for both. While this
/// way's window or check is under way a small spinner shows at the far end;
/// the logo and the words stay, and nothing can be pressed.
class ProviderContinueButton extends StatelessWidget {
  const ProviderContinueButton({
    required this.provider,
    required this.busy,
    required this.onTap,
    this.lastUsed = false,
    this.markKey,
    super.key,
  });

  /// `google` or `apple`.
  final String provider;
  final bool busy;
  final VoidCallback? onTap;

  /// The way this phone last signed in with: «آخر دخول» on the button's edge.
  final bool lastUsed;

  /// The key of the button's own node; `sign-in-<provider>` when null.
  final Key? markKey;

  @override
  Widget build(BuildContext context) {
    final label = context.text.signInWithProvider(providerBrand(provider));
    final apple = provider == 'apple';
    final ink = apple
        ? AarastV3Color.appleMark
        : AarastV3Color.googleButtonText;
    final enabled = onTap != null && !busy;
    final radius = BorderRadius.circular(AarastV3Radius.surface);
    final button = Semantics(
      key: markKey ?? ValueKey('sign-in-$provider'),
      // Its own node, read as its words alone, not merged with «أو».
      container: true,
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: AarastPressable(
        onTap: enabled ? onTap : null,
        borderRadius: radius,
        child: Container(
          width: double.infinity,
          // The main (large) button's height: Apple's 44-point file fits
          // with its padding, and both brands stand the same size.
          constraints: const BoxConstraints(minHeight: AarastV3Size.field),
          padding: const EdgeInsets.symmetric(
            horizontal: AarastV3Space.x4,
            vertical: AarastV3Space.x1,
          ),
          decoration: BoxDecoration(
            color: AarastV3Color.paper,
            borderRadius: radius,
            border: Border.all(
              color: apple
                  ? AarastV3Color.appleMark
                  : AarastV3Color.googleButtonEdge,
              width: AarastV3Size.line,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ProviderLogo(provider: provider),
                  const SizedBox(width: AarastV3Space.x3),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: JourneyType.of(
                        JourneyType.body,
                        weight: JourneyType.bold,
                        color: ink,
                        height: AarastV3Line.tight,
                      ),
                    ),
                  ),
                ],
              ),
              if (busy)
                PositionedDirectional(
                  end: 0,
                  child: AarastInlineSpinner(
                    key: ValueKey('sign-in-$provider-busy'),
                    dimension: AarastV3Icon.md,
                    color: ink,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return LastUsedFrame(show: lastUsed, child: button);
  }
}

/// «آخر دخول» (as Clerk, WorkOS and TikTok mark it): a small chip in the
/// plan's colour on [child]'s top edge, at its start corner, outside its
/// content. Only the way's name is kept on this phone, never the address or
/// the number.
class LastUsedFrame extends StatelessWidget {
  const LastUsedFrame({required this.show, required this.child, super.key});

  final bool show;
  final Widget child;

  /// How far the chip rises over the edge it sits on.
  static const _rise = AarastV3Space.x2;

  @override
  Widget build(BuildContext context) {
    if (!show) return child;
    return Padding(
      padding: const EdgeInsets.only(top: _rise),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          PositionedDirectional(
            top: -_rise,
            start: AarastV3Space.x4,
            child: const LastUsedChip(),
          ),
        ],
      ),
    );
  }
}

/// The «آخر دخول» chip itself, for a place with no edge to sit on (the email
/// link).
class LastUsedChip extends StatelessWidget {
  const LastUsedChip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('sign-in-last-used'),
      padding: const EdgeInsets.symmetric(
        horizontal: AarastV3Space.x2,
        vertical: AarastV3Space.half,
      ),
      decoration: BoxDecoration(
        color: context.accent.primary,
        borderRadius: BorderRadius.circular(AarastV3Radius.pill),
      ),
      child: Text(
        context.text.signInLastUsed,
        style: JourneyType.of(
          JourneyType.small,
          weight: JourneyType.bold,
          color: AarastV3Color.onPrimary,
          height: AarastV3Line.tight,
        ),
      ),
    );
  }
}

/// A way's own logo, as its owner ships it, unaltered:
/// - Google: the standard G of Google's «Sign in with Google» kit, taken
///   whole from its icon-only Light button (`signin-assets.zip`, «Android +
///   Web/PNG @4x/Light/Theme=Light, Show text=No, Shape=Pill,
///   Platform=Android+Web@4x.png», from
///   https://developers.google.com/static/identity/images/signin-assets.zip,
///   2026-11-29) without the button's frame, its colours and shape untouched,
///   at 24 points;
/// - Apple: «Logo - SIWA - Left-aligned - Black - Medium» @1x/@2x/@3x of
///   Apple Design Resources (Logo-Sign-in-with-Apple.dmg, from
///   https://devimages-cdn.apple.com/design/resources/download/Logo-Sign-in-with-Apple.dmg,
///   2026-11-29), the files as they are, at their own 31×44 points with the
///   padding Apple built into them.
class ProviderLogo extends StatelessWidget {
  const ProviderLogo({required this.provider, super.key});

  final String provider;

  static const googleAsset = 'assets/images/journey/google-g.png';
  static const appleAsset = 'assets/images/journey/apple-logo-black.png';

  /// The G's size, and Apple's file's own.
  static const googleSize = AarastV3Icon.lg;
  static const appleWidth = 31.0;
  static const appleHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    final apple = provider == 'apple';
    return Image.asset(
      apple ? appleAsset : googleAsset,
      width: apple ? appleWidth : googleSize,
      height: apple ? appleHeight : googleSize,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}
