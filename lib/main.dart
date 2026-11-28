import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/local_database.dart';
import 'data/demo_products.dart';

extension DemoProductStorage on DemoProduct {
  String get storageType => category == 'Cooling' ? 'Cooling' : 'Non-cooling';
}

extension DemoProductTaxonomy on DemoProduct {
  String get productCategory {
    final name = this.name.toLowerCase();
    if (name.contains('milk') ||
        name.contains('yogurt') ||
        name.contains('cheese') ||
        name.contains('butter') ||
        name.contains('cream'))
      return 'Dairy & Chilled';
    if (name.contains('frozen') ||
        name.contains('nugget') ||
        name.contains('ice cream'))
      return 'Frozen Foods';
    if (name.contains('water') ||
        name.contains('tea') ||
        name.contains('coffee'))
      return 'Beverages';
    if (name.contains('rice') ||
        name.contains('flour') ||
        name.contains('oil') ||
        name.contains('sugar'))
      return 'Pantry Staples';
    if (name.contains('ketchup') || name.contains('jam'))
      return 'Sauces & Spreads';
    if (name.contains('biscuit') || name.contains('chip')) return 'Snacks';
    if (name.contains('dish') ||
        name.contains('detergent') ||
        name.contains('paper'))
      return 'Home Care';
    if (name.contains('hand wash')) return 'Personal Care';
    return 'General Goods';
  }

  String get productSubcategory {
    final name = this.name.toLowerCase();
    if (name.contains('milk')) return 'Milk';
    if (name.contains('yogurt')) return 'Yogurt';
    if (name.contains('cheese')) return 'Cheese';
    if (name.contains('butter')) return 'Butter';
    if (name.contains('cream')) return 'Cream';
    if (name.contains('ice cream')) return 'Ice Cream';
    if (name.contains('frozen') || name.contains('nugget'))
      return 'Frozen Ready Foods';
    if (name.contains('water')) return 'Water';
    if (name.contains('tea') || name.contains('coffee')) return 'Hot Beverages';
    if (name.contains('rice')) return 'Rice';
    if (name.contains('flour') ||
        name.contains('oil') ||
        name.contains('sugar'))
      return 'Cooking Essentials';
    if (name.contains('ketchup') || name.contains('jam')) return 'Condiments';
    if (name.contains('biscuit') || name.contains('chip'))
      return 'Packaged Snacks';
    if (name.contains('dish') || name.contains('detergent')) return 'Cleaning';
    if (name.contains('paper')) return 'Paper Products';
    if (name.contains('hand wash')) return 'Hand Hygiene';
    return 'Other';
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  final preferences = await SharedPreferences.getInstance();
  final database = LocalInventoryDatabase.instance;

  final databaseProducts = await database.loadCatalogProductPayloads();
  if (databaseProducts.isNotEmpty) {
    _addedProducts.addAll(
      databaseProducts.map((payload) => _productFromJson(jsonDecode(payload))),
    );
  } else {
    final saved = preferences.getString('saleverse_added_products');
    if (saved != null && saved.isNotEmpty) {
      final decoded = jsonDecode(saved);
      if (decoded is List) {
        _addedProducts.addAll(decoded.whereType<Map>().map(_productFromJson));
        if (_addedProducts.isNotEmpty) {
          await database.replaceCatalogProducts(
            _addedProducts
                .map((product) => jsonEncode(_productToJson(product)))
                .toList(),
          );
        }
      }
    }
  }
  final savedEntries = <StockEntry>[];
  final databaseEntries = await database.loadStockEntryPayloads();
  if (databaseEntries.isNotEmpty) {
    savedEntries.addAll(
      databaseEntries.map(
        (payload) => _stockEntryFromJson(jsonDecode(payload)),
      ),
    );
  } else {
    final savedEntryJson = preferences.getString('saleverse_inventory_entries');
    if (savedEntryJson != null && savedEntryJson.isNotEmpty) {
      final decodedEntries = jsonDecode(savedEntryJson);
      if (decodedEntries is List) {
        savedEntries.addAll(
          decodedEntries.whereType<Map>().map(_stockEntryFromJson),
        );
        if (savedEntries.isNotEmpty) {
          await database.replaceStockEntries(
            savedEntries
                .map((entry) => jsonEncode(_stockEntryToJson(entry)))
                .toList(),
          );
        }
      }
    }
  }
  runApp(SalesverseApp(initialEntries: savedEntries));
}

const _green = Color(0xFF087A3D);
const _greenDark = Color(0xFF075D32);
const _mint = Color(0xFFEAF5E9);
const _ink = Color(0xFF202923);
const _muted = Color(0xFF66716A);
const _line = Color(0xFFE3E9E3);

// Keep scroll content above the Android navigation bar without adding the
// keyboard height to the list's content extent. Flutter automatically resizes
// and scrolls focused fields when the keyboard opens; including viewInsets here
// caused the form to overscroll into a blank area.
double _screenBottomInset(BuildContext context) =>
    104 + MediaQuery.of(context).viewPadding.bottom;

class SalesverseApp extends StatefulWidget {
  const SalesverseApp({super.key, this.initialEntries = const <StockEntry>[]});
  final List<StockEntry> initialEntries;

  @override
  State<SalesverseApp> createState() => _SalesverseAppState();
}

class _SalesverseAppState extends State<SalesverseApp> {
  bool _signedIn = false;
  String _warehouse = 'Karachi Central Warehouse';
  late final List<StockEntry> _savedEntries = <StockEntry>[
    ...widget.initialEntries,
  ];

  void _login() => setState(() => _signedIn = true);

  void _logout() => setState(() => _signedIn = false);

