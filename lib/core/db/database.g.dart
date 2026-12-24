// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 40,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorValueMeta = const VerificationMeta(
    'colorValue',
  );
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
    'color_value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isIgnoredForBudgetMeta =
      const VerificationMeta('isIgnoredForBudget');
  @override
  late final GeneratedColumn<bool> isIgnoredForBudget = GeneratedColumn<bool>(
    'is_ignored_for_budget',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_ignored_for_budget" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: generateExternalId,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    colorValue,
    sortOrder,
    isArchived,
    isDefault,
    isIgnoredForBudget,
    externalId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('color_value')) {
      context.handle(
        _colorValueMeta,
        colorValue.isAcceptableOrUnknown(data['color_value']!, _colorValueMeta),
      );
    } else if (isInserting) {
      context.missing(_colorValueMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('is_ignored_for_budget')) {
      context.handle(
        _isIgnoredForBudgetMeta,
        isIgnoredForBudget.isAcceptableOrUnknown(
          data['is_ignored_for_budget']!,
          _isIgnoredForBudgetMeta,
        ),
      );
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      colorValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_value'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      isIgnoredForBudget: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_ignored_for_budget'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final int id;
  final String name;
  final String icon;
  final int colorValue;
  final int sortOrder;
  final bool isArchived;
  final bool isDefault;

  /// Excluded from daily/budget totals, top categories, and top expenses —
  /// for fixed costs like rent/EMI. Still shown in transaction lists/exports.
  final bool isIgnoredForBudget;

  /// Stable cross-device/cross-backup identity — see `docs/backup-schema.md`.
  /// Nullable because pre-v7 rows only get one via the v7 migration's
  /// backfill; every new row gets one automatically via [clientDefault].
  final String? externalId;
  const CategoryRow({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorValue,
    required this.sortOrder,
    required this.isArchived,
    required this.isDefault,
    required this.isIgnoredForBudget,
    this.externalId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    map['color_value'] = Variable<int>(colorValue);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_archived'] = Variable<bool>(isArchived);
    map['is_default'] = Variable<bool>(isDefault);
    map['is_ignored_for_budget'] = Variable<bool>(isIgnoredForBudget);
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      colorValue: Value(colorValue),
      sortOrder: Value(sortOrder),
      isArchived: Value(isArchived),
      isDefault: Value(isDefault),
      isIgnoredForBudget: Value(isIgnoredForBudget),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      isIgnoredForBudget: serializer.fromJson<bool>(json['isIgnoredForBudget']),
      externalId: serializer.fromJson<String?>(json['externalId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'colorValue': serializer.toJson<int>(colorValue),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isArchived': serializer.toJson<bool>(isArchived),
      'isDefault': serializer.toJson<bool>(isDefault),
      'isIgnoredForBudget': serializer.toJson<bool>(isIgnoredForBudget),
      'externalId': serializer.toJson<String?>(externalId),
    };
  }

  CategoryRow copyWith({
    int? id,
    String? name,
    String? icon,
    int? colorValue,
    int? sortOrder,
    bool? isArchived,
    bool? isDefault,
    bool? isIgnoredForBudget,
    Value<String?> externalId = const Value.absent(),
  }) => CategoryRow(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    colorValue: colorValue ?? this.colorValue,
    sortOrder: sortOrder ?? this.sortOrder,
    isArchived: isArchived ?? this.isArchived,
    isDefault: isDefault ?? this.isDefault,
    isIgnoredForBudget: isIgnoredForBudget ?? this.isIgnoredForBudget,
    externalId: externalId.present ? externalId.value : this.externalId,
  );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorValue: data.colorValue.present
          ? data.colorValue.value
          : this.colorValue,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      isIgnoredForBudget: data.isIgnoredForBudget.present
          ? data.isIgnoredForBudget.value
          : this.isIgnoredForBudget,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorValue: $colorValue, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isArchived: $isArchived, ')
          ..write('isDefault: $isDefault, ')
          ..write('isIgnoredForBudget: $isIgnoredForBudget, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    icon,
    colorValue,
    sortOrder,
    isArchived,
    isDefault,
    isIgnoredForBudget,
    externalId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.colorValue == this.colorValue &&
          other.sortOrder == this.sortOrder &&
          other.isArchived == this.isArchived &&
          other.isDefault == this.isDefault &&
          other.isIgnoredForBudget == this.isIgnoredForBudget &&
          other.externalId == this.externalId);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> icon;
  final Value<int> colorValue;
  final Value<int> sortOrder;
  final Value<bool> isArchived;
  final Value<bool> isDefault;
  final Value<bool> isIgnoredForBudget;
  final Value<String?> externalId;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.isIgnoredForBudget = const Value.absent(),
    this.externalId = const Value.absent(),
  });
  CategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String icon,
    required int colorValue,
    this.sortOrder = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.isIgnoredForBudget = const Value.absent(),
    this.externalId = const Value.absent(),
  }) : name = Value(name),
       icon = Value(icon),
       colorValue = Value(colorValue);
  static Insertable<CategoryRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<int>? colorValue,
    Expression<int>? sortOrder,
    Expression<bool>? isArchived,
    Expression<bool>? isDefault,
    Expression<bool>? isIgnoredForBudget,
    Expression<String>? externalId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (colorValue != null) 'color_value': colorValue,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isArchived != null) 'is_archived': isArchived,
      if (isDefault != null) 'is_default': isDefault,
      if (isIgnoredForBudget != null)
        'is_ignored_for_budget': isIgnoredForBudget,
      if (externalId != null) 'external_id': externalId,
    });
  }

  CategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? icon,
    Value<int>? colorValue,
    Value<int>? sortOrder,
    Value<bool>? isArchived,
    Value<bool>? isDefault,
    Value<bool>? isIgnoredForBudget,
    Value<String?>? externalId,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorValue: colorValue ?? this.colorValue,
      sortOrder: sortOrder ?? this.sortOrder,
      isArchived: isArchived ?? this.isArchived,
      isDefault: isDefault ?? this.isDefault,
      isIgnoredForBudget: isIgnoredForBudget ?? this.isIgnoredForBudget,
      externalId: externalId ?? this.externalId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (isIgnoredForBudget.present) {
      map['is_ignored_for_budget'] = Variable<bool>(isIgnoredForBudget.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorValue: $colorValue, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isArchived: $isArchived, ')
          ..write('isDefault: $isDefault, ')
          ..write('isIgnoredForBudget: $isIgnoredForBudget, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }
}

class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 40,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AccountType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AccountType>($AccountsTable.$convertertype);
  static const VerificationMeta _openingBalanceMinorMeta =
      const VerificationMeta('openingBalanceMinor');
  @override
  late final GeneratedColumn<int> openingBalanceMinor = GeneratedColumn<int>(
    'opening_balance_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _openingBalanceMonthMeta =
      const VerificationMeta('openingBalanceMonth');
  @override
  late final GeneratedColumn<String> openingBalanceMonth =
      GeneratedColumn<String>(
        'opening_balance_month',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _includeInNetWorthMeta = const VerificationMeta(
    'includeInNetWorth',
  );
  @override
  late final GeneratedColumn<bool> includeInNetWorth = GeneratedColumn<bool>(
    'include_in_net_worth',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("include_in_net_worth" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _isLiabilityMeta = const VerificationMeta(
    'isLiability',
  );
  @override
  late final GeneratedColumn<bool> isLiability = GeneratedColumn<bool>(
    'is_liability',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_liability" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _customTypeNameMeta = const VerificationMeta(
    'customTypeName',
  );
  @override
  late final GeneratedColumn<String> customTypeName = GeneratedColumn<String>(
    'custom_type_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customTypeIconMeta = const VerificationMeta(
    'customTypeIcon',
  );
  @override
  late final GeneratedColumn<String> customTypeIcon = GeneratedColumn<String>(
    'custom_type_icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customTypeColorValueMeta =
      const VerificationMeta('customTypeColorValue');
  @override
  late final GeneratedColumn<int> customTypeColorValue = GeneratedColumn<int>(
    'custom_type_color_value',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorValueMeta = const VerificationMeta(
    'colorValue',
  );
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
    'color_value',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isFrequentMeta = const VerificationMeta(
    'isFrequent',
  );
  @override
  late final GeneratedColumn<bool> isFrequent = GeneratedColumn<bool>(
    'is_frequent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_frequent" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isInvestmentMeta = const VerificationMeta(
    'isInvestment',
  );
  @override
  late final GeneratedColumn<bool> isInvestment = GeneratedColumn<bool>(
    'is_investment',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_investment" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: generateExternalId,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    openingBalanceMinor,
    openingBalanceMonth,
    isArchived,
    isDefault,
    includeInNetWorth,
    isLiability,
    customTypeName,
    customTypeIcon,
    customTypeColorValue,
    colorValue,
    isFrequent,
    isInvestment,
    externalId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('opening_balance_minor')) {
      context.handle(
        _openingBalanceMinorMeta,
        openingBalanceMinor.isAcceptableOrUnknown(
          data['opening_balance_minor']!,
          _openingBalanceMinorMeta,
        ),
      );
    }
    if (data.containsKey('opening_balance_month')) {
      context.handle(
        _openingBalanceMonthMeta,
        openingBalanceMonth.isAcceptableOrUnknown(
          data['opening_balance_month']!,
          _openingBalanceMonthMeta,
        ),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('include_in_net_worth')) {
      context.handle(
        _includeInNetWorthMeta,
        includeInNetWorth.isAcceptableOrUnknown(
          data['include_in_net_worth']!,
          _includeInNetWorthMeta,
        ),
      );
    }
    if (data.containsKey('is_liability')) {
      context.handle(
        _isLiabilityMeta,
        isLiability.isAcceptableOrUnknown(
          data['is_liability']!,
          _isLiabilityMeta,
        ),
      );
    }
    if (data.containsKey('custom_type_name')) {
      context.handle(
        _customTypeNameMeta,
        customTypeName.isAcceptableOrUnknown(
          data['custom_type_name']!,
          _customTypeNameMeta,
        ),
      );
    }
    if (data.containsKey('custom_type_icon')) {
      context.handle(
        _customTypeIconMeta,
        customTypeIcon.isAcceptableOrUnknown(
          data['custom_type_icon']!,
          _customTypeIconMeta,
        ),
      );
    }
    if (data.containsKey('custom_type_color_value')) {
      context.handle(
        _customTypeColorValueMeta,
        customTypeColorValue.isAcceptableOrUnknown(
          data['custom_type_color_value']!,
          _customTypeColorValueMeta,
        ),
      );
    }
    if (data.containsKey('color_value')) {
      context.handle(
        _colorValueMeta,
        colorValue.isAcceptableOrUnknown(data['color_value']!, _colorValueMeta),
      );
    }
    if (data.containsKey('is_frequent')) {
      context.handle(
        _isFrequentMeta,
        isFrequent.isAcceptableOrUnknown(data['is_frequent']!, _isFrequentMeta),
      );
    }
    if (data.containsKey('is_investment')) {
      context.handle(
        _isInvestmentMeta,
        isInvestment.isAcceptableOrUnknown(
          data['is_investment']!,
          _isInvestmentMeta,
        ),
      );
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: $AccountsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      openingBalanceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opening_balance_minor'],
      )!,
      openingBalanceMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}opening_balance_month'],
      ),
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      includeInNetWorth: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}include_in_net_worth'],
      )!,
      isLiability: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_liability'],
      )!,
      customTypeName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_type_name'],
      ),
      customTypeIcon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_type_icon'],
      ),
      customTypeColorValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}custom_type_color_value'],
      ),
      colorValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_value'],
      ),
      isFrequent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_frequent'],
      )!,
      isInvestment: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_investment'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AccountType, String, String> $convertertype =
      const EnumNameConverter<AccountType>(AccountType.values);
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final int id;
  final String name;
  final AccountType type;

  /// In minor units, like every other amount in this schema. Never zero-ed
  /// out or hidden — an account is never hard-deleted (see [isArchived]), so
  /// this stays the one fixed point every later balance calculation starts
  /// from.
  final int openingBalanceMinor;

  /// Unused (schema v14). Originally stamped the month
  /// [openingBalanceMinor] was last set, backing a monthly-reset display
  /// rule that has since been removed — opening balance is now a one-time
  /// starting point that carries forward forever. Column kept, not dropped,
  /// so old backup files with this key still round-trip cleanly.
  final String? openingBalanceMonth;
  final bool isArchived;

  /// At most one account is default at a time (enforced in
  /// [AccountRepository], not by a DB constraint — SQLite has no partial
  /// unique index in this Drift version). Quick Add prefills a fresh expense
  /// with this account, still changeable per-expense. Never true on an
  /// archived account — archiving clears it (schema v13).
  final bool isDefault;

  /// Whether this account's balance counts toward the home screen's "Balance
  /// across accounts" total (schema v18) — nothing else reads this. Defaults
  /// true so every existing account keeps counting until the user opts one
  /// out (a car loan, a credit card's running debt) from its edit sheet.
  final bool includeInNetWorth;

  /// True for a liability (a loan, a credit card's running debt) rather than
  /// an asset (schema v19). Purely a display/sign convention — nothing else
  /// in the schema branches on it: [openingBalanceMinor] is stored negative
  /// for a liability account so the running balance in `balance_math.dart`
  /// (unchanged, nature-agnostic) reads as debt from day one, and every
  /// later expense/income/transfer against it works exactly as it does for
  /// any other account. Defaults false (an asset), matching every account
  /// that existed before this column did.
  final bool isLiability;

  /// Only set when [type] is [AccountType.custom] (schema v20) — a per-
  /// account type, not a reusable one: two accounts can both be "Loan" with
  /// no relation to each other, same as two accounts can both be named
  /// "Cash". Null for every built-in type.
  final String? customTypeName;

  /// Emoji glyph, same convention as [Categories.icon]. Only set alongside
  /// [customTypeName].
  final String? customTypeIcon;

  /// ARGB int, same convention as [Categories.colorValue]. Only set
  /// alongside [customTypeName].
  final int? customTypeColorValue;

  /// ARGB int the user picked for this account, whatever its type (schema
  /// v25). Null = the colour of its type, or [customTypeColorValue].
  final int? colorValue;

  /// Whether this account should be offered first in every account picker
  /// (Quick Add, Transfer, Income) once at least one account has it set
  /// (schema v23) — independent of [isDefault]: no "at most one" invariant,
  /// any number of accounts can be frequent, and marking/unmarking one has no
  /// effect on the other. Cleared automatically when the account is archived
  /// (see [AccountRepository.setArchived]), same as [isDefault] already is.
  final bool isFrequent;

  /// Whether this is money put away to grow rather than to spend from
  /// (schema v24). Together with [isLiability] it decides which group the
  /// account sits in on the Accounts screen; no money math reads it.
  final bool isInvestment;

  /// Stable cross-device/cross-backup identity — see `docs/backup-schema.md`.
  final String? externalId;
  const AccountRow({
    required this.id,
    required this.name,
    required this.type,
    required this.openingBalanceMinor,
    this.openingBalanceMonth,
    required this.isArchived,
    required this.isDefault,
    required this.includeInNetWorth,
    required this.isLiability,
    this.customTypeName,
    this.customTypeIcon,
    this.customTypeColorValue,
    this.colorValue,
    required this.isFrequent,
    required this.isInvestment,
    this.externalId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    {
      map['type'] = Variable<String>($AccountsTable.$convertertype.toSql(type));
    }
    map['opening_balance_minor'] = Variable<int>(openingBalanceMinor);
    if (!nullToAbsent || openingBalanceMonth != null) {
      map['opening_balance_month'] = Variable<String>(openingBalanceMonth);
    }
    map['is_archived'] = Variable<bool>(isArchived);
    map['is_default'] = Variable<bool>(isDefault);
    map['include_in_net_worth'] = Variable<bool>(includeInNetWorth);
    map['is_liability'] = Variable<bool>(isLiability);
    if (!nullToAbsent || customTypeName != null) {
      map['custom_type_name'] = Variable<String>(customTypeName);
    }
    if (!nullToAbsent || customTypeIcon != null) {
      map['custom_type_icon'] = Variable<String>(customTypeIcon);
    }
    if (!nullToAbsent || customTypeColorValue != null) {
      map['custom_type_color_value'] = Variable<int>(customTypeColorValue);
    }
    if (!nullToAbsent || colorValue != null) {
      map['color_value'] = Variable<int>(colorValue);
    }
    map['is_frequent'] = Variable<bool>(isFrequent);
    map['is_investment'] = Variable<bool>(isInvestment);
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      openingBalanceMinor: Value(openingBalanceMinor),
      openingBalanceMonth: openingBalanceMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(openingBalanceMonth),
      isArchived: Value(isArchived),
      isDefault: Value(isDefault),
      includeInNetWorth: Value(includeInNetWorth),
      isLiability: Value(isLiability),
      customTypeName: customTypeName == null && nullToAbsent
          ? const Value.absent()
          : Value(customTypeName),
      customTypeIcon: customTypeIcon == null && nullToAbsent
          ? const Value.absent()
          : Value(customTypeIcon),
      customTypeColorValue: customTypeColorValue == null && nullToAbsent
          ? const Value.absent()
          : Value(customTypeColorValue),
      colorValue: colorValue == null && nullToAbsent
          ? const Value.absent()
          : Value(colorValue),
      isFrequent: Value(isFrequent),
      isInvestment: Value(isInvestment),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: $AccountsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      openingBalanceMinor: serializer.fromJson<int>(
        json['openingBalanceMinor'],
      ),
      openingBalanceMonth: serializer.fromJson<String?>(
        json['openingBalanceMonth'],
      ),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      includeInNetWorth: serializer.fromJson<bool>(json['includeInNetWorth']),
      isLiability: serializer.fromJson<bool>(json['isLiability']),
      customTypeName: serializer.fromJson<String?>(json['customTypeName']),
      customTypeIcon: serializer.fromJson<String?>(json['customTypeIcon']),
      customTypeColorValue: serializer.fromJson<int?>(
        json['customTypeColorValue'],
      ),
      colorValue: serializer.fromJson<int?>(json['colorValue']),
      isFrequent: serializer.fromJson<bool>(json['isFrequent']),
      isInvestment: serializer.fromJson<bool>(json['isInvestment']),
      externalId: serializer.fromJson<String?>(json['externalId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(
        $AccountsTable.$convertertype.toJson(type),
      ),
      'openingBalanceMinor': serializer.toJson<int>(openingBalanceMinor),
      'openingBalanceMonth': serializer.toJson<String?>(openingBalanceMonth),
      'isArchived': serializer.toJson<bool>(isArchived),
      'isDefault': serializer.toJson<bool>(isDefault),
      'includeInNetWorth': serializer.toJson<bool>(includeInNetWorth),
      'isLiability': serializer.toJson<bool>(isLiability),
      'customTypeName': serializer.toJson<String?>(customTypeName),
      'customTypeIcon': serializer.toJson<String?>(customTypeIcon),
      'customTypeColorValue': serializer.toJson<int?>(customTypeColorValue),
      'colorValue': serializer.toJson<int?>(colorValue),
      'isFrequent': serializer.toJson<bool>(isFrequent),
      'isInvestment': serializer.toJson<bool>(isInvestment),
      'externalId': serializer.toJson<String?>(externalId),
    };
  }

  AccountRow copyWith({
    int? id,
    String? name,
    AccountType? type,
    int? openingBalanceMinor,
    Value<String?> openingBalanceMonth = const Value.absent(),
    bool? isArchived,
    bool? isDefault,
    bool? includeInNetWorth,
    bool? isLiability,
    Value<String?> customTypeName = const Value.absent(),
    Value<String?> customTypeIcon = const Value.absent(),
    Value<int?> customTypeColorValue = const Value.absent(),
    Value<int?> colorValue = const Value.absent(),
    bool? isFrequent,
    bool? isInvestment,
    Value<String?> externalId = const Value.absent(),
  }) => AccountRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
    openingBalanceMonth: openingBalanceMonth.present
        ? openingBalanceMonth.value
        : this.openingBalanceMonth,
    isArchived: isArchived ?? this.isArchived,
    isDefault: isDefault ?? this.isDefault,
    includeInNetWorth: includeInNetWorth ?? this.includeInNetWorth,
    isLiability: isLiability ?? this.isLiability,
    customTypeName: customTypeName.present
        ? customTypeName.value
        : this.customTypeName,
    customTypeIcon: customTypeIcon.present
        ? customTypeIcon.value
        : this.customTypeIcon,
    customTypeColorValue: customTypeColorValue.present
        ? customTypeColorValue.value
        : this.customTypeColorValue,
    colorValue: colorValue.present ? colorValue.value : this.colorValue,
    isFrequent: isFrequent ?? this.isFrequent,
    isInvestment: isInvestment ?? this.isInvestment,
    externalId: externalId.present ? externalId.value : this.externalId,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      openingBalanceMinor: data.openingBalanceMinor.present
          ? data.openingBalanceMinor.value
          : this.openingBalanceMinor,
      openingBalanceMonth: data.openingBalanceMonth.present
          ? data.openingBalanceMonth.value
          : this.openingBalanceMonth,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      includeInNetWorth: data.includeInNetWorth.present
          ? data.includeInNetWorth.value
          : this.includeInNetWorth,
      isLiability: data.isLiability.present
          ? data.isLiability.value
          : this.isLiability,
      customTypeName: data.customTypeName.present
          ? data.customTypeName.value
          : this.customTypeName,
      customTypeIcon: data.customTypeIcon.present
          ? data.customTypeIcon.value
          : this.customTypeIcon,
      customTypeColorValue: data.customTypeColorValue.present
          ? data.customTypeColorValue.value
          : this.customTypeColorValue,
      colorValue: data.colorValue.present
          ? data.colorValue.value
          : this.colorValue,
      isFrequent: data.isFrequent.present
          ? data.isFrequent.value
          : this.isFrequent,
      isInvestment: data.isInvestment.present
          ? data.isInvestment.value
          : this.isInvestment,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('openingBalanceMinor: $openingBalanceMinor, ')
          ..write('openingBalanceMonth: $openingBalanceMonth, ')
          ..write('isArchived: $isArchived, ')
          ..write('isDefault: $isDefault, ')
          ..write('includeInNetWorth: $includeInNetWorth, ')
          ..write('isLiability: $isLiability, ')
          ..write('customTypeName: $customTypeName, ')
          ..write('customTypeIcon: $customTypeIcon, ')
          ..write('customTypeColorValue: $customTypeColorValue, ')
          ..write('colorValue: $colorValue, ')
          ..write('isFrequent: $isFrequent, ')
          ..write('isInvestment: $isInvestment, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    openingBalanceMinor,
    openingBalanceMonth,
    isArchived,
    isDefault,
    includeInNetWorth,
    isLiability,
    customTypeName,
    customTypeIcon,
    customTypeColorValue,
    colorValue,
    isFrequent,
    isInvestment,
    externalId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.openingBalanceMinor == this.openingBalanceMinor &&
          other.openingBalanceMonth == this.openingBalanceMonth &&
          other.isArchived == this.isArchived &&
          other.isDefault == this.isDefault &&
          other.includeInNetWorth == this.includeInNetWorth &&
          other.isLiability == this.isLiability &&
          other.customTypeName == this.customTypeName &&
          other.customTypeIcon == this.customTypeIcon &&
          other.customTypeColorValue == this.customTypeColorValue &&
          other.colorValue == this.colorValue &&
          other.isFrequent == this.isFrequent &&
          other.isInvestment == this.isInvestment &&
          other.externalId == this.externalId);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<AccountType> type;
  final Value<int> openingBalanceMinor;
  final Value<String?> openingBalanceMonth;
  final Value<bool> isArchived;
  final Value<bool> isDefault;
  final Value<bool> includeInNetWorth;
  final Value<bool> isLiability;
  final Value<String?> customTypeName;
  final Value<String?> customTypeIcon;
  final Value<int?> customTypeColorValue;
  final Value<int?> colorValue;
  final Value<bool> isFrequent;
  final Value<bool> isInvestment;
  final Value<String?> externalId;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.openingBalanceMinor = const Value.absent(),
    this.openingBalanceMonth = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.includeInNetWorth = const Value.absent(),
    this.isLiability = const Value.absent(),
    this.customTypeName = const Value.absent(),
    this.customTypeIcon = const Value.absent(),
    this.customTypeColorValue = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.isFrequent = const Value.absent(),
    this.isInvestment = const Value.absent(),
    this.externalId = const Value.absent(),
  });
  AccountsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required AccountType type,
    this.openingBalanceMinor = const Value.absent(),
    this.openingBalanceMonth = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.includeInNetWorth = const Value.absent(),
    this.isLiability = const Value.absent(),
    this.customTypeName = const Value.absent(),
    this.customTypeIcon = const Value.absent(),
    this.customTypeColorValue = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.isFrequent = const Value.absent(),
    this.isInvestment = const Value.absent(),
    this.externalId = const Value.absent(),
  }) : name = Value(name),
       type = Value(type);
  static Insertable<AccountRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<int>? openingBalanceMinor,
    Expression<String>? openingBalanceMonth,
    Expression<bool>? isArchived,
    Expression<bool>? isDefault,
    Expression<bool>? includeInNetWorth,
    Expression<bool>? isLiability,
    Expression<String>? customTypeName,
    Expression<String>? customTypeIcon,
    Expression<int>? customTypeColorValue,
    Expression<int>? colorValue,
    Expression<bool>? isFrequent,
    Expression<bool>? isInvestment,
    Expression<String>? externalId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (openingBalanceMinor != null)
        'opening_balance_minor': openingBalanceMinor,
      if (openingBalanceMonth != null)
        'opening_balance_month': openingBalanceMonth,
      if (isArchived != null) 'is_archived': isArchived,
      if (isDefault != null) 'is_default': isDefault,
      if (includeInNetWorth != null) 'include_in_net_worth': includeInNetWorth,
      if (isLiability != null) 'is_liability': isLiability,
      if (customTypeName != null) 'custom_type_name': customTypeName,
      if (customTypeIcon != null) 'custom_type_icon': customTypeIcon,
      if (customTypeColorValue != null)
        'custom_type_color_value': customTypeColorValue,
      if (colorValue != null) 'color_value': colorValue,
      if (isFrequent != null) 'is_frequent': isFrequent,
      if (isInvestment != null) 'is_investment': isInvestment,
      if (externalId != null) 'external_id': externalId,
    });
  }

  AccountsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<AccountType>? type,
    Value<int>? openingBalanceMinor,
    Value<String?>? openingBalanceMonth,
    Value<bool>? isArchived,
    Value<bool>? isDefault,
    Value<bool>? includeInNetWorth,
    Value<bool>? isLiability,
    Value<String?>? customTypeName,
    Value<String?>? customTypeIcon,
    Value<int?>? customTypeColorValue,
    Value<int?>? colorValue,
    Value<bool>? isFrequent,
    Value<bool>? isInvestment,
    Value<String?>? externalId,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
      openingBalanceMonth: openingBalanceMonth ?? this.openingBalanceMonth,
      isArchived: isArchived ?? this.isArchived,
      isDefault: isDefault ?? this.isDefault,
      includeInNetWorth: includeInNetWorth ?? this.includeInNetWorth,
      isLiability: isLiability ?? this.isLiability,
      customTypeName: customTypeName ?? this.customTypeName,
      customTypeIcon: customTypeIcon ?? this.customTypeIcon,
      customTypeColorValue: customTypeColorValue ?? this.customTypeColorValue,
      colorValue: colorValue ?? this.colorValue,
      isFrequent: isFrequent ?? this.isFrequent,
      isInvestment: isInvestment ?? this.isInvestment,
      externalId: externalId ?? this.externalId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $AccountsTable.$convertertype.toSql(type.value),
      );
    }
    if (openingBalanceMinor.present) {
      map['opening_balance_minor'] = Variable<int>(openingBalanceMinor.value);
    }
    if (openingBalanceMonth.present) {
      map['opening_balance_month'] = Variable<String>(
        openingBalanceMonth.value,
      );
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (includeInNetWorth.present) {
      map['include_in_net_worth'] = Variable<bool>(includeInNetWorth.value);
    }
    if (isLiability.present) {
      map['is_liability'] = Variable<bool>(isLiability.value);
    }
    if (customTypeName.present) {
      map['custom_type_name'] = Variable<String>(customTypeName.value);
    }
    if (customTypeIcon.present) {
      map['custom_type_icon'] = Variable<String>(customTypeIcon.value);
    }
    if (customTypeColorValue.present) {
      map['custom_type_color_value'] = Variable<int>(
        customTypeColorValue.value,
      );
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (isFrequent.present) {
      map['is_frequent'] = Variable<bool>(isFrequent.value);
    }
    if (isInvestment.present) {
      map['is_investment'] = Variable<bool>(isInvestment.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('openingBalanceMinor: $openingBalanceMinor, ')
          ..write('openingBalanceMonth: $openingBalanceMonth, ')
          ..write('isArchived: $isArchived, ')
          ..write('isDefault: $isDefault, ')
          ..write('includeInNetWorth: $includeInNetWorth, ')
          ..write('isLiability: $isLiability, ')
          ..write('customTypeName: $customTypeName, ')
          ..write('customTypeIcon: $customTypeIcon, ')
          ..write('customTypeColorValue: $customTypeColorValue, ')
          ..write('colorValue: $colorValue, ')
          ..write('isFrequent: $isFrequent, ')
          ..write('isInvestment: $isInvestment, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }
}

class $TagsTable extends Tags with TableInfo<$TagsTable, TagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 40,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorValueMeta = const VerificationMeta(
    'colorValue',
  );
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
    'color_value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _fxCurrencyMeta = const VerificationMeta(
    'fxCurrency',
  );
  @override
  late final GeneratedColumn<String> fxCurrency = GeneratedColumn<String>(
    'fx_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fxRateMicrosMeta = const VerificationMeta(
    'fxRateMicros',
  );
  @override
  late final GeneratedColumn<int> fxRateMicros = GeneratedColumn<int>(
    'fx_rate_micros',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tripStartDateMeta = const VerificationMeta(
    'tripStartDate',
  );
  @override
  late final GeneratedColumn<DateTime> tripStartDate =
      GeneratedColumn<DateTime>(
        'trip_start_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _tripEndDateMeta = const VerificationMeta(
    'tripEndDate',
  );
  @override
  late final GeneratedColumn<DateTime> tripEndDate = GeneratedColumn<DateTime>(
    'trip_end_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _limitMinorMeta = const VerificationMeta(
    'limitMinor',
  );
  @override
  late final GeneratedColumn<int> limitMinor = GeneratedColumn<int>(
    'limit_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _autoTagMeta = const VerificationMeta(
    'autoTag',
  );
  @override
  late final GeneratedColumn<bool> autoTag = GeneratedColumn<bool>(
    'auto_tag',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_tag" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: generateExternalId,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    colorValue,
    isArchived,
    createdAt,
    fxCurrency,
    fxRateMicros,
    tripStartDate,
    tripEndDate,
    icon,
    limitMinor,
    autoTag,
    externalId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<TagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color_value')) {
      context.handle(
        _colorValueMeta,
        colorValue.isAcceptableOrUnknown(data['color_value']!, _colorValueMeta),
      );
    } else if (isInserting) {
      context.missing(_colorValueMeta);
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('fx_currency')) {
      context.handle(
        _fxCurrencyMeta,
        fxCurrency.isAcceptableOrUnknown(data['fx_currency']!, _fxCurrencyMeta),
      );
    }
    if (data.containsKey('fx_rate_micros')) {
      context.handle(
        _fxRateMicrosMeta,
        fxRateMicros.isAcceptableOrUnknown(
          data['fx_rate_micros']!,
          _fxRateMicrosMeta,
        ),
      );
    }
    if (data.containsKey('trip_start_date')) {
      context.handle(
        _tripStartDateMeta,
        tripStartDate.isAcceptableOrUnknown(
          data['trip_start_date']!,
          _tripStartDateMeta,
        ),
      );
    }
    if (data.containsKey('trip_end_date')) {
      context.handle(
        _tripEndDateMeta,
        tripEndDate.isAcceptableOrUnknown(
          data['trip_end_date']!,
          _tripEndDateMeta,
        ),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('limit_minor')) {
      context.handle(
        _limitMinorMeta,
        limitMinor.isAcceptableOrUnknown(data['limit_minor']!, _limitMinorMeta),
      );
    }
    if (data.containsKey('auto_tag')) {
      context.handle(
        _autoTagMeta,
        autoTag.isAcceptableOrUnknown(data['auto_tag']!, _autoTagMeta),
      );
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TagRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      colorValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_value'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      fxCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fx_currency'],
      ),
      fxRateMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fx_rate_micros'],
      ),
      tripStartDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}trip_start_date'],
      ),
      tripEndDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}trip_end_date'],
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      limitMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}limit_minor'],
      ),
      autoTag: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_tag'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
    );
  }

  @override
  $TagsTable createAlias(String alias) {
    return $TagsTable(attachedDatabase, alias);
  }
}

