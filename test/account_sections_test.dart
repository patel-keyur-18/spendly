import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/features/accounts/account_look.dart';
import 'package:spendly/features/accounts/account_repository.dart';

void main() {
  test('accounts are listed under what they are', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = AccountRepository(db);
    Future<int> add(
      String name,
      AccountType type, {
      String? kind,
      bool owed = false,
      bool invested = false,
    }) => repo.create(
      name: name,
      type: type,
      customTypeName: kind,
      isLiability: owed,
      isInvestment: invested,
    );
    await add('HDFC', AccountType.bank);
    await add('Amex', AccountType.card, owed: true);
    await add('Purse', AccountType.cash);
    await add('Debit', AccountType.card);
    await add('Ring', AccountType.custom, kind: 'Gold');
    await add('Coins', AccountType.custom, kind: 'gold ');
    await add('Paytm', AccountType.wallet);
    await add('Odd one', AccountType.custom);
    await add('PPF', AccountType.custom, kind: 'Savings', invested: true);
    await add('Car', AccountType.custom, kind: 'Loan', owed: true);
    final often = await add('ICICI', AccountType.bank);
    final main = await add('SBI', AccountType.bank);
    await repo.setDefault(main);
    await (db.update(db.accounts)..where((a) => a.id.equals(often))).write(
      const AccountsCompanion(isFrequent: Value(true)),
    );

    final rows = await db.select(db.accounts).get();
    expect(
      {
        for (final s in accountSections(rows))
          s.title: [for (final a in s.accounts) a.name],
      },
      {
        'Bank accounts': ['SBI', 'ICICI', 'HDFC'],
        'Cash': ['Purse'],
        'Cards': ['Amex', 'Debit'],
        'Wallets': ['Paytm'],
        'Gold': ['Ring', 'Coins'],
        'Other': ['Odd one'],
        'Investments': ['PPF'],
        'Loans': ['Car'],
      },
    );
    expect(
      [for (final s in accountSections(rows)) s.title],
      [
        'Bank accounts',
        'Cash',
        'Cards',
        'Wallets',
        'Gold',
        'Other',
        'Investments',
        'Loans',
      ],
    );
  });
}
