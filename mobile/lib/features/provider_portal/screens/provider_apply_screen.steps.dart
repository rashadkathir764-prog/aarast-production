part of 'provider_apply_screen.dart';

typedef _ActivityGuide = ({
  String? photoExample,
  String? offeringInstruction,
  String? nameExample,
  String? detailsExample,
});

/// The selected catalog category changes examples and guidance for the two
/// application steps. Eligibility and the fields sent for review stay the same.
_ActivityGuide _activityGuide(AppText text, String? categorySlug) {
  return switch (categorySlug) {
    'wedding-halls' => (
      photoExample: text.providerApplyVenuePhotoExample,
      offeringInstruction: text.providerApplyVenueOfferingInstruction,
      nameExample: text.providerApplyVenueName,
      detailsExample: text.providerApplyVenueDetails,
    ),
    'photography' => (
      photoExample: text.providerApplyPhotoPhotoExample,
      offeringInstruction: text.providerApplyPhotoOfferingInstruction,
      nameExample: text.providerApplyPhotoName,
      detailsExample: text.providerApplyPhotoDetails,
    ),
    'photo-session' => (
      photoExample: text.providerApplyPhotoPhotoExample,
      offeringInstruction: text.providerApplyPhotoOfferingInstruction,
      nameExample: text.providerApplySessionName,
      detailsExample: text.providerApplySessionDetails,
    ),
    'male-singer' ||
    'female-singer' ||
    'male-vocalist' ||
    'female-vocalist' ||
    'women-band' ||
    'mizmar-folk-band' ||
    'mabra' ||
    'qarih' ||
    'dance-troupe' ||
    'wedding-procession' => (
      photoExample: text.providerApplyActPhotoExample,
      offeringInstruction: text.providerApplyActOfferingInstruction,
      nameExample: text.providerApplyActName,
      detailsExample: text.providerApplyActDetails,
    ),
    'wedding-car' => (
      photoExample: text.providerApplyCarPhotoExample,
      offeringInstruction: text.providerApplyCarOfferingInstruction,
      nameExample: text.providerApplyCarName,
      detailsExample: text.providerApplyCarDetails,
    ),
    'catering' => (
      photoExample: text.providerApplyMealsPhotoExample,
      offeringInstruction: text.providerApplyMealsOfferingInstruction,
      nameExample: text.providerApplyMealsName,
      detailsExample: text.providerApplyMealsDetails,
    ),
    'water' => (
      photoExample: text.providerApplyProductPhotoExample,
      offeringInstruction: text.providerApplyProductOfferingInstruction,
      nameExample: text.providerApplyWaterName,
      detailsExample: text.providerApplyWaterDetails,
    ),
    'wedding-giveaways' => (
      photoExample: text.providerApplyProductPhotoExample,
      offeringInstruction: text.providerApplyProductOfferingInstruction,
      nameExample: text.providerApplyFavorsName,
      detailsExample: text.providerApplyFavorsDetails,
    ),
    'soft-drinks' ||
    'invitations' ||
    'gold' ||
    'accessories' ||
    'perfumes' ||
    'flowers' ||
    'promotional-bags' ||
    'qat' => (
      photoExample: text.providerApplyProductPhotoExample,
      offeringInstruction: text.providerApplyProductOfferingInstruction,
      nameExample: null,
      detailsExample: null,
    ),
    'clothing' || 'dresses' || 'refrigerators' => (
      photoExample: text.providerApplySaleOrRentalPhotoExample,
      offeringInstruction: text.providerApplySaleOrRentalOfferingInstruction,
      nameExample: null,
      detailsExample: null,
    ),
    'sound-lighting' || 'lighting' || 'stage-decor' || 'decoration' => (
      photoExample: text.providerApplySetupPhotoExample,
      offeringInstruction: text.providerApplySetupOfferingInstruction,
      nameExample: null,
      detailsExample: null,
    ),
    'makeup' || 'hair-styling' || 'henna' || 'barber' => (
      photoExample: text.providerApplyBeautyPhotoExample,
      offeringInstruction: text.providerApplyBeautyOfferingInstruction,
      nameExample: null,
      detailsExample: null,
    ),
    'wedding-coordination' || 'security-entry' => (
      photoExample: text.providerApplyCoordinationPhotoExample,
      offeringInstruction: text.providerApplyCoordinationOfferingInstruction,
      nameExample: null,
      detailsExample: null,
    ),
    'apartments' => (
      photoExample: text.providerApplyApartmentsPhotoExample,
      offeringInstruction: text.providerApplyApartmentsOfferingInstruction,
      nameExample: null,
      detailsExample: null,
    ),
    'furniture-home' => (
      photoExample: text.providerApplyFurniturePhotoExample,
      offeringInstruction: text.providerApplyFurnitureOfferingInstruction,
      nameExample: null,
      detailsExample: null,
    ),
    'honeymoon-travel' => (
      photoExample: text.providerApplyTravelPhotoExample,
      offeringInstruction: text.providerApplyTravelOfferingInstruction,
      nameExample: null,
      detailsExample: null,
    ),
    _ => (
      photoExample: null,
      offeringInstruction: null,
      nameExample: null,
      detailsExample: null,
    ),
  };
}