class TagRow extends DataClass implements Insertable<TagRow> {
  final int id;
  final String name;
  final int colorValue;
  final bool isArchived;
  final DateTime createdAt;

  /// ISO 4217 code for a trip abroad; null = an ordinary tag. Expenses tagged
  /// with this are entered in this currency and converted on save.
  final String? fxCurrency;

  /// Home-currency units per 1 unit of [fxCurrency], scaled by 1e6
  /// (2.62 INR per THB is stored as 2_620_000). Integer so a rate never rides
  /// a double. See `lib/core/money/fx.dart`.
  final int? fxRateMicros;

  /// Trip date range for auto-tagging (inclusive, date-only — time of day is
  /// ignored). Both null = no auto-tagging. Independent of [fxCurrency] — a
  /// domestic trip can use this without ever touching the currency switch.
  /// Always set together; never one without the other.
  ///
  /// Since schema v24 a start with no end is an event still going on: it
  /// covers every day from its start until it is finished.
  final DateTime? tripStartDate;
  final DateTime? tripEndDate;

  /// Emoji glyph chosen for the event, same convention as [Categories.icon]
  /// (schema v24). Null = one is guessed from the name.
  final String? icon;

  /// Optional spending limit in home currency (schema v24).
  final int? limitMinor;

  /// Whether expenses dated inside the event's days join it by themselves
  /// (schema v24). True by default: before this column, having dates was what
  /// switched that on.
  final bool autoTag;

  /// Stable cross-device/cross-backup identity — see `docs/backup-schema.md`.
  final String? externalId;
  const TagRow({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.isArchived,
    required this.createdAt,
    this.fxCurrency,
    this.fxRateMicros,
    this.tripStartDate,
    this.tripEndDate,
    this.icon,
    this.limitMinor,
    required this.autoTag,
    this.externalId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['color_value'] = Variable<int>(colorValue);
    map['is_archived'] = Variable<bool>(isArchived);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || fxCurrency != null) {
      map['fx_currency'] = Variable<String>(fxCurrency);
    }
    if (!nullToAbsent || fxRateMicros != null) {
      map['fx_rate_micros'] = Variable<int>(fxRateMicros);
    }
    if (!nullToAbsent || tripStartDate != null) {
      map['trip_start_date'] = Variable<DateTime>(tripStartDate);
    }
    if (!nullToAbsent || tripEndDate != null) {
      map['trip_end_date'] = Variable<DateTime>(tripEndDate);
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || limitMinor != null) {
      map['limit_minor'] = Variable<int>(limitMinor);
    }
    map['auto_tag'] = Variable<bool>(autoTag);
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      id: Value(id),
      name: Value(name),
      colorValue: Value(colorValue),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
      fxCurrency: fxCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(fxCurrency),
      fxRateMicros: fxRateMicros == null && nullToAbsent
          ? const Value.absent()
          : Value(fxRateMicros),
      tripStartDate: tripStartDate == null && nullToAbsent
          ? const Value.absent()
          : Value(tripStartDate),
      tripEndDate: tripEndDate == null && nullToAbsent
          ? const Value.absent()
          : Value(tripEndDate),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      limitMinor: limitMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(limitMinor),
      autoTag: Value(autoTag),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
    );
  }

  factory TagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TagRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      fxCurrency: serializer.fromJson<String?>(json['fxCurrency']),
      fxRateMicros: serializer.fromJson<int?>(json['fxRateMicros']),
      tripStartDate: serializer.fromJson<DateTime?>(json['tripStartDate']),
      tripEndDate: serializer.fromJson<DateTime?>(json['tripEndDate']),
      icon: serializer.fromJson<String?>(json['icon']),
      limitMinor: serializer.fromJson<int?>(json['limitMinor']),
      autoTag: serializer.fromJson<bool>(json['autoTag']),
      externalId: serializer.fromJson<String?>(json['externalId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'colorValue': serializer.toJson<int>(colorValue),
      'isArchived': serializer.toJson<bool>(isArchived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'fxCurrency': serializer.toJson<String?>(fxCurrency),
      'fxRateMicros': serializer.toJson<int?>(fxRateMicros),
      'tripStartDate': serializer.toJson<DateTime?>(tripStartDate),
      'tripEndDate': serializer.toJson<DateTime?>(tripEndDate),
      'icon': serializer.toJson<String?>(icon),
      'limitMinor': serializer.toJson<int?>(limitMinor),
      'autoTag': serializer.toJson<bool>(autoTag),
      'externalId': serializer.toJson<String?>(externalId),
    };
  }

  TagRow copyWith({
    int? id,
    String? name,
    int? colorValue,
    bool? isArchived,
    DateTime? createdAt,
    Value<String?> fxCurrency = const Value.absent(),
    Value<int?> fxRateMicros = const Value.absent(),
    Value<DateTime?> tripStartDate = const Value.absent(),
    Value<DateTime?> tripEndDate = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<int?> limitMinor = const Value.absent(),
    bool? autoTag,
    Value<String?> externalId = const Value.absent(),
  }) => TagRow(
    id: id ?? this.id,
    name: name ?? this.name,
    colorValue: colorValue ?? this.colorValue,
    isArchived: isArchived ?? this.isArchived,
    createdAt: createdAt ?? this.createdAt,
    fxCurrency: fxCurrency.present ? fxCurrency.value : this.fxCurrency,
    fxRateMicros: fxRateMicros.present ? fxRateMicros.value : this.fxRateMicros,
    tripStartDate: tripStartDate.present
        ? tripStartDate.value
        : this.tripStartDate,
    tripEndDate: tripEndDate.present ? tripEndDate.value : this.tripEndDate,
    icon: icon.present ? icon.value : this.icon,
    limitMinor: limitMinor.present ? limitMinor.value : this.limitMinor,
    autoTag: autoTag ?? this.autoTag,
    externalId: externalId.present ? externalId.value : this.externalId,
  );
  TagRow copyWithCompanion(TagsCompanion data) {
    return TagRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      colorValue: data.colorValue.present
          ? data.colorValue.value
          : this.colorValue,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      fxCurrency: data.fxCurrency.present
          ? data.fxCurrency.value
          : this.fxCurrency,
      fxRateMicros: data.fxRateMicros.present
          ? data.fxRateMicros.value
          : this.fxRateMicros,
      tripStartDate: data.tripStartDate.present
          ? data.tripStartDate.value
          : this.tripStartDate,
      tripEndDate: data.tripEndDate.present
          ? data.tripEndDate.value
          : this.tripEndDate,
      icon: data.icon.present ? data.icon.value : this.icon,
      limitMinor: data.limitMinor.present
          ? data.limitMinor.value
          : this.limitMinor,
      autoTag: data.autoTag.present ? data.autoTag.value : this.autoTag,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TagRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('colorValue: $colorValue, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt, ')
          ..write('fxCurrency: $fxCurrency, ')
          ..write('fxRateMicros: $fxRateMicros, ')
          ..write('tripStartDate: $tripStartDate, ')
          ..write('tripEndDate: $tripEndDate, ')
          ..write('icon: $icon, ')
          ..write('limitMinor: $limitMinor, ')
          ..write('autoTag: $autoTag, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    colorValue,
    isArchived,
    createdAt,
    fxCurrency,
    fxRateMicros,
    tripStartDate,
    tripEndDate,
    icon,
    limitMinor,
    autoTag,
    externalId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TagRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.colorValue == this.colorValue &&
          other.isArchived == this.isArchived &&
          other.createdAt == this.createdAt &&
          other.fxCurrency == this.fxCurrency &&
          other.fxRateMicros == this.fxRateMicros &&
          other.tripStartDate == this.tripStartDate &&
          other.tripEndDate == this.tripEndDate &&
          other.icon == this.icon &&
          other.limitMinor == this.limitMinor &&
          other.autoTag == this.autoTag &&
          other.externalId == this.externalId);
}

class TagsCompanion extends UpdateCompanion<TagRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> colorValue;
  final Value<bool> isArchived;
  final Value<DateTime> createdAt;
  final Value<String?> fxCurrency;
  final Value<int?> fxRateMicros;
  final Value<DateTime?> tripStartDate;
  final Value<DateTime?> tripEndDate;
  final Value<String?> icon;
  final Value<int?> limitMinor;
  final Value<bool> autoTag;
  final Value<String?> externalId;
  const TagsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.fxCurrency = const Value.absent(),
    this.fxRateMicros = const Value.absent(),
    this.tripStartDate = const Value.absent(),
    this.tripEndDate = const Value.absent(),
    this.icon = const Value.absent(),
    this.limitMinor = const Value.absent(),
    this.autoTag = const Value.absent(),
    this.externalId = const Value.absent(),
  });
  TagsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int colorValue,
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.fxCurrency = const Value.absent(),
    this.fxRateMicros = const Value.absent(),
    this.tripStartDate = const Value.absent(),
    this.tripEndDate = const Value.absent(),
    this.icon = const Value.absent(),
    this.limitMinor = const Value.absent(),
    this.autoTag = const Value.absent(),
    this.externalId = const Value.absent(),
  }) : name = Value(name),
       colorValue = Value(colorValue);
  static Insertable<TagRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? colorValue,
    Expression<bool>? isArchived,
    Expression<DateTime>? createdAt,
    Expression<String>? fxCurrency,
    Expression<int>? fxRateMicros,
    Expression<DateTime>? tripStartDate,
    Expression<DateTime>? tripEndDate,
    Expression<String>? icon,
    Expression<int>? limitMinor,
    Expression<bool>? autoTag,
    Expression<String>? externalId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (colorValue != null) 'color_value': colorValue,
      if (isArchived != null) 'is_archived': isArchived,
      if (createdAt != null) 'created_at': createdAt,
      if (fxCurrency != null) 'fx_currency': fxCurrency,
      if (fxRateMicros != null) 'fx_rate_micros': fxRateMicros,
      if (tripStartDate != null) 'trip_start_date': tripStartDate,
      if (tripEndDate != null) 'trip_end_date': tripEndDate,
      if (icon != null) 'icon': icon,
      if (limitMinor != null) 'limit_minor': limitMinor,
      if (autoTag != null) 'auto_tag': autoTag,
      if (externalId != null) 'external_id': externalId,
    });
  }

  TagsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? colorValue,
    Value<bool>? isArchived,
    Value<DateTime>? createdAt,
    Value<String?>? fxCurrency,
    Value<int?>? fxRateMicros,
    Value<DateTime?>? tripStartDate,
    Value<DateTime?>? tripEndDate,
    Value<String?>? icon,
    Value<int?>? limitMinor,
    Value<bool>? autoTag,
    Value<String?>? externalId,
  }) {
    return TagsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      fxCurrency: fxCurrency ?? this.fxCurrency,
      fxRateMicros: fxRateMicros ?? this.fxRateMicros,
      tripStartDate: tripStartDate ?? this.tripStartDate,
      tripEndDate: tripEndDate ?? this.tripEndDate,
      icon: icon ?? this.icon,
      limitMinor: limitMinor ?? this.limitMinor,
      autoTag: autoTag ?? this.autoTag,
      externalId: externalId ?? this.externalId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (fxCurrency.present) {
      map['fx_currency'] = Variable<String>(fxCurrency.value);
    }
    if (fxRateMicros.present) {
      map['fx_rate_micros'] = Variable<int>(fxRateMicros.value);
    }
    if (tripStartDate.present) {
      map['trip_start_date'] = Variable<DateTime>(tripStartDate.value);
    }
    if (tripEndDate.present) {
      map['trip_end_date'] = Variable<DateTime>(tripEndDate.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (limitMinor.present) {
      map['limit_minor'] = Variable<int>(limitMinor.value);
    }
    if (autoTag.present) {
      map['auto_tag'] = Variable<bool>(autoTag.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('colorValue: $colorValue, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt, ')
          ..write('fxCurrency: $fxCurrency, ')
          ..write('fxRateMicros: $fxRateMicros, ')
          ..write('tripStartDate: $tripStartDate, ')
          ..write('tripEndDate: $tripEndDate, ')
          ..write('icon: $icon, ')
          ..write('limitMinor: $limitMinor, ')
          ..write('autoTag: $autoTag, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }
}

class $ExpensesTable extends Expenses
    with TableInfo<$ExpensesTable, ExpenseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExpensesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta(
    'paymentMethod',
  );
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _isRecurringMeta = const VerificationMeta(
    'isRecurring',
  );
  @override
  late final GeneratedColumn<bool> isRecurring = GeneratedColumn<bool>(
    'is_recurring',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_recurring" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Recurrence?, String> recurrence =
      GeneratedColumn<String>(
        'recurrence',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Recurrence?>($ExpensesTable.$converterrecurrencen);
  static const VerificationMeta _nextDueDateMeta = const VerificationMeta(
    'nextDueDate',
  );
  @override
  late final GeneratedColumn<DateTime> nextDueDate = GeneratedColumn<DateTime>(
    'next_due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recurrenceEndDateMeta = const VerificationMeta(
    'recurrenceEndDate',
  );
  @override
  late final GeneratedColumn<DateTime> recurrenceEndDate =
      GeneratedColumn<DateTime>(
        'recurrence_end_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _toAccountIdMeta = const VerificationMeta(
    'toAccountId',
  );
  @override
  late final GeneratedColumn<int> toAccountId = GeneratedColumn<int>(
    'to_account_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<int> tagId = GeneratedColumn<int>(
    'tag_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tags (id)',
    ),
  );
  static const VerificationMeta _fxCurrencyMeta = const VerificationMeta(
    'fxCurrency',
  );
  @override
  late final GeneratedColumn<String> fxCurrency = GeneratedColumn<String>(
    'fx_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fxAmountMinorMeta = const VerificationMeta(
    'fxAmountMinor',
  );
  @override
  late final GeneratedColumn<int> fxAmountMinor = GeneratedColumn<int>(
    'fx_amount_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: generateExternalId,
  );
  static const VerificationMeta _templateOnlyMeta = const VerificationMeta(
    'templateOnly',
  );
  @override
  late final GeneratedColumn<bool> templateOnly = GeneratedColumn<bool>(
    'template_only',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("template_only" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    amountMinor,
    categoryId,
    date,
    note,
    paymentMethod,
    accountId,
    isRecurring,
    recurrence,
    nextDueDate,
    recurrenceEndDate,
    toAccountId,
    tagId,
    fxCurrency,
    fxAmountMinor,
    createdAt,
    updatedAt,
    externalId,
    templateOnly,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expenses';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExpenseRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(
          data['payment_method']!,
          _paymentMethodMeta,
        ),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('is_recurring')) {
      context.handle(
        _isRecurringMeta,
        isRecurring.isAcceptableOrUnknown(
          data['is_recurring']!,
          _isRecurringMeta,
        ),
      );
    }
    if (data.containsKey('next_due_date')) {
      context.handle(
        _nextDueDateMeta,
        nextDueDate.isAcceptableOrUnknown(
          data['next_due_date']!,
          _nextDueDateMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_end_date')) {
      context.handle(
        _recurrenceEndDateMeta,
        recurrenceEndDate.isAcceptableOrUnknown(
          data['recurrence_end_date']!,
          _recurrenceEndDateMeta,
        ),
      );
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
        _toAccountIdMeta,
        toAccountId.isAcceptableOrUnknown(
          data['to_account_id']!,
          _toAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    }
    if (data.containsKey('fx_currency')) {
      context.handle(
        _fxCurrencyMeta,
        fxCurrency.isAcceptableOrUnknown(data['fx_currency']!, _fxCurrencyMeta),
      );
    }
    if (data.containsKey('fx_amount_minor')) {
      context.handle(
        _fxAmountMinorMeta,
        fxAmountMinor.isAcceptableOrUnknown(
          data['fx_amount_minor']!,
          _fxAmountMinorMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    if (data.containsKey('template_only')) {
      context.handle(
        _templateOnlyMeta,
        templateOnly.isAcceptableOrUnknown(
          data['template_only']!,
          _templateOnlyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExpenseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExpenseRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      paymentMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method'],
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}account_id'],
      ),
      isRecurring: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_recurring'],
      )!,
      recurrence: $ExpensesTable.$converterrecurrencen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}recurrence'],
        ),
      ),
      nextDueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_due_date'],
      ),
      recurrenceEndDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recurrence_end_date'],
      ),
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}to_account_id'],
      ),
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tag_id'],
      ),
      fxCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fx_currency'],
      ),
      fxAmountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fx_amount_minor'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
      templateOnly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}template_only'],
      )!,
    );
  }

  @override
  $ExpensesTable createAlias(String alias) {
    return $ExpensesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Recurrence, String, String> $converterrecurrence =
      const EnumNameConverter<Recurrence>(Recurrence.values);
  static JsonTypeConverter2<Recurrence?, String?, String?>
  $converterrecurrencen = JsonTypeConverter2.asNullable($converterrecurrence);
}

class ExpenseRow extends DataClass implements Insertable<ExpenseRow> {
  final int id;

  /// Amount in minor units (paise/cents) — decimal-safe, never a float.
  final int amountMinor;
  final int categoryId;
  final DateTime date;
  final String? note;
  final String? paymentMethod;

  /// Which account this was paid from, or null (not every expense has one
  /// assigned — this is additive, not a replacement for [paymentMethod]).
  final int? accountId;
  final bool isRecurring;
  final Recurrence? recurrence;

  /// When the next occurrence of this recurring expense falls due, or null if
  /// it doesn't recur or the series has finished.
  ///
  /// The series is tracked by this single pointer rather than by
  /// materialising future rows: occurrences that fell due while the app was
  /// closed are recovered by walking from here to today (see
  /// `recurring_schedule.dart`), so nothing is missed and nothing is logged
  /// without the user confirming it (the locked FR-7 decision — remind, never
  /// auto-log).
  final DateTime? nextDueDate;

  /// Optional last date the series may produce an occurrence on — for a lease
  /// or a fixed-term EMI. Null = repeats until switched off.
  final DateTime? recurrenceEndDate;

  /// The account this expense also pays into, for an EMI that counts as
  /// spending (schema v24). One row then does both halves — it leaves
  /// [accountId] and lowers what [toAccountId] owes — so editing, deleting
  /// or undoing it can never leave the loan and the spending disagreeing.
  final int? toAccountId;

  /// Optional grouping across categories (e.g. a vacation trip) — orthogonal
  /// to [categoryId], which an expense keeps regardless of its tag.
  final int? tagId;

  /// ISO 4217 code this expense was actually paid in, or null for a
  /// home-currency expense. Always set together with [fxAmountMinor] — never
  /// one without the other.
  final String? fxCurrency;

  /// Original amount in [fxCurrency] minor units — a receipt, for display
  /// only. [amountMinor] holds the converted home-currency amount and stays
  /// the single source of truth for every total.
  ///
  /// ponytail: two-decimal minor units for every currency, so JPY stores
  /// 150000 for ¥1500 and formatting drops the digits it doesn't use. Add a
  /// per-currency exponent table only if a real 3-decimal case turns up.
  final int? fxAmountMinor;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Stable cross-device/cross-backup identity — see `docs/backup-schema.md`.
  final String? externalId;

