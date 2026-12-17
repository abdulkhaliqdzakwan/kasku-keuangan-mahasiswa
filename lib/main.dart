import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/transaction.dart';
import 'state/finance_provider.dart';
import 'state/settings_provider.dart';
import 'storage/local_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final database = await LocalDatabase.open();
  final preferences = await SharedPreferences.getInstance();
  runApp(KasKuApp(database: database, preferences: preferences));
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
    const seed = Color(0xFF246B5A);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => FinanceProvider(database)),
        ChangeNotifierProvider(create: (_) => SettingsProvider(preferences)),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) => MaterialApp(
          title: 'KasKu',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: seed),
            scaffoldBackgroundColor: const Color(0xFFF8F8F5),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFF8F8F5),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              centerTitle: false,
            ),
            cardTheme: CardThemeData(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFE8E8E1)),
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              brightness: Brightness.dark,
            ),
          ),
          themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: const MainNavigation(),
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

  static const _pages = <Widget>[
    HomePage(),
    TransactionsPage(),
    BudgetsPage(),
    ReportsPage(),
  ];

  static const _titles = ['KasKu', 'Transaksi', 'Anggaran', 'Laporan'];

  Future<void> _openAddTransaction() async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const AddTransactionPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: -.3,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Kurs mata uang',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const ExchangeRatesPage()),
            ),
            icon: const Icon(Icons.currency_exchange_rounded),
          ),
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(child: _pages[_selectedIndex]),
      floatingActionButton: _selectedIndex < 2
          ? FloatingActionButton.extended(
              onPressed: _openAddTransaction,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Transaksi'),
              elevation: 2,
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Transaksi',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings_rounded),
            label: 'Anggaran',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Laporan',
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final money = _moneyFormatter(settings.baseCurrency);
    final monthLabel = DateFormat('MMMM', 'id_ID').format(finance.month);
    final categoryTotals = finance.expensesByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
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
                foregroundColor: const Color(0xFF4C554F),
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
        const Text(
          'Saldo bersih',
          style: TextStyle(color: Color(0xFF69716B), fontSize: 13),
        ),
        const SizedBox(height: 2),
        Text(
          money.format(finance.balance),
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.2,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _BalanceItem(
                label: 'Masuk',
                amount: money.format(finance.incomeTotal),
                icon: Icons.south_west_rounded,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _BalanceItem(
                label: 'Keluar',
                amount: money.format(finance.expenseTotal),
                icon: Icons.north_east_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Anggaran bulanan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            const Text(
              'Belum diatur',
              style: TextStyle(color: Color(0xFF69716B), fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Tetapkan batas bulanan dari tab Anggaran.',
          style: TextStyle(color: Color(0xFF69716B), fontSize: 12),
        ),
        const SizedBox(height: 24),
        const Row(
          children: [
            Expanded(
              child: Text(
                'Pengeluaran',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              'Lihat laporan',
              style: TextStyle(
                color: Color(0xFF246B5A),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (finance.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (categoryTotals.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Belum ada pengeluaran bulan ini.',
              style: TextStyle(color: Color(0xFF69716B)),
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
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Transaksi yang kamu catat akan muncul di sini.',
              style: TextStyle(color: Color(0xFF69716B)),
            ),
          )
        else
          ...finance.transactions
              .take(5)
              .map((item) => _transactionTile(item, money)),
      ],
    );
  }
}

NumberFormat _moneyFormatter(String currency) => NumberFormat.currency(
  locale: 'id_ID',
  name: currency,
  symbol: currency == 'IDR' ? 'Rp ' : '$currency ',
  decimalDigits: 0,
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
  _ => const Color(0xFF65736A),
};

Widget _transactionTile(
  TransactionRecord item,
  NumberFormat money,
) => _TransactionTile(
  icon: _categoryIcon(item.categoryName),
  color: _categoryColor(item.categoryName),
  title: item.note.isEmpty ? item.categoryName : item.note,
  subtitle:
      '${DateFormat('d MMM', 'id_ID').format(item.transactionDate)} · ${item.categoryName}',
  amount: '${item.isIncome ? '+' : '-'} ${money.format(item.amountMinor)}',
  income: item.isIncome,
);

class _BalanceItem extends StatelessWidget {
  const _BalanceItem({
    required this.label,
    required this.amount,
    required this.icon,
  });
  final String label;
  final String amount;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: const Color(0xFF246B5A), size: 17),
      const SizedBox(width: 7),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Color(0xFF69716B), fontSize: 12),
            ),
            const SizedBox(height: 3),
            Text(
              amount,
              style: const TextStyle(
                color: Color(0xFF252B27),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.amount,
    required this.percent,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String amount;
  final double percent;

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
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String amount;
  final bool income;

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
      style: const TextStyle(fontSize: 11, color: Color(0xFF747B75)),
    ),
    trailing: Text(
      amount,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 12,
        color: income ? const Color(0xFF246B5A) : const Color(0xFF252B27),
      ),
    ),
  );
}

class TransactionsPage extends StatelessWidget {
  const TransactionsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final money = _moneyFormatter(
      context.watch<SettingsProvider>().baseCurrency,
    );
    final title = DateFormat('MMMM yyyy', 'id_ID').format(finance.month);
    return ListView(
      padding: const EdgeInsets.all(20),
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
        if (finance.isLoading)
          const Center(child: CircularProgressIndicator())
        else if (finance.error != null)
          Text(finance.error!, style: const TextStyle(color: Colors.red))
        else if (finance.transactions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: Text('Belum ada transaksi di bulan ini.')),
          )
        else
          ...finance.transactions.map(
            (item) => Dismissible(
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
              onDismissed: (_) =>
                  context.read<FinanceProvider>().deleteTransaction(item.id!),
              child: _transactionTile(item, money),
            ),
          ),
      ],
    );
  }
}

