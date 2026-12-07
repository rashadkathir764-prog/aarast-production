import { BadRequestException } from "@nestjs/common";
import {
  City,
  PlanProviderLinkStatus,
  ProviderCategory,
  ProviderService,
  ProviderStatus,
  Prisma,
  QuoteOffer,
  QuoteOfferStatus,
  QuoteRequestStatus,
} from "@prisma/client";
import { isQuoteOfferExpired } from "./quote-offer-expiry";

/**
 * RA-BE-12 (D62): a service's own photos are never reviewed, so no public
 * read carries them; the reviewed photos are the portfolio's (B-16). The
 * field stays, empty, for the apps that read it (D93).
 */
const NO_PUBLIC_SERVICE_IMAGES: readonly never[] = Object.freeze([]);
import { quoteOfferVersionView } from "../modules/marketplace/public/quote-offer-versions";
import { featuredNowConditions, featuredUntil, listedProviderConditions, notFeaturedNowCondition } from "../modules/marketplace/public/featured-placement";
import { toReviewIdentity } from "../shared-kernel/privacy/review-identity";
import { publicReviewReply } from "../modules/marketplace/public/review-reply";
import { optionalMoneyAmount } from "../shared-kernel/money/money";
import { arabicSearchKey } from "../shared-kernel/text/arabic-search";
import { weddingLocationResponse } from "../modules/planning/public/wedding-location";
import {
  FavoriteWithProvider,
  MarketplacePagination,
  PackageWithService,
  PaginatedResponse,
  ProviderSearchWhere,
  ProviderWithCity,
  ProviderWithFeature,
  QuoteVisibility,
  QuoteWithRelations,
  ReviewWithUser,
  ServiceSearchWhere,
  ServiceWithDetails,
} from "./marketplace.contracts";
import { ListProvidersQueryDto } from "./dto/list-providers-query.dto";
import { ListServicesQueryDto } from "./dto/list-services-query.dto";
import { providerCategoryFilter } from "./provider-category-filter";
import type { PricedOffer } from "./provider-list-scope";
import { quoteLifecycleStatus } from "./quote-lifecycle";
import { toBookingResponse } from "./booking-policy";
import { askedAvailabilityDay } from "./provider-day-availability";

export class MarketplaceQuery {
  private constructor() {}

  static parsePagination(
    pageValue?: string,
    limitValue?: string,
  ): MarketplacePagination {
    const page = this.parsePositiveInteger(pageValue ?? "1", "page");
    const limit = Math.min(
      this.parsePositiveInteger(limitValue ?? "20", "limit"),
      100,
    );
    return { page, limit, skip: (page - 1) * limit };
  }

  /** `now` decides which providers are featured (B-43). */
  static providerSearch(query: ListProvidersQueryDto, now: Date): {
    pagination: MarketplacePagination;
    where: ProviderSearchWhere;
    searchKey: string | null;
    /** RA-BE-150: the day each row is asked about; null with no day or a day that has passed. */
    availabilityDay: Date | null;
  } {
    const pagination = this.parsePagination(query.page, query.limit);
    // An approved provider is listed once it offers something; its page
    // stays reachable by id. The same rule decides where a placement shows.
    const and: ProviderSearchWhere["AND"] = [...listedProviderConditions()];
    const where: ProviderSearchWhere = { AND: and };

    if (query.cityId) {
      this.assertUuid(query.cityId, "cityId");
      and.push({ cityId: query.cityId });
    }
    const byCategory = providerCategoryFilter(query);
    if (byCategory) and.push(byCategory);
    const featured = this.optionalBoolean(query.featured, "featured");
    if (featured !== null) {
      if (featured) and.push(...featuredNowConditions(now));
      else and.push(notFeaturedNowCondition(now));
    }
    // RA-BE-09: the text is matched folded, as the phone matches it, by the
    // caller (findProviderIdsMatchingSearch), which adds the ids it found.
    return {
      pagination,
      where,
      searchKey: this.searchKey(query.search),
      availabilityDay: askedAvailabilityDay(query.eventDate, now),
    };
  }

  /** The folded search, or null when there is nothing left to match. */
  static searchKey(value: string | null | undefined): string | null {
    const search = this.optionalText(value);
    const key = search ? arabicSearchKey(search) : "";
    return key.length > 0 ? key : null;
  }

