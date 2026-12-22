import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models/transaction.dart';
import 'models/budget.dart';
import 'models/category.dart';
import 'auth_gate.dart';
import 'pages/notifications_page.dart';
import 'firebase_options.dart';
import 'services/exchange_rate_service.dart';
import 'services/notification_service.dart';
import 'state/currency_provider.dart';
import 'state/finance_provider.dart';
import 'state/settings_provider.dart';
import 'storage/local_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeDateFormatting('id_ID');

  final preferences = await SharedPreferences.getInstance();
  runApp(
    AuthGate(
      builder: (db, uid) =>
          KasKuApp(key: ValueKey(uid), database: db, preferences: preferences),
    ),
  );
}

ThemeData kasKuTheme(Brightness brightness, {String? fontFamily}) {
  final dark = brightness == Brightness.dark;
  const teal = Color(0xFF087F8C);
  final background = dark ? const Color(0xFF151C20) : const Color(0xFFF4F5F2);
  final surface = dark ? const Color(0xFF20292E) : Colors.white;
  final outline = dark ? const Color(0xFF354248) : const Color(0xFFDEE3DF);
  final scheme = ColorScheme.fromSeed(seedColor: teal, brightness: brightness)
      .copyWith(
        surface: surface,
        surfaceContainerLowest: background,
        surfaceContainerLow: dark
            ? const Color(0xFF14242A)
            : const Color(0xFFF7F8F5),
        surfaceContainer: dark
            ? const Color(0xFF20343A)
            : const Color(0xFFDEEFEA),
        surfaceContainerHigh: dark
            ? const Color(0xFF294149)
            : const Color(0xFFD2E9E2),
        primary: dark ? const Color(0xFF76DFCA) : teal,
        onPrimary: dark ? const Color(0xFF00382F) : Colors.white,
        secondary: dark ? const Color(0xFFE8BA72) : const Color(0xFF96601C),
        onSecondary: dark ? const Color(0xFF382300) : Colors.white,
        onSurface: dark ? const Color(0xFFE7F3F1) : const Color(0xFF172E30),
        onSurfaceVariant: dark
            ? const Color(0xFFA7BFC3)
            : const Color(0xFF48635F),
        outline: dark ? const Color(0xFF668187) : const Color(0xFF78928C),
      );
  return ThemeData(
    fontFamily: fontFamily,
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: outline),
      ),
    ),
    navigationDrawerTheme: NavigationDrawerThemeData(
      backgroundColor: surface,
      indicatorColor: dark ? const Color(0xFF294B49) : const Color(0xFFCDEBE1),
    ),
  );
}

class KasKuApp extends StatelessWidget {
  const KasKuApp({
    super.key,
    required this.database,
    required this.preferences,
  });

