
import 'package:flutter/material.dart';

import 'screens/invoices/invoice_list_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/wizard/new_invoice_wizard.dart';

class FeWoVidiApp extends StatelessWidget {
  const FeWoVidiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FeWo Vidi Apartments',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int idx = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const InvoiceListScreen(),
      const NewInvoiceWizard(),
      const SettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('FeWo Vidi Apartments'),
      ),
      body: pages[idx],
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx,
        onDestinationSelected: (v) => setState(() => idx = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Rechnungen'),
          NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'Neu'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Einstellungen'),
        ],
      ),
    );
  }
}