  /// True only for a row that exists purely to carry a recurring series'
  /// schedule — never a real transaction, never counted in any total or
  /// transaction list (schema v22).
  ///
  /// Before this column, the recurring template WAS the first logged
  /// occurrence — one row playing both roles — so editing the rule (amount,
  /// category, schedule) silently rewrote that historical transaction too.
  /// A series created from here on gets its own dedicated template row
  /// instead; the transaction that started it stays a normal, untouched
  /// row forever. Existing pre-v22 series are left as they were (forward-
  /// only fix — see `recurring_repository.dart` / `ledger_repository.dart`).
  final bool templateOnly;
  const ExpenseRow({
    required this.id,
    required this.amountMinor,
    required this.categoryId,
    required this.date,
    this.note,
    this.paymentMethod,
    this.accountId,
    required this.isRecurring,
    this.recurrence,
    this.nextDueDate,
    this.recurrenceEndDate,
    this.toAccountId,
    this.tagId,
    this.fxCurrency,
    this.fxAmountMinor,
    required this.createdAt,
    required this.updatedAt,
    this.externalId,
    required this.templateOnly,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['amount_minor'] = Variable<int>(amountMinor);
    map['category_id'] = Variable<int>(categoryId);
    map['date'] = Variable<DateTime>(date);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || paymentMethod != null) {
      map['payment_method'] = Variable<String>(paymentMethod);
    }
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<int>(accountId);
    }
    map['is_recurring'] = Variable<bool>(isRecurring);
    if (!nullToAbsent || recurrence != null) {
      map['recurrence'] = Variable<String>(
        $ExpensesTable.$converterrecurrencen.toSql(recurrence),
      );
    }
    if (!nullToAbsent || nextDueDate != null) {
      map['next_due_date'] = Variable<DateTime>(nextDueDate);
    }
    if (!nullToAbsent || recurrenceEndDate != null) {
      map['recurrence_end_date'] = Variable<DateTime>(recurrenceEndDate);
    }
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<int>(toAccountId);
    }
    if (!nullToAbsent || tagId != null) {
      map['tag_id'] = Variable<int>(tagId);
    }
    if (!nullToAbsent || fxCurrency != null) {
      map['fx_currency'] = Variable<String>(fxCurrency);
    }
    if (!nullToAbsent || fxAmountMinor != null) {
      map['fx_amount_minor'] = Variable<int>(fxAmountMinor);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    map['template_only'] = Variable<bool>(templateOnly);
    return map;
  }

  ExpensesCompanion toCompanion(bool nullToAbsent) {
    return ExpensesCompanion(
      id: Value(id),
      amountMinor: Value(amountMinor),
      categoryId: Value(categoryId),
      date: Value(date),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      paymentMethod: paymentMethod == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentMethod),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      isRecurring: Value(isRecurring),
      recurrence: recurrence == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrence),
      nextDueDate: nextDueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(nextDueDate),
      recurrenceEndDate: recurrenceEndDate == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceEndDate),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
      tagId: tagId == null && nullToAbsent
          ? const Value.absent()
          : Value(tagId),
      fxCurrency: fxCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(fxCurrency),
      fxAmountMinor: fxAmountMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(fxAmountMinor),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
      templateOnly: Value(templateOnly),
    );
  }

  factory ExpenseRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExpenseRow(
      id: serializer.fromJson<int>(json['id']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      categoryId: serializer.fromJson<int>(json['categoryId']),
      date: serializer.fromJson<DateTime>(json['date']),
      note: serializer.fromJson<String?>(json['note']),
      paymentMethod: serializer.fromJson<String?>(json['paymentMethod']),
      accountId: serializer.fromJson<int?>(json['accountId']),
      isRecurring: serializer.fromJson<bool>(json['isRecurring']),
      recurrence: $ExpensesTable.$converterrecurrencen.fromJson(
        serializer.fromJson<String?>(json['recurrence']),
      ),
      nextDueDate: serializer.fromJson<DateTime?>(json['nextDueDate']),
      recurrenceEndDate: serializer.fromJson<DateTime?>(
        json['recurrenceEndDate'],
      ),
      toAccountId: serializer.fromJson<int?>(json['toAccountId']),
      tagId: serializer.fromJson<int?>(json['tagId']),
      fxCurrency: serializer.fromJson<String?>(json['fxCurrency']),
      fxAmountMinor: serializer.fromJson<int?>(json['fxAmountMinor']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      externalId: serializer.fromJson<String?>(json['externalId']),
      templateOnly: serializer.fromJson<bool>(json['templateOnly']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'categoryId': serializer.toJson<int>(categoryId),
      'date': serializer.toJson<DateTime>(date),
      'note': serializer.toJson<String?>(note),
      'paymentMethod': serializer.toJson<String?>(paymentMethod),
      'accountId': serializer.toJson<int?>(accountId),
      'isRecurring': serializer.toJson<bool>(isRecurring),
      'recurrence': serializer.toJson<String?>(
        $ExpensesTable.$converterrecurrencen.toJson(recurrence),
      ),
      'nextDueDate': serializer.toJson<DateTime?>(nextDueDate),
      'recurrenceEndDate': serializer.toJson<DateTime?>(recurrenceEndDate),
      'toAccountId': serializer.toJson<int?>(toAccountId),
      'tagId': serializer.toJson<int?>(tagId),
      'fxCurrency': serializer.toJson<String?>(fxCurrency),
      'fxAmountMinor': serializer.toJson<int?>(fxAmountMinor),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'externalId': serializer.toJson<String?>(externalId),
      'templateOnly': serializer.toJson<bool>(templateOnly),
    };
  }

  ExpenseRow copyWith({
    int? id,
    int? amountMinor,
    int? categoryId,
    DateTime? date,
    Value<String?> note = const Value.absent(),
    Value<String?> paymentMethod = const Value.absent(),
    Value<int?> accountId = const Value.absent(),
    bool? isRecurring,
    Value<Recurrence?> recurrence = const Value.absent(),
    Value<DateTime?> nextDueDate = const Value.absent(),
    Value<DateTime?> recurrenceEndDate = const Value.absent(),
    Value<int?> toAccountId = const Value.absent(),
    Value<int?> tagId = const Value.absent(),
    Value<String?> fxCurrency = const Value.absent(),
    Value<int?> fxAmountMinor = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> externalId = const Value.absent(),
    bool? templateOnly,
  }) => ExpenseRow(
    id: id ?? this.id,
    amountMinor: amountMinor ?? this.amountMinor,
    categoryId: categoryId ?? this.categoryId,
    date: date ?? this.date,
    note: note.present ? note.value : this.note,
    paymentMethod: paymentMethod.present
        ? paymentMethod.value
        : this.paymentMethod,
    accountId: accountId.present ? accountId.value : this.accountId,
    isRecurring: isRecurring ?? this.isRecurring,
    recurrence: recurrence.present ? recurrence.value : this.recurrence,
    nextDueDate: nextDueDate.present ? nextDueDate.value : this.nextDueDate,
    recurrenceEndDate: recurrenceEndDate.present
        ? recurrenceEndDate.value
        : this.recurrenceEndDate,
    toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
    tagId: tagId.present ? tagId.value : this.tagId,
    fxCurrency: fxCurrency.present ? fxCurrency.value : this.fxCurrency,
    fxAmountMinor: fxAmountMinor.present
        ? fxAmountMinor.value
        : this.fxAmountMinor,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    externalId: externalId.present ? externalId.value : this.externalId,
    templateOnly: templateOnly ?? this.templateOnly,
  );
  ExpenseRow copyWithCompanion(ExpensesCompanion data) {
    return ExpenseRow(
      id: data.id.present ? data.id.value : this.id,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      date: data.date.present ? data.date.value : this.date,
      note: data.note.present ? data.note.value : this.note,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      isRecurring: data.isRecurring.present
          ? data.isRecurring.value
          : this.isRecurring,
      recurrence: data.recurrence.present
          ? data.recurrence.value
          : this.recurrence,
      nextDueDate: data.nextDueDate.present
          ? data.nextDueDate.value
          : this.nextDueDate,
      recurrenceEndDate: data.recurrenceEndDate.present
          ? data.recurrenceEndDate.value
          : this.recurrenceEndDate,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
      fxCurrency: data.fxCurrency.present
          ? data.fxCurrency.value
          : this.fxCurrency,
      fxAmountMinor: data.fxAmountMinor.present
          ? data.fxAmountMinor.value
          : this.fxAmountMinor,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
      templateOnly: data.templateOnly.present
          ? data.templateOnly.value
          : this.templateOnly,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExpenseRow(')
          ..write('id: $id, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('categoryId: $categoryId, ')
          ..write('date: $date, ')
          ..write('note: $note, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('accountId: $accountId, ')
          ..write('isRecurring: $isRecurring, ')
          ..write('recurrence: $recurrence, ')
          ..write('nextDueDate: $nextDueDate, ')
          ..write('recurrenceEndDate: $recurrenceEndDate, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('tagId: $tagId, ')
          ..write('fxCurrency: $fxCurrency, ')
          ..write('fxAmountMinor: $fxAmountMinor, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('externalId: $externalId, ')
          ..write('templateOnly: $templateOnly')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    amountMinor,
    categoryId,
    date,
    note,
    paymentMethod,
    accountId,
    isRecurring,
    recurrence,
    nextDueDate,
    recurrenceEndDate,
    toAccountId,
    tagId,
    fxCurrency,
    fxAmountMinor,
    createdAt,
    updatedAt,
    externalId,
    templateOnly,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExpenseRow &&
          other.id == this.id &&
          other.amountMinor == this.amountMinor &&
          other.categoryId == this.categoryId &&
          other.date == this.date &&
          other.note == this.note &&
          other.paymentMethod == this.paymentMethod &&
          other.accountId == this.accountId &&
          other.isRecurring == this.isRecurring &&
          other.recurrence == this.recurrence &&
          other.nextDueDate == this.nextDueDate &&
          other.recurrenceEndDate == this.recurrenceEndDate &&
          other.toAccountId == this.toAccountId &&
          other.tagId == this.tagId &&
          other.fxCurrency == this.fxCurrency &&
          other.fxAmountMinor == this.fxAmountMinor &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.externalId == this.externalId &&
          other.templateOnly == this.templateOnly);
}

class ExpensesCompanion extends UpdateCompanion<ExpenseRow> {
  final Value<int> id;
  final Value<int> amountMinor;
  final Value<int> categoryId;
  final Value<DateTime> date;
  final Value<String?> note;
  final Value<String?> paymentMethod;
  final Value<int?> accountId;
  final Value<bool> isRecurring;
  final Value<Recurrence?> recurrence;
  final Value<DateTime?> nextDueDate;
  final Value<DateTime?> recurrenceEndDate;
  final Value<int?> toAccountId;
  final Value<int?> tagId;
  final Value<String?> fxCurrency;
  final Value<int?> fxAmountMinor;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> externalId;
  final Value<bool> templateOnly;
  const ExpensesCompanion({
    this.id = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.date = const Value.absent(),
    this.note = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.accountId = const Value.absent(),
    this.isRecurring = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.nextDueDate = const Value.absent(),
    this.recurrenceEndDate = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.fxCurrency = const Value.absent(),
    this.fxAmountMinor = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.externalId = const Value.absent(),
    this.templateOnly = const Value.absent(),
  });
  ExpensesCompanion.insert({
    this.id = const Value.absent(),
    required int amountMinor,
    required int categoryId,
    required DateTime date,
    this.note = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.accountId = const Value.absent(),
    this.isRecurring = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.nextDueDate = const Value.absent(),
    this.recurrenceEndDate = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.fxCurrency = const Value.absent(),
    this.fxAmountMinor = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.externalId = const Value.absent(),
    this.templateOnly = const Value.absent(),
  }) : amountMinor = Value(amountMinor),
       categoryId = Value(categoryId),
       date = Value(date);
  static Insertable<ExpenseRow> custom({
    Expression<int>? id,
    Expression<int>? amountMinor,
    Expression<int>? categoryId,
    Expression<DateTime>? date,
    Expression<String>? note,
    Expression<String>? paymentMethod,
    Expression<int>? accountId,
    Expression<bool>? isRecurring,
    Expression<String>? recurrence,
    Expression<DateTime>? nextDueDate,
    Expression<DateTime>? recurrenceEndDate,
    Expression<int>? toAccountId,
    Expression<int>? tagId,
    Expression<String>? fxCurrency,
    Expression<int>? fxAmountMinor,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? externalId,
    Expression<bool>? templateOnly,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (categoryId != null) 'category_id': categoryId,
      if (date != null) 'date': date,
      if (note != null) 'note': note,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (accountId != null) 'account_id': accountId,
      if (isRecurring != null) 'is_recurring': isRecurring,
      if (recurrence != null) 'recurrence': recurrence,
      if (nextDueDate != null) 'next_due_date': nextDueDate,
      if (recurrenceEndDate != null) 'recurrence_end_date': recurrenceEndDate,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (tagId != null) 'tag_id': tagId,
      if (fxCurrency != null) 'fx_currency': fxCurrency,
      if (fxAmountMinor != null) 'fx_amount_minor': fxAmountMinor,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (externalId != null) 'external_id': externalId,
      if (templateOnly != null) 'template_only': templateOnly,
    });
  }

  ExpensesCompanion copyWith({
    Value<int>? id,
    Value<int>? amountMinor,
    Value<int>? categoryId,
    Value<DateTime>? date,
    Value<String?>? note,
    Value<String?>? paymentMethod,
    Value<int?>? accountId,
    Value<bool>? isRecurring,
    Value<Recurrence?>? recurrence,
    Value<DateTime?>? nextDueDate,
    Value<DateTime?>? recurrenceEndDate,
    Value<int?>? toAccountId,
    Value<int?>? tagId,
    Value<String?>? fxCurrency,
    Value<int?>? fxAmountMinor,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? externalId,
    Value<bool>? templateOnly,
  }) {
    return ExpensesCompanion(
      id: id ?? this.id,
      amountMinor: amountMinor ?? this.amountMinor,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      note: note ?? this.note,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      accountId: accountId ?? this.accountId,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrence: recurrence ?? this.recurrence,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      recurrenceEndDate: recurrenceEndDate ?? this.recurrenceEndDate,
      toAccountId: toAccountId ?? this.toAccountId,
      tagId: tagId ?? this.tagId,
      fxCurrency: fxCurrency ?? this.fxCurrency,
      fxAmountMinor: fxAmountMinor ?? this.fxAmountMinor,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      externalId: externalId ?? this.externalId,
      templateOnly: templateOnly ?? this.templateOnly,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (isRecurring.present) {
      map['is_recurring'] = Variable<bool>(isRecurring.value);
    }
    if (recurrence.present) {
      map['recurrence'] = Variable<String>(
        $ExpensesTable.$converterrecurrencen.toSql(recurrence.value),
      );
    }
    if (nextDueDate.present) {
      map['next_due_date'] = Variable<DateTime>(nextDueDate.value);
    }
    if (recurrenceEndDate.present) {
      map['recurrence_end_date'] = Variable<DateTime>(recurrenceEndDate.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<int>(toAccountId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<int>(tagId.value);
    }
    if (fxCurrency.present) {
      map['fx_currency'] = Variable<String>(fxCurrency.value);
    }
    if (fxAmountMinor.present) {
      map['fx_amount_minor'] = Variable<int>(fxAmountMinor.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (templateOnly.present) {
      map['template_only'] = Variable<bool>(templateOnly.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpensesCompanion(')
          ..write('id: $id, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('categoryId: $categoryId, ')
          ..write('date: $date, ')
          ..write('note: $note, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('accountId: $accountId, ')
          ..write('isRecurring: $isRecurring, ')
          ..write('recurrence: $recurrence, ')
          ..write('nextDueDate: $nextDueDate, ')
          ..write('recurrenceEndDate: $recurrenceEndDate, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('tagId: $tagId, ')
          ..write('fxCurrency: $fxCurrency, ')
          ..write('fxAmountMinor: $fxAmountMinor, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('externalId: $externalId, ')
          ..write('templateOnly: $templateOnly')
          ..write(')'))
        .toString();
  }
}

class $BudgetsTable extends Budgets with TableInfo<$BudgetsTable, BudgetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BudgetPeriod, String> period =
      GeneratedColumn<String>(
        'period',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('monthly'),
      ).withConverter<BudgetPeriod>($BudgetsTable.$converterperiod);
  static const VerificationMeta _monthKeyMeta = const VerificationMeta(
    'monthKey',
  );
  @override
  late final GeneratedColumn<String> monthKey = GeneratedColumn<String>(
    'month_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: generateExternalId,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    categoryId,
    amountMinor,
    period,
    monthKey,
    externalId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budgets';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('month_key')) {
      context.handle(
        _monthKeyMeta,
        monthKey.isAcceptableOrUnknown(data['month_key']!, _monthKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_monthKeyMeta);
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BudgetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      period: $BudgetsTable.$converterperiod.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}period'],
        )!,
      ),
      monthKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}month_key'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
    );
  }

  @override
  $BudgetsTable createAlias(String alias) {
    return $BudgetsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BudgetPeriod, String, String> $converterperiod =
      const EnumNameConverter<BudgetPeriod>(BudgetPeriod.values);
}

class BudgetRow extends DataClass implements Insertable<BudgetRow> {
  final int id;

  /// Null = overall monthly budget; set = per-category budget.
  final int? categoryId;
  final int amountMinor;
  final BudgetPeriod period;

  /// 'YYYY-MM' — which month this budget applies to. See [monthKeyFor].
  final String monthKey;

  /// Stable cross-device/cross-backup identity — see `docs/backup-schema.md`.
  final String? externalId;
  const BudgetRow({
    required this.id,
    this.categoryId,
    required this.amountMinor,
    required this.period,
    required this.monthKey,
    this.externalId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    map['amount_minor'] = Variable<int>(amountMinor);
    {
      map['period'] = Variable<String>(
        $BudgetsTable.$converterperiod.toSql(period),
      );
    }
    map['month_key'] = Variable<String>(monthKey);
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    return map;
  }

  BudgetsCompanion toCompanion(bool nullToAbsent) {
    return BudgetsCompanion(
      id: Value(id),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      amountMinor: Value(amountMinor),
      period: Value(period),
      monthKey: Value(monthKey),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
    );
  }

  factory BudgetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetRow(
      id: serializer.fromJson<int>(json['id']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      period: $BudgetsTable.$converterperiod.fromJson(
        serializer.fromJson<String>(json['period']),
      ),
      monthKey: serializer.fromJson<String>(json['monthKey']),
      externalId: serializer.fromJson<String?>(json['externalId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'categoryId': serializer.toJson<int?>(categoryId),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'period': serializer.toJson<String>(
        $BudgetsTable.$converterperiod.toJson(period),
      ),
      'monthKey': serializer.toJson<String>(monthKey),
      'externalId': serializer.toJson<String?>(externalId),
    };
  }

  BudgetRow copyWith({
    int? id,
    Value<int?> categoryId = const Value.absent(),
    int? amountMinor,
    BudgetPeriod? period,
    String? monthKey,
    Value<String?> externalId = const Value.absent(),
  }) => BudgetRow(
    id: id ?? this.id,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    amountMinor: amountMinor ?? this.amountMinor,
    period: period ?? this.period,
    monthKey: monthKey ?? this.monthKey,
    externalId: externalId.present ? externalId.value : this.externalId,
  );
  BudgetRow copyWithCompanion(BudgetsCompanion data) {
    return BudgetRow(
      id: data.id.present ? data.id.value : this.id,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      period: data.period.present ? data.period.value : this.period,
      monthKey: data.monthKey.present ? data.monthKey.value : this.monthKey,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetRow(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('period: $period, ')
          ..write('monthKey: $monthKey, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, categoryId, amountMinor, period, monthKey, externalId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetRow &&
          other.id == this.id &&
          other.categoryId == this.categoryId &&
          other.amountMinor == this.amountMinor &&
          other.period == this.period &&
          other.monthKey == this.monthKey &&
          other.externalId == this.externalId);
}

class BudgetsCompanion extends UpdateCompanion<BudgetRow> {
  final Value<int> id;
  final Value<int?> categoryId;
  final Value<int> amountMinor;
  final Value<BudgetPeriod> period;
  final Value<String> monthKey;
  final Value<String?> externalId;
  const BudgetsCompanion({
    this.id = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.period = const Value.absent(),
    this.monthKey = const Value.absent(),
    this.externalId = const Value.absent(),
  });
  BudgetsCompanion.insert({
    this.id = const Value.absent(),
    this.categoryId = const Value.absent(),
    required int amountMinor,
    this.period = const Value.absent(),
    required String monthKey,
    this.externalId = const Value.absent(),
  }) : amountMinor = Value(amountMinor),
       monthKey = Value(monthKey);
  static Insertable<BudgetRow> custom({
    Expression<int>? id,
    Expression<int>? categoryId,
    Expression<int>? amountMinor,
    Expression<String>? period,
    Expression<String>? monthKey,
    Expression<String>? externalId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (categoryId != null) 'category_id': categoryId,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (period != null) 'period': period,
      if (monthKey != null) 'month_key': monthKey,
      if (externalId != null) 'external_id': externalId,
    });
  }

  BudgetsCompanion copyWith({
    Value<int>? id,
    Value<int?>? categoryId,
    Value<int>? amountMinor,
    Value<BudgetPeriod>? period,
    Value<String>? monthKey,
    Value<String?>? externalId,
  }) {
    return BudgetsCompanion(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      amountMinor: amountMinor ?? this.amountMinor,
      period: period ?? this.period,
      monthKey: monthKey ?? this.monthKey,
      externalId: externalId ?? this.externalId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (period.present) {
      map['period'] = Variable<String>(
        $BudgetsTable.$converterperiod.toSql(period.value),
      );
    }
    if (monthKey.present) {
      map['month_key'] = Variable<String>(monthKey.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetsCompanion(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('period: $period, ')
          ..write('monthKey: $monthKey, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String? value;
  const SettingRow({required this.key, this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(
      key: Value(key),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
    );
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String?>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String?>(value),
    };
  }

  SettingRow copyWith({
    String? key,
    Value<String?> value = const Value.absent(),
  }) => SettingRow(
    key: key ?? this.key,
    value: value.present ? value.value : this.value,
  );
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String?> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String?>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExpenseReceiptsTable extends ExpenseReceipts
    with TableInfo<$ExpenseReceiptsTable, ExpenseReceiptRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExpenseReceiptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _expenseIdMeta = const VerificationMeta(
    'expenseId',
  );
  @override
  late final GeneratedColumn<int> expenseId = GeneratedColumn<int>(
    'expense_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES expenses (id)',
    ),
  );
  static const VerificationMeta _photoBytesMeta = const VerificationMeta(
    'photoBytes',
  );
  @override
  late final GeneratedColumn<Uint8List> photoBytes = GeneratedColumn<Uint8List>(
    'photo_bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, expenseId, photoBytes, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expense_receipts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExpenseReceiptRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('expense_id')) {
      context.handle(
        _expenseIdMeta,
        expenseId.isAcceptableOrUnknown(data['expense_id']!, _expenseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_expenseIdMeta);
    }
    if (data.containsKey('photo_bytes')) {
      context.handle(
        _photoBytesMeta,
        photoBytes.isAcceptableOrUnknown(data['photo_bytes']!, _photoBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_photoBytesMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExpenseReceiptRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExpenseReceiptRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      expenseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expense_id'],
      )!,
      photoBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}photo_bytes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ExpenseReceiptsTable createAlias(String alias) {
    return $ExpenseReceiptsTable(attachedDatabase, alias);
  }
}

class ExpenseReceiptRow extends DataClass
    implements Insertable<ExpenseReceiptRow> {
  final int id;

  /// No `onDelete` cascade: like every other FK relationship in this schema
  /// (categories, tags, budgets), cleanup is explicit application code, not a
  /// DB-level trigger. Deleting the parent expense deliberately leaves this
  /// row in place rather than deleting it — see [AppDatabase.pruneOrphanedReceipts].
  final int expenseId;
  final Uint8List photoBytes;
  final DateTime createdAt;
  const ExpenseReceiptRow({
    required this.id,
    required this.expenseId,
    required this.photoBytes,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['expense_id'] = Variable<int>(expenseId);
    map['photo_bytes'] = Variable<Uint8List>(photoBytes);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ExpenseReceiptsCompanion toCompanion(bool nullToAbsent) {
    return ExpenseReceiptsCompanion(
      id: Value(id),
      expenseId: Value(expenseId),
      photoBytes: Value(photoBytes),
      createdAt: Value(createdAt),
    );
  }

  factory ExpenseReceiptRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExpenseReceiptRow(
      id: serializer.fromJson<int>(json['id']),
      expenseId: serializer.fromJson<int>(json['expenseId']),
      photoBytes: serializer.fromJson<Uint8List>(json['photoBytes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'expenseId': serializer.toJson<int>(expenseId),
      'photoBytes': serializer.toJson<Uint8List>(photoBytes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ExpenseReceiptRow copyWith({
    int? id,
    int? expenseId,
    Uint8List? photoBytes,
    DateTime? createdAt,
  }) => ExpenseReceiptRow(
    id: id ?? this.id,
    expenseId: expenseId ?? this.expenseId,
    photoBytes: photoBytes ?? this.photoBytes,
    createdAt: createdAt ?? this.createdAt,
  );
  ExpenseReceiptRow copyWithCompanion(ExpenseReceiptsCompanion data) {
    return ExpenseReceiptRow(
      id: data.id.present ? data.id.value : this.id,
      expenseId: data.expenseId.present ? data.expenseId.value : this.expenseId,
      photoBytes: data.photoBytes.present
          ? data.photoBytes.value
          : this.photoBytes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExpenseReceiptRow(')
          ..write('id: $id, ')
          ..write('expenseId: $expenseId, ')
          ..write('photoBytes: $photoBytes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    expenseId,
    $driftBlobEquality.hash(photoBytes),
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExpenseReceiptRow &&
          other.id == this.id &&
          other.expenseId == this.expenseId &&
          $driftBlobEquality.equals(other.photoBytes, this.photoBytes) &&
          other.createdAt == this.createdAt);
}

class ExpenseReceiptsCompanion extends UpdateCompanion<ExpenseReceiptRow> {
  final Value<int> id;
  final Value<int> expenseId;
  final Value<Uint8List> photoBytes;
  final Value<DateTime> createdAt;
  const ExpenseReceiptsCompanion({
    this.id = const Value.absent(),
    this.expenseId = const Value.absent(),
    this.photoBytes = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ExpenseReceiptsCompanion.insert({
    this.id = const Value.absent(),
    required int expenseId,
    required Uint8List photoBytes,
    this.createdAt = const Value.absent(),
  }) : expenseId = Value(expenseId),
       photoBytes = Value(photoBytes);
  static Insertable<ExpenseReceiptRow> custom({
    Expression<int>? id,
    Expression<int>? expenseId,
    Expression<Uint8List>? photoBytes,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (expenseId != null) 'expense_id': expenseId,
      if (photoBytes != null) 'photo_bytes': photoBytes,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ExpenseReceiptsCompanion copyWith({
    Value<int>? id,
    Value<int>? expenseId,
    Value<Uint8List>? photoBytes,
    Value<DateTime>? createdAt,
  }) {
    return ExpenseReceiptsCompanion(
      id: id ?? this.id,
      expenseId: expenseId ?? this.expenseId,
      photoBytes: photoBytes ?? this.photoBytes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (expenseId.present) {
      map['expense_id'] = Variable<int>(expenseId.value);
    }
    if (photoBytes.present) {
      map['photo_bytes'] = Variable<Uint8List>(photoBytes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpenseReceiptsCompanion(')
          ..write('id: $id, ')
          ..write('expenseId: $expenseId, ')
          ..write('photoBytes: $photoBytes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $AccountPlansTable extends AccountPlans
    with TableInfo<$AccountPlansTable, AccountPlanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES accounts (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<PlanKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PlanKind>($AccountPlansTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<InterestMode, String>
  interestMode = GeneratedColumn<String>(
    'interest_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('floating'),
  ).withConverter<InterestMode>($AccountPlansTable.$converterinterestMode);
  static const VerificationMeta _ratesMeta = const VerificationMeta('rates');
  @override
  late final GeneratedColumn<String> rates = GeneratedColumn<String>(
    'rates',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _everyMonthsMeta = const VerificationMeta(
    'everyMonths',
  );
  @override
  late final GeneratedColumn<int> everyMonths = GeneratedColumn<int>(
    'every_months',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _interestDayMeta = const VerificationMeta(
    'interestDay',
  );
  @override
  late final GeneratedColumn<int> interestDay = GeneratedColumn<int>(
    'interest_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(31),
  );
  static const VerificationMeta _nextInterestDateMeta = const VerificationMeta(
    'nextInterestDate',
  );
  @override
  late final GeneratedColumn<DateTime> nextInterestDate =
      GeneratedColumn<DateTime>(
        'next_interest_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _interestFromMeta = const VerificationMeta(
    'interestFrom',
  );
  @override
  late final GeneratedColumn<DateTime> interestFrom = GeneratedColumn<DateTime>(
    'interest_from',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startBalanceMinorMeta = const VerificationMeta(
    'startBalanceMinor',
  );
  @override
  late final GeneratedColumn<int> startBalanceMinor = GeneratedColumn<int>(
    'start_balance_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _periodsPostedMeta = const VerificationMeta(
    'periodsPosted',
  );
  @override
  late final GeneratedColumn<int> periodsPosted = GeneratedColumn<int>(
    'periods_posted',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _yearBaseMinorMeta = const VerificationMeta(
    'yearBaseMinor',
  );
  @override
  late final GeneratedColumn<int> yearBaseMinor = GeneratedColumn<int>(
    'year_base_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _paymentMinorMeta = const VerificationMeta(
    'paymentMinor',
  );
  @override
  late final GeneratedColumn<int> paymentMinor = GeneratedColumn<int>(
    'payment_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paymentDayMeta = const VerificationMeta(
    'paymentDay',
  );
  @override
  late final GeneratedColumn<int> paymentDay = GeneratedColumn<int>(
    'payment_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(5),
  );
  static const VerificationMeta _nextPaymentDateMeta = const VerificationMeta(
    'nextPaymentDate',
  );
  @override
  late final GeneratedColumn<DateTime> nextPaymentDate =
      GeneratedColumn<DateTime>(
        'next_payment_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _payFromAccountIdMeta = const VerificationMeta(
    'payFromAccountId',
  );
  @override
  late final GeneratedColumn<int> payFromAccountId = GeneratedColumn<int>(
    'pay_from_account_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _autoPayMeta = const VerificationMeta(
    'autoPay',
  );
  @override
  late final GeneratedColumn<bool> autoPay = GeneratedColumn<bool>(
    'auto_pay',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_pay" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _countAsSpendingMeta = const VerificationMeta(
    'countAsSpending',
  );
  @override
  late final GeneratedColumn<bool> countAsSpending = GeneratedColumn<bool>(
    'count_as_spending',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("count_as_spending" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _spendingCategoryIdMeta =
      const VerificationMeta('spendingCategoryId');
  @override
  late final GeneratedColumn<int> spendingCategoryId = GeneratedColumn<int>(
    'spending_category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _earnedBeforeMinorMeta = const VerificationMeta(
    'earnedBeforeMinor',
  );
  @override
  late final GeneratedColumn<int> earnedBeforeMinor = GeneratedColumn<int>(
    'earned_before_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _remindToUpdateMeta = const VerificationMeta(
    'remindToUpdate',
  );
  @override
  late final GeneratedColumn<bool> remindToUpdate = GeneratedColumn<bool>(
    'remind_to_update',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remind_to_update" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _estimateBpsMeta = const VerificationMeta(
    'estimateBps',
  );
  @override
  late final GeneratedColumn<int> estimateBps = GeneratedColumn<int>(
    'estimate_bps',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paymentEveryMonthsMeta =
      const VerificationMeta('paymentEveryMonths');
  @override
  late final GeneratedColumn<int> paymentEveryMonths = GeneratedColumn<int>(
    'payment_every_months',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _paymentUntilMeta = const VerificationMeta(
    'paymentUntil',
  );
  @override
  late final GeneratedColumn<DateTime> paymentUntil = GeneratedColumn<DateTime>(
    'payment_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maturesOnMeta = const VerificationMeta(
    'maturesOn',
  );
  @override
  late final GeneratedColumn<DateTime> maturesOn = GeneratedColumn<DateTime>(
    'matures_on',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maturesMinorMeta = const VerificationMeta(
    'maturesMinor',
  );
  @override
  late final GeneratedColumn<int> maturesMinor = GeneratedColumn<int>(
    'matures_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paidOutOnMeta = const VerificationMeta(
    'paidOutOn',
  );
  @override
  late final GeneratedColumn<DateTime> paidOutOn = GeneratedColumn<DateTime>(
    'paid_out_on',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: generateExternalId,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    kind,
    interestMode,
    rates,
    everyMonths,
    interestDay,
    nextInterestDate,
    interestFrom,
    startDate,
    startBalanceMinor,
    periodsPosted,
    yearBaseMinor,
    paymentMinor,
    paymentDay,
    nextPaymentDate,
    payFromAccountId,
    autoPay,
    countAsSpending,
    spendingCategoryId,
    earnedBeforeMinor,
    remindToUpdate,
    estimateBps,
    paymentEveryMonths,
    paymentUntil,
    maturesOn,
    maturesMinor,
    paidOutOn,
    externalId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'account_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountPlanRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('rates')) {
      context.handle(
        _ratesMeta,
        rates.isAcceptableOrUnknown(data['rates']!, _ratesMeta),
      );
    }
    if (data.containsKey('every_months')) {
      context.handle(
        _everyMonthsMeta,
        everyMonths.isAcceptableOrUnknown(
          data['every_months']!,
          _everyMonthsMeta,
        ),
      );
    }
    if (data.containsKey('interest_day')) {
      context.handle(
        _interestDayMeta,
        interestDay.isAcceptableOrUnknown(
          data['interest_day']!,
          _interestDayMeta,
        ),
      );
    }
    if (data.containsKey('next_interest_date')) {
      context.handle(
        _nextInterestDateMeta,
        nextInterestDate.isAcceptableOrUnknown(
          data['next_interest_date']!,
          _nextInterestDateMeta,
        ),
      );
    }
    if (data.containsKey('interest_from')) {
      context.handle(
        _interestFromMeta,
        interestFrom.isAcceptableOrUnknown(
          data['interest_from']!,
          _interestFromMeta,
        ),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('start_balance_minor')) {
      context.handle(
        _startBalanceMinorMeta,
        startBalanceMinor.isAcceptableOrUnknown(
          data['start_balance_minor']!,
          _startBalanceMinorMeta,
        ),
      );
    }
    if (data.containsKey('periods_posted')) {
      context.handle(
        _periodsPostedMeta,
        periodsPosted.isAcceptableOrUnknown(
          data['periods_posted']!,
          _periodsPostedMeta,
        ),
      );
    }
    if (data.containsKey('year_base_minor')) {
      context.handle(
        _yearBaseMinorMeta,
        yearBaseMinor.isAcceptableOrUnknown(
          data['year_base_minor']!,
          _yearBaseMinorMeta,
        ),
      );
    }
    if (data.containsKey('payment_minor')) {
      context.handle(
        _paymentMinorMeta,
        paymentMinor.isAcceptableOrUnknown(
          data['payment_minor']!,
          _paymentMinorMeta,
        ),
      );
    }
    if (data.containsKey('payment_day')) {
      context.handle(
        _paymentDayMeta,
        paymentDay.isAcceptableOrUnknown(data['payment_day']!, _paymentDayMeta),
      );
    }
    if (data.containsKey('next_payment_date')) {
      context.handle(
        _nextPaymentDateMeta,
        nextPaymentDate.isAcceptableOrUnknown(
          data['next_payment_date']!,
          _nextPaymentDateMeta,
        ),
      );
    }
    if (data.containsKey('pay_from_account_id')) {
      context.handle(
        _payFromAccountIdMeta,
        payFromAccountId.isAcceptableOrUnknown(
          data['pay_from_account_id']!,
          _payFromAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('auto_pay')) {
      context.handle(
        _autoPayMeta,
        autoPay.isAcceptableOrUnknown(data['auto_pay']!, _autoPayMeta),
      );
    }
    if (data.containsKey('count_as_spending')) {
      context.handle(
        _countAsSpendingMeta,
        countAsSpending.isAcceptableOrUnknown(
          data['count_as_spending']!,
          _countAsSpendingMeta,
        ),
      );
    }
    if (data.containsKey('spending_category_id')) {
      context.handle(
        _spendingCategoryIdMeta,
        spendingCategoryId.isAcceptableOrUnknown(
          data['spending_category_id']!,
          _spendingCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('earned_before_minor')) {
      context.handle(
        _earnedBeforeMinorMeta,
        earnedBeforeMinor.isAcceptableOrUnknown(
          data['earned_before_minor']!,
          _earnedBeforeMinorMeta,
        ),
      );
    }
    if (data.containsKey('remind_to_update')) {
      context.handle(
        _remindToUpdateMeta,
        remindToUpdate.isAcceptableOrUnknown(
          data['remind_to_update']!,
          _remindToUpdateMeta,
        ),
      );
    }
    if (data.containsKey('estimate_bps')) {
      context.handle(
        _estimateBpsMeta,
        estimateBps.isAcceptableOrUnknown(
          data['estimate_bps']!,
          _estimateBpsMeta,
        ),
      );
    }
    if (data.containsKey('payment_every_months')) {
      context.handle(
        _paymentEveryMonthsMeta,
        paymentEveryMonths.isAcceptableOrUnknown(
          data['payment_every_months']!,
          _paymentEveryMonthsMeta,
        ),
      );
    }
    if (data.containsKey('payment_until')) {
      context.handle(
        _paymentUntilMeta,
        paymentUntil.isAcceptableOrUnknown(
          data['payment_until']!,
          _paymentUntilMeta,
        ),
      );
    }
    if (data.containsKey('matures_on')) {
      context.handle(
        _maturesOnMeta,
        maturesOn.isAcceptableOrUnknown(data['matures_on']!, _maturesOnMeta),
      );
    }
    if (data.containsKey('matures_minor')) {
      context.handle(
        _maturesMinorMeta,
        maturesMinor.isAcceptableOrUnknown(
          data['matures_minor']!,
          _maturesMinorMeta,
        ),
      );
    }
    if (data.containsKey('paid_out_on')) {
      context.handle(
        _paidOutOnMeta,
        paidOutOn.isAcceptableOrUnknown(data['paid_out_on']!, _paidOutOnMeta),
      );
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountPlanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountPlanRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}account_id'],
      )!,
      kind: $AccountPlansTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      interestMode: $AccountPlansTable.$converterinterestMode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}interest_mode'],
        )!,
      ),
      rates: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rates'],
      )!,
      everyMonths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}every_months'],
      )!,
      interestDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interest_day'],
      )!,
      nextInterestDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_interest_date'],
      ),
      interestFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}interest_from'],
      ),
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      )!,
      startBalanceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_balance_minor'],
      )!,
      periodsPosted: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}periods_posted'],
      )!,
      yearBaseMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year_base_minor'],
      )!,
      paymentMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}payment_minor'],
      ),
      paymentDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}payment_day'],
      )!,
      nextPaymentDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_payment_date'],
      ),
      payFromAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pay_from_account_id'],
      ),
      autoPay: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_pay'],
      )!,
      countAsSpending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}count_as_spending'],
      )!,
      spendingCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}spending_category_id'],
      ),
      earnedBeforeMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}earned_before_minor'],
      )!,
      remindToUpdate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}remind_to_update'],
      )!,
      estimateBps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimate_bps'],
      ),
      paymentEveryMonths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}payment_every_months'],
      )!,
      paymentUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}payment_until'],
      ),
      maturesOn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}matures_on'],
      ),
      maturesMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}matures_minor'],
      ),
      paidOutOn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}paid_out_on'],
      ),
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
    );
  }

  @override
  $AccountPlansTable createAlias(String alias) {
    return $AccountPlansTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PlanKind, String, String> $converterkind =
      const EnumNameConverter<PlanKind>(PlanKind.values);
  static JsonTypeConverter2<InterestMode, String, String>
  $converterinterestMode = const EnumNameConverter<InterestMode>(
    InterestMode.values,
  );
}

class AccountPlanRow extends DataClass implements Insertable<AccountPlanRow> {
  final int id;
  final int accountId;
  final PlanKind kind;
  final InterestMode interestMode;

  /// Yearly rate in basis points (7.9% = 790) with the day each one took
  /// effect, oldest first: `2026-04-01:710;2027-01-01:700`. Kept as history
  /// because interest credited once a year has to use the rate each month
  /// really had.
  final String rates;

  /// Months between interest entries: 1, 3 or 12.
  final int everyMonths;

  /// Day of the month interest is added; 31 means the last day.
  final int interestDay;
  final DateTime? nextInterestDate;

  /// [PlanKind.steady]: the first month whose interest hasn't been added yet,
  /// as its first day. Moves on with every interest entry.
  final DateTime? interestFrom;

  /// When the plan began, and what was owed or held then: the left end of a
  /// loan's graph. Interest is never worked out for days before this.
  final DateTime startDate;
  final int startBalanceMinor;

  /// Interest entries made so far, and what this loan year's fixed interest
  /// is worked out on. Only [InterestMode.fixedYear] reads them.
  final int periodsPosted;
  final int yearBaseMinor;

  /// The EMI, or a monthly deposit into an investment. Null = none.
  final int? paymentMinor;
  final int paymentDay;
  final DateTime? nextPaymentDate;
  final int? payFromAccountId;

  /// Whether the payment is recorded by itself on its day.
  final bool autoPay;

  /// Whether an EMI counts as spending ([Expenses.toAccountId]) or is only
  /// money moved between accounts (a transfer).
  final bool countAsSpending;
  final int? spendingCategoryId;

  /// How much of the opening balance was already growth when the plan was
  /// set up, so "put in" and "earned" are right from the first day.
  final int earnedBeforeMinor;

  /// [PlanKind.market]: a monthly nudge to update the value, and a yearly
  /// rate (basis points) for an on-screen estimate in between. The estimate
  /// is never added to the balance.
  final bool remindToUpdate;
  final int? estimateBps;

  /// [PlanKind.payout] (schema v25). Months between payments, 0 for a single
  /// one; every other kind pays monthly. [paymentUntil] is the day of the last
  /// payment.
  final int paymentEveryMonths;
  final DateTime? paymentUntil;

  /// [PlanKind.payout]: when the money comes back and how much, then the day
  /// it really did.
  final DateTime? maturesOn;
  final int? maturesMinor;
  final DateTime? paidOutOn;

  /// Stable cross-device/cross-backup identity — see `docs/backup-schema.md`.
  final String? externalId;
  const AccountPlanRow({
    required this.id,
    required this.accountId,
    required this.kind,
    required this.interestMode,
    required this.rates,
    required this.everyMonths,
    required this.interestDay,
    this.nextInterestDate,
    this.interestFrom,
    required this.startDate,
    required this.startBalanceMinor,
    required this.periodsPosted,
    required this.yearBaseMinor,
    this.paymentMinor,
    required this.paymentDay,
    this.nextPaymentDate,
    this.payFromAccountId,
    required this.autoPay,
    required this.countAsSpending,
    this.spendingCategoryId,
    required this.earnedBeforeMinor,
    required this.remindToUpdate,
    this.estimateBps,
    required this.paymentEveryMonths,
    this.paymentUntil,
    this.maturesOn,
    this.maturesMinor,
    this.paidOutOn,
    this.externalId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['account_id'] = Variable<int>(accountId);
    {
      map['kind'] = Variable<String>(
        $AccountPlansTable.$converterkind.toSql(kind),
      );
    }
    {
      map['interest_mode'] = Variable<String>(
        $AccountPlansTable.$converterinterestMode.toSql(interestMode),
      );
    }
    map['rates'] = Variable<String>(rates);
    map['every_months'] = Variable<int>(everyMonths);
    map['interest_day'] = Variable<int>(interestDay);
    if (!nullToAbsent || nextInterestDate != null) {
      map['next_interest_date'] = Variable<DateTime>(nextInterestDate);
    }
    if (!nullToAbsent || interestFrom != null) {
      map['interest_from'] = Variable<DateTime>(interestFrom);
    }
    map['start_date'] = Variable<DateTime>(startDate);
    map['start_balance_minor'] = Variable<int>(startBalanceMinor);
    map['periods_posted'] = Variable<int>(periodsPosted);
    map['year_base_minor'] = Variable<int>(yearBaseMinor);
    if (!nullToAbsent || paymentMinor != null) {
      map['payment_minor'] = Variable<int>(paymentMinor);
    }
    map['payment_day'] = Variable<int>(paymentDay);
    if (!nullToAbsent || nextPaymentDate != null) {
      map['next_payment_date'] = Variable<DateTime>(nextPaymentDate);
    }
    if (!nullToAbsent || payFromAccountId != null) {
      map['pay_from_account_id'] = Variable<int>(payFromAccountId);
    }
    map['auto_pay'] = Variable<bool>(autoPay);
    map['count_as_spending'] = Variable<bool>(countAsSpending);
    if (!nullToAbsent || spendingCategoryId != null) {
      map['spending_category_id'] = Variable<int>(spendingCategoryId);
    }
    map['earned_before_minor'] = Variable<int>(earnedBeforeMinor);
    map['remind_to_update'] = Variable<bool>(remindToUpdate);
    if (!nullToAbsent || estimateBps != null) {
      map['estimate_bps'] = Variable<int>(estimateBps);
    }
    map['payment_every_months'] = Variable<int>(paymentEveryMonths);
    if (!nullToAbsent || paymentUntil != null) {
      map['payment_until'] = Variable<DateTime>(paymentUntil);
    }
    if (!nullToAbsent || maturesOn != null) {
      map['matures_on'] = Variable<DateTime>(maturesOn);
    }
    if (!nullToAbsent || maturesMinor != null) {
      map['matures_minor'] = Variable<int>(maturesMinor);
    }
    if (!nullToAbsent || paidOutOn != null) {
      map['paid_out_on'] = Variable<DateTime>(paidOutOn);
    }
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    return map;
  }

  AccountPlansCompanion toCompanion(bool nullToAbsent) {
    return AccountPlansCompanion(
      id: Value(id),
      accountId: Value(accountId),
      kind: Value(kind),
      interestMode: Value(interestMode),
      rates: Value(rates),
      everyMonths: Value(everyMonths),
      interestDay: Value(interestDay),
      nextInterestDate: nextInterestDate == null && nullToAbsent
          ? const Value.absent()
          : Value(nextInterestDate),
      interestFrom: interestFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(interestFrom),
      startDate: Value(startDate),
      startBalanceMinor: Value(startBalanceMinor),
      periodsPosted: Value(periodsPosted),
      yearBaseMinor: Value(yearBaseMinor),
      paymentMinor: paymentMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentMinor),
      paymentDay: Value(paymentDay),
      nextPaymentDate: nextPaymentDate == null && nullToAbsent
          ? const Value.absent()
          : Value(nextPaymentDate),
      payFromAccountId: payFromAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(payFromAccountId),
      autoPay: Value(autoPay),
      countAsSpending: Value(countAsSpending),
      spendingCategoryId: spendingCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(spendingCategoryId),
      earnedBeforeMinor: Value(earnedBeforeMinor),
      remindToUpdate: Value(remindToUpdate),
      estimateBps: estimateBps == null && nullToAbsent
          ? const Value.absent()
          : Value(estimateBps),
      paymentEveryMonths: Value(paymentEveryMonths),
      paymentUntil: paymentUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentUntil),
      maturesOn: maturesOn == null && nullToAbsent
          ? const Value.absent()
          : Value(maturesOn),
      maturesMinor: maturesMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(maturesMinor),
      paidOutOn: paidOutOn == null && nullToAbsent
          ? const Value.absent()
          : Value(paidOutOn),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
    );
  }

  factory AccountPlanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountPlanRow(
      id: serializer.fromJson<int>(json['id']),
      accountId: serializer.fromJson<int>(json['accountId']),
      kind: $AccountPlansTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      interestMode: $AccountPlansTable.$converterinterestMode.fromJson(
        serializer.fromJson<String>(json['interestMode']),
      ),
      rates: serializer.fromJson<String>(json['rates']),
      everyMonths: serializer.fromJson<int>(json['everyMonths']),
      interestDay: serializer.fromJson<int>(json['interestDay']),
      nextInterestDate: serializer.fromJson<DateTime?>(
        json['nextInterestDate'],
      ),
      interestFrom: serializer.fromJson<DateTime?>(json['interestFrom']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      startBalanceMinor: serializer.fromJson<int>(json['startBalanceMinor']),
      periodsPosted: serializer.fromJson<int>(json['periodsPosted']),
      yearBaseMinor: serializer.fromJson<int>(json['yearBaseMinor']),
      paymentMinor: serializer.fromJson<int?>(json['paymentMinor']),
      paymentDay: serializer.fromJson<int>(json['paymentDay']),
      nextPaymentDate: serializer.fromJson<DateTime?>(json['nextPaymentDate']),
      payFromAccountId: serializer.fromJson<int?>(json['payFromAccountId']),
      autoPay: serializer.fromJson<bool>(json['autoPay']),
      countAsSpending: serializer.fromJson<bool>(json['countAsSpending']),
      spendingCategoryId: serializer.fromJson<int?>(json['spendingCategoryId']),
      earnedBeforeMinor: serializer.fromJson<int>(json['earnedBeforeMinor']),
      remindToUpdate: serializer.fromJson<bool>(json['remindToUpdate']),
      estimateBps: serializer.fromJson<int?>(json['estimateBps']),
      paymentEveryMonths: serializer.fromJson<int>(json['paymentEveryMonths']),
      paymentUntil: serializer.fromJson<DateTime?>(json['paymentUntil']),
      maturesOn: serializer.fromJson<DateTime?>(json['maturesOn']),
      maturesMinor: serializer.fromJson<int?>(json['maturesMinor']),
      paidOutOn: serializer.fromJson<DateTime?>(json['paidOutOn']),
      externalId: serializer.fromJson<String?>(json['externalId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'accountId': serializer.toJson<int>(accountId),
      'kind': serializer.toJson<String>(
        $AccountPlansTable.$converterkind.toJson(kind),
      ),
      'interestMode': serializer.toJson<String>(
        $AccountPlansTable.$converterinterestMode.toJson(interestMode),
      ),
      'rates': serializer.toJson<String>(rates),
      'everyMonths': serializer.toJson<int>(everyMonths),
      'interestDay': serializer.toJson<int>(interestDay),
      'nextInterestDate': serializer.toJson<DateTime?>(nextInterestDate),
      'interestFrom': serializer.toJson<DateTime?>(interestFrom),
      'startDate': serializer.toJson<DateTime>(startDate),
      'startBalanceMinor': serializer.toJson<int>(startBalanceMinor),
      'periodsPosted': serializer.toJson<int>(periodsPosted),
      'yearBaseMinor': serializer.toJson<int>(yearBaseMinor),
      'paymentMinor': serializer.toJson<int?>(paymentMinor),
      'paymentDay': serializer.toJson<int>(paymentDay),
      'nextPaymentDate': serializer.toJson<DateTime?>(nextPaymentDate),
      'payFromAccountId': serializer.toJson<int?>(payFromAccountId),
      'autoPay': serializer.toJson<bool>(autoPay),
      'countAsSpending': serializer.toJson<bool>(countAsSpending),
      'spendingCategoryId': serializer.toJson<int?>(spendingCategoryId),
      'earnedBeforeMinor': serializer.toJson<int>(earnedBeforeMinor),
      'remindToUpdate': serializer.toJson<bool>(remindToUpdate),
      'estimateBps': serializer.toJson<int?>(estimateBps),
      'paymentEveryMonths': serializer.toJson<int>(paymentEveryMonths),
      'paymentUntil': serializer.toJson<DateTime?>(paymentUntil),
      'maturesOn': serializer.toJson<DateTime?>(maturesOn),
      'maturesMinor': serializer.toJson<int?>(maturesMinor),
      'paidOutOn': serializer.toJson<DateTime?>(paidOutOn),
      'externalId': serializer.toJson<String?>(externalId),
    };
  }

  AccountPlanRow copyWith({
    int? id,
    int? accountId,
    PlanKind? kind,
    InterestMode? interestMode,
    String? rates,
    int? everyMonths,
    int? interestDay,
    Value<DateTime?> nextInterestDate = const Value.absent(),
    Value<DateTime?> interestFrom = const Value.absent(),
    DateTime? startDate,
    int? startBalanceMinor,
    int? periodsPosted,
    int? yearBaseMinor,
    Value<int?> paymentMinor = const Value.absent(),
    int? paymentDay,
    Value<DateTime?> nextPaymentDate = const Value.absent(),
    Value<int?> payFromAccountId = const Value.absent(),
    bool? autoPay,
    bool? countAsSpending,
    Value<int?> spendingCategoryId = const Value.absent(),
    int? earnedBeforeMinor,
    bool? remindToUpdate,
    Value<int?> estimateBps = const Value.absent(),
    int? paymentEveryMonths,
    Value<DateTime?> paymentUntil = const Value.absent(),
    Value<DateTime?> maturesOn = const Value.absent(),
    Value<int?> maturesMinor = const Value.absent(),
    Value<DateTime?> paidOutOn = const Value.absent(),
    Value<String?> externalId = const Value.absent(),
  }) => AccountPlanRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    kind: kind ?? this.kind,
    interestMode: interestMode ?? this.interestMode,
    rates: rates ?? this.rates,
    everyMonths: everyMonths ?? this.everyMonths,
    interestDay: interestDay ?? this.interestDay,
    nextInterestDate: nextInterestDate.present
        ? nextInterestDate.value
        : this.nextInterestDate,
    interestFrom: interestFrom.present ? interestFrom.value : this.interestFrom,
    startDate: startDate ?? this.startDate,
    startBalanceMinor: startBalanceMinor ?? this.startBalanceMinor,
    periodsPosted: periodsPosted ?? this.periodsPosted,
    yearBaseMinor: yearBaseMinor ?? this.yearBaseMinor,
    paymentMinor: paymentMinor.present ? paymentMinor.value : this.paymentMinor,
    paymentDay: paymentDay ?? this.paymentDay,
    nextPaymentDate: nextPaymentDate.present
        ? nextPaymentDate.value
        : this.nextPaymentDate,
    payFromAccountId: payFromAccountId.present
        ? payFromAccountId.value
        : this.payFromAccountId,
    autoPay: autoPay ?? this.autoPay,
    countAsSpending: countAsSpending ?? this.countAsSpending,
    spendingCategoryId: spendingCategoryId.present
        ? spendingCategoryId.value
        : this.spendingCategoryId,
    earnedBeforeMinor: earnedBeforeMinor ?? this.earnedBeforeMinor,
    remindToUpdate: remindToUpdate ?? this.remindToUpdate,
    estimateBps: estimateBps.present ? estimateBps.value : this.estimateBps,
    paymentEveryMonths: paymentEveryMonths ?? this.paymentEveryMonths,
    paymentUntil: paymentUntil.present ? paymentUntil.value : this.paymentUntil,
    maturesOn: maturesOn.present ? maturesOn.value : this.maturesOn,
    maturesMinor: maturesMinor.present ? maturesMinor.value : this.maturesMinor,
    paidOutOn: paidOutOn.present ? paidOutOn.value : this.paidOutOn,
    externalId: externalId.present ? externalId.value : this.externalId,
  );
  AccountPlanRow copyWithCompanion(AccountPlansCompanion data) {
    return AccountPlanRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      kind: data.kind.present ? data.kind.value : this.kind,
      interestMode: data.interestMode.present
          ? data.interestMode.value
          : this.interestMode,
      rates: data.rates.present ? data.rates.value : this.rates,
      everyMonths: data.everyMonths.present
          ? data.everyMonths.value
          : this.everyMonths,
      interestDay: data.interestDay.present
          ? data.interestDay.value
          : this.interestDay,
      nextInterestDate: data.nextInterestDate.present
          ? data.nextInterestDate.value
          : this.nextInterestDate,
      interestFrom: data.interestFrom.present
          ? data.interestFrom.value
          : this.interestFrom,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      startBalanceMinor: data.startBalanceMinor.present
          ? data.startBalanceMinor.value
          : this.startBalanceMinor,
      periodsPosted: data.periodsPosted.present
          ? data.periodsPosted.value
          : this.periodsPosted,
      yearBaseMinor: data.yearBaseMinor.present
          ? data.yearBaseMinor.value
          : this.yearBaseMinor,
      paymentMinor: data.paymentMinor.present
          ? data.paymentMinor.value
          : this.paymentMinor,
      paymentDay: data.paymentDay.present
          ? data.paymentDay.value
          : this.paymentDay,
      nextPaymentDate: data.nextPaymentDate.present
          ? data.nextPaymentDate.value
          : this.nextPaymentDate,
      payFromAccountId: data.payFromAccountId.present
          ? data.payFromAccountId.value
          : this.payFromAccountId,
      autoPay: data.autoPay.present ? data.autoPay.value : this.autoPay,
      countAsSpending: data.countAsSpending.present
          ? data.countAsSpending.value
          : this.countAsSpending,
      spendingCategoryId: data.spendingCategoryId.present
          ? data.spendingCategoryId.value
          : this.spendingCategoryId,
      earnedBeforeMinor: data.earnedBeforeMinor.present
          ? data.earnedBeforeMinor.value
          : this.earnedBeforeMinor,
      remindToUpdate: data.remindToUpdate.present
          ? data.remindToUpdate.value
          : this.remindToUpdate,
      estimateBps: data.estimateBps.present
          ? data.estimateBps.value
          : this.estimateBps,
      paymentEveryMonths: data.paymentEveryMonths.present
          ? data.paymentEveryMonths.value
          : this.paymentEveryMonths,
      paymentUntil: data.paymentUntil.present
          ? data.paymentUntil.value
          : this.paymentUntil,
      maturesOn: data.maturesOn.present ? data.maturesOn.value : this.maturesOn,
      maturesMinor: data.maturesMinor.present
          ? data.maturesMinor.value
          : this.maturesMinor,
      paidOutOn: data.paidOutOn.present ? data.paidOutOn.value : this.paidOutOn,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountPlanRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('kind: $kind, ')
          ..write('interestMode: $interestMode, ')
          ..write('rates: $rates, ')
          ..write('everyMonths: $everyMonths, ')
          ..write('interestDay: $interestDay, ')
          ..write('nextInterestDate: $nextInterestDate, ')
          ..write('interestFrom: $interestFrom, ')
          ..write('startDate: $startDate, ')
          ..write('startBalanceMinor: $startBalanceMinor, ')
          ..write('periodsPosted: $periodsPosted, ')
          ..write('yearBaseMinor: $yearBaseMinor, ')
          ..write('paymentMinor: $paymentMinor, ')
          ..write('paymentDay: $paymentDay, ')
          ..write('nextPaymentDate: $nextPaymentDate, ')
          ..write('payFromAccountId: $payFromAccountId, ')
          ..write('autoPay: $autoPay, ')
          ..write('countAsSpending: $countAsSpending, ')
          ..write('spendingCategoryId: $spendingCategoryId, ')
          ..write('earnedBeforeMinor: $earnedBeforeMinor, ')
          ..write('remindToUpdate: $remindToUpdate, ')
          ..write('estimateBps: $estimateBps, ')
          ..write('paymentEveryMonths: $paymentEveryMonths, ')
          ..write('paymentUntil: $paymentUntil, ')
          ..write('maturesOn: $maturesOn, ')
          ..write('maturesMinor: $maturesMinor, ')
          ..write('paidOutOn: $paidOutOn, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    accountId,
    kind,
    interestMode,
    rates,
    everyMonths,
    interestDay,
    nextInterestDate,
    interestFrom,
    startDate,
    startBalanceMinor,
    periodsPosted,
    yearBaseMinor,
    paymentMinor,
    paymentDay,
    nextPaymentDate,
    payFromAccountId,
    autoPay,
    countAsSpending,
    spendingCategoryId,
    earnedBeforeMinor,
    remindToUpdate,
    estimateBps,
    paymentEveryMonths,
    paymentUntil,
    maturesOn,
    maturesMinor,
    paidOutOn,
    externalId,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountPlanRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.kind == this.kind &&
          other.interestMode == this.interestMode &&
          other.rates == this.rates &&
          other.everyMonths == this.everyMonths &&
          other.interestDay == this.interestDay &&
          other.nextInterestDate == this.nextInterestDate &&
          other.interestFrom == this.interestFrom &&
          other.startDate == this.startDate &&
          other.startBalanceMinor == this.startBalanceMinor &&
          other.periodsPosted == this.periodsPosted &&
          other.yearBaseMinor == this.yearBaseMinor &&
          other.paymentMinor == this.paymentMinor &&
          other.paymentDay == this.paymentDay &&
          other.nextPaymentDate == this.nextPaymentDate &&
          other.payFromAccountId == this.payFromAccountId &&
          other.autoPay == this.autoPay &&
          other.countAsSpending == this.countAsSpending &&
          other.spendingCategoryId == this.spendingCategoryId &&
          other.earnedBeforeMinor == this.earnedBeforeMinor &&
          other.remindToUpdate == this.remindToUpdate &&
          other.estimateBps == this.estimateBps &&
          other.paymentEveryMonths == this.paymentEveryMonths &&
          other.paymentUntil == this.paymentUntil &&
          other.maturesOn == this.maturesOn &&
          other.maturesMinor == this.maturesMinor &&
          other.paidOutOn == this.paidOutOn &&
          other.externalId == this.externalId);
}

class AccountPlansCompanion extends UpdateCompanion<AccountPlanRow> {
  final Value<int> id;
  final Value<int> accountId;
  final Value<PlanKind> kind;
  final Value<InterestMode> interestMode;
  final Value<String> rates;
  final Value<int> everyMonths;
  final Value<int> interestDay;
  final Value<DateTime?> nextInterestDate;
  final Value<DateTime?> interestFrom;
  final Value<DateTime> startDate;
  final Value<int> startBalanceMinor;
  final Value<int> periodsPosted;
  final Value<int> yearBaseMinor;
  final Value<int?> paymentMinor;
  final Value<int> paymentDay;
  final Value<DateTime?> nextPaymentDate;
  final Value<int?> payFromAccountId;
  final Value<bool> autoPay;
  final Value<bool> countAsSpending;
  final Value<int?> spendingCategoryId;
  final Value<int> earnedBeforeMinor;
  final Value<bool> remindToUpdate;
  final Value<int?> estimateBps;
  final Value<int> paymentEveryMonths;
  final Value<DateTime?> paymentUntil;
  final Value<DateTime?> maturesOn;
  final Value<int?> maturesMinor;
  final Value<DateTime?> paidOutOn;
  final Value<String?> externalId;
  const AccountPlansCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.kind = const Value.absent(),
    this.interestMode = const Value.absent(),
    this.rates = const Value.absent(),
    this.everyMonths = const Value.absent(),
    this.interestDay = const Value.absent(),
    this.nextInterestDate = const Value.absent(),
    this.interestFrom = const Value.absent(),
    this.startDate = const Value.absent(),
    this.startBalanceMinor = const Value.absent(),
    this.periodsPosted = const Value.absent(),
    this.yearBaseMinor = const Value.absent(),
    this.paymentMinor = const Value.absent(),
    this.paymentDay = const Value.absent(),
    this.nextPaymentDate = const Value.absent(),
    this.payFromAccountId = const Value.absent(),
    this.autoPay = const Value.absent(),
    this.countAsSpending = const Value.absent(),
    this.spendingCategoryId = const Value.absent(),
    this.earnedBeforeMinor = const Value.absent(),
    this.remindToUpdate = const Value.absent(),
    this.estimateBps = const Value.absent(),
    this.paymentEveryMonths = const Value.absent(),
    this.paymentUntil = const Value.absent(),
    this.maturesOn = const Value.absent(),
    this.maturesMinor = const Value.absent(),
    this.paidOutOn = const Value.absent(),
    this.externalId = const Value.absent(),
  });
  AccountPlansCompanion.insert({
    this.id = const Value.absent(),
    required int accountId,
    required PlanKind kind,
    this.interestMode = const Value.absent(),
    this.rates = const Value.absent(),
    this.everyMonths = const Value.absent(),
    this.interestDay = const Value.absent(),
    this.nextInterestDate = const Value.absent(),
    this.interestFrom = const Value.absent(),
    required DateTime startDate,
    this.startBalanceMinor = const Value.absent(),
    this.periodsPosted = const Value.absent(),
    this.yearBaseMinor = const Value.absent(),
    this.paymentMinor = const Value.absent(),
    this.paymentDay = const Value.absent(),
    this.nextPaymentDate = const Value.absent(),
    this.payFromAccountId = const Value.absent(),
    this.autoPay = const Value.absent(),
    this.countAsSpending = const Value.absent(),
    this.spendingCategoryId = const Value.absent(),
    this.earnedBeforeMinor = const Value.absent(),
    this.remindToUpdate = const Value.absent(),
    this.estimateBps = const Value.absent(),
    this.paymentEveryMonths = const Value.absent(),
    this.paymentUntil = const Value.absent(),
    this.maturesOn = const Value.absent(),
    this.maturesMinor = const Value.absent(),
    this.paidOutOn = const Value.absent(),
    this.externalId = const Value.absent(),
  }) : accountId = Value(accountId),
       kind = Value(kind),
       startDate = Value(startDate);
  static Insertable<AccountPlanRow> custom({
    Expression<int>? id,
    Expression<int>? accountId,
    Expression<String>? kind,
    Expression<String>? interestMode,
    Expression<String>? rates,
    Expression<int>? everyMonths,
    Expression<int>? interestDay,
    Expression<DateTime>? nextInterestDate,
    Expression<DateTime>? interestFrom,
    Expression<DateTime>? startDate,
    Expression<int>? startBalanceMinor,
    Expression<int>? periodsPosted,
    Expression<int>? yearBaseMinor,
    Expression<int>? paymentMinor,
    Expression<int>? paymentDay,
    Expression<DateTime>? nextPaymentDate,
    Expression<int>? payFromAccountId,
    Expression<bool>? autoPay,
    Expression<bool>? countAsSpending,
    Expression<int>? spendingCategoryId,
    Expression<int>? earnedBeforeMinor,
    Expression<bool>? remindToUpdate,
    Expression<int>? estimateBps,
    Expression<int>? paymentEveryMonths,
    Expression<DateTime>? paymentUntil,
    Expression<DateTime>? maturesOn,
    Expression<int>? maturesMinor,
    Expression<DateTime>? paidOutOn,
    Expression<String>? externalId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (kind != null) 'kind': kind,
      if (interestMode != null) 'interest_mode': interestMode,
      if (rates != null) 'rates': rates,
      if (everyMonths != null) 'every_months': everyMonths,
      if (interestDay != null) 'interest_day': interestDay,
      if (nextInterestDate != null) 'next_interest_date': nextInterestDate,
      if (interestFrom != null) 'interest_from': interestFrom,
      if (startDate != null) 'start_date': startDate,
      if (startBalanceMinor != null) 'start_balance_minor': startBalanceMinor,
      if (periodsPosted != null) 'periods_posted': periodsPosted,
      if (yearBaseMinor != null) 'year_base_minor': yearBaseMinor,
      if (paymentMinor != null) 'payment_minor': paymentMinor,
      if (paymentDay != null) 'payment_day': paymentDay,
      if (nextPaymentDate != null) 'next_payment_date': nextPaymentDate,
      if (payFromAccountId != null) 'pay_from_account_id': payFromAccountId,
      if (autoPay != null) 'auto_pay': autoPay,
      if (countAsSpending != null) 'count_as_spending': countAsSpending,
      if (spendingCategoryId != null)
        'spending_category_id': spendingCategoryId,
      if (earnedBeforeMinor != null) 'earned_before_minor': earnedBeforeMinor,
      if (remindToUpdate != null) 'remind_to_update': remindToUpdate,
      if (estimateBps != null) 'estimate_bps': estimateBps,
      if (paymentEveryMonths != null)
        'payment_every_months': paymentEveryMonths,
      if (paymentUntil != null) 'payment_until': paymentUntil,
      if (maturesOn != null) 'matures_on': maturesOn,
      if (maturesMinor != null) 'matures_minor': maturesMinor,
      if (paidOutOn != null) 'paid_out_on': paidOutOn,
      if (externalId != null) 'external_id': externalId,
    });
  }

  AccountPlansCompanion copyWith({
    Value<int>? id,
    Value<int>? accountId,
    Value<PlanKind>? kind,
    Value<InterestMode>? interestMode,
    Value<String>? rates,
    Value<int>? everyMonths,
    Value<int>? interestDay,
    Value<DateTime?>? nextInterestDate,
    Value<DateTime?>? interestFrom,
    Value<DateTime>? startDate,
    Value<int>? startBalanceMinor,
    Value<int>? periodsPosted,
    Value<int>? yearBaseMinor,
    Value<int?>? paymentMinor,
    Value<int>? paymentDay,
    Value<DateTime?>? nextPaymentDate,
    Value<int?>? payFromAccountId,
    Value<bool>? autoPay,
    Value<bool>? countAsSpending,
    Value<int?>? spendingCategoryId,
    Value<int>? earnedBeforeMinor,
    Value<bool>? remindToUpdate,
    Value<int?>? estimateBps,
    Value<int>? paymentEveryMonths,
    Value<DateTime?>? paymentUntil,
    Value<DateTime?>? maturesOn,
    Value<int?>? maturesMinor,
    Value<DateTime?>? paidOutOn,
    Value<String?>? externalId,
  }) {
    return AccountPlansCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      kind: kind ?? this.kind,
      interestMode: interestMode ?? this.interestMode,
      rates: rates ?? this.rates,
      everyMonths: everyMonths ?? this.everyMonths,
      interestDay: interestDay ?? this.interestDay,
      nextInterestDate: nextInterestDate ?? this.nextInterestDate,
      interestFrom: interestFrom ?? this.interestFrom,
      startDate: startDate ?? this.startDate,
      startBalanceMinor: startBalanceMinor ?? this.startBalanceMinor,
      periodsPosted: periodsPosted ?? this.periodsPosted,
      yearBaseMinor: yearBaseMinor ?? this.yearBaseMinor,
      paymentMinor: paymentMinor ?? this.paymentMinor,
      paymentDay: paymentDay ?? this.paymentDay,
      nextPaymentDate: nextPaymentDate ?? this.nextPaymentDate,
      payFromAccountId: payFromAccountId ?? this.payFromAccountId,
      autoPay: autoPay ?? this.autoPay,
      countAsSpending: countAsSpending ?? this.countAsSpending,
      spendingCategoryId: spendingCategoryId ?? this.spendingCategoryId,
      earnedBeforeMinor: earnedBeforeMinor ?? this.earnedBeforeMinor,
      remindToUpdate: remindToUpdate ?? this.remindToUpdate,
      estimateBps: estimateBps ?? this.estimateBps,
      paymentEveryMonths: paymentEveryMonths ?? this.paymentEveryMonths,
      paymentUntil: paymentUntil ?? this.paymentUntil,
      maturesOn: maturesOn ?? this.maturesOn,
      maturesMinor: maturesMinor ?? this.maturesMinor,
      paidOutOn: paidOutOn ?? this.paidOutOn,
      externalId: externalId ?? this.externalId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $AccountPlansTable.$converterkind.toSql(kind.value),
      );
    }
    if (interestMode.present) {
      map['interest_mode'] = Variable<String>(
        $AccountPlansTable.$converterinterestMode.toSql(interestMode.value),
      );
    }
    if (rates.present) {
      map['rates'] = Variable<String>(rates.value);
    }
    if (everyMonths.present) {
      map['every_months'] = Variable<int>(everyMonths.value);
    }
    if (interestDay.present) {
      map['interest_day'] = Variable<int>(interestDay.value);
    }
    if (nextInterestDate.present) {
      map['next_interest_date'] = Variable<DateTime>(nextInterestDate.value);
    }
    if (interestFrom.present) {
      map['interest_from'] = Variable<DateTime>(interestFrom.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (startBalanceMinor.present) {
      map['start_balance_minor'] = Variable<int>(startBalanceMinor.value);
    }
    if (periodsPosted.present) {
      map['periods_posted'] = Variable<int>(periodsPosted.value);
    }
    if (yearBaseMinor.present) {
      map['year_base_minor'] = Variable<int>(yearBaseMinor.value);
    }
    if (paymentMinor.present) {
      map['payment_minor'] = Variable<int>(paymentMinor.value);
    }
    if (paymentDay.present) {
      map['payment_day'] = Variable<int>(paymentDay.value);
    }
    if (nextPaymentDate.present) {
      map['next_payment_date'] = Variable<DateTime>(nextPaymentDate.value);
    }
    if (payFromAccountId.present) {
      map['pay_from_account_id'] = Variable<int>(payFromAccountId.value);
    }
    if (autoPay.present) {
      map['auto_pay'] = Variable<bool>(autoPay.value);
    }
    if (countAsSpending.present) {
      map['count_as_spending'] = Variable<bool>(countAsSpending.value);
    }
    if (spendingCategoryId.present) {
      map['spending_category_id'] = Variable<int>(spendingCategoryId.value);
    }
    if (earnedBeforeMinor.present) {
      map['earned_before_minor'] = Variable<int>(earnedBeforeMinor.value);
    }
    if (remindToUpdate.present) {
      map['remind_to_update'] = Variable<bool>(remindToUpdate.value);
    }
    if (estimateBps.present) {
      map['estimate_bps'] = Variable<int>(estimateBps.value);
    }
    if (paymentEveryMonths.present) {
      map['payment_every_months'] = Variable<int>(paymentEveryMonths.value);
    }
    if (paymentUntil.present) {
      map['payment_until'] = Variable<DateTime>(paymentUntil.value);
    }
    if (maturesOn.present) {
      map['matures_on'] = Variable<DateTime>(maturesOn.value);
    }
    if (maturesMinor.present) {
      map['matures_minor'] = Variable<int>(maturesMinor.value);
    }
    if (paidOutOn.present) {
      map['paid_out_on'] = Variable<DateTime>(paidOutOn.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountPlansCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('kind: $kind, ')
          ..write('interestMode: $interestMode, ')
          ..write('rates: $rates, ')
          ..write('everyMonths: $everyMonths, ')
          ..write('interestDay: $interestDay, ')
          ..write('nextInterestDate: $nextInterestDate, ')
          ..write('interestFrom: $interestFrom, ')
          ..write('startDate: $startDate, ')
          ..write('startBalanceMinor: $startBalanceMinor, ')
          ..write('periodsPosted: $periodsPosted, ')
          ..write('yearBaseMinor: $yearBaseMinor, ')
          ..write('paymentMinor: $paymentMinor, ')
          ..write('paymentDay: $paymentDay, ')
          ..write('nextPaymentDate: $nextPaymentDate, ')
          ..write('payFromAccountId: $payFromAccountId, ')
          ..write('autoPay: $autoPay, ')
          ..write('countAsSpending: $countAsSpending, ')
          ..write('spendingCategoryId: $spendingCategoryId, ')
          ..write('earnedBeforeMinor: $earnedBeforeMinor, ')
          ..write('remindToUpdate: $remindToUpdate, ')
          ..write('estimateBps: $estimateBps, ')
          ..write('paymentEveryMonths: $paymentEveryMonths, ')
          ..write('paymentUntil: $paymentUntil, ')
          ..write('maturesOn: $maturesOn, ')
          ..write('maturesMinor: $maturesMinor, ')
          ..write('paidOutOn: $paidOutOn, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }
}

class $LedgerEntriesTable extends LedgerEntries
    with TableInfo<$LedgerEntriesTable, LedgerEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LedgerEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<LedgerEntryKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('income'),
      ).withConverter<LedgerEntryKind>($LedgerEntriesTable.$converterkind);
  static const VerificationMeta _counterAccountIdMeta = const VerificationMeta(
    'counterAccountId',
  );
  @override
  late final GeneratedColumn<int> counterAccountId = GeneratedColumn<int>(
    'counter_account_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _sourceLabelMeta = const VerificationMeta(
    'sourceLabel',
  );
  @override
  late final GeneratedColumn<String> sourceLabel = GeneratedColumn<String>(
    'source_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _isRecurringMeta = const VerificationMeta(
    'isRecurring',
  );
  @override
  late final GeneratedColumn<bool> isRecurring = GeneratedColumn<bool>(
    'is_recurring',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_recurring" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Recurrence?, String> recurrence =
      GeneratedColumn<String>(
        'recurrence',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Recurrence?>($LedgerEntriesTable.$converterrecurrencen);
  static const VerificationMeta _nextDueDateMeta = const VerificationMeta(
    'nextDueDate',
  );
  @override
  late final GeneratedColumn<DateTime> nextDueDate = GeneratedColumn<DateTime>(
    'next_due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recurrenceEndDateMeta = const VerificationMeta(
    'recurrenceEndDate',
  );
  @override
  late final GeneratedColumn<DateTime> recurrenceEndDate =
      GeneratedColumn<DateTime>(
        'recurrence_end_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: generateExternalId,
  );
  static const VerificationMeta _templateOnlyMeta = const VerificationMeta(
    'templateOnly',
  );
  @override
  late final GeneratedColumn<bool> templateOnly = GeneratedColumn<bool>(
    'template_only',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("template_only" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<int> tagId = GeneratedColumn<int>(
    'tag_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tags (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    amountMinor,
    date,
    accountId,
    kind,
    counterAccountId,
    sourceLabel,
    note,
    createdAt,
    isRecurring,
    recurrence,
    nextDueDate,
    recurrenceEndDate,
    externalId,
    templateOnly,
    tagId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ledger_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<LedgerEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('counter_account_id')) {
      context.handle(
        _counterAccountIdMeta,
        counterAccountId.isAcceptableOrUnknown(
          data['counter_account_id']!,
          _counterAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('source_label')) {
      context.handle(
        _sourceLabelMeta,
        sourceLabel.isAcceptableOrUnknown(
          data['source_label']!,
          _sourceLabelMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('is_recurring')) {
      context.handle(
        _isRecurringMeta,
        isRecurring.isAcceptableOrUnknown(
          data['is_recurring']!,
          _isRecurringMeta,
        ),
      );
    }
    if (data.containsKey('next_due_date')) {
      context.handle(
        _nextDueDateMeta,
        nextDueDate.isAcceptableOrUnknown(
          data['next_due_date']!,
          _nextDueDateMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_end_date')) {
      context.handle(
        _recurrenceEndDateMeta,
        recurrenceEndDate.isAcceptableOrUnknown(
          data['recurrence_end_date']!,
          _recurrenceEndDateMeta,
        ),
      );
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    if (data.containsKey('template_only')) {
      context.handle(
        _templateOnlyMeta,
        templateOnly.isAcceptableOrUnknown(
          data['template_only']!,
          _templateOnlyMeta,
        ),
      );
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LedgerEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LedgerEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}account_id'],
      ),
      kind: $LedgerEntriesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      counterAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}counter_account_id'],
      ),
      sourceLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_label'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      isRecurring: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_recurring'],
      )!,
      recurrence: $LedgerEntriesTable.$converterrecurrencen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}recurrence'],
        ),
      ),
      nextDueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_due_date'],
      ),
      recurrenceEndDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recurrence_end_date'],
      ),
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
      templateOnly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}template_only'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tag_id'],
      ),
    );
  }

  @override
  $LedgerEntriesTable createAlias(String alias) {
    return $LedgerEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<LedgerEntryKind, String, String> $converterkind =
      const EnumNameConverter<LedgerEntryKind>(LedgerEntryKind.values);
  static JsonTypeConverter2<Recurrence, String, String> $converterrecurrence =
      const EnumNameConverter<Recurrence>(Recurrence.values);
  static JsonTypeConverter2<Recurrence?, String?, String?>
  $converterrecurrencen = JsonTypeConverter2.asNullable($converterrecurrence);
}

class LedgerEntryRow extends DataClass implements Insertable<LedgerEntryRow> {
  final int id;
  final int amountMinor;
  final DateTime date;

  /// Where the money landed (income) or left FROM (transfer). Nullable only
  /// for an unassigned income entry — always set for a transfer.
  final int? accountId;

  /// income or transfer (schema v16). Existing pre-v16 rows are all income
  /// (backfilled by the v16 migration) — this table held nothing else until
  /// transfers existed to put in it.
  final LedgerEntryKind kind;

  /// Destination account for a transfer — money leaves [accountId] and lands
  /// here. Null for an income entry; always set together with
  /// `kind == transfer`.
  final int? counterAccountId;

  /// Free text, e.g. "Salary", "Freelance" — purely descriptive, income only.
  final String? sourceLabel;
  final String? note;
  final DateTime createdAt;

  /// Recurring income (schema v21) — same four columns and pointer-based
  /// series tracking as [Expenses]' own (`recurring_schedule.dart`'s pure
  /// math is schema-agnostic, reused as-is). Only ever meaningful on a
  /// `kind == income` row; a transfer never recurs.
  final bool isRecurring;
  final Recurrence? recurrence;
  final DateTime? nextDueDate;
  final DateTime? recurrenceEndDate;

  /// Stable cross-device/cross-backup identity — see `docs/backup-schema.md`.
  final String? externalId;

  /// Income's twin of [Expenses.templateOnly] (schema v22) — see that
  /// column's doc comment. Never meaningful on a transfer row.
  final bool templateOnly;

  /// Money that came back for an event, e.g. an insurance claim (schema
  /// v24). Income only.
  final int? tagId;
  const LedgerEntryRow({
    required this.id,
    required this.amountMinor,
    required this.date,
    this.accountId,
    required this.kind,
    this.counterAccountId,
    this.sourceLabel,
    this.note,
    required this.createdAt,
    required this.isRecurring,
    this.recurrence,
    this.nextDueDate,
    this.recurrenceEndDate,
    this.externalId,
    required this.templateOnly,
    this.tagId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['amount_minor'] = Variable<int>(amountMinor);
    map['date'] = Variable<DateTime>(date);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<int>(accountId);
    }
    {
      map['kind'] = Variable<String>(
        $LedgerEntriesTable.$converterkind.toSql(kind),
      );
    }
    if (!nullToAbsent || counterAccountId != null) {
      map['counter_account_id'] = Variable<int>(counterAccountId);
    }
    if (!nullToAbsent || sourceLabel != null) {
      map['source_label'] = Variable<String>(sourceLabel);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['is_recurring'] = Variable<bool>(isRecurring);
    if (!nullToAbsent || recurrence != null) {
      map['recurrence'] = Variable<String>(
        $LedgerEntriesTable.$converterrecurrencen.toSql(recurrence),
      );
    }
    if (!nullToAbsent || nextDueDate != null) {
      map['next_due_date'] = Variable<DateTime>(nextDueDate);
    }
    if (!nullToAbsent || recurrenceEndDate != null) {
      map['recurrence_end_date'] = Variable<DateTime>(recurrenceEndDate);
    }
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    map['template_only'] = Variable<bool>(templateOnly);
    if (!nullToAbsent || tagId != null) {
      map['tag_id'] = Variable<int>(tagId);
    }
    return map;
  }

  LedgerEntriesCompanion toCompanion(bool nullToAbsent) {
    return LedgerEntriesCompanion(
      id: Value(id),
      amountMinor: Value(amountMinor),
      date: Value(date),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      kind: Value(kind),
      counterAccountId: counterAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(counterAccountId),
      sourceLabel: sourceLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceLabel),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      isRecurring: Value(isRecurring),
      recurrence: recurrence == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrence),
      nextDueDate: nextDueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(nextDueDate),
      recurrenceEndDate: recurrenceEndDate == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceEndDate),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
      templateOnly: Value(templateOnly),
      tagId: tagId == null && nullToAbsent
          ? const Value.absent()
          : Value(tagId),
    );
  }

  factory LedgerEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LedgerEntryRow(
      id: serializer.fromJson<int>(json['id']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      date: serializer.fromJson<DateTime>(json['date']),
      accountId: serializer.fromJson<int?>(json['accountId']),
      kind: $LedgerEntriesTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      counterAccountId: serializer.fromJson<int?>(json['counterAccountId']),
      sourceLabel: serializer.fromJson<String?>(json['sourceLabel']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      isRecurring: serializer.fromJson<bool>(json['isRecurring']),
      recurrence: $LedgerEntriesTable.$converterrecurrencen.fromJson(
        serializer.fromJson<String?>(json['recurrence']),
      ),
      nextDueDate: serializer.fromJson<DateTime?>(json['nextDueDate']),
      recurrenceEndDate: serializer.fromJson<DateTime?>(
        json['recurrenceEndDate'],
      ),
      externalId: serializer.fromJson<String?>(json['externalId']),
      templateOnly: serializer.fromJson<bool>(json['templateOnly']),
      tagId: serializer.fromJson<int?>(json['tagId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'date': serializer.toJson<DateTime>(date),
      'accountId': serializer.toJson<int?>(accountId),
      'kind': serializer.toJson<String>(
        $LedgerEntriesTable.$converterkind.toJson(kind),
      ),
      'counterAccountId': serializer.toJson<int?>(counterAccountId),
      'sourceLabel': serializer.toJson<String?>(sourceLabel),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'isRecurring': serializer.toJson<bool>(isRecurring),
      'recurrence': serializer.toJson<String?>(
        $LedgerEntriesTable.$converterrecurrencen.toJson(recurrence),
      ),
      'nextDueDate': serializer.toJson<DateTime?>(nextDueDate),
      'recurrenceEndDate': serializer.toJson<DateTime?>(recurrenceEndDate),
      'externalId': serializer.toJson<String?>(externalId),
      'templateOnly': serializer.toJson<bool>(templateOnly),
      'tagId': serializer.toJson<int?>(tagId),
    };
  }

  LedgerEntryRow copyWith({
    int? id,
    int? amountMinor,
    DateTime? date,
    Value<int?> accountId = const Value.absent(),
    LedgerEntryKind? kind,
    Value<int?> counterAccountId = const Value.absent(),
    Value<String?> sourceLabel = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
    bool? isRecurring,
    Value<Recurrence?> recurrence = const Value.absent(),
    Value<DateTime?> nextDueDate = const Value.absent(),
    Value<DateTime?> recurrenceEndDate = const Value.absent(),
    Value<String?> externalId = const Value.absent(),
    bool? templateOnly,
    Value<int?> tagId = const Value.absent(),
  }) => LedgerEntryRow(
    id: id ?? this.id,
    amountMinor: amountMinor ?? this.amountMinor,
    date: date ?? this.date,
    accountId: accountId.present ? accountId.value : this.accountId,
    kind: kind ?? this.kind,
    counterAccountId: counterAccountId.present
        ? counterAccountId.value
        : this.counterAccountId,
    sourceLabel: sourceLabel.present ? sourceLabel.value : this.sourceLabel,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    isRecurring: isRecurring ?? this.isRecurring,
    recurrence: recurrence.present ? recurrence.value : this.recurrence,
    nextDueDate: nextDueDate.present ? nextDueDate.value : this.nextDueDate,
    recurrenceEndDate: recurrenceEndDate.present
        ? recurrenceEndDate.value
        : this.recurrenceEndDate,
    externalId: externalId.present ? externalId.value : this.externalId,
    templateOnly: templateOnly ?? this.templateOnly,
    tagId: tagId.present ? tagId.value : this.tagId,
  );
  LedgerEntryRow copyWithCompanion(LedgerEntriesCompanion data) {
    return LedgerEntryRow(
      id: data.id.present ? data.id.value : this.id,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      date: data.date.present ? data.date.value : this.date,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      kind: data.kind.present ? data.kind.value : this.kind,
      counterAccountId: data.counterAccountId.present
          ? data.counterAccountId.value
          : this.counterAccountId,
      sourceLabel: data.sourceLabel.present
          ? data.sourceLabel.value
          : this.sourceLabel,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      isRecurring: data.isRecurring.present
          ? data.isRecurring.value
          : this.isRecurring,
      recurrence: data.recurrence.present
          ? data.recurrence.value
          : this.recurrence,
      nextDueDate: data.nextDueDate.present
          ? data.nextDueDate.value
          : this.nextDueDate,
      recurrenceEndDate: data.recurrenceEndDate.present
          ? data.recurrenceEndDate.value
          : this.recurrenceEndDate,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
      templateOnly: data.templateOnly.present
          ? data.templateOnly.value
          : this.templateOnly,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LedgerEntryRow(')
          ..write('id: $id, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('date: $date, ')
          ..write('accountId: $accountId, ')
          ..write('kind: $kind, ')
          ..write('counterAccountId: $counterAccountId, ')
          ..write('sourceLabel: $sourceLabel, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('isRecurring: $isRecurring, ')
          ..write('recurrence: $recurrence, ')
          ..write('nextDueDate: $nextDueDate, ')
          ..write('recurrenceEndDate: $recurrenceEndDate, ')
          ..write('externalId: $externalId, ')
          ..write('templateOnly: $templateOnly, ')
          ..write('tagId: $tagId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    amountMinor,
    date,
    accountId,
    kind,
    counterAccountId,
    sourceLabel,
    note,
    createdAt,
    isRecurring,
    recurrence,
    nextDueDate,
    recurrenceEndDate,
    externalId,
    templateOnly,
    tagId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LedgerEntryRow &&
          other.id == this.id &&
          other.amountMinor == this.amountMinor &&
          other.date == this.date &&
          other.accountId == this.accountId &&
          other.kind == this.kind &&
          other.counterAccountId == this.counterAccountId &&
          other.sourceLabel == this.sourceLabel &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.isRecurring == this.isRecurring &&
          other.recurrence == this.recurrence &&
          other.nextDueDate == this.nextDueDate &&
          other.recurrenceEndDate == this.recurrenceEndDate &&
          other.externalId == this.externalId &&
          other.templateOnly == this.templateOnly &&
          other.tagId == this.tagId);
}

class LedgerEntriesCompanion extends UpdateCompanion<LedgerEntryRow> {
  final Value<int> id;
  final Value<int> amountMinor;
  final Value<DateTime> date;
  final Value<int?> accountId;
  final Value<LedgerEntryKind> kind;
  final Value<int?> counterAccountId;
  final Value<String?> sourceLabel;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  final Value<bool> isRecurring;
  final Value<Recurrence?> recurrence;
  final Value<DateTime?> nextDueDate;
  final Value<DateTime?> recurrenceEndDate;
  final Value<String?> externalId;
  final Value<bool> templateOnly;
  final Value<int?> tagId;
  const LedgerEntriesCompanion({
    this.id = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.date = const Value.absent(),
    this.accountId = const Value.absent(),
    this.kind = const Value.absent(),
    this.counterAccountId = const Value.absent(),
    this.sourceLabel = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.isRecurring = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.nextDueDate = const Value.absent(),
    this.recurrenceEndDate = const Value.absent(),
    this.externalId = const Value.absent(),
    this.templateOnly = const Value.absent(),
    this.tagId = const Value.absent(),
  });
  LedgerEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int amountMinor,
    required DateTime date,
    this.accountId = const Value.absent(),
    this.kind = const Value.absent(),
    this.counterAccountId = const Value.absent(),
    this.sourceLabel = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.isRecurring = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.nextDueDate = const Value.absent(),
    this.recurrenceEndDate = const Value.absent(),
    this.externalId = const Value.absent(),
    this.templateOnly = const Value.absent(),
    this.tagId = const Value.absent(),
  }) : amountMinor = Value(amountMinor),
       date = Value(date);
  static Insertable<LedgerEntryRow> custom({
    Expression<int>? id,
    Expression<int>? amountMinor,
    Expression<DateTime>? date,
    Expression<int>? accountId,
    Expression<String>? kind,
    Expression<int>? counterAccountId,
    Expression<String>? sourceLabel,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<bool>? isRecurring,
    Expression<String>? recurrence,
    Expression<DateTime>? nextDueDate,
    Expression<DateTime>? recurrenceEndDate,
    Expression<String>? externalId,
    Expression<bool>? templateOnly,
    Expression<int>? tagId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (date != null) 'date': date,
      if (accountId != null) 'account_id': accountId,
      if (kind != null) 'kind': kind,
      if (counterAccountId != null) 'counter_account_id': counterAccountId,
      if (sourceLabel != null) 'source_label': sourceLabel,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (isRecurring != null) 'is_recurring': isRecurring,
      if (recurrence != null) 'recurrence': recurrence,
      if (nextDueDate != null) 'next_due_date': nextDueDate,
      if (recurrenceEndDate != null) 'recurrence_end_date': recurrenceEndDate,
      if (externalId != null) 'external_id': externalId,
      if (templateOnly != null) 'template_only': templateOnly,
      if (tagId != null) 'tag_id': tagId,
    });
  }

  LedgerEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? amountMinor,
    Value<DateTime>? date,
    Value<int?>? accountId,
    Value<LedgerEntryKind>? kind,
    Value<int?>? counterAccountId,
    Value<String?>? sourceLabel,
    Value<String?>? note,
    Value<DateTime>? createdAt,
    Value<bool>? isRecurring,
    Value<Recurrence?>? recurrence,
    Value<DateTime?>? nextDueDate,
    Value<DateTime?>? recurrenceEndDate,
    Value<String?>? externalId,
    Value<bool>? templateOnly,
    Value<int?>? tagId,
  }) {
    return LedgerEntriesCompanion(
      id: id ?? this.id,
      amountMinor: amountMinor ?? this.amountMinor,
      date: date ?? this.date,
      accountId: accountId ?? this.accountId,
      kind: kind ?? this.kind,
      counterAccountId: counterAccountId ?? this.counterAccountId,
      sourceLabel: sourceLabel ?? this.sourceLabel,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrence: recurrence ?? this.recurrence,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      recurrenceEndDate: recurrenceEndDate ?? this.recurrenceEndDate,
      externalId: externalId ?? this.externalId,
      templateOnly: templateOnly ?? this.templateOnly,
      tagId: tagId ?? this.tagId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $LedgerEntriesTable.$converterkind.toSql(kind.value),
      );
    }
    if (counterAccountId.present) {
      map['counter_account_id'] = Variable<int>(counterAccountId.value);
    }
    if (sourceLabel.present) {
      map['source_label'] = Variable<String>(sourceLabel.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (isRecurring.present) {
      map['is_recurring'] = Variable<bool>(isRecurring.value);
    }
    if (recurrence.present) {
      map['recurrence'] = Variable<String>(
        $LedgerEntriesTable.$converterrecurrencen.toSql(recurrence.value),
      );
    }
    if (nextDueDate.present) {
      map['next_due_date'] = Variable<DateTime>(nextDueDate.value);
    }
    if (recurrenceEndDate.present) {
      map['recurrence_end_date'] = Variable<DateTime>(recurrenceEndDate.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (templateOnly.present) {
      map['template_only'] = Variable<bool>(templateOnly.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<int>(tagId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LedgerEntriesCompanion(')
          ..write('id: $id, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('date: $date, ')
          ..write('accountId: $accountId, ')
          ..write('kind: $kind, ')
          ..write('counterAccountId: $counterAccountId, ')
          ..write('sourceLabel: $sourceLabel, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('isRecurring: $isRecurring, ')
          ..write('recurrence: $recurrence, ')
          ..write('nextDueDate: $nextDueDate, ')
          ..write('recurrenceEndDate: $recurrenceEndDate, ')
          ..write('externalId: $externalId, ')
          ..write('templateOnly: $templateOnly, ')
          ..write('tagId: $tagId')
          ..write(')'))
        .toString();
  }
}

class $SavingsGoalsTable extends SavingsGoals
    with TableInfo<$SavingsGoalsTable, SavingsGoalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavingsGoalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 60,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetMinorMeta = const VerificationMeta(
    'targetMinor',
  );
  @override
  late final GeneratedColumn<int> targetMinor = GeneratedColumn<int>(
    'target_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedMinorMeta = const VerificationMeta(
    'savedMinor',
  );
  @override
  late final GeneratedColumn<int> savedMinor = GeneratedColumn<int>(
    'saved_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
    'start_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  @override
  late final GeneratedColumn<DateTime> endDate = GeneratedColumn<DateTime>(
    'end_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _toAccountIdMeta = const VerificationMeta(
    'toAccountId',
  );
  @override
  late final GeneratedColumn<int> toAccountId = GeneratedColumn<int>(
    'to_account_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _repeatsMeta = const VerificationMeta(
    'repeats',
  );
  @override
  late final GeneratedColumn<bool> repeats = GeneratedColumn<bool>(
    'repeats',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("repeats" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _achievedAtMeta = const VerificationMeta(
    'achievedAt',
  );
  @override
  late final GeneratedColumn<DateTime> achievedAt = GeneratedColumn<DateTime>(
    'achieved_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GoalOutcome?, String> outcome =
      GeneratedColumn<String>(
        'outcome',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<GoalOutcome?>($SavingsGoalsTable.$converteroutcomen);
  static const VerificationMeta _carriedFromIdMeta = const VerificationMeta(
    'carriedFromId',
  );
  @override
  late final GeneratedColumn<int> carriedFromId = GeneratedColumn<int>(
    'carried_from_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: generateExternalId,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    targetMinor,
    savedMinor,
    isArchived,
    createdAt,
    startDate,
    endDate,
    toAccountId,
    repeats,
    achievedAt,
    outcome,
    carriedFromId,
    externalId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'savings_goals';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavingsGoalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('target_minor')) {
      context.handle(
        _targetMinorMeta,
        targetMinor.isAcceptableOrUnknown(
          data['target_minor']!,
          _targetMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetMinorMeta);
    }
    if (data.containsKey('saved_minor')) {
      context.handle(
        _savedMinorMeta,
        savedMinor.isAcceptableOrUnknown(data['saved_minor']!, _savedMinorMeta),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
        _toAccountIdMeta,
        toAccountId.isAcceptableOrUnknown(
          data['to_account_id']!,
          _toAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('repeats')) {
      context.handle(
        _repeatsMeta,
        repeats.isAcceptableOrUnknown(data['repeats']!, _repeatsMeta),
      );
    }
    if (data.containsKey('achieved_at')) {
      context.handle(
        _achievedAtMeta,
        achievedAt.isAcceptableOrUnknown(data['achieved_at']!, _achievedAtMeta),
      );
    }
    if (data.containsKey('carried_from_id')) {
      context.handle(
        _carriedFromIdMeta,
        carriedFromId.isAcceptableOrUnknown(
          data['carried_from_id']!,
          _carriedFromIdMeta,
        ),
      );
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavingsGoalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavingsGoalRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      targetMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_minor'],
      )!,
      savedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}saved_minor'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      ),
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_date'],
      ),
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}to_account_id'],
      ),
      repeats: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}repeats'],
      )!,
      achievedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}achieved_at'],
      ),
      outcome: $SavingsGoalsTable.$converteroutcomen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}outcome'],
        ),
      ),
      carriedFromId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}carried_from_id'],
      ),
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
    );
  }

  @override
  $SavingsGoalsTable createAlias(String alias) {
    return $SavingsGoalsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GoalOutcome, String, String> $converteroutcome =
      const EnumNameConverter<GoalOutcome>(GoalOutcome.values);
  static JsonTypeConverter2<GoalOutcome?, String?, String?> $converteroutcomen =
      JsonTypeConverter2.asNullable($converteroutcome);
}

class SavingsGoalRow extends DataClass implements Insertable<SavingsGoalRow> {
  final int id;
  final String name;
  final int targetMinor;
  final int savedMinor;
  final bool isArchived;
  final DateTime createdAt;

  /// The days the goal is for, both inclusive (schema v24). Null on goals
  /// made before time frames existed.
  final DateTime? startDate;
  final DateTime? endDate;

  /// Where the money goes once it is reached, and whether the same goal
  /// should start again for the next stretch of the same length.
  final int? toAccountId;
  final bool repeats;

  /// Set when the money was used, which is what makes a goal achieved — a
  /// goal that only has enough saved is still waiting to be used.
  final DateTime? achievedAt;
  final GoalOutcome? outcome;

  /// The achieved goal this one carries on from. Not a reference: that goal
  /// may be deleted later, which changes nothing here.
  final int? carriedFromId;

  /// Stable cross-device/cross-backup identity — see `docs/backup-schema.md`.
  final String? externalId;
  const SavingsGoalRow({
    required this.id,
    required this.name,
    required this.targetMinor,
    required this.savedMinor,
    required this.isArchived,
    required this.createdAt,
    this.startDate,
    this.endDate,
    this.toAccountId,
    required this.repeats,
    this.achievedAt,
    this.outcome,
    this.carriedFromId,
    this.externalId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['target_minor'] = Variable<int>(targetMinor);
    map['saved_minor'] = Variable<int>(savedMinor);
    map['is_archived'] = Variable<bool>(isArchived);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || startDate != null) {
      map['start_date'] = Variable<DateTime>(startDate);
    }
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<DateTime>(endDate);
    }
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<int>(toAccountId);
    }
    map['repeats'] = Variable<bool>(repeats);
    if (!nullToAbsent || achievedAt != null) {
      map['achieved_at'] = Variable<DateTime>(achievedAt);
    }
    if (!nullToAbsent || outcome != null) {
      map['outcome'] = Variable<String>(
        $SavingsGoalsTable.$converteroutcomen.toSql(outcome),
      );
    }
    if (!nullToAbsent || carriedFromId != null) {
      map['carried_from_id'] = Variable<int>(carriedFromId);
    }
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    return map;
  }

  SavingsGoalsCompanion toCompanion(bool nullToAbsent) {
    return SavingsGoalsCompanion(
      id: Value(id),
      name: Value(name),
      targetMinor: Value(targetMinor),
      savedMinor: Value(savedMinor),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
      startDate: startDate == null && nullToAbsent
          ? const Value.absent()
          : Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
      repeats: Value(repeats),
      achievedAt: achievedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(achievedAt),
      outcome: outcome == null && nullToAbsent
          ? const Value.absent()
          : Value(outcome),
      carriedFromId: carriedFromId == null && nullToAbsent
          ? const Value.absent()
          : Value(carriedFromId),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
    );
  }

  factory SavingsGoalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavingsGoalRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      targetMinor: serializer.fromJson<int>(json['targetMinor']),
      savedMinor: serializer.fromJson<int>(json['savedMinor']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      startDate: serializer.fromJson<DateTime?>(json['startDate']),
      endDate: serializer.fromJson<DateTime?>(json['endDate']),
      toAccountId: serializer.fromJson<int?>(json['toAccountId']),
      repeats: serializer.fromJson<bool>(json['repeats']),
      achievedAt: serializer.fromJson<DateTime?>(json['achievedAt']),
      outcome: $SavingsGoalsTable.$converteroutcomen.fromJson(
        serializer.fromJson<String?>(json['outcome']),
      ),
      carriedFromId: serializer.fromJson<int?>(json['carriedFromId']),
      externalId: serializer.fromJson<String?>(json['externalId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'targetMinor': serializer.toJson<int>(targetMinor),
      'savedMinor': serializer.toJson<int>(savedMinor),
      'isArchived': serializer.toJson<bool>(isArchived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'startDate': serializer.toJson<DateTime?>(startDate),
      'endDate': serializer.toJson<DateTime?>(endDate),
      'toAccountId': serializer.toJson<int?>(toAccountId),
      'repeats': serializer.toJson<bool>(repeats),
      'achievedAt': serializer.toJson<DateTime?>(achievedAt),
      'outcome': serializer.toJson<String?>(
        $SavingsGoalsTable.$converteroutcomen.toJson(outcome),
      ),
      'carriedFromId': serializer.toJson<int?>(carriedFromId),
      'externalId': serializer.toJson<String?>(externalId),
    };
  }

  SavingsGoalRow copyWith({
    int? id,
    String? name,
    int? targetMinor,
    int? savedMinor,
    bool? isArchived,
    DateTime? createdAt,
    Value<DateTime?> startDate = const Value.absent(),
    Value<DateTime?> endDate = const Value.absent(),
    Value<int?> toAccountId = const Value.absent(),
    bool? repeats,
    Value<DateTime?> achievedAt = const Value.absent(),
    Value<GoalOutcome?> outcome = const Value.absent(),
    Value<int?> carriedFromId = const Value.absent(),
    Value<String?> externalId = const Value.absent(),
  }) => SavingsGoalRow(
    id: id ?? this.id,
    name: name ?? this.name,
    targetMinor: targetMinor ?? this.targetMinor,
    savedMinor: savedMinor ?? this.savedMinor,
    isArchived: isArchived ?? this.isArchived,
    createdAt: createdAt ?? this.createdAt,
    startDate: startDate.present ? startDate.value : this.startDate,
    endDate: endDate.present ? endDate.value : this.endDate,
    toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
    repeats: repeats ?? this.repeats,
    achievedAt: achievedAt.present ? achievedAt.value : this.achievedAt,
    outcome: outcome.present ? outcome.value : this.outcome,
    carriedFromId: carriedFromId.present
        ? carriedFromId.value
        : this.carriedFromId,
    externalId: externalId.present ? externalId.value : this.externalId,
  );
  SavingsGoalRow copyWithCompanion(SavingsGoalsCompanion data) {
    return SavingsGoalRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      targetMinor: data.targetMinor.present
          ? data.targetMinor.value
          : this.targetMinor,
      savedMinor: data.savedMinor.present
          ? data.savedMinor.value
          : this.savedMinor,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
      repeats: data.repeats.present ? data.repeats.value : this.repeats,
      achievedAt: data.achievedAt.present
          ? data.achievedAt.value
          : this.achievedAt,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
      carriedFromId: data.carriedFromId.present
          ? data.carriedFromId.value
          : this.carriedFromId,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavingsGoalRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('targetMinor: $targetMinor, ')
          ..write('savedMinor: $savedMinor, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('repeats: $repeats, ')
          ..write('achievedAt: $achievedAt, ')
          ..write('outcome: $outcome, ')
          ..write('carriedFromId: $carriedFromId, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    targetMinor,
    savedMinor,
    isArchived,
    createdAt,
    startDate,
    endDate,
    toAccountId,
    repeats,
    achievedAt,
    outcome,
    carriedFromId,
    externalId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavingsGoalRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.targetMinor == this.targetMinor &&
          other.savedMinor == this.savedMinor &&
          other.isArchived == this.isArchived &&
          other.createdAt == this.createdAt &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.toAccountId == this.toAccountId &&
          other.repeats == this.repeats &&
          other.achievedAt == this.achievedAt &&
          other.outcome == this.outcome &&
          other.carriedFromId == this.carriedFromId &&
          other.externalId == this.externalId);
}

class SavingsGoalsCompanion extends UpdateCompanion<SavingsGoalRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> targetMinor;
  final Value<int> savedMinor;
  final Value<bool> isArchived;
  final Value<DateTime> createdAt;
  final Value<DateTime?> startDate;
  final Value<DateTime?> endDate;
  final Value<int?> toAccountId;
  final Value<bool> repeats;
  final Value<DateTime?> achievedAt;
  final Value<GoalOutcome?> outcome;
  final Value<int?> carriedFromId;
  final Value<String?> externalId;
  const SavingsGoalsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.targetMinor = const Value.absent(),
    this.savedMinor = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.repeats = const Value.absent(),
    this.achievedAt = const Value.absent(),
    this.outcome = const Value.absent(),
    this.carriedFromId = const Value.absent(),
    this.externalId = const Value.absent(),
  });
  SavingsGoalsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int targetMinor,
    this.savedMinor = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.repeats = const Value.absent(),
    this.achievedAt = const Value.absent(),
    this.outcome = const Value.absent(),
    this.carriedFromId = const Value.absent(),
    this.externalId = const Value.absent(),
  }) : name = Value(name),
       targetMinor = Value(targetMinor);
  static Insertable<SavingsGoalRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? targetMinor,
    Expression<int>? savedMinor,
    Expression<bool>? isArchived,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? startDate,
    Expression<DateTime>? endDate,
    Expression<int>? toAccountId,
    Expression<bool>? repeats,
    Expression<DateTime>? achievedAt,
    Expression<String>? outcome,
    Expression<int>? carriedFromId,
    Expression<String>? externalId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (targetMinor != null) 'target_minor': targetMinor,
      if (savedMinor != null) 'saved_minor': savedMinor,
      if (isArchived != null) 'is_archived': isArchived,
      if (createdAt != null) 'created_at': createdAt,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (repeats != null) 'repeats': repeats,
      if (achievedAt != null) 'achieved_at': achievedAt,
      if (outcome != null) 'outcome': outcome,
      if (carriedFromId != null) 'carried_from_id': carriedFromId,
      if (externalId != null) 'external_id': externalId,
    });
  }

  SavingsGoalsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? targetMinor,
    Value<int>? savedMinor,
    Value<bool>? isArchived,
    Value<DateTime>? createdAt,
    Value<DateTime?>? startDate,
    Value<DateTime?>? endDate,
    Value<int?>? toAccountId,
    Value<bool>? repeats,
    Value<DateTime?>? achievedAt,
    Value<GoalOutcome?>? outcome,
    Value<int?>? carriedFromId,
    Value<String?>? externalId,
  }) {
    return SavingsGoalsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      targetMinor: targetMinor ?? this.targetMinor,
      savedMinor: savedMinor ?? this.savedMinor,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      toAccountId: toAccountId ?? this.toAccountId,
      repeats: repeats ?? this.repeats,
      achievedAt: achievedAt ?? this.achievedAt,
      outcome: outcome ?? this.outcome,
      carriedFromId: carriedFromId ?? this.carriedFromId,
      externalId: externalId ?? this.externalId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (targetMinor.present) {
      map['target_minor'] = Variable<int>(targetMinor.value);
    }
    if (savedMinor.present) {
      map['saved_minor'] = Variable<int>(savedMinor.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<DateTime>(endDate.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<int>(toAccountId.value);
    }
    if (repeats.present) {
      map['repeats'] = Variable<bool>(repeats.value);
    }
    if (achievedAt.present) {
      map['achieved_at'] = Variable<DateTime>(achievedAt.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(
        $SavingsGoalsTable.$converteroutcomen.toSql(outcome.value),
      );
    }
    if (carriedFromId.present) {
      map['carried_from_id'] = Variable<int>(carriedFromId.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavingsGoalsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('targetMinor: $targetMinor, ')
          ..write('savedMinor: $savedMinor, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('repeats: $repeats, ')
          ..write('achievedAt: $achievedAt, ')
          ..write('outcome: $outcome, ')
          ..write('carriedFromId: $carriedFromId, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $TagsTable tags = $TagsTable(this);
  late final $ExpensesTable expenses = $ExpensesTable(this);
  late final $BudgetsTable budgets = $BudgetsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $ExpenseReceiptsTable expenseReceipts = $ExpenseReceiptsTable(
    this,
  );
  late final $AccountPlansTable accountPlans = $AccountPlansTable(this);
  late final $LedgerEntriesTable ledgerEntries = $LedgerEntriesTable(this);
  late final $SavingsGoalsTable savingsGoals = $SavingsGoalsTable(this);
  late final Index idxExpensesDate = Index(
    'idx_expenses_date',
    'CREATE INDEX idx_expenses_date ON expenses (date)',
  );
  late final Index idxExpensesCategory = Index(
    'idx_expenses_category',
    'CREATE INDEX idx_expenses_category ON expenses (category_id)',
  );
  late final Index idxExpensesTag = Index(
    'idx_expenses_tag',
    'CREATE INDEX idx_expenses_tag ON expenses (tag_id)',
  );
  late final Index idxExpenseReceiptsExpense = Index(
    'idx_expense_receipts_expense',
    'CREATE UNIQUE INDEX idx_expense_receipts_expense ON expense_receipts (expense_id)',
  );
  late final Index idxLedgerEntriesDate = Index(
    'idx_ledger_entries_date',
    'CREATE INDEX idx_ledger_entries_date ON ledger_entries (date)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    categories,
    accounts,
    tags,
    expenses,
    budgets,
    settings,
    expenseReceipts,
    accountPlans,
    ledgerEntries,
    savingsGoals,
    idxExpensesDate,
    idxExpensesCategory,
    idxExpensesTag,
    idxExpenseReceiptsExpense,
    idxLedgerEntriesDate,
  ];
}

typedef $$CategoriesTableCreateCompanionBuilder =
    CategoriesCompanion Function({
      Value<int> id,
      required String name,
      required String icon,
      required int colorValue,
      Value<int> sortOrder,
      Value<bool> isArchived,
      Value<bool> isDefault,
      Value<bool> isIgnoredForBudget,
      Value<String?> externalId,
    });
typedef $$CategoriesTableUpdateCompanionBuilder =
    CategoriesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> icon,
      Value<int> colorValue,
      Value<int> sortOrder,
      Value<bool> isArchived,
      Value<bool> isDefault,
      Value<bool> isIgnoredForBudget,
      Value<String?> externalId,
    });

final class $$CategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ExpensesTable, List<ExpenseRow>>
  _expensesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.expenses,
    aliasName: 'categories__id__expenses__category_id',
  );

  $$ExpensesTableProcessedTableManager get expensesRefs {
    final manager = $$ExpensesTableTableManager(
      $_db,
      $_db.expenses,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_expensesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$BudgetsTable, List<BudgetRow>> _budgetsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.budgets,
    aliasName: 'categories__id__budgets__category_id',
  );

  $$BudgetsTableProcessedTableManager get budgetsRefs {
    final manager = $$BudgetsTableTableManager(
      $_db,
      $_db.budgets,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_budgetsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AccountPlansTable, List<AccountPlanRow>>
  _accountPlansRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.accountPlans,
    aliasName: 'categories__id__account_plans__spending_category_id',
  );

  $$AccountPlansTableProcessedTableManager get accountPlansRefs {
    final manager = $$AccountPlansTableTableManager($_db, $_db.accountPlans)
        .filter(
          (f) => f.spendingCategoryId.id.sqlEquals($_itemColumn<int>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(_accountPlansRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isIgnoredForBudget => $composableBuilder(
    column: $table.isIgnoredForBudget,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> expensesRefs(
    Expression<bool> Function($$ExpensesTableFilterComposer f) f,
  ) {
    final $$ExpensesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableFilterComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> budgetsRefs(
    Expression<bool> Function($$BudgetsTableFilterComposer f) f,
  ) {
    final $$BudgetsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.budgets,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BudgetsTableFilterComposer(
            $db: $db,
            $table: $db.budgets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> accountPlansRefs(
    Expression<bool> Function($$AccountPlansTableFilterComposer f) f,
  ) {
    final $$AccountPlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accountPlans,
      getReferencedColumn: (t) => t.spendingCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountPlansTableFilterComposer(
            $db: $db,
            $table: $db.accountPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isIgnoredForBudget => $composableBuilder(
    column: $table.isIgnoredForBudget,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<bool> get isIgnoredForBudget => $composableBuilder(
    column: $table.isIgnoredForBudget,
    builder: (column) => column,
  );

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  Expression<T> expensesRefs<T extends Object>(
    Expression<T> Function($$ExpensesTableAnnotationComposer a) f,
  ) {
    final $$ExpensesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableAnnotationComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> budgetsRefs<T extends Object>(
    Expression<T> Function($$BudgetsTableAnnotationComposer a) f,
  ) {
    final $$BudgetsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.budgets,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BudgetsTableAnnotationComposer(
            $db: $db,
            $table: $db.budgets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> accountPlansRefs<T extends Object>(
    Expression<T> Function($$AccountPlansTableAnnotationComposer a) f,
  ) {
    final $$AccountPlansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accountPlans,
      getReferencedColumn: (t) => t.spendingCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountPlansTableAnnotationComposer(
            $db: $db,
            $table: $db.accountPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          CategoryRow,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (CategoryRow, $$CategoriesTableReferences),
          CategoryRow,
          PrefetchHooks Function({
            bool expensesRefs,
            bool budgetsRefs,
            bool accountPlansRefs,
          })
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<int> colorValue = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> isIgnoredForBudget = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                icon: icon,
                colorValue: colorValue,
                sortOrder: sortOrder,
                isArchived: isArchived,
                isDefault: isDefault,
                isIgnoredForBudget: isIgnoredForBudget,
                externalId: externalId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String icon,
                required int colorValue,
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> isIgnoredForBudget = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                colorValue: colorValue,
                sortOrder: sortOrder,
                isArchived: isArchived,
                isDefault: isDefault,
                isIgnoredForBudget: isIgnoredForBudget,
                externalId: externalId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                expensesRefs = false,
                budgetsRefs = false,
                accountPlansRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (expensesRefs) db.expenses,
                    if (budgetsRefs) db.budgets,
                    if (accountPlansRefs) db.accountPlans,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (expensesRefs)
                        await $_getPrefetchedData<
                          CategoryRow,
                          $CategoriesTable,
                          ExpenseRow
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._expensesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).expensesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.categoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (budgetsRefs)
                        await $_getPrefetchedData<
                          CategoryRow,
                          $CategoriesTable,
                          BudgetRow
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._budgetsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).budgetsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.categoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (accountPlansRefs)
                        await $_getPrefetchedData<
                          CategoryRow,
                          $CategoriesTable,
                          AccountPlanRow
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._accountPlansRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).accountPlansRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.spendingCategoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      CategoryRow,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (CategoryRow, $$CategoriesTableReferences),
      CategoryRow,
      PrefetchHooks Function({
        bool expensesRefs,
        bool budgetsRefs,
        bool accountPlansRefs,
      })
    >;
typedef $$AccountsTableCreateCompanionBuilder =
    AccountsCompanion Function({
      Value<int> id,
      required String name,
      required AccountType type,
      Value<int> openingBalanceMinor,
      Value<String?> openingBalanceMonth,
      Value<bool> isArchived,
      Value<bool> isDefault,
      Value<bool> includeInNetWorth,
      Value<bool> isLiability,
      Value<String?> customTypeName,
      Value<String?> customTypeIcon,
      Value<int?> customTypeColorValue,
      Value<int?> colorValue,
      Value<bool> isFrequent,
      Value<bool> isInvestment,
      Value<String?> externalId,
    });
typedef $$AccountsTableUpdateCompanionBuilder =
    AccountsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<AccountType> type,
      Value<int> openingBalanceMinor,
      Value<String?> openingBalanceMonth,
      Value<bool> isArchived,
      Value<bool> isDefault,
      Value<bool> includeInNetWorth,
      Value<bool> isLiability,
      Value<String?> customTypeName,
      Value<String?> customTypeIcon,
      Value<int?> customTypeColorValue,
      Value<int?> colorValue,
      Value<bool> isFrequent,
      Value<bool> isInvestment,
      Value<String?> externalId,
    });

final class $$AccountsTableReferences
    extends BaseReferences<_$AppDatabase, $AccountsTable, AccountRow> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ExpensesTable, List<ExpenseRow>>
  _expensesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.expenses,
    aliasName: 'accounts__id__expenses__account_id',
  );

  $$ExpensesTableProcessedTableManager get expensesRefs {
    final manager = $$ExpensesTableTableManager(
      $_db,
      $_db.expenses,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_expensesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ExpensesTable, List<ExpenseRow>>
  _expensesPaidInTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.expenses,
    aliasName: 'accounts__id__expenses__to_account_id',
  );

  $$ExpensesTableProcessedTableManager get expensesPaidIn {
    final manager = $$ExpensesTableTableManager(
      $_db,
      $_db.expenses,
    ).filter((f) => f.toAccountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_expensesPaidInTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AccountPlansTable, List<AccountPlanRow>>
  _accountPlansRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.accountPlans,
    aliasName: 'accounts__id__account_plans__account_id',
  );

  $$AccountPlansTableProcessedTableManager get accountPlansRefs {
    final manager = $$AccountPlansTableTableManager(
      $_db,
      $_db.accountPlans,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_accountPlansRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AccountPlansTable, List<AccountPlanRow>>
  _payingPlansTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.accountPlans,
    aliasName: 'accounts__id__account_plans__pay_from_account_id',
  );

  $$AccountPlansTableProcessedTableManager get payingPlans {
    final manager = $$AccountPlansTableTableManager(
      $_db,
      $_db.accountPlans,
    ).filter((f) => f.payFromAccountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_payingPlansTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SavingsGoalsTable, List<SavingsGoalRow>>
  _savingsGoalsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.savingsGoals,
    aliasName: 'accounts__id__savings_goals__to_account_id',
  );

  $$SavingsGoalsTableProcessedTableManager get savingsGoalsRefs {
    final manager = $$SavingsGoalsTableTableManager(
      $_db,
      $_db.savingsGoals,
    ).filter((f) => f.toAccountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_savingsGoalsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AccountType, AccountType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get openingBalanceMinor => $composableBuilder(
    column: $table.openingBalanceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get openingBalanceMonth => $composableBuilder(
    column: $table.openingBalanceMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get includeInNetWorth => $composableBuilder(
    column: $table.includeInNetWorth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isLiability => $composableBuilder(
    column: $table.isLiability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customTypeName => $composableBuilder(
    column: $table.customTypeName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customTypeIcon => $composableBuilder(
    column: $table.customTypeIcon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get customTypeColorValue => $composableBuilder(
    column: $table.customTypeColorValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFrequent => $composableBuilder(
    column: $table.isFrequent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInvestment => $composableBuilder(
    column: $table.isInvestment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> expensesRefs(
    Expression<bool> Function($$ExpensesTableFilterComposer f) f,
  ) {
    final $$ExpensesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableFilterComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> expensesPaidIn(
    Expression<bool> Function($$ExpensesTableFilterComposer f) f,
  ) {
    final $$ExpensesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.toAccountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableFilterComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> accountPlansRefs(
    Expression<bool> Function($$AccountPlansTableFilterComposer f) f,
  ) {
    final $$AccountPlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accountPlans,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountPlansTableFilterComposer(
            $db: $db,
            $table: $db.accountPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> payingPlans(
    Expression<bool> Function($$AccountPlansTableFilterComposer f) f,
  ) {
    final $$AccountPlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accountPlans,
      getReferencedColumn: (t) => t.payFromAccountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountPlansTableFilterComposer(
            $db: $db,
            $table: $db.accountPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> savingsGoalsRefs(
    Expression<bool> Function($$SavingsGoalsTableFilterComposer f) f,
  ) {
    final $$SavingsGoalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savingsGoals,
      getReferencedColumn: (t) => t.toAccountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavingsGoalsTableFilterComposer(
            $db: $db,
            $table: $db.savingsGoals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openingBalanceMinor => $composableBuilder(
    column: $table.openingBalanceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get openingBalanceMonth => $composableBuilder(
    column: $table.openingBalanceMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get includeInNetWorth => $composableBuilder(
    column: $table.includeInNetWorth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isLiability => $composableBuilder(
    column: $table.isLiability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customTypeName => $composableBuilder(
    column: $table.customTypeName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customTypeIcon => $composableBuilder(
    column: $table.customTypeIcon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get customTypeColorValue => $composableBuilder(
    column: $table.customTypeColorValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFrequent => $composableBuilder(
    column: $table.isFrequent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInvestment => $composableBuilder(
    column: $table.isInvestment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AccountType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get openingBalanceMinor => $composableBuilder(
    column: $table.openingBalanceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get openingBalanceMonth => $composableBuilder(
    column: $table.openingBalanceMonth,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<bool> get includeInNetWorth => $composableBuilder(
    column: $table.includeInNetWorth,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isLiability => $composableBuilder(
    column: $table.isLiability,
    builder: (column) => column,
  );

  GeneratedColumn<String> get customTypeName => $composableBuilder(
    column: $table.customTypeName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get customTypeIcon => $composableBuilder(
    column: $table.customTypeIcon,
    builder: (column) => column,
  );

  GeneratedColumn<int> get customTypeColorValue => $composableBuilder(
    column: $table.customTypeColorValue,
    builder: (column) => column,
  );

  GeneratedColumn<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFrequent => $composableBuilder(
    column: $table.isFrequent,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isInvestment => $composableBuilder(
    column: $table.isInvestment,
    builder: (column) => column,
  );

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  Expression<T> expensesRefs<T extends Object>(
    Expression<T> Function($$ExpensesTableAnnotationComposer a) f,
  ) {
    final $$ExpensesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableAnnotationComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> expensesPaidIn<T extends Object>(
    Expression<T> Function($$ExpensesTableAnnotationComposer a) f,
  ) {
    final $$ExpensesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.toAccountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableAnnotationComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> accountPlansRefs<T extends Object>(
    Expression<T> Function($$AccountPlansTableAnnotationComposer a) f,
  ) {
    final $$AccountPlansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accountPlans,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountPlansTableAnnotationComposer(
            $db: $db,
            $table: $db.accountPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> payingPlans<T extends Object>(
    Expression<T> Function($$AccountPlansTableAnnotationComposer a) f,
  ) {
    final $$AccountPlansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accountPlans,
      getReferencedColumn: (t) => t.payFromAccountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountPlansTableAnnotationComposer(
            $db: $db,
            $table: $db.accountPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> savingsGoalsRefs<T extends Object>(
    Expression<T> Function($$SavingsGoalsTableAnnotationComposer a) f,
  ) {
    final $$SavingsGoalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savingsGoals,
      getReferencedColumn: (t) => t.toAccountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavingsGoalsTableAnnotationComposer(
            $db: $db,
            $table: $db.savingsGoals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          AccountRow,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (AccountRow, $$AccountsTableReferences),
          AccountRow,
          PrefetchHooks Function({
            bool expensesRefs,
            bool expensesPaidIn,
            bool accountPlansRefs,
            bool payingPlans,
            bool savingsGoalsRefs,
          })
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<AccountType> type = const Value.absent(),
                Value<int> openingBalanceMinor = const Value.absent(),
                Value<String?> openingBalanceMonth = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> includeInNetWorth = const Value.absent(),
                Value<bool> isLiability = const Value.absent(),
                Value<String?> customTypeName = const Value.absent(),
                Value<String?> customTypeIcon = const Value.absent(),
                Value<int?> customTypeColorValue = const Value.absent(),
                Value<int?> colorValue = const Value.absent(),
                Value<bool> isFrequent = const Value.absent(),
                Value<bool> isInvestment = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                name: name,
                type: type,
                openingBalanceMinor: openingBalanceMinor,
                openingBalanceMonth: openingBalanceMonth,
                isArchived: isArchived,
                isDefault: isDefault,
                includeInNetWorth: includeInNetWorth,
                isLiability: isLiability,
                customTypeName: customTypeName,
                customTypeIcon: customTypeIcon,
                customTypeColorValue: customTypeColorValue,
                colorValue: colorValue,
                isFrequent: isFrequent,
                isInvestment: isInvestment,
                externalId: externalId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required AccountType type,
                Value<int> openingBalanceMinor = const Value.absent(),
                Value<String?> openingBalanceMonth = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> includeInNetWorth = const Value.absent(),
                Value<bool> isLiability = const Value.absent(),
                Value<String?> customTypeName = const Value.absent(),
                Value<String?> customTypeIcon = const Value.absent(),
                Value<int?> customTypeColorValue = const Value.absent(),
                Value<int?> colorValue = const Value.absent(),
                Value<bool> isFrequent = const Value.absent(),
                Value<bool> isInvestment = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                name: name,
                type: type,
                openingBalanceMinor: openingBalanceMinor,
                openingBalanceMonth: openingBalanceMonth,
                isArchived: isArchived,
                isDefault: isDefault,
                includeInNetWorth: includeInNetWorth,
                isLiability: isLiability,
                customTypeName: customTypeName,
                customTypeIcon: customTypeIcon,
                customTypeColorValue: customTypeColorValue,
                colorValue: colorValue,
                isFrequent: isFrequent,
                isInvestment: isInvestment,
                externalId: externalId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$AccountsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                expensesRefs = false,
                expensesPaidIn = false,
                accountPlansRefs = false,
                payingPlans = false,
                savingsGoalsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (expensesRefs) db.expenses,
                    if (expensesPaidIn) db.expenses,
                    if (accountPlansRefs) db.accountPlans,
                    if (payingPlans) db.accountPlans,
                    if (savingsGoalsRefs) db.savingsGoals,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (expensesRefs)
                        await $_getPrefetchedData<
                          AccountRow,
                          $AccountsTable,
                          ExpenseRow
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._expensesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).expensesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.accountId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (expensesPaidIn)
                        await $_getPrefetchedData<
                          AccountRow,
                          $AccountsTable,
                          ExpenseRow
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._expensesPaidInTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).expensesPaidIn,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.toAccountId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (accountPlansRefs)
                        await $_getPrefetchedData<
                          AccountRow,
                          $AccountsTable,
                          AccountPlanRow
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._accountPlansRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).accountPlansRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.accountId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (payingPlans)
                        await $_getPrefetchedData<
                          AccountRow,
                          $AccountsTable,
                          AccountPlanRow
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._payingPlansTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).payingPlans,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.payFromAccountId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (savingsGoalsRefs)
                        await $_getPrefetchedData<
                          AccountRow,
                          $AccountsTable,
                          SavingsGoalRow
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._savingsGoalsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).savingsGoalsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.toAccountId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      AccountRow,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (AccountRow, $$AccountsTableReferences),
      AccountRow,
      PrefetchHooks Function({
        bool expensesRefs,
        bool expensesPaidIn,
        bool accountPlansRefs,
        bool payingPlans,
        bool savingsGoalsRefs,
      })
    >;
typedef $$TagsTableCreateCompanionBuilder =
    TagsCompanion Function({
      Value<int> id,
      required String name,
      required int colorValue,
      Value<bool> isArchived,
      Value<DateTime> createdAt,
      Value<String?> fxCurrency,
      Value<int?> fxRateMicros,
      Value<DateTime?> tripStartDate,
      Value<DateTime?> tripEndDate,
      Value<String?> icon,
      Value<int?> limitMinor,
      Value<bool> autoTag,
      Value<String?> externalId,
    });
typedef $$TagsTableUpdateCompanionBuilder =
    TagsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int> colorValue,
      Value<bool> isArchived,
      Value<DateTime> createdAt,
      Value<String?> fxCurrency,
      Value<int?> fxRateMicros,
      Value<DateTime?> tripStartDate,
      Value<DateTime?> tripEndDate,
      Value<String?> icon,
      Value<int?> limitMinor,
      Value<bool> autoTag,
      Value<String?> externalId,
    });

final class $$TagsTableReferences
    extends BaseReferences<_$AppDatabase, $TagsTable, TagRow> {
  $$TagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ExpensesTable, List<ExpenseRow>>
  _expensesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.expenses,
    aliasName: 'tags__id__expenses__tag_id',
  );

  $$ExpensesTableProcessedTableManager get expensesRefs {
    final manager = $$ExpensesTableTableManager(
      $_db,
      $_db.expenses,
    ).filter((f) => f.tagId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_expensesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LedgerEntriesTable, List<LedgerEntryRow>>
  _ledgerEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.ledgerEntries,
    aliasName: 'tags__id__ledger_entries__tag_id',
  );

  $$LedgerEntriesTableProcessedTableManager get ledgerEntriesRefs {
    final manager = $$LedgerEntriesTableTableManager(
      $_db,
      $_db.ledgerEntries,
    ).filter((f) => f.tagId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_ledgerEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TagsTableFilterComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fxCurrency => $composableBuilder(
    column: $table.fxCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fxRateMicros => $composableBuilder(
    column: $table.fxRateMicros,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get tripStartDate => $composableBuilder(
    column: $table.tripStartDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get tripEndDate => $composableBuilder(
    column: $table.tripEndDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get limitMinor => $composableBuilder(
    column: $table.limitMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get autoTag => $composableBuilder(
    column: $table.autoTag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> expensesRefs(
    Expression<bool> Function($$ExpensesTableFilterComposer f) f,
  ) {
    final $$ExpensesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.tagId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableFilterComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> ledgerEntriesRefs(
    Expression<bool> Function($$LedgerEntriesTableFilterComposer f) f,
  ) {
    final $$LedgerEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ledgerEntries,
      getReferencedColumn: (t) => t.tagId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerEntriesTableFilterComposer(
            $db: $db,
            $table: $db.ledgerEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TagsTableOrderingComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fxCurrency => $composableBuilder(
    column: $table.fxCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fxRateMicros => $composableBuilder(
    column: $table.fxRateMicros,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get tripStartDate => $composableBuilder(
    column: $table.tripStartDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get tripEndDate => $composableBuilder(
    column: $table.tripEndDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get limitMinor => $composableBuilder(
    column: $table.limitMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoTag => $composableBuilder(
    column: $table.autoTag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get fxCurrency => $composableBuilder(
    column: $table.fxCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fxRateMicros => $composableBuilder(
    column: $table.fxRateMicros,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get tripStartDate => $composableBuilder(
    column: $table.tripStartDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get tripEndDate => $composableBuilder(
    column: $table.tripEndDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get limitMinor => $composableBuilder(
    column: $table.limitMinor,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get autoTag =>
      $composableBuilder(column: $table.autoTag, builder: (column) => column);

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  Expression<T> expensesRefs<T extends Object>(
    Expression<T> Function($$ExpensesTableAnnotationComposer a) f,
  ) {
    final $$ExpensesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.tagId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableAnnotationComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> ledgerEntriesRefs<T extends Object>(
    Expression<T> Function($$LedgerEntriesTableAnnotationComposer a) f,
  ) {
    final $$LedgerEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ledgerEntries,
      getReferencedColumn: (t) => t.tagId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TagsTable,
          TagRow,
          $$TagsTableFilterComposer,
          $$TagsTableOrderingComposer,
          $$TagsTableAnnotationComposer,
          $$TagsTableCreateCompanionBuilder,
          $$TagsTableUpdateCompanionBuilder,
          (TagRow, $$TagsTableReferences),
          TagRow,
          PrefetchHooks Function({bool expensesRefs, bool ledgerEntriesRefs})
        > {
  $$TagsTableTableManager(_$AppDatabase db, $TagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> colorValue = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> fxCurrency = const Value.absent(),
                Value<int?> fxRateMicros = const Value.absent(),
                Value<DateTime?> tripStartDate = const Value.absent(),
                Value<DateTime?> tripEndDate = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<int?> limitMinor = const Value.absent(),
                Value<bool> autoTag = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => TagsCompanion(
                id: id,
                name: name,
                colorValue: colorValue,
                isArchived: isArchived,
                createdAt: createdAt,
                fxCurrency: fxCurrency,
                fxRateMicros: fxRateMicros,
                tripStartDate: tripStartDate,
                tripEndDate: tripEndDate,
                icon: icon,
                limitMinor: limitMinor,
                autoTag: autoTag,
                externalId: externalId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int colorValue,
                Value<bool> isArchived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> fxCurrency = const Value.absent(),
                Value<int?> fxRateMicros = const Value.absent(),
                Value<DateTime?> tripStartDate = const Value.absent(),
                Value<DateTime?> tripEndDate = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<int?> limitMinor = const Value.absent(),
                Value<bool> autoTag = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => TagsCompanion.insert(
                id: id,
                name: name,
                colorValue: colorValue,
                isArchived: isArchived,
                createdAt: createdAt,
                fxCurrency: fxCurrency,
                fxRateMicros: fxRateMicros,
                tripStartDate: tripStartDate,
                tripEndDate: tripEndDate,
                icon: icon,
                limitMinor: limitMinor,
                autoTag: autoTag,
                externalId: externalId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$TagsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({expensesRefs = false, ledgerEntriesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (expensesRefs) db.expenses,
                    if (ledgerEntriesRefs) db.ledgerEntries,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (expensesRefs)
                        await $_getPrefetchedData<
                          TagRow,
                          $TagsTable,
                          ExpenseRow
                        >(
                          currentTable: table,
                          referencedTable: $$TagsTableReferences
                              ._expensesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TagsTableReferences(db, table, p0).expensesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.tagId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (ledgerEntriesRefs)
                        await $_getPrefetchedData<
                          TagRow,
                          $TagsTable,
                          LedgerEntryRow
                        >(
                          currentTable: table,
                          referencedTable: $$TagsTableReferences
                              ._ledgerEntriesRefsTable(db),
                          managerFromTypedResult: (p0) => $$TagsTableReferences(
                            db,
                            table,
                            p0,
                          ).ledgerEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.tagId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TagsTable,
      TagRow,
      $$TagsTableFilterComposer,
      $$TagsTableOrderingComposer,
      $$TagsTableAnnotationComposer,
      $$TagsTableCreateCompanionBuilder,
      $$TagsTableUpdateCompanionBuilder,
      (TagRow, $$TagsTableReferences),
      TagRow,
      PrefetchHooks Function({bool expensesRefs, bool ledgerEntriesRefs})
    >;
typedef $$ExpensesTableCreateCompanionBuilder =
    ExpensesCompanion Function({
      Value<int> id,
      required int amountMinor,
      required int categoryId,
      required DateTime date,
      Value<String?> note,
      Value<String?> paymentMethod,
      Value<int?> accountId,
      Value<bool> isRecurring,
      Value<Recurrence?> recurrence,
      Value<DateTime?> nextDueDate,
      Value<DateTime?> recurrenceEndDate,
      Value<int?> toAccountId,
      Value<int?> tagId,
      Value<String?> fxCurrency,
      Value<int?> fxAmountMinor,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> externalId,
      Value<bool> templateOnly,
    });
typedef $$ExpensesTableUpdateCompanionBuilder =
    ExpensesCompanion Function({
      Value<int> id,
      Value<int> amountMinor,
      Value<int> categoryId,
      Value<DateTime> date,
      Value<String?> note,
      Value<String?> paymentMethod,
      Value<int?> accountId,
      Value<bool> isRecurring,
      Value<Recurrence?> recurrence,
      Value<DateTime?> nextDueDate,
      Value<DateTime?> recurrenceEndDate,
      Value<int?> toAccountId,
      Value<int?> tagId,
      Value<String?> fxCurrency,
      Value<int?> fxAmountMinor,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> externalId,
      Value<bool> templateOnly,
    });

final class $$ExpensesTableReferences
    extends BaseReferences<_$AppDatabase, $ExpensesTable, ExpenseRow> {
  $$ExpensesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('expenses__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<int>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('expenses__account_id__accounts__id');

  $$AccountsTableProcessedTableManager? get accountId {
    final $_column = $_itemColumn<int>('account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AccountsTable _toAccountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('expenses__to_account_id__accounts__id');

  $$AccountsTableProcessedTableManager? get toAccountId {
    final $_column = $_itemColumn<int>('to_account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_toAccountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TagsTable _tagIdTable(_$AppDatabase db) =>
      db.tags.createAlias('expenses__tag_id__tags__id');

  $$TagsTableProcessedTableManager? get tagId {
    final $_column = $_itemColumn<int>('tag_id');
    if ($_column == null) return null;
    final manager = $$TagsTableTableManager(
      $_db,
      $_db.tags,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_tagIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ExpenseReceiptsTable, List<ExpenseReceiptRow>>
  _expenseReceiptsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.expenseReceipts,
    aliasName: 'expenses__id__expense_receipts__expense_id',
  );

  $$ExpenseReceiptsTableProcessedTableManager get expenseReceiptsRefs {
    final manager = $$ExpenseReceiptsTableTableManager(
      $_db,
      $_db.expenseReceipts,
    ).filter((f) => f.expenseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _expenseReceiptsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ExpensesTableFilterComposer
    extends Composer<_$AppDatabase, $ExpensesTable> {
  $$ExpensesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRecurring => $composableBuilder(
    column: $table.isRecurring,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Recurrence?, Recurrence, String>
  get recurrence => $composableBuilder(
    column: $table.recurrence,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recurrenceEndDate => $composableBuilder(
    column: $table.recurrenceEndDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fxCurrency => $composableBuilder(
    column: $table.fxCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fxAmountMinor => $composableBuilder(
    column: $table.fxAmountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get templateOnly => $composableBuilder(
    column: $table.templateOnly,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableFilterComposer get toAccountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.toAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableFilterComposer get tagId {
    final $$TagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableFilterComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> expenseReceiptsRefs(
    Expression<bool> Function($$ExpenseReceiptsTableFilterComposer f) f,
  ) {
    final $$ExpenseReceiptsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.expenseReceipts,
      getReferencedColumn: (t) => t.expenseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpenseReceiptsTableFilterComposer(
            $db: $db,
            $table: $db.expenseReceipts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ExpensesTableOrderingComposer
    extends Composer<_$AppDatabase, $ExpensesTable> {
  $$ExpensesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRecurring => $composableBuilder(
    column: $table.isRecurring,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrence => $composableBuilder(
    column: $table.recurrence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recurrenceEndDate => $composableBuilder(
    column: $table.recurrenceEndDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fxCurrency => $composableBuilder(
    column: $table.fxCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fxAmountMinor => $composableBuilder(
    column: $table.fxAmountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get templateOnly => $composableBuilder(
    column: $table.templateOnly,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableOrderingComposer get toAccountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.toAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableOrderingComposer get tagId {
    final $$TagsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableOrderingComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExpensesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExpensesTable> {
  $$ExpensesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isRecurring => $composableBuilder(
    column: $table.isRecurring,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<Recurrence?, String> get recurrence =>
      $composableBuilder(
        column: $table.recurrence,
        builder: (column) => column,
      );

  GeneratedColumn<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get recurrenceEndDate => $composableBuilder(
    column: $table.recurrenceEndDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fxCurrency => $composableBuilder(
    column: $table.fxCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fxAmountMinor => $composableBuilder(
    column: $table.fxAmountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get templateOnly => $composableBuilder(
    column: $table.templateOnly,
    builder: (column) => column,
  );

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableAnnotationComposer get toAccountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.toAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableAnnotationComposer get tagId {
    final $$TagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableAnnotationComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> expenseReceiptsRefs<T extends Object>(
    Expression<T> Function($$ExpenseReceiptsTableAnnotationComposer a) f,
  ) {
    final $$ExpenseReceiptsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.expenseReceipts,
      getReferencedColumn: (t) => t.expenseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpenseReceiptsTableAnnotationComposer(
            $db: $db,
            $table: $db.expenseReceipts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ExpensesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExpensesTable,
          ExpenseRow,
          $$ExpensesTableFilterComposer,
          $$ExpensesTableOrderingComposer,
          $$ExpensesTableAnnotationComposer,
          $$ExpensesTableCreateCompanionBuilder,
          $$ExpensesTableUpdateCompanionBuilder,
          (ExpenseRow, $$ExpensesTableReferences),
          ExpenseRow,
          PrefetchHooks Function({
            bool categoryId,
            bool accountId,
            bool toAccountId,
            bool tagId,
            bool expenseReceiptsRefs,
          })
        > {
  $$ExpensesTableTableManager(_$AppDatabase db, $ExpensesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExpensesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExpensesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExpensesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<int> categoryId = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> paymentMethod = const Value.absent(),
                Value<int?> accountId = const Value.absent(),
                Value<bool> isRecurring = const Value.absent(),
                Value<Recurrence?> recurrence = const Value.absent(),
                Value<DateTime?> nextDueDate = const Value.absent(),
                Value<DateTime?> recurrenceEndDate = const Value.absent(),
                Value<int?> toAccountId = const Value.absent(),
                Value<int?> tagId = const Value.absent(),
                Value<String?> fxCurrency = const Value.absent(),
                Value<int?> fxAmountMinor = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                Value<bool> templateOnly = const Value.absent(),
              }) => ExpensesCompanion(
                id: id,
                amountMinor: amountMinor,
                categoryId: categoryId,
                date: date,
                note: note,
                paymentMethod: paymentMethod,
                accountId: accountId,
                isRecurring: isRecurring,
                recurrence: recurrence,
                nextDueDate: nextDueDate,
                recurrenceEndDate: recurrenceEndDate,
                toAccountId: toAccountId,
                tagId: tagId,
                fxCurrency: fxCurrency,
                fxAmountMinor: fxAmountMinor,
                createdAt: createdAt,
                updatedAt: updatedAt,
                externalId: externalId,
                templateOnly: templateOnly,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int amountMinor,
                required int categoryId,
                required DateTime date,
                Value<String?> note = const Value.absent(),
                Value<String?> paymentMethod = const Value.absent(),
                Value<int?> accountId = const Value.absent(),
                Value<bool> isRecurring = const Value.absent(),
                Value<Recurrence?> recurrence = const Value.absent(),
                Value<DateTime?> nextDueDate = const Value.absent(),
                Value<DateTime?> recurrenceEndDate = const Value.absent(),
                Value<int?> toAccountId = const Value.absent(),
                Value<int?> tagId = const Value.absent(),
                Value<String?> fxCurrency = const Value.absent(),
                Value<int?> fxAmountMinor = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                Value<bool> templateOnly = const Value.absent(),
              }) => ExpensesCompanion.insert(
                id: id,
                amountMinor: amountMinor,
                categoryId: categoryId,
                date: date,
                note: note,
                paymentMethod: paymentMethod,
                accountId: accountId,
                isRecurring: isRecurring,
                recurrence: recurrence,
                nextDueDate: nextDueDate,
                recurrenceEndDate: recurrenceEndDate,
                toAccountId: toAccountId,
                tagId: tagId,
                fxCurrency: fxCurrency,
                fxAmountMinor: fxAmountMinor,
                createdAt: createdAt,
                updatedAt: updatedAt,
                externalId: externalId,
                templateOnly: templateOnly,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ExpensesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                categoryId = false,
                accountId = false,
                toAccountId = false,
                tagId = false,
                expenseReceiptsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (expenseReceiptsRefs) db.expenseReceipts,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (categoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.categoryId,
                                    referencedTable: $$ExpensesTableReferences
                                        ._categoryIdTable(db),
                                    referencedColumn: $$ExpensesTableReferences
                                        ._categoryIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (accountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.accountId,
                                    referencedTable: $$ExpensesTableReferences
                                        ._accountIdTable(db),
                                    referencedColumn: $$ExpensesTableReferences
                                        ._accountIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (toAccountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.toAccountId,
                                    referencedTable: $$ExpensesTableReferences
                                        ._toAccountIdTable(db),
                                    referencedColumn: $$ExpensesTableReferences
                                        ._toAccountIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (tagId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.tagId,
                                    referencedTable: $$ExpensesTableReferences
                                        ._tagIdTable(db),
                                    referencedColumn: $$ExpensesTableReferences
                                        ._tagIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (expenseReceiptsRefs)
                        await $_getPrefetchedData<
                          ExpenseRow,
                          $ExpensesTable,
                          ExpenseReceiptRow
                        >(
                          currentTable: table,
                          referencedTable: $$ExpensesTableReferences
                              ._expenseReceiptsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ExpensesTableReferences(
                                db,
                                table,
                                p0,
                              ).expenseReceiptsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.expenseId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ExpensesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExpensesTable,
      ExpenseRow,
      $$ExpensesTableFilterComposer,
      $$ExpensesTableOrderingComposer,
      $$ExpensesTableAnnotationComposer,
      $$ExpensesTableCreateCompanionBuilder,
      $$ExpensesTableUpdateCompanionBuilder,
      (ExpenseRow, $$ExpensesTableReferences),
      ExpenseRow,
      PrefetchHooks Function({
        bool categoryId,
        bool accountId,
        bool toAccountId,
        bool tagId,
        bool expenseReceiptsRefs,
      })
    >;
typedef $$BudgetsTableCreateCompanionBuilder =
    BudgetsCompanion Function({
      Value<int> id,
      Value<int?> categoryId,
      required int amountMinor,
      Value<BudgetPeriod> period,
      required String monthKey,
      Value<String?> externalId,
    });
typedef $$BudgetsTableUpdateCompanionBuilder =
    BudgetsCompanion Function({
      Value<int> id,
      Value<int?> categoryId,
      Value<int> amountMinor,
      Value<BudgetPeriod> period,
      Value<String> monthKey,
      Value<String?> externalId,
    });

final class $$BudgetsTableReferences
    extends BaseReferences<_$AppDatabase, $BudgetsTable, BudgetRow> {
  $$BudgetsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('budgets__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<int>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$BudgetsTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<BudgetPeriod, BudgetPeriod, String>
  get period => $composableBuilder(
    column: $table.period,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get monthKey => $composableBuilder(
    column: $table.monthKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get period => $composableBuilder(
    column: $table.period,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get monthKey => $composableBuilder(
    column: $table.monthKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<BudgetPeriod, String> get period =>
      $composableBuilder(column: $table.period, builder: (column) => column);

  GeneratedColumn<String> get monthKey =>
      $composableBuilder(column: $table.monthKey, builder: (column) => column);

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetsTable,
          BudgetRow,
          $$BudgetsTableFilterComposer,
          $$BudgetsTableOrderingComposer,
          $$BudgetsTableAnnotationComposer,
          $$BudgetsTableCreateCompanionBuilder,
          $$BudgetsTableUpdateCompanionBuilder,
          (BudgetRow, $$BudgetsTableReferences),
          BudgetRow,
          PrefetchHooks Function({bool categoryId})
        > {
  $$BudgetsTableTableManager(_$AppDatabase db, $BudgetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<BudgetPeriod> period = const Value.absent(),
                Value<String> monthKey = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => BudgetsCompanion(
                id: id,
                categoryId: categoryId,
                amountMinor: amountMinor,
                period: period,
                monthKey: monthKey,
                externalId: externalId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                required int amountMinor,
                Value<BudgetPeriod> period = const Value.absent(),
                required String monthKey,
                Value<String?> externalId = const Value.absent(),
              }) => BudgetsCompanion.insert(
                id: id,
                categoryId: categoryId,
                amountMinor: amountMinor,
                period: period,
                monthKey: monthKey,
                externalId: externalId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$BudgetsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.categoryId,
                                referencedTable: $$BudgetsTableReferences
                                    ._categoryIdTable(db),
                                referencedColumn: $$BudgetsTableReferences
                                    ._categoryIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BudgetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetsTable,
      BudgetRow,
      $$BudgetsTableFilterComposer,
      $$BudgetsTableOrderingComposer,
      $$BudgetsTableAnnotationComposer,
      $$BudgetsTableCreateCompanionBuilder,
      $$BudgetsTableUpdateCompanionBuilder,
      (BudgetRow, $$BudgetsTableReferences),
      BudgetRow,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$SettingsTableCreateCompanionBuilder =
    SettingsCompanion Function({
      required String key,
      Value<String?> value,
      Value<int> rowid,
    });
typedef $$SettingsTableUpdateCompanionBuilder =
    SettingsCompanion Function({
      Value<String> key,
      Value<String?> value,
      Value<int> rowid,
    });

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String?> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                Value<String?> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$ExpenseReceiptsTableCreateCompanionBuilder =
    ExpenseReceiptsCompanion Function({
      Value<int> id,
      required int expenseId,
      required Uint8List photoBytes,
      Value<DateTime> createdAt,
    });
typedef $$ExpenseReceiptsTableUpdateCompanionBuilder =
    ExpenseReceiptsCompanion Function({
      Value<int> id,
      Value<int> expenseId,
      Value<Uint8List> photoBytes,
      Value<DateTime> createdAt,
    });

final class $$ExpenseReceiptsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ExpenseReceiptsTable,
          ExpenseReceiptRow
        > {
  $$ExpenseReceiptsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ExpensesTable _expenseIdTable(_$AppDatabase db) =>
      db.expenses.createAlias('expense_receipts__expense_id__expenses__id');

  $$ExpensesTableProcessedTableManager get expenseId {
    final $_column = $_itemColumn<int>('expense_id')!;

    final manager = $$ExpensesTableTableManager(
      $_db,
      $_db.expenses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_expenseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ExpenseReceiptsTableFilterComposer
    extends Composer<_$AppDatabase, $ExpenseReceiptsTable> {
  $$ExpenseReceiptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get photoBytes => $composableBuilder(
    column: $table.photoBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ExpensesTableFilterComposer get expenseId {
    final $$ExpensesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.expenseId,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableFilterComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExpenseReceiptsTableOrderingComposer
    extends Composer<_$AppDatabase, $ExpenseReceiptsTable> {
  $$ExpenseReceiptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get photoBytes => $composableBuilder(
    column: $table.photoBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ExpensesTableOrderingComposer get expenseId {
    final $$ExpensesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.expenseId,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableOrderingComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExpenseReceiptsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExpenseReceiptsTable> {
  $$ExpenseReceiptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<Uint8List> get photoBytes => $composableBuilder(
    column: $table.photoBytes,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ExpensesTableAnnotationComposer get expenseId {
    final $$ExpensesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.expenseId,
      referencedTable: $db.expenses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExpensesTableAnnotationComposer(
            $db: $db,
            $table: $db.expenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExpenseReceiptsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExpenseReceiptsTable,
          ExpenseReceiptRow,
          $$ExpenseReceiptsTableFilterComposer,
          $$ExpenseReceiptsTableOrderingComposer,
          $$ExpenseReceiptsTableAnnotationComposer,
          $$ExpenseReceiptsTableCreateCompanionBuilder,
          $$ExpenseReceiptsTableUpdateCompanionBuilder,
          (ExpenseReceiptRow, $$ExpenseReceiptsTableReferences),
          ExpenseReceiptRow,
          PrefetchHooks Function({bool expenseId})
        > {
  $$ExpenseReceiptsTableTableManager(
    _$AppDatabase db,
    $ExpenseReceiptsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExpenseReceiptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExpenseReceiptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExpenseReceiptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> expenseId = const Value.absent(),
                Value<Uint8List> photoBytes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ExpenseReceiptsCompanion(
                id: id,
                expenseId: expenseId,
                photoBytes: photoBytes,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int expenseId,
                required Uint8List photoBytes,
                Value<DateTime> createdAt = const Value.absent(),
              }) => ExpenseReceiptsCompanion.insert(
                id: id,
                expenseId: expenseId,
                photoBytes: photoBytes,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ExpenseReceiptsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({expenseId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (expenseId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.expenseId,
                                referencedTable:
                                    $$ExpenseReceiptsTableReferences
                                        ._expenseIdTable(db),
                                referencedColumn:
                                    $$ExpenseReceiptsTableReferences
                                        ._expenseIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ExpenseReceiptsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExpenseReceiptsTable,
      ExpenseReceiptRow,
      $$ExpenseReceiptsTableFilterComposer,
      $$ExpenseReceiptsTableOrderingComposer,
      $$ExpenseReceiptsTableAnnotationComposer,
      $$ExpenseReceiptsTableCreateCompanionBuilder,
      $$ExpenseReceiptsTableUpdateCompanionBuilder,
      (ExpenseReceiptRow, $$ExpenseReceiptsTableReferences),
      ExpenseReceiptRow,
      PrefetchHooks Function({bool expenseId})
    >;
typedef $$AccountPlansTableCreateCompanionBuilder =
    AccountPlansCompanion Function({
      Value<int> id,
      required int accountId,
      required PlanKind kind,
      Value<InterestMode> interestMode,
      Value<String> rates,
      Value<int> everyMonths,
      Value<int> interestDay,
      Value<DateTime?> nextInterestDate,
      Value<DateTime?> interestFrom,
      required DateTime startDate,
      Value<int> startBalanceMinor,
      Value<int> periodsPosted,
      Value<int> yearBaseMinor,
      Value<int?> paymentMinor,
      Value<int> paymentDay,
      Value<DateTime?> nextPaymentDate,
      Value<int?> payFromAccountId,
      Value<bool> autoPay,
      Value<bool> countAsSpending,
      Value<int?> spendingCategoryId,
      Value<int> earnedBeforeMinor,
      Value<bool> remindToUpdate,
      Value<int?> estimateBps,
      Value<int> paymentEveryMonths,
      Value<DateTime?> paymentUntil,
      Value<DateTime?> maturesOn,
      Value<int?> maturesMinor,
      Value<DateTime?> paidOutOn,
      Value<String?> externalId,
    });
typedef $$AccountPlansTableUpdateCompanionBuilder =
    AccountPlansCompanion Function({
      Value<int> id,
      Value<int> accountId,
      Value<PlanKind> kind,
      Value<InterestMode> interestMode,
      Value<String> rates,
      Value<int> everyMonths,
      Value<int> interestDay,
      Value<DateTime?> nextInterestDate,
      Value<DateTime?> interestFrom,
      Value<DateTime> startDate,
      Value<int> startBalanceMinor,
      Value<int> periodsPosted,
      Value<int> yearBaseMinor,
      Value<int?> paymentMinor,
      Value<int> paymentDay,
      Value<DateTime?> nextPaymentDate,
      Value<int?> payFromAccountId,
      Value<bool> autoPay,
      Value<bool> countAsSpending,
      Value<int?> spendingCategoryId,
      Value<int> earnedBeforeMinor,
      Value<bool> remindToUpdate,
      Value<int?> estimateBps,
      Value<int> paymentEveryMonths,
      Value<DateTime?> paymentUntil,
      Value<DateTime?> maturesOn,
      Value<int?> maturesMinor,
      Value<DateTime?> paidOutOn,
      Value<String?> externalId,
    });

final class $$AccountPlansTableReferences
    extends BaseReferences<_$AppDatabase, $AccountPlansTable, AccountPlanRow> {
  $$AccountPlansTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('account_plans__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<int>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AccountsTable _payFromAccountIdTable(_$AppDatabase db) => db.accounts
      .createAlias('account_plans__pay_from_account_id__accounts__id');

  $$AccountsTableProcessedTableManager? get payFromAccountId {
    final $_column = $_itemColumn<int>('pay_from_account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_payFromAccountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CategoriesTable _spendingCategoryIdTable(_$AppDatabase db) => db
      .categories
      .createAlias('account_plans__spending_category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get spendingCategoryId {
    final $_column = $_itemColumn<int>('spending_category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_spendingCategoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AccountPlansTableFilterComposer
    extends Composer<_$AppDatabase, $AccountPlansTable> {
  $$AccountPlansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PlanKind, PlanKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<InterestMode, InterestMode, String>
  get interestMode => $composableBuilder(
    column: $table.interestMode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get rates => $composableBuilder(
    column: $table.rates,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get everyMonths => $composableBuilder(
    column: $table.everyMonths,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get interestDay => $composableBuilder(
    column: $table.interestDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextInterestDate => $composableBuilder(
    column: $table.nextInterestDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get interestFrom => $composableBuilder(
    column: $table.interestFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startBalanceMinor => $composableBuilder(
    column: $table.startBalanceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get periodsPosted => $composableBuilder(
    column: $table.periodsPosted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yearBaseMinor => $composableBuilder(
    column: $table.yearBaseMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paymentMinor => $composableBuilder(
    column: $table.paymentMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paymentDay => $composableBuilder(
    column: $table.paymentDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextPaymentDate => $composableBuilder(
    column: $table.nextPaymentDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get autoPay => $composableBuilder(
    column: $table.autoPay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get countAsSpending => $composableBuilder(
    column: $table.countAsSpending,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get earnedBeforeMinor => $composableBuilder(
    column: $table.earnedBeforeMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get remindToUpdate => $composableBuilder(
    column: $table.remindToUpdate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get estimateBps => $composableBuilder(
    column: $table.estimateBps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paymentEveryMonths => $composableBuilder(
    column: $table.paymentEveryMonths,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get paymentUntil => $composableBuilder(
    column: $table.paymentUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get maturesOn => $composableBuilder(
    column: $table.maturesOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maturesMinor => $composableBuilder(
    column: $table.maturesMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get paidOutOn => $composableBuilder(
    column: $table.paidOutOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableFilterComposer get payFromAccountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.payFromAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableFilterComposer get spendingCategoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spendingCategoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AccountPlansTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountPlansTable> {
  $$AccountPlansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get interestMode => $composableBuilder(
    column: $table.interestMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rates => $composableBuilder(
    column: $table.rates,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get everyMonths => $composableBuilder(
    column: $table.everyMonths,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get interestDay => $composableBuilder(
    column: $table.interestDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextInterestDate => $composableBuilder(
    column: $table.nextInterestDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get interestFrom => $composableBuilder(
    column: $table.interestFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startBalanceMinor => $composableBuilder(
    column: $table.startBalanceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get periodsPosted => $composableBuilder(
    column: $table.periodsPosted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yearBaseMinor => $composableBuilder(
    column: $table.yearBaseMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paymentMinor => $composableBuilder(
    column: $table.paymentMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paymentDay => $composableBuilder(
    column: $table.paymentDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextPaymentDate => $composableBuilder(
    column: $table.nextPaymentDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoPay => $composableBuilder(
    column: $table.autoPay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get countAsSpending => $composableBuilder(
    column: $table.countAsSpending,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get earnedBeforeMinor => $composableBuilder(
    column: $table.earnedBeforeMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get remindToUpdate => $composableBuilder(
    column: $table.remindToUpdate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimateBps => $composableBuilder(
    column: $table.estimateBps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paymentEveryMonths => $composableBuilder(
    column: $table.paymentEveryMonths,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get paymentUntil => $composableBuilder(
    column: $table.paymentUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get maturesOn => $composableBuilder(
    column: $table.maturesOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maturesMinor => $composableBuilder(
    column: $table.maturesMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get paidOutOn => $composableBuilder(
    column: $table.paidOutOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableOrderingComposer get payFromAccountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.payFromAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableOrderingComposer get spendingCategoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spendingCategoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AccountPlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountPlansTable> {
  $$AccountPlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PlanKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<InterestMode, String> get interestMode =>
      $composableBuilder(
        column: $table.interestMode,
        builder: (column) => column,
      );

  GeneratedColumn<String> get rates =>
      $composableBuilder(column: $table.rates, builder: (column) => column);

  GeneratedColumn<int> get everyMonths => $composableBuilder(
    column: $table.everyMonths,
    builder: (column) => column,
  );

  GeneratedColumn<int> get interestDay => $composableBuilder(
    column: $table.interestDay,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextInterestDate => $composableBuilder(
    column: $table.nextInterestDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get interestFrom => $composableBuilder(
    column: $table.interestFrom,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<int> get startBalanceMinor => $composableBuilder(
    column: $table.startBalanceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get periodsPosted => $composableBuilder(
    column: $table.periodsPosted,
    builder: (column) => column,
  );

  GeneratedColumn<int> get yearBaseMinor => $composableBuilder(
    column: $table.yearBaseMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get paymentMinor => $composableBuilder(
    column: $table.paymentMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get paymentDay => $composableBuilder(
    column: $table.paymentDay,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextPaymentDate => $composableBuilder(
    column: $table.nextPaymentDate,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get autoPay =>
      $composableBuilder(column: $table.autoPay, builder: (column) => column);

  GeneratedColumn<bool> get countAsSpending => $composableBuilder(
    column: $table.countAsSpending,
    builder: (column) => column,
  );

  GeneratedColumn<int> get earnedBeforeMinor => $composableBuilder(
    column: $table.earnedBeforeMinor,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get remindToUpdate => $composableBuilder(
    column: $table.remindToUpdate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get estimateBps => $composableBuilder(
    column: $table.estimateBps,
    builder: (column) => column,
  );

  GeneratedColumn<int> get paymentEveryMonths => $composableBuilder(
    column: $table.paymentEveryMonths,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get paymentUntil => $composableBuilder(
    column: $table.paymentUntil,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get maturesOn =>
      $composableBuilder(column: $table.maturesOn, builder: (column) => column);

  GeneratedColumn<int> get maturesMinor => $composableBuilder(
    column: $table.maturesMinor,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get paidOutOn =>
      $composableBuilder(column: $table.paidOutOn, builder: (column) => column);

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableAnnotationComposer get payFromAccountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.payFromAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableAnnotationComposer get spendingCategoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spendingCategoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AccountPlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountPlansTable,
          AccountPlanRow,
          $$AccountPlansTableFilterComposer,
          $$AccountPlansTableOrderingComposer,
          $$AccountPlansTableAnnotationComposer,
          $$AccountPlansTableCreateCompanionBuilder,
          $$AccountPlansTableUpdateCompanionBuilder,
          (AccountPlanRow, $$AccountPlansTableReferences),
          AccountPlanRow,
          PrefetchHooks Function({
            bool accountId,
            bool payFromAccountId,
            bool spendingCategoryId,
          })
        > {
  $$AccountPlansTableTableManager(_$AppDatabase db, $AccountPlansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountPlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountPlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountPlansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> accountId = const Value.absent(),
                Value<PlanKind> kind = const Value.absent(),
                Value<InterestMode> interestMode = const Value.absent(),
                Value<String> rates = const Value.absent(),
                Value<int> everyMonths = const Value.absent(),
                Value<int> interestDay = const Value.absent(),
                Value<DateTime?> nextInterestDate = const Value.absent(),
                Value<DateTime?> interestFrom = const Value.absent(),
                Value<DateTime> startDate = const Value.absent(),
                Value<int> startBalanceMinor = const Value.absent(),
                Value<int> periodsPosted = const Value.absent(),
                Value<int> yearBaseMinor = const Value.absent(),
                Value<int?> paymentMinor = const Value.absent(),
                Value<int> paymentDay = const Value.absent(),
                Value<DateTime?> nextPaymentDate = const Value.absent(),
                Value<int?> payFromAccountId = const Value.absent(),
                Value<bool> autoPay = const Value.absent(),
                Value<bool> countAsSpending = const Value.absent(),
                Value<int?> spendingCategoryId = const Value.absent(),
                Value<int> earnedBeforeMinor = const Value.absent(),
                Value<bool> remindToUpdate = const Value.absent(),
                Value<int?> estimateBps = const Value.absent(),
                Value<int> paymentEveryMonths = const Value.absent(),
                Value<DateTime?> paymentUntil = const Value.absent(),
                Value<DateTime?> maturesOn = const Value.absent(),
                Value<int?> maturesMinor = const Value.absent(),
                Value<DateTime?> paidOutOn = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => AccountPlansCompanion(
                id: id,
                accountId: accountId,
                kind: kind,
                interestMode: interestMode,
                rates: rates,
                everyMonths: everyMonths,
                interestDay: interestDay,
                nextInterestDate: nextInterestDate,
                interestFrom: interestFrom,
                startDate: startDate,
                startBalanceMinor: startBalanceMinor,
                periodsPosted: periodsPosted,
                yearBaseMinor: yearBaseMinor,
                paymentMinor: paymentMinor,
                paymentDay: paymentDay,
                nextPaymentDate: nextPaymentDate,
                payFromAccountId: payFromAccountId,
                autoPay: autoPay,
                countAsSpending: countAsSpending,
                spendingCategoryId: spendingCategoryId,
                earnedBeforeMinor: earnedBeforeMinor,
                remindToUpdate: remindToUpdate,
                estimateBps: estimateBps,
                paymentEveryMonths: paymentEveryMonths,
                paymentUntil: paymentUntil,
                maturesOn: maturesOn,
                maturesMinor: maturesMinor,
                paidOutOn: paidOutOn,
                externalId: externalId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int accountId,
                required PlanKind kind,
                Value<InterestMode> interestMode = const Value.absent(),
                Value<String> rates = const Value.absent(),
                Value<int> everyMonths = const Value.absent(),
                Value<int> interestDay = const Value.absent(),
                Value<DateTime?> nextInterestDate = const Value.absent(),
                Value<DateTime?> interestFrom = const Value.absent(),
                required DateTime startDate,
                Value<int> startBalanceMinor = const Value.absent(),
                Value<int> periodsPosted = const Value.absent(),
                Value<int> yearBaseMinor = const Value.absent(),
                Value<int?> paymentMinor = const Value.absent(),
                Value<int> paymentDay = const Value.absent(),
                Value<DateTime?> nextPaymentDate = const Value.absent(),
                Value<int?> payFromAccountId = const Value.absent(),
                Value<bool> autoPay = const Value.absent(),
                Value<bool> countAsSpending = const Value.absent(),
                Value<int?> spendingCategoryId = const Value.absent(),
                Value<int> earnedBeforeMinor = const Value.absent(),
                Value<bool> remindToUpdate = const Value.absent(),
                Value<int?> estimateBps = const Value.absent(),
                Value<int> paymentEveryMonths = const Value.absent(),
                Value<DateTime?> paymentUntil = const Value.absent(),
                Value<DateTime?> maturesOn = const Value.absent(),
                Value<int?> maturesMinor = const Value.absent(),
                Value<DateTime?> paidOutOn = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => AccountPlansCompanion.insert(
                id: id,
                accountId: accountId,
                kind: kind,
                interestMode: interestMode,
                rates: rates,
                everyMonths: everyMonths,
                interestDay: interestDay,
                nextInterestDate: nextInterestDate,
                interestFrom: interestFrom,
                startDate: startDate,
                startBalanceMinor: startBalanceMinor,
                periodsPosted: periodsPosted,
                yearBaseMinor: yearBaseMinor,
                paymentMinor: paymentMinor,
                paymentDay: paymentDay,
                nextPaymentDate: nextPaymentDate,
                payFromAccountId: payFromAccountId,
                autoPay: autoPay,
                countAsSpending: countAsSpending,
                spendingCategoryId: spendingCategoryId,
                earnedBeforeMinor: earnedBeforeMinor,
                remindToUpdate: remindToUpdate,
                estimateBps: estimateBps,
                paymentEveryMonths: paymentEveryMonths,
                paymentUntil: paymentUntil,
                maturesOn: maturesOn,
                maturesMinor: maturesMinor,
                paidOutOn: paidOutOn,
                externalId: externalId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$AccountPlansTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                accountId = false,
                payFromAccountId = false,
                spendingCategoryId = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.accountId,
                                    referencedTable:
                                        $$AccountPlansTableReferences
                                            ._accountIdTable(db),
                                    referencedColumn:
                                        $$AccountPlansTableReferences
                                            ._accountIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (payFromAccountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.payFromAccountId,
                                    referencedTable:
                                        $$AccountPlansTableReferences
                                            ._payFromAccountIdTable(db),
                                    referencedColumn:
                                        $$AccountPlansTableReferences
                                            ._payFromAccountIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (spendingCategoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.spendingCategoryId,
                                    referencedTable:
                                        $$AccountPlansTableReferences
                                            ._spendingCategoryIdTable(db),
                                    referencedColumn:
                                        $$AccountPlansTableReferences
                                            ._spendingCategoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$AccountPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountPlansTable,
      AccountPlanRow,
      $$AccountPlansTableFilterComposer,
      $$AccountPlansTableOrderingComposer,
      $$AccountPlansTableAnnotationComposer,
      $$AccountPlansTableCreateCompanionBuilder,
      $$AccountPlansTableUpdateCompanionBuilder,
      (AccountPlanRow, $$AccountPlansTableReferences),
      AccountPlanRow,
      PrefetchHooks Function({
        bool accountId,
        bool payFromAccountId,
        bool spendingCategoryId,
      })
    >;
typedef $$LedgerEntriesTableCreateCompanionBuilder =
    LedgerEntriesCompanion Function({
      Value<int> id,
      required int amountMinor,
      required DateTime date,
      Value<int?> accountId,
      Value<LedgerEntryKind> kind,
      Value<int?> counterAccountId,
      Value<String?> sourceLabel,
      Value<String?> note,
      Value<DateTime> createdAt,
      Value<bool> isRecurring,
      Value<Recurrence?> recurrence,
      Value<DateTime?> nextDueDate,
      Value<DateTime?> recurrenceEndDate,
      Value<String?> externalId,
      Value<bool> templateOnly,
      Value<int?> tagId,
    });
typedef $$LedgerEntriesTableUpdateCompanionBuilder =
    LedgerEntriesCompanion Function({
      Value<int> id,
      Value<int> amountMinor,
      Value<DateTime> date,
      Value<int?> accountId,
      Value<LedgerEntryKind> kind,
      Value<int?> counterAccountId,
      Value<String?> sourceLabel,
      Value<String?> note,
      Value<DateTime> createdAt,
      Value<bool> isRecurring,
      Value<Recurrence?> recurrence,
      Value<DateTime?> nextDueDate,
      Value<DateTime?> recurrenceEndDate,
      Value<String?> externalId,
      Value<bool> templateOnly,
      Value<int?> tagId,
    });

final class $$LedgerEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $LedgerEntriesTable, LedgerEntryRow> {
  $$LedgerEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('ledger_entries__account_id__accounts__id');

  $$AccountsTableProcessedTableManager? get accountId {
    final $_column = $_itemColumn<int>('account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AccountsTable _counterAccountIdTable(_$AppDatabase db) => db.accounts
      .createAlias('ledger_entries__counter_account_id__accounts__id');

  $$AccountsTableProcessedTableManager? get counterAccountId {
    final $_column = $_itemColumn<int>('counter_account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_counterAccountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TagsTable _tagIdTable(_$AppDatabase db) =>
      db.tags.createAlias('ledger_entries__tag_id__tags__id');

  $$TagsTableProcessedTableManager? get tagId {
    final $_column = $_itemColumn<int>('tag_id');
    if ($_column == null) return null;
    final manager = $$TagsTableTableManager(
      $_db,
      $_db.tags,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_tagIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LedgerEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $LedgerEntriesTable> {
  $$LedgerEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LedgerEntryKind, LedgerEntryKind, String>
  get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get sourceLabel => $composableBuilder(
    column: $table.sourceLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRecurring => $composableBuilder(
    column: $table.isRecurring,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Recurrence?, Recurrence, String>
  get recurrence => $composableBuilder(
    column: $table.recurrence,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recurrenceEndDate => $composableBuilder(
    column: $table.recurrenceEndDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get templateOnly => $composableBuilder(
    column: $table.templateOnly,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableFilterComposer get counterAccountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableFilterComposer get tagId {
    final $$TagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableFilterComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LedgerEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $LedgerEntriesTable> {
  $$LedgerEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceLabel => $composableBuilder(
    column: $table.sourceLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRecurring => $composableBuilder(
    column: $table.isRecurring,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrence => $composableBuilder(
    column: $table.recurrence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recurrenceEndDate => $composableBuilder(
    column: $table.recurrenceEndDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get templateOnly => $composableBuilder(
    column: $table.templateOnly,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableOrderingComposer get counterAccountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableOrderingComposer get tagId {
    final $$TagsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableOrderingComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LedgerEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LedgerEntriesTable> {
  $$LedgerEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LedgerEntryKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get sourceLabel => $composableBuilder(
    column: $table.sourceLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get isRecurring => $composableBuilder(
    column: $table.isRecurring,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<Recurrence?, String> get recurrence =>
      $composableBuilder(
        column: $table.recurrence,
        builder: (column) => column,
      );

  GeneratedColumn<DateTime> get nextDueDate => $composableBuilder(
    column: $table.nextDueDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get recurrenceEndDate => $composableBuilder(
    column: $table.recurrenceEndDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get templateOnly => $composableBuilder(
    column: $table.templateOnly,
    builder: (column) => column,
  );

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableAnnotationComposer get counterAccountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableAnnotationComposer get tagId {
    final $$TagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableAnnotationComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LedgerEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LedgerEntriesTable,
          LedgerEntryRow,
          $$LedgerEntriesTableFilterComposer,
          $$LedgerEntriesTableOrderingComposer,
          $$LedgerEntriesTableAnnotationComposer,
          $$LedgerEntriesTableCreateCompanionBuilder,
          $$LedgerEntriesTableUpdateCompanionBuilder,
          (LedgerEntryRow, $$LedgerEntriesTableReferences),
          LedgerEntryRow,
          PrefetchHooks Function({
            bool accountId,
            bool counterAccountId,
            bool tagId,
          })
        > {
  $$LedgerEntriesTableTableManager(_$AppDatabase db, $LedgerEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LedgerEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LedgerEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LedgerEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int?> accountId = const Value.absent(),
                Value<LedgerEntryKind> kind = const Value.absent(),
                Value<int?> counterAccountId = const Value.absent(),
                Value<String?> sourceLabel = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<bool> isRecurring = const Value.absent(),
                Value<Recurrence?> recurrence = const Value.absent(),
                Value<DateTime?> nextDueDate = const Value.absent(),
                Value<DateTime?> recurrenceEndDate = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                Value<bool> templateOnly = const Value.absent(),
                Value<int?> tagId = const Value.absent(),
              }) => LedgerEntriesCompanion(
                id: id,
                amountMinor: amountMinor,
                date: date,
                accountId: accountId,
                kind: kind,
                counterAccountId: counterAccountId,
                sourceLabel: sourceLabel,
                note: note,
                createdAt: createdAt,
                isRecurring: isRecurring,
                recurrence: recurrence,
                nextDueDate: nextDueDate,
                recurrenceEndDate: recurrenceEndDate,
                externalId: externalId,
                templateOnly: templateOnly,
                tagId: tagId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int amountMinor,
                required DateTime date,
                Value<int?> accountId = const Value.absent(),
                Value<LedgerEntryKind> kind = const Value.absent(),
                Value<int?> counterAccountId = const Value.absent(),
                Value<String?> sourceLabel = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<bool> isRecurring = const Value.absent(),
                Value<Recurrence?> recurrence = const Value.absent(),
                Value<DateTime?> nextDueDate = const Value.absent(),
                Value<DateTime?> recurrenceEndDate = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                Value<bool> templateOnly = const Value.absent(),
                Value<int?> tagId = const Value.absent(),
              }) => LedgerEntriesCompanion.insert(
                id: id,
                amountMinor: amountMinor,
                date: date,
                accountId: accountId,
                kind: kind,
                counterAccountId: counterAccountId,
                sourceLabel: sourceLabel,
                note: note,
                createdAt: createdAt,
                isRecurring: isRecurring,
                recurrence: recurrence,
                nextDueDate: nextDueDate,
                recurrenceEndDate: recurrenceEndDate,
                externalId: externalId,
                templateOnly: templateOnly,
                tagId: tagId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$LedgerEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({accountId = false, counterAccountId = false, tagId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.accountId,
                                    referencedTable:
                                        $$LedgerEntriesTableReferences
                                            ._accountIdTable(db),
                                    referencedColumn:
                                        $$LedgerEntriesTableReferences
                                            ._accountIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (counterAccountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.counterAccountId,
                                    referencedTable:
                                        $$LedgerEntriesTableReferences
                                            ._counterAccountIdTable(db),
                                    referencedColumn:
                                        $$LedgerEntriesTableReferences
                                            ._counterAccountIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (tagId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.tagId,
                                    referencedTable:
                                        $$LedgerEntriesTableReferences
                                            ._tagIdTable(db),
                                    referencedColumn:
                                        $$LedgerEntriesTableReferences
                                            ._tagIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$LedgerEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LedgerEntriesTable,
      LedgerEntryRow,
      $$LedgerEntriesTableFilterComposer,
      $$LedgerEntriesTableOrderingComposer,
      $$LedgerEntriesTableAnnotationComposer,
      $$LedgerEntriesTableCreateCompanionBuilder,
      $$LedgerEntriesTableUpdateCompanionBuilder,
      (LedgerEntryRow, $$LedgerEntriesTableReferences),
      LedgerEntryRow,
      PrefetchHooks Function({
        bool accountId,
        bool counterAccountId,
        bool tagId,
      })
    >;
typedef $$SavingsGoalsTableCreateCompanionBuilder =
    SavingsGoalsCompanion Function({
      Value<int> id,
      required String name,
      required int targetMinor,
      Value<int> savedMinor,
      Value<bool> isArchived,
      Value<DateTime> createdAt,
      Value<DateTime?> startDate,
      Value<DateTime?> endDate,
      Value<int?> toAccountId,
      Value<bool> repeats,
      Value<DateTime?> achievedAt,
      Value<GoalOutcome?> outcome,
      Value<int?> carriedFromId,
      Value<String?> externalId,
    });
typedef $$SavingsGoalsTableUpdateCompanionBuilder =
    SavingsGoalsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int> targetMinor,
      Value<int> savedMinor,
      Value<bool> isArchived,
      Value<DateTime> createdAt,
      Value<DateTime?> startDate,
      Value<DateTime?> endDate,
      Value<int?> toAccountId,
      Value<bool> repeats,
      Value<DateTime?> achievedAt,
      Value<GoalOutcome?> outcome,
      Value<int?> carriedFromId,
      Value<String?> externalId,
    });

final class $$SavingsGoalsTableReferences
    extends BaseReferences<_$AppDatabase, $SavingsGoalsTable, SavingsGoalRow> {
  $$SavingsGoalsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _toAccountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('savings_goals__to_account_id__accounts__id');

  $$AccountsTableProcessedTableManager? get toAccountId {
    final $_column = $_itemColumn<int>('to_account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_toAccountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SavingsGoalsTableFilterComposer
    extends Composer<_$AppDatabase, $SavingsGoalsTable> {
  $$SavingsGoalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetMinor => $composableBuilder(
    column: $table.targetMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get savedMinor => $composableBuilder(
    column: $table.savedMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get repeats => $composableBuilder(
    column: $table.repeats,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get achievedAt => $composableBuilder(
    column: $table.achievedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GoalOutcome?, GoalOutcome, String>
  get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get carriedFromId => $composableBuilder(
    column: $table.carriedFromId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get toAccountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.toAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavingsGoalsTableOrderingComposer
    extends Composer<_$AppDatabase, $SavingsGoalsTable> {
  $$SavingsGoalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetMinor => $composableBuilder(
    column: $table.targetMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get savedMinor => $composableBuilder(
    column: $table.savedMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get repeats => $composableBuilder(
    column: $table.repeats,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get achievedAt => $composableBuilder(
    column: $table.achievedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get carriedFromId => $composableBuilder(
    column: $table.carriedFromId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get toAccountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.toAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavingsGoalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavingsGoalsTable> {
  $$SavingsGoalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get targetMinor => $composableBuilder(
    column: $table.targetMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get savedMinor => $composableBuilder(
    column: $table.savedMinor,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<bool> get repeats =>
      $composableBuilder(column: $table.repeats, builder: (column) => column);

  GeneratedColumn<DateTime> get achievedAt => $composableBuilder(
    column: $table.achievedAt,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<GoalOutcome?, String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  GeneratedColumn<int> get carriedFromId => $composableBuilder(
    column: $table.carriedFromId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  $$AccountsTableAnnotationComposer get toAccountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.toAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavingsGoalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavingsGoalsTable,
          SavingsGoalRow,
          $$SavingsGoalsTableFilterComposer,
          $$SavingsGoalsTableOrderingComposer,
          $$SavingsGoalsTableAnnotationComposer,
          $$SavingsGoalsTableCreateCompanionBuilder,
          $$SavingsGoalsTableUpdateCompanionBuilder,
          (SavingsGoalRow, $$SavingsGoalsTableReferences),
          SavingsGoalRow,
          PrefetchHooks Function({bool toAccountId})
        > {
  $$SavingsGoalsTableTableManager(_$AppDatabase db, $SavingsGoalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavingsGoalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavingsGoalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavingsGoalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> targetMinor = const Value.absent(),
                Value<int> savedMinor = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> startDate = const Value.absent(),
                Value<DateTime?> endDate = const Value.absent(),
                Value<int?> toAccountId = const Value.absent(),
                Value<bool> repeats = const Value.absent(),
                Value<DateTime?> achievedAt = const Value.absent(),
                Value<GoalOutcome?> outcome = const Value.absent(),
                Value<int?> carriedFromId = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => SavingsGoalsCompanion(
                id: id,
                name: name,
                targetMinor: targetMinor,
                savedMinor: savedMinor,
                isArchived: isArchived,
                createdAt: createdAt,
                startDate: startDate,
                endDate: endDate,
                toAccountId: toAccountId,
                repeats: repeats,
                achievedAt: achievedAt,
                outcome: outcome,
                carriedFromId: carriedFromId,
                externalId: externalId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int targetMinor,
                Value<int> savedMinor = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> startDate = const Value.absent(),
                Value<DateTime?> endDate = const Value.absent(),
                Value<int?> toAccountId = const Value.absent(),
                Value<bool> repeats = const Value.absent(),
                Value<DateTime?> achievedAt = const Value.absent(),
                Value<GoalOutcome?> outcome = const Value.absent(),
                Value<int?> carriedFromId = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
              }) => SavingsGoalsCompanion.insert(
                id: id,
                name: name,
                targetMinor: targetMinor,
                savedMinor: savedMinor,
                isArchived: isArchived,
                createdAt: createdAt,
                startDate: startDate,
                endDate: endDate,
                toAccountId: toAccountId,
                repeats: repeats,
                achievedAt: achievedAt,
                outcome: outcome,
                carriedFromId: carriedFromId,
                externalId: externalId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SavingsGoalsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({toAccountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (toAccountId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.toAccountId,
                                referencedTable: $$SavingsGoalsTableReferences
                                    ._toAccountIdTable(db),
                                referencedColumn: $$SavingsGoalsTableReferences
                                    ._toAccountIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SavingsGoalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavingsGoalsTable,
      SavingsGoalRow,
      $$SavingsGoalsTableFilterComposer,
      $$SavingsGoalsTableOrderingComposer,
      $$SavingsGoalsTableAnnotationComposer,
      $$SavingsGoalsTableCreateCompanionBuilder,
      $$SavingsGoalsTableUpdateCompanionBuilder,
      (SavingsGoalRow, $$SavingsGoalsTableReferences),
      SavingsGoalRow,
      PrefetchHooks Function({bool toAccountId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$TagsTableTableManager get tags => $$TagsTableTableManager(_db, _db.tags);
  $$ExpensesTableTableManager get expenses =>
      $$ExpensesTableTableManager(_db, _db.expenses);
  $$BudgetsTableTableManager get budgets =>
      $$BudgetsTableTableManager(_db, _db.budgets);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$ExpenseReceiptsTableTableManager get expenseReceipts =>
      $$ExpenseReceiptsTableTableManager(_db, _db.expenseReceipts);
  $$AccountPlansTableTableManager get accountPlans =>
      $$AccountPlansTableTableManager(_db, _db.accountPlans);
  $$LedgerEntriesTableTableManager get ledgerEntries =>
      $$LedgerEntriesTableTableManager(_db, _db.ledgerEntries);
  $$SavingsGoalsTableTableManager get savingsGoals =>
      $$SavingsGoalsTableTableManager(_db, _db.savingsGoals);
}
