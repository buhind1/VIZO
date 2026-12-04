import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vizo_core/vizo_core.dart';

import '../../../core/providers.dart';

/// The seven emirates, as seeded in `public.emirates`.
const sampleEmirates = <Emirate>[
  Emirate(code: 'AUH', name: LocalizedText(ar: 'أبوظبي', en: 'Abu Dhabi'), sortOrder: 1),
  Emirate(code: 'DXB', name: LocalizedText(ar: 'دبي', en: 'Dubai'), sortOrder: 2),
  Emirate(code: 'SHJ', name: LocalizedText(ar: 'الشارقة', en: 'Sharjah'), sortOrder: 3),
  Emirate(code: 'AJM', name: LocalizedText(ar: 'عجمان', en: 'Ajman'), sortOrder: 4),
  Emirate(code: 'UAQ', name: LocalizedText(ar: 'أم القيوين', en: 'Umm Al Quwain'), sortOrder: 5),
  Emirate(code: 'RAK', name: LocalizedText(ar: 'رأس الخيمة', en: 'Ras Al Khaimah'), sortOrder: 6),
  Emirate(code: 'FUJ', name: LocalizedText(ar: 'الفجيرة', en: 'Fujairah'), sortOrder: 7),
];

final emiratesProvider = FutureProvider<List<Emirate>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return sampleEmirates;
  final rows = await client
      .from('emirates')
      .select('code, name_ar, name_en, sort_order')
      .order('sort_order', ascending: true);
  return rows.map(Emirate.fromJson).toList(growable: false);
});
