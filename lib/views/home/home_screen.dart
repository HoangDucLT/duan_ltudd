import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/transaction_controller.dart';
import '../transactions/transaction_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<TransactionController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Trang chủ')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'homeFab',
        onPressed: () => openTransactionForm(context),
        child: const Icon(Icons.add),
      ),
      body: c.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                Card(
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Tổng số dư'),
                        Text(formatMoney(c.balance),
                            style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 12),
                        Text('Tổng thu: ${formatMoney(c.totalIncome)}'),
                        Text('Tổng chi: ${formatMoney(c.totalExpense)}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Giao dịch gần đây', style: theme.textTheme.titleMedium),
                if (c.recentTransactions.isEmpty)
                  const ListTile(title: Text('Chưa có giao dịch nào')),
                ...c.recentTransactions.map(TransactionTile.new),
              ],
            ),
    );
  }
}