// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rinari_database.dart';

// ignore_for_file: type=lint
class $JournalContextEntriesTable extends JournalContextEntries
    with TableInfo<$JournalContextEntriesTable, JournalContextEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JournalContextEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _iconCodeMeta =
      const VerificationMeta('iconCode');
  @override
  late final GeneratedColumn<String> iconCode = GeneratedColumn<String>(
      'icon_code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('book'));
  static const VerificationMeta _colorValueMeta =
      const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
      'color_value', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(4282548848));
  static const VerificationMeta _isDefaultMeta =
      const VerificationMeta('isDefault');
  @override
  late final GeneratedColumn<int> isDefault = GeneratedColumn<int>(
      'is_default', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<int> isArchived = GeneratedColumn<int>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _archivedAtMeta =
      const VerificationMeta('archivedAt');
  @override
  late final GeneratedColumn<int> archivedAt = GeneratedColumn<int>(
      'archived_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        name,
        description,
        iconCode,
        colorValue,
        isDefault,
        isArchived,
        archivedAt,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'journal_contexts';
  @override
  VerificationContext validateIntegrity(
      Insertable<JournalContextEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('icon_code')) {
      context.handle(_iconCodeMeta,
          iconCode.isAcceptableOrUnknown(data['icon_code']!, _iconCodeMeta));
    }
    if (data.containsKey('color_value')) {
      context.handle(
          _colorValueMeta,
          colorValue.isAcceptableOrUnknown(
              data['color_value']!, _colorValueMeta));
    }
    if (data.containsKey('is_default')) {
      context.handle(_isDefaultMeta,
          isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('archived_at')) {
      context.handle(
          _archivedAtMeta,
          archivedAt.isAcceptableOrUnknown(
              data['archived_at']!, _archivedAtMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JournalContextEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JournalContextEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description'])!,
      iconCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon_code'])!,
      colorValue: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}color_value'])!,
      isDefault: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_default'])!,
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_archived'])!,
      archivedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}archived_at']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $JournalContextEntriesTable createAlias(String alias) {
    return $JournalContextEntriesTable(attachedDatabase, alias);
  }
}

class JournalContextEntry extends DataClass
    implements Insertable<JournalContextEntry> {
  final String id;
  final String name;
  final String description;
  final String iconCode;
  final int colorValue;
  final int isDefault;
  final int isArchived;
  final int? archivedAt;
  final int createdAt;
  final int updatedAt;
  const JournalContextEntry(
      {required this.id,
      required this.name,
      required this.description,
      required this.iconCode,
      required this.colorValue,
      required this.isDefault,
      required this.isArchived,
      this.archivedAt,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['icon_code'] = Variable<String>(iconCode);
    map['color_value'] = Variable<int>(colorValue);
    map['is_default'] = Variable<int>(isDefault);
    map['is_archived'] = Variable<int>(isArchived);
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<int>(archivedAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  JournalContextEntriesCompanion toCompanion(bool nullToAbsent) {
    return JournalContextEntriesCompanion(
      id: Value(id),
      name: Value(name),
      description: Value(description),
      iconCode: Value(iconCode),
      colorValue: Value(colorValue),
      isDefault: Value(isDefault),
      isArchived: Value(isArchived),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory JournalContextEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JournalContextEntry(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      iconCode: serializer.fromJson<String>(json['iconCode']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      isDefault: serializer.fromJson<int>(json['isDefault']),
      isArchived: serializer.fromJson<int>(json['isArchived']),
      archivedAt: serializer.fromJson<int?>(json['archivedAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'iconCode': serializer.toJson<String>(iconCode),
      'colorValue': serializer.toJson<int>(colorValue),
      'isDefault': serializer.toJson<int>(isDefault),
      'isArchived': serializer.toJson<int>(isArchived),
      'archivedAt': serializer.toJson<int?>(archivedAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  JournalContextEntry copyWith(
          {String? id,
          String? name,
          String? description,
          String? iconCode,
          int? colorValue,
          int? isDefault,
          int? isArchived,
          Value<int?> archivedAt = const Value.absent(),
          int? createdAt,
          int? updatedAt}) =>
      JournalContextEntry(
        id: id ?? this.id,
        name: name ?? this.name,
        description: description ?? this.description,
        iconCode: iconCode ?? this.iconCode,
        colorValue: colorValue ?? this.colorValue,
        isDefault: isDefault ?? this.isDefault,
        isArchived: isArchived ?? this.isArchived,
        archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  JournalContextEntry copyWithCompanion(JournalContextEntriesCompanion data) {
    return JournalContextEntry(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description:
          data.description.present ? data.description.value : this.description,
      iconCode: data.iconCode.present ? data.iconCode.value : this.iconCode,
      colorValue:
          data.colorValue.present ? data.colorValue.value : this.colorValue,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      archivedAt:
          data.archivedAt.present ? data.archivedAt.value : this.archivedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JournalContextEntry(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('iconCode: $iconCode, ')
          ..write('colorValue: $colorValue, ')
          ..write('isDefault: $isDefault, ')
          ..write('isArchived: $isArchived, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, description, iconCode, colorValue,
      isDefault, isArchived, archivedAt, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JournalContextEntry &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.iconCode == this.iconCode &&
          other.colorValue == this.colorValue &&
          other.isDefault == this.isDefault &&
          other.isArchived == this.isArchived &&
          other.archivedAt == this.archivedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class JournalContextEntriesCompanion
    extends UpdateCompanion<JournalContextEntry> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> description;
  final Value<String> iconCode;
  final Value<int> colorValue;
  final Value<int> isDefault;
  final Value<int> isArchived;
  final Value<int?> archivedAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const JournalContextEntriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.iconCode = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JournalContextEntriesCompanion.insert({
    required String id,
    required String name,
    this.description = const Value.absent(),
    this.iconCode = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.archivedAt = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<JournalContextEntry> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? iconCode,
    Expression<int>? colorValue,
    Expression<int>? isDefault,
    Expression<int>? isArchived,
    Expression<int>? archivedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (iconCode != null) 'icon_code': iconCode,
      if (colorValue != null) 'color_value': colorValue,
      if (isDefault != null) 'is_default': isDefault,
      if (isArchived != null) 'is_archived': isArchived,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JournalContextEntriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<String>? description,
      Value<String>? iconCode,
      Value<int>? colorValue,
      Value<int>? isDefault,
      Value<int>? isArchived,
      Value<int?>? archivedAt,
      Value<int>? createdAt,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return JournalContextEntriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
      isArchived: isArchived ?? this.isArchived,
      archivedAt: archivedAt ?? this.archivedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (iconCode.present) {
      map['icon_code'] = Variable<String>(iconCode.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<int>(isDefault.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<int>(isArchived.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<int>(archivedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JournalContextEntriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('iconCode: $iconCode, ')
          ..write('colorValue: $colorValue, ')
          ..write('isDefault: $isDefault, ')
          ..write('isArchived: $isArchived, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoryEntriesTable extends CategoryEntries
    with TableInfo<$CategoryEntriesTable, CategoryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoryEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _journalIdMeta =
      const VerificationMeta('journalId');
  @override
  late final GeneratedColumn<String> journalId = GeneratedColumn<String>(
      'journal_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _iconCodeMeta =
      const VerificationMeta('iconCode');
  @override
  late final GeneratedColumn<String> iconCode = GeneratedColumn<String>(
      'icon_code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('category'));
  static const VerificationMeta _colorValueMeta =
      const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
      'color_value', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(4282548848));
  static const VerificationMeta _isDefaultMeta =
      const VerificationMeta('isDefault');
  @override
  late final GeneratedColumn<int> isDefault = GeneratedColumn<int>(
      'is_default', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        journalId,
        name,
        type,
        iconCode,
        colorValue,
        isDefault,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(Insertable<CategoryEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('journal_id')) {
      context.handle(_journalIdMeta,
          journalId.isAcceptableOrUnknown(data['journal_id']!, _journalIdMeta));
    } else if (isInserting) {
      context.missing(_journalIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('icon_code')) {
      context.handle(_iconCodeMeta,
          iconCode.isAcceptableOrUnknown(data['icon_code']!, _iconCodeMeta));
    }
    if (data.containsKey('color_value')) {
      context.handle(
          _colorValueMeta,
          colorValue.isAcceptableOrUnknown(
              data['color_value']!, _colorValueMeta));
    }
    if (data.containsKey('is_default')) {
      context.handle(_isDefaultMeta,
          isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      journalId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}journal_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      iconCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon_code'])!,
      colorValue: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}color_value'])!,
      isDefault: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_default'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $CategoryEntriesTable createAlias(String alias) {
    return $CategoryEntriesTable(attachedDatabase, alias);
  }
}

class CategoryEntry extends DataClass implements Insertable<CategoryEntry> {
  final String id;
  final String journalId;
  final String name;
  final String type;
  final String iconCode;
  final int colorValue;
  final int isDefault;
  final int createdAt;
  final int updatedAt;
  const CategoryEntry(
      {required this.id,
      required this.journalId,
      required this.name,
      required this.type,
      required this.iconCode,
      required this.colorValue,
      required this.isDefault,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['journal_id'] = Variable<String>(journalId);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['icon_code'] = Variable<String>(iconCode);
    map['color_value'] = Variable<int>(colorValue);
    map['is_default'] = Variable<int>(isDefault);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  CategoryEntriesCompanion toCompanion(bool nullToAbsent) {
    return CategoryEntriesCompanion(
      id: Value(id),
      journalId: Value(journalId),
      name: Value(name),
      type: Value(type),
      iconCode: Value(iconCode),
      colorValue: Value(colorValue),
      isDefault: Value(isDefault),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CategoryEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryEntry(
      id: serializer.fromJson<String>(json['id']),
      journalId: serializer.fromJson<String>(json['journalId']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      iconCode: serializer.fromJson<String>(json['iconCode']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      isDefault: serializer.fromJson<int>(json['isDefault']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'journalId': serializer.toJson<String>(journalId),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'iconCode': serializer.toJson<String>(iconCode),
      'colorValue': serializer.toJson<int>(colorValue),
      'isDefault': serializer.toJson<int>(isDefault),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  CategoryEntry copyWith(
          {String? id,
          String? journalId,
          String? name,
          String? type,
          String? iconCode,
          int? colorValue,
          int? isDefault,
          int? createdAt,
          int? updatedAt}) =>
      CategoryEntry(
        id: id ?? this.id,
        journalId: journalId ?? this.journalId,
        name: name ?? this.name,
        type: type ?? this.type,
        iconCode: iconCode ?? this.iconCode,
        colorValue: colorValue ?? this.colorValue,
        isDefault: isDefault ?? this.isDefault,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  CategoryEntry copyWithCompanion(CategoryEntriesCompanion data) {
    return CategoryEntry(
      id: data.id.present ? data.id.value : this.id,
      journalId: data.journalId.present ? data.journalId.value : this.journalId,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      iconCode: data.iconCode.present ? data.iconCode.value : this.iconCode,
      colorValue:
          data.colorValue.present ? data.colorValue.value : this.colorValue,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryEntry(')
          ..write('id: $id, ')
          ..write('journalId: $journalId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('iconCode: $iconCode, ')
          ..write('colorValue: $colorValue, ')
          ..write('isDefault: $isDefault, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, journalId, name, type, iconCode,
      colorValue, isDefault, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryEntry &&
          other.id == this.id &&
          other.journalId == this.journalId &&
          other.name == this.name &&
          other.type == this.type &&
          other.iconCode == this.iconCode &&
          other.colorValue == this.colorValue &&
          other.isDefault == this.isDefault &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CategoryEntriesCompanion extends UpdateCompanion<CategoryEntry> {
  final Value<String> id;
  final Value<String> journalId;
  final Value<String> name;
  final Value<String> type;
  final Value<String> iconCode;
  final Value<int> colorValue;
  final Value<int> isDefault;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const CategoryEntriesCompanion({
    this.id = const Value.absent(),
    this.journalId = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.iconCode = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoryEntriesCompanion.insert({
    required String id,
    required String journalId,
    required String name,
    required String type,
    this.iconCode = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.isDefault = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        journalId = Value(journalId),
        name = Value(name),
        type = Value(type),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<CategoryEntry> custom({
    Expression<String>? id,
    Expression<String>? journalId,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? iconCode,
    Expression<int>? colorValue,
    Expression<int>? isDefault,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (journalId != null) 'journal_id': journalId,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (iconCode != null) 'icon_code': iconCode,
      if (colorValue != null) 'color_value': colorValue,
      if (isDefault != null) 'is_default': isDefault,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoryEntriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? journalId,
      Value<String>? name,
      Value<String>? type,
      Value<String>? iconCode,
      Value<int>? colorValue,
      Value<int>? isDefault,
      Value<int>? createdAt,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return CategoryEntriesCompanion(
      id: id ?? this.id,
      journalId: journalId ?? this.journalId,
      name: name ?? this.name,
      type: type ?? this.type,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (journalId.present) {
      map['journal_id'] = Variable<String>(journalId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (iconCode.present) {
      map['icon_code'] = Variable<String>(iconCode.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<int>(isDefault.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoryEntriesCompanion(')
          ..write('id: $id, ')
          ..write('journalId: $journalId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('iconCode: $iconCode, ')
          ..write('colorValue: $colorValue, ')
          ..write('isDefault: $isDefault, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WalletEntriesTable extends WalletEntries
    with TableInfo<$WalletEntriesTable, WalletEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WalletEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _journalIdMeta =
      const VerificationMeta('journalId');
  @override
  late final GeneratedColumn<String> journalId = GeneratedColumn<String>(
      'journal_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _currencyCodeMeta =
      const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
      'currency_code', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _initialBalanceMeta =
      const VerificationMeta('initialBalance');
  @override
  late final GeneratedColumn<int> initialBalance = GeneratedColumn<int>(
      'initial_balance', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _iconCodeMeta =
      const VerificationMeta('iconCode');
  @override
  late final GeneratedColumn<String> iconCode = GeneratedColumn<String>(
      'icon_code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('account_balance_wallet'));
  static const VerificationMeta _colorValueMeta =
      const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
      'color_value', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(4282548848));
  static const VerificationMeta _reconciliationStatusMeta =
      const VerificationMeta('reconciliationStatus');
  @override
  late final GeneratedColumn<String> reconciliationStatus =
      GeneratedColumn<String>('reconciliation_status', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultValue: const Constant('RESOLVED'));
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<int> isArchived = GeneratedColumn<int>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _archivedAtMeta =
      const VerificationMeta('archivedAt');
  @override
  late final GeneratedColumn<int> archivedAt = GeneratedColumn<int>(
      'archived_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        journalId,
        name,
        type,
        currencyCode,
        initialBalance,
        iconCode,
        colorValue,
        reconciliationStatus,
        isArchived,
        archivedAt,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wallets';
  @override
  VerificationContext validateIntegrity(Insertable<WalletEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('journal_id')) {
      context.handle(_journalIdMeta,
          journalId.isAcceptableOrUnknown(data['journal_id']!, _journalIdMeta));
    } else if (isInserting) {
      context.missing(_journalIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
          _currencyCodeMeta,
          currencyCode.isAcceptableOrUnknown(
              data['currency_code']!, _currencyCodeMeta));
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('initial_balance')) {
      context.handle(
          _initialBalanceMeta,
          initialBalance.isAcceptableOrUnknown(
              data['initial_balance']!, _initialBalanceMeta));
    }
    if (data.containsKey('icon_code')) {
      context.handle(_iconCodeMeta,
          iconCode.isAcceptableOrUnknown(data['icon_code']!, _iconCodeMeta));
    }
    if (data.containsKey('color_value')) {
      context.handle(
          _colorValueMeta,
          colorValue.isAcceptableOrUnknown(
              data['color_value']!, _colorValueMeta));
    }
    if (data.containsKey('reconciliation_status')) {
      context.handle(
          _reconciliationStatusMeta,
          reconciliationStatus.isAcceptableOrUnknown(
              data['reconciliation_status']!, _reconciliationStatusMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('archived_at')) {
      context.handle(
          _archivedAtMeta,
          archivedAt.isAcceptableOrUnknown(
              data['archived_at']!, _archivedAtMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WalletEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WalletEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      journalId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}journal_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      currencyCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency_code'])!,
      initialBalance: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}initial_balance'])!,
      iconCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon_code'])!,
      colorValue: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}color_value'])!,
      reconciliationStatus: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reconciliation_status'])!,
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_archived'])!,
      archivedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}archived_at']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $WalletEntriesTable createAlias(String alias) {
    return $WalletEntriesTable(attachedDatabase, alias);
  }
}

class WalletEntry extends DataClass implements Insertable<WalletEntry> {
  final String id;
  final String journalId;
  final String name;
  final String type;
  final String currencyCode;
  final int initialBalance;
  final String iconCode;
  final int colorValue;
  final String reconciliationStatus;
  final int isArchived;
  final int? archivedAt;
  final int createdAt;
  final int updatedAt;
  const WalletEntry(
      {required this.id,
      required this.journalId,
      required this.name,
      required this.type,
      required this.currencyCode,
      required this.initialBalance,
      required this.iconCode,
      required this.colorValue,
      required this.reconciliationStatus,
      required this.isArchived,
      this.archivedAt,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['journal_id'] = Variable<String>(journalId);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['currency_code'] = Variable<String>(currencyCode);
    map['initial_balance'] = Variable<int>(initialBalance);
    map['icon_code'] = Variable<String>(iconCode);
    map['color_value'] = Variable<int>(colorValue);
    map['reconciliation_status'] = Variable<String>(reconciliationStatus);
    map['is_archived'] = Variable<int>(isArchived);
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<int>(archivedAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  WalletEntriesCompanion toCompanion(bool nullToAbsent) {
    return WalletEntriesCompanion(
      id: Value(id),
      journalId: Value(journalId),
      name: Value(name),
      type: Value(type),
      currencyCode: Value(currencyCode),
      initialBalance: Value(initialBalance),
      iconCode: Value(iconCode),
      colorValue: Value(colorValue),
      reconciliationStatus: Value(reconciliationStatus),
      isArchived: Value(isArchived),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory WalletEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WalletEntry(
      id: serializer.fromJson<String>(json['id']),
      journalId: serializer.fromJson<String>(json['journalId']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      initialBalance: serializer.fromJson<int>(json['initialBalance']),
      iconCode: serializer.fromJson<String>(json['iconCode']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      reconciliationStatus:
          serializer.fromJson<String>(json['reconciliationStatus']),
      isArchived: serializer.fromJson<int>(json['isArchived']),
      archivedAt: serializer.fromJson<int?>(json['archivedAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'journalId': serializer.toJson<String>(journalId),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'initialBalance': serializer.toJson<int>(initialBalance),
      'iconCode': serializer.toJson<String>(iconCode),
      'colorValue': serializer.toJson<int>(colorValue),
      'reconciliationStatus': serializer.toJson<String>(reconciliationStatus),
      'isArchived': serializer.toJson<int>(isArchived),
      'archivedAt': serializer.toJson<int?>(archivedAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  WalletEntry copyWith(
          {String? id,
          String? journalId,
          String? name,
          String? type,
          String? currencyCode,
          int? initialBalance,
          String? iconCode,
          int? colorValue,
          String? reconciliationStatus,
          int? isArchived,
          Value<int?> archivedAt = const Value.absent(),
          int? createdAt,
          int? updatedAt}) =>
      WalletEntry(
        id: id ?? this.id,
        journalId: journalId ?? this.journalId,
        name: name ?? this.name,
        type: type ?? this.type,
        currencyCode: currencyCode ?? this.currencyCode,
        initialBalance: initialBalance ?? this.initialBalance,
        iconCode: iconCode ?? this.iconCode,
        colorValue: colorValue ?? this.colorValue,
        reconciliationStatus: reconciliationStatus ?? this.reconciliationStatus,
        isArchived: isArchived ?? this.isArchived,
        archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  WalletEntry copyWithCompanion(WalletEntriesCompanion data) {
    return WalletEntry(
      id: data.id.present ? data.id.value : this.id,
      journalId: data.journalId.present ? data.journalId.value : this.journalId,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      initialBalance: data.initialBalance.present
          ? data.initialBalance.value
          : this.initialBalance,
      iconCode: data.iconCode.present ? data.iconCode.value : this.iconCode,
      colorValue:
          data.colorValue.present ? data.colorValue.value : this.colorValue,
      reconciliationStatus: data.reconciliationStatus.present
          ? data.reconciliationStatus.value
          : this.reconciliationStatus,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      archivedAt:
          data.archivedAt.present ? data.archivedAt.value : this.archivedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WalletEntry(')
          ..write('id: $id, ')
          ..write('journalId: $journalId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('initialBalance: $initialBalance, ')
          ..write('iconCode: $iconCode, ')
          ..write('colorValue: $colorValue, ')
          ..write('reconciliationStatus: $reconciliationStatus, ')
          ..write('isArchived: $isArchived, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      journalId,
      name,
      type,
      currencyCode,
      initialBalance,
      iconCode,
      colorValue,
      reconciliationStatus,
      isArchived,
      archivedAt,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WalletEntry &&
          other.id == this.id &&
          other.journalId == this.journalId &&
          other.name == this.name &&
          other.type == this.type &&
          other.currencyCode == this.currencyCode &&
          other.initialBalance == this.initialBalance &&
          other.iconCode == this.iconCode &&
          other.colorValue == this.colorValue &&
          other.reconciliationStatus == this.reconciliationStatus &&
          other.isArchived == this.isArchived &&
          other.archivedAt == this.archivedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class WalletEntriesCompanion extends UpdateCompanion<WalletEntry> {
  final Value<String> id;
  final Value<String> journalId;
  final Value<String> name;
  final Value<String> type;
  final Value<String> currencyCode;
  final Value<int> initialBalance;
  final Value<String> iconCode;
  final Value<int> colorValue;
  final Value<String> reconciliationStatus;
  final Value<int> isArchived;
  final Value<int?> archivedAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const WalletEntriesCompanion({
    this.id = const Value.absent(),
    this.journalId = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.initialBalance = const Value.absent(),
    this.iconCode = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.reconciliationStatus = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WalletEntriesCompanion.insert({
    required String id,
    required String journalId,
    required String name,
    required String type,
    required String currencyCode,
    this.initialBalance = const Value.absent(),
    this.iconCode = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.reconciliationStatus = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.archivedAt = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        journalId = Value(journalId),
        name = Value(name),
        type = Value(type),
        currencyCode = Value(currencyCode),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<WalletEntry> custom({
    Expression<String>? id,
    Expression<String>? journalId,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? currencyCode,
    Expression<int>? initialBalance,
    Expression<String>? iconCode,
    Expression<int>? colorValue,
    Expression<String>? reconciliationStatus,
    Expression<int>? isArchived,
    Expression<int>? archivedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (journalId != null) 'journal_id': journalId,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (initialBalance != null) 'initial_balance': initialBalance,
      if (iconCode != null) 'icon_code': iconCode,
      if (colorValue != null) 'color_value': colorValue,
      if (reconciliationStatus != null)
        'reconciliation_status': reconciliationStatus,
      if (isArchived != null) 'is_archived': isArchived,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WalletEntriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? journalId,
      Value<String>? name,
      Value<String>? type,
      Value<String>? currencyCode,
      Value<int>? initialBalance,
      Value<String>? iconCode,
      Value<int>? colorValue,
      Value<String>? reconciliationStatus,
      Value<int>? isArchived,
      Value<int?>? archivedAt,
      Value<int>? createdAt,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return WalletEntriesCompanion(
      id: id ?? this.id,
      journalId: journalId ?? this.journalId,
      name: name ?? this.name,
      type: type ?? this.type,
      currencyCode: currencyCode ?? this.currencyCode,
      initialBalance: initialBalance ?? this.initialBalance,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      reconciliationStatus: reconciliationStatus ?? this.reconciliationStatus,
      isArchived: isArchived ?? this.isArchived,
      archivedAt: archivedAt ?? this.archivedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (journalId.present) {
      map['journal_id'] = Variable<String>(journalId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (initialBalance.present) {
      map['initial_balance'] = Variable<int>(initialBalance.value);
    }
    if (iconCode.present) {
      map['icon_code'] = Variable<String>(iconCode.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (reconciliationStatus.present) {
      map['reconciliation_status'] =
          Variable<String>(reconciliationStatus.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<int>(isArchived.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<int>(archivedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WalletEntriesCompanion(')
          ..write('id: $id, ')
          ..write('journalId: $journalId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('initialBalance: $initialBalance, ')
          ..write('iconCode: $iconCode, ')
          ..write('colorValue: $colorValue, ')
          ..write('reconciliationStatus: $reconciliationStatus, ')
          ..write('isArchived: $isArchived, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExchangeRateEntriesTable extends ExchangeRateEntries
    with TableInfo<$ExchangeRateEntriesTable, ExchangeRateEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExchangeRateEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _baseCurrencyMeta =
      const VerificationMeta('baseCurrency');
  @override
  late final GeneratedColumn<String> baseCurrency = GeneratedColumn<String>(
      'base_currency', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _targetCurrencyMeta =
      const VerificationMeta('targetCurrency');
  @override
  late final GeneratedColumn<String> targetCurrency = GeneratedColumn<String>(
      'target_currency', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _rateScaledMeta =
      const VerificationMeta('rateScaled');
  @override
  late final GeneratedColumn<int> rateScaled = GeneratedColumn<int>(
      'rate_scaled', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _effectiveDateMeta =
      const VerificationMeta('effectiveDate');
  @override
  late final GeneratedColumn<int> effectiveDate = GeneratedColumn<int>(
      'effective_date', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, baseCurrency, targetCurrency, rateScaled, effectiveDate, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'exchange_rates';
  @override
  VerificationContext validateIntegrity(Insertable<ExchangeRateEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('base_currency')) {
      context.handle(
          _baseCurrencyMeta,
          baseCurrency.isAcceptableOrUnknown(
              data['base_currency']!, _baseCurrencyMeta));
    } else if (isInserting) {
      context.missing(_baseCurrencyMeta);
    }
    if (data.containsKey('target_currency')) {
      context.handle(
          _targetCurrencyMeta,
          targetCurrency.isAcceptableOrUnknown(
              data['target_currency']!, _targetCurrencyMeta));
    } else if (isInserting) {
      context.missing(_targetCurrencyMeta);
    }
    if (data.containsKey('rate_scaled')) {
      context.handle(
          _rateScaledMeta,
          rateScaled.isAcceptableOrUnknown(
              data['rate_scaled']!, _rateScaledMeta));
    } else if (isInserting) {
      context.missing(_rateScaledMeta);
    }
    if (data.containsKey('effective_date')) {
      context.handle(
          _effectiveDateMeta,
          effectiveDate.isAcceptableOrUnknown(
              data['effective_date']!, _effectiveDateMeta));
    } else if (isInserting) {
      context.missing(_effectiveDateMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExchangeRateEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExchangeRateEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      baseCurrency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}base_currency'])!,
      targetCurrency: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}target_currency'])!,
      rateScaled: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rate_scaled'])!,
      effectiveDate: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}effective_date'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $ExchangeRateEntriesTable createAlias(String alias) {
    return $ExchangeRateEntriesTable(attachedDatabase, alias);
  }
}

class ExchangeRateEntry extends DataClass
    implements Insertable<ExchangeRateEntry> {
  final String id;
  final String baseCurrency;
  final String targetCurrency;
  final int rateScaled;
  final int effectiveDate;
  final int createdAt;
  const ExchangeRateEntry(
      {required this.id,
      required this.baseCurrency,
      required this.targetCurrency,
      required this.rateScaled,
      required this.effectiveDate,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['base_currency'] = Variable<String>(baseCurrency);
    map['target_currency'] = Variable<String>(targetCurrency);
    map['rate_scaled'] = Variable<int>(rateScaled);
    map['effective_date'] = Variable<int>(effectiveDate);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  ExchangeRateEntriesCompanion toCompanion(bool nullToAbsent) {
    return ExchangeRateEntriesCompanion(
      id: Value(id),
      baseCurrency: Value(baseCurrency),
      targetCurrency: Value(targetCurrency),
      rateScaled: Value(rateScaled),
      effectiveDate: Value(effectiveDate),
      createdAt: Value(createdAt),
    );
  }

  factory ExchangeRateEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExchangeRateEntry(
      id: serializer.fromJson<String>(json['id']),
      baseCurrency: serializer.fromJson<String>(json['baseCurrency']),
      targetCurrency: serializer.fromJson<String>(json['targetCurrency']),
      rateScaled: serializer.fromJson<int>(json['rateScaled']),
      effectiveDate: serializer.fromJson<int>(json['effectiveDate']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'baseCurrency': serializer.toJson<String>(baseCurrency),
      'targetCurrency': serializer.toJson<String>(targetCurrency),
      'rateScaled': serializer.toJson<int>(rateScaled),
      'effectiveDate': serializer.toJson<int>(effectiveDate),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  ExchangeRateEntry copyWith(
          {String? id,
          String? baseCurrency,
          String? targetCurrency,
          int? rateScaled,
          int? effectiveDate,
          int? createdAt}) =>
      ExchangeRateEntry(
        id: id ?? this.id,
        baseCurrency: baseCurrency ?? this.baseCurrency,
        targetCurrency: targetCurrency ?? this.targetCurrency,
        rateScaled: rateScaled ?? this.rateScaled,
        effectiveDate: effectiveDate ?? this.effectiveDate,
        createdAt: createdAt ?? this.createdAt,
      );
  ExchangeRateEntry copyWithCompanion(ExchangeRateEntriesCompanion data) {
    return ExchangeRateEntry(
      id: data.id.present ? data.id.value : this.id,
      baseCurrency: data.baseCurrency.present
          ? data.baseCurrency.value
          : this.baseCurrency,
      targetCurrency: data.targetCurrency.present
          ? data.targetCurrency.value
          : this.targetCurrency,
      rateScaled:
          data.rateScaled.present ? data.rateScaled.value : this.rateScaled,
      effectiveDate: data.effectiveDate.present
          ? data.effectiveDate.value
          : this.effectiveDate,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExchangeRateEntry(')
          ..write('id: $id, ')
          ..write('baseCurrency: $baseCurrency, ')
          ..write('targetCurrency: $targetCurrency, ')
          ..write('rateScaled: $rateScaled, ')
          ..write('effectiveDate: $effectiveDate, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, baseCurrency, targetCurrency, rateScaled, effectiveDate, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExchangeRateEntry &&
          other.id == this.id &&
          other.baseCurrency == this.baseCurrency &&
          other.targetCurrency == this.targetCurrency &&
          other.rateScaled == this.rateScaled &&
          other.effectiveDate == this.effectiveDate &&
          other.createdAt == this.createdAt);
}

class ExchangeRateEntriesCompanion extends UpdateCompanion<ExchangeRateEntry> {
  final Value<String> id;
  final Value<String> baseCurrency;
  final Value<String> targetCurrency;
  final Value<int> rateScaled;
  final Value<int> effectiveDate;
  final Value<int> createdAt;
  final Value<int> rowid;
  const ExchangeRateEntriesCompanion({
    this.id = const Value.absent(),
    this.baseCurrency = const Value.absent(),
    this.targetCurrency = const Value.absent(),
    this.rateScaled = const Value.absent(),
    this.effectiveDate = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExchangeRateEntriesCompanion.insert({
    required String id,
    required String baseCurrency,
    required String targetCurrency,
    required int rateScaled,
    required int effectiveDate,
    required int createdAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        baseCurrency = Value(baseCurrency),
        targetCurrency = Value(targetCurrency),
        rateScaled = Value(rateScaled),
        effectiveDate = Value(effectiveDate),
        createdAt = Value(createdAt);
  static Insertable<ExchangeRateEntry> custom({
    Expression<String>? id,
    Expression<String>? baseCurrency,
    Expression<String>? targetCurrency,
    Expression<int>? rateScaled,
    Expression<int>? effectiveDate,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (baseCurrency != null) 'base_currency': baseCurrency,
      if (targetCurrency != null) 'target_currency': targetCurrency,
      if (rateScaled != null) 'rate_scaled': rateScaled,
      if (effectiveDate != null) 'effective_date': effectiveDate,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExchangeRateEntriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? baseCurrency,
      Value<String>? targetCurrency,
      Value<int>? rateScaled,
      Value<int>? effectiveDate,
      Value<int>? createdAt,
      Value<int>? rowid}) {
    return ExchangeRateEntriesCompanion(
      id: id ?? this.id,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      targetCurrency: targetCurrency ?? this.targetCurrency,
      rateScaled: rateScaled ?? this.rateScaled,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (baseCurrency.present) {
      map['base_currency'] = Variable<String>(baseCurrency.value);
    }
    if (targetCurrency.present) {
      map['target_currency'] = Variable<String>(targetCurrency.value);
    }
    if (rateScaled.present) {
      map['rate_scaled'] = Variable<int>(rateScaled.value);
    }
    if (effectiveDate.present) {
      map['effective_date'] = Variable<int>(effectiveDate.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExchangeRateEntriesCompanion(')
          ..write('id: $id, ')
          ..write('baseCurrency: $baseCurrency, ')
          ..write('targetCurrency: $targetCurrency, ')
          ..write('rateScaled: $rateScaled, ')
          ..write('effectiveDate: $effectiveDate, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionEntriesTable extends TransactionEntries
    with TableInfo<$TransactionEntriesTable, TransactionEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _walletIdMeta =
      const VerificationMeta('walletId');
  @override
  late final GeneratedColumn<String> walletId = GeneratedColumn<String>(
      'wallet_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _journalIdMeta =
      const VerificationMeta('journalId');
  @override
  late final GeneratedColumn<String> journalId = GeneratedColumn<String>(
      'journal_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
      'amount', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _convertedAmountMeta =
      const VerificationMeta('convertedAmount');
  @override
  late final GeneratedColumn<int> convertedAmount = GeneratedColumn<int>(
      'converted_amount', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _originalCurrencyCodeMeta =
      const VerificationMeta('originalCurrencyCode');
  @override
  late final GeneratedColumn<String> originalCurrencyCode =
      GeneratedColumn<String>('original_currency_code', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _convertedCurrencyCodeMeta =
      const VerificationMeta('convertedCurrencyCode');
  @override
  late final GeneratedColumn<String> convertedCurrencyCode =
      GeneratedColumn<String>('converted_currency_code', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _exchangeRateScaledMeta =
      const VerificationMeta('exchangeRateScaled');
  @override
  late final GeneratedColumn<int> exchangeRateScaled = GeneratedColumn<int>(
      'exchange_rate_scaled', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _timestampMeta =
      const VerificationMeta('timestamp');
  @override
  late final GeneratedColumn<int> timestamp = GeneratedColumn<int>(
      'timestamp', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _timezoneNameMeta =
      const VerificationMeta('timezoneName');
  @override
  late final GeneratedColumn<String> timezoneName = GeneratedColumn<String>(
      'timezone_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('Asia/Jakarta'));
  static const VerificationMeta _timezoneOffsetMinutesMeta =
      const VerificationMeta('timezoneOffsetMinutes');
  @override
  late final GeneratedColumn<int> timezoneOffsetMinutes = GeneratedColumn<int>(
      'timezone_offset_minutes', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(420));
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _rawInputTextMeta =
      const VerificationMeta('rawInputText');
  @override
  late final GeneratedColumn<String> rawInputText = GeneratedColumn<String>(
      'raw_input_text', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('PENDING'));
  static const VerificationMeta _isNoteMeta = const VerificationMeta('isNote');
  @override
  late final GeneratedColumn<int> isNote = GeneratedColumn<int>(
      'is_note', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isSystemAdjustmentMeta =
      const VerificationMeta('isSystemAdjustment');
  @override
  late final GeneratedColumn<int> isSystemAdjustment = GeneratedColumn<int>(
      'is_system_adjustment', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isReversalMeta =
      const VerificationMeta('isReversal');
  @override
  late final GeneratedColumn<int> isReversal = GeneratedColumn<int>(
      'is_reversal', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _reversalOfTransactionIdMeta =
      const VerificationMeta('reversalOfTransactionId');
  @override
  late final GeneratedColumn<String> reversalOfTransactionId =
      GeneratedColumn<String>('reversal_of_transaction_id', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isReversedMeta =
      const VerificationMeta('isReversed');
  @override
  late final GeneratedColumn<int> isReversed = GeneratedColumn<int>(
      'is_reversed', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isDeletedMeta =
      const VerificationMeta('isDeleted');
  @override
  late final GeneratedColumn<int> isDeleted = GeneratedColumn<int>(
      'is_deleted', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        walletId,
        journalId,
        categoryId,
        type,
        amount,
        convertedAmount,
        originalCurrencyCode,
        convertedCurrencyCode,
        exchangeRateScaled,
        timestamp,
        timezoneName,
        timezoneOffsetMinutes,
        description,
        rawInputText,
        syncStatus,
        isNote,
        isSystemAdjustment,
        isReversal,
        reversalOfTransactionId,
        isReversed,
        isDeleted,
        deletedAt,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(Insertable<TransactionEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('wallet_id')) {
      context.handle(_walletIdMeta,
          walletId.isAcceptableOrUnknown(data['wallet_id']!, _walletIdMeta));
    }
    if (data.containsKey('journal_id')) {
      context.handle(_journalIdMeta,
          journalId.isAcceptableOrUnknown(data['journal_id']!, _journalIdMeta));
    } else if (isInserting) {
      context.missing(_journalIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('converted_amount')) {
      context.handle(
          _convertedAmountMeta,
          convertedAmount.isAcceptableOrUnknown(
              data['converted_amount']!, _convertedAmountMeta));
    } else if (isInserting) {
      context.missing(_convertedAmountMeta);
    }
    if (data.containsKey('original_currency_code')) {
      context.handle(
          _originalCurrencyCodeMeta,
          originalCurrencyCode.isAcceptableOrUnknown(
              data['original_currency_code']!, _originalCurrencyCodeMeta));
    } else if (isInserting) {
      context.missing(_originalCurrencyCodeMeta);
    }
    if (data.containsKey('converted_currency_code')) {
      context.handle(
          _convertedCurrencyCodeMeta,
          convertedCurrencyCode.isAcceptableOrUnknown(
              data['converted_currency_code']!, _convertedCurrencyCodeMeta));
    } else if (isInserting) {
      context.missing(_convertedCurrencyCodeMeta);
    }
    if (data.containsKey('exchange_rate_scaled')) {
      context.handle(
          _exchangeRateScaledMeta,
          exchangeRateScaled.isAcceptableOrUnknown(
              data['exchange_rate_scaled']!, _exchangeRateScaledMeta));
    } else if (isInserting) {
      context.missing(_exchangeRateScaledMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(_timestampMeta,
          timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta));
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('timezone_name')) {
      context.handle(
          _timezoneNameMeta,
          timezoneName.isAcceptableOrUnknown(
              data['timezone_name']!, _timezoneNameMeta));
    }
    if (data.containsKey('timezone_offset_minutes')) {
      context.handle(
          _timezoneOffsetMinutesMeta,
          timezoneOffsetMinutes.isAcceptableOrUnknown(
              data['timezone_offset_minutes']!, _timezoneOffsetMinutesMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('raw_input_text')) {
      context.handle(
          _rawInputTextMeta,
          rawInputText.isAcceptableOrUnknown(
              data['raw_input_text']!, _rawInputTextMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('is_note')) {
      context.handle(_isNoteMeta,
          isNote.isAcceptableOrUnknown(data['is_note']!, _isNoteMeta));
    }
    if (data.containsKey('is_system_adjustment')) {
      context.handle(
          _isSystemAdjustmentMeta,
          isSystemAdjustment.isAcceptableOrUnknown(
              data['is_system_adjustment']!, _isSystemAdjustmentMeta));
    }
    if (data.containsKey('is_reversal')) {
      context.handle(
          _isReversalMeta,
          isReversal.isAcceptableOrUnknown(
              data['is_reversal']!, _isReversalMeta));
    }
    if (data.containsKey('reversal_of_transaction_id')) {
      context.handle(
          _reversalOfTransactionIdMeta,
          reversalOfTransactionId.isAcceptableOrUnknown(
              data['reversal_of_transaction_id']!,
              _reversalOfTransactionIdMeta));
    }
    if (data.containsKey('is_reversed')) {
      context.handle(
          _isReversedMeta,
          isReversed.isAcceptableOrUnknown(
              data['is_reversed']!, _isReversedMeta));
    }
    if (data.containsKey('is_deleted')) {
      context.handle(_isDeletedMeta,
          isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      walletId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}wallet_id']),
      journalId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}journal_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id']),
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount'])!,
      convertedAmount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}converted_amount'])!,
      originalCurrencyCode: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}original_currency_code'])!,
      convertedCurrencyCode: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}converted_currency_code'])!,
      exchangeRateScaled: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}exchange_rate_scaled'])!,
      timestamp: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}timestamp'])!,
      timezoneName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}timezone_name'])!,
      timezoneOffsetMinutes: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}timezone_offset_minutes'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description'])!,
      rawInputText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}raw_input_text']),
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      isNote: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_note'])!,
      isSystemAdjustment: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}is_system_adjustment'])!,
      isReversal: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_reversal'])!,
      reversalOfTransactionId: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reversal_of_transaction_id']),
      isReversed: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_reversed'])!,
      isDeleted: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_deleted'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $TransactionEntriesTable createAlias(String alias) {
    return $TransactionEntriesTable(attachedDatabase, alias);
  }
}

class TransactionEntry extends DataClass
    implements Insertable<TransactionEntry> {
  final String id;
  final String? walletId;
  final String journalId;
  final String? categoryId;
  final String type;
  final int amount;
  final int convertedAmount;
  final String originalCurrencyCode;
  final String convertedCurrencyCode;
  final int exchangeRateScaled;
  final int timestamp;
  final String timezoneName;
  final int timezoneOffsetMinutes;
  final String description;
  final String? rawInputText;
  final String syncStatus;
  final int isNote;
  final int isSystemAdjustment;
  final int isReversal;
  final String? reversalOfTransactionId;
  final int isReversed;
  final int isDeleted;
  final int? deletedAt;
  final int createdAt;
  final int updatedAt;
  const TransactionEntry(
      {required this.id,
      this.walletId,
      required this.journalId,
      this.categoryId,
      required this.type,
      required this.amount,
      required this.convertedAmount,
      required this.originalCurrencyCode,
      required this.convertedCurrencyCode,
      required this.exchangeRateScaled,
      required this.timestamp,
      required this.timezoneName,
      required this.timezoneOffsetMinutes,
      required this.description,
      this.rawInputText,
      required this.syncStatus,
      required this.isNote,
      required this.isSystemAdjustment,
      required this.isReversal,
      this.reversalOfTransactionId,
      required this.isReversed,
      required this.isDeleted,
      this.deletedAt,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || walletId != null) {
      map['wallet_id'] = Variable<String>(walletId);
    }
    map['journal_id'] = Variable<String>(journalId);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['type'] = Variable<String>(type);
    map['amount'] = Variable<int>(amount);
    map['converted_amount'] = Variable<int>(convertedAmount);
    map['original_currency_code'] = Variable<String>(originalCurrencyCode);
    map['converted_currency_code'] = Variable<String>(convertedCurrencyCode);
    map['exchange_rate_scaled'] = Variable<int>(exchangeRateScaled);
    map['timestamp'] = Variable<int>(timestamp);
    map['timezone_name'] = Variable<String>(timezoneName);
    map['timezone_offset_minutes'] = Variable<int>(timezoneOffsetMinutes);
    map['description'] = Variable<String>(description);
    if (!nullToAbsent || rawInputText != null) {
      map['raw_input_text'] = Variable<String>(rawInputText);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['is_note'] = Variable<int>(isNote);
    map['is_system_adjustment'] = Variable<int>(isSystemAdjustment);
    map['is_reversal'] = Variable<int>(isReversal);
    if (!nullToAbsent || reversalOfTransactionId != null) {
      map['reversal_of_transaction_id'] =
          Variable<String>(reversalOfTransactionId);
    }
    map['is_reversed'] = Variable<int>(isReversed);
    map['is_deleted'] = Variable<int>(isDeleted);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TransactionEntriesCompanion toCompanion(bool nullToAbsent) {
    return TransactionEntriesCompanion(
      id: Value(id),
      walletId: walletId == null && nullToAbsent
          ? const Value.absent()
          : Value(walletId),
      journalId: Value(journalId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      type: Value(type),
      amount: Value(amount),
      convertedAmount: Value(convertedAmount),
      originalCurrencyCode: Value(originalCurrencyCode),
      convertedCurrencyCode: Value(convertedCurrencyCode),
      exchangeRateScaled: Value(exchangeRateScaled),
      timestamp: Value(timestamp),
      timezoneName: Value(timezoneName),
      timezoneOffsetMinutes: Value(timezoneOffsetMinutes),
      description: Value(description),
      rawInputText: rawInputText == null && nullToAbsent
          ? const Value.absent()
          : Value(rawInputText),
      syncStatus: Value(syncStatus),
      isNote: Value(isNote),
      isSystemAdjustment: Value(isSystemAdjustment),
      isReversal: Value(isReversal),
      reversalOfTransactionId: reversalOfTransactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(reversalOfTransactionId),
      isReversed: Value(isReversed),
      isDeleted: Value(isDeleted),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory TransactionEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionEntry(
      id: serializer.fromJson<String>(json['id']),
      walletId: serializer.fromJson<String?>(json['walletId']),
      journalId: serializer.fromJson<String>(json['journalId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      type: serializer.fromJson<String>(json['type']),
      amount: serializer.fromJson<int>(json['amount']),
      convertedAmount: serializer.fromJson<int>(json['convertedAmount']),
      originalCurrencyCode:
          serializer.fromJson<String>(json['originalCurrencyCode']),
      convertedCurrencyCode:
          serializer.fromJson<String>(json['convertedCurrencyCode']),
      exchangeRateScaled: serializer.fromJson<int>(json['exchangeRateScaled']),
      timestamp: serializer.fromJson<int>(json['timestamp']),
      timezoneName: serializer.fromJson<String>(json['timezoneName']),
      timezoneOffsetMinutes:
          serializer.fromJson<int>(json['timezoneOffsetMinutes']),
      description: serializer.fromJson<String>(json['description']),
      rawInputText: serializer.fromJson<String?>(json['rawInputText']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      isNote: serializer.fromJson<int>(json['isNote']),
      isSystemAdjustment: serializer.fromJson<int>(json['isSystemAdjustment']),
      isReversal: serializer.fromJson<int>(json['isReversal']),
      reversalOfTransactionId:
          serializer.fromJson<String?>(json['reversalOfTransactionId']),
      isReversed: serializer.fromJson<int>(json['isReversed']),
      isDeleted: serializer.fromJson<int>(json['isDeleted']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'walletId': serializer.toJson<String?>(walletId),
      'journalId': serializer.toJson<String>(journalId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'type': serializer.toJson<String>(type),
      'amount': serializer.toJson<int>(amount),
      'convertedAmount': serializer.toJson<int>(convertedAmount),
      'originalCurrencyCode': serializer.toJson<String>(originalCurrencyCode),
      'convertedCurrencyCode': serializer.toJson<String>(convertedCurrencyCode),
      'exchangeRateScaled': serializer.toJson<int>(exchangeRateScaled),
      'timestamp': serializer.toJson<int>(timestamp),
      'timezoneName': serializer.toJson<String>(timezoneName),
      'timezoneOffsetMinutes': serializer.toJson<int>(timezoneOffsetMinutes),
      'description': serializer.toJson<String>(description),
      'rawInputText': serializer.toJson<String?>(rawInputText),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'isNote': serializer.toJson<int>(isNote),
      'isSystemAdjustment': serializer.toJson<int>(isSystemAdjustment),
      'isReversal': serializer.toJson<int>(isReversal),
      'reversalOfTransactionId':
          serializer.toJson<String?>(reversalOfTransactionId),
      'isReversed': serializer.toJson<int>(isReversed),
      'isDeleted': serializer.toJson<int>(isDeleted),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  TransactionEntry copyWith(
          {String? id,
          Value<String?> walletId = const Value.absent(),
          String? journalId,
          Value<String?> categoryId = const Value.absent(),
          String? type,
          int? amount,
          int? convertedAmount,
          String? originalCurrencyCode,
          String? convertedCurrencyCode,
          int? exchangeRateScaled,
          int? timestamp,
          String? timezoneName,
          int? timezoneOffsetMinutes,
          String? description,
          Value<String?> rawInputText = const Value.absent(),
          String? syncStatus,
          int? isNote,
          int? isSystemAdjustment,
          int? isReversal,
          Value<String?> reversalOfTransactionId = const Value.absent(),
          int? isReversed,
          int? isDeleted,
          Value<int?> deletedAt = const Value.absent(),
          int? createdAt,
          int? updatedAt}) =>
      TransactionEntry(
        id: id ?? this.id,
        walletId: walletId.present ? walletId.value : this.walletId,
        journalId: journalId ?? this.journalId,
        categoryId: categoryId.present ? categoryId.value : this.categoryId,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        convertedAmount: convertedAmount ?? this.convertedAmount,
        originalCurrencyCode: originalCurrencyCode ?? this.originalCurrencyCode,
        convertedCurrencyCode:
            convertedCurrencyCode ?? this.convertedCurrencyCode,
        exchangeRateScaled: exchangeRateScaled ?? this.exchangeRateScaled,
        timestamp: timestamp ?? this.timestamp,
        timezoneName: timezoneName ?? this.timezoneName,
        timezoneOffsetMinutes:
            timezoneOffsetMinutes ?? this.timezoneOffsetMinutes,
        description: description ?? this.description,
        rawInputText:
            rawInputText.present ? rawInputText.value : this.rawInputText,
        syncStatus: syncStatus ?? this.syncStatus,
        isNote: isNote ?? this.isNote,
        isSystemAdjustment: isSystemAdjustment ?? this.isSystemAdjustment,
        isReversal: isReversal ?? this.isReversal,
        reversalOfTransactionId: reversalOfTransactionId.present
            ? reversalOfTransactionId.value
            : this.reversalOfTransactionId,
        isReversed: isReversed ?? this.isReversed,
        isDeleted: isDeleted ?? this.isDeleted,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  TransactionEntry copyWithCompanion(TransactionEntriesCompanion data) {
    return TransactionEntry(
      id: data.id.present ? data.id.value : this.id,
      walletId: data.walletId.present ? data.walletId.value : this.walletId,
      journalId: data.journalId.present ? data.journalId.value : this.journalId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      type: data.type.present ? data.type.value : this.type,
      amount: data.amount.present ? data.amount.value : this.amount,
      convertedAmount: data.convertedAmount.present
          ? data.convertedAmount.value
          : this.convertedAmount,
      originalCurrencyCode: data.originalCurrencyCode.present
          ? data.originalCurrencyCode.value
          : this.originalCurrencyCode,
      convertedCurrencyCode: data.convertedCurrencyCode.present
          ? data.convertedCurrencyCode.value
          : this.convertedCurrencyCode,
      exchangeRateScaled: data.exchangeRateScaled.present
          ? data.exchangeRateScaled.value
          : this.exchangeRateScaled,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      timezoneName: data.timezoneName.present
          ? data.timezoneName.value
          : this.timezoneName,
      timezoneOffsetMinutes: data.timezoneOffsetMinutes.present
          ? data.timezoneOffsetMinutes.value
          : this.timezoneOffsetMinutes,
      description:
          data.description.present ? data.description.value : this.description,
      rawInputText: data.rawInputText.present
          ? data.rawInputText.value
          : this.rawInputText,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      isNote: data.isNote.present ? data.isNote.value : this.isNote,
      isSystemAdjustment: data.isSystemAdjustment.present
          ? data.isSystemAdjustment.value
          : this.isSystemAdjustment,
      isReversal:
          data.isReversal.present ? data.isReversal.value : this.isReversal,
      reversalOfTransactionId: data.reversalOfTransactionId.present
          ? data.reversalOfTransactionId.value
          : this.reversalOfTransactionId,
      isReversed:
          data.isReversed.present ? data.isReversed.value : this.isReversed,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionEntry(')
          ..write('id: $id, ')
          ..write('walletId: $walletId, ')
          ..write('journalId: $journalId, ')
          ..write('categoryId: $categoryId, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('convertedAmount: $convertedAmount, ')
          ..write('originalCurrencyCode: $originalCurrencyCode, ')
          ..write('convertedCurrencyCode: $convertedCurrencyCode, ')
          ..write('exchangeRateScaled: $exchangeRateScaled, ')
          ..write('timestamp: $timestamp, ')
          ..write('timezoneName: $timezoneName, ')
          ..write('timezoneOffsetMinutes: $timezoneOffsetMinutes, ')
          ..write('description: $description, ')
          ..write('rawInputText: $rawInputText, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('isNote: $isNote, ')
          ..write('isSystemAdjustment: $isSystemAdjustment, ')
          ..write('isReversal: $isReversal, ')
          ..write('reversalOfTransactionId: $reversalOfTransactionId, ')
          ..write('isReversed: $isReversed, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        walletId,
        journalId,
        categoryId,
        type,
        amount,
        convertedAmount,
        originalCurrencyCode,
        convertedCurrencyCode,
        exchangeRateScaled,
        timestamp,
        timezoneName,
        timezoneOffsetMinutes,
        description,
        rawInputText,
        syncStatus,
        isNote,
        isSystemAdjustment,
        isReversal,
        reversalOfTransactionId,
        isReversed,
        isDeleted,
        deletedAt,
        createdAt,
        updatedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionEntry &&
          other.id == this.id &&
          other.walletId == this.walletId &&
          other.journalId == this.journalId &&
          other.categoryId == this.categoryId &&
          other.type == this.type &&
          other.amount == this.amount &&
          other.convertedAmount == this.convertedAmount &&
          other.originalCurrencyCode == this.originalCurrencyCode &&
          other.convertedCurrencyCode == this.convertedCurrencyCode &&
          other.exchangeRateScaled == this.exchangeRateScaled &&
          other.timestamp == this.timestamp &&
          other.timezoneName == this.timezoneName &&
          other.timezoneOffsetMinutes == this.timezoneOffsetMinutes &&
          other.description == this.description &&
          other.rawInputText == this.rawInputText &&
          other.syncStatus == this.syncStatus &&
          other.isNote == this.isNote &&
          other.isSystemAdjustment == this.isSystemAdjustment &&
          other.isReversal == this.isReversal &&
          other.reversalOfTransactionId == this.reversalOfTransactionId &&
          other.isReversed == this.isReversed &&
          other.isDeleted == this.isDeleted &&
          other.deletedAt == this.deletedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TransactionEntriesCompanion extends UpdateCompanion<TransactionEntry> {
  final Value<String> id;
  final Value<String?> walletId;
  final Value<String> journalId;
  final Value<String?> categoryId;
  final Value<String> type;
  final Value<int> amount;
  final Value<int> convertedAmount;
  final Value<String> originalCurrencyCode;
  final Value<String> convertedCurrencyCode;
  final Value<int> exchangeRateScaled;
  final Value<int> timestamp;
  final Value<String> timezoneName;
  final Value<int> timezoneOffsetMinutes;
  final Value<String> description;
  final Value<String?> rawInputText;
  final Value<String> syncStatus;
  final Value<int> isNote;
  final Value<int> isSystemAdjustment;
  final Value<int> isReversal;
  final Value<String?> reversalOfTransactionId;
  final Value<int> isReversed;
  final Value<int> isDeleted;
  final Value<int?> deletedAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const TransactionEntriesCompanion({
    this.id = const Value.absent(),
    this.walletId = const Value.absent(),
    this.journalId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.type = const Value.absent(),
    this.amount = const Value.absent(),
    this.convertedAmount = const Value.absent(),
    this.originalCurrencyCode = const Value.absent(),
    this.convertedCurrencyCode = const Value.absent(),
    this.exchangeRateScaled = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.timezoneName = const Value.absent(),
    this.timezoneOffsetMinutes = const Value.absent(),
    this.description = const Value.absent(),
    this.rawInputText = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.isNote = const Value.absent(),
    this.isSystemAdjustment = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.reversalOfTransactionId = const Value.absent(),
    this.isReversed = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionEntriesCompanion.insert({
    required String id,
    this.walletId = const Value.absent(),
    required String journalId,
    this.categoryId = const Value.absent(),
    required String type,
    required int amount,
    required int convertedAmount,
    required String originalCurrencyCode,
    required String convertedCurrencyCode,
    required int exchangeRateScaled,
    required int timestamp,
    this.timezoneName = const Value.absent(),
    this.timezoneOffsetMinutes = const Value.absent(),
    this.description = const Value.absent(),
    this.rawInputText = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.isNote = const Value.absent(),
    this.isSystemAdjustment = const Value.absent(),
    this.isReversal = const Value.absent(),
    this.reversalOfTransactionId = const Value.absent(),
    this.isReversed = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        journalId = Value(journalId),
        type = Value(type),
        amount = Value(amount),
        convertedAmount = Value(convertedAmount),
        originalCurrencyCode = Value(originalCurrencyCode),
        convertedCurrencyCode = Value(convertedCurrencyCode),
        exchangeRateScaled = Value(exchangeRateScaled),
        timestamp = Value(timestamp),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<TransactionEntry> custom({
    Expression<String>? id,
    Expression<String>? walletId,
    Expression<String>? journalId,
    Expression<String>? categoryId,
    Expression<String>? type,
    Expression<int>? amount,
    Expression<int>? convertedAmount,
    Expression<String>? originalCurrencyCode,
    Expression<String>? convertedCurrencyCode,
    Expression<int>? exchangeRateScaled,
    Expression<int>? timestamp,
    Expression<String>? timezoneName,
    Expression<int>? timezoneOffsetMinutes,
    Expression<String>? description,
    Expression<String>? rawInputText,
    Expression<String>? syncStatus,
    Expression<int>? isNote,
    Expression<int>? isSystemAdjustment,
    Expression<int>? isReversal,
    Expression<String>? reversalOfTransactionId,
    Expression<int>? isReversed,
    Expression<int>? isDeleted,
    Expression<int>? deletedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (walletId != null) 'wallet_id': walletId,
      if (journalId != null) 'journal_id': journalId,
      if (categoryId != null) 'category_id': categoryId,
      if (type != null) 'type': type,
      if (amount != null) 'amount': amount,
      if (convertedAmount != null) 'converted_amount': convertedAmount,
      if (originalCurrencyCode != null)
        'original_currency_code': originalCurrencyCode,
      if (convertedCurrencyCode != null)
        'converted_currency_code': convertedCurrencyCode,
      if (exchangeRateScaled != null)
        'exchange_rate_scaled': exchangeRateScaled,
      if (timestamp != null) 'timestamp': timestamp,
      if (timezoneName != null) 'timezone_name': timezoneName,
      if (timezoneOffsetMinutes != null)
        'timezone_offset_minutes': timezoneOffsetMinutes,
      if (description != null) 'description': description,
      if (rawInputText != null) 'raw_input_text': rawInputText,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (isNote != null) 'is_note': isNote,
      if (isSystemAdjustment != null)
        'is_system_adjustment': isSystemAdjustment,
      if (isReversal != null) 'is_reversal': isReversal,
      if (reversalOfTransactionId != null)
        'reversal_of_transaction_id': reversalOfTransactionId,
      if (isReversed != null) 'is_reversed': isReversed,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionEntriesCompanion copyWith(
      {Value<String>? id,
      Value<String?>? walletId,
      Value<String>? journalId,
      Value<String?>? categoryId,
      Value<String>? type,
      Value<int>? amount,
      Value<int>? convertedAmount,
      Value<String>? originalCurrencyCode,
      Value<String>? convertedCurrencyCode,
      Value<int>? exchangeRateScaled,
      Value<int>? timestamp,
      Value<String>? timezoneName,
      Value<int>? timezoneOffsetMinutes,
      Value<String>? description,
      Value<String?>? rawInputText,
      Value<String>? syncStatus,
      Value<int>? isNote,
      Value<int>? isSystemAdjustment,
      Value<int>? isReversal,
      Value<String?>? reversalOfTransactionId,
      Value<int>? isReversed,
      Value<int>? isDeleted,
      Value<int?>? deletedAt,
      Value<int>? createdAt,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return TransactionEntriesCompanion(
      id: id ?? this.id,
      walletId: walletId ?? this.walletId,
      journalId: journalId ?? this.journalId,
      categoryId: categoryId ?? this.categoryId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      convertedAmount: convertedAmount ?? this.convertedAmount,
      originalCurrencyCode: originalCurrencyCode ?? this.originalCurrencyCode,
      convertedCurrencyCode:
          convertedCurrencyCode ?? this.convertedCurrencyCode,
      exchangeRateScaled: exchangeRateScaled ?? this.exchangeRateScaled,
      timestamp: timestamp ?? this.timestamp,
      timezoneName: timezoneName ?? this.timezoneName,
      timezoneOffsetMinutes:
          timezoneOffsetMinutes ?? this.timezoneOffsetMinutes,
      description: description ?? this.description,
      rawInputText: rawInputText ?? this.rawInputText,
      syncStatus: syncStatus ?? this.syncStatus,
      isNote: isNote ?? this.isNote,
      isSystemAdjustment: isSystemAdjustment ?? this.isSystemAdjustment,
      isReversal: isReversal ?? this.isReversal,
      reversalOfTransactionId:
          reversalOfTransactionId ?? this.reversalOfTransactionId,
      isReversed: isReversed ?? this.isReversed,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (walletId.present) {
      map['wallet_id'] = Variable<String>(walletId.value);
    }
    if (journalId.present) {
      map['journal_id'] = Variable<String>(journalId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (convertedAmount.present) {
      map['converted_amount'] = Variable<int>(convertedAmount.value);
    }
    if (originalCurrencyCode.present) {
      map['original_currency_code'] =
          Variable<String>(originalCurrencyCode.value);
    }
    if (convertedCurrencyCode.present) {
      map['converted_currency_code'] =
          Variable<String>(convertedCurrencyCode.value);
    }
    if (exchangeRateScaled.present) {
      map['exchange_rate_scaled'] = Variable<int>(exchangeRateScaled.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<int>(timestamp.value);
    }
    if (timezoneName.present) {
      map['timezone_name'] = Variable<String>(timezoneName.value);
    }
    if (timezoneOffsetMinutes.present) {
      map['timezone_offset_minutes'] =
          Variable<int>(timezoneOffsetMinutes.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (rawInputText.present) {
      map['raw_input_text'] = Variable<String>(rawInputText.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (isNote.present) {
      map['is_note'] = Variable<int>(isNote.value);
    }
    if (isSystemAdjustment.present) {
      map['is_system_adjustment'] = Variable<int>(isSystemAdjustment.value);
    }
    if (isReversal.present) {
      map['is_reversal'] = Variable<int>(isReversal.value);
    }
    if (reversalOfTransactionId.present) {
      map['reversal_of_transaction_id'] =
          Variable<String>(reversalOfTransactionId.value);
    }
    if (isReversed.present) {
      map['is_reversed'] = Variable<int>(isReversed.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<int>(isDeleted.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionEntriesCompanion(')
          ..write('id: $id, ')
          ..write('walletId: $walletId, ')
          ..write('journalId: $journalId, ')
          ..write('categoryId: $categoryId, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('convertedAmount: $convertedAmount, ')
          ..write('originalCurrencyCode: $originalCurrencyCode, ')
          ..write('convertedCurrencyCode: $convertedCurrencyCode, ')
          ..write('exchangeRateScaled: $exchangeRateScaled, ')
          ..write('timestamp: $timestamp, ')
          ..write('timezoneName: $timezoneName, ')
          ..write('timezoneOffsetMinutes: $timezoneOffsetMinutes, ')
          ..write('description: $description, ')
          ..write('rawInputText: $rawInputText, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('isNote: $isNote, ')
          ..write('isSystemAdjustment: $isSystemAdjustment, ')
          ..write('isReversal: $isReversal, ')
          ..write('reversalOfTransactionId: $reversalOfTransactionId, ')
          ..write('isReversed: $isReversed, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QuarantinedTransactionEntriesTable extends QuarantinedTransactionEntries
    with
        TableInfo<$QuarantinedTransactionEntriesTable,
            QuarantinedTransactionEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QuarantinedTransactionEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _legacyTransactionIdMeta =
      const VerificationMeta('legacyTransactionId');
  @override
  late final GeneratedColumn<String> legacyTransactionId =
      GeneratedColumn<String>('legacy_transaction_id', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _walletIdMeta =
      const VerificationMeta('walletId');
  @override
  late final GeneratedColumn<String> walletId = GeneratedColumn<String>(
      'wallet_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _journalIdMeta =
      const VerificationMeta('journalId');
  @override
  late final GeneratedColumn<String> journalId = GeneratedColumn<String>(
      'journal_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
      'amount', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _originalCurrencyCodeMeta =
      const VerificationMeta('originalCurrencyCode');
  @override
  late final GeneratedColumn<String> originalCurrencyCode =
      GeneratedColumn<String>('original_currency_code', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _rawInputTextMeta =
      const VerificationMeta('rawInputText');
  @override
  late final GeneratedColumn<String> rawInputText = GeneratedColumn<String>(
      'raw_input_text', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _quarantineReasonMeta =
      const VerificationMeta('quarantineReason');
  @override
  late final GeneratedColumn<String> quarantineReason = GeneratedColumn<String>(
      'quarantine_reason', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _quarantinedAtMeta =
      const VerificationMeta('quarantinedAt');
  @override
  late final GeneratedColumn<int> quarantinedAt = GeneratedColumn<int>(
      'quarantined_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('QUARANTINED'));
  static const VerificationMeta _resolvedTransactionIdMeta =
      const VerificationMeta('resolvedTransactionId');
  @override
  late final GeneratedColumn<String> resolvedTransactionId =
      GeneratedColumn<String>('resolved_transaction_id', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _resolvedByMeta =
      const VerificationMeta('resolvedBy');
  @override
  late final GeneratedColumn<String> resolvedBy = GeneratedColumn<String>(
      'resolved_by', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _resolvedAtMeta =
      const VerificationMeta('resolvedAt');
  @override
  late final GeneratedColumn<int> resolvedAt = GeneratedColumn<int>(
      'resolved_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _resolvedTimestampMeta =
      const VerificationMeta('resolvedTimestamp');
  @override
  late final GeneratedColumn<int> resolvedTimestamp = GeneratedColumn<int>(
      'resolved_timestamp', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _resolvedTimezoneNameMeta =
      const VerificationMeta('resolvedTimezoneName');
  @override
  late final GeneratedColumn<String> resolvedTimezoneName =
      GeneratedColumn<String>('resolved_timezone_name', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _resolvedTimezoneOffsetMinutesMeta =
      const VerificationMeta('resolvedTimezoneOffsetMinutes');
  @override
  late final GeneratedColumn<int> resolvedTimezoneOffsetMinutes =
      GeneratedColumn<int>(
          'resolved_timezone_offset_minutes', aliasedName, true,
          type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _resolvedConvertedAmountMeta =
      const VerificationMeta('resolvedConvertedAmount');
  @override
  late final GeneratedColumn<int> resolvedConvertedAmount =
      GeneratedColumn<int>('resolved_converted_amount', aliasedName, true,
          type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _resolvedExchangeRateScaledMeta =
      const VerificationMeta('resolvedExchangeRateScaled');
  @override
  late final GeneratedColumn<int> resolvedExchangeRateScaled =
      GeneratedColumn<int>('resolved_exchange_rate_scaled', aliasedName, true,
          type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        legacyTransactionId,
        walletId,
        journalId,
        categoryId,
        type,
        amount,
        originalCurrencyCode,
        description,
        rawInputText,
        quarantineReason,
        quarantinedAt,
        status,
        resolvedTransactionId,
        resolvedBy,
        resolvedAt,
        resolvedTimestamp,
        resolvedTimezoneName,
        resolvedTimezoneOffsetMinutes,
        resolvedConvertedAmount,
        resolvedExchangeRateScaled
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quarantined_transactions';
  @override
  VerificationContext validateIntegrity(
      Insertable<QuarantinedTransactionEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('legacy_transaction_id')) {
      context.handle(
          _legacyTransactionIdMeta,
          legacyTransactionId.isAcceptableOrUnknown(
              data['legacy_transaction_id']!, _legacyTransactionIdMeta));
    } else if (isInserting) {
      context.missing(_legacyTransactionIdMeta);
    }
    if (data.containsKey('wallet_id')) {
      context.handle(_walletIdMeta,
          walletId.isAcceptableOrUnknown(data['wallet_id']!, _walletIdMeta));
    }
    if (data.containsKey('journal_id')) {
      context.handle(_journalIdMeta,
          journalId.isAcceptableOrUnknown(data['journal_id']!, _journalIdMeta));
    } else if (isInserting) {
      context.missing(_journalIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('original_currency_code')) {
      context.handle(
          _originalCurrencyCodeMeta,
          originalCurrencyCode.isAcceptableOrUnknown(
              data['original_currency_code']!, _originalCurrencyCodeMeta));
    } else if (isInserting) {
      context.missing(_originalCurrencyCodeMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('raw_input_text')) {
      context.handle(
          _rawInputTextMeta,
          rawInputText.isAcceptableOrUnknown(
              data['raw_input_text']!, _rawInputTextMeta));
    }
    if (data.containsKey('quarantine_reason')) {
      context.handle(
          _quarantineReasonMeta,
          quarantineReason.isAcceptableOrUnknown(
              data['quarantine_reason']!, _quarantineReasonMeta));
    } else if (isInserting) {
      context.missing(_quarantineReasonMeta);
    }
    if (data.containsKey('quarantined_at')) {
      context.handle(
          _quarantinedAtMeta,
          quarantinedAt.isAcceptableOrUnknown(
              data['quarantined_at']!, _quarantinedAtMeta));
    } else if (isInserting) {
      context.missing(_quarantinedAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('resolved_transaction_id')) {
      context.handle(
          _resolvedTransactionIdMeta,
          resolvedTransactionId.isAcceptableOrUnknown(
              data['resolved_transaction_id']!, _resolvedTransactionIdMeta));
    }
    if (data.containsKey('resolved_by')) {
      context.handle(
          _resolvedByMeta,
          resolvedBy.isAcceptableOrUnknown(
              data['resolved_by']!, _resolvedByMeta));
    }
    if (data.containsKey('resolved_at')) {
      context.handle(
          _resolvedAtMeta,
          resolvedAt.isAcceptableOrUnknown(
              data['resolved_at']!, _resolvedAtMeta));
    }
    if (data.containsKey('resolved_timestamp')) {
      context.handle(
          _resolvedTimestampMeta,
          resolvedTimestamp.isAcceptableOrUnknown(
              data['resolved_timestamp']!, _resolvedTimestampMeta));
    }
    if (data.containsKey('resolved_timezone_name')) {
      context.handle(
          _resolvedTimezoneNameMeta,
          resolvedTimezoneName.isAcceptableOrUnknown(
              data['resolved_timezone_name']!, _resolvedTimezoneNameMeta));
    }
    if (data.containsKey('resolved_timezone_offset_minutes')) {
      context.handle(
          _resolvedTimezoneOffsetMinutesMeta,
          resolvedTimezoneOffsetMinutes.isAcceptableOrUnknown(
              data['resolved_timezone_offset_minutes']!,
              _resolvedTimezoneOffsetMinutesMeta));
    }
    if (data.containsKey('resolved_converted_amount')) {
      context.handle(
          _resolvedConvertedAmountMeta,
          resolvedConvertedAmount.isAcceptableOrUnknown(
              data['resolved_converted_amount']!,
              _resolvedConvertedAmountMeta));
    }
    if (data.containsKey('resolved_exchange_rate_scaled')) {
      context.handle(
          _resolvedExchangeRateScaledMeta,
          resolvedExchangeRateScaled.isAcceptableOrUnknown(
              data['resolved_exchange_rate_scaled']!,
              _resolvedExchangeRateScaledMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  QuarantinedTransactionEntry map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QuarantinedTransactionEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      legacyTransactionId: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}legacy_transaction_id'])!,
      walletId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}wallet_id']),
      journalId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}journal_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id']),
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount'])!,
      originalCurrencyCode: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}original_currency_code'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description'])!,
      rawInputText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}raw_input_text']),
      quarantineReason: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}quarantine_reason'])!,
      quarantinedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}quarantined_at'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      resolvedTransactionId: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}resolved_transaction_id']),
      resolvedBy: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}resolved_by']),
      resolvedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}resolved_at']),
      resolvedTimestamp: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}resolved_timestamp']),
      resolvedTimezoneName: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}resolved_timezone_name']),
      resolvedTimezoneOffsetMinutes: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}resolved_timezone_offset_minutes']),
      resolvedConvertedAmount: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}resolved_converted_amount']),
      resolvedExchangeRateScaled: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}resolved_exchange_rate_scaled']),
    );
  }

  @override
  $QuarantinedTransactionEntriesTable createAlias(String alias) {
    return $QuarantinedTransactionEntriesTable(attachedDatabase, alias);
  }
}

class QuarantinedTransactionEntry extends DataClass
    implements Insertable<QuarantinedTransactionEntry> {
  final String id;
  final String legacyTransactionId;
  final String? walletId;
  final String journalId;
  final String? categoryId;
  final String type;
  final int amount;
  final String originalCurrencyCode;
  final String description;
  final String? rawInputText;
  final String quarantineReason;
  final int quarantinedAt;
  final String status;
  final String? resolvedTransactionId;
  final String? resolvedBy;
  final int? resolvedAt;
  final int? resolvedTimestamp;
  final String? resolvedTimezoneName;
  final int? resolvedTimezoneOffsetMinutes;
  final int? resolvedConvertedAmount;
  final int? resolvedExchangeRateScaled;
  const QuarantinedTransactionEntry(
      {required this.id,
      required this.legacyTransactionId,
      this.walletId,
      required this.journalId,
      this.categoryId,
      required this.type,
      required this.amount,
      required this.originalCurrencyCode,
      required this.description,
      this.rawInputText,
      required this.quarantineReason,
      required this.quarantinedAt,
      required this.status,
      this.resolvedTransactionId,
      this.resolvedBy,
      this.resolvedAt,
      this.resolvedTimestamp,
      this.resolvedTimezoneName,
      this.resolvedTimezoneOffsetMinutes,
      this.resolvedConvertedAmount,
      this.resolvedExchangeRateScaled});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['legacy_transaction_id'] = Variable<String>(legacyTransactionId);
    if (!nullToAbsent || walletId != null) {
      map['wallet_id'] = Variable<String>(walletId);
    }
    map['journal_id'] = Variable<String>(journalId);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['type'] = Variable<String>(type);
    map['amount'] = Variable<int>(amount);
    map['original_currency_code'] = Variable<String>(originalCurrencyCode);
    map['description'] = Variable<String>(description);
    if (!nullToAbsent || rawInputText != null) {
      map['raw_input_text'] = Variable<String>(rawInputText);
    }
    map['quarantine_reason'] = Variable<String>(quarantineReason);
    map['quarantined_at'] = Variable<int>(quarantinedAt);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || resolvedTransactionId != null) {
      map['resolved_transaction_id'] = Variable<String>(resolvedTransactionId);
    }
    if (!nullToAbsent || resolvedBy != null) {
      map['resolved_by'] = Variable<String>(resolvedBy);
    }
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<int>(resolvedAt);
    }
    if (!nullToAbsent || resolvedTimestamp != null) {
      map['resolved_timestamp'] = Variable<int>(resolvedTimestamp);
    }
    if (!nullToAbsent || resolvedTimezoneName != null) {
      map['resolved_timezone_name'] = Variable<String>(resolvedTimezoneName);
    }
    if (!nullToAbsent || resolvedTimezoneOffsetMinutes != null) {
      map['resolved_timezone_offset_minutes'] =
          Variable<int>(resolvedTimezoneOffsetMinutes);
    }
    if (!nullToAbsent || resolvedConvertedAmount != null) {
      map['resolved_converted_amount'] = Variable<int>(resolvedConvertedAmount);
    }
    if (!nullToAbsent || resolvedExchangeRateScaled != null) {
      map['resolved_exchange_rate_scaled'] =
          Variable<int>(resolvedExchangeRateScaled);
    }
    return map;
  }

  QuarantinedTransactionEntriesCompanion toCompanion(bool nullToAbsent) {
    return QuarantinedTransactionEntriesCompanion(
      id: Value(id),
      legacyTransactionId: Value(legacyTransactionId),
      walletId: walletId == null && nullToAbsent
          ? const Value.absent()
          : Value(walletId),
      journalId: Value(journalId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      type: Value(type),
      amount: Value(amount),
      originalCurrencyCode: Value(originalCurrencyCode),
      description: Value(description),
      rawInputText: rawInputText == null && nullToAbsent
          ? const Value.absent()
          : Value(rawInputText),
      quarantineReason: Value(quarantineReason),
      quarantinedAt: Value(quarantinedAt),
      status: Value(status),
      resolvedTransactionId: resolvedTransactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedTransactionId),
      resolvedBy: resolvedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedBy),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
      resolvedTimestamp: resolvedTimestamp == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedTimestamp),
      resolvedTimezoneName: resolvedTimezoneName == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedTimezoneName),
      resolvedTimezoneOffsetMinutes:
          resolvedTimezoneOffsetMinutes == null && nullToAbsent
              ? const Value.absent()
              : Value(resolvedTimezoneOffsetMinutes),
      resolvedConvertedAmount: resolvedConvertedAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedConvertedAmount),
      resolvedExchangeRateScaled:
          resolvedExchangeRateScaled == null && nullToAbsent
              ? const Value.absent()
              : Value(resolvedExchangeRateScaled),
    );
  }

  factory QuarantinedTransactionEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QuarantinedTransactionEntry(
      id: serializer.fromJson<String>(json['id']),
      legacyTransactionId:
          serializer.fromJson<String>(json['legacyTransactionId']),
      walletId: serializer.fromJson<String?>(json['walletId']),
      journalId: serializer.fromJson<String>(json['journalId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      type: serializer.fromJson<String>(json['type']),
      amount: serializer.fromJson<int>(json['amount']),
      originalCurrencyCode:
          serializer.fromJson<String>(json['originalCurrencyCode']),
      description: serializer.fromJson<String>(json['description']),
      rawInputText: serializer.fromJson<String?>(json['rawInputText']),
      quarantineReason: serializer.fromJson<String>(json['quarantineReason']),
      quarantinedAt: serializer.fromJson<int>(json['quarantinedAt']),
      status: serializer.fromJson<String>(json['status']),
      resolvedTransactionId:
          serializer.fromJson<String?>(json['resolvedTransactionId']),
      resolvedBy: serializer.fromJson<String?>(json['resolvedBy']),
      resolvedAt: serializer.fromJson<int?>(json['resolvedAt']),
      resolvedTimestamp: serializer.fromJson<int?>(json['resolvedTimestamp']),
      resolvedTimezoneName:
          serializer.fromJson<String?>(json['resolvedTimezoneName']),
      resolvedTimezoneOffsetMinutes:
          serializer.fromJson<int?>(json['resolvedTimezoneOffsetMinutes']),
      resolvedConvertedAmount:
          serializer.fromJson<int?>(json['resolvedConvertedAmount']),
      resolvedExchangeRateScaled:
          serializer.fromJson<int?>(json['resolvedExchangeRateScaled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'legacyTransactionId': serializer.toJson<String>(legacyTransactionId),
      'walletId': serializer.toJson<String?>(walletId),
      'journalId': serializer.toJson<String>(journalId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'type': serializer.toJson<String>(type),
      'amount': serializer.toJson<int>(amount),
      'originalCurrencyCode': serializer.toJson<String>(originalCurrencyCode),
      'description': serializer.toJson<String>(description),
      'rawInputText': serializer.toJson<String?>(rawInputText),
      'quarantineReason': serializer.toJson<String>(quarantineReason),
      'quarantinedAt': serializer.toJson<int>(quarantinedAt),
      'status': serializer.toJson<String>(status),
      'resolvedTransactionId':
          serializer.toJson<String?>(resolvedTransactionId),
      'resolvedBy': serializer.toJson<String?>(resolvedBy),
      'resolvedAt': serializer.toJson<int?>(resolvedAt),
      'resolvedTimestamp': serializer.toJson<int?>(resolvedTimestamp),
      'resolvedTimezoneName': serializer.toJson<String?>(resolvedTimezoneName),
      'resolvedTimezoneOffsetMinutes':
          serializer.toJson<int?>(resolvedTimezoneOffsetMinutes),
      'resolvedConvertedAmount':
          serializer.toJson<int?>(resolvedConvertedAmount),
      'resolvedExchangeRateScaled':
          serializer.toJson<int?>(resolvedExchangeRateScaled),
    };
  }

  QuarantinedTransactionEntry copyWith(
          {String? id,
          String? legacyTransactionId,
          Value<String?> walletId = const Value.absent(),
          String? journalId,
          Value<String?> categoryId = const Value.absent(),
          String? type,
          int? amount,
          String? originalCurrencyCode,
          String? description,
          Value<String?> rawInputText = const Value.absent(),
          String? quarantineReason,
          int? quarantinedAt,
          String? status,
          Value<String?> resolvedTransactionId = const Value.absent(),
          Value<String?> resolvedBy = const Value.absent(),
          Value<int?> resolvedAt = const Value.absent(),
          Value<int?> resolvedTimestamp = const Value.absent(),
          Value<String?> resolvedTimezoneName = const Value.absent(),
          Value<int?> resolvedTimezoneOffsetMinutes = const Value.absent(),
          Value<int?> resolvedConvertedAmount = const Value.absent(),
          Value<int?> resolvedExchangeRateScaled = const Value.absent()}) =>
      QuarantinedTransactionEntry(
        id: id ?? this.id,
        legacyTransactionId: legacyTransactionId ?? this.legacyTransactionId,
        walletId: walletId.present ? walletId.value : this.walletId,
        journalId: journalId ?? this.journalId,
        categoryId: categoryId.present ? categoryId.value : this.categoryId,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        originalCurrencyCode: originalCurrencyCode ?? this.originalCurrencyCode,
        description: description ?? this.description,
        rawInputText:
            rawInputText.present ? rawInputText.value : this.rawInputText,
        quarantineReason: quarantineReason ?? this.quarantineReason,
        quarantinedAt: quarantinedAt ?? this.quarantinedAt,
        status: status ?? this.status,
        resolvedTransactionId: resolvedTransactionId.present
            ? resolvedTransactionId.value
            : this.resolvedTransactionId,
        resolvedBy: resolvedBy.present ? resolvedBy.value : this.resolvedBy,
        resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
        resolvedTimestamp: resolvedTimestamp.present
            ? resolvedTimestamp.value
            : this.resolvedTimestamp,
        resolvedTimezoneName: resolvedTimezoneName.present
            ? resolvedTimezoneName.value
            : this.resolvedTimezoneName,
        resolvedTimezoneOffsetMinutes: resolvedTimezoneOffsetMinutes.present
            ? resolvedTimezoneOffsetMinutes.value
            : this.resolvedTimezoneOffsetMinutes,
        resolvedConvertedAmount: resolvedConvertedAmount.present
            ? resolvedConvertedAmount.value
            : this.resolvedConvertedAmount,
        resolvedExchangeRateScaled: resolvedExchangeRateScaled.present
            ? resolvedExchangeRateScaled.value
            : this.resolvedExchangeRateScaled,
      );
  QuarantinedTransactionEntry copyWithCompanion(
      QuarantinedTransactionEntriesCompanion data) {
    return QuarantinedTransactionEntry(
      id: data.id.present ? data.id.value : this.id,
      legacyTransactionId: data.legacyTransactionId.present
          ? data.legacyTransactionId.value
          : this.legacyTransactionId,
      walletId: data.walletId.present ? data.walletId.value : this.walletId,
      journalId: data.journalId.present ? data.journalId.value : this.journalId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      type: data.type.present ? data.type.value : this.type,
      amount: data.amount.present ? data.amount.value : this.amount,
      originalCurrencyCode: data.originalCurrencyCode.present
          ? data.originalCurrencyCode.value
          : this.originalCurrencyCode,
      description:
          data.description.present ? data.description.value : this.description,
      rawInputText: data.rawInputText.present
          ? data.rawInputText.value
          : this.rawInputText,
      quarantineReason: data.quarantineReason.present
          ? data.quarantineReason.value
          : this.quarantineReason,
      quarantinedAt: data.quarantinedAt.present
          ? data.quarantinedAt.value
          : this.quarantinedAt,
      status: data.status.present ? data.status.value : this.status,
      resolvedTransactionId: data.resolvedTransactionId.present
          ? data.resolvedTransactionId.value
          : this.resolvedTransactionId,
      resolvedBy:
          data.resolvedBy.present ? data.resolvedBy.value : this.resolvedBy,
      resolvedAt:
          data.resolvedAt.present ? data.resolvedAt.value : this.resolvedAt,
      resolvedTimestamp: data.resolvedTimestamp.present
          ? data.resolvedTimestamp.value
          : this.resolvedTimestamp,
      resolvedTimezoneName: data.resolvedTimezoneName.present
          ? data.resolvedTimezoneName.value
          : this.resolvedTimezoneName,
      resolvedTimezoneOffsetMinutes: data.resolvedTimezoneOffsetMinutes.present
          ? data.resolvedTimezoneOffsetMinutes.value
          : this.resolvedTimezoneOffsetMinutes,
      resolvedConvertedAmount: data.resolvedConvertedAmount.present
          ? data.resolvedConvertedAmount.value
          : this.resolvedConvertedAmount,
      resolvedExchangeRateScaled: data.resolvedExchangeRateScaled.present
          ? data.resolvedExchangeRateScaled.value
          : this.resolvedExchangeRateScaled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QuarantinedTransactionEntry(')
          ..write('id: $id, ')
          ..write('legacyTransactionId: $legacyTransactionId, ')
          ..write('walletId: $walletId, ')
          ..write('journalId: $journalId, ')
          ..write('categoryId: $categoryId, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('originalCurrencyCode: $originalCurrencyCode, ')
          ..write('description: $description, ')
          ..write('rawInputText: $rawInputText, ')
          ..write('quarantineReason: $quarantineReason, ')
          ..write('quarantinedAt: $quarantinedAt, ')
          ..write('status: $status, ')
          ..write('resolvedTransactionId: $resolvedTransactionId, ')
          ..write('resolvedBy: $resolvedBy, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('resolvedTimestamp: $resolvedTimestamp, ')
          ..write('resolvedTimezoneName: $resolvedTimezoneName, ')
          ..write(
              'resolvedTimezoneOffsetMinutes: $resolvedTimezoneOffsetMinutes, ')
          ..write('resolvedConvertedAmount: $resolvedConvertedAmount, ')
          ..write('resolvedExchangeRateScaled: $resolvedExchangeRateScaled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        legacyTransactionId,
        walletId,
        journalId,
        categoryId,
        type,
        amount,
        originalCurrencyCode,
        description,
        rawInputText,
        quarantineReason,
        quarantinedAt,
        status,
        resolvedTransactionId,
        resolvedBy,
        resolvedAt,
        resolvedTimestamp,
        resolvedTimezoneName,
        resolvedTimezoneOffsetMinutes,
        resolvedConvertedAmount,
        resolvedExchangeRateScaled
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QuarantinedTransactionEntry &&
          other.id == this.id &&
          other.legacyTransactionId == this.legacyTransactionId &&
          other.walletId == this.walletId &&
          other.journalId == this.journalId &&
          other.categoryId == this.categoryId &&
          other.type == this.type &&
          other.amount == this.amount &&
          other.originalCurrencyCode == this.originalCurrencyCode &&
          other.description == this.description &&
          other.rawInputText == this.rawInputText &&
          other.quarantineReason == this.quarantineReason &&
          other.quarantinedAt == this.quarantinedAt &&
          other.status == this.status &&
          other.resolvedTransactionId == this.resolvedTransactionId &&
          other.resolvedBy == this.resolvedBy &&
          other.resolvedAt == this.resolvedAt &&
          other.resolvedTimestamp == this.resolvedTimestamp &&
          other.resolvedTimezoneName == this.resolvedTimezoneName &&
          other.resolvedTimezoneOffsetMinutes ==
              this.resolvedTimezoneOffsetMinutes &&
          other.resolvedConvertedAmount == this.resolvedConvertedAmount &&
          other.resolvedExchangeRateScaled == this.resolvedExchangeRateScaled);
}

class QuarantinedTransactionEntriesCompanion
    extends UpdateCompanion<QuarantinedTransactionEntry> {
  final Value<String> id;
  final Value<String> legacyTransactionId;
  final Value<String?> walletId;
  final Value<String> journalId;
  final Value<String?> categoryId;
  final Value<String> type;
  final Value<int> amount;
  final Value<String> originalCurrencyCode;
  final Value<String> description;
  final Value<String?> rawInputText;
  final Value<String> quarantineReason;
  final Value<int> quarantinedAt;
  final Value<String> status;
  final Value<String?> resolvedTransactionId;
  final Value<String?> resolvedBy;
  final Value<int?> resolvedAt;
  final Value<int?> resolvedTimestamp;
  final Value<String?> resolvedTimezoneName;
  final Value<int?> resolvedTimezoneOffsetMinutes;
  final Value<int?> resolvedConvertedAmount;
  final Value<int?> resolvedExchangeRateScaled;
  final Value<int> rowid;
  const QuarantinedTransactionEntriesCompanion({
    this.id = const Value.absent(),
    this.legacyTransactionId = const Value.absent(),
    this.walletId = const Value.absent(),
    this.journalId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.type = const Value.absent(),
    this.amount = const Value.absent(),
    this.originalCurrencyCode = const Value.absent(),
    this.description = const Value.absent(),
    this.rawInputText = const Value.absent(),
    this.quarantineReason = const Value.absent(),
    this.quarantinedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.resolvedTransactionId = const Value.absent(),
    this.resolvedBy = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.resolvedTimestamp = const Value.absent(),
    this.resolvedTimezoneName = const Value.absent(),
    this.resolvedTimezoneOffsetMinutes = const Value.absent(),
    this.resolvedConvertedAmount = const Value.absent(),
    this.resolvedExchangeRateScaled = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QuarantinedTransactionEntriesCompanion.insert({
    required String id,
    required String legacyTransactionId,
    this.walletId = const Value.absent(),
    required String journalId,
    this.categoryId = const Value.absent(),
    required String type,
    required int amount,
    required String originalCurrencyCode,
    this.description = const Value.absent(),
    this.rawInputText = const Value.absent(),
    required String quarantineReason,
    required int quarantinedAt,
    this.status = const Value.absent(),
    this.resolvedTransactionId = const Value.absent(),
    this.resolvedBy = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.resolvedTimestamp = const Value.absent(),
    this.resolvedTimezoneName = const Value.absent(),
    this.resolvedTimezoneOffsetMinutes = const Value.absent(),
    this.resolvedConvertedAmount = const Value.absent(),
    this.resolvedExchangeRateScaled = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        legacyTransactionId = Value(legacyTransactionId),
        journalId = Value(journalId),
        type = Value(type),
        amount = Value(amount),
        originalCurrencyCode = Value(originalCurrencyCode),
        quarantineReason = Value(quarantineReason),
        quarantinedAt = Value(quarantinedAt);
  static Insertable<QuarantinedTransactionEntry> custom({
    Expression<String>? id,
    Expression<String>? legacyTransactionId,
    Expression<String>? walletId,
    Expression<String>? journalId,
    Expression<String>? categoryId,
    Expression<String>? type,
    Expression<int>? amount,
    Expression<String>? originalCurrencyCode,
    Expression<String>? description,
    Expression<String>? rawInputText,
    Expression<String>? quarantineReason,
    Expression<int>? quarantinedAt,
    Expression<String>? status,
    Expression<String>? resolvedTransactionId,
    Expression<String>? resolvedBy,
    Expression<int>? resolvedAt,
    Expression<int>? resolvedTimestamp,
    Expression<String>? resolvedTimezoneName,
    Expression<int>? resolvedTimezoneOffsetMinutes,
    Expression<int>? resolvedConvertedAmount,
    Expression<int>? resolvedExchangeRateScaled,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (legacyTransactionId != null)
        'legacy_transaction_id': legacyTransactionId,
      if (walletId != null) 'wallet_id': walletId,
      if (journalId != null) 'journal_id': journalId,
      if (categoryId != null) 'category_id': categoryId,
      if (type != null) 'type': type,
      if (amount != null) 'amount': amount,
      if (originalCurrencyCode != null)
        'original_currency_code': originalCurrencyCode,
      if (description != null) 'description': description,
      if (rawInputText != null) 'raw_input_text': rawInputText,
      if (quarantineReason != null) 'quarantine_reason': quarantineReason,
      if (quarantinedAt != null) 'quarantined_at': quarantinedAt,
      if (status != null) 'status': status,
      if (resolvedTransactionId != null)
        'resolved_transaction_id': resolvedTransactionId,
      if (resolvedBy != null) 'resolved_by': resolvedBy,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
      if (resolvedTimestamp != null) 'resolved_timestamp': resolvedTimestamp,
      if (resolvedTimezoneName != null)
        'resolved_timezone_name': resolvedTimezoneName,
      if (resolvedTimezoneOffsetMinutes != null)
        'resolved_timezone_offset_minutes': resolvedTimezoneOffsetMinutes,
      if (resolvedConvertedAmount != null)
        'resolved_converted_amount': resolvedConvertedAmount,
      if (resolvedExchangeRateScaled != null)
        'resolved_exchange_rate_scaled': resolvedExchangeRateScaled,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QuarantinedTransactionEntriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? legacyTransactionId,
      Value<String?>? walletId,
      Value<String>? journalId,
      Value<String?>? categoryId,
      Value<String>? type,
      Value<int>? amount,
      Value<String>? originalCurrencyCode,
      Value<String>? description,
      Value<String?>? rawInputText,
      Value<String>? quarantineReason,
      Value<int>? quarantinedAt,
      Value<String>? status,
      Value<String?>? resolvedTransactionId,
      Value<String?>? resolvedBy,
      Value<int?>? resolvedAt,
      Value<int?>? resolvedTimestamp,
      Value<String?>? resolvedTimezoneName,
      Value<int?>? resolvedTimezoneOffsetMinutes,
      Value<int?>? resolvedConvertedAmount,
      Value<int?>? resolvedExchangeRateScaled,
      Value<int>? rowid}) {
    return QuarantinedTransactionEntriesCompanion(
      id: id ?? this.id,
      legacyTransactionId: legacyTransactionId ?? this.legacyTransactionId,
      walletId: walletId ?? this.walletId,
      journalId: journalId ?? this.journalId,
      categoryId: categoryId ?? this.categoryId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      originalCurrencyCode: originalCurrencyCode ?? this.originalCurrencyCode,
      description: description ?? this.description,
      rawInputText: rawInputText ?? this.rawInputText,
      quarantineReason: quarantineReason ?? this.quarantineReason,
      quarantinedAt: quarantinedAt ?? this.quarantinedAt,
      status: status ?? this.status,
      resolvedTransactionId:
          resolvedTransactionId ?? this.resolvedTransactionId,
      resolvedBy: resolvedBy ?? this.resolvedBy,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolvedTimestamp: resolvedTimestamp ?? this.resolvedTimestamp,
      resolvedTimezoneName: resolvedTimezoneName ?? this.resolvedTimezoneName,
      resolvedTimezoneOffsetMinutes:
          resolvedTimezoneOffsetMinutes ?? this.resolvedTimezoneOffsetMinutes,
      resolvedConvertedAmount:
          resolvedConvertedAmount ?? this.resolvedConvertedAmount,
      resolvedExchangeRateScaled:
          resolvedExchangeRateScaled ?? this.resolvedExchangeRateScaled,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (legacyTransactionId.present) {
      map['legacy_transaction_id'] =
          Variable<String>(legacyTransactionId.value);
    }
    if (walletId.present) {
      map['wallet_id'] = Variable<String>(walletId.value);
    }
    if (journalId.present) {
      map['journal_id'] = Variable<String>(journalId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (originalCurrencyCode.present) {
      map['original_currency_code'] =
          Variable<String>(originalCurrencyCode.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (rawInputText.present) {
      map['raw_input_text'] = Variable<String>(rawInputText.value);
    }
    if (quarantineReason.present) {
      map['quarantine_reason'] = Variable<String>(quarantineReason.value);
    }
    if (quarantinedAt.present) {
      map['quarantined_at'] = Variable<int>(quarantinedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (resolvedTransactionId.present) {
      map['resolved_transaction_id'] =
          Variable<String>(resolvedTransactionId.value);
    }
    if (resolvedBy.present) {
      map['resolved_by'] = Variable<String>(resolvedBy.value);
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<int>(resolvedAt.value);
    }
    if (resolvedTimestamp.present) {
      map['resolved_timestamp'] = Variable<int>(resolvedTimestamp.value);
    }
    if (resolvedTimezoneName.present) {
      map['resolved_timezone_name'] =
          Variable<String>(resolvedTimezoneName.value);
    }
    if (resolvedTimezoneOffsetMinutes.present) {
      map['resolved_timezone_offset_minutes'] =
          Variable<int>(resolvedTimezoneOffsetMinutes.value);
    }
    if (resolvedConvertedAmount.present) {
      map['resolved_converted_amount'] =
          Variable<int>(resolvedConvertedAmount.value);
    }
    if (resolvedExchangeRateScaled.present) {
      map['resolved_exchange_rate_scaled'] =
          Variable<int>(resolvedExchangeRateScaled.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QuarantinedTransactionEntriesCompanion(')
          ..write('id: $id, ')
          ..write('legacyTransactionId: $legacyTransactionId, ')
          ..write('walletId: $walletId, ')
          ..write('journalId: $journalId, ')
          ..write('categoryId: $categoryId, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('originalCurrencyCode: $originalCurrencyCode, ')
          ..write('description: $description, ')
          ..write('rawInputText: $rawInputText, ')
          ..write('quarantineReason: $quarantineReason, ')
          ..write('quarantinedAt: $quarantinedAt, ')
          ..write('status: $status, ')
          ..write('resolvedTransactionId: $resolvedTransactionId, ')
          ..write('resolvedBy: $resolvedBy, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('resolvedTimestamp: $resolvedTimestamp, ')
          ..write('resolvedTimezoneName: $resolvedTimezoneName, ')
          ..write(
              'resolvedTimezoneOffsetMinutes: $resolvedTimezoneOffsetMinutes, ')
          ..write('resolvedConvertedAmount: $resolvedConvertedAmount, ')
          ..write('resolvedExchangeRateScaled: $resolvedExchangeRateScaled, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AuditEventEntriesTable extends AuditEventEntries
    with TableInfo<$AuditEventEntriesTable, AuditEventEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AuditEventEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _entityTypeMeta =
      const VerificationMeta('entityType');
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
      'entity_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _entityIdMeta =
      const VerificationMeta('entityId');
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
      'entity_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
      'action', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _transactionIdMeta =
      const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
      'transaction_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _walletIdMeta =
      const VerificationMeta('walletId');
  @override
  late final GeneratedColumn<String> walletId = GeneratedColumn<String>(
      'wallet_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _journalIdMeta =
      const VerificationMeta('journalId');
  @override
  late final GeneratedColumn<String> journalId = GeneratedColumn<String>(
      'journal_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _quarantineIdMeta =
      const VerificationMeta('quarantineId');
  @override
  late final GeneratedColumn<String> quarantineId = GeneratedColumn<String>(
      'quarantine_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _exchangeRateIdMeta =
      const VerificationMeta('exchangeRateId');
  @override
  late final GeneratedColumn<String> exchangeRateId = GeneratedColumn<String>(
      'exchange_rate_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _payloadJsonMeta =
      const VerificationMeta('payloadJson');
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
      'payload_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        entityType,
        entityId,
        action,
        transactionId,
        walletId,
        journalId,
        quarantineId,
        categoryId,
        exchangeRateId,
        payloadJson,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audit_events';
  @override
  VerificationContext validateIntegrity(Insertable<AuditEventEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
          _entityTypeMeta,
          entityType.isAcceptableOrUnknown(
              data['entity_type']!, _entityTypeMeta));
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(_entityIdMeta,
          entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta));
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('action')) {
      context.handle(_actionMeta,
          action.isAcceptableOrUnknown(data['action']!, _actionMeta));
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
          _transactionIdMeta,
          transactionId.isAcceptableOrUnknown(
              data['transaction_id']!, _transactionIdMeta));
    }
    if (data.containsKey('wallet_id')) {
      context.handle(_walletIdMeta,
          walletId.isAcceptableOrUnknown(data['wallet_id']!, _walletIdMeta));
    }
    if (data.containsKey('journal_id')) {
      context.handle(_journalIdMeta,
          journalId.isAcceptableOrUnknown(data['journal_id']!, _journalIdMeta));
    }
    if (data.containsKey('quarantine_id')) {
      context.handle(
          _quarantineIdMeta,
          quarantineId.isAcceptableOrUnknown(
              data['quarantine_id']!, _quarantineIdMeta));
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('exchange_rate_id')) {
      context.handle(
          _exchangeRateIdMeta,
          exchangeRateId.isAcceptableOrUnknown(
              data['exchange_rate_id']!, _exchangeRateIdMeta));
    }
    if (data.containsKey('payload_json')) {
      context.handle(
          _payloadJsonMeta,
          payloadJson.isAcceptableOrUnknown(
              data['payload_json']!, _payloadJsonMeta));
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AuditEventEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuditEventEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      entityType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_type'])!,
      entityId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_id'])!,
      action: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}action'])!,
      transactionId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}transaction_id']),
      walletId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}wallet_id']),
      journalId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}journal_id']),
      quarantineId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}quarantine_id']),
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id']),
      exchangeRateId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}exchange_rate_id']),
      payloadJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload_json'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $AuditEventEntriesTable createAlias(String alias) {
    return $AuditEventEntriesTable(attachedDatabase, alias);
  }
}

class AuditEventEntry extends DataClass implements Insertable<AuditEventEntry> {
  final String id;
  final String entityType;
  final String entityId;
  final String action;
  final String? transactionId;
  final String? walletId;
  final String? journalId;
  final String? quarantineId;
  final String? categoryId;
  final String? exchangeRateId;
  final String payloadJson;
  final int createdAt;
  const AuditEventEntry(
      {required this.id,
      required this.entityType,
      required this.entityId,
      required this.action,
      this.transactionId,
      this.walletId,
      this.journalId,
      this.quarantineId,
      this.categoryId,
      this.exchangeRateId,
      required this.payloadJson,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['action'] = Variable<String>(action);
    if (!nullToAbsent || transactionId != null) {
      map['transaction_id'] = Variable<String>(transactionId);
    }
    if (!nullToAbsent || walletId != null) {
      map['wallet_id'] = Variable<String>(walletId);
    }
    if (!nullToAbsent || journalId != null) {
      map['journal_id'] = Variable<String>(journalId);
    }
    if (!nullToAbsent || quarantineId != null) {
      map['quarantine_id'] = Variable<String>(quarantineId);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || exchangeRateId != null) {
      map['exchange_rate_id'] = Variable<String>(exchangeRateId);
    }
    map['payload_json'] = Variable<String>(payloadJson);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  AuditEventEntriesCompanion toCompanion(bool nullToAbsent) {
    return AuditEventEntriesCompanion(
      id: Value(id),
      entityType: Value(entityType),
      entityId: Value(entityId),
      action: Value(action),
      transactionId: transactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(transactionId),
      walletId: walletId == null && nullToAbsent
          ? const Value.absent()
          : Value(walletId),
      journalId: journalId == null && nullToAbsent
          ? const Value.absent()
          : Value(journalId),
      quarantineId: quarantineId == null && nullToAbsent
          ? const Value.absent()
          : Value(quarantineId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      exchangeRateId: exchangeRateId == null && nullToAbsent
          ? const Value.absent()
          : Value(exchangeRateId),
      payloadJson: Value(payloadJson),
      createdAt: Value(createdAt),
    );
  }

  factory AuditEventEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuditEventEntry(
      id: serializer.fromJson<String>(json['id']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      action: serializer.fromJson<String>(json['action']),
      transactionId: serializer.fromJson<String?>(json['transactionId']),
      walletId: serializer.fromJson<String?>(json['walletId']),
      journalId: serializer.fromJson<String?>(json['journalId']),
      quarantineId: serializer.fromJson<String?>(json['quarantineId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      exchangeRateId: serializer.fromJson<String?>(json['exchangeRateId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'action': serializer.toJson<String>(action),
      'transactionId': serializer.toJson<String?>(transactionId),
      'walletId': serializer.toJson<String?>(walletId),
      'journalId': serializer.toJson<String?>(journalId),
      'quarantineId': serializer.toJson<String?>(quarantineId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'exchangeRateId': serializer.toJson<String?>(exchangeRateId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  AuditEventEntry copyWith(
          {String? id,
          String? entityType,
          String? entityId,
          String? action,
          Value<String?> transactionId = const Value.absent(),
          Value<String?> walletId = const Value.absent(),
          Value<String?> journalId = const Value.absent(),
          Value<String?> quarantineId = const Value.absent(),
          Value<String?> categoryId = const Value.absent(),
          Value<String?> exchangeRateId = const Value.absent(),
          String? payloadJson,
          int? createdAt}) =>
      AuditEventEntry(
        id: id ?? this.id,
        entityType: entityType ?? this.entityType,
        entityId: entityId ?? this.entityId,
        action: action ?? this.action,
        transactionId:
            transactionId.present ? transactionId.value : this.transactionId,
        walletId: walletId.present ? walletId.value : this.walletId,
        journalId: journalId.present ? journalId.value : this.journalId,
        quarantineId:
            quarantineId.present ? quarantineId.value : this.quarantineId,
        categoryId: categoryId.present ? categoryId.value : this.categoryId,
        exchangeRateId:
            exchangeRateId.present ? exchangeRateId.value : this.exchangeRateId,
        payloadJson: payloadJson ?? this.payloadJson,
        createdAt: createdAt ?? this.createdAt,
      );
  AuditEventEntry copyWithCompanion(AuditEventEntriesCompanion data) {
    return AuditEventEntry(
      id: data.id.present ? data.id.value : this.id,
      entityType:
          data.entityType.present ? data.entityType.value : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      action: data.action.present ? data.action.value : this.action,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      walletId: data.walletId.present ? data.walletId.value : this.walletId,
      journalId: data.journalId.present ? data.journalId.value : this.journalId,
      quarantineId: data.quarantineId.present
          ? data.quarantineId.value
          : this.quarantineId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      exchangeRateId: data.exchangeRateId.present
          ? data.exchangeRateId.value
          : this.exchangeRateId,
      payloadJson:
          data.payloadJson.present ? data.payloadJson.value : this.payloadJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuditEventEntry(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('action: $action, ')
          ..write('transactionId: $transactionId, ')
          ..write('walletId: $walletId, ')
          ..write('journalId: $journalId, ')
          ..write('quarantineId: $quarantineId, ')
          ..write('categoryId: $categoryId, ')
          ..write('exchangeRateId: $exchangeRateId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      entityType,
      entityId,
      action,
      transactionId,
      walletId,
      journalId,
      quarantineId,
      categoryId,
      exchangeRateId,
      payloadJson,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditEventEntry &&
          other.id == this.id &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.action == this.action &&
          other.transactionId == this.transactionId &&
          other.walletId == this.walletId &&
          other.journalId == this.journalId &&
          other.quarantineId == this.quarantineId &&
          other.categoryId == this.categoryId &&
          other.exchangeRateId == this.exchangeRateId &&
          other.payloadJson == this.payloadJson &&
          other.createdAt == this.createdAt);
}

class AuditEventEntriesCompanion extends UpdateCompanion<AuditEventEntry> {
  final Value<String> id;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> action;
  final Value<String?> transactionId;
  final Value<String?> walletId;
  final Value<String?> journalId;
  final Value<String?> quarantineId;
  final Value<String?> categoryId;
  final Value<String?> exchangeRateId;
  final Value<String> payloadJson;
  final Value<int> createdAt;
  final Value<int> rowid;
  const AuditEventEntriesCompanion({
    this.id = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.action = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.walletId = const Value.absent(),
    this.journalId = const Value.absent(),
    this.quarantineId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.exchangeRateId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AuditEventEntriesCompanion.insert({
    required String id,
    required String entityType,
    required String entityId,
    required String action,
    this.transactionId = const Value.absent(),
    this.walletId = const Value.absent(),
    this.journalId = const Value.absent(),
    this.quarantineId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.exchangeRateId = const Value.absent(),
    required String payloadJson,
    required int createdAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        entityType = Value(entityType),
        entityId = Value(entityId),
        action = Value(action),
        payloadJson = Value(payloadJson),
        createdAt = Value(createdAt);
  static Insertable<AuditEventEntry> custom({
    Expression<String>? id,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? action,
    Expression<String>? transactionId,
    Expression<String>? walletId,
    Expression<String>? journalId,
    Expression<String>? quarantineId,
    Expression<String>? categoryId,
    Expression<String>? exchangeRateId,
    Expression<String>? payloadJson,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (action != null) 'action': action,
      if (transactionId != null) 'transaction_id': transactionId,
      if (walletId != null) 'wallet_id': walletId,
      if (journalId != null) 'journal_id': journalId,
      if (quarantineId != null) 'quarantine_id': quarantineId,
      if (categoryId != null) 'category_id': categoryId,
      if (exchangeRateId != null) 'exchange_rate_id': exchangeRateId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AuditEventEntriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? entityType,
      Value<String>? entityId,
      Value<String>? action,
      Value<String?>? transactionId,
      Value<String?>? walletId,
      Value<String?>? journalId,
      Value<String?>? quarantineId,
      Value<String?>? categoryId,
      Value<String?>? exchangeRateId,
      Value<String>? payloadJson,
      Value<int>? createdAt,
      Value<int>? rowid}) {
    return AuditEventEntriesCompanion(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      action: action ?? this.action,
      transactionId: transactionId ?? this.transactionId,
      walletId: walletId ?? this.walletId,
      journalId: journalId ?? this.journalId,
      quarantineId: quarantineId ?? this.quarantineId,
      categoryId: categoryId ?? this.categoryId,
      exchangeRateId: exchangeRateId ?? this.exchangeRateId,
      payloadJson: payloadJson ?? this.payloadJson,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (walletId.present) {
      map['wallet_id'] = Variable<String>(walletId.value);
    }
    if (journalId.present) {
      map['journal_id'] = Variable<String>(journalId.value);
    }
    if (quarantineId.present) {
      map['quarantine_id'] = Variable<String>(quarantineId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (exchangeRateId.present) {
      map['exchange_rate_id'] = Variable<String>(exchangeRateId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuditEventEntriesCompanion(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('action: $action, ')
          ..write('transactionId: $transactionId, ')
          ..write('walletId: $walletId, ')
          ..write('journalId: $journalId, ')
          ..write('quarantineId: $quarantineId, ')
          ..write('categoryId: $categoryId, ')
          ..write('exchangeRateId: $exchangeRateId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$RinariDatabase extends GeneratedDatabase {
  _$RinariDatabase(QueryExecutor e) : super(e);
  $RinariDatabaseManager get managers => $RinariDatabaseManager(this);
  late final $JournalContextEntriesTable journalContextEntries =
      $JournalContextEntriesTable(this);
  late final $CategoryEntriesTable categoryEntries =
      $CategoryEntriesTable(this);
  late final $WalletEntriesTable walletEntries = $WalletEntriesTable(this);
  late final $ExchangeRateEntriesTable exchangeRateEntries =
      $ExchangeRateEntriesTable(this);
  late final $TransactionEntriesTable transactionEntries =
      $TransactionEntriesTable(this);
  late final $QuarantinedTransactionEntriesTable quarantinedTransactionEntries =
      $QuarantinedTransactionEntriesTable(this);
  late final $AuditEventEntriesTable auditEventEntries =
      $AuditEventEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        journalContextEntries,
        categoryEntries,
        walletEntries,
        exchangeRateEntries,
        transactionEntries,
        quarantinedTransactionEntries,
        auditEventEntries
      ];
}

typedef $$JournalContextEntriesTableCreateCompanionBuilder
    = JournalContextEntriesCompanion Function({
  required String id,
  required String name,
  Value<String> description,
  Value<String> iconCode,
  Value<int> colorValue,
  Value<int> isDefault,
  Value<int> isArchived,
  Value<int?> archivedAt,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$JournalContextEntriesTableUpdateCompanionBuilder
    = JournalContextEntriesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> description,
  Value<String> iconCode,
  Value<int> colorValue,
  Value<int> isDefault,
  Value<int> isArchived,
  Value<int?> archivedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$JournalContextEntriesTableFilterComposer
    extends Composer<_$RinariDatabase, $JournalContextEntriesTable> {
  $$JournalContextEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get iconCode => $composableBuilder(
      column: $table.iconCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isDefault => $composableBuilder(
      column: $table.isDefault, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get archivedAt => $composableBuilder(
      column: $table.archivedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$JournalContextEntriesTableOrderingComposer
    extends Composer<_$RinariDatabase, $JournalContextEntriesTable> {
  $$JournalContextEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get iconCode => $composableBuilder(
      column: $table.iconCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isDefault => $composableBuilder(
      column: $table.isDefault, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get archivedAt => $composableBuilder(
      column: $table.archivedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$JournalContextEntriesTableAnnotationComposer
    extends Composer<_$RinariDatabase, $JournalContextEntriesTable> {
  $$JournalContextEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get iconCode =>
      $composableBuilder(column: $table.iconCode, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<int> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<int> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<int> get archivedAt => $composableBuilder(
      column: $table.archivedAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$JournalContextEntriesTableTableManager extends RootTableManager<
    _$RinariDatabase,
    $JournalContextEntriesTable,
    JournalContextEntry,
    $$JournalContextEntriesTableFilterComposer,
    $$JournalContextEntriesTableOrderingComposer,
    $$JournalContextEntriesTableAnnotationComposer,
    $$JournalContextEntriesTableCreateCompanionBuilder,
    $$JournalContextEntriesTableUpdateCompanionBuilder,
    (
      JournalContextEntry,
      BaseReferences<_$RinariDatabase, $JournalContextEntriesTable,
          JournalContextEntry>
    ),
    JournalContextEntry,
    PrefetchHooks Function()> {
  $$JournalContextEntriesTableTableManager(
      _$RinariDatabase db, $JournalContextEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JournalContextEntriesTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$JournalContextEntriesTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JournalContextEntriesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String> iconCode = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<int> isDefault = const Value.absent(),
            Value<int> isArchived = const Value.absent(),
            Value<int?> archivedAt = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              JournalContextEntriesCompanion(
            id: id,
            name: name,
            description: description,
            iconCode: iconCode,
            colorValue: colorValue,
            isDefault: isDefault,
            isArchived: isArchived,
            archivedAt: archivedAt,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<String> description = const Value.absent(),
            Value<String> iconCode = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<int> isDefault = const Value.absent(),
            Value<int> isArchived = const Value.absent(),
            Value<int?> archivedAt = const Value.absent(),
            required int createdAt,
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              JournalContextEntriesCompanion.insert(
            id: id,
            name: name,
            description: description,
            iconCode: iconCode,
            colorValue: colorValue,
            isDefault: isDefault,
            isArchived: isArchived,
            archivedAt: archivedAt,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$JournalContextEntriesTableProcessedTableManager
    = ProcessedTableManager<
        _$RinariDatabase,
        $JournalContextEntriesTable,
        JournalContextEntry,
        $$JournalContextEntriesTableFilterComposer,
        $$JournalContextEntriesTableOrderingComposer,
        $$JournalContextEntriesTableAnnotationComposer,
        $$JournalContextEntriesTableCreateCompanionBuilder,
        $$JournalContextEntriesTableUpdateCompanionBuilder,
        (
          JournalContextEntry,
          BaseReferences<_$RinariDatabase, $JournalContextEntriesTable,
              JournalContextEntry>
        ),
        JournalContextEntry,
        PrefetchHooks Function()>;
typedef $$CategoryEntriesTableCreateCompanionBuilder = CategoryEntriesCompanion
    Function({
  required String id,
  required String journalId,
  required String name,
  required String type,
  Value<String> iconCode,
  Value<int> colorValue,
  Value<int> isDefault,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$CategoryEntriesTableUpdateCompanionBuilder = CategoryEntriesCompanion
    Function({
  Value<String> id,
  Value<String> journalId,
  Value<String> name,
  Value<String> type,
  Value<String> iconCode,
  Value<int> colorValue,
  Value<int> isDefault,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$CategoryEntriesTableFilterComposer
    extends Composer<_$RinariDatabase, $CategoryEntriesTable> {
  $$CategoryEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get journalId => $composableBuilder(
      column: $table.journalId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get iconCode => $composableBuilder(
      column: $table.iconCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isDefault => $composableBuilder(
      column: $table.isDefault, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$CategoryEntriesTableOrderingComposer
    extends Composer<_$RinariDatabase, $CategoryEntriesTable> {
  $$CategoryEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get journalId => $composableBuilder(
      column: $table.journalId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get iconCode => $composableBuilder(
      column: $table.iconCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isDefault => $composableBuilder(
      column: $table.isDefault, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$CategoryEntriesTableAnnotationComposer
    extends Composer<_$RinariDatabase, $CategoryEntriesTable> {
  $$CategoryEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get journalId =>
      $composableBuilder(column: $table.journalId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get iconCode =>
      $composableBuilder(column: $table.iconCode, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<int> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CategoryEntriesTableTableManager extends RootTableManager<
    _$RinariDatabase,
    $CategoryEntriesTable,
    CategoryEntry,
    $$CategoryEntriesTableFilterComposer,
    $$CategoryEntriesTableOrderingComposer,
    $$CategoryEntriesTableAnnotationComposer,
    $$CategoryEntriesTableCreateCompanionBuilder,
    $$CategoryEntriesTableUpdateCompanionBuilder,
    (
      CategoryEntry,
      BaseReferences<_$RinariDatabase, $CategoryEntriesTable, CategoryEntry>
    ),
    CategoryEntry,
    PrefetchHooks Function()> {
  $$CategoryEntriesTableTableManager(
      _$RinariDatabase db, $CategoryEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoryEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoryEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoryEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> journalId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<String> iconCode = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<int> isDefault = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CategoryEntriesCompanion(
            id: id,
            journalId: journalId,
            name: name,
            type: type,
            iconCode: iconCode,
            colorValue: colorValue,
            isDefault: isDefault,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String journalId,
            required String name,
            required String type,
            Value<String> iconCode = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<int> isDefault = const Value.absent(),
            required int createdAt,
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              CategoryEntriesCompanion.insert(
            id: id,
            journalId: journalId,
            name: name,
            type: type,
            iconCode: iconCode,
            colorValue: colorValue,
            isDefault: isDefault,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CategoryEntriesTableProcessedTableManager = ProcessedTableManager<
    _$RinariDatabase,
    $CategoryEntriesTable,
    CategoryEntry,
    $$CategoryEntriesTableFilterComposer,
    $$CategoryEntriesTableOrderingComposer,
    $$CategoryEntriesTableAnnotationComposer,
    $$CategoryEntriesTableCreateCompanionBuilder,
    $$CategoryEntriesTableUpdateCompanionBuilder,
    (
      CategoryEntry,
      BaseReferences<_$RinariDatabase, $CategoryEntriesTable, CategoryEntry>
    ),
    CategoryEntry,
    PrefetchHooks Function()>;
typedef $$WalletEntriesTableCreateCompanionBuilder = WalletEntriesCompanion
    Function({
  required String id,
  required String journalId,
  required String name,
  required String type,
  required String currencyCode,
  Value<int> initialBalance,
  Value<String> iconCode,
  Value<int> colorValue,
  Value<String> reconciliationStatus,
  Value<int> isArchived,
  Value<int?> archivedAt,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$WalletEntriesTableUpdateCompanionBuilder = WalletEntriesCompanion
    Function({
  Value<String> id,
  Value<String> journalId,
  Value<String> name,
  Value<String> type,
  Value<String> currencyCode,
  Value<int> initialBalance,
  Value<String> iconCode,
  Value<int> colorValue,
  Value<String> reconciliationStatus,
  Value<int> isArchived,
  Value<int?> archivedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$WalletEntriesTableFilterComposer
    extends Composer<_$RinariDatabase, $WalletEntriesTable> {
  $$WalletEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get journalId => $composableBuilder(
      column: $table.journalId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currencyCode => $composableBuilder(
      column: $table.currencyCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get initialBalance => $composableBuilder(
      column: $table.initialBalance,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get iconCode => $composableBuilder(
      column: $table.iconCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reconciliationStatus => $composableBuilder(
      column: $table.reconciliationStatus,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get archivedAt => $composableBuilder(
      column: $table.archivedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$WalletEntriesTableOrderingComposer
    extends Composer<_$RinariDatabase, $WalletEntriesTable> {
  $$WalletEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get journalId => $composableBuilder(
      column: $table.journalId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currencyCode => $composableBuilder(
      column: $table.currencyCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get initialBalance => $composableBuilder(
      column: $table.initialBalance,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get iconCode => $composableBuilder(
      column: $table.iconCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reconciliationStatus => $composableBuilder(
      column: $table.reconciliationStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get archivedAt => $composableBuilder(
      column: $table.archivedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$WalletEntriesTableAnnotationComposer
    extends Composer<_$RinariDatabase, $WalletEntriesTable> {
  $$WalletEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get journalId =>
      $composableBuilder(column: $table.journalId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
      column: $table.currencyCode, builder: (column) => column);

  GeneratedColumn<int> get initialBalance => $composableBuilder(
      column: $table.initialBalance, builder: (column) => column);

  GeneratedColumn<String> get iconCode =>
      $composableBuilder(column: $table.iconCode, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<String> get reconciliationStatus => $composableBuilder(
      column: $table.reconciliationStatus, builder: (column) => column);

  GeneratedColumn<int> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<int> get archivedAt => $composableBuilder(
      column: $table.archivedAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$WalletEntriesTableTableManager extends RootTableManager<
    _$RinariDatabase,
    $WalletEntriesTable,
    WalletEntry,
    $$WalletEntriesTableFilterComposer,
    $$WalletEntriesTableOrderingComposer,
    $$WalletEntriesTableAnnotationComposer,
    $$WalletEntriesTableCreateCompanionBuilder,
    $$WalletEntriesTableUpdateCompanionBuilder,
    (
      WalletEntry,
      BaseReferences<_$RinariDatabase, $WalletEntriesTable, WalletEntry>
    ),
    WalletEntry,
    PrefetchHooks Function()> {
  $$WalletEntriesTableTableManager(
      _$RinariDatabase db, $WalletEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WalletEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WalletEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WalletEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> journalId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<String> currencyCode = const Value.absent(),
            Value<int> initialBalance = const Value.absent(),
            Value<String> iconCode = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<String> reconciliationStatus = const Value.absent(),
            Value<int> isArchived = const Value.absent(),
            Value<int?> archivedAt = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WalletEntriesCompanion(
            id: id,
            journalId: journalId,
            name: name,
            type: type,
            currencyCode: currencyCode,
            initialBalance: initialBalance,
            iconCode: iconCode,
            colorValue: colorValue,
            reconciliationStatus: reconciliationStatus,
            isArchived: isArchived,
            archivedAt: archivedAt,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String journalId,
            required String name,
            required String type,
            required String currencyCode,
            Value<int> initialBalance = const Value.absent(),
            Value<String> iconCode = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<String> reconciliationStatus = const Value.absent(),
            Value<int> isArchived = const Value.absent(),
            Value<int?> archivedAt = const Value.absent(),
            required int createdAt,
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              WalletEntriesCompanion.insert(
            id: id,
            journalId: journalId,
            name: name,
            type: type,
            currencyCode: currencyCode,
            initialBalance: initialBalance,
            iconCode: iconCode,
            colorValue: colorValue,
            reconciliationStatus: reconciliationStatus,
            isArchived: isArchived,
            archivedAt: archivedAt,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$WalletEntriesTableProcessedTableManager = ProcessedTableManager<
    _$RinariDatabase,
    $WalletEntriesTable,
    WalletEntry,
    $$WalletEntriesTableFilterComposer,
    $$WalletEntriesTableOrderingComposer,
    $$WalletEntriesTableAnnotationComposer,
    $$WalletEntriesTableCreateCompanionBuilder,
    $$WalletEntriesTableUpdateCompanionBuilder,
    (
      WalletEntry,
      BaseReferences<_$RinariDatabase, $WalletEntriesTable, WalletEntry>
    ),
    WalletEntry,
    PrefetchHooks Function()>;
typedef $$ExchangeRateEntriesTableCreateCompanionBuilder
    = ExchangeRateEntriesCompanion Function({
  required String id,
  required String baseCurrency,
  required String targetCurrency,
  required int rateScaled,
  required int effectiveDate,
  required int createdAt,
  Value<int> rowid,
});
typedef $$ExchangeRateEntriesTableUpdateCompanionBuilder
    = ExchangeRateEntriesCompanion Function({
  Value<String> id,
  Value<String> baseCurrency,
  Value<String> targetCurrency,
  Value<int> rateScaled,
  Value<int> effectiveDate,
  Value<int> createdAt,
  Value<int> rowid,
});

class $$ExchangeRateEntriesTableFilterComposer
    extends Composer<_$RinariDatabase, $ExchangeRateEntriesTable> {
  $$ExchangeRateEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetCurrency => $composableBuilder(
      column: $table.targetCurrency,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rateScaled => $composableBuilder(
      column: $table.rateScaled, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get effectiveDate => $composableBuilder(
      column: $table.effectiveDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$ExchangeRateEntriesTableOrderingComposer
    extends Composer<_$RinariDatabase, $ExchangeRateEntriesTable> {
  $$ExchangeRateEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetCurrency => $composableBuilder(
      column: $table.targetCurrency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rateScaled => $composableBuilder(
      column: $table.rateScaled, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get effectiveDate => $composableBuilder(
      column: $table.effectiveDate,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$ExchangeRateEntriesTableAnnotationComposer
    extends Composer<_$RinariDatabase, $ExchangeRateEntriesTable> {
  $$ExchangeRateEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency, builder: (column) => column);

  GeneratedColumn<String> get targetCurrency => $composableBuilder(
      column: $table.targetCurrency, builder: (column) => column);

  GeneratedColumn<int> get rateScaled => $composableBuilder(
      column: $table.rateScaled, builder: (column) => column);

  GeneratedColumn<int> get effectiveDate => $composableBuilder(
      column: $table.effectiveDate, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ExchangeRateEntriesTableTableManager extends RootTableManager<
    _$RinariDatabase,
    $ExchangeRateEntriesTable,
    ExchangeRateEntry,
    $$ExchangeRateEntriesTableFilterComposer,
    $$ExchangeRateEntriesTableOrderingComposer,
    $$ExchangeRateEntriesTableAnnotationComposer,
    $$ExchangeRateEntriesTableCreateCompanionBuilder,
    $$ExchangeRateEntriesTableUpdateCompanionBuilder,
    (
      ExchangeRateEntry,
      BaseReferences<_$RinariDatabase, $ExchangeRateEntriesTable,
          ExchangeRateEntry>
    ),
    ExchangeRateEntry,
    PrefetchHooks Function()> {
  $$ExchangeRateEntriesTableTableManager(
      _$RinariDatabase db, $ExchangeRateEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExchangeRateEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExchangeRateEntriesTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExchangeRateEntriesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> baseCurrency = const Value.absent(),
            Value<String> targetCurrency = const Value.absent(),
            Value<int> rateScaled = const Value.absent(),
            Value<int> effectiveDate = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ExchangeRateEntriesCompanion(
            id: id,
            baseCurrency: baseCurrency,
            targetCurrency: targetCurrency,
            rateScaled: rateScaled,
            effectiveDate: effectiveDate,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String baseCurrency,
            required String targetCurrency,
            required int rateScaled,
            required int effectiveDate,
            required int createdAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              ExchangeRateEntriesCompanion.insert(
            id: id,
            baseCurrency: baseCurrency,
            targetCurrency: targetCurrency,
            rateScaled: rateScaled,
            effectiveDate: effectiveDate,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ExchangeRateEntriesTableProcessedTableManager = ProcessedTableManager<
    _$RinariDatabase,
    $ExchangeRateEntriesTable,
    ExchangeRateEntry,
    $$ExchangeRateEntriesTableFilterComposer,
    $$ExchangeRateEntriesTableOrderingComposer,
    $$ExchangeRateEntriesTableAnnotationComposer,
    $$ExchangeRateEntriesTableCreateCompanionBuilder,
    $$ExchangeRateEntriesTableUpdateCompanionBuilder,
    (
      ExchangeRateEntry,
      BaseReferences<_$RinariDatabase, $ExchangeRateEntriesTable,
          ExchangeRateEntry>
    ),
    ExchangeRateEntry,
    PrefetchHooks Function()>;
typedef $$TransactionEntriesTableCreateCompanionBuilder
    = TransactionEntriesCompanion Function({
  required String id,
  Value<String?> walletId,
  required String journalId,
  Value<String?> categoryId,
  required String type,
  required int amount,
  required int convertedAmount,
  required String originalCurrencyCode,
  required String convertedCurrencyCode,
  required int exchangeRateScaled,
  required int timestamp,
  Value<String> timezoneName,
  Value<int> timezoneOffsetMinutes,
  Value<String> description,
  Value<String?> rawInputText,
  Value<String> syncStatus,
  Value<int> isNote,
  Value<int> isSystemAdjustment,
  Value<int> isReversal,
  Value<String?> reversalOfTransactionId,
  Value<int> isReversed,
  Value<int> isDeleted,
  Value<int?> deletedAt,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$TransactionEntriesTableUpdateCompanionBuilder
    = TransactionEntriesCompanion Function({
  Value<String> id,
  Value<String?> walletId,
  Value<String> journalId,
  Value<String?> categoryId,
  Value<String> type,
  Value<int> amount,
  Value<int> convertedAmount,
  Value<String> originalCurrencyCode,
  Value<String> convertedCurrencyCode,
  Value<int> exchangeRateScaled,
  Value<int> timestamp,
  Value<String> timezoneName,
  Value<int> timezoneOffsetMinutes,
  Value<String> description,
  Value<String?> rawInputText,
  Value<String> syncStatus,
  Value<int> isNote,
  Value<int> isSystemAdjustment,
  Value<int> isReversal,
  Value<String?> reversalOfTransactionId,
  Value<int> isReversed,
  Value<int> isDeleted,
  Value<int?> deletedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$TransactionEntriesTableFilterComposer
    extends Composer<_$RinariDatabase, $TransactionEntriesTable> {
  $$TransactionEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get walletId => $composableBuilder(
      column: $table.walletId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get journalId => $composableBuilder(
      column: $table.journalId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get convertedAmount => $composableBuilder(
      column: $table.convertedAmount,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get originalCurrencyCode => $composableBuilder(
      column: $table.originalCurrencyCode,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get convertedCurrencyCode => $composableBuilder(
      column: $table.convertedCurrencyCode,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get exchangeRateScaled => $composableBuilder(
      column: $table.exchangeRateScaled,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get timezoneName => $composableBuilder(
      column: $table.timezoneName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get timezoneOffsetMinutes => $composableBuilder(
      column: $table.timezoneOffsetMinutes,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rawInputText => $composableBuilder(
      column: $table.rawInputText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isNote => $composableBuilder(
      column: $table.isNote, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isSystemAdjustment => $composableBuilder(
      column: $table.isSystemAdjustment,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isReversal => $composableBuilder(
      column: $table.isReversal, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reversalOfTransactionId => $composableBuilder(
      column: $table.reversalOfTransactionId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isReversed => $composableBuilder(
      column: $table.isReversed, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$TransactionEntriesTableOrderingComposer
    extends Composer<_$RinariDatabase, $TransactionEntriesTable> {
  $$TransactionEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get walletId => $composableBuilder(
      column: $table.walletId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get journalId => $composableBuilder(
      column: $table.journalId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get convertedAmount => $composableBuilder(
      column: $table.convertedAmount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get originalCurrencyCode => $composableBuilder(
      column: $table.originalCurrencyCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get convertedCurrencyCode => $composableBuilder(
      column: $table.convertedCurrencyCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get exchangeRateScaled => $composableBuilder(
      column: $table.exchangeRateScaled,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get timezoneName => $composableBuilder(
      column: $table.timezoneName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get timezoneOffsetMinutes => $composableBuilder(
      column: $table.timezoneOffsetMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rawInputText => $composableBuilder(
      column: $table.rawInputText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isNote => $composableBuilder(
      column: $table.isNote, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isSystemAdjustment => $composableBuilder(
      column: $table.isSystemAdjustment,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isReversal => $composableBuilder(
      column: $table.isReversal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reversalOfTransactionId => $composableBuilder(
      column: $table.reversalOfTransactionId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isReversed => $composableBuilder(
      column: $table.isReversed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$TransactionEntriesTableAnnotationComposer
    extends Composer<_$RinariDatabase, $TransactionEntriesTable> {
  $$TransactionEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get walletId =>
      $composableBuilder(column: $table.walletId, builder: (column) => column);

  GeneratedColumn<String> get journalId =>
      $composableBuilder(column: $table.journalId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get convertedAmount => $composableBuilder(
      column: $table.convertedAmount, builder: (column) => column);

  GeneratedColumn<String> get originalCurrencyCode => $composableBuilder(
      column: $table.originalCurrencyCode, builder: (column) => column);

  GeneratedColumn<String> get convertedCurrencyCode => $composableBuilder(
      column: $table.convertedCurrencyCode, builder: (column) => column);

  GeneratedColumn<int> get exchangeRateScaled => $composableBuilder(
      column: $table.exchangeRateScaled, builder: (column) => column);

  GeneratedColumn<int> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get timezoneName => $composableBuilder(
      column: $table.timezoneName, builder: (column) => column);

  GeneratedColumn<int> get timezoneOffsetMinutes => $composableBuilder(
      column: $table.timezoneOffsetMinutes, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get rawInputText => $composableBuilder(
      column: $table.rawInputText, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<int> get isNote =>
      $composableBuilder(column: $table.isNote, builder: (column) => column);

  GeneratedColumn<int> get isSystemAdjustment => $composableBuilder(
      column: $table.isSystemAdjustment, builder: (column) => column);

  GeneratedColumn<int> get isReversal => $composableBuilder(
      column: $table.isReversal, builder: (column) => column);

  GeneratedColumn<String> get reversalOfTransactionId => $composableBuilder(
      column: $table.reversalOfTransactionId, builder: (column) => column);

  GeneratedColumn<int> get isReversed => $composableBuilder(
      column: $table.isReversed, builder: (column) => column);

  GeneratedColumn<int> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TransactionEntriesTableTableManager extends RootTableManager<
    _$RinariDatabase,
    $TransactionEntriesTable,
    TransactionEntry,
    $$TransactionEntriesTableFilterComposer,
    $$TransactionEntriesTableOrderingComposer,
    $$TransactionEntriesTableAnnotationComposer,
    $$TransactionEntriesTableCreateCompanionBuilder,
    $$TransactionEntriesTableUpdateCompanionBuilder,
    (
      TransactionEntry,
      BaseReferences<_$RinariDatabase, $TransactionEntriesTable,
          TransactionEntry>
    ),
    TransactionEntry,
    PrefetchHooks Function()> {
  $$TransactionEntriesTableTableManager(
      _$RinariDatabase db, $TransactionEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionEntriesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String?> walletId = const Value.absent(),
            Value<String> journalId = const Value.absent(),
            Value<String?> categoryId = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<int> amount = const Value.absent(),
            Value<int> convertedAmount = const Value.absent(),
            Value<String> originalCurrencyCode = const Value.absent(),
            Value<String> convertedCurrencyCode = const Value.absent(),
            Value<int> exchangeRateScaled = const Value.absent(),
            Value<int> timestamp = const Value.absent(),
            Value<String> timezoneName = const Value.absent(),
            Value<int> timezoneOffsetMinutes = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String?> rawInputText = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<int> isNote = const Value.absent(),
            Value<int> isSystemAdjustment = const Value.absent(),
            Value<int> isReversal = const Value.absent(),
            Value<String?> reversalOfTransactionId = const Value.absent(),
            Value<int> isReversed = const Value.absent(),
            Value<int> isDeleted = const Value.absent(),
            Value<int?> deletedAt = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TransactionEntriesCompanion(
            id: id,
            walletId: walletId,
            journalId: journalId,
            categoryId: categoryId,
            type: type,
            amount: amount,
            convertedAmount: convertedAmount,
            originalCurrencyCode: originalCurrencyCode,
            convertedCurrencyCode: convertedCurrencyCode,
            exchangeRateScaled: exchangeRateScaled,
            timestamp: timestamp,
            timezoneName: timezoneName,
            timezoneOffsetMinutes: timezoneOffsetMinutes,
            description: description,
            rawInputText: rawInputText,
            syncStatus: syncStatus,
            isNote: isNote,
            isSystemAdjustment: isSystemAdjustment,
            isReversal: isReversal,
            reversalOfTransactionId: reversalOfTransactionId,
            isReversed: isReversed,
            isDeleted: isDeleted,
            deletedAt: deletedAt,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            Value<String?> walletId = const Value.absent(),
            required String journalId,
            Value<String?> categoryId = const Value.absent(),
            required String type,
            required int amount,
            required int convertedAmount,
            required String originalCurrencyCode,
            required String convertedCurrencyCode,
            required int exchangeRateScaled,
            required int timestamp,
            Value<String> timezoneName = const Value.absent(),
            Value<int> timezoneOffsetMinutes = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String?> rawInputText = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<int> isNote = const Value.absent(),
            Value<int> isSystemAdjustment = const Value.absent(),
            Value<int> isReversal = const Value.absent(),
            Value<String?> reversalOfTransactionId = const Value.absent(),
            Value<int> isReversed = const Value.absent(),
            Value<int> isDeleted = const Value.absent(),
            Value<int?> deletedAt = const Value.absent(),
            required int createdAt,
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              TransactionEntriesCompanion.insert(
            id: id,
            walletId: walletId,
            journalId: journalId,
            categoryId: categoryId,
            type: type,
            amount: amount,
            convertedAmount: convertedAmount,
            originalCurrencyCode: originalCurrencyCode,
            convertedCurrencyCode: convertedCurrencyCode,
            exchangeRateScaled: exchangeRateScaled,
            timestamp: timestamp,
            timezoneName: timezoneName,
            timezoneOffsetMinutes: timezoneOffsetMinutes,
            description: description,
            rawInputText: rawInputText,
            syncStatus: syncStatus,
            isNote: isNote,
            isSystemAdjustment: isSystemAdjustment,
            isReversal: isReversal,
            reversalOfTransactionId: reversalOfTransactionId,
            isReversed: isReversed,
            isDeleted: isDeleted,
            deletedAt: deletedAt,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$TransactionEntriesTableProcessedTableManager = ProcessedTableManager<
    _$RinariDatabase,
    $TransactionEntriesTable,
    TransactionEntry,
    $$TransactionEntriesTableFilterComposer,
    $$TransactionEntriesTableOrderingComposer,
    $$TransactionEntriesTableAnnotationComposer,
    $$TransactionEntriesTableCreateCompanionBuilder,
    $$TransactionEntriesTableUpdateCompanionBuilder,
    (
      TransactionEntry,
      BaseReferences<_$RinariDatabase, $TransactionEntriesTable,
          TransactionEntry>
    ),
    TransactionEntry,
    PrefetchHooks Function()>;
typedef $$QuarantinedTransactionEntriesTableCreateCompanionBuilder
    = QuarantinedTransactionEntriesCompanion Function({
  required String id,
  required String legacyTransactionId,
  Value<String?> walletId,
  required String journalId,
  Value<String?> categoryId,
  required String type,
  required int amount,
  required String originalCurrencyCode,
  Value<String> description,
  Value<String?> rawInputText,
  required String quarantineReason,
  required int quarantinedAt,
  Value<String> status,
  Value<String?> resolvedTransactionId,
  Value<String?> resolvedBy,
  Value<int?> resolvedAt,
  Value<int?> resolvedTimestamp,
  Value<String?> resolvedTimezoneName,
  Value<int?> resolvedTimezoneOffsetMinutes,
  Value<int?> resolvedConvertedAmount,
  Value<int?> resolvedExchangeRateScaled,
  Value<int> rowid,
});
typedef $$QuarantinedTransactionEntriesTableUpdateCompanionBuilder
    = QuarantinedTransactionEntriesCompanion Function({
  Value<String> id,
  Value<String> legacyTransactionId,
  Value<String?> walletId,
  Value<String> journalId,
  Value<String?> categoryId,
  Value<String> type,
  Value<int> amount,
  Value<String> originalCurrencyCode,
  Value<String> description,
  Value<String?> rawInputText,
  Value<String> quarantineReason,
  Value<int> quarantinedAt,
  Value<String> status,
  Value<String?> resolvedTransactionId,
  Value<String?> resolvedBy,
  Value<int?> resolvedAt,
  Value<int?> resolvedTimestamp,
  Value<String?> resolvedTimezoneName,
  Value<int?> resolvedTimezoneOffsetMinutes,
  Value<int?> resolvedConvertedAmount,
  Value<int?> resolvedExchangeRateScaled,
  Value<int> rowid,
});

class $$QuarantinedTransactionEntriesTableFilterComposer
    extends Composer<_$RinariDatabase, $QuarantinedTransactionEntriesTable> {
  $$QuarantinedTransactionEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get legacyTransactionId => $composableBuilder(
      column: $table.legacyTransactionId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get walletId => $composableBuilder(
      column: $table.walletId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get journalId => $composableBuilder(
      column: $table.journalId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get originalCurrencyCode => $composableBuilder(
      column: $table.originalCurrencyCode,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rawInputText => $composableBuilder(
      column: $table.rawInputText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get quarantineReason => $composableBuilder(
      column: $table.quarantineReason,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get quarantinedAt => $composableBuilder(
      column: $table.quarantinedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get resolvedTransactionId => $composableBuilder(
      column: $table.resolvedTransactionId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get resolvedBy => $composableBuilder(
      column: $table.resolvedBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get resolvedAt => $composableBuilder(
      column: $table.resolvedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get resolvedTimestamp => $composableBuilder(
      column: $table.resolvedTimestamp,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get resolvedTimezoneName => $composableBuilder(
      column: $table.resolvedTimezoneName,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get resolvedTimezoneOffsetMinutes => $composableBuilder(
      column: $table.resolvedTimezoneOffsetMinutes,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get resolvedConvertedAmount => $composableBuilder(
      column: $table.resolvedConvertedAmount,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get resolvedExchangeRateScaled => $composableBuilder(
      column: $table.resolvedExchangeRateScaled,
      builder: (column) => ColumnFilters(column));
}

class $$QuarantinedTransactionEntriesTableOrderingComposer
    extends Composer<_$RinariDatabase, $QuarantinedTransactionEntriesTable> {
  $$QuarantinedTransactionEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get legacyTransactionId => $composableBuilder(
      column: $table.legacyTransactionId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get walletId => $composableBuilder(
      column: $table.walletId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get journalId => $composableBuilder(
      column: $table.journalId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get originalCurrencyCode => $composableBuilder(
      column: $table.originalCurrencyCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rawInputText => $composableBuilder(
      column: $table.rawInputText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get quarantineReason => $composableBuilder(
      column: $table.quarantineReason,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get quarantinedAt => $composableBuilder(
      column: $table.quarantinedAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get resolvedTransactionId => $composableBuilder(
      column: $table.resolvedTransactionId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get resolvedBy => $composableBuilder(
      column: $table.resolvedBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get resolvedAt => $composableBuilder(
      column: $table.resolvedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get resolvedTimestamp => $composableBuilder(
      column: $table.resolvedTimestamp,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get resolvedTimezoneName => $composableBuilder(
      column: $table.resolvedTimezoneName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get resolvedTimezoneOffsetMinutes => $composableBuilder(
      column: $table.resolvedTimezoneOffsetMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get resolvedConvertedAmount => $composableBuilder(
      column: $table.resolvedConvertedAmount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get resolvedExchangeRateScaled => $composableBuilder(
      column: $table.resolvedExchangeRateScaled,
      builder: (column) => ColumnOrderings(column));
}

class $$QuarantinedTransactionEntriesTableAnnotationComposer
    extends Composer<_$RinariDatabase, $QuarantinedTransactionEntriesTable> {
  $$QuarantinedTransactionEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get legacyTransactionId => $composableBuilder(
      column: $table.legacyTransactionId, builder: (column) => column);

  GeneratedColumn<String> get walletId =>
      $composableBuilder(column: $table.walletId, builder: (column) => column);

  GeneratedColumn<String> get journalId =>
      $composableBuilder(column: $table.journalId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get originalCurrencyCode => $composableBuilder(
      column: $table.originalCurrencyCode, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get rawInputText => $composableBuilder(
      column: $table.rawInputText, builder: (column) => column);

  GeneratedColumn<String> get quarantineReason => $composableBuilder(
      column: $table.quarantineReason, builder: (column) => column);

  GeneratedColumn<int> get quarantinedAt => $composableBuilder(
      column: $table.quarantinedAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get resolvedTransactionId => $composableBuilder(
      column: $table.resolvedTransactionId, builder: (column) => column);

  GeneratedColumn<String> get resolvedBy => $composableBuilder(
      column: $table.resolvedBy, builder: (column) => column);

  GeneratedColumn<int> get resolvedAt => $composableBuilder(
      column: $table.resolvedAt, builder: (column) => column);

  GeneratedColumn<int> get resolvedTimestamp => $composableBuilder(
      column: $table.resolvedTimestamp, builder: (column) => column);

  GeneratedColumn<String> get resolvedTimezoneName => $composableBuilder(
      column: $table.resolvedTimezoneName, builder: (column) => column);

  GeneratedColumn<int> get resolvedTimezoneOffsetMinutes => $composableBuilder(
      column: $table.resolvedTimezoneOffsetMinutes,
      builder: (column) => column);

  GeneratedColumn<int> get resolvedConvertedAmount => $composableBuilder(
      column: $table.resolvedConvertedAmount, builder: (column) => column);

  GeneratedColumn<int> get resolvedExchangeRateScaled => $composableBuilder(
      column: $table.resolvedExchangeRateScaled, builder: (column) => column);
}

class $$QuarantinedTransactionEntriesTableTableManager extends RootTableManager<
    _$RinariDatabase,
    $QuarantinedTransactionEntriesTable,
    QuarantinedTransactionEntry,
    $$QuarantinedTransactionEntriesTableFilterComposer,
    $$QuarantinedTransactionEntriesTableOrderingComposer,
    $$QuarantinedTransactionEntriesTableAnnotationComposer,
    $$QuarantinedTransactionEntriesTableCreateCompanionBuilder,
    $$QuarantinedTransactionEntriesTableUpdateCompanionBuilder,
    (
      QuarantinedTransactionEntry,
      BaseReferences<_$RinariDatabase, $QuarantinedTransactionEntriesTable,
          QuarantinedTransactionEntry>
    ),
    QuarantinedTransactionEntry,
    PrefetchHooks Function()> {
  $$QuarantinedTransactionEntriesTableTableManager(
      _$RinariDatabase db, $QuarantinedTransactionEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QuarantinedTransactionEntriesTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$QuarantinedTransactionEntriesTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QuarantinedTransactionEntriesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> legacyTransactionId = const Value.absent(),
            Value<String?> walletId = const Value.absent(),
            Value<String> journalId = const Value.absent(),
            Value<String?> categoryId = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<int> amount = const Value.absent(),
            Value<String> originalCurrencyCode = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String?> rawInputText = const Value.absent(),
            Value<String> quarantineReason = const Value.absent(),
            Value<int> quarantinedAt = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> resolvedTransactionId = const Value.absent(),
            Value<String?> resolvedBy = const Value.absent(),
            Value<int?> resolvedAt = const Value.absent(),
            Value<int?> resolvedTimestamp = const Value.absent(),
            Value<String?> resolvedTimezoneName = const Value.absent(),
            Value<int?> resolvedTimezoneOffsetMinutes = const Value.absent(),
            Value<int?> resolvedConvertedAmount = const Value.absent(),
            Value<int?> resolvedExchangeRateScaled = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              QuarantinedTransactionEntriesCompanion(
            id: id,
            legacyTransactionId: legacyTransactionId,
            walletId: walletId,
            journalId: journalId,
            categoryId: categoryId,
            type: type,
            amount: amount,
            originalCurrencyCode: originalCurrencyCode,
            description: description,
            rawInputText: rawInputText,
            quarantineReason: quarantineReason,
            quarantinedAt: quarantinedAt,
            status: status,
            resolvedTransactionId: resolvedTransactionId,
            resolvedBy: resolvedBy,
            resolvedAt: resolvedAt,
            resolvedTimestamp: resolvedTimestamp,
            resolvedTimezoneName: resolvedTimezoneName,
            resolvedTimezoneOffsetMinutes: resolvedTimezoneOffsetMinutes,
            resolvedConvertedAmount: resolvedConvertedAmount,
            resolvedExchangeRateScaled: resolvedExchangeRateScaled,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String legacyTransactionId,
            Value<String?> walletId = const Value.absent(),
            required String journalId,
            Value<String?> categoryId = const Value.absent(),
            required String type,
            required int amount,
            required String originalCurrencyCode,
            Value<String> description = const Value.absent(),
            Value<String?> rawInputText = const Value.absent(),
            required String quarantineReason,
            required int quarantinedAt,
            Value<String> status = const Value.absent(),
            Value<String?> resolvedTransactionId = const Value.absent(),
            Value<String?> resolvedBy = const Value.absent(),
            Value<int?> resolvedAt = const Value.absent(),
            Value<int?> resolvedTimestamp = const Value.absent(),
            Value<String?> resolvedTimezoneName = const Value.absent(),
            Value<int?> resolvedTimezoneOffsetMinutes = const Value.absent(),
            Value<int?> resolvedConvertedAmount = const Value.absent(),
            Value<int?> resolvedExchangeRateScaled = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              QuarantinedTransactionEntriesCompanion.insert(
            id: id,
            legacyTransactionId: legacyTransactionId,
            walletId: walletId,
            journalId: journalId,
            categoryId: categoryId,
            type: type,
            amount: amount,
            originalCurrencyCode: originalCurrencyCode,
            description: description,
            rawInputText: rawInputText,
            quarantineReason: quarantineReason,
            quarantinedAt: quarantinedAt,
            status: status,
            resolvedTransactionId: resolvedTransactionId,
            resolvedBy: resolvedBy,
            resolvedAt: resolvedAt,
            resolvedTimestamp: resolvedTimestamp,
            resolvedTimezoneName: resolvedTimezoneName,
            resolvedTimezoneOffsetMinutes: resolvedTimezoneOffsetMinutes,
            resolvedConvertedAmount: resolvedConvertedAmount,
            resolvedExchangeRateScaled: resolvedExchangeRateScaled,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$QuarantinedTransactionEntriesTableProcessedTableManager
    = ProcessedTableManager<
        _$RinariDatabase,
        $QuarantinedTransactionEntriesTable,
        QuarantinedTransactionEntry,
        $$QuarantinedTransactionEntriesTableFilterComposer,
        $$QuarantinedTransactionEntriesTableOrderingComposer,
        $$QuarantinedTransactionEntriesTableAnnotationComposer,
        $$QuarantinedTransactionEntriesTableCreateCompanionBuilder,
        $$QuarantinedTransactionEntriesTableUpdateCompanionBuilder,
        (
          QuarantinedTransactionEntry,
          BaseReferences<_$RinariDatabase, $QuarantinedTransactionEntriesTable,
              QuarantinedTransactionEntry>
        ),
        QuarantinedTransactionEntry,
        PrefetchHooks Function()>;
typedef $$AuditEventEntriesTableCreateCompanionBuilder
    = AuditEventEntriesCompanion Function({
  required String id,
  required String entityType,
  required String entityId,
  required String action,
  Value<String?> transactionId,
  Value<String?> walletId,
  Value<String?> journalId,
  Value<String?> quarantineId,
  Value<String?> categoryId,
  Value<String?> exchangeRateId,
  required String payloadJson,
  required int createdAt,
  Value<int> rowid,
});
typedef $$AuditEventEntriesTableUpdateCompanionBuilder
    = AuditEventEntriesCompanion Function({
  Value<String> id,
  Value<String> entityType,
  Value<String> entityId,
  Value<String> action,
  Value<String?> transactionId,
  Value<String?> walletId,
  Value<String?> journalId,
  Value<String?> quarantineId,
  Value<String?> categoryId,
  Value<String?> exchangeRateId,
  Value<String> payloadJson,
  Value<int> createdAt,
  Value<int> rowid,
});

class $$AuditEventEntriesTableFilterComposer
    extends Composer<_$RinariDatabase, $AuditEventEntriesTable> {
  $$AuditEventEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityId => $composableBuilder(
      column: $table.entityId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get action => $composableBuilder(
      column: $table.action, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get transactionId => $composableBuilder(
      column: $table.transactionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get walletId => $composableBuilder(
      column: $table.walletId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get journalId => $composableBuilder(
      column: $table.journalId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get quarantineId => $composableBuilder(
      column: $table.quarantineId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get exchangeRateId => $composableBuilder(
      column: $table.exchangeRateId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$AuditEventEntriesTableOrderingComposer
    extends Composer<_$RinariDatabase, $AuditEventEntriesTable> {
  $$AuditEventEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityId => $composableBuilder(
      column: $table.entityId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get action => $composableBuilder(
      column: $table.action, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get transactionId => $composableBuilder(
      column: $table.transactionId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get walletId => $composableBuilder(
      column: $table.walletId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get journalId => $composableBuilder(
      column: $table.journalId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get quarantineId => $composableBuilder(
      column: $table.quarantineId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get exchangeRateId => $composableBuilder(
      column: $table.exchangeRateId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$AuditEventEntriesTableAnnotationComposer
    extends Composer<_$RinariDatabase, $AuditEventEntriesTable> {
  $$AuditEventEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get transactionId => $composableBuilder(
      column: $table.transactionId, builder: (column) => column);

  GeneratedColumn<String> get walletId =>
      $composableBuilder(column: $table.walletId, builder: (column) => column);

  GeneratedColumn<String> get journalId =>
      $composableBuilder(column: $table.journalId, builder: (column) => column);

  GeneratedColumn<String> get quarantineId => $composableBuilder(
      column: $table.quarantineId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get exchangeRateId => $composableBuilder(
      column: $table.exchangeRateId, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$AuditEventEntriesTableTableManager extends RootTableManager<
    _$RinariDatabase,
    $AuditEventEntriesTable,
    AuditEventEntry,
    $$AuditEventEntriesTableFilterComposer,
    $$AuditEventEntriesTableOrderingComposer,
    $$AuditEventEntriesTableAnnotationComposer,
    $$AuditEventEntriesTableCreateCompanionBuilder,
    $$AuditEventEntriesTableUpdateCompanionBuilder,
    (
      AuditEventEntry,
      BaseReferences<_$RinariDatabase, $AuditEventEntriesTable, AuditEventEntry>
    ),
    AuditEventEntry,
    PrefetchHooks Function()> {
  $$AuditEventEntriesTableTableManager(
      _$RinariDatabase db, $AuditEventEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AuditEventEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AuditEventEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AuditEventEntriesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> entityType = const Value.absent(),
            Value<String> entityId = const Value.absent(),
            Value<String> action = const Value.absent(),
            Value<String?> transactionId = const Value.absent(),
            Value<String?> walletId = const Value.absent(),
            Value<String?> journalId = const Value.absent(),
            Value<String?> quarantineId = const Value.absent(),
            Value<String?> categoryId = const Value.absent(),
            Value<String?> exchangeRateId = const Value.absent(),
            Value<String> payloadJson = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AuditEventEntriesCompanion(
            id: id,
            entityType: entityType,
            entityId: entityId,
            action: action,
            transactionId: transactionId,
            walletId: walletId,
            journalId: journalId,
            quarantineId: quarantineId,
            categoryId: categoryId,
            exchangeRateId: exchangeRateId,
            payloadJson: payloadJson,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String entityType,
            required String entityId,
            required String action,
            Value<String?> transactionId = const Value.absent(),
            Value<String?> walletId = const Value.absent(),
            Value<String?> journalId = const Value.absent(),
            Value<String?> quarantineId = const Value.absent(),
            Value<String?> categoryId = const Value.absent(),
            Value<String?> exchangeRateId = const Value.absent(),
            required String payloadJson,
            required int createdAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              AuditEventEntriesCompanion.insert(
            id: id,
            entityType: entityType,
            entityId: entityId,
            action: action,
            transactionId: transactionId,
            walletId: walletId,
            journalId: journalId,
            quarantineId: quarantineId,
            categoryId: categoryId,
            exchangeRateId: exchangeRateId,
            payloadJson: payloadJson,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AuditEventEntriesTableProcessedTableManager = ProcessedTableManager<
    _$RinariDatabase,
    $AuditEventEntriesTable,
    AuditEventEntry,
    $$AuditEventEntriesTableFilterComposer,
    $$AuditEventEntriesTableOrderingComposer,
    $$AuditEventEntriesTableAnnotationComposer,
    $$AuditEventEntriesTableCreateCompanionBuilder,
    $$AuditEventEntriesTableUpdateCompanionBuilder,
    (
      AuditEventEntry,
      BaseReferences<_$RinariDatabase, $AuditEventEntriesTable, AuditEventEntry>
    ),
    AuditEventEntry,
    PrefetchHooks Function()>;

class $RinariDatabaseManager {
  final _$RinariDatabase _db;
  $RinariDatabaseManager(this._db);
  $$JournalContextEntriesTableTableManager get journalContextEntries =>
      $$JournalContextEntriesTableTableManager(_db, _db.journalContextEntries);
  $$CategoryEntriesTableTableManager get categoryEntries =>
      $$CategoryEntriesTableTableManager(_db, _db.categoryEntries);
  $$WalletEntriesTableTableManager get walletEntries =>
      $$WalletEntriesTableTableManager(_db, _db.walletEntries);
  $$ExchangeRateEntriesTableTableManager get exchangeRateEntries =>
      $$ExchangeRateEntriesTableTableManager(_db, _db.exchangeRateEntries);
  $$TransactionEntriesTableTableManager get transactionEntries =>
      $$TransactionEntriesTableTableManager(_db, _db.transactionEntries);
  $$QuarantinedTransactionEntriesTableTableManager
      get quarantinedTransactionEntries =>
          $$QuarantinedTransactionEntriesTableTableManager(
              _db, _db.quarantinedTransactionEntries);
  $$AuditEventEntriesTableTableManager get auditEventEntries =>
      $$AuditEventEntriesTableTableManager(_db, _db.auditEventEntries);
}
