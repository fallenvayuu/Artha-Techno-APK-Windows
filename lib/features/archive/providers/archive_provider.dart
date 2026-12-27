import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/archive_dao.dart';
import '../../../core/database/database_provider.dart';
import '../models/archive_models.dart';

/// Filter status di menu Arsip Lama (khusus Windows).
enum ArchiveStatusFilter {
  semua('Semua'),
  dikerjakan('Dikerjakan'),
  selesai('Selesai'),
  diambil('Diambil'),
  cancel('Cancel');

  const ArchiveStatusFilter(this.label);
  final String label;

  LegacyServiceStatus? get status {
    switch (this) {
      case ArchiveStatusFilter.semua:
        return null;
      case ArchiveStatusFilter.dikerjakan:
        return LegacyServiceStatus.dikerjakan;
      case ArchiveStatusFilter.selesai:
        return LegacyServiceStatus.selesai;
      case ArchiveStatusFilter.diambil:
        return LegacyServiceStatus.diambil;
      case ArchiveStatusFilter.cancel:
        return LegacyServiceStatus.cancel;
    }
  }
}

final archiveDaoProvider = Provider<ArchiveDao>((ref) {
  return ArchiveDao(ref.watch(appDatabaseProvider));
});

final archiveSearchQueryProvider = StateProvider<String>((ref) => '');
final archiveStatusFilterProvider =
    StateProvider<ArchiveStatusFilter>((ref) => ArchiveStatusFilter.semua);

final allArchiveServicesProvider = StreamProvider<List<ArchiveService>>((ref) {
  return ref.watch(archiveDaoProvider).watchAllServices();
});

final archiveItemsByServiceProvider =
    StreamProvider.family<List<ArchiveServiceItem>, String>((ref, serviceCode) {
  return ref.watch(archiveDaoProvider).watchItemsForService(serviceCode);
});
