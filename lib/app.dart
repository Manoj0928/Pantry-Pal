import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'auth/auth_gate.dart';
import 'ui/screens/expiry_calendar_screen.dart';
import 'ui/screens/analytics_screen.dart';
import 'models/pantry_item.dart';
import 'state/pantry_state.dart';
import 'state/theme_state.dart';

const _green = Color(0xFF245C45),
    _cream = Color(0xFFF7F8F3),
    _ink = Color(0xFF1D2B23),
    _muted = Color(0xFF758278),
    _orange = Color(0xFFE89A42);

class PantryPalApp extends StatelessWidget {
  const PantryPalApp({super.key, required this.firebaseReady});

  final bool firebaseReady;

  @override
  Widget build(BuildContext context) => Consumer<ThemeState>(
    builder: (context, preferences, _) => MaterialApp(
      title: 'PantryPal',
      debugShowCheckedModeBanner: false,
      themeMode: preferences.mode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _green),
        scaffoldBackgroundColor: _cream,
        cardTheme: const CardThemeData(color: Colors.white),
        appBarTheme: const AppBarTheme(
          backgroundColor: _cream,
          foregroundColor: _ink,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.all(15),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF79B995),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF101713),
        cardTheme: const CardThemeData(color: Color(0xFF1B2720)),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF101713),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF243129),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.all(15),
        ),
      ),
      home: AuthGate(
        firebaseReady: firebaseReady,
        authenticatedHome: const PantryShell(),
      ),
    ),
  );
}

class PantryShell extends StatefulWidget {
  const PantryShell({super.key});

  @override
  State<PantryShell> createState() => _PantryShellState();
}