  void _saveEntry(StockEntry entry) {
    setState(() {
      _savedEntries.insert(0, entry);
      if (_savedEntries.length > 8) {
        _savedEntries.removeLast();
      }
      _warehouse = entry.warehouse;
    });
    _persistInventoryEntries(_savedEntries);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Salesverse Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAF8),
        colorScheme: ColorScheme.fromSeed(seedColor: _green),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: _ink,
          centerTitle: false,
          elevation: 0,
        ),
      ),
      builder: (context, child) => SafeArea(
        top: false,
        bottom: true,
        maintainBottomViewPadding: true,
        child: child ?? const SizedBox.shrink(),
      ),
      home: _signedIn
          ? DashboardScreen(
              warehouse: _warehouse,
              onWarehouseChanged: (value) => setState(() => _warehouse = value),
              savedEntries: _savedEntries,
              onSaveEntry: _saveEntry,
              onLogout: _logout,
            )
          : LoginScreen(onLogin: _login),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLogin});
  final VoidCallback onLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController(text: 'admin@salesverse.com');
  final _password = TextEditingController(text: 'demo123');
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -112,
            right: -92,
            width: 380,
            height: 255,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFE4F4E1),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(220),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -122,
            left: -105,
            width: 440,
            height: 230,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFE4F4E1),
                borderRadius: BorderRadius.only(topRight: Radius.circular(230)),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    28,
                    28,
                    28,
                    _screenBottomInset(context),
                  ),
                  children: [
                    const SizedBox(height: 24),
                    const Center(child: BrandMark(size: 66)),
                    const SizedBox(height: 28),
                    Text('Welcome back', style: _titleStyle(30)),
                    const SizedBox(height: 8),
                    const Text(
                      'Sign in to manage inventory, stock in, and warehouse operations.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 30),
                    const _FieldLabel('Email'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputDecoration(
                        hint: 'Email address',
                        prefix: Icons.mail_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _FieldLabel('Password'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _password,
                      obscureText: _obscure,
                      decoration: _inputDecoration(
                        hint: 'Password',
                        prefix: Icons.lock_outline_rounded,
                        suffix: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: _muted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    _PrimaryButton(label: 'Sign In', onPressed: widget.onLogin),
                    const SizedBox(height: 28),
                    const Center(
                      child: Text(
                        'Inventory In  •  Stock Visibility  •  Warehouse Operations',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _muted,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.warehouse,
    required this.onWarehouseChanged,
    required this.savedEntries,
    required this.onSaveEntry,
    required this.onLogout,
  });

  final String warehouse;
  final ValueChanged<String> onWarehouseChanged;
  final List<StockEntry> savedEntries;
  final ValueChanged<StockEntry> onSaveEntry;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final activities = _activityEntries(
      warehouse: warehouse,
      savedEntries: savedEntries,
    );

    return Scaffold(
      drawer: _AppDrawer(activities: activities, onLogout: onLogout),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE5F5E2),
        surfaceTintColor: Colors.transparent,
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: 'Menu',
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: const Icon(Icons.menu_rounded, size: 25),
          ),
        ),
        centerTitle: true,
        title: const BrandMark(compact: true),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 17),
            child: InkWell(
              onTap: () => _openNotificationPreview(context),
              customBorder: const CircleBorder(),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF0F2F0),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      size: 21,
                      color: _ink,
                    ),
                  ),
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 16,
                      height: 16,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Color(0xFFC84E3D),
                        shape: BoxShape.circle,
                      ),
                      child: const Text(
                        '2',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 185,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFE5F5E2), Color(0xFFF8FAF8)],
                ),
              ),
            ),
          ),
          ListView(
            padding: EdgeInsets.fromLTRB(
              18,
              18,
              18,
              _screenBottomInset(context),
            ),
            children: [
              Text('Hello, Alex', style: _titleStyle(25)),
              const SizedBox(height: 4),
              const Text(
                'Here’s your inventory overview.',
                style: TextStyle(color: _muted),
              ),
              const SizedBox(height: 18),
              _WarehouseSelector(
                value: warehouse,
                onChanged: onWarehouseChanged,
              ),
              const SizedBox(height: 12),
              _PrimaryButton(
                label: 'Inventory In',
                icon: Icons.inventory_2_outlined,
                trailing: Icons.chevron_right_rounded,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => InventoryInScreen(
                      warehouse: warehouse,
                      onSave: onSaveEntry,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      title: 'Total Items',
                      value: '1,248',
                      icon: Icons.inventory_2_outlined,
                      tint: Colors.white,
                      trend: '+8.4% this month',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ProductsScreen(),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: _MetricCard(
                      title: 'Stock In Today',
                      value: '86',
                      icon: Icons.south_west_rounded,
                      tint: Colors.white,
                      trend: '+14% vs yesterday',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ActivityScreen(
                            entries: activities
                                .where(
                                  (entry) =>
                                      entry.timeLabel.toLowerCase().contains(
                                        'today',
                                      ) ||
                                      entry.timeLabel.toLowerCase().contains(
                                        'just now',
                                      ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: _MetricCard(
                      title: 'Low Stock',
                      value: '12',
                      icon: Icons.warning_amber_rounded,
                      tint: Colors.white,
                      warning: true,
                      trend: '3 critical',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LowStockScreen(warehouse: warehouse),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const _WeeklyStockCard(),
              const SizedBox(height: 20),
              Row(
                children: [
                  Text('Recent Activity', style: _titleStyle(18)),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ActivityScreen(entries: activities),
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: _greenDark,
                      padding: EdgeInsets.zero,
                    ),
                    child: const Row(
                      children: [
                        Text(
                          'View All',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded, size: 19),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ...activities.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RecentActivityCard(entry: entry),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _openNotificationPreview(BuildContext context) async {
  final openAll = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _NotificationPreviewSheet(),
  );
  if (openAll == true && context.mounted) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
    );
  }
}

class _NotificationPreviewSheet extends StatelessWidget {
  const _NotificationPreviewSheet();

  void _openAll(BuildContext context) {
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: .64,
    child: Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8FBF7),
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Color(0xFFD2DBD2),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 14, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifications',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          '2 updates need your attention',
                          style: TextStyle(fontSize: 12, color: _muted),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _openAll(context),
                    child: const Text(
                      'View all',
                      style: TextStyle(
                        color: _greenDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: _muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 3, 20, 18),
                children: [
                  _NotificationPreviewRow(
                    icon: Icons.inventory_2_outlined,
                    title: 'Stock In completed',
                    detail: 'Fresh Milk 1L • 240 pieces added',
                    time: 'Just now',
                    onTap: () => _openAll(context),
                  ),
                  _NotificationPreviewRow(
                    icon: Icons.warning_amber_rounded,
                    title: 'Low stock alert',
                    detail: 'Cheese 200g has reached reorder level',
                    time: 'Today, 09:26 AM',
                    onTap: () => _openAll(context),
                  ),
                  _NotificationPreviewRow(
                    icon: Icons.warehouse_outlined,
                    title: 'Warehouse selected',
                    detail: 'Karachi Central Warehouse is active',
                    time: 'Yesterday',
                    unread: false,
                    onTap: () => _openAll(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _NotificationPreviewRow extends StatelessWidget {
  const _NotificationPreviewRow({
    required this.icon,
    required this.title,
    required this.detail,
    required this.time,
    required this.onTap,
    this.unread = true,
  });
  final IconData icon;
  final String title;
  final String detail;
  final String time;
  final VoidCallback onTap;
  final bool unread;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: unread ? const Color(0xFFF0FAEF) : Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: unread ? const Color(0xFFB6DDBA) : _line),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: _mint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _green),
            ),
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: _ink,
                          ),
                        ),
                      ),
                      if (unread)
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: _green,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: _muted),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 10,
                      color: _muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _muted),
          ],
        ),
      ),
    ),
  );
}

class InventoryInScreen extends StatefulWidget {
  const InventoryInScreen({
    super.key,
    required this.warehouse,
    required this.onSave,
  });
  final String warehouse;
  final ValueChanged<StockEntry> onSave;

  @override
  State<InventoryInScreen> createState() => _InventoryInScreenState();
}

class _InventoryInScreenState extends State<InventoryInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notes = TextEditingController();
  final Map<String, TextEditingController> _quantityControllers =
      <String, TextEditingController>{};
  final Set<String> _selectedProductNames = <String>{};
  String _vendor = 'Fresh Farms Ltd.';
  String _warehouse = '';
  DateTime _date = DateTime(2026, 11, 28);

  @override
  void initState() {
    super.initState();
    _warehouse = widget.warehouse;
  }

  @override
  void dispose() {
    _notes.dispose();
    for (final controller in _quantityControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  List<DemoProduct> get _vendorCatalogProducts =>
      _catalogProducts.where((product) => product.vendor == _vendor).toList();

  List<DemoProduct> get _selectedProducts => _vendorCatalogProducts
      .where((product) => _selectedProductNames.contains(product.name))
      .toList();

  void _applyVendor(String vendor) {
    for (final controller in _quantityControllers.values) {
      controller.dispose();
    }
    _quantityControllers.clear();
    _selectedProductNames.clear();
    _vendor = vendor;
  }

  int _quantityFor(DemoProduct product) =>
      int.tryParse(_quantityControllers[product.name]?.text ?? '') ?? 0;

  int get _shipmentTotal => _selectedProducts.fold<int>(
    0,
    (total, product) => total + _quantityFor(product),
  );

  Future<void> _openProductSelection() async {
    final initialQuantities = <String, int>{
      for (final product in _selectedProducts)
        product.name: _quantityFor(product),
    };
    final quantities = await Navigator.of(context).push<Map<String, int>>(
      MaterialPageRoute<Map<String, int>>(
        builder: (_) => ProductSelectionScreen(
          vendor: _vendor,
          products: _vendorCatalogProducts,
          initialQuantities: initialQuantities,
        ),
      ),
    );
    if (!mounted || quantities == null) return;
    setState(() {
      for (final controller in _quantityControllers.values) {
        controller.dispose();
      }
      _quantityControllers.clear();
      _selectedProductNames
        ..clear()
        ..addAll(quantities.keys);
      for (final entry in quantities.entries) {
        _quantityControllers[entry.key] = TextEditingController(
          text: '${entry.value}',
        );
      }
    });
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.fromSeed(seedColor: _green),
          dialogTheme: const DialogThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(26)),
            ),
            backgroundColor: Color(0xFFF8FBF7),
          ),
          datePickerTheme: DatePickerThemeData(
            headerBackgroundColor: _green,
            headerForegroundColor: Colors.white,
            todayForegroundColor: const WidgetStatePropertyAll(_greenDark),
            todayBackgroundColor: const WidgetStatePropertyAll(_mint),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
        ),
        child: child!,
      ),
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _chooseVendor() async {
    final vendor = await _showVendorPicker(context, selected: _vendor);
    if (vendor != null && mounted) setState(() => _applyVendor(vendor));
  }

  Future<void> _chooseWarehouse() async {
    final warehouse = await _showWarehousePicker(context, selected: _warehouse);
    if (warehouse != null && mounted) setState(() => _warehouse = warehouse);
  }

  void _reviewStock() {
    if (_selectedProducts.isEmpty || _shipmentTotal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Select at least one product and enter a valid quantity.',
          ),
        ),
      );
      return;
    }
    final lines = _selectedProducts
        .map(
          (product) => StockLine(
            product: product.name,
            category: product.storageType,
            pieces: _quantityFor(product),
          ),
        )
        .where((line) => line.pieces > 0)
        .toList();
    if (lines.isEmpty) return;
    final entry = StockEntry(
      vendor: _vendor,
      warehouse: _warehouse,
      product: lines.first.product,
      category: lines.first.category,
      pieces: lines.fold<int>(0, (total, line) => total + line.pieces),
      date: _date,
      timeLabel: 'Just now',
      notes: _notes.text.trim(),
      lines: lines,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewScreen(
          entry: entry,
          notes: _notes.text.trim(),
          onConfirm: () {
            widget.onSave(entry);
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFE5F5E2),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        centerTitle: true,
        title: const Text(
          'Inventory In',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(18, 8, 18, _screenBottomInset(context)),
          children: [
            const _ProgressSteps(current: 0),
            const SizedBox(height: 12),
            const _FieldLabel('Vendor *'),
            const SizedBox(height: 7),
            _PremiumChoiceField(
              value: _vendor,
              icon: Icons.storefront_outlined,
              onTap: _chooseVendor,
            ),
            const SizedBox(height: 10),
            const _FieldLabel('Warehouse *'),
            const SizedBox(height: 7),
            _PremiumChoiceField(
              value: _warehouse,
              icon: Icons.warehouse_outlined,
              onTap: _chooseWarehouse,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text('Products from $_vendor', style: _titleStyle(17)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _mint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_selectedProducts.length} selected',
                    style: const TextStyle(
                      color: _greenDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Build this shipment from the vendor catalog.',
              style: TextStyle(color: _muted, fontSize: 11),
            ),
            const SizedBox(height: 10),
            _ProductSelectionLauncher(
              vendor: _vendor,
              selectedCount: _selectedProducts.length,
              totalPieces: _shipmentTotal,
              onTap: _openProductSelection,
            ),
            if (_selectedProducts.isNotEmpty) ...[
              const SizedBox(height: 12),
              const _FieldLabel('Selected products'),
              const SizedBox(height: 7),
              ..._selectedProducts.map(
                (product) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _SelectedProductSummary(
                    product: product,
                    quantity: _quantityFor(product),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7EE),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFD5E8D2)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_shipping_outlined,
                    color: _green,
                    size: 21,
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'Shipment total',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '$_shipmentTotal pieces',
                    style: const TextStyle(
                      color: _greenDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final children = [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _FieldLabel('Date *'),
                      const SizedBox(height: 7),
                      InkWell(
                        onTap: _chooseDate,
                        borderRadius: BorderRadius.circular(11),
                        child: InputDecorator(
                          decoration: _inputDecoration(hint: '').copyWith(
                            suffixIcon: const Icon(Icons.expand_more_rounded),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 19,
                                color: _green,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  _formatDate(_date),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ];
                if (constraints.maxWidth < 330) {
                  return Column(children: [children[0]]);
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Expanded(child: children[0])],
                );
              },
            ),
            const SizedBox(height: 10),
            const _FieldLabel('Notes (optional)'),
            const SizedBox(height: 7),
            TextField(
              controller: _notes,
              minLines: 2,
              maxLines: 3,
              maxLength: 160,
              decoration: _inputDecoration(
                hint: 'Add notes (e.g., batch, expiry, remarks)',
                prefix: Icons.notes_rounded,
              ).copyWith(counterText: ''),
            ),
            const SizedBox(height: 12),
            _PrimaryButton(
              label: 'Review Stock In',
              trailing: Icons.chevron_right_rounded,
              onPressed: _reviewStock,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductSelectionLauncher extends StatelessWidget {
  const _ProductSelectionLauncher({
    required this.vendor,
    required this.selectedCount,
    required this.totalPieces,
    required this.onTap,
  });
  final String vendor;
  final int selectedCount;
  final int totalPieces;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: selectedCount > 0 ? const Color(0xFF9ED1A5) : _line,
            width: selectedCount > 0 ? 1.3 : 1,
          ),
          color: selectedCount > 0 ? const Color(0xFFF2FAF1) : Colors.white,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _mint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.search_rounded, color: _green, size: 25),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedCount > 0
                        ? 'Edit selected products'
                        : 'Search vendor products',
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedCount > 0
                        ? '$selectedCount products  •  $totalPieces pieces'
                        : 'Browse $vendor catalog by search and category',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: _green,
              size: 17,
            ),
          ],
        ),
      ),
    ),
  );
}

