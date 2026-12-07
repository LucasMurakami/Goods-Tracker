// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attentionDaysMeta = const VerificationMeta(
    'attentionDays',
  );
  @override
  late final GeneratedColumn<int> attentionDays = GeneratedColumn<int>(
    'attention_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urgentDaysMeta = const VerificationMeta(
    'urgentDays',
  );
  @override
  late final GeneratedColumn<int> urgentDays = GeneratedColumn<int>(
    'urgent_days',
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    key,
    attentionDays,
    urgentDays,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<Category> instance, {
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
    if (data.containsKey('attention_days')) {
      context.handle(
        _attentionDaysMeta,
        attentionDays.isAcceptableOrUnknown(
          data['attention_days']!,
          _attentionDaysMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_attentionDaysMeta);
    }
    if (data.containsKey('urgent_days')) {
      context.handle(
        _urgentDaysMeta,
        urgentDays.isAcceptableOrUnknown(data['urgent_days']!, _urgentDaysMeta),
      );
    } else if (isInserting) {
      context.missing(_urgentDaysMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      attentionDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attention_days'],
      )!,
      urgentDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}urgent_days'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class Category extends DataClass implements Insertable<Category> {
  final String key;
  final int attentionDays;
  final int urgentDays;
  final int sortOrder;
  const Category({
    required this.key,
    required this.attentionDays,
    required this.urgentDays,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['attention_days'] = Variable<int>(attentionDays);
    map['urgent_days'] = Variable<int>(urgentDays);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      key: Value(key),
      attentionDays: Value(attentionDays),
      urgentDays: Value(urgentDays),
      sortOrder: Value(sortOrder),
    );
  }

  factory Category.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      key: serializer.fromJson<String>(json['key']),
      attentionDays: serializer.fromJson<int>(json['attentionDays']),
      urgentDays: serializer.fromJson<int>(json['urgentDays']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'attentionDays': serializer.toJson<int>(attentionDays),
      'urgentDays': serializer.toJson<int>(urgentDays),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Category copyWith({
    String? key,
    int? attentionDays,
    int? urgentDays,
    int? sortOrder,
  }) => Category(
    key: key ?? this.key,
    attentionDays: attentionDays ?? this.attentionDays,
    urgentDays: urgentDays ?? this.urgentDays,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      key: data.key.present ? data.key.value : this.key,
      attentionDays: data.attentionDays.present
          ? data.attentionDays.value
          : this.attentionDays,
      urgentDays: data.urgentDays.present
          ? data.urgentDays.value
          : this.urgentDays,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('key: $key, ')
          ..write('attentionDays: $attentionDays, ')
          ..write('urgentDays: $urgentDays, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, attentionDays, urgentDays, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.key == this.key &&
          other.attentionDays == this.attentionDays &&
          other.urgentDays == this.urgentDays &&
          other.sortOrder == this.sortOrder);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<String> key;
  final Value<int> attentionDays;
  final Value<int> urgentDays;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.key = const Value.absent(),
    this.attentionDays = const Value.absent(),
    this.urgentDays = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String key,
    required int attentionDays,
    required int urgentDays,
    required int sortOrder,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       attentionDays = Value(attentionDays),
       urgentDays = Value(urgentDays),
       sortOrder = Value(sortOrder);
  static Insertable<Category> custom({
    Expression<String>? key,
    Expression<int>? attentionDays,
    Expression<int>? urgentDays,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (attentionDays != null) 'attention_days': attentionDays,
      if (urgentDays != null) 'urgent_days': urgentDays,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? key,
    Value<int>? attentionDays,
    Value<int>? urgentDays,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      key: key ?? this.key,
      attentionDays: attentionDays ?? this.attentionDays,
      urgentDays: urgentDays ?? this.urgentDays,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (attentionDays.present) {
      map['attention_days'] = Variable<int>(attentionDays.value);
    }
    if (urgentDays.present) {
      map['urgent_days'] = Variable<int>(urgentDays.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('key: $key, ')
          ..write('attentionDays: $attentionDays, ')
          ..write('urgentDays: $urgentDays, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductsTable extends Products with TableInfo<$ProductsTable, Product> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quantityLabelMeta = const VerificationMeta(
    'quantityLabel',
  );
  @override
  late final GeneratedColumn<String> quantityLabel = GeneratedColumn<String>(
    'quantity_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageUrlMeta = const VerificationMeta(
    'imageUrl',
  );
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
    'image_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryKeyMeta = const VerificationMeta(
    'categoryKey',
  );
  @override
  late final GeneratedColumn<String> categoryKey = GeneratedColumn<String>(
    'category_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories ("key")',
    ),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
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
  static const VerificationMeta _pantryIdMeta = const VerificationMeta(
    'pantryId',
  );
  @override
  late final GeneratedColumn<String> pantryId = GeneratedColumn<String>(
    'pantry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('personal'),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => const Uuid().v4(),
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
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fieldTsJsonMeta = const VerificationMeta(
    'fieldTsJson',
  );
  @override
  late final GeneratedColumn<String> fieldTsJson = GeneratedColumn<String>(
    'field_ts_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    barcode,
    name,
    brand,
    quantityLabel,
    imageUrl,
    photoPath,
    categoryKey,
    source,
    createdAt,
    pantryId,
    syncId,
    updatedAt,
    deletedAt,
    fieldTsJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'products';
  @override
  VerificationContext validateIntegrity(
    Insertable<Product> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    }
    if (data.containsKey('quantity_label')) {
      context.handle(
        _quantityLabelMeta,
        quantityLabel.isAcceptableOrUnknown(
          data['quantity_label']!,
          _quantityLabelMeta,
        ),
      );
    }
    if (data.containsKey('image_url')) {
      context.handle(
        _imageUrlMeta,
        imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta),
      );
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('category_key')) {
      context.handle(
        _categoryKeyMeta,
        categoryKey.isAcceptableOrUnknown(
          data['category_key']!,
          _categoryKeyMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('pantry_id')) {
      context.handle(
        _pantryIdMeta,
        pantryId.isAcceptableOrUnknown(data['pantry_id']!, _pantryIdMeta),
      );
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('field_ts_json')) {
      context.handle(
        _fieldTsJsonMeta,
        fieldTsJson.isAcceptableOrUnknown(
          data['field_ts_json']!,
          _fieldTsJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Product map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Product(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      ),
      quantityLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quantity_label'],
      ),
      imageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_url'],
      ),
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      categoryKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_key'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      pantryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pantry_id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      fieldTsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_ts_json'],
      ),
    );
  }

  @override
  $ProductsTable createAlias(String alias) {
    return $ProductsTable(attachedDatabase, alias);
  }
}

class Product extends DataClass implements Insertable<Product> {
  final int id;
  final String? barcode;
  final String name;
  final String? brand;
  final String? quantityLabel;
  final String? imageUrl;
  final String? photoPath;
  final String? categoryKey;
  final String source;
  final DateTime createdAt;
  final String pantryId;
  final String syncId;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? fieldTsJson;
  const Product({
    required this.id,
    this.barcode,
    required this.name,
    this.brand,
    this.quantityLabel,
    this.imageUrl,
    this.photoPath,
    this.categoryKey,
    required this.source,
    required this.createdAt,
    required this.pantryId,
    required this.syncId,
    required this.updatedAt,
    this.deletedAt,
    this.fieldTsJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || brand != null) {
      map['brand'] = Variable<String>(brand);
    }
    if (!nullToAbsent || quantityLabel != null) {
      map['quantity_label'] = Variable<String>(quantityLabel);
    }
    if (!nullToAbsent || imageUrl != null) {
      map['image_url'] = Variable<String>(imageUrl);
    }
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || categoryKey != null) {
      map['category_key'] = Variable<String>(categoryKey);
    }
    map['source'] = Variable<String>(source);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['pantry_id'] = Variable<String>(pantryId);
    map['sync_id'] = Variable<String>(syncId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    if (!nullToAbsent || fieldTsJson != null) {
      map['field_ts_json'] = Variable<String>(fieldTsJson);
    }
    return map;
  }

  ProductsCompanion toCompanion(bool nullToAbsent) {
    return ProductsCompanion(
      id: Value(id),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      name: Value(name),
      brand: brand == null && nullToAbsent
          ? const Value.absent()
          : Value(brand),
      quantityLabel: quantityLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(quantityLabel),
      imageUrl: imageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(imageUrl),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      categoryKey: categoryKey == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryKey),
      source: Value(source),
      createdAt: Value(createdAt),
      pantryId: Value(pantryId),
      syncId: Value(syncId),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      fieldTsJson: fieldTsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(fieldTsJson),
    );
  }

  factory Product.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Product(
      id: serializer.fromJson<int>(json['id']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      name: serializer.fromJson<String>(json['name']),
      brand: serializer.fromJson<String?>(json['brand']),
      quantityLabel: serializer.fromJson<String?>(json['quantityLabel']),
      imageUrl: serializer.fromJson<String?>(json['imageUrl']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      categoryKey: serializer.fromJson<String?>(json['categoryKey']),
      source: serializer.fromJson<String>(json['source']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      pantryId: serializer.fromJson<String>(json['pantryId']),
      syncId: serializer.fromJson<String>(json['syncId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      fieldTsJson: serializer.fromJson<String?>(json['fieldTsJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'barcode': serializer.toJson<String?>(barcode),
      'name': serializer.toJson<String>(name),
      'brand': serializer.toJson<String?>(brand),
      'quantityLabel': serializer.toJson<String?>(quantityLabel),
      'imageUrl': serializer.toJson<String?>(imageUrl),
      'photoPath': serializer.toJson<String?>(photoPath),
      'categoryKey': serializer.toJson<String?>(categoryKey),
      'source': serializer.toJson<String>(source),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'pantryId': serializer.toJson<String>(pantryId),
      'syncId': serializer.toJson<String>(syncId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'fieldTsJson': serializer.toJson<String?>(fieldTsJson),
    };
  }

  Product copyWith({
    int? id,
    Value<String?> barcode = const Value.absent(),
    String? name,
    Value<String?> brand = const Value.absent(),
    Value<String?> quantityLabel = const Value.absent(),
    Value<String?> imageUrl = const Value.absent(),
    Value<String?> photoPath = const Value.absent(),
    Value<String?> categoryKey = const Value.absent(),
    String? source,
    DateTime? createdAt,
    String? pantryId,
    String? syncId,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    Value<String?> fieldTsJson = const Value.absent(),
  }) => Product(
    id: id ?? this.id,
    barcode: barcode.present ? barcode.value : this.barcode,
    name: name ?? this.name,
    brand: brand.present ? brand.value : this.brand,
    quantityLabel: quantityLabel.present
        ? quantityLabel.value
        : this.quantityLabel,
    imageUrl: imageUrl.present ? imageUrl.value : this.imageUrl,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    categoryKey: categoryKey.present ? categoryKey.value : this.categoryKey,
    source: source ?? this.source,
    createdAt: createdAt ?? this.createdAt,
    pantryId: pantryId ?? this.pantryId,
    syncId: syncId ?? this.syncId,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    fieldTsJson: fieldTsJson.present ? fieldTsJson.value : this.fieldTsJson,
  );
  Product copyWithCompanion(ProductsCompanion data) {
    return Product(
      id: data.id.present ? data.id.value : this.id,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      name: data.name.present ? data.name.value : this.name,
      brand: data.brand.present ? data.brand.value : this.brand,
      quantityLabel: data.quantityLabel.present
          ? data.quantityLabel.value
          : this.quantityLabel,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      categoryKey: data.categoryKey.present
          ? data.categoryKey.value
          : this.categoryKey,
      source: data.source.present ? data.source.value : this.source,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      pantryId: data.pantryId.present ? data.pantryId.value : this.pantryId,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      fieldTsJson: data.fieldTsJson.present
          ? data.fieldTsJson.value
          : this.fieldTsJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Product(')
          ..write('id: $id, ')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('quantityLabel: $quantityLabel, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('photoPath: $photoPath, ')
          ..write('categoryKey: $categoryKey, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt, ')
          ..write('pantryId: $pantryId, ')
          ..write('syncId: $syncId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('fieldTsJson: $fieldTsJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    barcode,
    name,
    brand,
    quantityLabel,
    imageUrl,
    photoPath,
    categoryKey,
    source,
    createdAt,
    pantryId,
    syncId,
    updatedAt,
    deletedAt,
    fieldTsJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Product &&
          other.id == this.id &&
          other.barcode == this.barcode &&
          other.name == this.name &&
          other.brand == this.brand &&
          other.quantityLabel == this.quantityLabel &&
          other.imageUrl == this.imageUrl &&
          other.photoPath == this.photoPath &&
          other.categoryKey == this.categoryKey &&
          other.source == this.source &&
          other.createdAt == this.createdAt &&
          other.pantryId == this.pantryId &&
          other.syncId == this.syncId &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.fieldTsJson == this.fieldTsJson);
}

class ProductsCompanion extends UpdateCompanion<Product> {
  final Value<int> id;
  final Value<String?> barcode;
  final Value<String> name;
  final Value<String?> brand;
  final Value<String?> quantityLabel;
  final Value<String?> imageUrl;
  final Value<String?> photoPath;
  final Value<String?> categoryKey;
  final Value<String> source;
  final Value<DateTime> createdAt;
  final Value<String> pantryId;
  final Value<String> syncId;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String?> fieldTsJson;
  const ProductsCompanion({
    this.id = const Value.absent(),
    this.barcode = const Value.absent(),
    this.name = const Value.absent(),
    this.brand = const Value.absent(),
    this.quantityLabel = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.categoryKey = const Value.absent(),
    this.source = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.pantryId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.fieldTsJson = const Value.absent(),
  });
  ProductsCompanion.insert({
    this.id = const Value.absent(),
    this.barcode = const Value.absent(),
    required String name,
    this.brand = const Value.absent(),
    this.quantityLabel = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.categoryKey = const Value.absent(),
    this.source = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.pantryId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.fieldTsJson = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Product> custom({
    Expression<int>? id,
    Expression<String>? barcode,
    Expression<String>? name,
    Expression<String>? brand,
    Expression<String>? quantityLabel,
    Expression<String>? imageUrl,
    Expression<String>? photoPath,
    Expression<String>? categoryKey,
    Expression<String>? source,
    Expression<DateTime>? createdAt,
    Expression<String>? pantryId,
    Expression<String>? syncId,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<String>? fieldTsJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (barcode != null) 'barcode': barcode,
      if (name != null) 'name': name,
      if (brand != null) 'brand': brand,
      if (quantityLabel != null) 'quantity_label': quantityLabel,
      if (imageUrl != null) 'image_url': imageUrl,
      if (photoPath != null) 'photo_path': photoPath,
      if (categoryKey != null) 'category_key': categoryKey,
      if (source != null) 'source': source,
      if (createdAt != null) 'created_at': createdAt,
      if (pantryId != null) 'pantry_id': pantryId,
      if (syncId != null) 'sync_id': syncId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (fieldTsJson != null) 'field_ts_json': fieldTsJson,
    });
  }

  ProductsCompanion copyWith({
    Value<int>? id,
    Value<String?>? barcode,
    Value<String>? name,
    Value<String?>? brand,
    Value<String?>? quantityLabel,
    Value<String?>? imageUrl,
    Value<String?>? photoPath,
    Value<String?>? categoryKey,
    Value<String>? source,
    Value<DateTime>? createdAt,
    Value<String>? pantryId,
    Value<String>? syncId,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String?>? fieldTsJson,
  }) {
    return ProductsCompanion(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      quantityLabel: quantityLabel ?? this.quantityLabel,
      imageUrl: imageUrl ?? this.imageUrl,
      photoPath: photoPath ?? this.photoPath,
      categoryKey: categoryKey ?? this.categoryKey,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      pantryId: pantryId ?? this.pantryId,
      syncId: syncId ?? this.syncId,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      fieldTsJson: fieldTsJson ?? this.fieldTsJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (quantityLabel.present) {
      map['quantity_label'] = Variable<String>(quantityLabel.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (categoryKey.present) {
      map['category_key'] = Variable<String>(categoryKey.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (pantryId.present) {
      map['pantry_id'] = Variable<String>(pantryId.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (fieldTsJson.present) {
      map['field_ts_json'] = Variable<String>(fieldTsJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductsCompanion(')
          ..write('id: $id, ')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('quantityLabel: $quantityLabel, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('photoPath: $photoPath, ')
          ..write('categoryKey: $categoryKey, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt, ')
          ..write('pantryId: $pantryId, ')
          ..write('syncId: $syncId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('fieldTsJson: $fieldTsJson')
          ..write(')'))
        .toString();
  }
}

class $PantryItemsTable extends PantryItems
    with TableInfo<$PantryItemsTable, PantryItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PantryItemsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<int> productId = GeneratedColumn<int>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _priceCentsMeta = const VerificationMeta(
    'priceCents',
  );
  @override
  late final GeneratedColumn<int> priceCents = GeneratedColumn<int>(
    'price_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expirationDateMeta = const VerificationMeta(
    'expirationDate',
  );
  @override
  late final GeneratedColumn<DateTime> expirationDate =
      GeneratedColumn<DateTime>(
        'expiration_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _locationMeta = const VerificationMeta(
    'location',
  );
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
    'location',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pantry'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('active'),
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _closedAtMeta = const VerificationMeta(
    'closedAt',
  );
  @override
  late final GeneratedColumn<DateTime> closedAt = GeneratedColumn<DateTime>(
    'closed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fullnessPercentMeta = const VerificationMeta(
    'fullnessPercent',
  );
  @override
  late final GeneratedColumn<int> fullnessPercent = GeneratedColumn<int>(
    'fullness_percent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(100),
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta(
    'openedAt',
  );
  @override
  late final GeneratedColumn<DateTime> openedAt = GeneratedColumn<DateTime>(
    'opened_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pantryIdMeta = const VerificationMeta(
    'pantryId',
  );
  @override
  late final GeneratedColumn<String> pantryId = GeneratedColumn<String>(
    'pantry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('personal'),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => const Uuid().v4(),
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
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedByNameMeta = const VerificationMeta(
    'updatedByName',
  );
  @override
  late final GeneratedColumn<String> updatedByName = GeneratedColumn<String>(
    'updated_by_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fieldTsJsonMeta = const VerificationMeta(
    'fieldTsJson',
  );
  @override
  late final GeneratedColumn<String> fieldTsJson = GeneratedColumn<String>(
    'field_ts_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    quantity,
    priceCents,
    expirationDate,
    location,
    status,
    addedAt,
    closedAt,
    fullnessPercent,
    openedAt,
    pantryId,
    syncId,
    updatedAt,
    deletedAt,
    updatedByName,
    fieldTsJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pantry_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<PantryItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    }
    if (data.containsKey('price_cents')) {
      context.handle(
        _priceCentsMeta,
        priceCents.isAcceptableOrUnknown(data['price_cents']!, _priceCentsMeta),
      );
    }
    if (data.containsKey('expiration_date')) {
      context.handle(
        _expirationDateMeta,
        expirationDate.isAcceptableOrUnknown(
          data['expiration_date']!,
          _expirationDateMeta,
        ),
      );
    }
    if (data.containsKey('location')) {
      context.handle(
        _locationMeta,
        location.isAcceptableOrUnknown(data['location']!, _locationMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    }
    if (data.containsKey('closed_at')) {
      context.handle(
        _closedAtMeta,
        closedAt.isAcceptableOrUnknown(data['closed_at']!, _closedAtMeta),
      );
    }
    if (data.containsKey('fullness_percent')) {
      context.handle(
        _fullnessPercentMeta,
        fullnessPercent.isAcceptableOrUnknown(
          data['fullness_percent']!,
          _fullnessPercentMeta,
        ),
      );
    }
    if (data.containsKey('opened_at')) {
      context.handle(
        _openedAtMeta,
        openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta),
      );
    }
    if (data.containsKey('pantry_id')) {
      context.handle(
        _pantryIdMeta,
        pantryId.isAcceptableOrUnknown(data['pantry_id']!, _pantryIdMeta),
      );
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('updated_by_name')) {
      context.handle(
        _updatedByNameMeta,
        updatedByName.isAcceptableOrUnknown(
          data['updated_by_name']!,
          _updatedByNameMeta,
        ),
      );
    }
    if (data.containsKey('field_ts_json')) {
      context.handle(
        _fieldTsJsonMeta,
        fieldTsJson.isAcceptableOrUnknown(
          data['field_ts_json']!,
          _fieldTsJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PantryItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PantryItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}product_id'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity'],
      )!,
      priceCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price_cents'],
      ),
      expirationDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expiration_date'],
      ),
      location: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      closedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}closed_at'],
      ),
      fullnessPercent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fullness_percent'],
      )!,
      openedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}opened_at'],
      ),
      pantryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pantry_id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      updatedByName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by_name'],
      ),
      fieldTsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_ts_json'],
      ),
    );
  }

  @override
  $PantryItemsTable createAlias(String alias) {
    return $PantryItemsTable(attachedDatabase, alias);
  }
}

class PantryItem extends DataClass implements Insertable<PantryItem> {
  final int id;
  final int productId;
  final int quantity;
  final int? priceCents;
  final DateTime? expirationDate;
  final String location;
  final String status;
  final DateTime addedAt;
  final DateTime? closedAt;
  final int fullnessPercent;
  final DateTime? openedAt;
  final String pantryId;
  final String syncId;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? updatedByName;
  final String? fieldTsJson;
  const PantryItem({
    required this.id,
    required this.productId,
    required this.quantity,
    this.priceCents,
    this.expirationDate,
    required this.location,
    required this.status,
    required this.addedAt,
    this.closedAt,
    required this.fullnessPercent,
    this.openedAt,
    required this.pantryId,
    required this.syncId,
    required this.updatedAt,
    this.deletedAt,
    this.updatedByName,
    this.fieldTsJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['product_id'] = Variable<int>(productId);
    map['quantity'] = Variable<int>(quantity);
    if (!nullToAbsent || priceCents != null) {
      map['price_cents'] = Variable<int>(priceCents);
    }
    if (!nullToAbsent || expirationDate != null) {
      map['expiration_date'] = Variable<DateTime>(expirationDate);
    }
    map['location'] = Variable<String>(location);
    map['status'] = Variable<String>(status);
    map['added_at'] = Variable<DateTime>(addedAt);
    if (!nullToAbsent || closedAt != null) {
      map['closed_at'] = Variable<DateTime>(closedAt);
    }
    map['fullness_percent'] = Variable<int>(fullnessPercent);
    if (!nullToAbsent || openedAt != null) {
      map['opened_at'] = Variable<DateTime>(openedAt);
    }
    map['pantry_id'] = Variable<String>(pantryId);
    map['sync_id'] = Variable<String>(syncId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    if (!nullToAbsent || updatedByName != null) {
      map['updated_by_name'] = Variable<String>(updatedByName);
    }
    if (!nullToAbsent || fieldTsJson != null) {
      map['field_ts_json'] = Variable<String>(fieldTsJson);
    }
    return map;
  }

  PantryItemsCompanion toCompanion(bool nullToAbsent) {
    return PantryItemsCompanion(
      id: Value(id),
      productId: Value(productId),
      quantity: Value(quantity),
      priceCents: priceCents == null && nullToAbsent
          ? const Value.absent()
          : Value(priceCents),
      expirationDate: expirationDate == null && nullToAbsent
          ? const Value.absent()
          : Value(expirationDate),
      location: Value(location),
      status: Value(status),
      addedAt: Value(addedAt),
      closedAt: closedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(closedAt),
      fullnessPercent: Value(fullnessPercent),
      openedAt: openedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(openedAt),
      pantryId: Value(pantryId),
      syncId: Value(syncId),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      updatedByName: updatedByName == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedByName),
      fieldTsJson: fieldTsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(fieldTsJson),
    );
  }

  factory PantryItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PantryItem(
      id: serializer.fromJson<int>(json['id']),
      productId: serializer.fromJson<int>(json['productId']),
      quantity: serializer.fromJson<int>(json['quantity']),
      priceCents: serializer.fromJson<int?>(json['priceCents']),
      expirationDate: serializer.fromJson<DateTime?>(json['expirationDate']),
      location: serializer.fromJson<String>(json['location']),
      status: serializer.fromJson<String>(json['status']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      closedAt: serializer.fromJson<DateTime?>(json['closedAt']),
      fullnessPercent: serializer.fromJson<int>(json['fullnessPercent']),
      openedAt: serializer.fromJson<DateTime?>(json['openedAt']),
      pantryId: serializer.fromJson<String>(json['pantryId']),
      syncId: serializer.fromJson<String>(json['syncId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      updatedByName: serializer.fromJson<String?>(json['updatedByName']),
      fieldTsJson: serializer.fromJson<String?>(json['fieldTsJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'productId': serializer.toJson<int>(productId),
      'quantity': serializer.toJson<int>(quantity),
      'priceCents': serializer.toJson<int?>(priceCents),
      'expirationDate': serializer.toJson<DateTime?>(expirationDate),
      'location': serializer.toJson<String>(location),
      'status': serializer.toJson<String>(status),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'closedAt': serializer.toJson<DateTime?>(closedAt),
      'fullnessPercent': serializer.toJson<int>(fullnessPercent),
      'openedAt': serializer.toJson<DateTime?>(openedAt),
      'pantryId': serializer.toJson<String>(pantryId),
      'syncId': serializer.toJson<String>(syncId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'updatedByName': serializer.toJson<String?>(updatedByName),
      'fieldTsJson': serializer.toJson<String?>(fieldTsJson),
    };
  }

  PantryItem copyWith({
    int? id,
    int? productId,
    int? quantity,
    Value<int?> priceCents = const Value.absent(),
    Value<DateTime?> expirationDate = const Value.absent(),
    String? location,
    String? status,
    DateTime? addedAt,
    Value<DateTime?> closedAt = const Value.absent(),
    int? fullnessPercent,
    Value<DateTime?> openedAt = const Value.absent(),
    String? pantryId,
    String? syncId,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    Value<String?> updatedByName = const Value.absent(),
    Value<String?> fieldTsJson = const Value.absent(),
  }) => PantryItem(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    quantity: quantity ?? this.quantity,
    priceCents: priceCents.present ? priceCents.value : this.priceCents,
    expirationDate: expirationDate.present
        ? expirationDate.value
        : this.expirationDate,
    location: location ?? this.location,
    status: status ?? this.status,
    addedAt: addedAt ?? this.addedAt,
    closedAt: closedAt.present ? closedAt.value : this.closedAt,
    fullnessPercent: fullnessPercent ?? this.fullnessPercent,
    openedAt: openedAt.present ? openedAt.value : this.openedAt,
    pantryId: pantryId ?? this.pantryId,
    syncId: syncId ?? this.syncId,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    updatedByName: updatedByName.present
        ? updatedByName.value
        : this.updatedByName,
    fieldTsJson: fieldTsJson.present ? fieldTsJson.value : this.fieldTsJson,
  );
  PantryItem copyWithCompanion(PantryItemsCompanion data) {
    return PantryItem(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      priceCents: data.priceCents.present
          ? data.priceCents.value
          : this.priceCents,
      expirationDate: data.expirationDate.present
          ? data.expirationDate.value
          : this.expirationDate,
      location: data.location.present ? data.location.value : this.location,
      status: data.status.present ? data.status.value : this.status,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      closedAt: data.closedAt.present ? data.closedAt.value : this.closedAt,
      fullnessPercent: data.fullnessPercent.present
          ? data.fullnessPercent.value
          : this.fullnessPercent,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
      pantryId: data.pantryId.present ? data.pantryId.value : this.pantryId,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      updatedByName: data.updatedByName.present
          ? data.updatedByName.value
          : this.updatedByName,
      fieldTsJson: data.fieldTsJson.present
          ? data.fieldTsJson.value
          : this.fieldTsJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PantryItem(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('quantity: $quantity, ')
          ..write('priceCents: $priceCents, ')
          ..write('expirationDate: $expirationDate, ')
          ..write('location: $location, ')
          ..write('status: $status, ')
          ..write('addedAt: $addedAt, ')
          ..write('closedAt: $closedAt, ')
          ..write('fullnessPercent: $fullnessPercent, ')
          ..write('openedAt: $openedAt, ')
          ..write('pantryId: $pantryId, ')
          ..write('syncId: $syncId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('updatedByName: $updatedByName, ')
          ..write('fieldTsJson: $fieldTsJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    quantity,
    priceCents,
    expirationDate,
    location,
    status,
    addedAt,
    closedAt,
    fullnessPercent,
    openedAt,
    pantryId,
    syncId,
    updatedAt,
    deletedAt,
    updatedByName,
    fieldTsJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PantryItem &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.quantity == this.quantity &&
          other.priceCents == this.priceCents &&
          other.expirationDate == this.expirationDate &&
          other.location == this.location &&
          other.status == this.status &&
          other.addedAt == this.addedAt &&
          other.closedAt == this.closedAt &&
          other.fullnessPercent == this.fullnessPercent &&
          other.openedAt == this.openedAt &&
          other.pantryId == this.pantryId &&
          other.syncId == this.syncId &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.updatedByName == this.updatedByName &&
          other.fieldTsJson == this.fieldTsJson);
}

class PantryItemsCompanion extends UpdateCompanion<PantryItem> {
  final Value<int> id;
  final Value<int> productId;
  final Value<int> quantity;
  final Value<int?> priceCents;
  final Value<DateTime?> expirationDate;
  final Value<String> location;
  final Value<String> status;
  final Value<DateTime> addedAt;
  final Value<DateTime?> closedAt;
  final Value<int> fullnessPercent;
  final Value<DateTime?> openedAt;
  final Value<String> pantryId;
  final Value<String> syncId;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String?> updatedByName;
  final Value<String?> fieldTsJson;
  const PantryItemsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.quantity = const Value.absent(),
    this.priceCents = const Value.absent(),
    this.expirationDate = const Value.absent(),
    this.location = const Value.absent(),
    this.status = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.fullnessPercent = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.pantryId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.updatedByName = const Value.absent(),
    this.fieldTsJson = const Value.absent(),
  });
  PantryItemsCompanion.insert({
    this.id = const Value.absent(),
    required int productId,
    this.quantity = const Value.absent(),
    this.priceCents = const Value.absent(),
    this.expirationDate = const Value.absent(),
    this.location = const Value.absent(),
    this.status = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.fullnessPercent = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.pantryId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.updatedByName = const Value.absent(),
    this.fieldTsJson = const Value.absent(),
  }) : productId = Value(productId);
  static Insertable<PantryItem> custom({
    Expression<int>? id,
    Expression<int>? productId,
    Expression<int>? quantity,
    Expression<int>? priceCents,
    Expression<DateTime>? expirationDate,
    Expression<String>? location,
    Expression<String>? status,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? closedAt,
    Expression<int>? fullnessPercent,
    Expression<DateTime>? openedAt,
    Expression<String>? pantryId,
    Expression<String>? syncId,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<String>? updatedByName,
    Expression<String>? fieldTsJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (quantity != null) 'quantity': quantity,
      if (priceCents != null) 'price_cents': priceCents,
      if (expirationDate != null) 'expiration_date': expirationDate,
      if (location != null) 'location': location,
      if (status != null) 'status': status,
      if (addedAt != null) 'added_at': addedAt,
      if (closedAt != null) 'closed_at': closedAt,
      if (fullnessPercent != null) 'fullness_percent': fullnessPercent,
      if (openedAt != null) 'opened_at': openedAt,
      if (pantryId != null) 'pantry_id': pantryId,
      if (syncId != null) 'sync_id': syncId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (updatedByName != null) 'updated_by_name': updatedByName,
      if (fieldTsJson != null) 'field_ts_json': fieldTsJson,
    });
  }

  PantryItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? productId,
    Value<int>? quantity,
    Value<int?>? priceCents,
    Value<DateTime?>? expirationDate,
    Value<String>? location,
    Value<String>? status,
    Value<DateTime>? addedAt,
    Value<DateTime?>? closedAt,
    Value<int>? fullnessPercent,
    Value<DateTime?>? openedAt,
    Value<String>? pantryId,
    Value<String>? syncId,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String?>? updatedByName,
    Value<String?>? fieldTsJson,
  }) {
    return PantryItemsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      priceCents: priceCents ?? this.priceCents,
      expirationDate: expirationDate ?? this.expirationDate,
      location: location ?? this.location,
      status: status ?? this.status,
      addedAt: addedAt ?? this.addedAt,
      closedAt: closedAt ?? this.closedAt,
      fullnessPercent: fullnessPercent ?? this.fullnessPercent,
      openedAt: openedAt ?? this.openedAt,
      pantryId: pantryId ?? this.pantryId,
      syncId: syncId ?? this.syncId,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      updatedByName: updatedByName ?? this.updatedByName,
      fieldTsJson: fieldTsJson ?? this.fieldTsJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<int>(productId.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (priceCents.present) {
      map['price_cents'] = Variable<int>(priceCents.value);
    }
    if (expirationDate.present) {
      map['expiration_date'] = Variable<DateTime>(expirationDate.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (closedAt.present) {
      map['closed_at'] = Variable<DateTime>(closedAt.value);
    }
    if (fullnessPercent.present) {
      map['fullness_percent'] = Variable<int>(fullnessPercent.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<DateTime>(openedAt.value);
    }
    if (pantryId.present) {
      map['pantry_id'] = Variable<String>(pantryId.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (updatedByName.present) {
      map['updated_by_name'] = Variable<String>(updatedByName.value);
    }
    if (fieldTsJson.present) {
      map['field_ts_json'] = Variable<String>(fieldTsJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PantryItemsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('quantity: $quantity, ')
          ..write('priceCents: $priceCents, ')
          ..write('expirationDate: $expirationDate, ')
          ..write('location: $location, ')
          ..write('status: $status, ')
          ..write('addedAt: $addedAt, ')
          ..write('closedAt: $closedAt, ')
          ..write('fullnessPercent: $fullnessPercent, ')
          ..write('openedAt: $openedAt, ')
          ..write('pantryId: $pantryId, ')
          ..write('syncId: $syncId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('updatedByName: $updatedByName, ')
          ..write('fieldTsJson: $fieldTsJson')
          ..write(')'))
        .toString();
  }
}

class $PriceRecordsTable extends PriceRecords
    with TableInfo<$PriceRecordsTable, PriceRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PriceRecordsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<int> productId = GeneratedColumn<int>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _priceCentsMeta = const VerificationMeta(
    'priceCents',
  );
  @override
  late final GeneratedColumn<int> priceCents = GeneratedColumn<int>(
    'price_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, productId, priceCents, recordedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'price_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<PriceRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('price_cents')) {
      context.handle(
        _priceCentsMeta,
        priceCents.isAcceptableOrUnknown(data['price_cents']!, _priceCentsMeta),
      );
    } else if (isInserting) {
      context.missing(_priceCentsMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PriceRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PriceRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}product_id'],
      )!,
      priceCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price_cents'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at'],
      )!,
    );
  }

  @override
  $PriceRecordsTable createAlias(String alias) {
    return $PriceRecordsTable(attachedDatabase, alias);
  }
}

class PriceRecord extends DataClass implements Insertable<PriceRecord> {
  final int id;
  final int productId;
  final int priceCents;
  final DateTime recordedAt;
  const PriceRecord({
    required this.id,
    required this.productId,
    required this.priceCents,
    required this.recordedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['product_id'] = Variable<int>(productId);
    map['price_cents'] = Variable<int>(priceCents);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    return map;
  }

  PriceRecordsCompanion toCompanion(bool nullToAbsent) {
    return PriceRecordsCompanion(
      id: Value(id),
      productId: Value(productId),
      priceCents: Value(priceCents),
      recordedAt: Value(recordedAt),
    );
  }

  factory PriceRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PriceRecord(
      id: serializer.fromJson<int>(json['id']),
      productId: serializer.fromJson<int>(json['productId']),
      priceCents: serializer.fromJson<int>(json['priceCents']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'productId': serializer.toJson<int>(productId),
      'priceCents': serializer.toJson<int>(priceCents),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
    };
  }

  PriceRecord copyWith({
    int? id,
    int? productId,
    int? priceCents,
    DateTime? recordedAt,
  }) => PriceRecord(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    priceCents: priceCents ?? this.priceCents,
    recordedAt: recordedAt ?? this.recordedAt,
  );
  PriceRecord copyWithCompanion(PriceRecordsCompanion data) {
    return PriceRecord(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      priceCents: data.priceCents.present
          ? data.priceCents.value
          : this.priceCents,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PriceRecord(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('priceCents: $priceCents, ')
          ..write('recordedAt: $recordedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, productId, priceCents, recordedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PriceRecord &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.priceCents == this.priceCents &&
          other.recordedAt == this.recordedAt);
}

class PriceRecordsCompanion extends UpdateCompanion<PriceRecord> {
  final Value<int> id;
  final Value<int> productId;
  final Value<int> priceCents;
  final Value<DateTime> recordedAt;
  const PriceRecordsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.priceCents = const Value.absent(),
    this.recordedAt = const Value.absent(),
  });
  PriceRecordsCompanion.insert({
    this.id = const Value.absent(),
    required int productId,
    required int priceCents,
    this.recordedAt = const Value.absent(),
  }) : productId = Value(productId),
       priceCents = Value(priceCents);
  static Insertable<PriceRecord> custom({
    Expression<int>? id,
    Expression<int>? productId,
    Expression<int>? priceCents,
    Expression<DateTime>? recordedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (priceCents != null) 'price_cents': priceCents,
      if (recordedAt != null) 'recorded_at': recordedAt,
    });
  }

  PriceRecordsCompanion copyWith({
    Value<int>? id,
    Value<int>? productId,
    Value<int>? priceCents,
    Value<DateTime>? recordedAt,
  }) {
    return PriceRecordsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      priceCents: priceCents ?? this.priceCents,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<int>(productId.value);
    }
    if (priceCents.present) {
      map['price_cents'] = Variable<int>(priceCents.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PriceRecordsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('priceCents: $priceCents, ')
          ..write('recordedAt: $recordedAt')
          ..write(')'))
        .toString();
  }
}

class $ConsumptionEventsTable extends ConsumptionEvents
    with TableInfo<$ConsumptionEventsTable, ConsumptionEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConsumptionEventsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _pantryItemIdMeta = const VerificationMeta(
    'pantryItemId',
  );
  @override
  late final GeneratedColumn<int> pantryItemId = GeneratedColumn<int>(
    'pantry_item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES pantry_items (id)',
    ),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _pantryIdMeta = const VerificationMeta(
    'pantryId',
  );
  @override
  late final GeneratedColumn<String> pantryId = GeneratedColumn<String>(
    'pantry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('personal'),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => const Uuid().v4(),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pantryItemId,
    type,
    amount,
    recordedAt,
    pantryId,
    syncId,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'consumption_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConsumptionEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('pantry_item_id')) {
      context.handle(
        _pantryItemIdMeta,
        pantryItemId.isAcceptableOrUnknown(
          data['pantry_item_id']!,
          _pantryItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pantryItemIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    }
    if (data.containsKey('pantry_id')) {
      context.handle(
        _pantryIdMeta,
        pantryId.isAcceptableOrUnknown(data['pantry_id']!, _pantryIdMeta),
      );
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConsumptionEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConsumptionEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pantryItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pantry_item_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at'],
      )!,
      pantryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pantry_id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $ConsumptionEventsTable createAlias(String alias) {
    return $ConsumptionEventsTable(attachedDatabase, alias);
  }
}

class ConsumptionEvent extends DataClass
    implements Insertable<ConsumptionEvent> {
  final int id;
  final int pantryItemId;
  final String type;
  final int amount;
  final DateTime recordedAt;
  final String pantryId;
  final String syncId;
  final DateTime? deletedAt;
  const ConsumptionEvent({
    required this.id,
    required this.pantryItemId,
    required this.type,
    required this.amount,
    required this.recordedAt,
    required this.pantryId,
    required this.syncId,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['pantry_item_id'] = Variable<int>(pantryItemId);
    map['type'] = Variable<String>(type);
    map['amount'] = Variable<int>(amount);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    map['pantry_id'] = Variable<String>(pantryId);
    map['sync_id'] = Variable<String>(syncId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  ConsumptionEventsCompanion toCompanion(bool nullToAbsent) {
    return ConsumptionEventsCompanion(
      id: Value(id),
      pantryItemId: Value(pantryItemId),
      type: Value(type),
      amount: Value(amount),
      recordedAt: Value(recordedAt),
      pantryId: Value(pantryId),
      syncId: Value(syncId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory ConsumptionEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConsumptionEvent(
      id: serializer.fromJson<int>(json['id']),
      pantryItemId: serializer.fromJson<int>(json['pantryItemId']),
      type: serializer.fromJson<String>(json['type']),
      amount: serializer.fromJson<int>(json['amount']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
      pantryId: serializer.fromJson<String>(json['pantryId']),
      syncId: serializer.fromJson<String>(json['syncId']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pantryItemId': serializer.toJson<int>(pantryItemId),
      'type': serializer.toJson<String>(type),
      'amount': serializer.toJson<int>(amount),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
      'pantryId': serializer.toJson<String>(pantryId),
      'syncId': serializer.toJson<String>(syncId),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  ConsumptionEvent copyWith({
    int? id,
    int? pantryItemId,
    String? type,
    int? amount,
    DateTime? recordedAt,
    String? pantryId,
    String? syncId,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => ConsumptionEvent(
    id: id ?? this.id,
    pantryItemId: pantryItemId ?? this.pantryItemId,
    type: type ?? this.type,
    amount: amount ?? this.amount,
    recordedAt: recordedAt ?? this.recordedAt,
    pantryId: pantryId ?? this.pantryId,
    syncId: syncId ?? this.syncId,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  ConsumptionEvent copyWithCompanion(ConsumptionEventsCompanion data) {
    return ConsumptionEvent(
      id: data.id.present ? data.id.value : this.id,
      pantryItemId: data.pantryItemId.present
          ? data.pantryItemId.value
          : this.pantryItemId,
      type: data.type.present ? data.type.value : this.type,
      amount: data.amount.present ? data.amount.value : this.amount,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
      pantryId: data.pantryId.present ? data.pantryId.value : this.pantryId,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConsumptionEvent(')
          ..write('id: $id, ')
          ..write('pantryItemId: $pantryItemId, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('pantryId: $pantryId, ')
          ..write('syncId: $syncId, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pantryItemId,
    type,
    amount,
    recordedAt,
    pantryId,
    syncId,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConsumptionEvent &&
          other.id == this.id &&
          other.pantryItemId == this.pantryItemId &&
          other.type == this.type &&
          other.amount == this.amount &&
          other.recordedAt == this.recordedAt &&
          other.pantryId == this.pantryId &&
          other.syncId == this.syncId &&
          other.deletedAt == this.deletedAt);
}

class ConsumptionEventsCompanion extends UpdateCompanion<ConsumptionEvent> {
  final Value<int> id;
  final Value<int> pantryItemId;
  final Value<String> type;
  final Value<int> amount;
  final Value<DateTime> recordedAt;
  final Value<String> pantryId;
  final Value<String> syncId;
  final Value<DateTime?> deletedAt;
  const ConsumptionEventsCompanion({
    this.id = const Value.absent(),
    this.pantryItemId = const Value.absent(),
    this.type = const Value.absent(),
    this.amount = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.pantryId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.deletedAt = const Value.absent(),
  });
  ConsumptionEventsCompanion.insert({
    this.id = const Value.absent(),
    required int pantryItemId,
    required String type,
    this.amount = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.pantryId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.deletedAt = const Value.absent(),
  }) : pantryItemId = Value(pantryItemId),
       type = Value(type);
  static Insertable<ConsumptionEvent> custom({
    Expression<int>? id,
    Expression<int>? pantryItemId,
    Expression<String>? type,
    Expression<int>? amount,
    Expression<DateTime>? recordedAt,
    Expression<String>? pantryId,
    Expression<String>? syncId,
    Expression<DateTime>? deletedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pantryItemId != null) 'pantry_item_id': pantryItemId,
      if (type != null) 'type': type,
      if (amount != null) 'amount': amount,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (pantryId != null) 'pantry_id': pantryId,
      if (syncId != null) 'sync_id': syncId,
      if (deletedAt != null) 'deleted_at': deletedAt,
    });
  }

  ConsumptionEventsCompanion copyWith({
    Value<int>? id,
    Value<int>? pantryItemId,
    Value<String>? type,
    Value<int>? amount,
    Value<DateTime>? recordedAt,
    Value<String>? pantryId,
    Value<String>? syncId,
    Value<DateTime?>? deletedAt,
  }) {
    return ConsumptionEventsCompanion(
      id: id ?? this.id,
      pantryItemId: pantryItemId ?? this.pantryItemId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      recordedAt: recordedAt ?? this.recordedAt,
      pantryId: pantryId ?? this.pantryId,
      syncId: syncId ?? this.syncId,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pantryItemId.present) {
      map['pantry_item_id'] = Variable<int>(pantryItemId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    if (pantryId.present) {
      map['pantry_id'] = Variable<String>(pantryId.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConsumptionEventsCompanion(')
          ..write('id: $id, ')
          ..write('pantryItemId: $pantryItemId, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('pantryId: $pantryId, ')
          ..write('syncId: $syncId, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }
}

class $PantriesTable extends Pantries with TableInfo<$PantriesTable, Pantry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PantriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _memberNameMeta = const VerificationMeta(
    'memberName',
  );
  @override
  late final GeneratedColumn<String> memberName = GeneratedColumn<String>(
    'member_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sessionTokenMeta = const VerificationMeta(
    'sessionToken',
  );
  @override
  late final GeneratedColumn<String> sessionToken = GeneratedColumn<String>(
    'session_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inviteCodeMeta = const VerificationMeta(
    'inviteCode',
  );
  @override
  late final GeneratedColumn<String> inviteCode = GeneratedColumn<String>(
    'invite_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inviteExpiresAtMeta = const VerificationMeta(
    'inviteExpiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> inviteExpiresAt =
      GeneratedColumn<DateTime>(
        'invite_expires_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastSyncCursorMeta = const VerificationMeta(
    'lastSyncCursor',
  );
  @override
  late final GeneratedColumn<int> lastSyncCursor = GeneratedColumn<int>(
    'last_sync_cursor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    memberId,
    memberName,
    sessionToken,
    inviteCode,
    inviteExpiresAt,
    lastSyncCursor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pantries';
  @override
  VerificationContext validateIntegrity(
    Insertable<Pantry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    }
    if (data.containsKey('member_name')) {
      context.handle(
        _memberNameMeta,
        memberName.isAcceptableOrUnknown(data['member_name']!, _memberNameMeta),
      );
    }
    if (data.containsKey('session_token')) {
      context.handle(
        _sessionTokenMeta,
        sessionToken.isAcceptableOrUnknown(
          data['session_token']!,
          _sessionTokenMeta,
        ),
      );
    }
    if (data.containsKey('invite_code')) {
      context.handle(
        _inviteCodeMeta,
        inviteCode.isAcceptableOrUnknown(data['invite_code']!, _inviteCodeMeta),
      );
    }
    if (data.containsKey('invite_expires_at')) {
      context.handle(
        _inviteExpiresAtMeta,
        inviteExpiresAt.isAcceptableOrUnknown(
          data['invite_expires_at']!,
          _inviteExpiresAtMeta,
        ),
      );
    }
    if (data.containsKey('last_sync_cursor')) {
      context.handle(
        _lastSyncCursorMeta,
        lastSyncCursor.isAcceptableOrUnknown(
          data['last_sync_cursor']!,
          _lastSyncCursorMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Pantry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Pantry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      ),
      memberName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_name'],
      ),
      sessionToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_token'],
      ),
      inviteCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}invite_code'],
      ),
      inviteExpiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}invite_expires_at'],
      ),
      lastSyncCursor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_sync_cursor'],
      ),
    );
  }

  @override
  $PantriesTable createAlias(String alias) {
    return $PantriesTable(attachedDatabase, alias);
  }
}

class Pantry extends DataClass implements Insertable<Pantry> {
  final String id;
  final String name;
  final String? memberId;
  final String? memberName;
  final String? sessionToken;
  final String? inviteCode;
  final DateTime? inviteExpiresAt;
  final int? lastSyncCursor;
  const Pantry({
    required this.id,
    required this.name,
    this.memberId,
    this.memberName,
    this.sessionToken,
    this.inviteCode,
    this.inviteExpiresAt,
    this.lastSyncCursor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || memberId != null) {
      map['member_id'] = Variable<String>(memberId);
    }
    if (!nullToAbsent || memberName != null) {
      map['member_name'] = Variable<String>(memberName);
    }
    if (!nullToAbsent || sessionToken != null) {
      map['session_token'] = Variable<String>(sessionToken);
    }
    if (!nullToAbsent || inviteCode != null) {
      map['invite_code'] = Variable<String>(inviteCode);
    }
    if (!nullToAbsent || inviteExpiresAt != null) {
      map['invite_expires_at'] = Variable<DateTime>(inviteExpiresAt);
    }
    if (!nullToAbsent || lastSyncCursor != null) {
      map['last_sync_cursor'] = Variable<int>(lastSyncCursor);
    }
    return map;
  }

  PantriesCompanion toCompanion(bool nullToAbsent) {
    return PantriesCompanion(
      id: Value(id),
      name: Value(name),
      memberId: memberId == null && nullToAbsent
          ? const Value.absent()
          : Value(memberId),
      memberName: memberName == null && nullToAbsent
          ? const Value.absent()
          : Value(memberName),
      sessionToken: sessionToken == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionToken),
      inviteCode: inviteCode == null && nullToAbsent
          ? const Value.absent()
          : Value(inviteCode),
      inviteExpiresAt: inviteExpiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(inviteExpiresAt),
      lastSyncCursor: lastSyncCursor == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncCursor),
    );
  }

  factory Pantry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Pantry(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      memberId: serializer.fromJson<String?>(json['memberId']),
      memberName: serializer.fromJson<String?>(json['memberName']),
      sessionToken: serializer.fromJson<String?>(json['sessionToken']),
      inviteCode: serializer.fromJson<String?>(json['inviteCode']),
      inviteExpiresAt: serializer.fromJson<DateTime?>(json['inviteExpiresAt']),
      lastSyncCursor: serializer.fromJson<int?>(json['lastSyncCursor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'memberId': serializer.toJson<String?>(memberId),
      'memberName': serializer.toJson<String?>(memberName),
      'sessionToken': serializer.toJson<String?>(sessionToken),
      'inviteCode': serializer.toJson<String?>(inviteCode),
      'inviteExpiresAt': serializer.toJson<DateTime?>(inviteExpiresAt),
      'lastSyncCursor': serializer.toJson<int?>(lastSyncCursor),
    };
  }

  Pantry copyWith({
    String? id,
    String? name,
    Value<String?> memberId = const Value.absent(),
    Value<String?> memberName = const Value.absent(),
    Value<String?> sessionToken = const Value.absent(),
    Value<String?> inviteCode = const Value.absent(),
    Value<DateTime?> inviteExpiresAt = const Value.absent(),
    Value<int?> lastSyncCursor = const Value.absent(),
  }) => Pantry(
    id: id ?? this.id,
    name: name ?? this.name,
    memberId: memberId.present ? memberId.value : this.memberId,
    memberName: memberName.present ? memberName.value : this.memberName,
    sessionToken: sessionToken.present ? sessionToken.value : this.sessionToken,
    inviteCode: inviteCode.present ? inviteCode.value : this.inviteCode,
    inviteExpiresAt: inviteExpiresAt.present
        ? inviteExpiresAt.value
        : this.inviteExpiresAt,
    lastSyncCursor: lastSyncCursor.present
        ? lastSyncCursor.value
        : this.lastSyncCursor,
  );
  Pantry copyWithCompanion(PantriesCompanion data) {
    return Pantry(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      memberName: data.memberName.present
          ? data.memberName.value
          : this.memberName,
      sessionToken: data.sessionToken.present
          ? data.sessionToken.value
          : this.sessionToken,
      inviteCode: data.inviteCode.present
          ? data.inviteCode.value
          : this.inviteCode,
      inviteExpiresAt: data.inviteExpiresAt.present
          ? data.inviteExpiresAt.value
          : this.inviteExpiresAt,
      lastSyncCursor: data.lastSyncCursor.present
          ? data.lastSyncCursor.value
          : this.lastSyncCursor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Pantry(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('memberId: $memberId, ')
          ..write('memberName: $memberName, ')
          ..write('sessionToken: $sessionToken, ')
          ..write('inviteCode: $inviteCode, ')
          ..write('inviteExpiresAt: $inviteExpiresAt, ')
          ..write('lastSyncCursor: $lastSyncCursor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    memberId,
    memberName,
    sessionToken,
    inviteCode,
    inviteExpiresAt,
    lastSyncCursor,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Pantry &&
          other.id == this.id &&
          other.name == this.name &&
          other.memberId == this.memberId &&
          other.memberName == this.memberName &&
          other.sessionToken == this.sessionToken &&
          other.inviteCode == this.inviteCode &&
          other.inviteExpiresAt == this.inviteExpiresAt &&
          other.lastSyncCursor == this.lastSyncCursor);
}

class PantriesCompanion extends UpdateCompanion<Pantry> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> memberId;
  final Value<String?> memberName;
  final Value<String?> sessionToken;
  final Value<String?> inviteCode;
  final Value<DateTime?> inviteExpiresAt;
  final Value<int?> lastSyncCursor;
  final Value<int> rowid;
  const PantriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.memberId = const Value.absent(),
    this.memberName = const Value.absent(),
    this.sessionToken = const Value.absent(),
    this.inviteCode = const Value.absent(),
    this.inviteExpiresAt = const Value.absent(),
    this.lastSyncCursor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PantriesCompanion.insert({
    required String id,
    required String name,
    this.memberId = const Value.absent(),
    this.memberName = const Value.absent(),
    this.sessionToken = const Value.absent(),
    this.inviteCode = const Value.absent(),
    this.inviteExpiresAt = const Value.absent(),
    this.lastSyncCursor = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<Pantry> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? memberId,
    Expression<String>? memberName,
    Expression<String>? sessionToken,
    Expression<String>? inviteCode,
    Expression<DateTime>? inviteExpiresAt,
    Expression<int>? lastSyncCursor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (memberId != null) 'member_id': memberId,
      if (memberName != null) 'member_name': memberName,
      if (sessionToken != null) 'session_token': sessionToken,
      if (inviteCode != null) 'invite_code': inviteCode,
      if (inviteExpiresAt != null) 'invite_expires_at': inviteExpiresAt,
      if (lastSyncCursor != null) 'last_sync_cursor': lastSyncCursor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PantriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? memberId,
    Value<String?>? memberName,
    Value<String?>? sessionToken,
    Value<String?>? inviteCode,
    Value<DateTime?>? inviteExpiresAt,
    Value<int?>? lastSyncCursor,
    Value<int>? rowid,
  }) {
    return PantriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      sessionToken: sessionToken ?? this.sessionToken,
      inviteCode: inviteCode ?? this.inviteCode,
      inviteExpiresAt: inviteExpiresAt ?? this.inviteExpiresAt,
      lastSyncCursor: lastSyncCursor ?? this.lastSyncCursor,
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
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (memberName.present) {
      map['member_name'] = Variable<String>(memberName.value);
    }
    if (sessionToken.present) {
      map['session_token'] = Variable<String>(sessionToken.value);
    }
    if (inviteCode.present) {
      map['invite_code'] = Variable<String>(inviteCode.value);
    }
    if (inviteExpiresAt.present) {
      map['invite_expires_at'] = Variable<DateTime>(inviteExpiresAt.value);
    }
    if (lastSyncCursor.present) {
      map['last_sync_cursor'] = Variable<int>(lastSyncCursor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PantriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('memberId: $memberId, ')
          ..write('memberName: $memberName, ')
          ..write('sessionToken: $sessionToken, ')
          ..write('inviteCode: $inviteCode, ')
          ..write('inviteExpiresAt: $inviteExpiresAt, ')
          ..write('lastSyncCursor: $lastSyncCursor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxTable extends SyncOutbox
    with TableInfo<$SyncOutboxTable, SyncOutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _pantryIdMeta = const VerificationMeta(
    'pantryId',
  );
  @override
  late final GeneratedColumn<String> pantryId = GeneratedColumn<String>(
    'pantry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entitySyncIdMeta = const VerificationMeta(
    'entitySyncId',
  );
  @override
  late final GeneratedColumn<String> entitySyncId = GeneratedColumn<String>(
    'entity_sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opMeta = const VerificationMeta('op');
  @override
  late final GeneratedColumn<String> op = GeneratedColumn<String>(
    'op',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clientTsMeta = const VerificationMeta(
    'clientTs',
  );
  @override
  late final GeneratedColumn<int> clientTs = GeneratedColumn<int>(
    'client_ts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  @override
  late final GeneratedColumn<int> nextAttemptAt = GeneratedColumn<int>(
    'next_attempt_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pantryId,
    entityType,
    entitySyncId,
    op,
    payloadJson,
    clientTs,
    retryCount,
    nextAttemptAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('pantry_id')) {
      context.handle(
        _pantryIdMeta,
        pantryId.isAcceptableOrUnknown(data['pantry_id']!, _pantryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pantryIdMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_sync_id')) {
      context.handle(
        _entitySyncIdMeta,
        entitySyncId.isAcceptableOrUnknown(
          data['entity_sync_id']!,
          _entitySyncIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_entitySyncIdMeta);
    }
    if (data.containsKey('op')) {
      context.handle(_opMeta, op.isAcceptableOrUnknown(data['op']!, _opMeta));
    } else if (isInserting) {
      context.missing(_opMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('client_ts')) {
      context.handle(
        _clientTsMeta,
        clientTs.isAcceptableOrUnknown(data['client_ts']!, _clientTsMeta),
      );
    } else if (isInserting) {
      context.missing(_clientTsMeta);
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(
          data['next_attempt_at']!,
          _nextAttemptAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncOutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pantryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pantry_id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entitySyncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_sync_id'],
      )!,
      op: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      clientTs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}client_ts'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_attempt_at'],
      ),
    );
  }

  @override
  $SyncOutboxTable createAlias(String alias) {
    return $SyncOutboxTable(attachedDatabase, alias);
  }
}

class SyncOutboxData extends DataClass implements Insertable<SyncOutboxData> {
  final int id;
  final String pantryId;
  final String entityType;
  final String entitySyncId;
  final String op;
  final String payloadJson;
  final int clientTs;
  final int retryCount;
  final int? nextAttemptAt;
  const SyncOutboxData({
    required this.id,
    required this.pantryId,
    required this.entityType,
    required this.entitySyncId,
    required this.op,
    required this.payloadJson,
    required this.clientTs,
    required this.retryCount,
    this.nextAttemptAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['pantry_id'] = Variable<String>(pantryId);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_sync_id'] = Variable<String>(entitySyncId);
    map['op'] = Variable<String>(op);
    map['payload_json'] = Variable<String>(payloadJson);
    map['client_ts'] = Variable<int>(clientTs);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || nextAttemptAt != null) {
      map['next_attempt_at'] = Variable<int>(nextAttemptAt);
    }
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      id: Value(id),
      pantryId: Value(pantryId),
      entityType: Value(entityType),
      entitySyncId: Value(entitySyncId),
      op: Value(op),
      payloadJson: Value(payloadJson),
      clientTs: Value(clientTs),
      retryCount: Value(retryCount),
      nextAttemptAt: nextAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextAttemptAt),
    );
  }

  factory SyncOutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxData(
      id: serializer.fromJson<int>(json['id']),
      pantryId: serializer.fromJson<String>(json['pantryId']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entitySyncId: serializer.fromJson<String>(json['entitySyncId']),
      op: serializer.fromJson<String>(json['op']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      clientTs: serializer.fromJson<int>(json['clientTs']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      nextAttemptAt: serializer.fromJson<int?>(json['nextAttemptAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pantryId': serializer.toJson<String>(pantryId),
      'entityType': serializer.toJson<String>(entityType),
      'entitySyncId': serializer.toJson<String>(entitySyncId),
      'op': serializer.toJson<String>(op),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'clientTs': serializer.toJson<int>(clientTs),
      'retryCount': serializer.toJson<int>(retryCount),
      'nextAttemptAt': serializer.toJson<int?>(nextAttemptAt),
    };
  }

  SyncOutboxData copyWith({
    int? id,
    String? pantryId,
    String? entityType,
    String? entitySyncId,
    String? op,
    String? payloadJson,
    int? clientTs,
    int? retryCount,
    Value<int?> nextAttemptAt = const Value.absent(),
  }) => SyncOutboxData(
    id: id ?? this.id,
    pantryId: pantryId ?? this.pantryId,
    entityType: entityType ?? this.entityType,
    entitySyncId: entitySyncId ?? this.entitySyncId,
    op: op ?? this.op,
    payloadJson: payloadJson ?? this.payloadJson,
    clientTs: clientTs ?? this.clientTs,
    retryCount: retryCount ?? this.retryCount,
    nextAttemptAt: nextAttemptAt.present
        ? nextAttemptAt.value
        : this.nextAttemptAt,
  );
  SyncOutboxData copyWithCompanion(SyncOutboxCompanion data) {
    return SyncOutboxData(
      id: data.id.present ? data.id.value : this.id,
      pantryId: data.pantryId.present ? data.pantryId.value : this.pantryId,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entitySyncId: data.entitySyncId.present
          ? data.entitySyncId.value
          : this.entitySyncId,
      op: data.op.present ? data.op.value : this.op,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      clientTs: data.clientTs.present ? data.clientTs.value : this.clientTs,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxData(')
          ..write('id: $id, ')
          ..write('pantryId: $pantryId, ')
          ..write('entityType: $entityType, ')
          ..write('entitySyncId: $entitySyncId, ')
          ..write('op: $op, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('clientTs: $clientTs, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextAttemptAt: $nextAttemptAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pantryId,
    entityType,
    entitySyncId,
    op,
    payloadJson,
    clientTs,
    retryCount,
    nextAttemptAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxData &&
          other.id == this.id &&
          other.pantryId == this.pantryId &&
          other.entityType == this.entityType &&
          other.entitySyncId == this.entitySyncId &&
          other.op == this.op &&
          other.payloadJson == this.payloadJson &&
          other.clientTs == this.clientTs &&
          other.retryCount == this.retryCount &&
          other.nextAttemptAt == this.nextAttemptAt);
}

class SyncOutboxCompanion extends UpdateCompanion<SyncOutboxData> {
  final Value<int> id;
  final Value<String> pantryId;
  final Value<String> entityType;
  final Value<String> entitySyncId;
  final Value<String> op;
  final Value<String> payloadJson;
  final Value<int> clientTs;
  final Value<int> retryCount;
  final Value<int?> nextAttemptAt;
  const SyncOutboxCompanion({
    this.id = const Value.absent(),
    this.pantryId = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entitySyncId = const Value.absent(),
    this.op = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.clientTs = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    this.id = const Value.absent(),
    required String pantryId,
    required String entityType,
    required String entitySyncId,
    required String op,
    required String payloadJson,
    required int clientTs,
    this.retryCount = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
  }) : pantryId = Value(pantryId),
       entityType = Value(entityType),
       entitySyncId = Value(entitySyncId),
       op = Value(op),
       payloadJson = Value(payloadJson),
       clientTs = Value(clientTs);
  static Insertable<SyncOutboxData> custom({
    Expression<int>? id,
    Expression<String>? pantryId,
    Expression<String>? entityType,
    Expression<String>? entitySyncId,
    Expression<String>? op,
    Expression<String>? payloadJson,
    Expression<int>? clientTs,
    Expression<int>? retryCount,
    Expression<int>? nextAttemptAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pantryId != null) 'pantry_id': pantryId,
      if (entityType != null) 'entity_type': entityType,
      if (entitySyncId != null) 'entity_sync_id': entitySyncId,
      if (op != null) 'op': op,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (clientTs != null) 'client_ts': clientTs,
      if (retryCount != null) 'retry_count': retryCount,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
    });
  }

  SyncOutboxCompanion copyWith({
    Value<int>? id,
    Value<String>? pantryId,
    Value<String>? entityType,
    Value<String>? entitySyncId,
    Value<String>? op,
    Value<String>? payloadJson,
    Value<int>? clientTs,
    Value<int>? retryCount,
    Value<int?>? nextAttemptAt,
  }) {
    return SyncOutboxCompanion(
      id: id ?? this.id,
      pantryId: pantryId ?? this.pantryId,
      entityType: entityType ?? this.entityType,
      entitySyncId: entitySyncId ?? this.entitySyncId,
      op: op ?? this.op,
      payloadJson: payloadJson ?? this.payloadJson,
      clientTs: clientTs ?? this.clientTs,
      retryCount: retryCount ?? this.retryCount,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pantryId.present) {
      map['pantry_id'] = Variable<String>(pantryId.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entitySyncId.present) {
      map['entity_sync_id'] = Variable<String>(entitySyncId.value);
    }
    if (op.present) {
      map['op'] = Variable<String>(op.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (clientTs.present) {
      map['client_ts'] = Variable<int>(clientTs.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<int>(nextAttemptAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('id: $id, ')
          ..write('pantryId: $pantryId, ')
          ..write('entityType: $entityType, ')
          ..write('entitySyncId: $entitySyncId, ')
          ..write('op: $op, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('clientTs: $clientTs, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextAttemptAt: $nextAttemptAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $ProductsTable products = $ProductsTable(this);
  late final $PantryItemsTable pantryItems = $PantryItemsTable(this);
  late final $PriceRecordsTable priceRecords = $PriceRecordsTable(this);
  late final $ConsumptionEventsTable consumptionEvents =
      $ConsumptionEventsTable(this);
  late final $PantriesTable pantries = $PantriesTable(this);
  late final $SyncOutboxTable syncOutbox = $SyncOutboxTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    categories,
    products,
    pantryItems,
    priceRecords,
    consumptionEvents,
    pantries,
    syncOutbox,
  ];
}

typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String key,
  required int attentionDays,
  required int urgentDays,
  required int sortOrder,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> key,
  Value<int> attentionDays,
  Value<int> urgentDays,
  Value<int> sortOrder,
  Value<int> rowid,
});

final class $$CategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoriesTable, Category> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ProductsTable, List<Product>> _productsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.products,
    aliasName: 'categories__key__products__category_key',
  );

  $$ProductsTableProcessedTableManager get productsRefs {
    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.categoryKey.key.sqlEquals($_itemColumn<String>('key')!));

    final cache = $_typedResult.readTableOrNull(_productsRefsTable($_db));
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
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attentionDays => $composableBuilder(
    column: $table.attentionDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get urgentDays => $composableBuilder(
    column: $table.urgentDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> productsRefs(
    Expression<bool> Function($$ProductsTableFilterComposer f) f,
  ) {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.key,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.categoryKey,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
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
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attentionDays => $composableBuilder(
    column: $table.attentionDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get urgentDays => $composableBuilder(
    column: $table.urgentDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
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
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<int> get attentionDays => $composableBuilder(
    column: $table.attentionDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get urgentDays => $composableBuilder(
    column: $table.urgentDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  Expression<T> productsRefs<T extends Object>(
    Expression<T> Function($$ProductsTableAnnotationComposer a) f,
  ) {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.key,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.categoryKey,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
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
          Category,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (Category, $$CategoriesTableReferences),
          Category,
          PrefetchHooks Function({bool productsRefs})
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
                Value<String> key = const Value.absent(),
                Value<int> attentionDays = const Value.absent(),
                Value<int> urgentDays = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                key: key,
                attentionDays: attentionDays,
                urgentDays: urgentDays,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required int attentionDays,
                required int urgentDays,
                required int sortOrder,
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                key: key,
                attentionDays: attentionDays,
                urgentDays: urgentDays,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, Category>(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (productsRefs) db.products],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (productsRefs)
                    await $_getPrefetchedData<
                      Category,
                      $CategoriesTable,
                      Product
                    >(
                      currentTable: table,
                      referencedTable: $$CategoriesTableReferences
                          ._productsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CategoriesTableReferences(
                            db,
                            table,
                            p0,
                          ).productsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where(
                            (e) => e.categoryKey == item.key,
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
      Category,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (Category, $$CategoriesTableReferences),
      Category,
      PrefetchHooks Function({bool productsRefs})
    >;
typedef $$ProductsTableCreateCompanionBuilder = ProductsCompanion Function({
  Value<int> id,
  Value<String?> barcode,
  required String name,
  Value<String?> brand,
  Value<String?> quantityLabel,
  Value<String?> imageUrl,
  Value<String?> photoPath,
  Value<String?> categoryKey,
  Value<String> source,
  Value<DateTime> createdAt,
  Value<String> pantryId,
  Value<String> syncId,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<String?> fieldTsJson,
});
typedef $$ProductsTableUpdateCompanionBuilder = ProductsCompanion Function({
  Value<int> id,
  Value<String?> barcode,
  Value<String> name,
  Value<String?> brand,
  Value<String?> quantityLabel,
  Value<String?> imageUrl,
  Value<String?> photoPath,
  Value<String?> categoryKey,
  Value<String> source,
  Value<DateTime> createdAt,
  Value<String> pantryId,
  Value<String> syncId,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<String?> fieldTsJson,
});

final class $$ProductsTableReferences
    extends BaseReferences<_$AppDatabase, $ProductsTable, Product> {
  $$ProductsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryKeyTable(_$AppDatabase db) =>
      db.categories.createAlias('products__category_key__categories__key');

  $$CategoriesTableProcessedTableManager? get categoryKey {
    final $_column = $_itemColumn<String>('category_key');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.key.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryKeyTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PantryItemsTable, List<PantryItem>>
  _pantryItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.pantryItems,
    aliasName: 'products__id__pantry_items__product_id',
  );

  $$PantryItemsTableProcessedTableManager get pantryItemsRefs {
    final manager = $$PantryItemsTableTableManager(
      $_db,
      $_db.pantryItems,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_pantryItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PriceRecordsTable, List<PriceRecord>>
  _priceRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.priceRecords,
    aliasName: 'products__id__price_records__product_id',
  );

  $$PriceRecordsTableProcessedTableManager get priceRecordsRefs {
    final manager = $$PriceRecordsTableTableManager(
      $_db,
      $_db.priceRecords,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_priceRecordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ProductsTableFilterComposer
    extends Composer<_$AppDatabase, $ProductsTable> {
  $$ProductsTableFilterComposer({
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

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quantityLabel => $composableBuilder(
    column: $table.quantityLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pantryId => $composableBuilder(
    column: $table.pantryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fieldTsJson => $composableBuilder(
    column: $table.fieldTsJson,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryKey {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryKey,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.key,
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

  Expression<bool> pantryItemsRefs(
    Expression<bool> Function($$PantryItemsTableFilterComposer f) f,
  ) {
    final $$PantryItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pantryItems,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PantryItemsTableFilterComposer(
            $db: $db,
            $table: $db.pantryItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> priceRecordsRefs(
    Expression<bool> Function($$PriceRecordsTableFilterComposer f) f,
  ) {
    final $$PriceRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.priceRecords,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PriceRecordsTableFilterComposer(
            $db: $db,
            $table: $db.priceRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProductsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductsTable> {
  $$ProductsTableOrderingComposer({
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

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quantityLabel => $composableBuilder(
    column: $table.quantityLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pantryId => $composableBuilder(
    column: $table.pantryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fieldTsJson => $composableBuilder(
    column: $table.fieldTsJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryKey {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryKey,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.key,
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

class $$ProductsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductsTable> {
  $$ProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get quantityLabel => $composableBuilder(
    column: $table.quantityLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get pantryId =>
      $composableBuilder(column: $table.pantryId, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get fieldTsJson => $composableBuilder(
    column: $table.fieldTsJson,
    builder: (column) => column,
  );

  $$CategoriesTableAnnotationComposer get categoryKey {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryKey,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.key,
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

  Expression<T> pantryItemsRefs<T extends Object>(
    Expression<T> Function($$PantryItemsTableAnnotationComposer a) f,
  ) {
    final $$PantryItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pantryItems,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PantryItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.pantryItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> priceRecordsRefs<T extends Object>(
    Expression<T> Function($$PriceRecordsTableAnnotationComposer a) f,
  ) {
    final $$PriceRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.priceRecords,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PriceRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.priceRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProductsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductsTable,
          Product,
          $$ProductsTableFilterComposer,
          $$ProductsTableOrderingComposer,
          $$ProductsTableAnnotationComposer,
          $$ProductsTableCreateCompanionBuilder,
          $$ProductsTableUpdateCompanionBuilder,
          (Product, $$ProductsTableReferences),
          Product,
          PrefetchHooks Function({
            bool categoryKey,
            bool pantryItemsRefs,
            bool priceRecordsRefs,
          })
        > {
  $$ProductsTableTableManager(_$AppDatabase db, $ProductsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> brand = const Value.absent(),
                Value<String?> quantityLabel = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String?> categoryKey = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> pantryId = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String?> fieldTsJson = const Value.absent(),
              }) => ProductsCompanion(
                id: id,
                barcode: barcode,
                name: name,
                brand: brand,
                quantityLabel: quantityLabel,
                imageUrl: imageUrl,
                photoPath: photoPath,
                categoryKey: categoryKey,
                source: source,
                createdAt: createdAt,
                pantryId: pantryId,
                syncId: syncId,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                fieldTsJson: fieldTsJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                required String name,
                Value<String?> brand = const Value.absent(),
                Value<String?> quantityLabel = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String?> categoryKey = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> pantryId = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String?> fieldTsJson = const Value.absent(),
              }) => ProductsCompanion.insert(
                id: id,
                barcode: barcode,
                name: name,
                brand: brand,
                quantityLabel: quantityLabel,
                imageUrl: imageUrl,
                photoPath: photoPath,
                categoryKey: categoryKey,
                source: source,
                createdAt: createdAt,
                pantryId: pantryId,
                syncId: syncId,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                fieldTsJson: fieldTsJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductsTable, Product>(table),
                  $$ProductsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                categoryKey = false,
                pantryItemsRefs = false,
                priceRecordsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (pantryItemsRefs) db.pantryItems,
                    if (priceRecordsRefs) db.priceRecords,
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
                        if (categoryKey) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.categoryKey,
                            referencedTable: $$ProductsTableReferences
                                ._categoryKeyTable(db),
                            referencedColumn: $$ProductsTableReferences
                                ._categoryKeyTable(db)
                                .key,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (pantryItemsRefs)
                        await $_getPrefetchedData<
                          Product,
                          $ProductsTable,
                          PantryItem
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._pantryItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).pantryItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (priceRecordsRefs)
                        await $_getPrefetchedData<
                          Product,
                          $ProductsTable,
                          PriceRecord
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._priceRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).priceRecordsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productId == item.id,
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

typedef $$ProductsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductsTable,
      Product,
      $$ProductsTableFilterComposer,
      $$ProductsTableOrderingComposer,
      $$ProductsTableAnnotationComposer,
      $$ProductsTableCreateCompanionBuilder,
      $$ProductsTableUpdateCompanionBuilder,
      (Product, $$ProductsTableReferences),
      Product,
      PrefetchHooks Function({
        bool categoryKey,
        bool pantryItemsRefs,
        bool priceRecordsRefs,
      })
    >;
typedef $$PantryItemsTableCreateCompanionBuilder =
    PantryItemsCompanion Function({
      Value<int> id,
      required int productId,
      Value<int> quantity,
      Value<int?> priceCents,
      Value<DateTime?> expirationDate,
      Value<String> location,
      Value<String> status,
      Value<DateTime> addedAt,
      Value<DateTime?> closedAt,
      Value<int> fullnessPercent,
      Value<DateTime?> openedAt,
      Value<String> pantryId,
      Value<String> syncId,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<String?> updatedByName,
      Value<String?> fieldTsJson,
    });
typedef $$PantryItemsTableUpdateCompanionBuilder =
    PantryItemsCompanion Function({
      Value<int> id,
      Value<int> productId,
      Value<int> quantity,
      Value<int?> priceCents,
      Value<DateTime?> expirationDate,
      Value<String> location,
      Value<String> status,
      Value<DateTime> addedAt,
      Value<DateTime?> closedAt,
      Value<int> fullnessPercent,
      Value<DateTime?> openedAt,
      Value<String> pantryId,
      Value<String> syncId,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<String?> updatedByName,
      Value<String?> fieldTsJson,
    });

final class $$PantryItemsTableReferences
    extends BaseReferences<_$AppDatabase, $PantryItemsTable, PantryItem> {
  $$PantryItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProductsTable _productIdTable(_$AppDatabase db) =>
      db.products.createAlias('pantry_items__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<int>('product_id')!;

    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ConsumptionEventsTable, List<ConsumptionEvent>>
  _consumptionEventsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.consumptionEvents,
        aliasName: 'pantry_items__id__consumption_events__pantry_item_id',
      );

  $$ConsumptionEventsTableProcessedTableManager get consumptionEventsRefs {
    final manager = $$ConsumptionEventsTableTableManager(
      $_db,
      $_db.consumptionEvents,
    ).filter((f) => f.pantryItemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _consumptionEventsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PantryItemsTableFilterComposer
    extends Composer<_$AppDatabase, $PantryItemsTable> {
  $$PantryItemsTableFilterComposer({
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

  ColumnFilters<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priceCents => $composableBuilder(
    column: $table.priceCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expirationDate => $composableBuilder(
    column: $table.expirationDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fullnessPercent => $composableBuilder(
    column: $table.fullnessPercent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pantryId => $composableBuilder(
    column: $table.pantryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedByName => $composableBuilder(
    column: $table.updatedByName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fieldTsJson => $composableBuilder(
    column: $table.fieldTsJson,
    builder: (column) => ColumnFilters(column),
  );

  $$ProductsTableFilterComposer get productId {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> consumptionEventsRefs(
    Expression<bool> Function($$ConsumptionEventsTableFilterComposer f) f,
  ) {
    final $$ConsumptionEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.consumptionEvents,
      getReferencedColumn: (t) => t.pantryItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConsumptionEventsTableFilterComposer(
            $db: $db,
            $table: $db.consumptionEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PantryItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $PantryItemsTable> {
  $$PantryItemsTableOrderingComposer({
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

  ColumnOrderings<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priceCents => $composableBuilder(
    column: $table.priceCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expirationDate => $composableBuilder(
    column: $table.expirationDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fullnessPercent => $composableBuilder(
    column: $table.fullnessPercent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pantryId => $composableBuilder(
    column: $table.pantryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedByName => $composableBuilder(
    column: $table.updatedByName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fieldTsJson => $composableBuilder(
    column: $table.fieldTsJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$ProductsTableOrderingComposer get productId {
    final $$ProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableOrderingComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PantryItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PantryItemsTable> {
  $$PantryItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<int> get priceCents => $composableBuilder(
    column: $table.priceCents,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get expirationDate => $composableBuilder(
    column: $table.expirationDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => column);

  GeneratedColumn<int> get fullnessPercent => $composableBuilder(
    column: $table.fullnessPercent,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);

  GeneratedColumn<String> get pantryId =>
      $composableBuilder(column: $table.pantryId, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get updatedByName => $composableBuilder(
    column: $table.updatedByName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fieldTsJson => $composableBuilder(
    column: $table.fieldTsJson,
    builder: (column) => column,
  );

  $$ProductsTableAnnotationComposer get productId {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> consumptionEventsRefs<T extends Object>(
    Expression<T> Function($$ConsumptionEventsTableAnnotationComposer a) f,
  ) {
    final $$ConsumptionEventsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.consumptionEvents,
          getReferencedColumn: (t) => t.pantryItemId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ConsumptionEventsTableAnnotationComposer(
                $db: $db,
                $table: $db.consumptionEvents,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PantryItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PantryItemsTable,
          PantryItem,
          $$PantryItemsTableFilterComposer,
          $$PantryItemsTableOrderingComposer,
          $$PantryItemsTableAnnotationComposer,
          $$PantryItemsTableCreateCompanionBuilder,
          $$PantryItemsTableUpdateCompanionBuilder,
          (PantryItem, $$PantryItemsTableReferences),
          PantryItem,
          PrefetchHooks Function({bool productId, bool consumptionEventsRefs})
        > {
  $$PantryItemsTableTableManager(_$AppDatabase db, $PantryItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PantryItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PantryItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PantryItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> productId = const Value.absent(),
                Value<int> quantity = const Value.absent(),
                Value<int?> priceCents = const Value.absent(),
                Value<DateTime?> expirationDate = const Value.absent(),
                Value<String> location = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<int> fullnessPercent = const Value.absent(),
                Value<DateTime?> openedAt = const Value.absent(),
                Value<String> pantryId = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String?> updatedByName = const Value.absent(),
                Value<String?> fieldTsJson = const Value.absent(),
              }) => PantryItemsCompanion(
                id: id,
                productId: productId,
                quantity: quantity,
                priceCents: priceCents,
                expirationDate: expirationDate,
                location: location,
                status: status,
                addedAt: addedAt,
                closedAt: closedAt,
                fullnessPercent: fullnessPercent,
                openedAt: openedAt,
                pantryId: pantryId,
                syncId: syncId,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                updatedByName: updatedByName,
                fieldTsJson: fieldTsJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int productId,
                Value<int> quantity = const Value.absent(),
                Value<int?> priceCents = const Value.absent(),
                Value<DateTime?> expirationDate = const Value.absent(),
                Value<String> location = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<int> fullnessPercent = const Value.absent(),
                Value<DateTime?> openedAt = const Value.absent(),
                Value<String> pantryId = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String?> updatedByName = const Value.absent(),
                Value<String?> fieldTsJson = const Value.absent(),
              }) => PantryItemsCompanion.insert(
                id: id,
                productId: productId,
                quantity: quantity,
                priceCents: priceCents,
                expirationDate: expirationDate,
                location: location,
                status: status,
                addedAt: addedAt,
                closedAt: closedAt,
                fullnessPercent: fullnessPercent,
                openedAt: openedAt,
                pantryId: pantryId,
                syncId: syncId,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                updatedByName: updatedByName,
                fieldTsJson: fieldTsJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PantryItemsTable, PantryItem>(table),
                  $$PantryItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({productId = false, consumptionEventsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (consumptionEventsRefs) db.consumptionEvents,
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
                        if (productId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.productId,
                            referencedTable: $$PantryItemsTableReferences
                                ._productIdTable(db),
                            referencedColumn: $$PantryItemsTableReferences
                                ._productIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (consumptionEventsRefs)
                        await $_getPrefetchedData<
                          PantryItem,
                          $PantryItemsTable,
                          ConsumptionEvent
                        >(
                          currentTable: table,
                          referencedTable: $$PantryItemsTableReferences
                              ._consumptionEventsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PantryItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).consumptionEventsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.pantryItemId == item.id,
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

typedef $$PantryItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PantryItemsTable,
      PantryItem,
      $$PantryItemsTableFilterComposer,
      $$PantryItemsTableOrderingComposer,
      $$PantryItemsTableAnnotationComposer,
      $$PantryItemsTableCreateCompanionBuilder,
      $$PantryItemsTableUpdateCompanionBuilder,
      (PantryItem, $$PantryItemsTableReferences),
      PantryItem,
      PrefetchHooks Function({bool productId, bool consumptionEventsRefs})
    >;
typedef $$PriceRecordsTableCreateCompanionBuilder =
    PriceRecordsCompanion Function({
      Value<int> id,
      required int productId,
      required int priceCents,
      Value<DateTime> recordedAt,
    });
typedef $$PriceRecordsTableUpdateCompanionBuilder =
    PriceRecordsCompanion Function({
      Value<int> id,
      Value<int> productId,
      Value<int> priceCents,
      Value<DateTime> recordedAt,
    });

final class $$PriceRecordsTableReferences
    extends BaseReferences<_$AppDatabase, $PriceRecordsTable, PriceRecord> {
  $$PriceRecordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProductsTable _productIdTable(_$AppDatabase db) =>
      db.products.createAlias('price_records__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<int>('product_id')!;

    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PriceRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $PriceRecordsTable> {
  $$PriceRecordsTableFilterComposer({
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

  ColumnFilters<int> get priceCents => $composableBuilder(
    column: $table.priceCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ProductsTableFilterComposer get productId {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PriceRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $PriceRecordsTable> {
  $$PriceRecordsTableOrderingComposer({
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

  ColumnOrderings<int> get priceCents => $composableBuilder(
    column: $table.priceCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ProductsTableOrderingComposer get productId {
    final $$ProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableOrderingComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PriceRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PriceRecordsTable> {
  $$PriceRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get priceCents => $composableBuilder(
    column: $table.priceCents,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  $$ProductsTableAnnotationComposer get productId {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PriceRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PriceRecordsTable,
          PriceRecord,
          $$PriceRecordsTableFilterComposer,
          $$PriceRecordsTableOrderingComposer,
          $$PriceRecordsTableAnnotationComposer,
          $$PriceRecordsTableCreateCompanionBuilder,
          $$PriceRecordsTableUpdateCompanionBuilder,
          (PriceRecord, $$PriceRecordsTableReferences),
          PriceRecord,
          PrefetchHooks Function({bool productId})
        > {
  $$PriceRecordsTableTableManager(_$AppDatabase db, $PriceRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PriceRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PriceRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PriceRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> productId = const Value.absent(),
                Value<int> priceCents = const Value.absent(),
                Value<DateTime> recordedAt = const Value.absent(),
              }) => PriceRecordsCompanion(
                id: id,
                productId: productId,
                priceCents: priceCents,
                recordedAt: recordedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int productId,
                required int priceCents,
                Value<DateTime> recordedAt = const Value.absent(),
              }) => PriceRecordsCompanion.insert(
                id: id,
                productId: productId,
                priceCents: priceCents,
                recordedAt: recordedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PriceRecordsTable, PriceRecord>(table),
                  $$PriceRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productId = false}) {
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
                    if (productId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.productId,
                        referencedTable: $$PriceRecordsTableReferences
                            ._productIdTable(db),
                        referencedColumn: $$PriceRecordsTableReferences
                            ._productIdTable(db)
                            .id,
                      ) as T;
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

typedef $$PriceRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PriceRecordsTable,
      PriceRecord,
      $$PriceRecordsTableFilterComposer,
      $$PriceRecordsTableOrderingComposer,
      $$PriceRecordsTableAnnotationComposer,
      $$PriceRecordsTableCreateCompanionBuilder,
      $$PriceRecordsTableUpdateCompanionBuilder,
      (PriceRecord, $$PriceRecordsTableReferences),
      PriceRecord,
      PrefetchHooks Function({bool productId})
    >;
typedef $$ConsumptionEventsTableCreateCompanionBuilder =
    ConsumptionEventsCompanion Function({
      Value<int> id,
      required int pantryItemId,
      required String type,
      Value<int> amount,
      Value<DateTime> recordedAt,
      Value<String> pantryId,
      Value<String> syncId,
      Value<DateTime?> deletedAt,
    });
typedef $$ConsumptionEventsTableUpdateCompanionBuilder =
    ConsumptionEventsCompanion Function({
      Value<int> id,
      Value<int> pantryItemId,
      Value<String> type,
      Value<int> amount,
      Value<DateTime> recordedAt,
      Value<String> pantryId,
      Value<String> syncId,
      Value<DateTime?> deletedAt,
    });

final class $$ConsumptionEventsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ConsumptionEventsTable,
          ConsumptionEvent
        > {
  $$ConsumptionEventsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PantryItemsTable _pantryItemIdTable(_$AppDatabase db) => db
      .pantryItems
      .createAlias('consumption_events__pantry_item_id__pantry_items__id');

  $$PantryItemsTableProcessedTableManager get pantryItemId {
    final $_column = $_itemColumn<int>('pantry_item_id')!;

    final manager = $$PantryItemsTableTableManager(
      $_db,
      $_db.pantryItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pantryItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ConsumptionEventsTableFilterComposer
    extends Composer<_$AppDatabase, $ConsumptionEventsTable> {
  $$ConsumptionEventsTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pantryId => $composableBuilder(
    column: $table.pantryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PantryItemsTableFilterComposer get pantryItemId {
    final $$PantryItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pantryItemId,
      referencedTable: $db.pantryItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PantryItemsTableFilterComposer(
            $db: $db,
            $table: $db.pantryItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConsumptionEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConsumptionEventsTable> {
  $$ConsumptionEventsTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pantryId => $composableBuilder(
    column: $table.pantryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PantryItemsTableOrderingComposer get pantryItemId {
    final $$PantryItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pantryItemId,
      referencedTable: $db.pantryItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PantryItemsTableOrderingComposer(
            $db: $db,
            $table: $db.pantryItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConsumptionEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConsumptionEventsTable> {
  $$ConsumptionEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pantryId =>
      $composableBuilder(column: $table.pantryId, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$PantryItemsTableAnnotationComposer get pantryItemId {
    final $$PantryItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pantryItemId,
      referencedTable: $db.pantryItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PantryItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.pantryItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConsumptionEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConsumptionEventsTable,
          ConsumptionEvent,
          $$ConsumptionEventsTableFilterComposer,
          $$ConsumptionEventsTableOrderingComposer,
          $$ConsumptionEventsTableAnnotationComposer,
          $$ConsumptionEventsTableCreateCompanionBuilder,
          $$ConsumptionEventsTableUpdateCompanionBuilder,
          (ConsumptionEvent, $$ConsumptionEventsTableReferences),
          ConsumptionEvent,
          PrefetchHooks Function({bool pantryItemId})
        > {
  $$ConsumptionEventsTableTableManager(
    _$AppDatabase db,
    $ConsumptionEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConsumptionEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConsumptionEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConsumptionEventsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> pantryItemId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<DateTime> recordedAt = const Value.absent(),
                Value<String> pantryId = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
              }) => ConsumptionEventsCompanion(
                id: id,
                pantryItemId: pantryItemId,
                type: type,
                amount: amount,
                recordedAt: recordedAt,
                pantryId: pantryId,
                syncId: syncId,
                deletedAt: deletedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int pantryItemId,
                required String type,
                Value<int> amount = const Value.absent(),
                Value<DateTime> recordedAt = const Value.absent(),
                Value<String> pantryId = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
              }) => ConsumptionEventsCompanion.insert(
                id: id,
                pantryItemId: pantryItemId,
                type: type,
                amount: amount,
                recordedAt: recordedAt,
                pantryId: pantryId,
                syncId: syncId,
                deletedAt: deletedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConsumptionEventsTable, ConsumptionEvent>(table),
                  $$ConsumptionEventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({pantryItemId = false}) {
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
                    if (pantryItemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pantryItemId,
                        referencedTable: $$ConsumptionEventsTableReferences
                            ._pantryItemIdTable(db),
                        referencedColumn: $$ConsumptionEventsTableReferences
                            ._pantryItemIdTable(db)
                            .id,
                      ) as T;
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

typedef $$ConsumptionEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConsumptionEventsTable,
      ConsumptionEvent,
      $$ConsumptionEventsTableFilterComposer,
      $$ConsumptionEventsTableOrderingComposer,
      $$ConsumptionEventsTableAnnotationComposer,
      $$ConsumptionEventsTableCreateCompanionBuilder,
      $$ConsumptionEventsTableUpdateCompanionBuilder,
      (ConsumptionEvent, $$ConsumptionEventsTableReferences),
      ConsumptionEvent,
      PrefetchHooks Function({bool pantryItemId})
    >;
typedef $$PantriesTableCreateCompanionBuilder = PantriesCompanion Function({
  required String id,
  required String name,
  Value<String?> memberId,
  Value<String?> memberName,
  Value<String?> sessionToken,
  Value<String?> inviteCode,
  Value<DateTime?> inviteExpiresAt,
  Value<int?> lastSyncCursor,
  Value<int> rowid,
});
typedef $$PantriesTableUpdateCompanionBuilder = PantriesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> memberId,
  Value<String?> memberName,
  Value<String?> sessionToken,
  Value<String?> inviteCode,
  Value<DateTime?> inviteExpiresAt,
  Value<int?> lastSyncCursor,
  Value<int> rowid,
});

class $$PantriesTableFilterComposer
    extends Composer<_$AppDatabase, $PantriesTable> {
  $$PantriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberName => $composableBuilder(
    column: $table.memberName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionToken => $composableBuilder(
    column: $table.sessionToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inviteCode => $composableBuilder(
    column: $table.inviteCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get inviteExpiresAt => $composableBuilder(
    column: $table.inviteExpiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSyncCursor => $composableBuilder(
    column: $table.lastSyncCursor,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PantriesTableOrderingComposer
    extends Composer<_$AppDatabase, $PantriesTable> {
  $$PantriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberName => $composableBuilder(
    column: $table.memberName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionToken => $composableBuilder(
    column: $table.sessionToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inviteCode => $composableBuilder(
    column: $table.inviteCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get inviteExpiresAt => $composableBuilder(
    column: $table.inviteExpiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSyncCursor => $composableBuilder(
    column: $table.lastSyncCursor,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PantriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PantriesTable> {
  $$PantriesTableAnnotationComposer({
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

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<String> get memberName => $composableBuilder(
    column: $table.memberName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sessionToken => $composableBuilder(
    column: $table.sessionToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get inviteCode => $composableBuilder(
    column: $table.inviteCode,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get inviteExpiresAt => $composableBuilder(
    column: $table.inviteExpiresAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastSyncCursor => $composableBuilder(
    column: $table.lastSyncCursor,
    builder: (column) => column,
  );
}

class $$PantriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PantriesTable,
          Pantry,
          $$PantriesTableFilterComposer,
          $$PantriesTableOrderingComposer,
          $$PantriesTableAnnotationComposer,
          $$PantriesTableCreateCompanionBuilder,
          $$PantriesTableUpdateCompanionBuilder,
          (Pantry, BaseReferences<_$AppDatabase, $PantriesTable, Pantry>),
          Pantry,
          PrefetchHooks Function()
        > {
  $$PantriesTableTableManager(_$AppDatabase db, $PantriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PantriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PantriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PantriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> memberId = const Value.absent(),
                Value<String?> memberName = const Value.absent(),
                Value<String?> sessionToken = const Value.absent(),
                Value<String?> inviteCode = const Value.absent(),
                Value<DateTime?> inviteExpiresAt = const Value.absent(),
                Value<int?> lastSyncCursor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PantriesCompanion(
                id: id,
                name: name,
                memberId: memberId,
                memberName: memberName,
                sessionToken: sessionToken,
                inviteCode: inviteCode,
                inviteExpiresAt: inviteExpiresAt,
                lastSyncCursor: lastSyncCursor,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> memberId = const Value.absent(),
                Value<String?> memberName = const Value.absent(),
                Value<String?> sessionToken = const Value.absent(),
                Value<String?> inviteCode = const Value.absent(),
                Value<DateTime?> inviteExpiresAt = const Value.absent(),
                Value<int?> lastSyncCursor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PantriesCompanion.insert(
                id: id,
                name: name,
                memberId: memberId,
                memberName: memberName,
                sessionToken: sessionToken,
                inviteCode: inviteCode,
                inviteExpiresAt: inviteExpiresAt,
                lastSyncCursor: lastSyncCursor,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PantriesTable, Pantry>(table),
                  BaseReferences<_$AppDatabase, $PantriesTable, Pantry>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PantriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PantriesTable,
      Pantry,
      $$PantriesTableFilterComposer,
      $$PantriesTableOrderingComposer,
      $$PantriesTableAnnotationComposer,
      $$PantriesTableCreateCompanionBuilder,
      $$PantriesTableUpdateCompanionBuilder,
      (Pantry, BaseReferences<_$AppDatabase, $PantriesTable, Pantry>),
      Pantry,
      PrefetchHooks Function()
    >;
typedef $$SyncOutboxTableCreateCompanionBuilder = SyncOutboxCompanion Function({
  Value<int> id,
  required String pantryId,
  required String entityType,
  required String entitySyncId,
  required String op,
  required String payloadJson,
  required int clientTs,
  Value<int> retryCount,
  Value<int?> nextAttemptAt,
});
typedef $$SyncOutboxTableUpdateCompanionBuilder = SyncOutboxCompanion Function({
  Value<int> id,
  Value<String> pantryId,
  Value<String> entityType,
  Value<String> entitySyncId,
  Value<String> op,
  Value<String> payloadJson,
  Value<int> clientTs,
  Value<int> retryCount,
  Value<int?> nextAttemptAt,
});

class $$SyncOutboxTableFilterComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableFilterComposer({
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

  ColumnFilters<String> get pantryId => $composableBuilder(
    column: $table.pantryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entitySyncId => $composableBuilder(
    column: $table.entitySyncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get clientTs => $composableBuilder(
    column: $table.clientTs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncOutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableOrderingComposer({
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

  ColumnOrderings<String> get pantryId => $composableBuilder(
    column: $table.pantryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entitySyncId => $composableBuilder(
    column: $table.entitySyncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get clientTs => $composableBuilder(
    column: $table.clientTs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncOutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pantryId =>
      $composableBuilder(column: $table.pantryId, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entitySyncId => $composableBuilder(
    column: $table.entitySyncId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get op =>
      $composableBuilder(column: $table.op, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get clientTs =>
      $composableBuilder(column: $table.clientTs, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );
}

class $$SyncOutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncOutboxTable,
          SyncOutboxData,
          $$SyncOutboxTableFilterComposer,
          $$SyncOutboxTableOrderingComposer,
          $$SyncOutboxTableAnnotationComposer,
          $$SyncOutboxTableCreateCompanionBuilder,
          $$SyncOutboxTableUpdateCompanionBuilder,
          (
            SyncOutboxData,
            BaseReferences<_$AppDatabase, $SyncOutboxTable, SyncOutboxData>,
          ),
          SyncOutboxData,
          PrefetchHooks Function()
        > {
  $$SyncOutboxTableTableManager(_$AppDatabase db, $SyncOutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> pantryId = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entitySyncId = const Value.absent(),
                Value<String> op = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> clientTs = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<int?> nextAttemptAt = const Value.absent(),
              }) => SyncOutboxCompanion(
                id: id,
                pantryId: pantryId,
                entityType: entityType,
                entitySyncId: entitySyncId,
                op: op,
                payloadJson: payloadJson,
                clientTs: clientTs,
                retryCount: retryCount,
                nextAttemptAt: nextAttemptAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String pantryId,
                required String entityType,
                required String entitySyncId,
                required String op,
                required String payloadJson,
                required int clientTs,
                Value<int> retryCount = const Value.absent(),
                Value<int?> nextAttemptAt = const Value.absent(),
              }) => SyncOutboxCompanion.insert(
                id: id,
                pantryId: pantryId,
                entityType: entityType,
                entitySyncId: entitySyncId,
                op: op,
                payloadJson: payloadJson,
                clientTs: clientTs,
                retryCount: retryCount,
                nextAttemptAt: nextAttemptAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncOutboxTable, SyncOutboxData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncOutboxTable,
                    SyncOutboxData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncOutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncOutboxTable,
      SyncOutboxData,
      $$SyncOutboxTableFilterComposer,
      $$SyncOutboxTableOrderingComposer,
      $$SyncOutboxTableAnnotationComposer,
      $$SyncOutboxTableCreateCompanionBuilder,
      $$SyncOutboxTableUpdateCompanionBuilder,
      (
        SyncOutboxData,
        BaseReferences<_$AppDatabase, $SyncOutboxTable, SyncOutboxData>,
      ),
      SyncOutboxData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$ProductsTableTableManager get products =>
      $$ProductsTableTableManager(_db, _db.products);
  $$PantryItemsTableTableManager get pantryItems =>
      $$PantryItemsTableTableManager(_db, _db.pantryItems);
  $$PriceRecordsTableTableManager get priceRecords =>
      $$PriceRecordsTableTableManager(_db, _db.priceRecords);
  $$ConsumptionEventsTableTableManager get consumptionEvents =>
      $$ConsumptionEventsTableTableManager(_db, _db.consumptionEvents);
  $$PantriesTableTableManager get pantries =>
      $$PantriesTableTableManager(_db, _db.pantries);
  $$SyncOutboxTableTableManager get syncOutbox =>
      $$SyncOutboxTableTableManager(_db, _db.syncOutbox);
}
