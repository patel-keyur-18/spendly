import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/features/accounts/account_look.dart';
import 'package:spendly/features/plans/plan_repository.dart';

/// A phone on schema v24, with a loan and an investment set up.
/// `fixtures/schema_v24.sql` is what that version created, dumped from its own
/// database.
void main() {
  test('v24 -> v25 keeps every account and plan as it was', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final sql in File(
            'test/fixtures/schema_v24.sql',
          ).readAsStringSync().split('\n')) {
            if (sql.trim().isNotEmpty) raw.execute(sql);
          }
          raw
            ..execute(
              'INSERT INTO accounts (name, type, opening_balance_minor, '
              'is_liability, is_investment, custom_type_name, '
              "custom_type_color_value) VALUES ('Salary', 'bank', 5000000, 0, "
              "0, NULL, NULL), ('Car', 'custom', -80000000, 1, 0, 'Loan', "
              "4288614968), ('PPF', 'custom', 20000000, 0, 1, 'Savings', 5)",
            )
            ..execute(
              'INSERT INTO account_plans (account_id, kind, rates, '
              'interest_day, next_interest_date, start_date, payment_minor, '
              'payment_day, next_payment_date, pay_from_account_id, auto_pay) '
              "VALUES (2, 'loan', '2026-12-05:790', 5, 1767571200, 1764892800, "
              '2022900, 5, 1767571200, 1, 1)',
            )
            ..execute('PRAGMA user_version = 24');
        },
      ),
    );
    addTearDown(db.close);

    final accounts = await db.select(db.accounts).get();
    expect(accounts.map((a) => a.openingBalanceMinor), [
      5000000,
      -80000000,
      20000000,
    ]);
    expect(accounts.map((a) => a.colorValue), [null, null, null]);
    // So each one still looks the way it did.
    expect(accountColor(accounts[0]), accountTypeColor(AccountType.bank, null));
    expect(accountColor(accounts[1]).toARGB32(), 4288614968);

    final plan = (await PlanRepository(db).forAccount(2))!;
    expect((plan.kind, plan.paymentMinor), (PlanKind.loan, 2022900));
    expect(plan.paymentEveryMonths, 1);
    expect(
      (plan.paymentUntil, plan.maturesOn, plan.maturesMinor, plan.paidOutOn),
      (null, null, null, null),
    );
    expect(plan.paymentAfter(DateTime(2027, 1, 5)), DateTime(2027, 2, 5));
  });
}
