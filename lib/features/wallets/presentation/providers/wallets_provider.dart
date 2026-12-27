import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../../data/wallet_service.dart';

final walletServiceProvider = Provider<WalletService>((ref) => WalletService());

enum WalletsViewMode { list, grid, table }

class WalletsState {
  final List<WalletAccount> accounts;
  final List<WalletTransactionItem> transactions;
  final String filter;
  final String query;
  final Set<String> pinnedIds;
  final WalletsViewMode viewMode;
  final bool isLoading;
  final String? error;

  const WalletsState({
    this.accounts = const [],
    this.transactions = const [],
    this.filter = 'all',
    this.query = '',
    this.pinnedIds = const {},
    this.viewMode = WalletsViewMode.list,
    this.isLoading = true,
    this.error,
  });

  WalletsState copyWith({
    List<WalletAccount>? accounts,
    List<WalletTransactionItem>? transactions,
    String? filter,
    String? query,
    Set<String>? pinnedIds,
    WalletsViewMode? viewMode,
    bool? isLoading,
    String? error,
  }) =>
      WalletsState(
        accounts: accounts ?? this.accounts,
        transactions: transactions ?? this.transactions,
        filter: filter ?? this.filter,
        query: query ?? this.query,
        pinnedIds: pinnedIds ?? this.pinnedIds,
        viewMode: viewMode ?? this.viewMode,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );

  bool isPinned(String id) => pinnedIds.contains(id);

  List<WalletAccount> get walletAccounts => accounts
      .where((a) =>
          !a.isCashDrawer &&
          a.accountType != 'pos_machine' &&
          a.provider != 'fawry_pos')
      .toList();

  WalletAccount? get cashDrawer =>
      accounts.where((a) => a.isCashDrawer).firstOrNull;

  List<WalletAccount> get filteredAccounts {
    final list = walletAccounts.where((a) {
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

    // المحافظ المثبتة تظهر في الأول دائماً
    list.sort((a, b) {
      final aPin = pinnedIds.contains(a.id) ? 0 : 1;
      final bPin = pinnedIds.contains(b.id) ? 0 : 1;
      return aPin.compareTo(bPin);
    });
    return list;
  }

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
    List<WalletAccount> accs = [];
    List<WalletTransactionItem> txs = [];
    String? err;

    try {
      accs = await _svc.getAccounts();
    } catch (e) {
      err = 'Accounts error: $e';
    }

    try {
      txs = await _svc.getRecentTransactions();
    } catch (e) {
      err = err == null
          ? 'Transactions error: $e'
          : '$err\nTransactions error: $e';
    }

    state = state.copyWith(
      accounts: accs,
      transactions: txs,
      isLoading: false,
      error: err,
    );
  }

  void setFilter(String f) => state = state.copyWith(filter: f);
  void setQuery(String q) => state = state.copyWith(query: q);
  void setViewMode(WalletsViewMode mode) =>
      state = state.copyWith(viewMode: mode);

  void togglePin(String id) {
    final updated = Set<String>.from(state.pinnedIds);
    if (updated.contains(id)) {
      updated.remove(id);
    } else {
      updated.add(id);
    }
    state = state.copyWith(pinnedIds: updated);
  }
}

final walletsProvider =
    StateNotifierProvider<WalletsNotifier, WalletsState>((ref) {
  return WalletsNotifier(ref.watch(walletServiceProvider));
});