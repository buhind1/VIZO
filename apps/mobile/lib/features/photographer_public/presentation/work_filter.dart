import 'package:vizo_core/vizo_core.dart';

/// What the work page shows: everything, photos only or clips only.
enum WorkFilter {
  all,
  photos,
  clips;

  static WorkFilter parse(String? name) =>
      values.where((f) => f.name == name).firstOrNull ?? all;

  List<PortfolioItem> apply(List<PortfolioItem> items) => [
        for (final i in items)
          if (this == all || i.isVideo == (this == clips)) i,
      ];
}