  final LocalDatabase database;
  final SharedPreferences preferences;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => FinanceProvider(database)),
        ChangeNotifierProvider(create: (_) => SettingsProvider(preferences)),
        ChangeNotifierProvider<NotificationService>(
          lazy: false,
          create: (_) => NotificationService()..start(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              CurrencyProvider(ExchangeRateService(preferences: preferences)),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) => MaterialApp(
          title: 'KasKu',
          debugShowCheckedModeBanner: false,
          theme: kasKuTheme(Brightness.light),
          darkTheme: kasKuTheme(Brightness.dark),
          themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: const CloudHome(child: MainNavigation()),
        ),
      ),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  static const _titles = ['KasKu', 'Transaksi', 'Anggaran', 'Laporan'];
  static const _labels = ['Beranda', 'Transaksi', 'Anggaran', 'Laporan'];
  static const _icons = [
    Icons.home_outlined,
    Icons.receipt_long_outlined,
    Icons.savings_outlined,
    Icons.pie_chart_outline_rounded,
  ];

  List<Widget> get _pages => [
    HomePage(
      onOpenReports: () => setState(() => _selectedIndex = 3),
      onOpenBudgets: () => setState(() => _selectedIndex = 2),
    ),
    const TransactionsPage(),
    const BudgetsPage(),
    const ReportsPage(),
  ];

  Future<void> _openAddTransaction() async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const AddTransactionPage()));
  }

  Future<void> _openAddBudget() async {
    await showDialog<void>(
      context: context,
      builder: (_) => const BudgetFormDialog(),
    );
  }

  void _openPage(Widget page) {
    Navigator.of(context).pop();
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Buka menu',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: -.3,
          ),
        ),
      ),
      drawer: NavigationDrawer(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          Navigator.of(context).pop();
          setState(() => _selectedIndex = index);
        },
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 16, 20),
            child: Text(
              'KasKu',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          for (var i = 0; i < _labels.length; i++)
            NavigationDrawerDestination(
              icon: Icon(_icons[i]),
              label: Text(_labels[i]),
            ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Divider(),
          ),
          const AccountTile(),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Pemberitahuan'),
            onTap: () => _openPage(const NotificationsPage()),
          ),
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Kategori'),
            onTap: () => _openPage(const CategoriesPage()),
          ),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Cadangan data'),
            onTap: () => _openPage(const BackupPage()),
          ),
          ListTile(
            leading: const Icon(Icons.currency_exchange_rounded),
            title: const Text('Kurs mata uang'),
            onTap: () => _openPage(const ExchangeRatesPage()),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Pengaturan'),
            onTap: () => _openPage(const SettingsPage()),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Tema gelap'),
            value: settings.darkMode,
            onChanged: settings.setDarkMode,
          ),
        ],
      ),
      body: SafeArea(child: _pages[_selectedIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: [
          for (var i = 0; i < _labels.length; i++)
            NavigationDestination(icon: Icon(_icons[i]), label: _labels[i]),
        ],
      ),
      floatingActionButton: _selectedIndex < 3
          ? FloatingActionButton.extended(
              onPressed: _selectedIndex == 2
                  ? _openAddBudget
                  : _openAddTransaction,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                _selectedIndex == 2 ? 'Tambah anggaran' : 'Catat transaksi',
              ),
            )
          : null,
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({
    required this.balance,
    required this.income,
    required this.expense,
  });
  final String balance;
  final String income;
  final String expense;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFF086B63),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saldo bersih',
            style: TextStyle(color: Color(0xFFDFF5EF), fontSize: 14),
          ),
          const SizedBox(height: 5),
          Text(
            balance,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: Colors.white24),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeroAmount(
                  label: 'Pemasukan',
                  amount: income,
                  icon: Icons.south_west_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeroAmount(
                  label: 'Pengeluaran',
                  amount: expense,
                  icon: Icons.north_east_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _HeroAmount extends StatelessWidget {
  const _HeroAmount({
    required this.label,
    required this.amount,
    required this.icon,
  });
  final String label;
  final String amount;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: const Color(0xFFBEEBDD)),
      const SizedBox(width: 6),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Color(0xFFDFF5EF), fontSize: 12),
            ),
            const SizedBox(height: 3),
            Text(
              amount,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onOpenReports,
    required this.onOpenBudgets,
  });
  final VoidCallback onOpenReports;
  final VoidCallback onOpenBudgets;

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final money = _moneyFormatter(settings.baseCurrency);
    final monthLabel = DateFormat('MMM yyyy', 'id_ID').format(finance.month);
    final categoryTotals = finance.expensesByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final categoryNames = {
      for (final category in finance.categories) category.id: category.name,
    };
    final budgets = finance.budgets.toList()
      ..sort((a, b) {
        final totals = finance.expensesByCategory;
        final aRatio = a.limitMinor <= 0
            ? 0.0
            : (totals[categoryNames[a.categoryId]] ?? 0) / a.limitMinor;
        final bRatio = b.limitMinor <= 0
            ? 0.0
            : (totals[categoryNames[b.categoryId]] ?? 0) / b.limitMinor;
        return bRatio.compareTo(aRatio);
      });
    final topBudget = budgets.isEmpty ? null : budgets.first;
    final budgetName = topBudget == null
        ? null
        : categoryNames[topBudget.categoryId];
    final spent = finance.expensesByCategory[budgetName] ?? 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Keuanganmu',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.5,
                ),
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
              ),
              onPressed: () async {
                final selected = await showDatePicker(
                  context: context,
                  initialDate: finance.month,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 366)),
                  helpText: 'Pilih bulan',
                );
                if (selected != null && context.mounted) {
                  await context.read<FinanceProvider>().loadMonth(selected);
                }
              },
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
              label: Text(monthLabel),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _BalanceHero(
          balance: money.format(finance.balance),
          income: money.format(finance.incomeTotal),
          expense: money.format(finance.expenseTotal),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Anggaran bulanan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onOpenBudgets,
                      child: Text(finance.budgets.isEmpty ? 'Atur' : 'Kelola'),
                    ),
                  ],
                ),
                Text(
                  finance.budgets.isEmpty
                      ? 'Tetapkan batas per kategori untuk memantau pengeluaran.'
                      : '$budgetName · ${money.format(spent)} dari ${money.format(topBudget!.limitMinor)}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                if (topBudget != null) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: topBudget.limitMinor <= 0
                        ? 0
                        : (spent / topBudget.limitMinor).clamp(0.0, 1.0),
                    color: spent > topBudget.limitMinor
                        ? const Color(0xFFB94242)
                        : Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(8),
                    minHeight: 8,
                  ),
                  if (spent > topBudget.limitMinor)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Melewati batas anggaran',
                        style: TextStyle(color: Color(0xFFB94242)),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Pengeluaran',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(
              onPressed: onOpenReports,
              child: const Text('Lihat laporan'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (finance.isLoading)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (categoryTotals.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Belum ada pengeluaran bulan ini.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          ...categoryTotals.map(
            (entry) => _CategoryRow(
              icon: _categoryIcon(entry.key),
              color: _categoryColor(entry.key),
              title: entry.key,
              amount: money.format(entry.value),
              percent: finance.expenseTotal == 0
                  ? 0
                  : entry.value / finance.expenseTotal,
            ),
          ),
        const SizedBox(height: 20),
        const Text(
          'Aktivitas terakhir',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        if (finance.transactions.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Transaksi yang kamu catat akan muncul di sini.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          ...finance.transactions
              .take(5)
              .map(
                (item) => _transactionTile(
                  item,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => AddTransactionPage(transaction: item),
                    ),
                  ),
                ),
              ),
      ],
    );
  }
}