  static serviceSearch(query: ListServicesQueryDto): {
    pagination: MarketplacePagination;
    where: ServiceSearchWhere;
    searchKey: string | null;
  } {
    const pagination = this.parsePagination(query.page, query.limit);
    const and: ServiceSearchWhere["AND"] = [
      { provider: { status: ProviderStatus.ACTIVE } },
      // RA-BE-26: a leaving provider's services are not offered either.
      { provider: { ownerLeavingAt: null } },
    ];
    const where: ServiceSearchWhere = {
      isActive: true,
      AND: and,
    };

    if (query.providerId) {
      this.assertUuid(query.providerId, "providerId");
      where.providerId = query.providerId;
    }
    if (query.categoryId) {
      this.assertUuid(query.categoryId, "categoryId");
      where.categoryId = query.categoryId;
    }
    if (query.cityId) {
      this.assertUuid(query.cityId, "cityId");
      and.push({
        OR: [
          { cityId: query.cityId },
          { cityId: null, provider: { cityId: query.cityId } },
        ],
      });
    }
    const minPrice = this.optionalDecimal(query.minPrice, "minPrice");
    const maxPrice = this.optionalDecimal(query.maxPrice, "maxPrice");
    if (minPrice !== null || maxPrice !== null) {
      where.basePrice = {
        ...(minPrice !== null ? { gte: minPrice } : {}),
        ...(maxPrice !== null ? { lte: maxPrice } : {}),
      };
    }
    return { pagination, where, searchKey: this.searchKey(query.search) };
  }

  static optionalBoolean(
    value: string | undefined,
    field: string,
  ): boolean | null {
    if (value === undefined || value.trim() === "") return null;
    const normalized = value.trim().toLowerCase();
    if (normalized === "true") return true;
    if (normalized === "false") return false;
    throw new BadRequestException(`${field} must be true or false`);
  }

  static optionalText(value: string | null | undefined): string | null {
    if (value === undefined || value === null) return null;
    const trimmed = value.trim();
    return trimmed || null;
  }

  static optionalDate(
    value: string | null | undefined,
    field: string,
  ): Date | null {
    if (value === undefined || value === null) return null;
    const trimmed = value.trim();
    if (!trimmed) return null;
    const timestamp = Date.parse(trimmed);
    if (Number.isNaN(timestamp)) {
      throw new BadRequestException(`${field} must be a valid ISO date string`);
    }
    return new Date(timestamp);
  }

  static optionalDecimal(
    value: string | null | undefined,
    field: string,
  ): string | null {
    return optionalMoneyAmount(value, field);
  }

  static assertUuid(value: string, field: string): void {
    const uuidPattern =
      /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
    if (!uuidPattern.test(value)) {
      throw new BadRequestException(`${field} must be a valid UUID`);
    }
  }

  static paginate<T>(
    items: T[],
    total: number,
    pagination: MarketplacePagination,
  ): PaginatedResponse<T> {
    return {
      items,
      page: pagination.page,
      limit: pagination.limit,
      total,
      totalPages: Math.max(Math.ceil(total / pagination.limit), 1),
    };
  }

  private static parsePositiveInteger(value: string, field: string): number {
    if (!/^\d+$/.test(value)) {
      throw new BadRequestException(`${field} must be a positive integer`);
    }
    const parsed = Number(value);
    if (!Number.isSafeInteger(parsed) || parsed < 1) {
      throw new BadRequestException(`${field} must be a positive integer`);
    }
    return parsed;
  }
}

export class MarketplacePresenter {
  private constructor() {}

  static toCityResponse(city: City) {
    return {
      id: city.id,
      nameAr: city.nameAr,
      nameEn: city.nameEn,
      countryCode: city.countryCode,
      isActive: city.isActive,
      sortOrder: city.sortOrder,
    };
  }

  static toCategoryResponse(category: ProviderCategory) {
    return {
      id: category.id,
      nameAr: category.nameAr,
      nameEn: category.nameEn,
      slug: category.slug,
      icon: category.icon,
      showForGroom: category.showForGroom,
      showForBride: category.showForBride,
      isActive: category.isActive,
      sortOrder: category.sortOrder,
    };
  }

