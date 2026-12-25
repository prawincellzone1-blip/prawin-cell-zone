import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as p;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  await ShopDatabase.instance.database;
  runApp(const PrawinCellZoneApp());
}

class PrawinCellZoneApp extends StatelessWidget {
  const PrawinCellZoneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Prawin Cell Zone',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2457A7)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF5F7FB),
          foregroundColor: Color(0xFF17243A),
          elevation: 0,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
      home: const HomeShell(),
    );
  }
}

class ShopDatabase {
  ShopDatabase._();
  static final instance = ShopDatabase._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'prawin_cell_zone.db');
    _db = await openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE products(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          model TEXT NOT NULL DEFAULT '',
          colour TEXT NOT NULL DEFAULT '',
          quantity INTEGER NOT NULL DEFAULT 0,
          buy_price REAL NOT NULL DEFAULT 0,
          sell_price REAL NOT NULL DEFAULT 0,
          reorder_level INTEGER NOT NULL DEFAULT 2,
          updated_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE repair_jobs(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          job_code TEXT NOT NULL,
          customer TEXT NOT NULL,
          phone TEXT NOT NULL,
          device TEXT NOT NULL,
          issue TEXT NOT NULL,
          condition_note TEXT NOT NULL DEFAULT '',
          status TEXT NOT NULL DEFAULT 'Received',
          estimate REAL NOT NULL DEFAULT 0,
          advance REAL NOT NULL DEFAULT 0,
          created_at TEXT NOT NULL
        )
      ''');
    });
    return _db!;
  }

  Future<List<Map<String, Object?>>> products() async =>
      (await database).query('products', orderBy: 'name COLLATE NOCASE');

  Future<void> saveProduct(Map<String, Object?> product) async {
    await (await database).insert('products', product,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> changeStock(int id, int delta) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE products SET quantity = MAX(0, quantity + ?), updated_at = ? WHERE id = ?',
      [delta, DateTime.now().toIso8601String(), id],
    );
  }

  Future<List<Map<String, Object?>>> repairJobs() async =>
      (await database).query('repair_jobs', orderBy: 'id DESC');

  Future<void> addRepair(Map<String, Object?> job) async {
    await (await database).insert('repair_jobs', job);
  }

  Future<void> updateRepairStatus(int id, String status) async {
    await (await database).update('repair_jobs', {'status': status},
        where: 'id = ?', whereArgs: [id]);
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  final pages = const [
    DashboardPage(),
    InventoryPage(),
    RepairsPage(),
    PlaceholderPage(title: 'Billing', subtitle: 'GST and non-GST billing is planned for the next milestone.'),
    PlaceholderPage(title: 'Customers & Suppliers', subtitle: 'Customer and supplier ledgers are planned for the next milestone.'),
    PlaceholderPage(title: 'Reports', subtitle: 'Sales, profit, stock and technician reports are planned for the next milestone.'),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.phone_android_rounded, color: Color(0xFF2457A7)),
          SizedBox(width: 10),
          Text('Prawin Cell Zone', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              avatar: const Icon(Icons.cloud_off, size: 16),
              label: const Text('Offline mode'),
              backgroundColor: const Color(0xFFE8EEF8),
            ),
          )
        ],
      ),
      body: Row(children: [
        if (wide)
          NavigationRail(
            selectedIndex: index,
            onDestinationSelected: (v) => setState(() => index = v),
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), label: Text('Home')),
              NavigationRailDestination(icon: Icon(Icons.inventory_2_outlined), label: Text('Stock')),
              NavigationRailDestination(icon: Icon(Icons.build_outlined), label: Text('Repairs')),
              NavigationRailDestination(icon: Icon(Icons.receipt_long_outlined), label: Text('Billing')),
              NavigationRailDestination(icon: Icon(Icons.people_outline), label: Text('People')),
              NavigationRailDestination(icon: Icon(Icons.bar_chart_outlined), label: Text('Reports')),
            ],
          ),
        Expanded(child: IndexedStack(index: index, children: pages)),
      ]),
      bottomNavigationBar: wide ? null : NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Stock'),
          NavigationDestination(icon: Icon(Icons.build_outlined), label: 'Repairs'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Billing'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'People'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), label: 'Reports'),
        ],
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Future<Map<String, int>> load() async {
    final products = await ShopDatabase.instance.products();
    final jobs = await ShopDatabase.instance.repairJobs();
    return {
      'products': products.length,
      'units': products.fold<int>(0, (a, b) => a + (b['quantity'] as int)),
      'low': products.where((e) => (e['quantity'] as int) <= (e['reorder_level'] as int)).length,
      'repairs': jobs.where((e) => e['status'] != 'Delivered').length,
    };
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, int>>(
    future: load(),
    builder: (context, snap) {
      final v = snap.data ?? {'products': 0, 'units': 0, 'low': 0, 'repairs': 0};
      return ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Shop overview', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Your daily shop activity at a glance.', style: TextStyle(color: Colors.blueGrey.shade600)),
        const SizedBox(height: 20),
        GridView.count(
          crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2,
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.55,
          children: [
            MetricCard(label: 'Products', value: '${v['products']}', icon: Icons.inventory_2_outlined),
            MetricCard(label: 'Stock units', value: '${v['units']}', icon: Icons.warehouse_outlined),
            MetricCard(label: 'Low stock', value: '${v['low']}', icon: Icons.warning_amber_rounded),
            MetricCard(label: 'Open repairs', value: '${v['repairs']}', icon: Icons.build_outlined),
          ],
        ),
        const SizedBox(height: 22),
        const Text('Quick notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        const InfoTile(icon: Icons.sync, title: 'Offline-first starter', text: 'Inventory and repair records are stored locally on this device. Cloud sync is not connected yet.'),
        const InfoTile(icon: Icons.security, title: 'Owner and employee access', text: 'Login accounts and permission controls will be added in a later development milestone.'),
      ]);
    },
  );
}

class MetricCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const MetricCard({super.key, required this.label, required this.value, required this.icon});
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0, child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(icon, color: const Color(0xFF2457A7)),
        Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        Text(label, style: TextStyle(color: Colors.blueGrey.shade600)),
      ],
    )),
  );
}

class InfoTile extends StatelessWidget {
  final IconData icon;
  final String title, text;
  const InfoTile({super.key, required this.icon, required this.title, required this.text});
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0, child: ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFFE8EEF8), child: Icon(icon, color: const Color(0xFF2457A7))),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(text),
    ),
  );
}

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});
  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  String query = '';
  Future<void> refresh() async => setState(() {});
  Future<void> addProduct() async {
    final result = await showDialog<Map<String, Object?>>(context: context, builder: (_) => const ProductDialog());
    if (result != null) {
      await ShopDatabase.instance.saveProduct(result);
      await refresh();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, Object?>>>(
    future: ShopDatabase.instance.products(),
    builder: (context, snap) {
      final all = snap.data ?? [];
      final items = all.where((e) => '${e['name']} ${e['model']} ${e['colour']}'.toLowerCase().contains(query.toLowerCase())).toList();
      return ListView(padding: const EdgeInsets.all(20), children: [
        Row(children: [
          const Expanded(child: Text('Inventory', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800))),
          FilledButton.icon(onPressed: addProduct, icon: const Icon(Icons.add), label: const Text('Add item')),
        ]),
        const SizedBox(height: 14),
        TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search product, model or colour'), onChanged: (v) => setState(() => query = v)),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('No products yet. Tap “Add item” to create your first stock item.')))
        else
          ...items.map((item) {
            final qty = item['quantity'] as int;
            final low = qty <= (item['reorder_level'] as int);
            return Card(elevation: 0, child: ListTile(
              title: Text(item['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${item['model']} • ${item['colour']}\\nBuy ₹${item['buy_price']}  |  Sell ₹${item['sell_price']}'),
              isThreeLine: true,
              leading: CircleAvatar(child: Text('$qty')),
              trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(low ? 'Low stock' : 'In stock', style: TextStyle(fontSize: 11, color: low ? Colors.red : Colors.green)),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.remove_circle_outline), onPressed: () async { await ShopDatabase.instance.changeStock(item['id'] as int, -1); await refresh(); }),
                  IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.add_circle_outline), onPressed: () async { await ShopDatabase.instance.changeStock(item['id'] as int, 1); await refresh(); }),
                ]),
              ]),
            ));
          }),
      ]);
    },
  );
}

class ProductDialog extends StatefulWidget {
  const ProductDialog({super.key});
  @override
  State<ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<ProductDialog> {
  final name = TextEditingController(), model = TextEditingController(), colour = TextEditingController();
  final qty = TextEditingController(text: '0'), buy = TextEditingController(text: '0'), sell = TextEditingController(text: '0'), reorder = TextEditingController(text: '2');
  @override
  void dispose() { name.dispose(); model.dispose(); colour.dispose(); qty.dispose(); buy.dispose(); sell.dispose(); reorder.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add inventory item'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Product name *')),
      const SizedBox(height: 8), TextField(controller: model, decoration: const InputDecoration(labelText: 'Model / brand')),
      const SizedBox(height: 8), TextField(controller: colour, decoration: const InputDecoration(labelText: 'Colour / variation')),
      const SizedBox(height: 8), TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Opening quantity')),
      const SizedBox(height: 8), TextField(controller: buy, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Purchase price')),
      const SizedBox(height: 8), TextField(controller: sell, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Selling price')),
      const SizedBox(height: 8), TextField(controller: reorder, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Low-stock alert level')),
    ])),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: () {
        if (name.text.trim().isEmpty) return;
        Navigator.pop(context, {
          'name': name.text.trim(), 'model': model.text.trim(), 'colour': colour.text.trim(),
          'quantity': int.tryParse(qty.text) ?? 0, 'buy_price': double.tryParse(buy.text) ?? 0,
          'sell_price': double.tryParse(sell.text) ?? 0, 'reorder_level': int.tryParse(reorder.text) ?? 2,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }, child: const Text('Save item')),
    ],
  );
}

class RepairsPage extends StatefulWidget {
  const RepairsPage({super.key});
  @override
  State<RepairsPage> createState() => _RepairsPageState();
}

class _RepairsPageState extends State<RepairsPage> {
  static const statuses = ['Received', 'Pending diagnosis', 'Under repair', 'Ready for delivery', 'Delivered'];
  Future<void> addJob() async {
    final result = await showDialog<Map<String, Object?>>(context: context, builder: (_) => const RepairDialog());
    if (result != null) {
      await ShopDatabase.instance.addRepair(result);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, Object?>>>(
    future: ShopDatabase.instance.repairJobs(),
    builder: (context, snap) {
      final jobs = snap.data ?? [];
      return ListView(padding: const EdgeInsets.all(20), children: [
        Row(children: [
          const Expanded(child: Text('Mobile repairs', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800))),
          FilledButton.icon(onPressed: addJob, icon: const Icon(Icons.add), label: const Text('New job')),
        ]),
        const SizedBox(height: 12),
        if (jobs.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('No repair jobs yet. Create a job card when a customer hands over a phone.'))),
        ...jobs.map((j) => Card(elevation: 0, child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('${j['job_code']} • ${j['device']}', style: const TextStyle(fontWeight: FontWeight.w800))),
              PopupMenuButton<String>(
                tooltip: 'Change status',
                onSelected: (s) async { await ShopDatabase.instance.updateRepairStatus(j['id'] as int, s); setState(() {}); },
                itemBuilder: (_) => statuses.map((s) => PopupMenuItem(value: s, child: Text(s))).toList(),
                child: Chip(label: Text(j['status'] as String)),
              ),
            ]),
            Text('${j['customer']} • ${j['phone']}'),
            Text('Issue: ${j['issue']}'),
            if ((j['condition_note'] as String).isNotEmpty) Text('Condition: ${j['condition_note']}'),
            const SizedBox(height: 4),
            Text('Estimate ₹${j['estimate']}  •  Advance ₹${j['advance']}  •  Balance ₹${((j['estimate'] as num) - (j['advance'] as num)).toStringAsFixed(2)}'),
          ]),
        ))),
      ]);
    },
  );
}

class RepairDialog extends StatefulWidget {
  const RepairDialog({super.key});
  @override
  State<RepairDialog> createState() => _RepairDialogState();
}

class _RepairDialogState extends State<RepairDialog> {
  final customer = TextEditingController(), phone = TextEditingController(), device = TextEditingController(), issue = TextEditingController(), condition = TextEditingController(), estimate = TextEditingController(text: '0'), advance = TextEditingController(text: '0');
  static const categories = ['Display replacement', 'Battery replacement', 'Charging problem', 'Software / flashing', 'Network / signal problem', 'Water damage', 'Speaker / microphone repair', 'Camera repair', 'Other repairs', 'Motherboard / IC repair'];
  String category = categories.first;
  @override
  void dispose() { customer.dispose(); phone.dispose(); device.dispose(); issue.dispose(); condition.dispose(); estimate.dispose(); advance.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New repair job card'),
    content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: customer, decoration: const InputDecoration(labelText: 'Customer name *')),
      const SizedBox(height: 8), TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Customer phone *')),
      const SizedBox(height: 8), TextField(controller: device, decoration: const InputDecoration(labelText: 'Phone brand / model *')),
      const SizedBox(height: 8), DropdownButtonFormField<String>(value: category, decoration: const InputDecoration(labelText: 'Repair category'), items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(), onChanged: (v) => setState(() => category = v ?? categories.first)),
      const SizedBox(height: 8), TextField(controller: issue, decoration: const InputDecoration(labelText: 'Customer complaint / issue')),
      const SizedBox(height: 8), TextField(controller: condition, maxLines: 2, decoration: const InputDecoration(labelText: 'Phone condition / items received (SIM, memory card, charger, scratches, cracks...)')),
      const SizedBox(height: 8), TextField(controller: estimate, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Estimated charge (₹)')),
      const SizedBox(height: 8), TextField(controller: advance, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Advance received (₹)')),
    ]))),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: () {
        if (customer.text.trim().isEmpty || phone.text.trim().isEmpty || device.text.trim().isEmpty) return;
        final code = 'PCZ-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
        Navigator.pop(context, {
          'job_code': code, 'customer': customer.text.trim(), 'phone': phone.text.trim(),
          'device': device.text.trim(), 'issue': '$category: ${issue.text.trim()}',
          'condition_note': condition.text.trim(), 'status': 'Received',
          'estimate': double.tryParse(estimate.text) ?? 0, 'advance': double.tryParse(advance.text) ?? 0,
          'created_at': DateTime.now().toIso8601String(),
        });
      }, child: const Text('Create job')),
    ],
  );
}

class PlaceholderPage extends StatelessWidget {
  final String title, subtitle;
  const PlaceholderPage({super.key, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(28),
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: Card(
      elevation: 0, child: Padding(padding: const EdgeInsets.all(28), child: Column(
        mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.construction_outlined, size: 44, color: Color(0xFF2457A7)),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8), Text(subtitle, textAlign: TextAlign.center),
        ],
      )),
    )),
  ));
}