NumberFormat _moneyFormatter(String currency, {int decimalDigits = 0}) =>
    NumberFormat.currency(
      locale: 'id_ID',
      name: currency,
      symbol: currency == 'IDR' ? 'Rp ' : '$currency ',
      decimalDigits: decimalDigits,
    );

IconData _categoryIcon(String name) => switch (name) {
  'Makan & minum' => Icons.restaurant_rounded,
  'Transportasi' => Icons.directions_bus_rounded,
  'Tempat tinggal' => Icons.home_rounded,
  'Kuliah' => Icons.menu_book_rounded,
  'Uang bulanan' => Icons.account_balance_wallet_rounded,
  _ => Icons.category_outlined,
};

Color _categoryColor(String name) => switch (name) {
  'Makan & minum' => const Color(0xFFE99455),
  'Transportasi' => const Color(0xFF6089C9),
  'Tempat tinggal' => const Color(0xFF8B72B6),
  'Kuliah' => const Color(0xFF55A487),
  'Kesehatan' => const Color(0xFFC66E81),
  _ => const Color(0xFF65736A),
};

Widget _transactionTile(
  TransactionRecord item, {
  VoidCallback? onTap,
}) => _TransactionTile(
  icon: _categoryIcon(item.categoryName),
  color: _categoryColor(item.categoryName),
  title: item.note.isEmpty ? item.categoryName : item.note,
  subtitle:
      '${DateFormat('d MMM', 'id_ID').format(item.transactionDate)} · ${item.categoryName}${item.syncStatus == 'pending' ? ' · Lokal' : ''}',
  amount:
      '${item.isIncome ? '+' : '-'} ${_moneyFormatter(item.currencyCode, decimalDigits: _currencyDigits(item.currencyCode)).format(item.amountMinor / _minorUnit(item.currencyCode))}',
  income: item.isIncome,
  onTap: onTap,
);

int _currencyDigits(String currency) =>
    const {'IDR', 'JPY', 'KRW', 'VND'}.contains(currency) ? 0 : 2;
int _minorUnit(String currency) => _currencyDigits(currency) == 0 ? 1 : 100;

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.amount,
    required this.percent,
    this.subtitle,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String amount;
  final double percent;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Icon(icon, color: color, size: 19),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    amount,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF69716B),
                  ),
                ),
              ],
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(3)),
                child: LinearProgressIndicator(
                  value: percent,
                  minHeight: 4,
                  color: color,
                  backgroundColor: const Color(0xFFEAECE8),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.amount,
    this.income = false,
    this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String amount;
  final bool income;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 2),
    leading: Icon(icon, color: color, size: 21),
    title: Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
    ),
    subtitle: Text(
      subtitle,
      style: TextStyle(
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
    trailing: Text(
      amount,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 12,
        color: income
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurface,
      ),
    ),
    onTap: onTap,
  );
}

Future<bool> _confirmDelete(BuildContext context, String message) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(message),
        content: const Text('Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    ) ??
    false;

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});
  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  String _query = '';
  int? _category;
  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final title = DateFormat('MMMM yyyy', 'id_ID').format(finance.month);
    final filtered = finance.transactions.where((item) {
      final query = _query.trim().toLowerCase();
      return (_category == null || item.categoryId == _category) &&
          (query.isEmpty ||
              item.note.toLowerCase().contains(query) ||
              item.categoryName.toLowerCase().contains(query));
    }).toList();
    final groups = <DateTime, List<TransactionRecord>>{};
    for (final item in filtered) {
      final date = item.transactionDate;
      final day = DateTime(date.year, date.month, date.day);
      groups.putIfAbsent(day, () => []).add(item);
    }
    final money = _moneyFormatter('IDR');
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Bulan sebelumnya',
              onPressed: () => finance.loadMonth(
                DateTime(finance.month.year, finance.month.month - 1),
              ),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            IconButton(
              tooltip: 'Bulan berikutnya',
              onPressed: () => finance.loadMonth(
                DateTime(finance.month.year, finance.month.month + 1),
              ),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Cari catatan atau kategori',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<int>(
          initialValue: _category ?? 0,
          decoration: const InputDecoration(
            labelText: 'Kategori',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem(value: 0, child: Text('Semua kategori')),
            ...finance.categories.map(
              (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
            ),
          ],
          onChanged: (value) =>
              setState(() => _category = value == 0 ? null : value),
        ),
        const SizedBox(height: 12),
        if (finance.isLoading)
          const Center(child: CircularProgressIndicator())
        else if (finance.error != null)
          Text(finance.error!, style: const TextStyle(color: Colors.red))
        else if (filtered.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: Text('Tidak ada transaksi yang cocok.')),
          )
        else
          for (final group in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      DateFormat('EEEE, d MMM', 'id_ID').format(group.key),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    'Keluar ${money.format(group.value.where((item) => !item.isIncome).fold<int>(0, (sum, item) => sum + (item.baseAmountMinor ?? item.amountMinor)))}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            for (final item in group.value)
              Dismissible(
                key: ValueKey(item.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: Colors.red.shade100,
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red,
                  ),
                ),
                confirmDismiss: (_) =>
                    _confirmDelete(context, "Hapus transaksi ini?"),
                onDismissed: (_) =>
                    context.read<FinanceProvider>().deleteTransaction(item.id!),
                child: _transactionTile(
                  item,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => AddTransactionPage(transaction: item),
                    ),
                  ),
                ),
              ),
          ],
      ],
    );
  }
}