class _SelectedProductSummary extends StatelessWidget {
  const _SelectedProductSummary({
    required this.product,
    required this.quantity,
  });
  final DemoProduct product;
  final int quantity;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _line),
    ),
    child: Row(
      children: [
        _CatalogImage(product: product, size: 46),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${product.productCategory}  •  ${product.productSubcategory}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _muted, fontSize: 10),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: BoxDecoration(
            color: _mint,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$quantity pcs',
            style: const TextStyle(
              color: _greenDark,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ),
      ],
    ),
  );
}

class ProductSelectionScreen extends StatefulWidget {
  const ProductSelectionScreen({
    super.key,
    required this.vendor,
    required this.products,
    required this.initialQuantities,
  });
  final String vendor;
  final List<DemoProduct> products;
  final Map<String, int> initialQuantities;

  @override
  State<ProductSelectionScreen> createState() => _ProductSelectionScreenState();
}

class _ProductSelectionScreenState extends State<ProductSelectionScreen> {
  late final TextEditingController _searchController;
  final Map<String, int> _quantities = <String, int>{};
  final Map<String, TextEditingController> _quantityControllers =
      <String, TextEditingController>{};
  String _categoryFilter = 'All';
  String _subcategoryFilter = 'All';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController()..addListener(_refresh);
    for (final entry in widget.initialQuantities.entries) {
      if (entry.value > 0) {
        _quantities[entry.key] = entry.value;
        _quantityControllers[entry.key] = TextEditingController(
          text: '${entry.value}',
        );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    for (final controller in _quantityControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  List<DemoProduct> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();
    return widget.products.where((product) {
      final queryMatches =
          query.isEmpty ||
          '${product.name} ${product.sku} ${product.productCategory} ${product.productSubcategory}'
              .toLowerCase()
              .contains(query);
      final categoryMatches =
          _categoryFilter == 'All' ||
          product.productCategory == _categoryFilter;
      final subcategoryMatches =
          _subcategoryFilter == 'All' ||
          product.productSubcategory == _subcategoryFilter;
      return queryMatches && categoryMatches && subcategoryMatches;
    }).toList();
  }

  List<String> get _categories => <String>{
    'All',
    ...widget.products.map((product) => product.productCategory),
  }.toList();

  List<String> get _subcategories => <String>{
    'All',
    ...widget.products
        .where(
          (product) =>
              _categoryFilter == 'All' ||
              product.productCategory == _categoryFilter,
        )
        .map((product) => product.productSubcategory),
  }.toList();

  int get _totalPieces =>
      _quantities.values.fold<int>(0, (total, quantity) => total + quantity);

  void _toggleProduct(DemoProduct product) {
    setState(() {
      if (_quantities.containsKey(product.name)) {
        _quantities.remove(product.name);
        _quantityControllers.remove(product.name)?.dispose();
      } else {
        _quantities[product.name] = 1;
        _quantityControllers[product.name] = TextEditingController(text: '1');
      }
    });
  }

  void _updateQuantity(DemoProduct product, String value) {
    final quantity = int.tryParse(value) ?? 0;
    setState(() => _quantities[product.name] = quantity.clamp(0, 999999));
  }

  void _confirm() {
    final quantities = <String, int>{
      for (final entry in _quantities.entries)
        if (entry.value > 0) entry.key: entry.value,
    };
    if (quantities.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one product with a quantity.'),
        ),
      );
      return;
    }
    Navigator.of(context).pop(quantities);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFE5F5E2),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select products',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              widget.vendor,
              style: const TextStyle(
                fontSize: 11,
                color: _muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          18,
          14,
          18,
          _screenBottomInset(context) + 86,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _mint,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFFD5E8D2)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .75),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    color: _green,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Vendor catalog',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${widget.products.length} products available from ${widget.vendor}',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration:
                _inputDecoration(
                  hint: 'Search product, SKU or category',
                  prefix: Icons.search_rounded,
                ).copyWith(
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: _searchController.clear,
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
          ),
          const SizedBox(height: 15),
          const Text(
            'Browse by category',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          _TaxonomyChips(
            values: _categories,
            selected: _categoryFilter,
            onChanged: (value) => setState(() {
              _categoryFilter = value;
              _subcategoryFilter = 'All';
            }),
          ),
          const SizedBox(height: 5),
          _TaxonomyChips(
            values: _subcategories,
            selected: _subcategoryFilter,
            onChanged: (value) => setState(() => _subcategoryFilter = value),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_filteredProducts.length} products',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${_quantities.length} selected',
                style: const TextStyle(
                  color: _greenDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (_filteredProducts.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: _cardDecoration(),
              child: const Row(
                children: [
                  Icon(Icons.search_off_rounded, color: _muted),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No products match this search or category.',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            )
          else
            ..._filteredProducts.map(
              (product) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: _ProductSelectionCard(
                  product: product,
                  selected: _quantities.containsKey(product.name),
                  quantityController: _quantityControllers[product.name],
                  onToggle: () => _toggleProduct(product),
                  onQuantityChanged: (value) => _updateQuantity(product, value),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 11, 18, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: _line)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 14,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${_quantities.length} selected',
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$_totalPieces pieces in shipment',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _confirm,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Add products'),
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductSelectionCard extends StatelessWidget {
  const _ProductSelectionCard({
    required this.product,
    required this.selected,
    required this.quantityController,
    required this.onToggle,
    required this.onQuantityChanged,
  });
  final DemoProduct product;
  final bool selected;
  final TextEditingController? quantityController;
  final VoidCallback onToggle;
  final ValueChanged<String> onQuantityChanged;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 160),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: selected ? const Color(0xFFF2FAF1) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: selected ? const Color(0xFF9ED1A5) : _line,
        width: selected ? 1.35 : 1,
      ),
    ),
    child: Row(
      children: [
        _CatalogImage(product: product, size: 58),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${product.sku}  •  ${product.pieces} in stock',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _muted, fontSize: 10),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _StockBadge(label: product.productCategory),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      product.productSubcategory,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (selected)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 72,
                child: TextField(
                  controller: quantityController,
                  onChanged: onQuantityChanged,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    labelText: 'Qty',
                    labelStyle: const TextStyle(fontSize: 10, color: _green),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 9,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: _line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: _green, width: 1.4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              InkWell(
                onTap: onToggle,
                borderRadius: BorderRadius.circular(9),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  child: Text(
                    'Remove',
                    style: TextStyle(
                      color: Color(0xFFB0473E),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          )
        else
          OutlinedButton(
            onPressed: onToggle,
            style: OutlinedButton.styleFrom(
              foregroundColor: _green,
              side: const BorderSide(color: _green),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Add',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
      ],
    ),
  );
}

class ReviewScreen extends StatelessWidget {
  const ReviewScreen({
    super.key,
    required this.entry,
    required this.notes,
    required this.onConfirm,
  });
  final StockEntry entry;
  final String notes;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(
          'Review Stock In',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(18, 18, 18, _screenBottomInset(context)),
        children: [
          const _ProgressSteps(current: 1),
          const SizedBox(height: 22),
          Text('Check the details', style: _titleStyle(23)),
          const SizedBox(height: 6),
          const Text(
            'Confirm these details before adding stock.',
            style: TextStyle(color: _muted),
          ),
          const SizedBox(height: 18),
          _ReviewCard(entry: entry, notes: notes),
          const SizedBox(height: 20),
          _PrimaryButton(
            label: 'Confirm Stock In',
            icon: Icons.check_circle_outline,
            onPressed: onConfirm,
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.entry, required this.notes});
  final StockEntry entry;
  final String notes;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _cardDecoration(),
    child: Column(
      children: [
        _ReviewRow(label: 'Vendor', value: entry.vendor),
        _ReviewRow(label: 'Warehouse', value: entry.warehouse),
        if (entry.lines.length > 1) ...[
          _ReviewRow(
            label: 'Products',
            value:
                '${entry.lines.length} products • ${entry.pieces} pieces total',
          ),
          const Divider(height: 20),
          for (final line in entry.lines) _ReviewProductLine(line: line),
        ] else ...[
          _ReviewRow(label: 'Product', value: entry.product),
          _ReviewRow(label: 'Category', value: entry.category),
          _ReviewRow(label: 'Pieces', value: '${entry.pieces} pieces'),
        ],
        _ReviewRow(label: 'Date', value: _formatDate(entry.date)),
        if (notes.isNotEmpty) _ReviewRow(label: 'Notes', value: notes),
      ],
    ),
  );
}

class _ReviewProductLine extends StatelessWidget {
  const _ReviewProductLine({required this.line});
  final StockLine line;

  @override
  Widget build(BuildContext context) {
    DemoProduct? product;
    for (final candidate in _catalogProducts) {
      if (candidate.name == line.product) {
        product = candidate;
        break;
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          if (product != null)
            _CatalogImage(product: product, size: 42)
          else
            const Icon(Icons.inventory_2_outlined, color: _green),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.product,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _ink,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  line.category,
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
          Text(
            '${line.pieces} pcs',
            style: const TextStyle(
              color: _greenDark,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 94,
          child: Text(label, style: const TextStyle(color: _muted)),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: _ink, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class StockEntry {
  const StockEntry({
    required this.vendor,
    required this.warehouse,
    required this.product,
    required this.category,
    required this.pieces,
    required this.date,
    required this.timeLabel,
    this.notes = '',
    this.lines = const <StockLine>[],
  });
  final String vendor;
  final String warehouse;
  final String product;
  final String category;
  final int pieces;
  final DateTime date;
  final String timeLabel;
  final String notes;
  final List<StockLine> lines;
}

Map<String, dynamic> _stockEntryToJson(StockEntry entry) => {
  'vendor': entry.vendor,
  'warehouse': entry.warehouse,
  'product': entry.product,
  'category': entry.category,
  'pieces': entry.pieces,
  'date': entry.date.toIso8601String(),
  'timeLabel': entry.timeLabel,
  'notes': entry.notes,
  'lines': entry.lines
      .map(
        (line) => <String, dynamic>{
          'product': line.product,
          'category': line.category,
          'pieces': line.pieces,
        },
      )
      .toList(),
};

StockEntry _stockEntryFromJson(Map<dynamic, dynamic> json) {
  final rawLines = json['lines'];
  final lines = rawLines is List
      ? rawLines
            .whereType<Map>()
            .map(
              (line) => StockLine(
                product: '${line['product'] ?? ''}',
                category: '${line['category'] ?? 'Non-cooling'}',
                pieces: (line['pieces'] as num?)?.toInt() ?? 0,
              ),
            )
            .where((line) => line.product.isNotEmpty && line.pieces > 0)
            .toList()
      : <StockLine>[];
  final fallbackDate = DateTime(2026, 11, 28);
  return StockEntry(
    vendor: '${json['vendor'] ?? 'Fresh Farms Ltd.'}',
    warehouse: '${json['warehouse'] ?? 'Karachi Central Warehouse'}',
    product: '${json['product'] ?? 'Offline Product'}',
    category: '${json['category'] ?? 'Non-cooling'}',
    pieces: (json['pieces'] as num?)?.toInt() ?? 0,
    date: DateTime.tryParse('${json['date'] ?? ''}') ?? fallbackDate,
    timeLabel: '${json['timeLabel'] ?? 'Just now'}',
    notes: '${json['notes'] ?? ''}',
    lines: lines,
  );
}

Future<void> _persistInventoryEntries(List<StockEntry> entries) async {
  await LocalInventoryDatabase.instance.replaceStockEntries(
    entries.map((entry) => jsonEncode(_stockEntryToJson(entry))).toList(),
  );
}

class StockLine {
  const StockLine({
    required this.product,
    required this.category,
    required this.pieces,
  });
  final String product;
  final String category;
  final int pieces;
}

List<StockLine> _stockLinesForEntry(StockEntry entry) => entry.lines.isNotEmpty
    ? entry.lines
    : <StockLine>[
        StockLine(
          product: entry.product,
          category: entry.category,
          pieces: entry.pieces,
        ),
      ];

class _RecentActivityCard extends StatelessWidget {
  const _RecentActivityCard({required this.entry});
  final StockEntry entry;

  @override
  Widget build(BuildContext context) {
    final lines = _stockLinesForEntry(entry);
    final productLabel = lines.length > 1
        ? '${lines.first.product} + ${lines.length - 1} more'
        : lines.first.product;
    final movementLabel = lines.length > 1
        ? '${lines.length} products  •  ${entry.pieces} pieces  •  ${_shortWarehouse(entry.warehouse)}'
        : '${entry.pieces} pieces  •  ${_shortWarehouse(entry.warehouse)}';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ActivityDetailScreen(entry: entry),
          ),
        ),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              ProductThumbnail(product: lines.first.product),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Stock In',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      productLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: _ink),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      movementLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, color: _muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    entry.timeLabel,
                    style: const TextStyle(fontSize: 10, color: _muted),
                  ),
                  const SizedBox(height: 7),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: _green,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProductThumbnail extends StatelessWidget {
  const ProductThumbnail({super.key, required this.product});
  final String product;

  @override
  Widget build(BuildContext context) {
    final isMilk = product.toLowerCase().contains('milk');
    DemoProduct? catalogProduct;
    for (final candidate in _catalogProducts) {
      if (candidate.name.toLowerCase() == product.toLowerCase()) {
        catalogProduct = candidate;
        break;
      }
    }
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: const Color(0xFFE8F0E5),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFDDE7D9)),
      ),
      clipBehavior: Clip.antiAlias,
      child: catalogProduct != null
          ? _CatalogImage(product: catalogProduct, size: 68)
          : isMilk
          ? const _MilkBottleIllustration()
          : const Icon(Icons.inventory_2_rounded, color: _green, size: 30),
    );
  }
}

final List<DemoProduct> _addedProducts = <DemoProduct>[];

List<DemoProduct> get _catalogProducts => <DemoProduct>[
  ...demoProducts,
  ..._addedProducts,
];

DemoProduct _productFromJson(Map<dynamic, dynamic> json) => DemoProduct(
  id: '${json['id'] ?? 'p-local-${_addedProducts.length + 1}'}',
  name: '${json['name'] ?? 'Offline Product'}',
  sku: '${json['sku'] ?? 'LOCAL-${_addedProducts.length + 1}'}',
  category: '${json['category'] ?? 'Non-cooling'}',
  vendor: '${json['vendor'] ?? 'Fresh Farms Ltd.'}',
  warehouse: '${json['warehouse'] ?? 'Karachi Central Warehouse'}',
  pieces: (json['pieces'] as num?)?.toInt() ?? 0,
  reorderLevel: (json['reorderLevel'] as num?)?.toInt() ?? 20,
  unit: '${json['unit'] ?? 'piece'}',
  imagePath: '${json['imagePath'] ?? demoProducts.first.imagePath}',
);

Map<String, dynamic> _productToJson(DemoProduct product) => {
  'id': product.id,
  'name': product.name,
  'sku': product.sku,
  'category': product.category,
  'vendor': product.vendor,
  'warehouse': product.warehouse,
  'pieces': product.pieces,
  'reorderLevel': product.reorderLevel,
  'unit': product.unit,
  'imagePath': product.imagePath,
};

Future<void> _persistAddedProducts() async {
  await LocalInventoryDatabase.instance.replaceCatalogProducts(
    _addedProducts
        .map((product) => jsonEncode(_productToJson(product)))
        .toList(),
  );
}

List<StockEntry> _activityEntries({
  required String warehouse,
  List<StockEntry> savedEntries = const <StockEntry>[],
}) {
  final fallback = <StockEntry>[
    StockEntry(
      vendor: 'Fresh Farms Ltd.',
      warehouse: warehouse,
      product: 'Fresh Milk 1L',
      category: 'Cooling',
      pieces: 240,
      date: DateTime(2026, 11, 28),
      timeLabel: 'Just now',
    ),
    StockEntry(
      vendor: 'Dairy Delight',
      warehouse: warehouse,
      product: 'Yogurt 500g',
      category: 'Cooling',
      pieces: 120,
      date: DateTime(2026, 11, 28),
      timeLabel: 'Today, 09:26 AM',
    ),
    StockEntry(
      vendor: 'Fresh Farms Ltd.',
      warehouse: warehouse,
      product: 'Cheese 200g',
      category: 'Cooling',
      pieces: 60,
      date: DateTime(2026, 11, 27),
      timeLabel: 'Yesterday, 04:40 PM',
    ),
  ];
  if (savedEntries.isEmpty) return fallback;
  return <StockEntry>[...savedEntries, ...fallback.skip(1)];
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer({required this.activities, required this.onLogout});
  final List<StockEntry> activities;
  final VoidCallback onLogout;

  void _go(BuildContext context, Widget page) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => Drawer(
    backgroundColor: const Color(0xFFF8FAF8),
    child: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Row(
              children: [
                SizedBox(
                  width: 43,
                  height: 43,
                  child: CustomPaint(painter: _PremiumLogoPainter()),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Salesverse ',
                          style: TextStyle(
                            fontSize: 19,
                            color: _ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(
                          text: 'Admin',
                          style: TextStyle(
                            fontSize: 19,
                            color: _green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _line),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'OPERATIONS',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1,
                  color: _muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          _DrawerTile(
            icon: Icons.grid_view_rounded,
            label: 'Dashboard',
            onTap: () => Navigator.pop(context),
          ),
          _DrawerTile(
            icon: Icons.inventory_2_outlined,
            label: 'Products',
            onTap: () => _go(context, const ProductsScreen()),
          ),
          _DrawerTile(
            icon: Icons.south_west_rounded,
            label: 'Inventory Activity',
            onTap: () => _go(context, ActivityScreen(entries: activities)),
          ),
          _DrawerTile(
            icon: Icons.warehouse_outlined,
            label: 'Warehouses',
            onTap: () => _go(context, const WarehousesScreen()),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'ACCOUNT',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1,
                  color: _muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          _DrawerTile(
            icon: Icons.notifications_none_rounded,
            label: 'Notifications',
            onTap: () => _go(context, const NotificationsScreen()),
          ),
          _DrawerTile(
            icon: Icons.settings_outlined,
            label: 'Settings',
            onTap: () => _go(context, const SettingsScreen()),
          ),
          _DrawerTile(
            icon: Icons.logout_rounded,
            label: 'Log out',
            onTap: () {
              Navigator.pop(context);
              onLogout();
            },
          ),
          const Spacer(),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: _mint,
                  child: Icon(Icons.person_outline_rounded, color: _green),
                ),
                SizedBox(width: 11),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Alex Morgan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Inventory Operator',
                      style: TextStyle(fontSize: 11, color: _muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    dense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    leading: Icon(icon, color: _green, size: 22),
    title: Text(
      label,
      style: const TextStyle(
        color: _ink,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),
    trailing: const Icon(Icons.chevron_right_rounded, color: _muted, size: 19),
  );
}

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, required this.entries});
  final List<StockEntry> entries;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Inventory Activity',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    body: ListView(
      padding: EdgeInsets.fromLTRB(18, 12, 18, _screenBottomInset(context)),
      children: [
        const Text('All stock movements', style: TextStyle(color: _muted)),
        const SizedBox(height: 16),
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _RecentActivityCard(entry: entry),
          ),
      ],
    ),
  );
}

class ActivityDetailScreen extends StatelessWidget {
  const ActivityDetailScreen({super.key, required this.entry});
  final StockEntry entry;

  @override
  Widget build(BuildContext context) {
    final lines = _stockLinesForEntry(entry);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFE5F5E2),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(
          'Stock In details',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(18, 16, 18, _screenBottomInset(context)),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEAF7E9), Color(0xFFF7FBF6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: const Color(0xFFD5E8D2)),
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    color: _green,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Stock In recorded',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${lines.length} ${lines.length == 1 ? 'product' : 'products'}  •  ${entry.pieces} pieces',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(15, 8, 15, 8),
            decoration: _cardDecoration(),
            child: Column(
              children: [
                _ActivityFactRow(
                  icon: Icons.storefront_outlined,
                  label: 'Vendor',
                  value: entry.vendor,
                ),
                _ActivityFactRow(
                  icon: Icons.warehouse_outlined,
                  label: 'Warehouse',
                  value: entry.warehouse,
                ),
                _ActivityFactRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'Date',
                  value: _formatDate(entry.date),
                ),
                _ActivityFactRow(
                  icon: Icons.schedule_rounded,
                  label: 'Recorded',
                  value: entry.timeLabel,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text('Products received', style: _titleStyle(18)),
              const Spacer(),
              Text(
                '${lines.length} items',
                style: const TextStyle(
                  color: _greenDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ...lines.map(
            (line) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _ActivityProductCard(line: line),
            ),
          ),
          if (entry.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            const _FieldLabel('Notes'),
            const SizedBox(height: 7),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _line),
              ),
              child: Text(
                entry.notes,
                style: const TextStyle(color: _ink, height: 1.35),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActivityFactRow extends StatelessWidget {
  const _ActivityFactRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _mint,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _green, size: 17),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _ink,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ActivityProductCard extends StatelessWidget {
  const _ActivityProductCard({required this.line});
  final StockLine line;

  DemoProduct? _product() {
    for (final product in _catalogProducts) {
      if (product.name == line.product) return product;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final product = _product();
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          if (product != null)
            _CatalogImage(product: product, size: 62)
          else
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: _mint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.inventory_2_outlined, color: _green),
            ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.product,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product == null
                      ? line.category
                      : '${product.sku}  •  ${product.vendor}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
                const SizedBox(height: 7),
                if (product != null)
                  Row(
                    children: [
                      _StockBadge(label: product.productCategory),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          product.productSubcategory,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
            decoration: BoxDecoration(
              color: _mint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${line.pieces} pcs',
              style: const TextStyle(
                color: _greenDark,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String _query = '';
  String _filter = 'All';
  String _categoryFilter = 'All';
  String _subcategoryFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final categories = <String>{
      'All',
      ..._catalogProducts.map((product) => product.productCategory),
    }.toList();
    final subcategories = <String>{
      'All',
      ..._catalogProducts
          .where(
            (product) =>
                _categoryFilter == 'All' ||
                product.productCategory == _categoryFilter,
          )
          .map((product) => product.productSubcategory),
    }.toList();
    final products = _catalogProducts.where((product) {
      final matchesQuery =
          _query.isEmpty ||
          product.name.toLowerCase().contains(_query.toLowerCase()) ||
          product.sku.toLowerCase().contains(_query.toLowerCase());
      final matchesFilter = _filter == 'All' || product.storageType == _filter;
      final matchesCategory =
          _categoryFilter == 'All' ||
          product.productCategory == _categoryFilter;
      final matchesSubcategory =
          _subcategoryFilter == 'All' ||
          product.productSubcategory == _subcategoryFilter;
      return matchesQuery &&
          matchesFilter &&
          matchesCategory &&
          matchesSubcategory;
    }).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Products',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Add product',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const AddProductScreen(),
                ),
              );
              if (mounted) setState(() {});
            },
            icon: const Icon(Icons.add_circle_outline_rounded, color: _green),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(18, 8, 18, _screenBottomInset(context)),
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: _inputDecoration(
              hint: 'Search products or SKU',
              prefix: Icons.search_rounded,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in const ['All', 'Cooling', 'Non-cooling'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: _filter == filter,
                      onSelected: (_) => setState(() => _filter = filter),
                      selectedColor: _green,
                      labelStyle: TextStyle(
                        color: _filter == filter ? Colors.white : _muted,
                        fontWeight: FontWeight.w600,
                      ),
                      side: const BorderSide(color: _line),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Product categories',
              style: TextStyle(
                color: _muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 6),
          _TaxonomyChips(
            values: categories,
            selected: _categoryFilter,
            onChanged: (value) => setState(() {
              _categoryFilter = value;
              _subcategoryFilter = 'All';
            }),
          ),
          const SizedBox(height: 8),
          _TaxonomyChips(
            values: subcategories,
            selected: _subcategoryFilter,
            onChanged: (value) => setState(() => _subcategoryFilter = value),
          ),
          const SizedBox(height: 12),
          Text(
            '${products.length} products',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          for (final product in products)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ProductListCard(
                product: product,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ProductDetailsScreen(product: product),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class LowStockScreen extends StatelessWidget {
  const LowStockScreen({super.key, required this.warehouse});
  final String warehouse;

  @override
  Widget build(BuildContext context) {
    final products =
        _catalogProducts
            .where((product) => product.pieces <= product.reorderLevel)
            .toList()
          ..sort(
            (a, b) => (a.pieces - a.reorderLevel).compareTo(
              b.pieces - b.reorderLevel,
            ),
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Low Stock',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(18, 8, 18, _screenBottomInset(context)),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF6E9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF3D8AF)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFEBCB),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFD98212),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${products.length} products need attention',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Review reorder levels for $warehouse',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Replenishment queue',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (products.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: _cardDecoration(),
              child: const Column(
                children: [
                  Icon(Icons.check_circle_outline_rounded, color: _green),
                  SizedBox(height: 8),
                  Text(
                    'All products are above reorder level.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted),
                  ),
                ],
              ),
            )
          else
            for (final product in products)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ProductListCard(
                  product: product,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ProductDetailsScreen(product: product),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _ProductListCard extends StatelessWidget {
  const _ProductListCard({required this.product, required this.onTap});
  final DemoProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(13),
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          _CatalogImage(product: product, size: 62),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${product.sku}  •  ${product.vendor}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _StockBadge(label: product.productCategory),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${product.productSubcategory}  •  ${product.pieces} pieces',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: _muted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: _muted),
        ],
      ),
    ),
  );
}

class _TaxonomyChips extends StatelessWidget {
  const _TaxonomyChips({
    required this.values,
    required this.selected,
    required this.onChanged,
  });
  final List<String> values;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final value in values)
          Padding(
            padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(
              label: Text(value),
              selected: selected == value,
              onSelected: (_) => onChanged(value),
              selectedColor: _green,
              backgroundColor: Colors.white,
              side: BorderSide(color: selected == value ? _green : _line),
              labelStyle: TextStyle(
                color: selected == value ? Colors.white : _muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              showCheckmark: false,
            ),
          ),
      ],
    ),
  );
}

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
      color: _mint,
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 10,
        color: _greenDark,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

bool _isLocalImagePath(String path) =>
    path.startsWith('/') ||
    path.startsWith('file://') ||
    RegExp(r'^[A-Za-z]:[\\/]').hasMatch(path);

class _CatalogImage extends StatelessWidget {
  const _CatalogImage({required this.product, this.size = 76});
  final DemoProduct product;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF4E8),
      borderRadius: BorderRadius.circular(11),
    ),
    child: _isLocalImagePath(product.imagePath)
        ? Image.file(
            File(product.imagePath.replaceFirst('file://', '')),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Icon(
              Icons.broken_image_outlined,
              color: _green,
              size: size * .46,
            ),
          )
        : product.imagePath.isEmpty
        ? Icon(Icons.inventory_2_outlined, color: _green, size: size * .46)
        : product.imagePath.toLowerCase().endsWith('.svg')
        ? SvgPicture.asset(
            product.imagePath,
            fit: BoxFit.contain,
            placeholderBuilder: (_) => Icon(
              Icons.inventory_2_outlined,
              color: _green,
              size: size * .46,
            ),
          )
        : Image.asset(
            product.imagePath,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Icon(
              Icons.broken_image_outlined,
              color: _green,
              size: size * .46,
            ),
          ),
  );
}

class ProductDetailsScreen extends StatelessWidget {
  const ProductDetailsScreen({super.key, required this.product});
  final DemoProduct product;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Product Details',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    body: ListView(
      padding: EdgeInsets.fromLTRB(18, 12, 18, _screenBottomInset(context)),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CatalogImage(product: product, size: 104),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: _titleStyle(22)),
                  const SizedBox(height: 5),
                  Text(product.sku, style: const TextStyle(color: _muted)),
                  const SizedBox(height: 10),
                  _StockBadge(label: product.storageType),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: _DetailMetric(
                title: 'Available',
                value: '${product.pieces}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DetailMetric(
                title: 'Reorder at',
                value: '${product.reorderLevel}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              _ReviewRow(label: 'Vendor', value: product.vendor),
              _ReviewRow(label: 'Warehouse', value: product.warehouse),
              _ReviewRow(label: 'Storage', value: product.storageType),
              _ReviewRow(label: 'Category', value: product.category),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _PrimaryButton(
          label: 'Inventory In',
          icon: Icons.south_west_rounded,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => InventoryInScreen(
                warehouse: product.warehouse,
                onSave: (_) {},
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({required this.title, required this.value});
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 8),
        Text(value, style: _titleStyle(24)),
      ],
    ),
  );
}

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _name = TextEditingController();
  final _sku = TextEditingController();
  final _pieces = TextEditingController(text: '100');
  final _reorder = TextEditingController(text: '20');
  String _vendor = 'Fresh Farms Ltd.';
  String _storage = 'Cooling';
  String _warehouse = 'Karachi Central Warehouse';
  String _imagePath = '';

  @override
  void initState() {
    super.initState();
    _imagePath = demoProducts.first.imagePath;
  }

  @override
  void dispose() {
    _name.dispose();
    _sku.dispose();
    _pieces.dispose();
    _reorder.dispose();
    super.dispose();
  }

  Future<void> _chooseVendor() async {
    final vendor = await _showVendorPicker(context, selected: _vendor);
    if (vendor != null && mounted) setState(() => _vendor = vendor);
  }

  Future<void> _chooseWarehouse() async {
    final warehouse = await _showWarehousePicker(context, selected: _warehouse);
    if (warehouse != null && mounted) setState(() => _warehouse = warehouse);
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
      maxWidth: 1400,
    );
    if (picked == null) return;
    final directory = await getApplicationDocumentsDirectory();
    final extension = picked.path.contains('.')
        ? picked.path.substring(picked.path.lastIndexOf('.'))
        : '.jpg';
    final destination = File(
      '${directory.path}/product_${DateTime.now().millisecondsSinceEpoch}$extension',
    );
    final stored = await File(picked.path).copy(destination.path);
    if (mounted) setState(() => _imagePath = stored.path);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    _addedProducts.add(
      DemoProduct(
        id: 'p-new-${_addedProducts.length + 1}',
        name: _name.text.trim(),
        sku: _sku.text.trim().isEmpty
            ? 'NEW-${_addedProducts.length + 1}'.padLeft(7, '0')
            : _sku.text.trim(),
        vendor: _vendor,
        category: _storage,
        pieces: int.tryParse(_pieces.text) ?? 0,
        reorderLevel: int.tryParse(_reorder.text) ?? 20,
        unit: 'piece',
        warehouse: _warehouse,
        imagePath: _imagePath,
      ),
    );
    await _persistAddedProducts();
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Add Product',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    body: ListView(
      padding: EdgeInsets.fromLTRB(18, 10, 18, _screenBottomInset(context)),
      children: [
        const Text('Product information', style: TextStyle(color: _muted)),
        const SizedBox(height: 15),
        const _FieldLabel('Product name *'),
        const SizedBox(height: 7),
        TextField(
          controller: _name,
          decoration: _inputDecoration(
            hint: 'e.g., Fresh Milk 1L',
            prefix: Icons.inventory_2_outlined,
          ),
        ),
        const SizedBox(height: 14),
        const _FieldLabel('SKU / code'),
        const SizedBox(height: 7),
        TextField(
          controller: _sku,
          decoration: _inputDecoration(
            hint: 'e.g., FM-1L-001',
            prefix: Icons.qr_code_2_rounded,
          ),
        ),
        const SizedBox(height: 14),
        const _FieldLabel('Vendor'),
        const SizedBox(height: 7),
        _PremiumChoiceField(
          value: _vendor,
          icon: Icons.storefront_outlined,
          onTap: _chooseVendor,
        ),
        const SizedBox(height: 14),
        const _FieldLabel('Storage type'),
        const SizedBox(height: 7),
        _CategorySelector(
          value: _storage,
          onChanged: (value) => setState(() => _storage = value),
        ),
        const SizedBox(height: 14),
        const _FieldLabel('Warehouse'),
        const SizedBox(height: 7),
        _PremiumChoiceField(
          value: _warehouse,
          icon: Icons.warehouse_outlined,
          onTap: _chooseWarehouse,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(child: _FieldLabel('Product image')),
            Text(
              'Stored offline',
              style: TextStyle(
                color: _greenDark,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: demoProducts.take(5).length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 9),
            itemBuilder: (context, index) {
              if (index == 0) {
                final selected = !_imagePath.startsWith('assets/');
                return InkWell(
                  onTap: _pickImage,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 84,
                    decoration: BoxDecoration(
                      color: _mint,
                      border: Border.all(
                        color: selected ? _green : const Color(0xFFCDE5D0),
                        width: selected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _isLocalImagePath(_imagePath)
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(_imagePath),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.broken_image_outlined,
                                color: _green,
                              ),
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.add_photo_alternate_outlined,
                                color: _green,
                                size: 27,
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'Upload',
                                style: TextStyle(
                                  color: _greenDark,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                  ),
                );
              }
              final product = demoProducts[index];
              final selected = product.imagePath == _imagePath;
              return InkWell(
                onTap: () => setState(() => _imagePath = product.imagePath),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: selected ? _green : _line,
                      width: selected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _CatalogImage(product: product, size: 76),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FieldLabel('Opening pieces'),
                  const SizedBox(height: 7),
                  TextField(
                    controller: _pieces,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration(
                      hint: '100',
                      prefix: Icons.numbers_rounded,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FieldLabel('Reorder level'),
                  const SizedBox(height: 7),
                  TextField(
                    controller: _reorder,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration(
                      hint: '20',
                      prefix: Icons.warning_amber_rounded,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _PrimaryButton(
          label: 'Save Product',
          icon: Icons.check_rounded,
          onPressed: _save,
        ),
      ],
    ),
  );
}

class WarehousesScreen extends StatelessWidget {
  const WarehousesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Warehouses',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    body: ListView(
      padding: EdgeInsets.fromLTRB(18, 18, 18, _screenBottomInset(context)),
      children: [
        for (final warehouse in const [
          'Karachi Central Warehouse',
          'Lahore Distribution Center',
          'Islamabad Cold Store',
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: _cardDecoration(),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _mint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.warehouse_outlined, color: _green),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          warehouse,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Active stock location  •  1,248 items',
                          style: TextStyle(fontSize: 11, color: _muted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _muted),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _filter = 'All';
  bool _allRead = false;

  static const _items = <_DummyNotification>[
    _DummyNotification(
      icon: Icons.inventory_2_outlined,
      title: 'Stock In completed',
      detail: 'Fresh Milk 1L • 240 pieces added',
      time: 'Just now',
      type: 'Stock',
      unread: true,
    ),
    _DummyNotification(
      icon: Icons.warning_amber_rounded,
      title: 'Low stock alert',
      detail: 'Cheese 200g has reached reorder level',
      time: 'Today, 09:26 AM',
      type: 'Alerts',
      unread: true,
    ),
    _DummyNotification(
      icon: Icons.warehouse_outlined,
      title: 'Warehouse selected',
      detail: 'Karachi Central Warehouse is active',
      time: 'Yesterday, 04:40 PM',
      type: 'System',
    ),
    _DummyNotification(
      icon: Icons.check_circle_outline_rounded,
      title: 'Daily inventory synced',
      detail: '25 products are available offline',
      time: 'Yesterday, 09:10 AM',
      type: 'System',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final notifications = _items
        .where((item) => _filter == 'All' || item.type == _filter)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() => _allRead = true),
            child: const Text(
              'Mark all read',
              style: TextStyle(
                color: _greenDark,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(18, 14, 18, _screenBottomInset(context)),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_green, _greenDark]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_active_outlined,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _allRead
                            ? 'You are all caught up'
                            : 'Stay on top of stock',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _allRead
                            ? 'No unread notifications'
                            : '2 unread updates need your attention',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .82),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['All', 'Stock', 'Alerts', 'System']
                  .map(
                    (filter) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: _filter == filter,
                        onSelected: (_) => setState(() => _filter = filter),
                        selectedColor: _green,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: _filter == filter ? _green : _line,
                        ),
                        labelStyle: TextStyle(
                          color: _filter == filter ? Colors.white : _muted,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        showCheckmark: false,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          for (final notification in notifications)
            _NotificationTile(notification: notification, muted: _allRead),
        ],
      ),
    );
  }
}

class _DummyNotification {
  const _DummyNotification({
    required this.icon,
    required this.title,
    required this.detail,
    required this.time,
    required this.type,
    this.unread = false,
  });
  final IconData icon;
  final String title;
  final String detail;
  final String time;
  final String type;
  final bool unread;
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, this.muted = false});
  final _DummyNotification notification;
  final bool muted;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: notification.unread && !muted
            ? const Color(0xFFF2FAF1)
            : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: notification.unread && !muted
              ? const Color(0xFFB6DDBA)
              : _line,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: notification.unread && !muted
                  ? _mint
                  : const Color(0xFFF1F4F1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(notification.icon, color: _green),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        notification.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _ink,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (notification.unread && !muted)
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: _green,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  notification.detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
                const SizedBox(height: 6),
                Text(
                  notification.time,
                  style: const TextStyle(
                    fontSize: 10,
                    color: _muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: _muted),
        ],
      ),
    ),
  );
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Settings',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    body: ListView(
      padding: EdgeInsets.fromLTRB(18, 18, 18, _screenBottomInset(context)),
      children: [
        const _SettingsRow(
          icon: Icons.person_outline_rounded,
          title: 'Profile',
          detail: 'Alex Morgan • Inventory Operator',
        ),
        const _SettingsRow(
          icon: Icons.palette_outlined,
          title: 'Appearance',
          detail: 'Light theme • Green accent',
        ),
        const _SettingsRow(
          icon: Icons.cloud_off_outlined,
          title: 'Data mode',
          detail: 'Offline demo data enabled',
        ),
        const _SettingsRow(
          icon: Icons.info_outline_rounded,
          title: 'App version',
          detail: 'Salesverse Admin 1.0.0',
        ),
      ],
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Icon(icon, color: _green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: _muted),
        ],
      ),
    ),
  );
}

class _MilkBottleIllustration extends StatelessWidget {
  const _MilkBottleIllustration();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.bottomCenter,
    children: [
      Positioned(
        bottom: 8,
        child: Container(
          width: 52,
          height: 20,
          decoration: BoxDecoration(
            color: const Color(0xFFB58B58),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: const Color(0xFF9F784A)),
          ),
        ),
      ),
      Positioned(
        bottom: 12,
        child: Row(
          children: [
            _Bottle(color: const Color(0xFFF9FCF8)),
            const SizedBox(width: 3),
            _Bottle(color: Colors.white),
            const SizedBox(width: 3),
            _Bottle(color: const Color(0xFFF7FAF7)),
          ],
        ),
      ),
    ],
  );
}

class _Bottle extends StatelessWidget {
  const _Bottle({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 14,
    height: 40,
    decoration: BoxDecoration(
      color: color,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(5),
        bottom: Radius.circular(3),
      ),
      border: Border.all(color: const Color(0xFFD6DED4)),
    ),
    child: Column(
      children: [
        Container(
          width: 7,
          height: 6,
          margin: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF168247),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 7),
        Container(height: 9, color: const Color(0xFFDDEEDC)),
      ],
    ),
  );
}

class _WarehouseSelector extends StatelessWidget {
  const _WarehouseSelector({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => _PremiumChoiceField(
    value: value,
    icon: Icons.warehouse_outlined,
    onTap: () async {
      final warehouse = await _showWarehousePicker(context, selected: value);
      if (warehouse != null) onChanged(warehouse);
    },
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.tint,
    required this.trend,
    required this.onTap,
    this.warning = false,
  });
  final String title;
  final String value;
  final IconData icon;
  final Color tint;
  final String trend;
  final VoidCallback onTap;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final accent = warning ? const Color(0xFFD98212) : _green;
    final valueColor = warning ? const Color(0xFFBE4A37) : _ink;
    return Semantics(
      button: true,
      label: '$title, $value. $trend. Double tap to view details.',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Ink(
            height: 128,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: _line),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: warning ? const Color(0xFFFFF4E3) : _mint,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(icon, size: 16, color: accent),
                    ),
                    const Spacer(),
                    Icon(Icons.arrow_outward_rounded, size: 14, color: accent),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10.5,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: valueColor,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Icon(
                      warning
                          ? Icons.priority_high_rounded
                          : Icons.trending_up_rounded,
                      size: 12,
                      color: accent,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        trend,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: warning ? valueColor : _greenDark,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeeklyStockCard extends StatelessWidget {
  const _WeeklyStockCard();
  static const _values = [34.0, 52.0, 46.0, 73.0, 68.0, 86.0, 59.0];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bar_chart_rounded, size: 18, color: _green),
            const SizedBox(width: 7),
            Text('Weekly Stock In', style: _titleStyle(14)),
            const Spacer(),
            const Text(
              'Last 7 days',
              style: TextStyle(fontSize: 10, color: _muted),
            ),
            const Icon(Icons.expand_more_rounded, size: 16, color: _muted),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 126,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(_values.length, (index) {
              final height = _values[index] * 0.9;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        _values[index].toInt().toString(),
                        style: const TextStyle(fontSize: 9, color: _muted),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: height,
                        constraints: const BoxConstraints(maxHeight: 82),
                        decoration: BoxDecoration(
                          color: index == 5 ? _green : const Color(0xFF70B377),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _days[index],
                        style: const TextStyle(fontSize: 9, color: _muted),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    ),
  );
}

Future<String?> _showVendorPicker(
  BuildContext context, {
  required String selected,
}) async {
  await Future<void>.delayed(const Duration(milliseconds: 120));
  if (!context.mounted) return null;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _VendorPickerSheet(selected: selected),
  );
}

Future<String?> _showWarehousePicker(
  BuildContext context, {
  required String selected,
}) async {
  await Future<void>.delayed(const Duration(milliseconds: 120));
  if (!context.mounted) return null;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SearchChoiceSheet(
      title: 'Select warehouse',
      subtitle: 'Choose where this stock will be stored',
      options: demoWarehouses,
      selected: selected,
      icon: Icons.warehouse_outlined,
    ),
  );
}

class _SearchChoiceSheet extends StatefulWidget {
  const _SearchChoiceSheet({
    required this.title,
    required this.subtitle,
    required this.options,
    required this.selected,
    required this.icon,
  });
  final String title;
  final String subtitle;
  final List<String> options;
  final String selected;
  final IconData icon;

  @override
  State<_SearchChoiceSheet> createState() => _SearchChoiceSheetState();
}

class _SearchChoiceSheetState extends State<_SearchChoiceSheet> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final options = widget.options
        .where(
          (option) => query.isEmpty || option.toLowerCase().contains(query),
        )
        .toList();
    return FractionallySizedBox(
      heightFactor: .62,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF8FBF7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Color(0xFFD2DBD2),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 14, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.subtitle,
                            style: const TextStyle(fontSize: 12, color: _muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: _muted),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText:
                        'Search ${widget.title.toLowerCase().replaceFirst('select ', '')}',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9AA69D),
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded, color: _green),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _green, width: 1.5),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: options.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 9),
                  itemBuilder: (_, index) {
                    final option = options[index];
                    final selected = option == widget.selected;
                    return InkWell(
                      onTap: () => Navigator.pop(context, option),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: selected ? _mint : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? const Color(0xFF9ED1A5) : _line,
                            width: selected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 43,
                              height: 43,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F6EF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(widget.icon, color: _green, size: 22),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    option,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: _ink,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  const Text(
                                    'Active stock location',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.chevron_right_rounded,
                              color: selected ? _green : _muted,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PremiumChoiceField extends StatelessWidget {
  const _PremiumChoiceField({
    required this.value,
    required this.icon,
    required this.onTap,
  });
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _mint,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: _green, size: 22),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _muted,
              size: 25,
            ),
          ],
        ),
      ),
    ),
  );
}