class BudgetsPage extends StatelessWidget {
  const BudgetsPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: const [
      Text(
        'Anggaran Desember',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      SizedBox(height: 8),
      Text('Pantau batas pengeluaran setiap kategori.'),
      SizedBox(height: 16),
      _BudgetRow(
        title: 'Makan & minum',
        spent: 'Rp 800.000',
        limit: 'Rp 900.000',
        value: .89,
        color: Color(0xFFE99455),
      ),
      _BudgetRow(
        title: 'Transportasi',
        spent: 'Rp 350.000',
        limit: 'Rp 400.000',
        value: .88,
        color: Color(0xFF6089C9),
      ),
      _BudgetRow(
        title: 'Tempat tinggal',
        spent: 'Rp 750.000',
        limit: 'Rp 700.000',
        value: 1,
        color: Color(0xFFD35C5C),
        exceeded: true,
      ),
      _BudgetRow(
        title: 'Kuliah',
        spent: 'Rp 180.000',
        limit: 'Rp 300.000',
        value: .60,
        color: Color(0xFF55A487),
      ),
    ],
  );
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    required this.title,
    required this.spent,
    required this.limit,
    required this.value,
    required this.color,
    this.exceeded = false,
  });
  final String title;
  final String spent;
  final String limit;
  final double value;
  final Color color;
  final bool exceeded;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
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
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: value,
            minHeight: 8,
            color: color,
            borderRadius: const BorderRadius.all(Radius.circular(8)),
          ),
          const SizedBox(height: 8),
          Text(
            '$spent dari $limit',
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
        ],
      ),
    ),
  );
}

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Text(
        'Laporan bulanan',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      const Text('Ringkasan pemasukan dan pengeluaranmu.'),
      const SizedBox(height: 16),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Desember 2026',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              _ReportLine(
                label: 'Pemasukan',
                value: 'Rp 3.000.000',
                color: Colors.green.shade600,
              ),
              const SizedBox(height: 12),
              _ReportLine(
                label: 'Pengeluaran',
                value: 'Rp 1.750.000',
                color: Colors.orange.shade700,
              ),
              const Divider(height: 28),
              const _ReportLine(
                label: 'Saldo bersih',
                value: 'Rp 1.250.000',
                color: Color(0xFF176B5B),
                bold: true,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Kategori teratas',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      const _CategoryRow(
        icon: Icons.restaurant_rounded,
        color: Color(0xFFE99455),
        title: 'Makan & minum',
        amount: '46%',
        percent: .46,
      ),
      const _CategoryRow(
        icon: Icons.directions_bus_rounded,
        color: Color(0xFF6089C9),
        title: 'Transportasi',
        amount: '20%',
        percent: .20,
      ),
    ],
  );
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
            color: Colors.black54,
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
  const AddTransactionPage({super.key});
  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  String _type = 'Pengeluaran';
  int? _categoryId;
  DateTime _date = DateTime.now();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save(List categories) async {
    final amount = int.tryParse(
      _amountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan jumlah yang lebih besar dari nol.'),
        ),
      );
      return;
    }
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
    try {
      await settings.setLastCategoryId(categoryId);
      await finance.addTransaction(
        TransactionRecord(
          id: null,
          amountMinor: amount,
          categoryId: categoryId,
          categoryName: '',
          type: _type == 'Pemasukan' ? 'income' : 'expense',
          transactionDate: _date,
          note: _noteController.text.trim(),
        ),
      );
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
        title: const Text(
          'Catat transaksi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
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
            decoration: const InputDecoration(
              labelText: 'Jumlah',
              prefixText: 'Rp ',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.payments_outlined),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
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
            label: const Text('Simpan transaksi'),
          ),
        ],
      ),
    );
  }
}

class ExchangeRatesPage extends StatelessWidget {
  const ExchangeRatesPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kurs mata uang')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: const [
        Card(
          child: ListTile(
            leading: Icon(Icons.currency_exchange_rounded),
            title: Text('Konversi transaksi asing'),
            subtitle: Text(
              'Kurs API akan ditampilkan setelah integrasi layanan kurs.',
            ),
          ),
        ),
        SizedBox(height: 10),
        Text('Sumber yang direncanakan: open.er-api.com (tanpa API key).'),
      ],
    ),
  );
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
          const ListTile(
            leading: Icon(Icons.notifications_outlined),
            title: Text('Pengingat anggaran'),
            subtitle: Text('Notifikasi akan disiapkan pada tahap Firebase'),
          ),
          const ListTile(
            leading: Icon(Icons.cloud_outlined),
            title: Text('Sinkronisasi'),
            subtitle: Text('Data transaksi saat ini disimpan di perangkat'),
          ),
        ],
      ),
    );
  }
}