/// A step's heading (24 bold), and its line under it when it has one.
class _StepTitle extends StatelessWidget {
  const _StepTitle(this.text, {this.sub});

  final String text;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            text,
            style: JourneyType.of(
              JourneyType.pageTitle,
              weight: JourneyType.bold,
            ),
          ),
        ),
        if (sub case final line?)
          Text(
            line,
            style: JourneyType.of(
              JourneyType.body,
              color: AarastV3Color.textMuted,
              height: AarastV3Line.reading,
            ),
          ),
      ],
    );
  }
}

/// One uploaded photo of p05, square, with «شيل الصورة» on its corner.
class _ApplyPhoto extends StatelessWidget {
  const _ApplyPhoto({required this.photo, required this.onRemove, super.key});

  final MediaUploadTicket photo;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final url = photo.publicUrl.trim();
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AarastV3Radius.control),
          child: url.isEmpty
              ? const ColoredBox(color: AarastV3Color.line)
              : AarastNetworkImage(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(color: AarastV3Color.line),
                ),
        ),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: IconButton(
            key: Key('provider-apply-photo-remove-${photo.key}'),
            tooltip: 'حذف الصورة',
            onPressed: onRemove,
            icon: const DecoratedBox(
              decoration: BoxDecoration(
                color: AarastV3Color.paper,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(AarastV3Space.x1),
                child: Icon(
                  LucideIcons.x,
                  size: AarastV3Icon.sm,
                  color: AarastV3Color.ink,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Why a picker is not done yet, as a text field says it.
class _FieldError extends StatelessWidget {
  const _FieldError(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AarastV3Space.x2,
        AarastV3Space.x1,
        AarastV3Space.x2,
        0,
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.alertCircle,
            size: AarastV3Icon.sm,
            color: AarastV3Color.danger,
          ),
          const SizedBox(width: AarastV3Space.x1),
          Expanded(
            child: Text(
              text,
              style: JourneyType.of(
                JourneyType.small,
                weight: JourneyType.bold,
                color: AarastV3Color.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «نشاطك · وين · خدمتك · أرسل» (prototype `pSteps`): the current step is
/// filled, the ones behind it are soft.
class _JoinSteps extends StatelessWidget {
  const _JoinSteps({required this.labels, required this.current});

  final List<String> labels;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'الخطوة ${current + 1} من ${labels.length}: ${labels[current]}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AarastV3Space.x1),
        decoration: BoxDecoration(
          color: AarastV3Color.paper,
          borderRadius: BorderRadius.circular(AarastV3Radius.pill),
          border: Border.all(color: AarastV3Color.line),
        ),
        child: Row(
          children: [
            for (var index = 0; index < labels.length; index++)
              Expanded(
                child: Container(
                  key: ValueKey('provider-apply-step-$index'),
                  padding: const EdgeInsets.symmetric(
                    vertical: AarastV3Space.x2,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: index == current
                        ? AarastV3Color.primary
                        : index < current
                        ? AarastV3Color.primarySoft
                        : null,
                    borderRadius: BorderRadius.circular(AarastV3Radius.pill),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labels[index],
                      maxLines: 1,
                      style: JourneyType.of(
                        JourneyType.caption,
                        weight: JourneyType.bold,
                        color: index == current
                            ? AarastV3Color.onPrimary
                            : index < current
                            ? AarastV3Color.primary
                            : AarastV3Color.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