class _PantryShellState extends State<PantryShell> {
  int index = 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PantryState>().syncWhenAuthenticated();
      }
    });
  }

  List<Widget> get pages => [
    DashboardScreen(onNavigate: _selectTab),
    const InventoryScreen(),
    const ExpiryCalendarScreen(),
    const ShoppingScreen(),
    const MoreScreen(),
  ];

  void _selectTab(int value) {
    if (!mounted) return;
    setState(() => index = value);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: IndexedStack(index: index, children: pages),
    ),
    floatingActionButton: index == 1
        ? FloatingActionButton.extended(
            onPressed: () async {
              final pantryState = context.read<PantryState>();

              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ItemFormScreen()),
              );

              if (!mounted) return;
              await pantryState.load();
            },
            backgroundColor: _green,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Add item'),
          )
        : null,
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: _selectTab,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.kitchen_outlined),
          selectedIcon: Icon(Icons.kitchen),
          label: 'Pantry',
        ),
        NavigationDestination(
          icon: Icon(Icons.event_outlined),
          selectedIcon: Icon(Icons.event),
          label: 'Expiry',
        ),
        NavigationDestination(
          icon: Icon(Icons.shopping_basket_outlined),
          selectedIcon: Icon(Icons.shopping_basket),
          label: 'Shopping',
        ),
        NavigationDestination(
          icon: Icon(Icons.more_horiz),
          selectedIcon: Icon(Icons.more),
          label: 'More',
        ),
      ],
    ),
  );
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Text(
        'More from PantryPal',
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
      ),
      const Text('Recipes, insights and account settings.'),
      const SizedBox(height: 18),
      _MoreTile(
        icon: Icons.restaurant_menu,
        title: 'Meal ideas',
        subtitle: 'Find meals using pantry ingredients',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MealIdeasScreen()),
        ),
      ),
      _MoreTile(
        icon: Icons.analytics_outlined,
        title: 'Food insights',
        subtitle: 'Review your current pantry freshness',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
        ),
      ),
      _MoreTile(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Budget tracker',
        subtitle: 'Track grocery spend and your monthly limit',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BudgetScreen()),
        ),
      ),
      _MoreTile(
        icon: Icons.person_outline,
        title: 'Profile and settings',
        subtitle: 'Account, cloud sync and preferences',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AccountScreen()),
        ),
      ),
    ],
  );
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon, color: _green),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) => Consumer<PantryState>(
    builder: (context, s, _) => RefreshIndicator(
      onRefresh: s.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.eco, color: _green),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PantryPal',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Your kitchen, organised.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: s.sync,
                icon: const Icon(Icons.sync, color: _green),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'GOOD FOOD STARTS HERE',
                  style: TextStyle(
                    color: Color(0xFFB9DCC5),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Know what you have.\nWaste less.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '${s.items.length} items in your kitchen',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 15),
                FilledButton.tonal(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ItemFormScreen()),
                  ).then((_) => s.load()),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFD6EAD9),
                    foregroundColor: _green,
                  ),
                  child: const Text('Add pantry item'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'In pantry',
                  value: '${s.items.length}',
                  icon: Icons.inventory_2_outlined,
                  color: _green,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Expiring soon',
                  value: '${s.expiringCount}',
                  icon: Icons.schedule,
                  color: _orange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Expired',
                  value: '${s.expiredCount}',
                  icon: Icons.warning_amber,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const _SectionHeading('Use these soon', 'Avoid food waste'),
          const SizedBox(height: 10),
          if (s.expiringItems.isEmpty)
            const _EmptyCard(
              icon: Icons.check_circle_outline,
              title: 'You’re all caught up',
              subtitle: 'No items are close to expiry.',
            )
          else
            ...s.expiringItems
                .take(4)
                .map(
                  (i) => _ItemTile(
                    item: i,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ItemFormScreen(item: i),
                      ),
                    ).then((_) => s.load()),
                  ),
                ),
          const SizedBox(height: 20),
          const _SectionHeading('Kitchen shortcuts', 'Make everyday easier'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Shortcut(
                  icon: Icons.kitchen,
                  label: 'My pantry',
                  onTap: () => onNavigate(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Shortcut(
                  icon: Icons.shopping_cart_outlined,
                  label: 'Shopping list',
                  onTap: () => onNavigate(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Shortcut(
                  icon: Icons.lightbulb_outline,
                  label: 'Meal ideas',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MealIdeasScreen()),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext c) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(c).colorScheme.surface,
      borderRadius: BorderRadius.circular(17),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 19),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title, this.sub);

  final String title;
  final String sub;

  @override
  Widget build(BuildContext c) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            Text(sub, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    ],
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext c) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Theme.of(c).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        Icon(icon, color: _green, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(subtitle, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ],
    ),
  );
}

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext c) => Consumer<PantryState>(
    builder: (context, s, _) => Column(
      children: [
        const _PageHeader(
          title: 'My pantry',
          subtitle: 'Everything you have at home',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
          child: TextField(
            onChanged: s.setSearch,
            decoration: const InputDecoration(
              hintText: 'Search your pantry',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children:
                [
                      'All',
                      'Fruits',
                      'Vegetables',
                      'Dairy',
                      'Grains',
                      'Meat',
                      'Other',
                    ]
                    .map(
                      (v) => Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          label: Text(v),
                          selected: s.category == v,
                          onSelected: (_) => s.setCategory(v),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
        Expanded(
          child: s.filteredItems.isEmpty
              ? const Center(child: Text('No pantry items found.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 90),
                  children: s.filteredItems
                      .map(
                        (i) => _ItemTile(
                          item: i,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ItemFormScreen(item: i),
                            ),
                          ).then((_) => s.load()),
                          onDelete: () => _confirmDelete(context, s, i),
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    ),
  );
}

Future<void> _confirmDelete(BuildContext c, PantryState s, PantryItem i) async {
  final yes = await showDialog<bool>(
    context: c,
    builder: (d) => AlertDialog(
      title: const Text('Delete pantry item?'),
      content: Text('Remove ${i.name} from your pantry?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(d, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(d, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (yes == true) await s.delete(i);
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
        ),
        Text(subtitle, style: const TextStyle(color: _muted)),
      ],
    ),
  );
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item, required this.onTap, this.onDelete});

  final PantryItem item;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext c) {
    final expired = item.isExpired;
    final soon = item.isExpiringSoon;

    final status = expired
        ? 'Expired'
        : soon
        ? 'Use soon'
        : 'Fresh';

    final color = expired
        ? Colors.red
        : soon
        ? _orange
        : _green;

    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Theme.of(c).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(_categoryIcon(item.category), color: _green),
        ),
        title: Text(
          item.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} ${item.unit} · ${item.location} · Rs. ${item.cost.toStringAsFixed(2)}\n$status · ${expired ? -item.daysUntilExpiry : item.daysUntilExpiry} day(s)',
          style: TextStyle(fontSize: 11, color: color, height: 1.5),
        ),
        isThreeLine: true,
        trailing: onDelete == null
            ? const Icon(Icons.chevron_right)
            : IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                onPressed: onDelete,
              ),
      ),
    );
  }
}

