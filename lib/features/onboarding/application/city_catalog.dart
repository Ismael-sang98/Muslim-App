import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/city_catalog_repository.dart';
import '../domain/city_catalog.dart';

/// Every province of the catalog, loaded once (docs/01 M4 rule 6).
final provincesProvider = FutureProvider<List<Province>>(
  (ref) => ref.watch(cityCatalogRepositoryProvider).loadProvinces(),
);
