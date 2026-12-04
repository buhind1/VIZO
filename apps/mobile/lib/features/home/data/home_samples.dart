import 'package:vizo_core/vizo_core.dart';

/// SAMPLE CONTENT for the home screen until real photographers, offers and
/// reviews exist (Phases 1–5). Names are fictional; nothing here is a real
/// business, price or promotion.

class SampleOffer {
  const SampleOffer({
    required this.title,
    required this.subtitle,
    required this.categoryIcon,
    required this.style,
  });

  final LocalizedText title;
  final LocalizedText subtitle;
  final String categoryIcon;

  /// 0 = orange, 1 = charcoal, 2 = peach.
  final int style;
}

class SamplePhotographer {
  const SamplePhotographer({
    required this.name,
    required this.specialty,
    required this.emirate,
    required this.categoryIcon,
    required this.rating,
    required this.reviews,
    required this.instantBooking,
  });

  final LocalizedText name;
  final LocalizedText specialty;
  final LocalizedText emirate;
  final String categoryIcon;
  final double rating;
  final int reviews;
  final bool instantBooking;
}

const sampleOffers = <SampleOffer>[
  SampleOffer(
    title: LocalizedText(ar: 'خصم 20٪ على جلسات المواليد', en: '20% off newborn sessions'),
    subtitle: LocalizedText(ar: 'لفترة محدودة مع مصورين مختارين', en: 'Limited time, selected photographers'),
    categoryIcon: 'child_care',
    style: 0,
  ),
  SampleOffer(
    title: LocalizedText(ar: 'باقة العرس الكاملة', en: 'The complete wedding package'),
    subtitle: LocalizedText(ar: 'تصوير وفيديو وألبوم فاخر', en: 'Photos, video and a premium album'),
    categoryIcon: 'ring',
    style: 1,
  ),
  SampleOffer(
    title: LocalizedText(ar: 'صوّر منتجاتك باحتراف', en: 'Professional product shots'),
    subtitle: LocalizedText(ar: 'تسليم خلال 48 ساعة', en: 'Delivered within 48 hours'),
    categoryIcon: 'inventory_2',
    style: 2,
  ),
];

const samplePhotographers = <SamplePhotographer>[
  SamplePhotographer(
    name: LocalizedText(ar: 'استوديو لمعة', en: 'Lamaa Studio'),
    specialty: LocalizedText(ar: 'أعراس', en: 'Weddings'),
    emirate: LocalizedText(ar: 'دبي', en: 'Dubai'),
    categoryIcon: 'ring',
    rating: 4.9,
    reviews: 128,
    instantBooking: false,
  ),
  SamplePhotographer(
    name: LocalizedText(ar: 'عدسة سارة', en: "Sara's Lens"),
    specialty: LocalizedText(ar: 'أطفال وعائلات', en: 'Kids & families'),
    emirate: LocalizedText(ar: 'الشارقة', en: 'Sharjah'),
    categoryIcon: 'child_care',
    rating: 5.0,
    reviews: 64,
    instantBooking: true,
  ),
  SamplePhotographer(
    name: LocalizedText(ar: 'ضوء الصحراء', en: 'Desert Light'),
    specialty: LocalizedText(ar: 'جلسات شخصية', en: 'Portraits'),
    emirate: LocalizedText(ar: 'أبوظبي', en: 'Abu Dhabi'),
    categoryIcon: 'portrait',
    rating: 4.8,
    reviews: 91,
    instantBooking: true,
  ),
  SamplePhotographer(
    name: LocalizedText(ar: 'فريم للمنتجات', en: 'Frame Product Studio'),
    specialty: LocalizedText(ar: 'منتجات ومطاعم', en: 'Products & food'),
    emirate: LocalizedText(ar: 'دبي', en: 'Dubai'),
    categoryIcon: 'restaurant',
    rating: 4.7,
    reviews: 45,
    instantBooking: true,
  ),
];