  static toProviderResponse(
    provider: ProviderWithFeature & {
      city?: City | null;
      primaryCategory?: ProviderCategory | null;
      services?: (ProviderService & {
        category: ProviderCategory;
      })[];
    },
  ) {
    return {
      id: provider.id,
      cityId: provider.cityId,
      city: provider.city ? this.toCityResponse(provider.city) : null,
      primaryCategoryId: provider.primaryCategoryId,
      primaryCategory: provider.primaryCategory
        ? this.toCategoryResponse(provider.primaryCategory)
        : null,
      businessName: provider.businessName,
      ownerName: provider.ownerName,
      phone: provider.phone,
      whatsapp: provider.whatsapp,
      email: provider.email,
      description: provider.description,
      address: provider.address,
      latitude: provider.latitude?.toString() ?? null,
      longitude: provider.longitude?.toString() ?? null,
      logoUrl: provider.logoUrl,
      coverUrl: provider.coverUrl,
      // RA-MO-364: the smaller copies, null for an image saved before them.
      logoThumbUrl: provider.logoThumbUrl,
      logoMediumUrl: provider.logoMediumUrl,
      coverThumbUrl: provider.coverThumbUrl,
      coverMediumUrl: provider.coverMediumUrl,
      status: provider.status,
      verifiedAt: provider.verifiedAt,
      // A back-office listing its owner has not claimed (V1 4.18): it takes
      // no quote requests; customers reach it by phone or WhatsApp.
      isClaimed: provider.userId !== null,
      // A placement recorded after a payment outside the app (B-43), read at `now`.
      isFeatured: featuredUntil(provider.featuredPeriods) !== null,
      // Until when: a phone showing a saved copy drops «مميز» once it passed.
      featuredUntil: featuredUntil(provider.featuredPeriods),
      ratingAverage: provider.ratingAverage.toString(),
      ratingCount: provider.ratingCount,
      createdAt: provider.createdAt,
      updatedAt: provider.updatedAt,
      ...(provider.services
        ? {
            services: provider.services.map((service) => ({
              id: service.id,
              title: service.title,
              description: service.description,
              basePrice: service.basePrice?.toString() ?? null,
              priceUnit: service.priceUnit,
              currency: service.currency,
              priceUpdatedAt: service.priceUpdatedAt,
              category: this.toCategoryResponse(service.category),
              images: NO_PUBLIC_SERVICE_IMAGES,
            })),
          }
        : {}),
    };
  }

  /**
   * A row of the customers' list. [listing] is what the row says inside the
   * asked categories (provider-list-scope.ts): the prices the card's «من X»
   * reads (his services and priced packages there), the category he was
   * found under, and the card's photo.
   */
  static toProviderListResponse(
    provider: ProviderWithFeature & {
      city?: City | null;
      primaryCategory?: ProviderCategory | null;
      servicePreviews: (Pick<
        ProviderService,
        "title" | "basePrice" | "currency" | "priceUpdatedAt"
      > & {
        category: ProviderCategory;
      })[];
    },
    listing: {
      priceOffers: readonly PricedOffer[];
      matchedCategoryId: string | null;
      cardPhotoUrl: string | null;
      /** D179-3: the card's photos, at most five; absent reads as none. */
      cardPhotoUrls?: readonly string[];
    },
  ) {
    const prices = listing.priceOffers.map((offer) => offer.price);
    const currencies = new Set(listing.priceOffers.map((offer) => offer.currency));
    const commonCurrency =
      prices.length > 0 && currencies.size === 1
        ? currencies.values().next().value
        : null;
    let minPrice: Prisma.Decimal | null = null;
    let maxPrice: Prisma.Decimal | null = null;
    if (commonCurrency) {
      for (const price of prices) {
        if (minPrice === null || price.lessThan(minPrice)) minPrice = price;
        if (maxPrice === null || price.greaterThan(maxPrice)) maxPrice = price;
      }
    }
    let pricesUpdatedAt: Date | null = null;
    for (const offer of listing.priceOffers) {
      const stamp = offer.priceUpdatedAt;
      if (stamp && (pricesUpdatedAt === null || stamp > pricesUpdatedAt)) {
        pricesUpdatedAt = stamp;
      }
    }
    const matchedCategory =
      provider.primaryCategory?.id === listing.matchedCategoryId
        ? provider.primaryCategory
        : provider.servicePreviews.find(
            (service) => service.category.id === listing.matchedCategoryId,
          )?.category;
    const categories = [
      ...new Map(
        provider.servicePreviews.map((service) => [
          service.category.id,
          service.category,
        ]),
      ).values(),
    ];

    return {
      ...this.toProviderResponse(provider),
      serviceSummary: {
        activeCount: provider.servicePreviews.length,
        titles: [
          ...new Set(
            provider.servicePreviews
              .map((service) => service.title.trim())
              .filter(Boolean),
          ),
        ],
        categories: categories.map((category) =>
          this.toCategoryResponse(category),
        ),
        minPrice: minPrice?.toString() ?? null,
        maxPrice: maxPrice?.toString() ?? null,
        currency: commonCurrency ?? null,
        pricesUpdatedAt,
      },
      // The asked category he was found under; null when none is asked.
      matchedCategory:
        listing.matchedCategoryId && matchedCategory
          ? this.toCategoryResponse(matchedCategory)
          : null,
      cardPhotoUrl: listing.cardPhotoUrl,
      cardPhotoUrls: [...(listing.cardPhotoUrls ?? (listing.cardPhotoUrl ? [listing.cardPhotoUrl] : []))],
    };
  }