class _VendorPickerSheet extends StatefulWidget {
  const _VendorPickerSheet({required this.selected});
  final String selected;

  @override
  State<_VendorPickerSheet> createState() => _VendorPickerSheetState();
}

class _VendorPickerSheetState extends State<_VendorPickerSheet> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = <String>[
      ...demoVendors,
      if (!demoVendors.contains(widget.selected)) widget.selected,
    ];
    final query = _search.text.trim().toLowerCase();
    final filtered = options
        .where(
          (vendor) => query.isEmpty || vendor.toLowerCase().contains(query),
        )
        .toList();
    final canUseCustom =
        query.isNotEmpty &&
        !options.any((vendor) => vendor.toLowerCase() == query);
    return FractionallySizedBox(
      heightFactor: .72,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF8FBF7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Color(0xFFD2DBD2),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 14, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select vendor',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Choose a saved vendor or type a new one',
                            style: TextStyle(fontSize: 12, color: _muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: _muted),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: 'Search or write vendor name',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9AA69D),
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded, color: _green),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _search.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded, size: 19),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _green, width: 1.5),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    if (canUseCustom)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: _vendorOption(
                          label: _search.text.trim(),
                          custom: true,
                        ),
                      ),
                    for (final vendor in filtered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: _vendorOption(label: vendor),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _vendorOption({required String label, bool custom = false}) {
    final selected = label == widget.selected;
    return InkWell(
      onTap: () => Navigator.pop(context, label),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: selected ? _mint : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF9ED1A5) : _line,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: custom
                    ? const Color(0xFFE8F0E5)
                    : const Color(0xFFF1F6EF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                custom
                    ? Icons.add_business_outlined
                    : Icons.storefront_outlined,
                color: _green,
                size: 22,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    custom ? 'Use this vendor' : label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    custom ? label : 'Saved supplier',
                    style: const TextStyle(fontSize: 11, color: _muted),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              color: selected ? _green : _muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Row(
      children: [
        Expanded(child: _categoryOption('Cooling', Icons.ac_unit_rounded)),
        Expanded(
          child: _categoryOption('Non-cooling', Icons.thermostat_rounded),
        ),
      ],
    ),
  );

  Widget _categoryOption(String label, IconData icon) {
    final selected = value == label;
    return InkWell(
      onTap: () => onChanged(label),
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? _green : Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: selected ? Colors.white : _muted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : _muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _addProductChoice = '__add_product__';

class _ProductPickerSheet extends StatefulWidget {
  const _ProductPickerSheet({
    required this.products,
    required this.selectedName,
  });
  final List<DemoProduct> products;
  final String selectedName;

  @override
  State<_ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends State<_ProductPickerSheet> {
  final _search = TextEditingController();
  String _filter = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final filtered = widget.products.where((product) {
      final matchesQuery =
          query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.sku.toLowerCase().contains(query) ||
          product.vendor.toLowerCase().contains(query);
      final matchesFilter = _filter == 'All' || product.storageType == _filter;
      return matchesQuery && matchesFilter;
    }).toList();
    return FractionallySizedBox(
      heightFactor: .9,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF8FBF7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD2DBD2),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 14, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select product',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Choose from your offline catalog',
                            style: TextStyle(fontSize: 12, color: _muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: _muted),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search name, SKU or vendor',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9AA69D),
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded, color: _green),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _search.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded, size: 19),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _green, width: 1.5),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  children: ['All', 'Cooling', 'Non-cooling']
                      .map(
                        (filter) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(filter),
                            selected: _filter == filter,
                            onSelected: (_) => setState(() => _filter = filter),
                            selectedColor: _green,
                            backgroundColor: Colors.white,
                            side: BorderSide(
                              color: _filter == filter ? _green : _line,
                            ),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _filter == filter ? Colors.white : _muted,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            showCheckmark: false,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: InkWell(
                  onTap: () => Navigator.pop(context, _addProductChoice),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: _mint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCDE5D0)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.add_circle_outline_rounded,
                          color: _green,
                          size: 21,
                        ),
                        SizedBox(width: 9),
                        Text(
                          'Add a new product',
                          style: TextStyle(
                            color: _greenDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        Spacer(),
                        Icon(Icons.chevron_right_rounded, color: _green),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No products found',
                          style: TextStyle(
                            color: _muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final product = filtered[index];
                          final selected = product.name == widget.selectedName;
                          return InkWell(
                            onTap: () => Navigator.pop(context, product),
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFFEAF5E9)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFF9ED1A5)
                                      : _line,
                                  width: selected ? 1.4 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  _CatalogImage(product: product, size: 54),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: _ink,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${product.sku}  •  ${product.vendor}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: _muted,
                                            fontSize: 10,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            _StockBadge(
                                              label: product.storageType,
                                            ),
                                            const SizedBox(width: 7),
                                            Text(
                                              '${product.pieces} pieces',
                                              style: const TextStyle(
                                                color: _muted,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    selected
                                        ? Icons.check_circle_rounded
                                        : Icons.chevron_right_rounded,
                                    color: selected ? _green : _muted,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressSteps extends StatelessWidget {
  const _ProgressSteps({required this.current});
  final int current;

  @override
  Widget build(BuildContext context) {
    const labels = ['Details', 'Review', 'Complete'];
    return Row(
      children: List.generate(labels.length, (index) {
        final active = index <= current;
        return Expanded(
          child: Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? _green : const Color(0xFFF0F2F0),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: active ? Colors.white : _muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    labels[index],
                    style: TextStyle(
                      color: active ? _greenDark : _muted,
                      fontSize: 11,
                      fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
              if (index < labels.length - 1)
                Expanded(
                  child: Container(
                    height: 1,
                    margin: const EdgeInsets.only(
                      left: 8,
                      right: 8,
                      bottom: 20,
                    ),
                    color: const Color(0xFFD8DFD8),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _PremiumLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(w * .27),
    );
    canvas.drawShadow(
      Path()..addRRect(rect),
      const Color(0x55075D32),
      w * .08,
      true,
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF16A05A), Color(0xFF075D32)],
        ).createShader(Offset.zero & size),
    );

    final mark = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final s = Path()
      ..moveTo(w * .70, h * .29)
      ..cubicTo(w * .58, h * .21, w * .30, h * .22, w * .30, h * .37)
      ..cubicTo(w * .30, h * .49, w * .68, h * .43, w * .68, h * .59)
      ..cubicTo(w * .68, h * .76, w * .40, h * .79, w * .27, h * .68);
    canvas.drawPath(s, mark);
    canvas.drawCircle(
      Offset(w * .76, h * .76),
      w * .055,
      Paint()..color = const Color(0xFFB7E7B5),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 34, this.compact = false});
  final double size;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      child: CustomPaint(
        size: Size.square(size),
        painter: _PremiumLogoPainter(),
      ),
    );
    if (compact) {
      return const Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Salesverse ',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
            ),
            TextSpan(
              text: 'Admin',
              style: TextStyle(color: _green, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        style: TextStyle(fontSize: 16),
      );
    }
    return Column(
      children: [
        mark,
        const SizedBox(height: 10),
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Salesverse ',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: 'Admin',
                style: TextStyle(color: _green, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          style: TextStyle(fontSize: 22),
        ),
        const SizedBox(height: 3),
        const Text(
          'Inventory Inward App',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailing,
  });
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 50,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 9)],
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 6),
            Icon(trailing, size: 20),
          ],
        ],
      ),
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      color: _ink,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
  );
}

InputDecoration _inputDecoration({
  required String hint,
  IconData? prefix,
  Widget? suffix,
}) => InputDecoration(
  hintText: hint.isEmpty ? null : hint,
  hintStyle: const TextStyle(color: Color(0xFF98A29B), fontSize: 13),
  prefixIcon: prefix == null ? null : Icon(prefix, size: 19, color: _green),
  suffixIcon: suffix,
  filled: true,
  fillColor: Colors.white,
  contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: const BorderSide(color: _line),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: const BorderSide(color: _line),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: const BorderSide(color: _green, width: 1.4),
  ),
  errorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: const BorderSide(color: Color(0xFFD44E43)),
  ),
);

BoxDecoration _cardDecoration() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(13),
  border: Border.all(color: _line),
);

TextStyle _titleStyle(double size) => TextStyle(
  color: _ink,
  fontSize: size,
  fontWeight: FontWeight.w700,
  letterSpacing: -.35,
);

String _formatDate(DateTime date) =>
    '${date.day} ${_month(date.month)} ${date.year}';

String _month(int month) => const [
  '',
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month];

String _shortWarehouse(String name) =>
    name == 'Karachi Central Warehouse' ? 'Karachi Central WH' : name;
