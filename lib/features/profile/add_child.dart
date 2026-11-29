import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/data_providers.dart';

/// Buka layar tambah anak, lalu muat ulang daftar anak begitu kembali.
/// Layar tambah anak lama tidak memakai provider, jadi tanpa ini anak baru
/// baru muncul setelah ditarik ulang.
Future<void> openAddChild(BuildContext context, WidgetRef ref) async {
  await context.push('/identify?mode=add');
  ref
    ..invalidate(childrenProvider)
    ..invalidate(missionProgressProvider);
}