  static toServiceResponse(service: ServiceWithDetails) {
    return {
      id: service.id,
      providerId: service.providerId,
      provider: this.toProviderSummary(service.provider),
      categoryId: service.categoryId,
      category: this.toCategoryResponse(service.category),
      title: service.title,
      description: service.description,
      basePrice: service.basePrice?.toString() ?? null,
      priceUnit: service.priceUnit,
      currency: service.currency,
      priceUpdatedAt: service.priceUpdatedAt,
      cityId: service.cityId,
      city: service.city ? this.toCityResponse(service.city) : null,
      isActive: service.isActive,
      images: NO_PUBLIC_SERVICE_IMAGES,
      createdAt: service.createdAt,
      updatedAt: service.updatedAt,
    };
  }

  static toProviderSummary(provider: ProviderWithCity) {
    return {
      id: provider.id,
      businessName: provider.businessName,
      phone: provider.phone,
      whatsapp: provider.whatsapp,
      logoUrl: provider.logoUrl,
      logoThumbUrl: provider.logoThumbUrl,
      status: provider.status,
      ratingAverage: provider.ratingAverage.toString(),
      ratingCount: provider.ratingCount,
      city: this.toCityResponse(provider.city),
      primaryCategory: provider.primaryCategory
        ? this.toCategoryResponse(provider.primaryCategory)
        : null,
    };
  }

  static toPackageResponse(providerPackage: PackageWithService) {
    return {
      id: providerPackage.id,
      providerId: providerPackage.providerId,
      serviceId: providerPackage.serviceId,
      service: providerPackage.service
        ? {
            id: providerPackage.service.id,
            title: providerPackage.service.title,
          }
        : null,
      title: providerPackage.title,
      description: providerPackage.description,
      price: providerPackage.price?.toString() ?? null,
      currency: providerPackage.currency,
      items: providerPackage.items,
      isActive: providerPackage.isActive,
      createdAt: providerPackage.createdAt,
      updatedAt: providerPackage.updatedAt,
    };
  }

  static toFavoriteResponse(favorite: FavoriteWithProvider) {
    return {
      id: favorite.id,
      userId: favorite.userId,
      providerId: favorite.providerId,
      provider: this.toProviderResponse(favorite.provider),
      createdAt: favorite.createdAt,
    };
  }

  static toReviewResponse(review: ReviewWithUser) {
    return {
      id: review.id,
      userId: review.userId,
      user: toReviewIdentity(review.user),
      providerId: review.providerId,
      rating: review.rating,
      comment: review.comment,
      status: review.status,
      // B-09: the provider's reply, once published.
      reply: publicReviewReply(review),
      createdAt: review.createdAt,
      updatedAt: review.updatedAt,
    };
  }