class BudgetsPage extends StatelessWidget {
  const BudgetsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final monthLabel = DateFormat('MMMM yyyy', 'id_ID').format(finance.month);
    final categoryNames = {
      for (final category in finance.categories) category.id: category.name,
    };
    final actualByCategory = finance.expensesByCategory;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                monthLabel,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Bulan sebelumnya',
              onPressed: () => finance.loadMonth(
                DateTime(finance.month.year, finance.month.month - 1),
              ),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            IconButton(
              tooltip: 'Bulan berikutnya',
              onPressed: () => finance.loadMonth(
                DateTime(finance.month.year, finance.month.month + 1),
              ),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Realisasi dihitung dari transaksi pada bulan yang dipilih.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        if (finance.isLoading)
          const Center(child: CircularProgressIndicator())
        else if (finance.budgets.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.savings_outlined,
                    color: Theme.of(context).colorScheme.primary,
                    size: 30,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada anggaran',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Mulai dengan batas untuk kategori seperti makan atau transportasi.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => const BudgetFormDialog(),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Buat batas pertama'),
                  ),
                ],
              ),
            ),
          )
        else
          ...finance.budgets.map((budget) {
            final name = categoryNames[budget.categoryId] ?? 'Kategori';
            final spent = actualByCategory[name] ?? 0;
            return _BudgetRow(
              key: ValueKey(budget.id),
              title: name,
              spent: spent,
              limit: budget.limitMinor,
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => BudgetFormDialog(budget: budget),
              ),
              onDelete: () async {
                if (await _confirmDelete(context, "Hapus anggaran ini?") &&
                    context.mounted) {
                  await finance.deleteBudget(budget.id!);
                }
              },
            );
          }),
        if (finance.budgets.isNotEmpty &&
            actualByCategory.keys.any(
              (name) => !finance.budgets.any(
                (budget) => categoryNames[budget.categoryId] == name,
              ),
            ))
          Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(
              'Ada transaksi pada kategori yang belum diberi batas anggaran.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    super.key,
    required this.title,
    required this.spent,
    required this.limit,
    required this.onTap,
    required this.onDelete,
  });

  final String title;
  final int spent;
  final int limit;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final exceeded = spent > limit;
    final progress = limit == 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0);
    final color = exceeded ? const Color(0xFFB94242) : _categoryColor(title);
    final money = _moneyFormatter('IDR');
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (exceeded)
                    const Chip(
                      label: Text('Melewati batas'),
                      visualDensity: VisualDensity.compact,
                    ),
                  IconButton(
                    tooltip: 'Hapus anggaran',
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                color: color,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
              ),
              const SizedBox(height: 8),
              Text(
                '${money.format(spent)} dari ${money.format(limit)}',
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (!exceeded)
                Text(
                  'Sisa ${money.format(limit - spent)}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontSize: 12,
                  ),
                ),
              if (exceeded)
                Text(
                  'Melebihi ${money.format(spent - limit)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB94242),
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class BudgetFormDialog extends StatefulWidget {
  const BudgetFormDialog({super.key, this.budget});

  final BudgetRecord? budget;

  @override
  State<BudgetFormDialog> createState() => _BudgetFormDialogState();
}

class _BudgetFormDialogState extends State<BudgetFormDialog> {
  late final TextEditingController _limitController;
  int? _categoryId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _limitController = TextEditingController(
      text: widget.budget?.limitMinor.toString() ?? '',
    );
    _categoryId = widget.budget?.categoryId;
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  Future<void> _save(List<CategoryRecord> categories) async {
    final limit = int.tryParse(
      _limitController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (limit == null || limit <= 0 || categories.isEmpty) {
      setState(
        () => _error = categories.isEmpty
            ? 'Kategori belum tersedia.'
            : 'Masukkan batas anggaran yang lebih besar dari nol.',
      );
      return;
    }
    final categoryId = _categoryId ?? categories.first.id;
    final finance = context.read<FinanceProvider>();
    final month = finance.month;
    await finance.saveBudget(
      BudgetRecord(
        id: widget.budget?.id,
        monthKey:
            '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}',
        categoryId: categoryId,
        limitMinor: limit,
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final categories = context
        .watch<FinanceProvider>()
        .categories
        .where((category) => category.type == 'expense')
        .toList();
    final selected = categories.any((item) => item.id == _categoryId)
        ? _categoryId
        : (categories.isEmpty ? null : categories.first.id);
    return AlertDialog(
      title: Text(widget.budget == null ? 'Atur anggaran' : 'Edit anggaran'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<int>(
            key: ValueKey('budget-category-$selected'),
            initialValue: selected,
            onTap: widget.budget == null ? null : () {},
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: categories
                .map(
                  (item) =>
                      DropdownMenuItem(value: item.id, child: Text(item.name)),
                )
                .toList(),
            onChanged: (value) => setState(() => _categoryId = value),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _limitController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Batas bulanan',
              prefixText: 'Rp ',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: categories.isEmpty ? null : () => _save(categories),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final money = _moneyFormatter('IDR');
    final expenses = finance.expensesByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final expenseTotal = finance.expenseTotal;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        const Text(
          'Laporan bulanan',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text('Ringkasan pemasukan dan pengeluaranmu.'),
        const SizedBox(height: 16),
        Row(
          children: [
            IconButton(
              tooltip: 'Bulan sebelumnya',
              onPressed: () => finance.loadMonth(
                DateTime(finance.month.year, finance.month.month - 1),
              ),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Center(
                child: Text(
                  DateFormat('MMMM yyyy', 'id_ID').format(finance.month),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Bulan berikutnya',
              onPressed: () => finance.loadMonth(
                DateTime(finance.month.year, finance.month.month + 1),
              ),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        if (finance.isLoading)
          const Center(child: CircularProgressIndicator())
        else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ReportLine(
                    label: 'Pemasukan',
                    value: money.format(finance.incomeTotal),
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF80D6AB)
                        : const Color(0xFF28784F),
                  ),
                  const SizedBox(height: 12),
                  _ReportLine(
                    label: 'Pengeluaran',
                    value: money.format(finance.expenseTotal),
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFFF1B779)
                        : const Color(0xFFAA5818),
                  ),
                  const Divider(height: 28),
                  _ReportLine(
                    label: 'Saldo bersih',
                    value: money.format(finance.balance),
                    color: Theme.of(context).colorScheme.primary,
                    bold: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<int>(
            future: finance.previousMonthExpenses(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const SizedBox.shrink();
              }
              final previous = snapshot.data!;
              final change = previous == 0
                  ? 0.0
                  : (expenseTotal - previous) / previous * 100;
              final description = previous == 0
                  ? 'Belum ada pengeluaran bulan lalu untuk dibandingkan.'
                  : change == 0
                  ? 'Sama dengan bulan lalu'
                  : '${change.abs().toStringAsFixed(1)}% ${change > 0 ? 'lebih tinggi' : 'lebih rendah'} dari bulan lalu';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Perbandingan pengeluaran',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const Text(
            'Pengeluaran per minggu',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _WeeklyExpensesChart(
                month: finance.month,
                transactions: finance.transactions,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Pengeluaran per kategori',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (expenses.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Belum ada pengeluaran pada bulan ini.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ...expenses.map((entry) {
              final percent = expenseTotal == 0
                  ? 0.0
                  : entry.value / expenseTotal;
              return _CategoryRow(
                icon: _categoryIcon(entry.key),
                color: _categoryColor(entry.key),
                title: entry.key,
                amount: '${(percent * 100).round()}%',
                percent: percent,
                subtitle: money.format(entry.value),
              );
            }),
        ],
      ],
    );
  }
}

class _WeeklyExpensesChart extends StatelessWidget {
  const _WeeklyExpensesChart({required this.month, required this.transactions});

  final DateTime month;
  final List<TransactionRecord> transactions;

  @override
  Widget build(BuildContext context) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final count = (days / 7).ceil();
    final totals = List<int>.filled(count, 0);
    for (final item in transactions.where((item) => !item.isIncome)) {
      final index = (item.transactionDate.day - 1) ~/ 7;
      if (index < count) {
        totals[index] += item.baseAmountMinor ?? item.amountMinor;
      }
    }
    final maximum = totals.fold<int>(0, (a, b) => a > b ? a : b);
    final scheme = Theme.of(context).colorScheme;
    final money = _moneyFormatter('IDR');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Total pengeluaran'),
        Text(
          money.format(totals.fold<int>(0, (sum, value) => sum + value)),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          maximum == 0
              ? 'Belum ada pengeluaran.'
              : 'Puncak mingguan · ${money.format(maximum)}',
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 126,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: Semantics(
                    label:
                        'Tanggal ${i * 7 + 1} sampai ${(i * 7 + 7).clamp(1, days)}: ${money.format(totals[i])}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: maximum == 0
                                    ? 0
                                    : totals[i] / maximum,
                                widthFactor: .7,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(5),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${i * 7 + 1}–${(i * 7 + 7).clamp(1, days)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportLine extends StatelessWidget {
  const _ReportLine({
    required this.label,
    required this.value,
    required this.color,
    this.bold = false,
  });
  final String label;
  final String value;
  final Color color;
  final bool bold;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: bold ? 18 : 15,
        ),
      ),
    ],
  );
}

class AddTransactionPage extends StatefulWidget {
  const AddTransactionPage({super.key, this.transaction});

  final TransactionRecord? transaction;

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  String _type = 'Pengeluaran';
  String _currencyCode = 'IDR';
  int? _categoryId;
  DateTime _date = DateTime.now();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    if (transaction != null) {
      _type = transaction.isIncome ? 'Pemasukan' : 'Pengeluaran';
      _categoryId = transaction.categoryId;
      _date = transaction.transactionDate;
      _currencyCode = transaction.currencyCode;
      _amountController.text =
          (transaction.amountMinor / _minorUnit(_currencyCode)).toStringAsFixed(
            _currencyDigits(_currencyCode),
          );
      _noteController.text = transaction.note;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save(List categories) async {
    final enteredAmount = double.tryParse(
      _amountController.text.trim().replaceAll(',', '.'),
    );
    if (enteredAmount == null ||
        !enteredAmount.isFinite ||
        enteredAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan jumlah yang lebih besar dari nol.'),
        ),
      );
      return;
    }
    final amount = (enteredAmount * _minorUnit(_currencyCode)).round();
    final categoryId =
        _categoryId ?? (categories.isEmpty ? null : categories.first.id as int);
    if (categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kategori belum tersedia. Coba kembali sebentar lagi.'),
        ),
      );
      return;
    }
    final settings = context.read<SettingsProvider>();
    final finance = context.read<FinanceProvider>();
    final currencyProvider = context.read<CurrencyProvider>();
    try {
      var rateToIdr = 1.0;
      var baseAmount = amount;
      if (_currencyCode != 'IDR') {
        if (currencyProvider.rates == null) {
          await currencyProvider.loadRates();
        }
        try {
          final cachedRates = currencyProvider.rates;
          final latestRate =
              cachedRates != null &&
                  cachedRates.rates.containsKey(_currencyCode) &&
                  cachedRates.rates.containsKey('IDR')
              ? cachedRates.rate(_currencyCode, 'IDR')
              : null;
          rateToIdr =
              latestRate ??
              (widget.transaction?.currencyCode == _currencyCode
                  ? widget.transaction?.exchangeRate
                  : null) ??
              (throw StateError('Kurs $_currencyCode belum tersedia.'));
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Kurs belum tersedia. Hubungkan internet atau muat kurs terlebih dahulu.',
                ),
              ),
            );
          }
          return;
        }
        baseAmount = (enteredAmount * rateToIdr).round();
      }
      await settings.setLastCategoryId(categoryId);
      final record = TransactionRecord(
        id: widget.transaction?.id,
        amountMinor: amount,
        categoryId: categoryId,
        categoryName: '',
        type: _type == 'Pemasukan' ? 'income' : 'expense',
        transactionDate: _date,
        note: _noteController.text.trim(),
        currencyCode: _currencyCode,
        baseAmountMinor: baseAmount,
        exchangeRate: rateToIdr,
      );
      if (widget.transaction == null) {
        await finance.addTransaction(record);
      } else {
        await finance.updateTransaction(record);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Transaksi gagal disimpan: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allCategories = context.watch<FinanceProvider>().categories;
    final currencyState = context.watch<CurrencyProvider>();
    final categories = allCategories
        .where(
          (item) => item.type == (_type == 'Pemasukan' ? 'income' : 'expense'),
        )
        .toList();
    final rememberedCategory = context.watch<SettingsProvider>().lastCategoryId;
    final currentCategoryId = categories.any((item) => item.id == _categoryId)
        ? _categoryId
        : categories.any((item) => item.id == rememberedCategory)
        ? rememberedCategory
        : (categories.isEmpty ? null : categories.first.id);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.transaction == null ? 'Catat transaksi' : 'Edit transaksi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'Pengeluaran',
                label: Text('Pengeluaran'),
                icon: Icon(Icons.north_east_rounded),
              ),
              ButtonSegment(
                value: 'Pemasukan',
                label: Text('Pemasukan'),
                icon: Icon(Icons.south_west_rounded),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (value) => setState(() {
              _type = value.first;
              _categoryId = null;
            }),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Jumlah ($_currencyCode)',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.payments_outlined),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            key: ValueKey(_currencyCode),
            initialValue: _currencyCode,
            decoration: const InputDecoration(
              labelText: 'Mata uang transaksi',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'IDR', child: Text('IDR · Rupiah')),
              DropdownMenuItem(value: 'USD', child: Text('USD · Dolar AS')),
              DropdownMenuItem(value: 'EUR', child: Text('EUR · Euro')),
              DropdownMenuItem(
                value: 'SGD',
                child: Text('SGD · Dolar Singapura'),
              ),
              DropdownMenuItem(value: 'JPY', child: Text('JPY · Yen Jepang')),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _currencyCode = value);
              if (value != 'IDR' && currencyState.rates == null) {
                context.read<CurrencyProvider>().loadRates();
              }
            },
          ),
          if (_currencyCode != 'IDR') ...[
            const SizedBox(height: 8),
            if (currencyState.isLoading)
              Text(
                'Memuat kurs…',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              )
            else if (currencyState.rates != null)
              Text(
                'Perkiraan: ${_moneyFormatter('IDR').format(((double.tryParse(_amountController.text.trim().replaceAll(',', '.')) ?? 0) * currencyState.rates!.rate(_currencyCode, 'IDR')).round())} · kurs diperbarui ${DateFormat('d MMM yyyy HH:mm', 'id_ID').format(currencyState.rates!.lastUpdated.toLocal())}${currencyState.rates!.isStale ? ' · cache offline' : ''}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              )
            else
              Text(
                currencyState.error ?? 'Kurs akan dimuat saat tersedia.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            TextButton.icon(
              onPressed: () =>
                  launchUrl(Uri.parse('https://www.exchangerate-api.com')),
              icon: const Icon(Icons.open_in_new_rounded, size: 14),
              label: const Text('Rates By Exchange Rate API'),
            ),
          ],
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            key: ValueKey('category-$currentCategoryId'),
            initialValue: currentCategoryId,
            decoration: const InputDecoration(
              labelText: 'Kategori',
              border: OutlineInputBorder(),
            ),
            items: categories
                .map(
                  (value) => DropdownMenuItem(
                    value: value.id,
                    child: Text(value.name),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _categoryId = value);
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: ValueKey(_date),
            initialValue: DateFormat('d MMMM yyyy', 'id_ID').format(_date),
            readOnly: true,
            onTap: () async {
              final selected = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 366)),
              );
              if (selected != null) setState(() => _date = selected);
            },
            decoration: const InputDecoration(
              labelText: 'Tanggal',
              border: OutlineInputBorder(),
              suffixIcon: Icon(Icons.calendar_month_outlined),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _noteController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => _save(categories),
            icon: const Icon(Icons.save_outlined),
            label: Text(
              widget.transaction == null
                  ? 'Simpan transaksi'
                  : 'Simpan perubahan',
            ),
          ),
        ],
      ),
    );
  }
}