IconData _categoryIcon(String c) => switch (c) {
  'Fruits' => Icons.apple,
  'Vegetables' => Icons.eco,
  'Dairy' => Icons.egg_alt,
  'Meat' => Icons.set_meal,
  'Grains' => Icons.grain,
  _ => Icons.inventory_2_outlined,
};

class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, this.item});

  final PantryItem? item;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _form = GlobalKey<FormState>();

  late final TextEditingController name;
  late final TextEditingController qty;
  late final TextEditingController notes;
  late final TextEditingController cost;

  String category = 'Vegetables';
  String unit = 'pcs';
  String location = 'Fridge';

  DateTime expiry = DateTime.now().add(const Duration(days: 7));

  bool opened = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final i = widget.item;

    name = TextEditingController(text: i?.name ?? '');
    qty = TextEditingController(text: i?.quantity.toString() ?? '1');
    notes = TextEditingController(text: i?.notes ?? '');
    cost = TextEditingController(text: i?.cost.toString() ?? '0');

    category = i?.category ?? category;
    unit = i?.unit ?? unit;
    location = i?.location ?? location;
    expiry = i?.expiryDate ?? expiry;
    opened = i?.isOpened ?? false;
  }

  @override
  void dispose() {
    name.dispose();
    qty.dispose();
    notes.dispose();
    cost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(
      title: Text(widget.item == null ? 'Add pantry item' : 'Edit pantry item'),
    ),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'ITEM DETAILS',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 11,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: name,
            decoration: const InputDecoration(
              labelText: 'Food item name',
              hintText: 'e.g. Fresh milk',
            ),
            validator: (v) => v == null || v.trim().length < 2
                ? 'Enter at least 2 characters'
                : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              'Fruits',
              'Vegetables',
              'Dairy',
              'Grains',
              'Meat',
              'Other',
            ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setState(() => category = v ?? category),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: qty,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    return n == null || !n.isFinite || n <= 0
                        ? 'Enter a valid quantity'
                        : null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: unit,
                  decoration: const InputDecoration(labelText: 'Unit'),
                  items: ['pcs', 'kg', 'g', 'litre', 'ml', 'pack']
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (v) => setState(() => unit = v ?? unit),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: location,
            decoration: const InputDecoration(labelText: 'Storage location'),
            items: [
              'Fridge',
              'Freezer',
              'Pantry',
              'Counter',
            ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setState(() => location = v ?? location),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Expiry date',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('${expiry.day}/${expiry.month}/${expiry.year}'),
            trailing: const Icon(Icons.calendar_month, color: _green),
            onTap: () async {
              final d = await showDatePicker(
                context: c,
                initialDate: expiry,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );

              if (d != null && mounted) {
                setState(() => expiry = d);
              }
            },
          ),
          TextFormField(
            controller: cost,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Purchase cost (LKR)',
              prefixText: 'Rs. ',
            ),
            validator: (v) {
              final amount = double.tryParse(v ?? '');
              return amount == null || !amount.isFinite || amount < 0
                  ? 'Enter a valid cost (zero or more)'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: notes,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              hintText: 'Brand, storage tips, etc.',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: opened,
            onChanged: (v) => setState(() => opened = v),
            title: const Text('Package has been opened'),
            activeThumbColor: _green,
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(saving ? 'Saving...' : 'Save pantry item'),
          ),
        ],
      ),
    ),
  );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;

    setState(() => saving = true);

    try {
      final repo = context.read<PantryState>().repository;

      final item = repo.create(
        id: widget.item?.id,
        name: name.text,
        category: category,
        quantity: double.parse(qty.text),
        unit: unit,
        location: location,
        expiryDate: expiry,
        notes: notes.text,
        isOpened: opened,
        cost: double.parse(cost.text),
      );

      await context.read<PantryState>().save(item);

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }
}

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  final name = TextEditingController();
  final qty = TextEditingController(text: '1');

  @override
  void dispose() {
    name.dispose();
    qty.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Consumer<PantryState>(
    builder: (context, s, _) => Column(
      children: [
        const _PageHeader(
          title: 'Shopping list',
          subtitle: 'Keep track of what you need',
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: name,
                  decoration: const InputDecoration(hintText: 'Add an item'),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 70,
                child: TextField(
                  controller: qty,
                  decoration: const InputDecoration(hintText: 'Qty'),
                ),
              ),
              IconButton.filled(
                onPressed: () async {
                  final added = await s.addShopping(name.text, qty.text);

                  if (!context.mounted) return;

                  if (added) {
                    name.clear();
                    qty.text = '1';
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Enter an item name and a quantity greater than zero.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.add),
                style: IconButton.styleFrom(backgroundColor: _green),
              ),
            ],
          ),
        ),
        Expanded(
          child: s.shopping.isEmpty
              ? const Center(child: Text('Your shopping list is empty.'))
              : ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  children: s.shopping.map((r) {
                    final bought = r['isBought'] == true || r['isBought'] == 1;

                    return Card(
                      child: CheckboxListTile(
                        value: bought,
                        onChanged: (v) => s.toggleShopping(r, v ?? false),
                        title: Text(
                          r['name'].toString(),
                          style: TextStyle(
                            decoration: bought
                                ? TextDecoration.lineThrough
                                : null,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text('Quantity: ${r['quantity']}'),
                        secondary: IconButton(
                          onPressed: () => s.deleteShopping(r['id'].toString()),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    ),
  );
}

/// True when an item name matches an ingredient.
bool _matchesAny(String itemName, List<String> ingredients) {
  final name = itemName.trim().toLowerCase();

  if (name.isEmpty) return false;

  return ingredients.any((ingredient) {
    final needed = ingredient.toLowerCase();

    return name.contains(needed) ||
        needed.contains(name) ||
        name.contains(needed.split(' ').last);
  });
}

class MealIdeasScreen extends StatelessWidget {
  const MealIdeasScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<PantryState>(
    builder: (context, state, _) {
      final ideas =
          <({String title, String desc, List<String> need, IconData icon})>[
            (
              title: 'Quick vegetable fried rice',
              desc: 'Use rice, vegetables and eggs for a simple meal.',
              need: ['Basmati rice', 'Tomatoes', 'Eggs'],
              icon: Icons.rice_bowl,
            ),
            (
              title: 'Fresh fruit bowl',
              desc: 'Use ripe fruit first for a quick snack.',
              need: ['Bananas'],
              icon: Icons.local_florist,
            ),
            (
              title: 'Simple milk pancakes',
              desc: 'Use milk and eggs for an easy breakfast.',
              need: ['Fresh milk', 'Eggs'],
              icon: Icons.breakfast_dining,
            ),
          ];

      final rankedIdeas = [...ideas]
        ..sort((first, second) {
          int expiringMatches(
            ({String title, String desc, List<String> need, IconData icon})
            idea,
          ) => state.items
              .where(
                (item) =>
                    item.isExpiringSoon && _matchesAny(item.name, idea.need),
              )
              .length;

          return expiringMatches(second).compareTo(expiringMatches(first));
        });

      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _PageHeader(
            title: 'Meal ideas',
            subtitle: 'Inspiration from what you already have',
          ),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Suggestions are based on your pantry items. Add ingredients to your shopping list if you are missing something.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          ...rankedIdeas.map((idea) {
            final matchingItems = state.items
                .where((item) => _matchesAny(item.name, idea.need))
                .toList();

            final available = matchingItems
                .map((item) => item.name)
                .toSet()
                .toList();

            final useFirst = matchingItems
                .where((item) => item.isExpiringSoon)
                .map((item) => item.name)
                .toSet()
                .toList();

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(idea.icon, color: _green, size: 25),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            idea.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(idea.desc, style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 10),
                    Text(
                      'Pantry match: ${available.isEmpty ? 'Add ingredients to your pantry' : available.join(', ')}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (useFirst.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Use first: ${useFirst.join(', ')}',
                        style: const TextStyle(
                          color: Colors.deepOrange,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: idea.need
                          .map(
                            (needed) => Chip(
                              label: Text(needed),
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      );
    },
  );
}

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final _budgetController = TextEditingController();

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Consumer<PantryState>(
    builder: (context, state, _) {
      if (_budgetController.text.isEmpty && state.monthlyBudget > 0) {
        _budgetController.text = state.monthlyBudget.toStringAsFixed(2);
      }

      String currency(double value) => 'Rs. ${value.toStringAsFixed(2)}';

      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _PageHeader(
            title: 'Budget tracker',
            subtitle: 'Keep grocery spending under control',
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'MONTHLY GROCERY BUDGET',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _budgetController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Budget amount',
                      prefixText: 'Rs. ',
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () async {
                      final ok = await state.updateMonthlyBudget(
                        _budgetController.text,
                      );

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Monthly budget saved.'
                                : 'Enter a valid budget amount.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save budget'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CURRENT PANTRY VALUE',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    currency(state.pantrySpend),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (state.monthlyBudget > 0) ...[
                    LinearProgressIndicator(
                      value: state.budgetUsedRatio,
                      minHeight: 9,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      state.budgetRemaining >= 0
                          ? '${currency(state.budgetRemaining)} remaining from your monthly budget.'
                          : '${currency(-state.budgetRemaining)} over your monthly budget.',
                      style: TextStyle(
                        color: state.budgetRemaining >= 0
                            ? Colors.green
                            : Colors.redAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ] else
                    const Text(
                      'Set a monthly budget to see your remaining balance.',
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'ITEM COST BREAKDOWN',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5),
          ),
          const SizedBox(height: 8),
          if (state.items.where((item) => item.cost > 0).isEmpty)
            const Text(
              'Add a purchase cost when creating or editing pantry items to see your spending here.',
            ),
          ...state.items
              .where((item) => item.cost > 0)
              .map(
                (item) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: Text(item.name),
                    subtitle: Text('${item.quantity} ${item.unit}'),
                    trailing: Text(
                      currency(item.cost),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 8),
          const Text(
            'Note: this is the total purchase cost recorded for items currently in your pantry, not a bank or monthly transaction statement.',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      );
    },
  );
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<PantryState>(
    builder: (context, state, _) => ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const _PageHeader(
          title: 'Your kitchen',
          subtitle: 'PantryPal preferences and data',
        ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _green,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.white24,
                child: Icon(Icons.eco, color: Colors.white),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PantryPal Home',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      'Smarter storage. Less waste.',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Card(
          child: ListTile(
            leading: const Icon(Icons.account_circle_outlined, color: _green),
            title: const Text('Signed-in account'),
            subtitle: Text(
              FirebaseAuth.instance.currentUser?.email ?? 'Google account',
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.cloud_sync, color: _green),
            title: const Text('Cloud synchronisation'),
            subtitle: Text(
              state.syncMessage.isEmpty
                  ? 'Sync your pantry with Firebase when online.'
                  : state.syncMessage,
            ),
            trailing: IconButton(
              onPressed: state.sync,
              icon: const Icon(Icons.sync),
            ),
          ),
        ),
        const Card(
          child: ListTile(
            leading: Icon(Icons.offline_bolt, color: _green),
            title: Text('Offline-first storage'),
            subtitle: Text(
              'Your pantry and shopping list remain available without an internet connection.',
            ),
          ),
        ),
        const Card(
          child: ListTile(
            leading: Icon(Icons.privacy_tip_outlined, color: _green),
            title: Text('Data & privacy'),
            subtitle: Text(
              'Pantry items are stored locally and can synchronise with your configured Firebase project.',
            ),
          ),
        ),
        Card(
          child: Consumer<ThemeState>(
            builder: (context, theme, _) => SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined, color: _green),
              title: const Text('Dark mode'),
              subtitle: const Text(
                'Use a darker appearance throughout PantryPal',
              ),
              value: theme.mode == ThemeMode.dark,
              onChanged: (enabled) =>
                  theme.setMode(enabled ? ThemeMode.dark : ThemeMode.light),
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final navigator = Navigator.of(context);

            final cleared = await state.prepareSignOut();

            try {
              await GoogleSignIn().signOut();
            } catch (_) {}

            await FirebaseAuth.instance.signOut();

            if (!cleared) {
              messenger.showSnackBar(
                const SnackBar(
                  content: Text(
                    'Signed out. Unsynced changes stay on this device until you sign in again with the same account.',
                  ),
                ),
              );
            }

            navigator.popUntil((route) => route.isFirst);
          },
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
        const SizedBox(height: 12),
        const Text(
          'PantryPal · CI6330 Mobile Application Development',
          style: TextStyle(fontSize: 11),
        ),
      ],
    ),
  );
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext c) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(15),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Theme.of(c).colorScheme.surface,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          Icon(icon, color: _green),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    ),
  );
}