  static toQuoteResponse(quote: QuoteWithRelations, visibility: QuoteVisibility) {
    return {
      id: quote.id,
      userId: quote.userId,
      weddingPlanId: quote.weddingPlanId,
      weddingPlan: quote.weddingPlan ?? null,
      providerId: quote.providerId,
      provider: this.toProviderSummary(quote.provider),
      serviceId: quote.serviceId,
      service: quote.service
        ? {
            id: quote.service.id,
            title: quote.service.title,
            category: this.toCategoryResponse(quote.service.category),
          }
        : null,
      eventDate: quote.eventDate,
      location: weddingLocationResponse(quote.location),
      cityId: quote.cityId,
      city: quote.city ? this.toCityResponse(quote.city) : null,
      guestCount: quote.guestCount,
      contactName: quote.contactName,
      contactPhone: visibility.contact ? quote.contactPhone : null,
      contactNormalizedPhone: visibility.contact
        ? quote.contactNormalizedPhone
        : null,
      message: quote.message,
      budgetMin: visibility.budget
        ? (quote.budgetMin?.toString() ?? null)
        : null,
      budgetMax: visibility.budget
        ? (quote.budgetMax?.toString() ?? null)
        : null,
      shareBudget: quote.shareBudget, // B-08: shown to the provider
      shareContact: quote.shareContact,
      status: quote.status,
      lifecycleStatus: quoteLifecycleStatus(quote.status),
      offers:
        quote.offers?.map((offer) =>
          this.toQuoteOfferResponse(offer, visibility.budget),
        ) ?? [],
      acceptedPlanProvider:
        quote.providerLinks?.find(
          (link) => link.status === PlanProviderLinkStatus.ACTIVE,
        ) ?? null,
      costSuggestion: this.quoteCostSuggestion(quote, visibility.budget),
      booking: quote.booking ? toBookingResponse(quote.booking) : null,
      acceptedAt: quote.acceptedAt,
      rejectedAt: quote.rejectedAt,
      // B-05: why the provider declined, and his words.
      declineReason: quote.declineReason ?? null,
      declineMessage: quote.declineMessage ?? null,
      cancelledAt: quote.cancelledAt,
      expiresAt: quote.expiresAt, // B-04: the answer deadline
      expiredAt: quote.expiredAt,
      createdAt: quote.createdAt,
      updatedAt: quote.updatedAt,
    };
  }

  static toQuoteOfferResponse(offer: QuoteOffer, showFinancials: boolean) {
    const isExpired = isQuoteOfferExpired(offer);
    return {
      id: offer.id,
      quoteRequestId: offer.quoteRequestId,
      providerId: offer.providerId,
      title: offer.title,
      message: offer.message,
      amount: showFinancials ? (offer.amount?.toString() ?? null) : null,
      currency: showFinancials ? offer.currency : null,
      validUntil: offer.validUntil,
      status: offer.status,
      isExpired,
      isActionable: offer.status === QuoteOfferStatus.PENDING && !isExpired,
      // B-06 version and «ايش تغيّر», B-03 withdrawal.
      ...quoteOfferVersionView(offer, showFinancials),
      createdAt: offer.createdAt,
      updatedAt: offer.updatedAt,
    };
  }

  private static quoteCostSuggestion(quote: QuoteWithRelations, showFinancials: boolean) {
    const acceptedOffer = showFinancials
      ? quote.offers?.find(
          (offer) => offer.status === QuoteOfferStatus.ACCEPTED,
        )
      : null;
    const isAccepted = quote.status === QuoteRequestStatus.ACCEPTED;
    const costId = acceptedOffer?.weddingCosts[0]?.id ?? null;
    const hasCost = costId !== null;
    return {
      providerId: quote.providerId,
      providerName: quote.provider.businessName,
      category:
        quote.service?.category.nameAr ??
        quote.provider.primaryCategory?.nameAr ??
        null,
      // G40: the category acceptance files the offer by; the phone finds
      // the money item whose `providerCategoryIds` hold it.
      categoryId:
        quote.service?.category.id ?? quote.provider.primaryCategory?.id ?? null,
      quotedAmount: acceptedOffer?.amount?.toString() ?? null,
      currency: acceptedOffer?.currency ?? null,
      suggestedAction:
        showFinancials && isAccepted && hasCost ? "VIEW_COST" : "NONE",
      availableActions:
        showFinancials && isAccepted && hasCost ? ["VIEW_COST"] : [],
      quoteOfferId: acceptedOffer?.id ?? null,
      costId,
      automaticCostCreated: hasCost,
    };
  }
}