class ExchangeRatesPage extends StatefulWidget {
  const ExchangeRatesPage({super.key});

  @override
  State<ExchangeRatesPage> createState() => _ExchangeRatesPageState();
}

class _ExchangeRatesPageState extends State<ExchangeRatesPage> {
  Future<int?>? example;
  late Future<void> loading;
  void reload() {
    setState(() {
      loading = context.read<CurrencyProvider>().loadRates(forceRefresh: true);
    });
  }

  @override
  void initState() {
    super.initState();
    loading = Future.microtask(() async {
      if (mounted) await context.read<CurrencyProvider>().loadRates();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.watch<CurrencyProvider>();
    final rates = currency.rates;
    const codes = ['USD', 'IDR', 'EUR', 'SGD', 'JPY'];
    return Scaffold(
      appBar: AppBar(title: const Text('Kurs mata uang')),
      body: FutureBuilder<void>(
        future: loading,
        builder: (context, state) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Kurs terhadap USD',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed: currency.isLoading ? null : reload,
                  tooltip: 'Perbarui kurs',
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if ((state.connectionState == ConnectionState.waiting ||
                    currency.isLoading) &&
                rates == null)
              Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (currency.error != null && rates == null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currency.error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: reload,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba lagi'),
                  ),
                ],
              )
            else if (rates == null || !codes.any(rates.rates.containsKey))
              const Text('Kurs belum tersedia.')
            else ...[
              if (rates.isStale)
                const ListTile(
                  leading: Icon(Icons.cloud_off_outlined),
                  title: Text('Menampilkan cache offline'),
                  subtitle: Text('Pembaruan jaringan belum berhasil.'),
                ),
              ...codes
                  .where((code) => rates.rates.containsKey(code))
                  .map(
                    (code) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        code,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '1 USD = ${NumberFormat('#,##0.####', 'id_ID').format(rates.rates[code])} $code',
                      ),
                    ),
                  ),
              Text(
                'Diperbarui ${DateFormat('d MMM yyyy HH:mm', 'id_ID').format(rates.lastUpdated.toLocal())}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              'Kurs bersifat indikatif dan diperbarui oleh penyedia secara berkala.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  launchUrl(Uri.parse('https://www.exchangerate-api.com')),
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('Rates By Exchange Rate API'),
            ),
            const Divider(height: 32),
            const Text(
              'Simulasi pengiriman kurs',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const Text(
              'Kirim contoh USD ke IDR ke JSONPlaceholder. Data akun dan transaksi tetap di perangkat atau Firebase. Contoh tidak disimpan permanen.',
            ),
            FutureBuilder<int?>(
              future: example,
              builder: (context, s) {
                final waiting = s.connectionState == ConnectionState.waiting;
                return Column(
                  children: [
                    OutlinedButton(
                      onPressed: waiting
                          ? null
                          : () => setState(() {
                              example = currency.sendExample();
                            }),
                      child: Text(waiting ? 'Mengirim...' : 'Kirim contoh'),
                    ),
                    if (s.connectionState == ConnectionState.done)
                      Text(
                        s.hasError
                            ? s.error is TimeoutException
                                  ? 'Waktu tunggu habis. Coba lagi.'
                                  : 'Pengiriman gagal. Coba lagi.'
                            : s.data == null
                            ? 'Respons kosong.'
                            : 'Simulasi berhasil · ID ${s.data}',
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          const ListTile(
            leading: Icon(Icons.attach_money_rounded),
            title: Text('Mata uang dasar'),
            subtitle: Text('Rupiah Indonesia (IDR)'),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Tema gelap'),
            subtitle: const Text('Pilihan ini disimpan di perangkat'),
            value: settings.darkMode,
            onChanged: settings.setDarkMode,
          ),
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Kategori'),
            subtitle: const Text('Kelola kategori tambahan'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const CategoriesPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Cadangan data'),
            subtitle: const Text('Salin atau pulihkan data dari cadangan'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push<void>(MaterialPageRoute(builder: (_) => const BackupPage())),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.phone_android_outlined),
            title: Text('Penyimpanan lokal'),
            subtitle: Text('Transaksi dan anggaran tersimpan di perangkat.'),
          ),
        ],
      ),
    );
  }
}

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  Future<void> _add(BuildContext context) async {
    final controller = TextEditingController();
    var type = 'expense';
    String? error;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, update) => AlertDialog(
          title: const Text('Tambah kategori'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Jenis'),
                  items: const [
                    DropdownMenuItem(
                      value: 'expense',
                      child: Text('Pengeluaran'),
                    ),
                    DropdownMenuItem(value: 'income', child: Text('Pemasukan')),
                  ],
                  onChanged: (value) => update(() => type = value!),
                ),
                TextField(
                  controller: controller,
                  maxLength: 50,
                  decoration: InputDecoration(
                    labelText: 'Nama kategori',
                    errorText: error,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await context.read<FinanceProvider>().addCategory(
                    controller.text,
                    type,
                  );
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                } catch (_) {
                  if (dialogContext.mounted) {
                    update(
                      () => error = 'Nama kosong atau kategori sudah ada.',
                    );
                  }
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<FinanceProvider>().categories;
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah kategori'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
        children: [
          for (final type in ['expense', 'income']) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Text(
                type == 'expense' ? 'Pengeluaran' : 'Pemasukan',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
            ),
            for (final c in categories.where((c) => c.type == type))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _categoryIcon(c.name),
                  color: _categoryColor(c.name),
                ),
                title: Text(c.name),
              ),
          ],
        ],
      ),
    );
  }
}

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final _input = TextEditingController();
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _copy() async {
    try {
      final data = await context.read<FinanceProvider>().exportData();
      await Clipboard.setData(ClipboardData(text: jsonEncode(data)));
      _message('Cadangan disalin. Simpan di tempat yang kamu pilih.');
    } catch (_) {
      _message('Cadangan gagal dibuat.');
    }
  }

  Future<void> _restore() async {
    try {
      final data = jsonDecode(_input.text) as Map<String, dynamic>;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Pulihkan cadangan?'),
          content: const Text(
            'Data lokal saat ini akan diganti dengan isi cadangan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Pulihkan'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await context.read<FinanceProvider>().restoreData(data);
      _input.clear();
      _message('Data berhasil dipulihkan.');
    } catch (_) {
      _message('Cadangan tidak valid atau gagal dipulihkan.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cadangan data')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Salin cadangan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'Salin data transaksi, kategori, dan anggaran sebagai teks JSON. Simpan di tempat yang aman atau pindahkan ke perangkat lain.',
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _copy,
          icon: const Icon(Icons.copy),
          label: const Text('Salin cadangan'),
        ),
        const Divider(height: 32),
        const Text(
          'Pulihkan data',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _input,
          minLines: 4,
          maxLines: 8,
          decoration: const InputDecoration(
            labelText: 'Tempel teks cadangan',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: _restore, child: const Text('Pulihkan data')),
      ],
    ),
  );
}
