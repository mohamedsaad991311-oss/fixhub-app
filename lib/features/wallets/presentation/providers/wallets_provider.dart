import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../../data/wallet_service.dart';

final walletServiceProvider = Provider<WalletService>((ref) => WalletService());

class WalletsState {
  final List<WalletAccount> accounts;
  final List<WalletTransactionItem> transactions;
  final String filter;
  final String query;
  final bool isLoading;
  final String? error;

  const WalletsState({
    this.accounts = const [],
    this.transactions = const [],
    this.filter = 'all',
    this.query = '',
    this.isLoading = true,
    this.error,
  });

  WalletsState copyWith({
    List<WalletAccount>? accounts,
    List<WalletTransactionItem>? transactions,
    String? filter,
    String? query,
    bool? isLoading,
    String? error,
  }) =>
      WalletsState(
        accounts: accounts ?? this.accounts,
        transactions: transactions ?? this.transactions,
        filter: filter ?? this.filter,
        query: query ?? this.query,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );

  List<WalletAccount> get walletAccounts => accounts
      .where((a) =>
          !a.isCashDrawer &&
          a.accountType != 'pos_machine' &&
          a.provider != 'fawry_pos')
      .toList();

  WalletAccount? get cashDrawer =>
      accounts.where((a) => a.isCashDrawer).firstOrNull;

  List<WalletAccount> get filteredAccounts => walletAccounts.where((a) {
        if (filter == 'near_limit' && !a.isNearLimit) return false;
        if (filter != 'all' && filter != 'near_limit' && a.provider != filter) {
          return false;
        }
        if (query.isNotEmpty) {
          final q = query.toLowerCase();
          return a.name.toLowerCase().contains(q) ||
              (a.accountNumber?.contains(q) ?? false) ||
              (a.ownerName?.toLowerCase().contains(q) ?? false);
        }
        return true;
      }).toList();

  double get totalWalletsBalance => walletAccounts
      .where((a) => a.provider != 'instapay')
      .fold(0.0, (s, a) => s + a.currentBalance);

  double get totalInstapayBalance => walletAccounts
      .where((a) => a.provider == 'instapay')
      .fold(0.0, (s, a) => s + a.currentBalance);

  double get todayCommissionProfit {
    final now = DateTime.now();
    return transactions
        .where((t) =>
            t.createdAt.year == now.year &&
            t.createdAt.month == now.month &&
            t.createdAt.day == now.day)
        .fold(0.0, (s, t) => s + (t.shopCommission - t.providerFee));
  }

  int get nearLimitCount => walletAccounts.where((a) => a.isNearLimit).length;
}

class WalletsNotifier extends StateNotifier<WalletsState> {
  final WalletService _svc;

  WalletsNotifier(this._svc) : super(const WalletsState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final accs = await _svc.getAccounts();
      final txs = await _svc.getRecentTransactions();
      state =
          state.copyWith(accounts: accs, transactions: txs, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setFilter(String f) => state = state.copyWith(filter: f);
  void setQuery(String q) => state = state.copyWith(query: q);
}

final walletsProvider =
    StateNotifierProvider<WalletsNotifier, WalletsState>((ref) {
  return WalletsNotifier(ref.watch(walletServiceProvider));
});
