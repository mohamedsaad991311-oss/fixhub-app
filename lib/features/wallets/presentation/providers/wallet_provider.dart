import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/wallet_line.dart';
import '../../data/repositories/wallet_repository.dart';

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository(Supabase.instance.client);
});

final walletLinesProvider = FutureProvider<List<WalletLine>>((ref) async {
  return ref.watch(walletRepositoryProvider).getLines();
});
