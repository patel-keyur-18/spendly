import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/money/money.dart';
import 'package:spendly/features/accounts/account_repository.dart';
import 'package:spendly/features/ledger/ledger_repository.dart';

/// A phone on the previous release (schema v23) with real rows in every table
/// v24 touches. `fixtures/schema_v23.sql` is what that release created, dumped
/// from its own database.
void main() {
  test('v23 -> v24 keeps every row and every balance', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final sql
              in File('test/fixtures/schema_v23.sql').readAsStringSync().split(
                '\n',
              )) {
            if (sql.trim().isNotEmpty) raw.execute(sql);
          }
          raw
            ..execute(
              "INSERT INTO categories (name, icon, color_value) VALUES "
              "('EMI / Loan', '🏦', 1)",
            )
            ..execute(
              'INSERT INTO accounts (name, type, opening_balance_minor, '
              'is_liability, custom_type_name) VALUES '
              "('Salary account', 'bank', 8000000, 0, NULL), "
              "('My PPF', 'custom', 30000000, 0, 'Savings'), "
              "('Shares', 'custom', 100, 0, 'Stocks'), "
              "('Car', 'custom', -100000000, 1, 'Loan'), "
              "('Funday cash', 'cash', 100, 0, NULL)",
            )
            ..execute(
              'INSERT INTO tags (name, color_value, trip_start_date, '
              "trip_end_date) VALUES ('Goa', 5, 1750000000, 1750400000)",
            )
            ..execute(
              'INSERT INTO expenses (amount_minor, category_id, date, tag_id, '
              'account_id) VALUES (24500, 1, 1750000000, 1, 1)',
            )
            ..execute(
              'INSERT INTO ledger_entries (amount_minor, date, account_id, '
              "kind, counter_account_id) VALUES (500000, 1750000000, 1, "
              "'income', NULL), (1000000, 1750000000, 1, 'transfer', 2)",
            )
            ..execute(
              'INSERT INTO savings_goals (name, target_minor, saved_minor) '
              "VALUES ('Laptop', 8000000, 4200000)",
            )
            ..execute('PRAGMA user_version = 23');
        },
      ),
    );
    addTearDown(db.close);

    final accounts = await db.select(db.accounts).get();
    expect(
      {for (final a in accounts) a.name: a.isInvestment},
      {
        'Salary account': false,
        'My PPF': true,
        'Shares': true,
        'Car': false, // owed, so never an investment
        'Funday cash': false, // "fund" inside a word is not a fund
      },
    );
    expect(accounts.first.openingBalanceMinor, 8000000);

    final expense = (await db.select(db.expenses).get()).single;
    expect(expense.toAccountId, isNull);
    expect(expense.tagId, 1);

    final tag = (await db.select(db.tags).get()).single;
    expect(tag.autoTag, isTrue, reason: 'dates used to be the switch');
    expect((tag.icon, tag.limitMinor), (null, null));

    final goal = (await db.select(db.savingsGoals).get()).single;
    expect(goal.savedMinor, 4200000);
    expect((goal.startDate, goal.achievedAt, goal.repeats), (null, null, false));

    final entries = await db.select(db.ledgerEntries).get();
    expect(entries.map((e) => e.tagId), [null, null]);
    expect(await db.select(db.accountPlans).get(), isEmpty);

    // Nothing new counts towards any total.
    final all = (DateTime(2000), DateTime(2100));
    expect(
      await LedgerRepository(db).watchGrowthTotalsByAccount(all.$1, all.$2).first,
      isEmpty,
    );
    expect(
      await AccountRepository(db).watchPaidIntoTotals(all.$1, all.$2).first,
      isEmpty,
    );
    expect(
      await AccountRepository(db).watchTotalsByAccount(all.$1, all.$2).first,
      {1: Money.fromMinor(24500)},
    );
  });
}
