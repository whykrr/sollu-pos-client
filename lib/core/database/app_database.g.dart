// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ProductsTable extends Products with TableInfo<$ProductsTable, Product> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  @override
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
    'sku',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<double> price = GeneratedColumn<double>(
    'price',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _isAvailableMeta = const VerificationMeta(
    'isAvailable',
  );
  @override
  late final GeneratedColumn<bool> isAvailable = GeneratedColumn<bool>(
    'is_available',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_available" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _productTypeMeta = const VerificationMeta(
    'productType',
  );
  @override
  late final GeneratedColumn<String> productType = GeneratedColumn<String>(
    'product_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('basic'),
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Pcs'),
  );
  static const VerificationMeta _hasVariantsMeta = const VerificationMeta(
    'hasVariants',
  );
  @override
  late final GeneratedColumn<bool> hasVariants = GeneratedColumn<bool>(
    'has_variants',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_variants" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasModifiersMeta = const VerificationMeta(
    'hasModifiers',
  );
  @override
  late final GeneratedColumn<bool> hasModifiers = GeneratedColumn<bool>(
    'has_modifiers',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_modifiers" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasRecipeMeta = const VerificationMeta(
    'hasRecipe',
  );
  @override
  late final GeneratedColumn<bool> hasRecipe = GeneratedColumn<bool>(
    'has_recipe',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_recipe" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _trackInventoryMeta = const VerificationMeta(
    'trackInventory',
  );
  @override
  late final GeneratedColumn<bool> trackInventory = GeneratedColumn<bool>(
    'track_inventory',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("track_inventory" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    categoryId,
    sku,
    barcode,
    price,
    isAvailable,
    productType,
    unit,
    hasVariants,
    hasModifiers,
    hasRecipe,
    trackInventory,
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
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('sku')) {
      context.handle(
        _skuMeta,
        sku.isAcceptableOrUnknown(data['sku']!, _skuMeta),
      );
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('price')) {
      context.handle(
        _priceMeta,
        price.isAcceptableOrUnknown(data['price']!, _priceMeta),
      );
    }
    if (data.containsKey('is_available')) {
      context.handle(
        _isAvailableMeta,
        isAvailable.isAcceptableOrUnknown(
          data['is_available']!,
          _isAvailableMeta,
        ),
      );
    }
    if (data.containsKey('product_type')) {
      context.handle(
        _productTypeMeta,
        productType.isAcceptableOrUnknown(
          data['product_type']!,
          _productTypeMeta,
        ),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('has_variants')) {
      context.handle(
        _hasVariantsMeta,
        hasVariants.isAcceptableOrUnknown(
          data['has_variants']!,
          _hasVariantsMeta,
        ),
      );
    }
    if (data.containsKey('has_modifiers')) {
      context.handle(
        _hasModifiersMeta,
        hasModifiers.isAcceptableOrUnknown(
          data['has_modifiers']!,
          _hasModifiersMeta,
        ),
      );
    }
    if (data.containsKey('has_recipe')) {
      context.handle(
        _hasRecipeMeta,
        hasRecipe.isAcceptableOrUnknown(data['has_recipe']!, _hasRecipeMeta),
      );
    }
    if (data.containsKey('track_inventory')) {
      context.handle(
        _trackInventoryMeta,
        trackInventory.isAcceptableOrUnknown(
          data['track_inventory']!,
          _trackInventoryMeta,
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
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      sku: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sku'],
      ),
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      price: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}price'],
      )!,
      isAvailable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_available'],
      )!,
      productType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_type'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      hasVariants: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_variants'],
      )!,
      hasModifiers: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_modifiers'],
      )!,
      hasRecipe: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_recipe'],
      )!,
      trackInventory: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}track_inventory'],
      )!,
    );
  }

  @override
  $ProductsTable createAlias(String alias) {
    return $ProductsTable(attachedDatabase, alias);
  }
}

class Product extends DataClass implements Insertable<Product> {
  final String id;
  final String name;
  final String? categoryId;
  final String? sku;
  final String? barcode;
  final double price;
  final bool isAvailable;
  final String productType;
  final String unit;
  final bool hasVariants;
  final bool hasModifiers;
  final bool hasRecipe;
  final bool trackInventory;
  const Product({
    required this.id,
    required this.name,
    this.categoryId,
    this.sku,
    this.barcode,
    required this.price,
    required this.isAvailable,
    required this.productType,
    required this.unit,
    required this.hasVariants,
    required this.hasModifiers,
    required this.hasRecipe,
    required this.trackInventory,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || sku != null) {
      map['sku'] = Variable<String>(sku);
    }
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    map['price'] = Variable<double>(price);
    map['is_available'] = Variable<bool>(isAvailable);
    map['product_type'] = Variable<String>(productType);
    map['unit'] = Variable<String>(unit);
    map['has_variants'] = Variable<bool>(hasVariants);
    map['has_modifiers'] = Variable<bool>(hasModifiers);
    map['has_recipe'] = Variable<bool>(hasRecipe);
    map['track_inventory'] = Variable<bool>(trackInventory);
    return map;
  }

  ProductsCompanion toCompanion(bool nullToAbsent) {
    return ProductsCompanion(
      id: Value(id),
      name: Value(name),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      sku: sku == null && nullToAbsent ? const Value.absent() : Value(sku),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      price: Value(price),
      isAvailable: Value(isAvailable),
      productType: Value(productType),
      unit: Value(unit),
      hasVariants: Value(hasVariants),
      hasModifiers: Value(hasModifiers),
      hasRecipe: Value(hasRecipe),
      trackInventory: Value(trackInventory),
    );
  }

  factory Product.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Product(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      sku: serializer.fromJson<String?>(json['sku']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      price: serializer.fromJson<double>(json['price']),
      isAvailable: serializer.fromJson<bool>(json['isAvailable']),
      productType: serializer.fromJson<String>(json['productType']),
      unit: serializer.fromJson<String>(json['unit']),
      hasVariants: serializer.fromJson<bool>(json['hasVariants']),
      hasModifiers: serializer.fromJson<bool>(json['hasModifiers']),
      hasRecipe: serializer.fromJson<bool>(json['hasRecipe']),
      trackInventory: serializer.fromJson<bool>(json['trackInventory']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'categoryId': serializer.toJson<String?>(categoryId),
      'sku': serializer.toJson<String?>(sku),
      'barcode': serializer.toJson<String?>(barcode),
      'price': serializer.toJson<double>(price),
      'isAvailable': serializer.toJson<bool>(isAvailable),
      'productType': serializer.toJson<String>(productType),
      'unit': serializer.toJson<String>(unit),
      'hasVariants': serializer.toJson<bool>(hasVariants),
      'hasModifiers': serializer.toJson<bool>(hasModifiers),
      'hasRecipe': serializer.toJson<bool>(hasRecipe),
      'trackInventory': serializer.toJson<bool>(trackInventory),
    };
  }

  Product copyWith({
    String? id,
    String? name,
    Value<String?> categoryId = const Value.absent(),
    Value<String?> sku = const Value.absent(),
    Value<String?> barcode = const Value.absent(),
    double? price,
    bool? isAvailable,
    String? productType,
    String? unit,
    bool? hasVariants,
    bool? hasModifiers,
    bool? hasRecipe,
    bool? trackInventory,
  }) => Product(
    id: id ?? this.id,
    name: name ?? this.name,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    sku: sku.present ? sku.value : this.sku,
    barcode: barcode.present ? barcode.value : this.barcode,
    price: price ?? this.price,
    isAvailable: isAvailable ?? this.isAvailable,
    productType: productType ?? this.productType,
    unit: unit ?? this.unit,
    hasVariants: hasVariants ?? this.hasVariants,
    hasModifiers: hasModifiers ?? this.hasModifiers,
    hasRecipe: hasRecipe ?? this.hasRecipe,
    trackInventory: trackInventory ?? this.trackInventory,
  );
  Product copyWithCompanion(ProductsCompanion data) {
    return Product(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      sku: data.sku.present ? data.sku.value : this.sku,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      price: data.price.present ? data.price.value : this.price,
      isAvailable: data.isAvailable.present
          ? data.isAvailable.value
          : this.isAvailable,
      productType: data.productType.present
          ? data.productType.value
          : this.productType,
      unit: data.unit.present ? data.unit.value : this.unit,
      hasVariants: data.hasVariants.present
          ? data.hasVariants.value
          : this.hasVariants,
      hasModifiers: data.hasModifiers.present
          ? data.hasModifiers.value
          : this.hasModifiers,
      hasRecipe: data.hasRecipe.present ? data.hasRecipe.value : this.hasRecipe,
      trackInventory: data.trackInventory.present
          ? data.trackInventory.value
          : this.trackInventory,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Product(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('sku: $sku, ')
          ..write('barcode: $barcode, ')
          ..write('price: $price, ')
          ..write('isAvailable: $isAvailable, ')
          ..write('productType: $productType, ')
          ..write('unit: $unit, ')
          ..write('hasVariants: $hasVariants, ')
          ..write('hasModifiers: $hasModifiers, ')
          ..write('hasRecipe: $hasRecipe, ')
          ..write('trackInventory: $trackInventory')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    categoryId,
    sku,
    barcode,
    price,
    isAvailable,
    productType,
    unit,
    hasVariants,
    hasModifiers,
    hasRecipe,
    trackInventory,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Product &&
          other.id == this.id &&
          other.name == this.name &&
          other.categoryId == this.categoryId &&
          other.sku == this.sku &&
          other.barcode == this.barcode &&
          other.price == this.price &&
          other.isAvailable == this.isAvailable &&
          other.productType == this.productType &&
          other.unit == this.unit &&
          other.hasVariants == this.hasVariants &&
          other.hasModifiers == this.hasModifiers &&
          other.hasRecipe == this.hasRecipe &&
          other.trackInventory == this.trackInventory);
}

class ProductsCompanion extends UpdateCompanion<Product> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> categoryId;
  final Value<String?> sku;
  final Value<String?> barcode;
  final Value<double> price;
  final Value<bool> isAvailable;
  final Value<String> productType;
  final Value<String> unit;
  final Value<bool> hasVariants;
  final Value<bool> hasModifiers;
  final Value<bool> hasRecipe;
  final Value<bool> trackInventory;
  final Value<int> rowid;
  const ProductsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.sku = const Value.absent(),
    this.barcode = const Value.absent(),
    this.price = const Value.absent(),
    this.isAvailable = const Value.absent(),
    this.productType = const Value.absent(),
    this.unit = const Value.absent(),
    this.hasVariants = const Value.absent(),
    this.hasModifiers = const Value.absent(),
    this.hasRecipe = const Value.absent(),
    this.trackInventory = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductsCompanion.insert({
    required String id,
    required String name,
    this.categoryId = const Value.absent(),
    this.sku = const Value.absent(),
    this.barcode = const Value.absent(),
    this.price = const Value.absent(),
    this.isAvailable = const Value.absent(),
    this.productType = const Value.absent(),
    this.unit = const Value.absent(),
    this.hasVariants = const Value.absent(),
    this.hasModifiers = const Value.absent(),
    this.hasRecipe = const Value.absent(),
    this.trackInventory = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<Product> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? categoryId,
    Expression<String>? sku,
    Expression<String>? barcode,
    Expression<double>? price,
    Expression<bool>? isAvailable,
    Expression<String>? productType,
    Expression<String>? unit,
    Expression<bool>? hasVariants,
    Expression<bool>? hasModifiers,
    Expression<bool>? hasRecipe,
    Expression<bool>? trackInventory,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (categoryId != null) 'category_id': categoryId,
      if (sku != null) 'sku': sku,
      if (barcode != null) 'barcode': barcode,
      if (price != null) 'price': price,
      if (isAvailable != null) 'is_available': isAvailable,
      if (productType != null) 'product_type': productType,
      if (unit != null) 'unit': unit,
      if (hasVariants != null) 'has_variants': hasVariants,
      if (hasModifiers != null) 'has_modifiers': hasModifiers,
      if (hasRecipe != null) 'has_recipe': hasRecipe,
      if (trackInventory != null) 'track_inventory': trackInventory,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? categoryId,
    Value<String?>? sku,
    Value<String?>? barcode,
    Value<double>? price,
    Value<bool>? isAvailable,
    Value<String>? productType,
    Value<String>? unit,
    Value<bool>? hasVariants,
    Value<bool>? hasModifiers,
    Value<bool>? hasRecipe,
    Value<bool>? trackInventory,
    Value<int>? rowid,
  }) {
    return ProductsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      price: price ?? this.price,
      isAvailable: isAvailable ?? this.isAvailable,
      productType: productType ?? this.productType,
      unit: unit ?? this.unit,
      hasVariants: hasVariants ?? this.hasVariants,
      hasModifiers: hasModifiers ?? this.hasModifiers,
      hasRecipe: hasRecipe ?? this.hasRecipe,
      trackInventory: trackInventory ?? this.trackInventory,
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
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (price.present) {
      map['price'] = Variable<double>(price.value);
    }
    if (isAvailable.present) {
      map['is_available'] = Variable<bool>(isAvailable.value);
    }
    if (productType.present) {
      map['product_type'] = Variable<String>(productType.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (hasVariants.present) {
      map['has_variants'] = Variable<bool>(hasVariants.value);
    }
    if (hasModifiers.present) {
      map['has_modifiers'] = Variable<bool>(hasModifiers.value);
    }
    if (hasRecipe.present) {
      map['has_recipe'] = Variable<bool>(hasRecipe.value);
    }
    if (trackInventory.present) {
      map['track_inventory'] = Variable<bool>(trackInventory.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('sku: $sku, ')
          ..write('barcode: $barcode, ')
          ..write('price: $price, ')
          ..write('isAvailable: $isAvailable, ')
          ..write('productType: $productType, ')
          ..write('unit: $unit, ')
          ..write('hasVariants: $hasVariants, ')
          ..write('hasModifiers: $hasModifiers, ')
          ..write('hasRecipe: $hasRecipe, ')
          ..write('trackInventory: $trackInventory, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductCategoriesTable extends ProductCategories
    with TableInfo<$ProductCategoriesTable, ProductCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductCategoriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  @override
  List<GeneratedColumn> get $columns => [id, name, parentId, sortOrder];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductCategory> instance, {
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
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $ProductCategoriesTable createAlias(String alias) {
    return $ProductCategoriesTable(attachedDatabase, alias);
  }
}

class ProductCategory extends DataClass implements Insertable<ProductCategory> {
  final String id;
  final String name;
  final String? parentId;
  final int sortOrder;
  const ProductCategory({
    required this.id,
    required this.name,
    this.parentId,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  ProductCategoriesCompanion toCompanion(bool nullToAbsent) {
    return ProductCategoriesCompanion(
      id: Value(id),
      name: Value(name),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      sortOrder: Value(sortOrder),
    );
  }

  factory ProductCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductCategory(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'parentId': serializer.toJson<String?>(parentId),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  ProductCategory copyWith({
    String? id,
    String? name,
    Value<String?> parentId = const Value.absent(),
    int? sortOrder,
  }) => ProductCategory(
    id: id ?? this.id,
    name: name ?? this.name,
    parentId: parentId.present ? parentId.value : this.parentId,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  ProductCategory copyWithCompanion(ProductCategoriesCompanion data) {
    return ProductCategory(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductCategory(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, parentId, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductCategory &&
          other.id == this.id &&
          other.name == this.name &&
          other.parentId == this.parentId &&
          other.sortOrder == this.sortOrder);
}

class ProductCategoriesCompanion extends UpdateCompanion<ProductCategory> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> parentId;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const ProductCategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.parentId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductCategoriesCompanion.insert({
    required String id,
    required String name,
    this.parentId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<ProductCategory> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? parentId,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (parentId != null) 'parent_id': parentId,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? parentId,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return ProductCategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
      sortOrder: sortOrder ?? this.sortOrder,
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
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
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
    return (StringBuffer('ProductCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VariantGroupsTable extends VariantGroups
    with TableInfo<$VariantGroupsTable, VariantGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VariantGroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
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
  @override
  List<GeneratedColumn> get $columns => [id, productId, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'variant_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<VariantGroup> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VariantGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VariantGroup(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $VariantGroupsTable createAlias(String alias) {
    return $VariantGroupsTable(attachedDatabase, alias);
  }
}

class VariantGroup extends DataClass implements Insertable<VariantGroup> {
  final String id;
  final String productId;
  final String name;
  const VariantGroup({
    required this.id,
    required this.productId,
    required this.name,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['name'] = Variable<String>(name);
    return map;
  }

  VariantGroupsCompanion toCompanion(bool nullToAbsent) {
    return VariantGroupsCompanion(
      id: Value(id),
      productId: Value(productId),
      name: Value(name),
    );
  }

  factory VariantGroup.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VariantGroup(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'name': serializer.toJson<String>(name),
    };
  }

  VariantGroup copyWith({String? id, String? productId, String? name}) =>
      VariantGroup(
        id: id ?? this.id,
        productId: productId ?? this.productId,
        name: name ?? this.name,
      );
  VariantGroup copyWithCompanion(VariantGroupsCompanion data) {
    return VariantGroup(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VariantGroup(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, productId, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VariantGroup &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.name == this.name);
}

class VariantGroupsCompanion extends UpdateCompanion<VariantGroup> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String> name;
  final Value<int> rowid;
  const VariantGroupsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VariantGroupsCompanion.insert({
    required String id,
    required String productId,
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       name = Value(name);
  static Insertable<VariantGroup> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VariantGroupsCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return VariantGroupsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VariantGroupsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VariantGroupOptionsTable extends VariantGroupOptions
    with TableInfo<$VariantGroupOptionsTable, VariantGroupOption> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VariantGroupOptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _variantGroupIdMeta = const VerificationMeta(
    'variantGroupId',
  );
  @override
  late final GeneratedColumn<String> variantGroupId = GeneratedColumn<String>(
    'variant_group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES variant_groups (id)',
    ),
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
  @override
  List<GeneratedColumn> get $columns => [id, variantGroupId, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'variant_group_options';
  @override
  VerificationContext validateIntegrity(
    Insertable<VariantGroupOption> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('variant_group_id')) {
      context.handle(
        _variantGroupIdMeta,
        variantGroupId.isAcceptableOrUnknown(
          data['variant_group_id']!,
          _variantGroupIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_variantGroupIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VariantGroupOption map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VariantGroupOption(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      variantGroupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant_group_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $VariantGroupOptionsTable createAlias(String alias) {
    return $VariantGroupOptionsTable(attachedDatabase, alias);
  }
}

class VariantGroupOption extends DataClass
    implements Insertable<VariantGroupOption> {
  final String id;
  final String variantGroupId;
  final String name;
  const VariantGroupOption({
    required this.id,
    required this.variantGroupId,
    required this.name,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['variant_group_id'] = Variable<String>(variantGroupId);
    map['name'] = Variable<String>(name);
    return map;
  }

  VariantGroupOptionsCompanion toCompanion(bool nullToAbsent) {
    return VariantGroupOptionsCompanion(
      id: Value(id),
      variantGroupId: Value(variantGroupId),
      name: Value(name),
    );
  }

  factory VariantGroupOption.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VariantGroupOption(
      id: serializer.fromJson<String>(json['id']),
      variantGroupId: serializer.fromJson<String>(json['variantGroupId']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'variantGroupId': serializer.toJson<String>(variantGroupId),
      'name': serializer.toJson<String>(name),
    };
  }

  VariantGroupOption copyWith({
    String? id,
    String? variantGroupId,
    String? name,
  }) => VariantGroupOption(
    id: id ?? this.id,
    variantGroupId: variantGroupId ?? this.variantGroupId,
    name: name ?? this.name,
  );
  VariantGroupOption copyWithCompanion(VariantGroupOptionsCompanion data) {
    return VariantGroupOption(
      id: data.id.present ? data.id.value : this.id,
      variantGroupId: data.variantGroupId.present
          ? data.variantGroupId.value
          : this.variantGroupId,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VariantGroupOption(')
          ..write('id: $id, ')
          ..write('variantGroupId: $variantGroupId, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, variantGroupId, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VariantGroupOption &&
          other.id == this.id &&
          other.variantGroupId == this.variantGroupId &&
          other.name == this.name);
}

class VariantGroupOptionsCompanion extends UpdateCompanion<VariantGroupOption> {
  final Value<String> id;
  final Value<String> variantGroupId;
  final Value<String> name;
  final Value<int> rowid;
  const VariantGroupOptionsCompanion({
    this.id = const Value.absent(),
    this.variantGroupId = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VariantGroupOptionsCompanion.insert({
    required String id,
    required String variantGroupId,
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       variantGroupId = Value(variantGroupId),
       name = Value(name);
  static Insertable<VariantGroupOption> custom({
    Expression<String>? id,
    Expression<String>? variantGroupId,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (variantGroupId != null) 'variant_group_id': variantGroupId,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VariantGroupOptionsCompanion copyWith({
    Value<String>? id,
    Value<String>? variantGroupId,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return VariantGroupOptionsCompanion(
      id: id ?? this.id,
      variantGroupId: variantGroupId ?? this.variantGroupId,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (variantGroupId.present) {
      map['variant_group_id'] = Variable<String>(variantGroupId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VariantGroupOptionsCompanion(')
          ..write('id: $id, ')
          ..write('variantGroupId: $variantGroupId, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductItemsTable extends ProductItems
    with TableInfo<$ProductItemsTable, ProductItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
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
  static const VerificationMeta _variantCombinationMeta =
      const VerificationMeta('variantCombination');
  @override
  late final GeneratedColumn<String> variantCombination =
      GeneratedColumn<String>(
        'variant_combination',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  @override
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
    'sku',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _trackInventoryMeta = const VerificationMeta(
    'trackInventory',
  );
  @override
  late final GeneratedColumn<bool> trackInventory = GeneratedColumn<bool>(
    'track_inventory',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("track_inventory" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Pcs'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    name,
    variantCombination,
    sku,
    barcode,
    trackInventory,
    isActive,
    unit,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('variant_combination')) {
      context.handle(
        _variantCombinationMeta,
        variantCombination.isAcceptableOrUnknown(
          data['variant_combination']!,
          _variantCombinationMeta,
        ),
      );
    }
    if (data.containsKey('sku')) {
      context.handle(
        _skuMeta,
        sku.isAcceptableOrUnknown(data['sku']!, _skuMeta),
      );
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('track_inventory')) {
      context.handle(
        _trackInventoryMeta,
        trackInventory.isAcceptableOrUnknown(
          data['track_inventory']!,
          _trackInventoryMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      variantCombination: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant_combination'],
      ),
      sku: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sku'],
      ),
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      trackInventory: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}track_inventory'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
    );
  }

  @override
  $ProductItemsTable createAlias(String alias) {
    return $ProductItemsTable(attachedDatabase, alias);
  }
}

class ProductItem extends DataClass implements Insertable<ProductItem> {
  final String id;
  final String productId;
  final String name;
  final String? variantCombination;
  final String? sku;
  final String? barcode;
  final bool trackInventory;
  final bool isActive;
  final String unit;
  const ProductItem({
    required this.id,
    required this.productId,
    required this.name,
    this.variantCombination,
    this.sku,
    this.barcode,
    required this.trackInventory,
    required this.isActive,
    required this.unit,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || variantCombination != null) {
      map['variant_combination'] = Variable<String>(variantCombination);
    }
    if (!nullToAbsent || sku != null) {
      map['sku'] = Variable<String>(sku);
    }
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    map['track_inventory'] = Variable<bool>(trackInventory);
    map['is_active'] = Variable<bool>(isActive);
    map['unit'] = Variable<String>(unit);
    return map;
  }

  ProductItemsCompanion toCompanion(bool nullToAbsent) {
    return ProductItemsCompanion(
      id: Value(id),
      productId: Value(productId),
      name: Value(name),
      variantCombination: variantCombination == null && nullToAbsent
          ? const Value.absent()
          : Value(variantCombination),
      sku: sku == null && nullToAbsent ? const Value.absent() : Value(sku),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      trackInventory: Value(trackInventory),
      isActive: Value(isActive),
      unit: Value(unit),
    );
  }

  factory ProductItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductItem(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      name: serializer.fromJson<String>(json['name']),
      variantCombination: serializer.fromJson<String?>(
        json['variantCombination'],
      ),
      sku: serializer.fromJson<String?>(json['sku']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      trackInventory: serializer.fromJson<bool>(json['trackInventory']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      unit: serializer.fromJson<String>(json['unit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'name': serializer.toJson<String>(name),
      'variantCombination': serializer.toJson<String?>(variantCombination),
      'sku': serializer.toJson<String?>(sku),
      'barcode': serializer.toJson<String?>(barcode),
      'trackInventory': serializer.toJson<bool>(trackInventory),
      'isActive': serializer.toJson<bool>(isActive),
      'unit': serializer.toJson<String>(unit),
    };
  }

  ProductItem copyWith({
    String? id,
    String? productId,
    String? name,
    Value<String?> variantCombination = const Value.absent(),
    Value<String?> sku = const Value.absent(),
    Value<String?> barcode = const Value.absent(),
    bool? trackInventory,
    bool? isActive,
    String? unit,
  }) => ProductItem(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    name: name ?? this.name,
    variantCombination: variantCombination.present
        ? variantCombination.value
        : this.variantCombination,
    sku: sku.present ? sku.value : this.sku,
    barcode: barcode.present ? barcode.value : this.barcode,
    trackInventory: trackInventory ?? this.trackInventory,
    isActive: isActive ?? this.isActive,
    unit: unit ?? this.unit,
  );
  ProductItem copyWithCompanion(ProductItemsCompanion data) {
    return ProductItem(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      name: data.name.present ? data.name.value : this.name,
      variantCombination: data.variantCombination.present
          ? data.variantCombination.value
          : this.variantCombination,
      sku: data.sku.present ? data.sku.value : this.sku,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      trackInventory: data.trackInventory.present
          ? data.trackInventory.value
          : this.trackInventory,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      unit: data.unit.present ? data.unit.value : this.unit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductItem(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('name: $name, ')
          ..write('variantCombination: $variantCombination, ')
          ..write('sku: $sku, ')
          ..write('barcode: $barcode, ')
          ..write('trackInventory: $trackInventory, ')
          ..write('isActive: $isActive, ')
          ..write('unit: $unit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    name,
    variantCombination,
    sku,
    barcode,
    trackInventory,
    isActive,
    unit,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductItem &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.name == this.name &&
          other.variantCombination == this.variantCombination &&
          other.sku == this.sku &&
          other.barcode == this.barcode &&
          other.trackInventory == this.trackInventory &&
          other.isActive == this.isActive &&
          other.unit == this.unit);
}

class ProductItemsCompanion extends UpdateCompanion<ProductItem> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String> name;
  final Value<String?> variantCombination;
  final Value<String?> sku;
  final Value<String?> barcode;
  final Value<bool> trackInventory;
  final Value<bool> isActive;
  final Value<String> unit;
  final Value<int> rowid;
  const ProductItemsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.name = const Value.absent(),
    this.variantCombination = const Value.absent(),
    this.sku = const Value.absent(),
    this.barcode = const Value.absent(),
    this.trackInventory = const Value.absent(),
    this.isActive = const Value.absent(),
    this.unit = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductItemsCompanion.insert({
    required String id,
    required String productId,
    required String name,
    this.variantCombination = const Value.absent(),
    this.sku = const Value.absent(),
    this.barcode = const Value.absent(),
    this.trackInventory = const Value.absent(),
    this.isActive = const Value.absent(),
    this.unit = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       name = Value(name);
  static Insertable<ProductItem> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? name,
    Expression<String>? variantCombination,
    Expression<String>? sku,
    Expression<String>? barcode,
    Expression<bool>? trackInventory,
    Expression<bool>? isActive,
    Expression<String>? unit,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (name != null) 'name': name,
      if (variantCombination != null) 'variant_combination': variantCombination,
      if (sku != null) 'sku': sku,
      if (barcode != null) 'barcode': barcode,
      if (trackInventory != null) 'track_inventory': trackInventory,
      if (isActive != null) 'is_active': isActive,
      if (unit != null) 'unit': unit,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String>? name,
    Value<String?>? variantCombination,
    Value<String?>? sku,
    Value<String?>? barcode,
    Value<bool>? trackInventory,
    Value<bool>? isActive,
    Value<String>? unit,
    Value<int>? rowid,
  }) {
    return ProductItemsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      variantCombination: variantCombination ?? this.variantCombination,
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      trackInventory: trackInventory ?? this.trackInventory,
      isActive: isActive ?? this.isActive,
      unit: unit ?? this.unit,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (variantCombination.present) {
      map['variant_combination'] = Variable<String>(variantCombination.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (trackInventory.present) {
      map['track_inventory'] = Variable<bool>(trackInventory.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductItemsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('name: $name, ')
          ..write('variantCombination: $variantCombination, ')
          ..write('sku: $sku, ')
          ..write('barcode: $barcode, ')
          ..write('trackInventory: $trackInventory, ')
          ..write('isActive: $isActive, ')
          ..write('unit: $unit, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductItemVariantGroupOptionsTable
    extends ProductItemVariantGroupOptions
    with
        TableInfo<
          $ProductItemVariantGroupOptionsTable,
          ProductItemVariantGroupOption
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductItemVariantGroupOptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _productItemIdMeta = const VerificationMeta(
    'productItemId',
  );
  @override
  late final GeneratedColumn<String> productItemId = GeneratedColumn<String>(
    'product_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES product_items (id)',
    ),
  );
  static const VerificationMeta _variantGroupOptionIdMeta =
      const VerificationMeta('variantGroupOptionId');
  @override
  late final GeneratedColumn<String> variantGroupOptionId =
      GeneratedColumn<String>(
        'variant_group_option_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES variant_group_options (id)',
        ),
      );
  @override
  List<GeneratedColumn> get $columns => [productItemId, variantGroupOptionId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_item_variant_group_options';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductItemVariantGroupOption> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('product_item_id')) {
      context.handle(
        _productItemIdMeta,
        productItemId.isAcceptableOrUnknown(
          data['product_item_id']!,
          _productItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_productItemIdMeta);
    }
    if (data.containsKey('variant_group_option_id')) {
      context.handle(
        _variantGroupOptionIdMeta,
        variantGroupOptionId.isAcceptableOrUnknown(
          data['variant_group_option_id']!,
          _variantGroupOptionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_variantGroupOptionIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {productItemId, variantGroupOptionId};
  @override
  ProductItemVariantGroupOption map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductItemVariantGroupOption(
      productItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_item_id'],
      )!,
      variantGroupOptionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant_group_option_id'],
      )!,
    );
  }

  @override
  $ProductItemVariantGroupOptionsTable createAlias(String alias) {
    return $ProductItemVariantGroupOptionsTable(attachedDatabase, alias);
  }
}

class ProductItemVariantGroupOption extends DataClass
    implements Insertable<ProductItemVariantGroupOption> {
  final String productItemId;
  final String variantGroupOptionId;
  const ProductItemVariantGroupOption({
    required this.productItemId,
    required this.variantGroupOptionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['product_item_id'] = Variable<String>(productItemId);
    map['variant_group_option_id'] = Variable<String>(variantGroupOptionId);
    return map;
  }

  ProductItemVariantGroupOptionsCompanion toCompanion(bool nullToAbsent) {
    return ProductItemVariantGroupOptionsCompanion(
      productItemId: Value(productItemId),
      variantGroupOptionId: Value(variantGroupOptionId),
    );
  }

  factory ProductItemVariantGroupOption.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductItemVariantGroupOption(
      productItemId: serializer.fromJson<String>(json['productItemId']),
      variantGroupOptionId: serializer.fromJson<String>(
        json['variantGroupOptionId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'productItemId': serializer.toJson<String>(productItemId),
      'variantGroupOptionId': serializer.toJson<String>(variantGroupOptionId),
    };
  }

  ProductItemVariantGroupOption copyWith({
    String? productItemId,
    String? variantGroupOptionId,
  }) => ProductItemVariantGroupOption(
    productItemId: productItemId ?? this.productItemId,
    variantGroupOptionId: variantGroupOptionId ?? this.variantGroupOptionId,
  );
  ProductItemVariantGroupOption copyWithCompanion(
    ProductItemVariantGroupOptionsCompanion data,
  ) {
    return ProductItemVariantGroupOption(
      productItemId: data.productItemId.present
          ? data.productItemId.value
          : this.productItemId,
      variantGroupOptionId: data.variantGroupOptionId.present
          ? data.variantGroupOptionId.value
          : this.variantGroupOptionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductItemVariantGroupOption(')
          ..write('productItemId: $productItemId, ')
          ..write('variantGroupOptionId: $variantGroupOptionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(productItemId, variantGroupOptionId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductItemVariantGroupOption &&
          other.productItemId == this.productItemId &&
          other.variantGroupOptionId == this.variantGroupOptionId);
}

class ProductItemVariantGroupOptionsCompanion
    extends UpdateCompanion<ProductItemVariantGroupOption> {
  final Value<String> productItemId;
  final Value<String> variantGroupOptionId;
  final Value<int> rowid;
  const ProductItemVariantGroupOptionsCompanion({
    this.productItemId = const Value.absent(),
    this.variantGroupOptionId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductItemVariantGroupOptionsCompanion.insert({
    required String productItemId,
    required String variantGroupOptionId,
    this.rowid = const Value.absent(),
  }) : productItemId = Value(productItemId),
       variantGroupOptionId = Value(variantGroupOptionId);
  static Insertable<ProductItemVariantGroupOption> custom({
    Expression<String>? productItemId,
    Expression<String>? variantGroupOptionId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (productItemId != null) 'product_item_id': productItemId,
      if (variantGroupOptionId != null)
        'variant_group_option_id': variantGroupOptionId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductItemVariantGroupOptionsCompanion copyWith({
    Value<String>? productItemId,
    Value<String>? variantGroupOptionId,
    Value<int>? rowid,
  }) {
    return ProductItemVariantGroupOptionsCompanion(
      productItemId: productItemId ?? this.productItemId,
      variantGroupOptionId: variantGroupOptionId ?? this.variantGroupOptionId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (productItemId.present) {
      map['product_item_id'] = Variable<String>(productItemId.value);
    }
    if (variantGroupOptionId.present) {
      map['variant_group_option_id'] = Variable<String>(
        variantGroupOptionId.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductItemVariantGroupOptionsCompanion(')
          ..write('productItemId: $productItemId, ')
          ..write('variantGroupOptionId: $variantGroupOptionId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InventoriesTable extends Inventories
    with TableInfo<$InventoriesTable, Inventory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _productItemIdMeta = const VerificationMeta(
    'productItemId',
  );
  @override
  late final GeneratedColumn<String> productItemId = GeneratedColumn<String>(
    'product_item_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES product_items (id)',
    ),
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
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  @override
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
    'sku',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _trackInventoryMeta = const VerificationMeta(
    'trackInventory',
  );
  @override
  late final GeneratedColumn<bool> trackInventory = GeneratedColumn<bool>(
    'track_inventory',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("track_inventory" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _stockMeta = const VerificationMeta('stock');
  @override
  late final GeneratedColumn<double> stock = GeneratedColumn<double>(
    'stock',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Pcs'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    productItemId,
    name,
    sku,
    barcode,
    trackInventory,
    isActive,
    stock,
    unit,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventories';
  @override
  VerificationContext validateIntegrity(
    Insertable<Inventory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('product_item_id')) {
      context.handle(
        _productItemIdMeta,
        productItemId.isAcceptableOrUnknown(
          data['product_item_id']!,
          _productItemIdMeta,
        ),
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
    if (data.containsKey('sku')) {
      context.handle(
        _skuMeta,
        sku.isAcceptableOrUnknown(data['sku']!, _skuMeta),
      );
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('track_inventory')) {
      context.handle(
        _trackInventoryMeta,
        trackInventory.isAcceptableOrUnknown(
          data['track_inventory']!,
          _trackInventoryMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('stock')) {
      context.handle(
        _stockMeta,
        stock.isAcceptableOrUnknown(data['stock']!, _stockMeta),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Inventory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Inventory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      productItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_item_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      sku: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sku'],
      ),
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      trackInventory: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}track_inventory'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      stock: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}stock'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
    );
  }

  @override
  $InventoriesTable createAlias(String alias) {
    return $InventoriesTable(attachedDatabase, alias);
  }
}

class Inventory extends DataClass implements Insertable<Inventory> {
  final String id;
  final String productId;
  final String? productItemId;
  final String name;
  final String? sku;
  final String? barcode;
  final bool trackInventory;
  final bool isActive;
  final double stock;
  final String unit;
  const Inventory({
    required this.id,
    required this.productId,
    this.productItemId,
    required this.name,
    this.sku,
    this.barcode,
    required this.trackInventory,
    required this.isActive,
    required this.stock,
    required this.unit,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || productItemId != null) {
      map['product_item_id'] = Variable<String>(productItemId);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || sku != null) {
      map['sku'] = Variable<String>(sku);
    }
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    map['track_inventory'] = Variable<bool>(trackInventory);
    map['is_active'] = Variable<bool>(isActive);
    map['stock'] = Variable<double>(stock);
    map['unit'] = Variable<String>(unit);
    return map;
  }

  InventoriesCompanion toCompanion(bool nullToAbsent) {
    return InventoriesCompanion(
      id: Value(id),
      productId: Value(productId),
      productItemId: productItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(productItemId),
      name: Value(name),
      sku: sku == null && nullToAbsent ? const Value.absent() : Value(sku),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      trackInventory: Value(trackInventory),
      isActive: Value(isActive),
      stock: Value(stock),
      unit: Value(unit),
    );
  }

  factory Inventory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Inventory(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      productItemId: serializer.fromJson<String?>(json['productItemId']),
      name: serializer.fromJson<String>(json['name']),
      sku: serializer.fromJson<String?>(json['sku']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      trackInventory: serializer.fromJson<bool>(json['trackInventory']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      stock: serializer.fromJson<double>(json['stock']),
      unit: serializer.fromJson<String>(json['unit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'productItemId': serializer.toJson<String?>(productItemId),
      'name': serializer.toJson<String>(name),
      'sku': serializer.toJson<String?>(sku),
      'barcode': serializer.toJson<String?>(barcode),
      'trackInventory': serializer.toJson<bool>(trackInventory),
      'isActive': serializer.toJson<bool>(isActive),
      'stock': serializer.toJson<double>(stock),
      'unit': serializer.toJson<String>(unit),
    };
  }

  Inventory copyWith({
    String? id,
    String? productId,
    Value<String?> productItemId = const Value.absent(),
    String? name,
    Value<String?> sku = const Value.absent(),
    Value<String?> barcode = const Value.absent(),
    bool? trackInventory,
    bool? isActive,
    double? stock,
    String? unit,
  }) => Inventory(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    productItemId: productItemId.present
        ? productItemId.value
        : this.productItemId,
    name: name ?? this.name,
    sku: sku.present ? sku.value : this.sku,
    barcode: barcode.present ? barcode.value : this.barcode,
    trackInventory: trackInventory ?? this.trackInventory,
    isActive: isActive ?? this.isActive,
    stock: stock ?? this.stock,
    unit: unit ?? this.unit,
  );
  Inventory copyWithCompanion(InventoriesCompanion data) {
    return Inventory(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      productItemId: data.productItemId.present
          ? data.productItemId.value
          : this.productItemId,
      name: data.name.present ? data.name.value : this.name,
      sku: data.sku.present ? data.sku.value : this.sku,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      trackInventory: data.trackInventory.present
          ? data.trackInventory.value
          : this.trackInventory,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      stock: data.stock.present ? data.stock.value : this.stock,
      unit: data.unit.present ? data.unit.value : this.unit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Inventory(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('productItemId: $productItemId, ')
          ..write('name: $name, ')
          ..write('sku: $sku, ')
          ..write('barcode: $barcode, ')
          ..write('trackInventory: $trackInventory, ')
          ..write('isActive: $isActive, ')
          ..write('stock: $stock, ')
          ..write('unit: $unit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    productItemId,
    name,
    sku,
    barcode,
    trackInventory,
    isActive,
    stock,
    unit,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Inventory &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.productItemId == this.productItemId &&
          other.name == this.name &&
          other.sku == this.sku &&
          other.barcode == this.barcode &&
          other.trackInventory == this.trackInventory &&
          other.isActive == this.isActive &&
          other.stock == this.stock &&
          other.unit == this.unit);
}

class InventoriesCompanion extends UpdateCompanion<Inventory> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String?> productItemId;
  final Value<String> name;
  final Value<String?> sku;
  final Value<String?> barcode;
  final Value<bool> trackInventory;
  final Value<bool> isActive;
  final Value<double> stock;
  final Value<String> unit;
  final Value<int> rowid;
  const InventoriesCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.productItemId = const Value.absent(),
    this.name = const Value.absent(),
    this.sku = const Value.absent(),
    this.barcode = const Value.absent(),
    this.trackInventory = const Value.absent(),
    this.isActive = const Value.absent(),
    this.stock = const Value.absent(),
    this.unit = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventoriesCompanion.insert({
    required String id,
    required String productId,
    this.productItemId = const Value.absent(),
    required String name,
    this.sku = const Value.absent(),
    this.barcode = const Value.absent(),
    this.trackInventory = const Value.absent(),
    this.isActive = const Value.absent(),
    this.stock = const Value.absent(),
    this.unit = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       name = Value(name);
  static Insertable<Inventory> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? productItemId,
    Expression<String>? name,
    Expression<String>? sku,
    Expression<String>? barcode,
    Expression<bool>? trackInventory,
    Expression<bool>? isActive,
    Expression<double>? stock,
    Expression<String>? unit,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (productItemId != null) 'product_item_id': productItemId,
      if (name != null) 'name': name,
      if (sku != null) 'sku': sku,
      if (barcode != null) 'barcode': barcode,
      if (trackInventory != null) 'track_inventory': trackInventory,
      if (isActive != null) 'is_active': isActive,
      if (stock != null) 'stock': stock,
      if (unit != null) 'unit': unit,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String?>? productItemId,
    Value<String>? name,
    Value<String?>? sku,
    Value<String?>? barcode,
    Value<bool>? trackInventory,
    Value<bool>? isActive,
    Value<double>? stock,
    Value<String>? unit,
    Value<int>? rowid,
  }) {
    return InventoriesCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productItemId: productItemId ?? this.productItemId,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      trackInventory: trackInventory ?? this.trackInventory,
      isActive: isActive ?? this.isActive,
      stock: stock ?? this.stock,
      unit: unit ?? this.unit,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (productItemId.present) {
      map['product_item_id'] = Variable<String>(productItemId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (trackInventory.present) {
      map['track_inventory'] = Variable<bool>(trackInventory.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (stock.present) {
      map['stock'] = Variable<double>(stock.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoriesCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('productItemId: $productItemId, ')
          ..write('name: $name, ')
          ..write('sku: $sku, ')
          ..write('barcode: $barcode, ')
          ..write('trackInventory: $trackInventory, ')
          ..write('isActive: $isActive, ')
          ..write('stock: $stock, ')
          ..write('unit: $unit, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InventoryItemVariantGroupOptionsTable
    extends InventoryItemVariantGroupOptions
    with
        TableInfo<
          $InventoryItemVariantGroupOptionsTable,
          InventoryItemVariantGroupOption
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoryItemVariantGroupOptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _inventoryItemIdMeta = const VerificationMeta(
    'inventoryItemId',
  );
  @override
  late final GeneratedColumn<String> inventoryItemId = GeneratedColumn<String>(
    'inventory_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES inventories (id)',
    ),
  );
  static const VerificationMeta _variantGroupOptionIdMeta =
      const VerificationMeta('variantGroupOptionId');
  @override
  late final GeneratedColumn<String> variantGroupOptionId =
      GeneratedColumn<String>(
        'variant_group_option_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES variant_group_options (id)',
        ),
      );
  @override
  List<GeneratedColumn> get $columns => [inventoryItemId, variantGroupOptionId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_item_variant_group_options';
  @override
  VerificationContext validateIntegrity(
    Insertable<InventoryItemVariantGroupOption> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('inventory_item_id')) {
      context.handle(
        _inventoryItemIdMeta,
        inventoryItemId.isAcceptableOrUnknown(
          data['inventory_item_id']!,
          _inventoryItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_inventoryItemIdMeta);
    }
    if (data.containsKey('variant_group_option_id')) {
      context.handle(
        _variantGroupOptionIdMeta,
        variantGroupOptionId.isAcceptableOrUnknown(
          data['variant_group_option_id']!,
          _variantGroupOptionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_variantGroupOptionIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    inventoryItemId,
    variantGroupOptionId,
  };
  @override
  InventoryItemVariantGroupOption map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventoryItemVariantGroupOption(
      inventoryItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inventory_item_id'],
      )!,
      variantGroupOptionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant_group_option_id'],
      )!,
    );
  }

  @override
  $InventoryItemVariantGroupOptionsTable createAlias(String alias) {
    return $InventoryItemVariantGroupOptionsTable(attachedDatabase, alias);
  }
}

class InventoryItemVariantGroupOption extends DataClass
    implements Insertable<InventoryItemVariantGroupOption> {
  final String inventoryItemId;
  final String variantGroupOptionId;
  const InventoryItemVariantGroupOption({
    required this.inventoryItemId,
    required this.variantGroupOptionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['inventory_item_id'] = Variable<String>(inventoryItemId);
    map['variant_group_option_id'] = Variable<String>(variantGroupOptionId);
    return map;
  }

  InventoryItemVariantGroupOptionsCompanion toCompanion(bool nullToAbsent) {
    return InventoryItemVariantGroupOptionsCompanion(
      inventoryItemId: Value(inventoryItemId),
      variantGroupOptionId: Value(variantGroupOptionId),
    );
  }

  factory InventoryItemVariantGroupOption.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventoryItemVariantGroupOption(
      inventoryItemId: serializer.fromJson<String>(json['inventoryItemId']),
      variantGroupOptionId: serializer.fromJson<String>(
        json['variantGroupOptionId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'inventoryItemId': serializer.toJson<String>(inventoryItemId),
      'variantGroupOptionId': serializer.toJson<String>(variantGroupOptionId),
    };
  }

  InventoryItemVariantGroupOption copyWith({
    String? inventoryItemId,
    String? variantGroupOptionId,
  }) => InventoryItemVariantGroupOption(
    inventoryItemId: inventoryItemId ?? this.inventoryItemId,
    variantGroupOptionId: variantGroupOptionId ?? this.variantGroupOptionId,
  );
  InventoryItemVariantGroupOption copyWithCompanion(
    InventoryItemVariantGroupOptionsCompanion data,
  ) {
    return InventoryItemVariantGroupOption(
      inventoryItemId: data.inventoryItemId.present
          ? data.inventoryItemId.value
          : this.inventoryItemId,
      variantGroupOptionId: data.variantGroupOptionId.present
          ? data.variantGroupOptionId.value
          : this.variantGroupOptionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventoryItemVariantGroupOption(')
          ..write('inventoryItemId: $inventoryItemId, ')
          ..write('variantGroupOptionId: $variantGroupOptionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(inventoryItemId, variantGroupOptionId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryItemVariantGroupOption &&
          other.inventoryItemId == this.inventoryItemId &&
          other.variantGroupOptionId == this.variantGroupOptionId);
}

class InventoryItemVariantGroupOptionsCompanion
    extends UpdateCompanion<InventoryItemVariantGroupOption> {
  final Value<String> inventoryItemId;
  final Value<String> variantGroupOptionId;
  final Value<int> rowid;
  const InventoryItemVariantGroupOptionsCompanion({
    this.inventoryItemId = const Value.absent(),
    this.variantGroupOptionId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventoryItemVariantGroupOptionsCompanion.insert({
    required String inventoryItemId,
    required String variantGroupOptionId,
    this.rowid = const Value.absent(),
  }) : inventoryItemId = Value(inventoryItemId),
       variantGroupOptionId = Value(variantGroupOptionId);
  static Insertable<InventoryItemVariantGroupOption> custom({
    Expression<String>? inventoryItemId,
    Expression<String>? variantGroupOptionId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (inventoryItemId != null) 'inventory_item_id': inventoryItemId,
      if (variantGroupOptionId != null)
        'variant_group_option_id': variantGroupOptionId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventoryItemVariantGroupOptionsCompanion copyWith({
    Value<String>? inventoryItemId,
    Value<String>? variantGroupOptionId,
    Value<int>? rowid,
  }) {
    return InventoryItemVariantGroupOptionsCompanion(
      inventoryItemId: inventoryItemId ?? this.inventoryItemId,
      variantGroupOptionId: variantGroupOptionId ?? this.variantGroupOptionId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (inventoryItemId.present) {
      map['inventory_item_id'] = Variable<String>(inventoryItemId.value);
    }
    if (variantGroupOptionId.present) {
      map['variant_group_option_id'] = Variable<String>(
        variantGroupOptionId.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoryItemVariantGroupOptionsCompanion(')
          ..write('inventoryItemId: $inventoryItemId, ')
          ..write('variantGroupOptionId: $variantGroupOptionId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ModifierGroupsTable extends ModifierGroups
    with TableInfo<$ModifierGroupsTable, ModifierGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ModifierGroupsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _minSelectedMeta = const VerificationMeta(
    'minSelected',
  );
  @override
  late final GeneratedColumn<int> minSelected = GeneratedColumn<int>(
    'min_selected',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _maxSelectedMeta = const VerificationMeta(
    'maxSelected',
  );
  @override
  late final GeneratedColumn<int> maxSelected = GeneratedColumn<int>(
    'max_selected',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    minSelected,
    maxSelected,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'modifier_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<ModifierGroup> instance, {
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
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('min_selected')) {
      context.handle(
        _minSelectedMeta,
        minSelected.isAcceptableOrUnknown(
          data['min_selected']!,
          _minSelectedMeta,
        ),
      );
    }
    if (data.containsKey('max_selected')) {
      context.handle(
        _maxSelectedMeta,
        maxSelected.isAcceptableOrUnknown(
          data['max_selected']!,
          _maxSelectedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ModifierGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ModifierGroup(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      ),
      minSelected: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}min_selected'],
      )!,
      maxSelected: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_selected'],
      )!,
    );
  }

  @override
  $ModifierGroupsTable createAlias(String alias) {
    return $ModifierGroupsTable(attachedDatabase, alias);
  }
}

class ModifierGroup extends DataClass implements Insertable<ModifierGroup> {
  final String id;
  final String name;
  final String? type;
  final int minSelected;
  final int maxSelected;
  const ModifierGroup({
    required this.id,
    required this.name,
    this.type,
    required this.minSelected,
    required this.maxSelected,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || type != null) {
      map['type'] = Variable<String>(type);
    }
    map['min_selected'] = Variable<int>(minSelected);
    map['max_selected'] = Variable<int>(maxSelected);
    return map;
  }

  ModifierGroupsCompanion toCompanion(bool nullToAbsent) {
    return ModifierGroupsCompanion(
      id: Value(id),
      name: Value(name),
      type: type == null && nullToAbsent ? const Value.absent() : Value(type),
      minSelected: Value(minSelected),
      maxSelected: Value(maxSelected),
    );
  }

  factory ModifierGroup.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ModifierGroup(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String?>(json['type']),
      minSelected: serializer.fromJson<int>(json['minSelected']),
      maxSelected: serializer.fromJson<int>(json['maxSelected']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String?>(type),
      'minSelected': serializer.toJson<int>(minSelected),
      'maxSelected': serializer.toJson<int>(maxSelected),
    };
  }

  ModifierGroup copyWith({
    String? id,
    String? name,
    Value<String?> type = const Value.absent(),
    int? minSelected,
    int? maxSelected,
  }) => ModifierGroup(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type.present ? type.value : this.type,
    minSelected: minSelected ?? this.minSelected,
    maxSelected: maxSelected ?? this.maxSelected,
  );
  ModifierGroup copyWithCompanion(ModifierGroupsCompanion data) {
    return ModifierGroup(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      minSelected: data.minSelected.present
          ? data.minSelected.value
          : this.minSelected,
      maxSelected: data.maxSelected.present
          ? data.maxSelected.value
          : this.maxSelected,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ModifierGroup(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('minSelected: $minSelected, ')
          ..write('maxSelected: $maxSelected')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, type, minSelected, maxSelected);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ModifierGroup &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.minSelected == this.minSelected &&
          other.maxSelected == this.maxSelected);
}

class ModifierGroupsCompanion extends UpdateCompanion<ModifierGroup> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> type;
  final Value<int> minSelected;
  final Value<int> maxSelected;
  final Value<int> rowid;
  const ModifierGroupsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.minSelected = const Value.absent(),
    this.maxSelected = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ModifierGroupsCompanion.insert({
    required String id,
    required String name,
    this.type = const Value.absent(),
    this.minSelected = const Value.absent(),
    this.maxSelected = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<ModifierGroup> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<int>? minSelected,
    Expression<int>? maxSelected,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (minSelected != null) 'min_selected': minSelected,
      if (maxSelected != null) 'max_selected': maxSelected,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ModifierGroupsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? type,
    Value<int>? minSelected,
    Value<int>? maxSelected,
    Value<int>? rowid,
  }) {
    return ModifierGroupsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      minSelected: minSelected ?? this.minSelected,
      maxSelected: maxSelected ?? this.maxSelected,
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
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (minSelected.present) {
      map['min_selected'] = Variable<int>(minSelected.value);
    }
    if (maxSelected.present) {
      map['max_selected'] = Variable<int>(maxSelected.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ModifierGroupsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('minSelected: $minSelected, ')
          ..write('maxSelected: $maxSelected, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductModifierGroupsTable extends ProductModifierGroups
    with TableInfo<$ProductModifierGroupsTable, ProductModifierGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductModifierGroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _modifierGroupIdMeta = const VerificationMeta(
    'modifierGroupId',
  );
  @override
  late final GeneratedColumn<String> modifierGroupId = GeneratedColumn<String>(
    'modifier_group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES modifier_groups (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [productId, modifierGroupId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_modifier_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductModifierGroup> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('modifier_group_id')) {
      context.handle(
        _modifierGroupIdMeta,
        modifierGroupId.isAcceptableOrUnknown(
          data['modifier_group_id']!,
          _modifierGroupIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_modifierGroupIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {productId, modifierGroupId};
  @override
  ProductModifierGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductModifierGroup(
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      modifierGroupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}modifier_group_id'],
      )!,
    );
  }

  @override
  $ProductModifierGroupsTable createAlias(String alias) {
    return $ProductModifierGroupsTable(attachedDatabase, alias);
  }
}

class ProductModifierGroup extends DataClass
    implements Insertable<ProductModifierGroup> {
  final String productId;
  final String modifierGroupId;
  const ProductModifierGroup({
    required this.productId,
    required this.modifierGroupId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['product_id'] = Variable<String>(productId);
    map['modifier_group_id'] = Variable<String>(modifierGroupId);
    return map;
  }

  ProductModifierGroupsCompanion toCompanion(bool nullToAbsent) {
    return ProductModifierGroupsCompanion(
      productId: Value(productId),
      modifierGroupId: Value(modifierGroupId),
    );
  }

  factory ProductModifierGroup.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductModifierGroup(
      productId: serializer.fromJson<String>(json['productId']),
      modifierGroupId: serializer.fromJson<String>(json['modifierGroupId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'productId': serializer.toJson<String>(productId),
      'modifierGroupId': serializer.toJson<String>(modifierGroupId),
    };
  }

  ProductModifierGroup copyWith({String? productId, String? modifierGroupId}) =>
      ProductModifierGroup(
        productId: productId ?? this.productId,
        modifierGroupId: modifierGroupId ?? this.modifierGroupId,
      );
  ProductModifierGroup copyWithCompanion(ProductModifierGroupsCompanion data) {
    return ProductModifierGroup(
      productId: data.productId.present ? data.productId.value : this.productId,
      modifierGroupId: data.modifierGroupId.present
          ? data.modifierGroupId.value
          : this.modifierGroupId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductModifierGroup(')
          ..write('productId: $productId, ')
          ..write('modifierGroupId: $modifierGroupId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(productId, modifierGroupId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductModifierGroup &&
          other.productId == this.productId &&
          other.modifierGroupId == this.modifierGroupId);
}

class ProductModifierGroupsCompanion
    extends UpdateCompanion<ProductModifierGroup> {
  final Value<String> productId;
  final Value<String> modifierGroupId;
  final Value<int> rowid;
  const ProductModifierGroupsCompanion({
    this.productId = const Value.absent(),
    this.modifierGroupId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductModifierGroupsCompanion.insert({
    required String productId,
    required String modifierGroupId,
    this.rowid = const Value.absent(),
  }) : productId = Value(productId),
       modifierGroupId = Value(modifierGroupId);
  static Insertable<ProductModifierGroup> custom({
    Expression<String>? productId,
    Expression<String>? modifierGroupId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (productId != null) 'product_id': productId,
      if (modifierGroupId != null) 'modifier_group_id': modifierGroupId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductModifierGroupsCompanion copyWith({
    Value<String>? productId,
    Value<String>? modifierGroupId,
    Value<int>? rowid,
  }) {
    return ProductModifierGroupsCompanion(
      productId: productId ?? this.productId,
      modifierGroupId: modifierGroupId ?? this.modifierGroupId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (modifierGroupId.present) {
      map['modifier_group_id'] = Variable<String>(modifierGroupId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductModifierGroupsCompanion(')
          ..write('productId: $productId, ')
          ..write('modifierGroupId: $modifierGroupId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ModifierOptionsTable extends ModifierOptions
    with TableInfo<$ModifierOptionsTable, ModifierOption> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ModifierOptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modifierGroupIdMeta = const VerificationMeta(
    'modifierGroupId',
  );
  @override
  late final GeneratedColumn<String> modifierGroupId = GeneratedColumn<String>(
    'modifier_group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES modifier_groups (id)',
    ),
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
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<double> price = GeneratedColumn<double>(
    'price',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, modifierGroupId, name, price];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'modifier_options';
  @override
  VerificationContext validateIntegrity(
    Insertable<ModifierOption> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('modifier_group_id')) {
      context.handle(
        _modifierGroupIdMeta,
        modifierGroupId.isAcceptableOrUnknown(
          data['modifier_group_id']!,
          _modifierGroupIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_modifierGroupIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('price')) {
      context.handle(
        _priceMeta,
        price.isAcceptableOrUnknown(data['price']!, _priceMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ModifierOption map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ModifierOption(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      modifierGroupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}modifier_group_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      price: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}price'],
      )!,
    );
  }

  @override
  $ModifierOptionsTable createAlias(String alias) {
    return $ModifierOptionsTable(attachedDatabase, alias);
  }
}

class ModifierOption extends DataClass implements Insertable<ModifierOption> {
  final String id;
  final String modifierGroupId;
  final String name;
  final double price;
  const ModifierOption({
    required this.id,
    required this.modifierGroupId,
    required this.name,
    required this.price,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['modifier_group_id'] = Variable<String>(modifierGroupId);
    map['name'] = Variable<String>(name);
    map['price'] = Variable<double>(price);
    return map;
  }

  ModifierOptionsCompanion toCompanion(bool nullToAbsent) {
    return ModifierOptionsCompanion(
      id: Value(id),
      modifierGroupId: Value(modifierGroupId),
      name: Value(name),
      price: Value(price),
    );
  }

  factory ModifierOption.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ModifierOption(
      id: serializer.fromJson<String>(json['id']),
      modifierGroupId: serializer.fromJson<String>(json['modifierGroupId']),
      name: serializer.fromJson<String>(json['name']),
      price: serializer.fromJson<double>(json['price']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'modifierGroupId': serializer.toJson<String>(modifierGroupId),
      'name': serializer.toJson<String>(name),
      'price': serializer.toJson<double>(price),
    };
  }

  ModifierOption copyWith({
    String? id,
    String? modifierGroupId,
    String? name,
    double? price,
  }) => ModifierOption(
    id: id ?? this.id,
    modifierGroupId: modifierGroupId ?? this.modifierGroupId,
    name: name ?? this.name,
    price: price ?? this.price,
  );
  ModifierOption copyWithCompanion(ModifierOptionsCompanion data) {
    return ModifierOption(
      id: data.id.present ? data.id.value : this.id,
      modifierGroupId: data.modifierGroupId.present
          ? data.modifierGroupId.value
          : this.modifierGroupId,
      name: data.name.present ? data.name.value : this.name,
      price: data.price.present ? data.price.value : this.price,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ModifierOption(')
          ..write('id: $id, ')
          ..write('modifierGroupId: $modifierGroupId, ')
          ..write('name: $name, ')
          ..write('price: $price')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, modifierGroupId, name, price);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ModifierOption &&
          other.id == this.id &&
          other.modifierGroupId == this.modifierGroupId &&
          other.name == this.name &&
          other.price == this.price);
}

class ModifierOptionsCompanion extends UpdateCompanion<ModifierOption> {
  final Value<String> id;
  final Value<String> modifierGroupId;
  final Value<String> name;
  final Value<double> price;
  final Value<int> rowid;
  const ModifierOptionsCompanion({
    this.id = const Value.absent(),
    this.modifierGroupId = const Value.absent(),
    this.name = const Value.absent(),
    this.price = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ModifierOptionsCompanion.insert({
    required String id,
    required String modifierGroupId,
    required String name,
    this.price = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       modifierGroupId = Value(modifierGroupId),
       name = Value(name);
  static Insertable<ModifierOption> custom({
    Expression<String>? id,
    Expression<String>? modifierGroupId,
    Expression<String>? name,
    Expression<double>? price,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (modifierGroupId != null) 'modifier_group_id': modifierGroupId,
      if (name != null) 'name': name,
      if (price != null) 'price': price,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ModifierOptionsCompanion copyWith({
    Value<String>? id,
    Value<String>? modifierGroupId,
    Value<String>? name,
    Value<double>? price,
    Value<int>? rowid,
  }) {
    return ModifierOptionsCompanion(
      id: id ?? this.id,
      modifierGroupId: modifierGroupId ?? this.modifierGroupId,
      name: name ?? this.name,
      price: price ?? this.price,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (modifierGroupId.present) {
      map['modifier_group_id'] = Variable<String>(modifierGroupId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (price.present) {
      map['price'] = Variable<double>(price.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ModifierOptionsCompanion(')
          ..write('id: $id, ')
          ..write('modifierGroupId: $modifierGroupId, ')
          ..write('name: $name, ')
          ..write('price: $price, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductPricesTable extends ProductPrices
    with TableInfo<$ProductPricesTable, ProductPrice> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductPricesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _productItemIdMeta = const VerificationMeta(
    'productItemId',
  );
  @override
  late final GeneratedColumn<String> productItemId = GeneratedColumn<String>(
    'product_item_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES product_items (id)',
    ),
  );
  static const VerificationMeta _inventoryItemIdMeta = const VerificationMeta(
    'inventoryItemId',
  );
  @override
  late final GeneratedColumn<String> inventoryItemId = GeneratedColumn<String>(
    'inventory_item_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES inventories (id)',
    ),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    productItemId,
    inventoryItemId,
    amount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_prices';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductPrice> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('product_item_id')) {
      context.handle(
        _productItemIdMeta,
        productItemId.isAcceptableOrUnknown(
          data['product_item_id']!,
          _productItemIdMeta,
        ),
      );
    }
    if (data.containsKey('inventory_item_id')) {
      context.handle(
        _inventoryItemIdMeta,
        inventoryItemId.isAcceptableOrUnknown(
          data['inventory_item_id']!,
          _inventoryItemIdMeta,
        ),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductPrice map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductPrice(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      productItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_item_id'],
      ),
      inventoryItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inventory_item_id'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
    );
  }

  @override
  $ProductPricesTable createAlias(String alias) {
    return $ProductPricesTable(attachedDatabase, alias);
  }
}

class ProductPrice extends DataClass implements Insertable<ProductPrice> {
  final String id;
  final String productId;
  final String? productItemId;
  final String? inventoryItemId;
  final double amount;
  const ProductPrice({
    required this.id,
    required this.productId,
    this.productItemId,
    this.inventoryItemId,
    required this.amount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || productItemId != null) {
      map['product_item_id'] = Variable<String>(productItemId);
    }
    if (!nullToAbsent || inventoryItemId != null) {
      map['inventory_item_id'] = Variable<String>(inventoryItemId);
    }
    map['amount'] = Variable<double>(amount);
    return map;
  }

  ProductPricesCompanion toCompanion(bool nullToAbsent) {
    return ProductPricesCompanion(
      id: Value(id),
      productId: Value(productId),
      productItemId: productItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(productItemId),
      inventoryItemId: inventoryItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(inventoryItemId),
      amount: Value(amount),
    );
  }

  factory ProductPrice.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductPrice(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      productItemId: serializer.fromJson<String?>(json['productItemId']),
      inventoryItemId: serializer.fromJson<String?>(json['inventoryItemId']),
      amount: serializer.fromJson<double>(json['amount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'productItemId': serializer.toJson<String?>(productItemId),
      'inventoryItemId': serializer.toJson<String?>(inventoryItemId),
      'amount': serializer.toJson<double>(amount),
    };
  }

  ProductPrice copyWith({
    String? id,
    String? productId,
    Value<String?> productItemId = const Value.absent(),
    Value<String?> inventoryItemId = const Value.absent(),
    double? amount,
  }) => ProductPrice(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    productItemId: productItemId.present
        ? productItemId.value
        : this.productItemId,
    inventoryItemId: inventoryItemId.present
        ? inventoryItemId.value
        : this.inventoryItemId,
    amount: amount ?? this.amount,
  );
  ProductPrice copyWithCompanion(ProductPricesCompanion data) {
    return ProductPrice(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      productItemId: data.productItemId.present
          ? data.productItemId.value
          : this.productItemId,
      inventoryItemId: data.inventoryItemId.present
          ? data.inventoryItemId.value
          : this.inventoryItemId,
      amount: data.amount.present ? data.amount.value : this.amount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductPrice(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('productItemId: $productItemId, ')
          ..write('inventoryItemId: $inventoryItemId, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, productId, productItemId, inventoryItemId, amount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductPrice &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.productItemId == this.productItemId &&
          other.inventoryItemId == this.inventoryItemId &&
          other.amount == this.amount);
}

class ProductPricesCompanion extends UpdateCompanion<ProductPrice> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String?> productItemId;
  final Value<String?> inventoryItemId;
  final Value<double> amount;
  final Value<int> rowid;
  const ProductPricesCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.productItemId = const Value.absent(),
    this.inventoryItemId = const Value.absent(),
    this.amount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductPricesCompanion.insert({
    required String id,
    required String productId,
    this.productItemId = const Value.absent(),
    this.inventoryItemId = const Value.absent(),
    this.amount = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId);
  static Insertable<ProductPrice> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? productItemId,
    Expression<String>? inventoryItemId,
    Expression<double>? amount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (productItemId != null) 'product_item_id': productItemId,
      if (inventoryItemId != null) 'inventory_item_id': inventoryItemId,
      if (amount != null) 'amount': amount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductPricesCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String?>? productItemId,
    Value<String?>? inventoryItemId,
    Value<double>? amount,
    Value<int>? rowid,
  }) {
    return ProductPricesCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productItemId: productItemId ?? this.productItemId,
      inventoryItemId: inventoryItemId ?? this.inventoryItemId,
      amount: amount ?? this.amount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (productItemId.present) {
      map['product_item_id'] = Variable<String>(productItemId.value);
    }
    if (inventoryItemId.present) {
      map['inventory_item_id'] = Variable<String>(inventoryItemId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductPricesCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('productItemId: $productItemId, ')
          ..write('inventoryItemId: $inventoryItemId, ')
          ..write('amount: $amount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PaymentMethodsTable extends PaymentMethods
    with TableInfo<$PaymentMethodsTable, PaymentMethod> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaymentMethodsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerMeta = const VerificationMeta(
    'provider',
  );
  @override
  late final GeneratedColumn<String> provider = GeneratedColumn<String>(
    'provider',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountNumberMeta = const VerificationMeta(
    'accountNumber',
  );
  @override
  late final GeneratedColumn<String> accountNumber = GeneratedColumn<String>(
    'account_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountNameMeta = const VerificationMeta(
    'accountName',
  );
  @override
  late final GeneratedColumn<String> accountName = GeneratedColumn<String>(
    'account_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referencePolicyMeta = const VerificationMeta(
    'referencePolicy',
  );
  @override
  late final GeneratedColumn<String> referencePolicy = GeneratedColumn<String>(
    'reference_policy',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('optional'),
  );
  static const VerificationMeta _openCashDrawerMeta = const VerificationMeta(
    'openCashDrawer',
  );
  @override
  late final GeneratedColumn<bool> openCashDrawer = GeneratedColumn<bool>(
    'open_cash_drawer',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("open_cash_drawer" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _instructionsMeta = const VerificationMeta(
    'instructions',
  );
  @override
  late final GeneratedColumn<String> instructions = GeneratedColumn<String>(
    'instructions',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _qrImageUrlMeta = const VerificationMeta(
    'qrImageUrl',
  );
  @override
  late final GeneratedColumn<String> qrImageUrl = GeneratedColumn<String>(
    'qr_image_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isSystemMeta = const VerificationMeta(
    'isSystem',
  );
  @override
  late final GeneratedColumn<bool> isSystem = GeneratedColumn<bool>(
    'is_system',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_system" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    provider,
    accountNumber,
    accountName,
    referencePolicy,
    openCashDrawer,
    instructions,
    qrImageUrl,
    isSystem,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payment_methods';
  @override
  VerificationContext validateIntegrity(
    Insertable<PaymentMethod> instance, {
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
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('provider')) {
      context.handle(
        _providerMeta,
        provider.isAcceptableOrUnknown(data['provider']!, _providerMeta),
      );
    }
    if (data.containsKey('account_number')) {
      context.handle(
        _accountNumberMeta,
        accountNumber.isAcceptableOrUnknown(
          data['account_number']!,
          _accountNumberMeta,
        ),
      );
    }
    if (data.containsKey('account_name')) {
      context.handle(
        _accountNameMeta,
        accountName.isAcceptableOrUnknown(
          data['account_name']!,
          _accountNameMeta,
        ),
      );
    }
    if (data.containsKey('reference_policy')) {
      context.handle(
        _referencePolicyMeta,
        referencePolicy.isAcceptableOrUnknown(
          data['reference_policy']!,
          _referencePolicyMeta,
        ),
      );
    }
    if (data.containsKey('open_cash_drawer')) {
      context.handle(
        _openCashDrawerMeta,
        openCashDrawer.isAcceptableOrUnknown(
          data['open_cash_drawer']!,
          _openCashDrawerMeta,
        ),
      );
    }
    if (data.containsKey('instructions')) {
      context.handle(
        _instructionsMeta,
        instructions.isAcceptableOrUnknown(
          data['instructions']!,
          _instructionsMeta,
        ),
      );
    }
    if (data.containsKey('qr_image_url')) {
      context.handle(
        _qrImageUrlMeta,
        qrImageUrl.isAcceptableOrUnknown(
          data['qr_image_url']!,
          _qrImageUrlMeta,
        ),
      );
    }
    if (data.containsKey('is_system')) {
      context.handle(
        _isSystemMeta,
        isSystem.isAcceptableOrUnknown(data['is_system']!, _isSystemMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PaymentMethod map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaymentMethod(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      provider: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider'],
      ),
      accountNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_number'],
      ),
      accountName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_name'],
      ),
      referencePolicy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference_policy'],
      )!,
      openCashDrawer: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}open_cash_drawer'],
      )!,
      instructions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instructions'],
      ),
      qrImageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}qr_image_url'],
      ),
      isSystem: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_system'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $PaymentMethodsTable createAlias(String alias) {
    return $PaymentMethodsTable(attachedDatabase, alias);
  }
}

class PaymentMethod extends DataClass implements Insertable<PaymentMethod> {
  final String id;
  final String name;
  final String type;
  final String? provider;
  final String? accountNumber;
  final String? accountName;
  final String referencePolicy;
  final bool openCashDrawer;
  final String? instructions;
  final String? qrImageUrl;
  final bool isSystem;
  final bool isActive;
  const PaymentMethod({
    required this.id,
    required this.name,
    required this.type,
    this.provider,
    this.accountNumber,
    this.accountName,
    required this.referencePolicy,
    required this.openCashDrawer,
    this.instructions,
    this.qrImageUrl,
    required this.isSystem,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || provider != null) {
      map['provider'] = Variable<String>(provider);
    }
    if (!nullToAbsent || accountNumber != null) {
      map['account_number'] = Variable<String>(accountNumber);
    }
    if (!nullToAbsent || accountName != null) {
      map['account_name'] = Variable<String>(accountName);
    }
    map['reference_policy'] = Variable<String>(referencePolicy);
    map['open_cash_drawer'] = Variable<bool>(openCashDrawer);
    if (!nullToAbsent || instructions != null) {
      map['instructions'] = Variable<String>(instructions);
    }
    if (!nullToAbsent || qrImageUrl != null) {
      map['qr_image_url'] = Variable<String>(qrImageUrl);
    }
    map['is_system'] = Variable<bool>(isSystem);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  PaymentMethodsCompanion toCompanion(bool nullToAbsent) {
    return PaymentMethodsCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      provider: provider == null && nullToAbsent
          ? const Value.absent()
          : Value(provider),
      accountNumber: accountNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(accountNumber),
      accountName: accountName == null && nullToAbsent
          ? const Value.absent()
          : Value(accountName),
      referencePolicy: Value(referencePolicy),
      openCashDrawer: Value(openCashDrawer),
      instructions: instructions == null && nullToAbsent
          ? const Value.absent()
          : Value(instructions),
      qrImageUrl: qrImageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(qrImageUrl),
      isSystem: Value(isSystem),
      isActive: Value(isActive),
    );
  }

  factory PaymentMethod.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaymentMethod(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      provider: serializer.fromJson<String?>(json['provider']),
      accountNumber: serializer.fromJson<String?>(json['accountNumber']),
      accountName: serializer.fromJson<String?>(json['accountName']),
      referencePolicy: serializer.fromJson<String>(json['referencePolicy']),
      openCashDrawer: serializer.fromJson<bool>(json['openCashDrawer']),
      instructions: serializer.fromJson<String?>(json['instructions']),
      qrImageUrl: serializer.fromJson<String?>(json['qrImageUrl']),
      isSystem: serializer.fromJson<bool>(json['isSystem']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'provider': serializer.toJson<String?>(provider),
      'accountNumber': serializer.toJson<String?>(accountNumber),
      'accountName': serializer.toJson<String?>(accountName),
      'referencePolicy': serializer.toJson<String>(referencePolicy),
      'openCashDrawer': serializer.toJson<bool>(openCashDrawer),
      'instructions': serializer.toJson<String?>(instructions),
      'qrImageUrl': serializer.toJson<String?>(qrImageUrl),
      'isSystem': serializer.toJson<bool>(isSystem),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  PaymentMethod copyWith({
    String? id,
    String? name,
    String? type,
    Value<String?> provider = const Value.absent(),
    Value<String?> accountNumber = const Value.absent(),
    Value<String?> accountName = const Value.absent(),
    String? referencePolicy,
    bool? openCashDrawer,
    Value<String?> instructions = const Value.absent(),
    Value<String?> qrImageUrl = const Value.absent(),
    bool? isSystem,
    bool? isActive,
  }) => PaymentMethod(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    provider: provider.present ? provider.value : this.provider,
    accountNumber: accountNumber.present
        ? accountNumber.value
        : this.accountNumber,
    accountName: accountName.present ? accountName.value : this.accountName,
    referencePolicy: referencePolicy ?? this.referencePolicy,
    openCashDrawer: openCashDrawer ?? this.openCashDrawer,
    instructions: instructions.present ? instructions.value : this.instructions,
    qrImageUrl: qrImageUrl.present ? qrImageUrl.value : this.qrImageUrl,
    isSystem: isSystem ?? this.isSystem,
    isActive: isActive ?? this.isActive,
  );
  PaymentMethod copyWithCompanion(PaymentMethodsCompanion data) {
    return PaymentMethod(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      provider: data.provider.present ? data.provider.value : this.provider,
      accountNumber: data.accountNumber.present
          ? data.accountNumber.value
          : this.accountNumber,
      accountName: data.accountName.present
          ? data.accountName.value
          : this.accountName,
      referencePolicy: data.referencePolicy.present
          ? data.referencePolicy.value
          : this.referencePolicy,
      openCashDrawer: data.openCashDrawer.present
          ? data.openCashDrawer.value
          : this.openCashDrawer,
      instructions: data.instructions.present
          ? data.instructions.value
          : this.instructions,
      qrImageUrl: data.qrImageUrl.present
          ? data.qrImageUrl.value
          : this.qrImageUrl,
      isSystem: data.isSystem.present ? data.isSystem.value : this.isSystem,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaymentMethod(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('provider: $provider, ')
          ..write('accountNumber: $accountNumber, ')
          ..write('accountName: $accountName, ')
          ..write('referencePolicy: $referencePolicy, ')
          ..write('openCashDrawer: $openCashDrawer, ')
          ..write('instructions: $instructions, ')
          ..write('qrImageUrl: $qrImageUrl, ')
          ..write('isSystem: $isSystem, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    provider,
    accountNumber,
    accountName,
    referencePolicy,
    openCashDrawer,
    instructions,
    qrImageUrl,
    isSystem,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaymentMethod &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.provider == this.provider &&
          other.accountNumber == this.accountNumber &&
          other.accountName == this.accountName &&
          other.referencePolicy == this.referencePolicy &&
          other.openCashDrawer == this.openCashDrawer &&
          other.instructions == this.instructions &&
          other.qrImageUrl == this.qrImageUrl &&
          other.isSystem == this.isSystem &&
          other.isActive == this.isActive);
}

class PaymentMethodsCompanion extends UpdateCompanion<PaymentMethod> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> type;
  final Value<String?> provider;
  final Value<String?> accountNumber;
  final Value<String?> accountName;
  final Value<String> referencePolicy;
  final Value<bool> openCashDrawer;
  final Value<String?> instructions;
  final Value<String?> qrImageUrl;
  final Value<bool> isSystem;
  final Value<bool> isActive;
  final Value<int> rowid;
  const PaymentMethodsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.provider = const Value.absent(),
    this.accountNumber = const Value.absent(),
    this.accountName = const Value.absent(),
    this.referencePolicy = const Value.absent(),
    this.openCashDrawer = const Value.absent(),
    this.instructions = const Value.absent(),
    this.qrImageUrl = const Value.absent(),
    this.isSystem = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PaymentMethodsCompanion.insert({
    required String id,
    required String name,
    required String type,
    this.provider = const Value.absent(),
    this.accountNumber = const Value.absent(),
    this.accountName = const Value.absent(),
    this.referencePolicy = const Value.absent(),
    this.openCashDrawer = const Value.absent(),
    this.instructions = const Value.absent(),
    this.qrImageUrl = const Value.absent(),
    this.isSystem = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       type = Value(type);
  static Insertable<PaymentMethod> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? provider,
    Expression<String>? accountNumber,
    Expression<String>? accountName,
    Expression<String>? referencePolicy,
    Expression<bool>? openCashDrawer,
    Expression<String>? instructions,
    Expression<String>? qrImageUrl,
    Expression<bool>? isSystem,
    Expression<bool>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (provider != null) 'provider': provider,
      if (accountNumber != null) 'account_number': accountNumber,
      if (accountName != null) 'account_name': accountName,
      if (referencePolicy != null) 'reference_policy': referencePolicy,
      if (openCashDrawer != null) 'open_cash_drawer': openCashDrawer,
      if (instructions != null) 'instructions': instructions,
      if (qrImageUrl != null) 'qr_image_url': qrImageUrl,
      if (isSystem != null) 'is_system': isSystem,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PaymentMethodsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? type,
    Value<String?>? provider,
    Value<String?>? accountNumber,
    Value<String?>? accountName,
    Value<String>? referencePolicy,
    Value<bool>? openCashDrawer,
    Value<String?>? instructions,
    Value<String?>? qrImageUrl,
    Value<bool>? isSystem,
    Value<bool>? isActive,
    Value<int>? rowid,
  }) {
    return PaymentMethodsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      provider: provider ?? this.provider,
      accountNumber: accountNumber ?? this.accountNumber,
      accountName: accountName ?? this.accountName,
      referencePolicy: referencePolicy ?? this.referencePolicy,
      openCashDrawer: openCashDrawer ?? this.openCashDrawer,
      instructions: instructions ?? this.instructions,
      qrImageUrl: qrImageUrl ?? this.qrImageUrl,
      isSystem: isSystem ?? this.isSystem,
      isActive: isActive ?? this.isActive,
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
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (provider.present) {
      map['provider'] = Variable<String>(provider.value);
    }
    if (accountNumber.present) {
      map['account_number'] = Variable<String>(accountNumber.value);
    }
    if (accountName.present) {
      map['account_name'] = Variable<String>(accountName.value);
    }
    if (referencePolicy.present) {
      map['reference_policy'] = Variable<String>(referencePolicy.value);
    }
    if (openCashDrawer.present) {
      map['open_cash_drawer'] = Variable<bool>(openCashDrawer.value);
    }
    if (instructions.present) {
      map['instructions'] = Variable<String>(instructions.value);
    }
    if (qrImageUrl.present) {
      map['qr_image_url'] = Variable<String>(qrImageUrl.value);
    }
    if (isSystem.present) {
      map['is_system'] = Variable<bool>(isSystem.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentMethodsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('provider: $provider, ')
          ..write('accountNumber: $accountNumber, ')
          ..write('accountName: $accountName, ')
          ..write('referencePolicy: $referencePolicy, ')
          ..write('openCashDrawer: $openCashDrawer, ')
          ..write('instructions: $instructions, ')
          ..write('qrImageUrl: $qrImageUrl, ')
          ..write('isSystem: $isSystem, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShiftsTable extends Shifts with TableInfo<$ShiftsTable, Shift> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShiftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outletIdMeta = const VerificationMeta(
    'outletId',
  );
  @override
  late final GeneratedColumn<String> outletId = GeneratedColumn<String>(
    'outlet_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outletDeviceIdMeta = const VerificationMeta(
    'outletDeviceId',
  );
  @override
  late final GeneratedColumn<String> outletDeviceId = GeneratedColumn<String>(
    'outlet_device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _outletDeviceNameMeta = const VerificationMeta(
    'outletDeviceName',
  );
  @override
  late final GeneratedColumn<String> outletDeviceName = GeneratedColumn<String>(
    'outlet_device_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _closedByMeta = const VerificationMeta(
    'closedBy',
  );
  @override
  late final GeneratedColumn<String> closedBy = GeneratedColumn<String>(
    'closed_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _previousShiftIdMeta = const VerificationMeta(
    'previousShiftId',
  );
  @override
  late final GeneratedColumn<String> previousShiftId = GeneratedColumn<String>(
    'previous_shift_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shiftNumberMeta = const VerificationMeta(
    'shiftNumber',
  );
  @override
  late final GeneratedColumn<int> shiftNumber = GeneratedColumn<int>(
    'shift_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openingCashMeta = const VerificationMeta(
    'openingCash',
  );
  @override
  late final GeneratedColumn<double> openingCash = GeneratedColumn<double>(
    'opening_cash',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedOpeningCashMeta =
      const VerificationMeta('expectedOpeningCash');
  @override
  late final GeneratedColumn<double> expectedOpeningCash =
      GeneratedColumn<double>(
        'expected_opening_cash',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _openingDiscrepancyMeta =
      const VerificationMeta('openingDiscrepancy');
  @override
  late final GeneratedColumn<double> openingDiscrepancy =
      GeneratedColumn<double>(
        'opening_discrepancy',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        defaultValue: const Constant(0.0),
      );
  static const VerificationMeta _closingCashMeta = const VerificationMeta(
    'closingCash',
  );
  @override
  late final GeneratedColumn<double> closingCash = GeneratedColumn<double>(
    'closing_cash',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _retainedCashMeta = const VerificationMeta(
    'retainedCash',
  );
  @override
  late final GeneratedColumn<double> retainedCash = GeneratedColumn<double>(
    'retained_cash',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _depositedCashMeta = const VerificationMeta(
    'depositedCash',
  );
  @override
  late final GeneratedColumn<double> depositedCash = GeneratedColumn<double>(
    'deposited_cash',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _expectedCashMeta = const VerificationMeta(
    'expectedCash',
  );
  @override
  late final GeneratedColumn<double> expectedCash = GeneratedColumn<double>(
    'expected_cash',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalSalesMeta = const VerificationMeta(
    'totalSales',
  );
  @override
  late final GeneratedColumn<double> totalSales = GeneratedColumn<double>(
    'total_sales',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openingNoteMeta = const VerificationMeta(
    'openingNote',
  );
  @override
  late final GeneratedColumn<String> openingNote = GeneratedColumn<String>(
    'opening_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _closingNoteMeta = const VerificationMeta(
    'closingNote',
  );
  @override
  late final GeneratedColumn<String> closingNote = GeneratedColumn<String>(
    'closing_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta(
    'openedAt',
  );
  @override
  late final GeneratedColumn<DateTime> openedAt = GeneratedColumn<DateTime>(
    'opened_at',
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
  static const VerificationMeta _isOfflineMeta = const VerificationMeta(
    'isOffline',
  );
  @override
  late final GeneratedColumn<bool> isOffline = GeneratedColumn<bool>(
    'is_offline',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_offline" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    outletId,
    outletDeviceId,
    outletDeviceName,
    userId,
    closedBy,
    previousShiftId,
    shiftNumber,
    openingCash,
    expectedOpeningCash,
    openingDiscrepancy,
    closingCash,
    retainedCash,
    depositedCash,
    expectedCash,
    totalSales,
    status,
    openingNote,
    closingNote,
    openedAt,
    closedAt,
    isOffline,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shifts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Shift> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('outlet_id')) {
      context.handle(
        _outletIdMeta,
        outletId.isAcceptableOrUnknown(data['outlet_id']!, _outletIdMeta),
      );
    } else if (isInserting) {
      context.missing(_outletIdMeta);
    }
    if (data.containsKey('outlet_device_id')) {
      context.handle(
        _outletDeviceIdMeta,
        outletDeviceId.isAcceptableOrUnknown(
          data['outlet_device_id']!,
          _outletDeviceIdMeta,
        ),
      );
    }
    if (data.containsKey('outlet_device_name')) {
      context.handle(
        _outletDeviceNameMeta,
        outletDeviceName.isAcceptableOrUnknown(
          data['outlet_device_name']!,
          _outletDeviceNameMeta,
        ),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('closed_by')) {
      context.handle(
        _closedByMeta,
        closedBy.isAcceptableOrUnknown(data['closed_by']!, _closedByMeta),
      );
    }
    if (data.containsKey('previous_shift_id')) {
      context.handle(
        _previousShiftIdMeta,
        previousShiftId.isAcceptableOrUnknown(
          data['previous_shift_id']!,
          _previousShiftIdMeta,
        ),
      );
    }
    if (data.containsKey('shift_number')) {
      context.handle(
        _shiftNumberMeta,
        shiftNumber.isAcceptableOrUnknown(
          data['shift_number']!,
          _shiftNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_shiftNumberMeta);
    }
    if (data.containsKey('opening_cash')) {
      context.handle(
        _openingCashMeta,
        openingCash.isAcceptableOrUnknown(
          data['opening_cash']!,
          _openingCashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_openingCashMeta);
    }
    if (data.containsKey('expected_opening_cash')) {
      context.handle(
        _expectedOpeningCashMeta,
        expectedOpeningCash.isAcceptableOrUnknown(
          data['expected_opening_cash']!,
          _expectedOpeningCashMeta,
        ),
      );
    }
    if (data.containsKey('opening_discrepancy')) {
      context.handle(
        _openingDiscrepancyMeta,
        openingDiscrepancy.isAcceptableOrUnknown(
          data['opening_discrepancy']!,
          _openingDiscrepancyMeta,
        ),
      );
    }
    if (data.containsKey('closing_cash')) {
      context.handle(
        _closingCashMeta,
        closingCash.isAcceptableOrUnknown(
          data['closing_cash']!,
          _closingCashMeta,
        ),
      );
    }
    if (data.containsKey('retained_cash')) {
      context.handle(
        _retainedCashMeta,
        retainedCash.isAcceptableOrUnknown(
          data['retained_cash']!,
          _retainedCashMeta,
        ),
      );
    }
    if (data.containsKey('deposited_cash')) {
      context.handle(
        _depositedCashMeta,
        depositedCash.isAcceptableOrUnknown(
          data['deposited_cash']!,
          _depositedCashMeta,
        ),
      );
    }
    if (data.containsKey('expected_cash')) {
      context.handle(
        _expectedCashMeta,
        expectedCash.isAcceptableOrUnknown(
          data['expected_cash']!,
          _expectedCashMeta,
        ),
      );
    }
    if (data.containsKey('total_sales')) {
      context.handle(
        _totalSalesMeta,
        totalSales.isAcceptableOrUnknown(data['total_sales']!, _totalSalesMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('opening_note')) {
      context.handle(
        _openingNoteMeta,
        openingNote.isAcceptableOrUnknown(
          data['opening_note']!,
          _openingNoteMeta,
        ),
      );
    }
    if (data.containsKey('closing_note')) {
      context.handle(
        _closingNoteMeta,
        closingNote.isAcceptableOrUnknown(
          data['closing_note']!,
          _closingNoteMeta,
        ),
      );
    }
    if (data.containsKey('opened_at')) {
      context.handle(
        _openedAtMeta,
        openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta),
      );
    }
    if (data.containsKey('closed_at')) {
      context.handle(
        _closedAtMeta,
        closedAt.isAcceptableOrUnknown(data['closed_at']!, _closedAtMeta),
      );
    }
    if (data.containsKey('is_offline')) {
      context.handle(
        _isOfflineMeta,
        isOffline.isAcceptableOrUnknown(data['is_offline']!, _isOfflineMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Shift map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Shift(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      outletId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outlet_id'],
      )!,
      outletDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outlet_device_id'],
      ),
      outletDeviceName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outlet_device_name'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      closedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}closed_by'],
      ),
      previousShiftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_shift_id'],
      ),
      shiftNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}shift_number'],
      )!,
      openingCash: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}opening_cash'],
      )!,
      expectedOpeningCash: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}expected_opening_cash'],
      ),
      openingDiscrepancy: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}opening_discrepancy'],
      )!,
      closingCash: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}closing_cash'],
      ),
      retainedCash: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}retained_cash'],
      )!,
      depositedCash: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}deposited_cash'],
      )!,
      expectedCash: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}expected_cash'],
      ),
      totalSales: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_sales'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      openingNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}opening_note'],
      ),
      closingNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}closing_note'],
      ),
      openedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}opened_at'],
      )!,
      closedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}closed_at'],
      ),
      isOffline: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_offline'],
      )!,
    );
  }

  @override
  $ShiftsTable createAlias(String alias) {
    return $ShiftsTable(attachedDatabase, alias);
  }
}

class Shift extends DataClass implements Insertable<Shift> {
  final String id;
  final String outletId;
  final String? outletDeviceId;
  final String? outletDeviceName;
  final String userId;
  final String? closedBy;
  final String? previousShiftId;
  final int shiftNumber;
  final double openingCash;
  final double? expectedOpeningCash;
  final double openingDiscrepancy;
  final double? closingCash;
  final double retainedCash;
  final double depositedCash;
  final double? expectedCash;
  final double? totalSales;
  final String status;
  final String? openingNote;
  final String? closingNote;
  final DateTime openedAt;
  final DateTime? closedAt;
  final bool isOffline;
  const Shift({
    required this.id,
    required this.outletId,
    this.outletDeviceId,
    this.outletDeviceName,
    required this.userId,
    this.closedBy,
    this.previousShiftId,
    required this.shiftNumber,
    required this.openingCash,
    this.expectedOpeningCash,
    required this.openingDiscrepancy,
    this.closingCash,
    required this.retainedCash,
    required this.depositedCash,
    this.expectedCash,
    this.totalSales,
    required this.status,
    this.openingNote,
    this.closingNote,
    required this.openedAt,
    this.closedAt,
    required this.isOffline,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['outlet_id'] = Variable<String>(outletId);
    if (!nullToAbsent || outletDeviceId != null) {
      map['outlet_device_id'] = Variable<String>(outletDeviceId);
    }
    if (!nullToAbsent || outletDeviceName != null) {
      map['outlet_device_name'] = Variable<String>(outletDeviceName);
    }
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || closedBy != null) {
      map['closed_by'] = Variable<String>(closedBy);
    }
    if (!nullToAbsent || previousShiftId != null) {
      map['previous_shift_id'] = Variable<String>(previousShiftId);
    }
    map['shift_number'] = Variable<int>(shiftNumber);
    map['opening_cash'] = Variable<double>(openingCash);
    if (!nullToAbsent || expectedOpeningCash != null) {
      map['expected_opening_cash'] = Variable<double>(expectedOpeningCash);
    }
    map['opening_discrepancy'] = Variable<double>(openingDiscrepancy);
    if (!nullToAbsent || closingCash != null) {
      map['closing_cash'] = Variable<double>(closingCash);
    }
    map['retained_cash'] = Variable<double>(retainedCash);
    map['deposited_cash'] = Variable<double>(depositedCash);
    if (!nullToAbsent || expectedCash != null) {
      map['expected_cash'] = Variable<double>(expectedCash);
    }
    if (!nullToAbsent || totalSales != null) {
      map['total_sales'] = Variable<double>(totalSales);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || openingNote != null) {
      map['opening_note'] = Variable<String>(openingNote);
    }
    if (!nullToAbsent || closingNote != null) {
      map['closing_note'] = Variable<String>(closingNote);
    }
    map['opened_at'] = Variable<DateTime>(openedAt);
    if (!nullToAbsent || closedAt != null) {
      map['closed_at'] = Variable<DateTime>(closedAt);
    }
    map['is_offline'] = Variable<bool>(isOffline);
    return map;
  }

  ShiftsCompanion toCompanion(bool nullToAbsent) {
    return ShiftsCompanion(
      id: Value(id),
      outletId: Value(outletId),
      outletDeviceId: outletDeviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(outletDeviceId),
      outletDeviceName: outletDeviceName == null && nullToAbsent
          ? const Value.absent()
          : Value(outletDeviceName),
      userId: Value(userId),
      closedBy: closedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(closedBy),
      previousShiftId: previousShiftId == null && nullToAbsent
          ? const Value.absent()
          : Value(previousShiftId),
      shiftNumber: Value(shiftNumber),
      openingCash: Value(openingCash),
      expectedOpeningCash: expectedOpeningCash == null && nullToAbsent
          ? const Value.absent()
          : Value(expectedOpeningCash),
      openingDiscrepancy: Value(openingDiscrepancy),
      closingCash: closingCash == null && nullToAbsent
          ? const Value.absent()
          : Value(closingCash),
      retainedCash: Value(retainedCash),
      depositedCash: Value(depositedCash),
      expectedCash: expectedCash == null && nullToAbsent
          ? const Value.absent()
          : Value(expectedCash),
      totalSales: totalSales == null && nullToAbsent
          ? const Value.absent()
          : Value(totalSales),
      status: Value(status),
      openingNote: openingNote == null && nullToAbsent
          ? const Value.absent()
          : Value(openingNote),
      closingNote: closingNote == null && nullToAbsent
          ? const Value.absent()
          : Value(closingNote),
      openedAt: Value(openedAt),
      closedAt: closedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(closedAt),
      isOffline: Value(isOffline),
    );
  }

  factory Shift.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Shift(
      id: serializer.fromJson<String>(json['id']),
      outletId: serializer.fromJson<String>(json['outletId']),
      outletDeviceId: serializer.fromJson<String?>(json['outletDeviceId']),
      outletDeviceName: serializer.fromJson<String?>(json['outletDeviceName']),
      userId: serializer.fromJson<String>(json['userId']),
      closedBy: serializer.fromJson<String?>(json['closedBy']),
      previousShiftId: serializer.fromJson<String?>(json['previousShiftId']),
      shiftNumber: serializer.fromJson<int>(json['shiftNumber']),
      openingCash: serializer.fromJson<double>(json['openingCash']),
      expectedOpeningCash: serializer.fromJson<double?>(
        json['expectedOpeningCash'],
      ),
      openingDiscrepancy: serializer.fromJson<double>(
        json['openingDiscrepancy'],
      ),
      closingCash: serializer.fromJson<double?>(json['closingCash']),
      retainedCash: serializer.fromJson<double>(json['retainedCash']),
      depositedCash: serializer.fromJson<double>(json['depositedCash']),
      expectedCash: serializer.fromJson<double?>(json['expectedCash']),
      totalSales: serializer.fromJson<double?>(json['totalSales']),
      status: serializer.fromJson<String>(json['status']),
      openingNote: serializer.fromJson<String?>(json['openingNote']),
      closingNote: serializer.fromJson<String?>(json['closingNote']),
      openedAt: serializer.fromJson<DateTime>(json['openedAt']),
      closedAt: serializer.fromJson<DateTime?>(json['closedAt']),
      isOffline: serializer.fromJson<bool>(json['isOffline']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'outletId': serializer.toJson<String>(outletId),
      'outletDeviceId': serializer.toJson<String?>(outletDeviceId),
      'outletDeviceName': serializer.toJson<String?>(outletDeviceName),
      'userId': serializer.toJson<String>(userId),
      'closedBy': serializer.toJson<String?>(closedBy),
      'previousShiftId': serializer.toJson<String?>(previousShiftId),
      'shiftNumber': serializer.toJson<int>(shiftNumber),
      'openingCash': serializer.toJson<double>(openingCash),
      'expectedOpeningCash': serializer.toJson<double?>(expectedOpeningCash),
      'openingDiscrepancy': serializer.toJson<double>(openingDiscrepancy),
      'closingCash': serializer.toJson<double?>(closingCash),
      'retainedCash': serializer.toJson<double>(retainedCash),
      'depositedCash': serializer.toJson<double>(depositedCash),
      'expectedCash': serializer.toJson<double?>(expectedCash),
      'totalSales': serializer.toJson<double?>(totalSales),
      'status': serializer.toJson<String>(status),
      'openingNote': serializer.toJson<String?>(openingNote),
      'closingNote': serializer.toJson<String?>(closingNote),
      'openedAt': serializer.toJson<DateTime>(openedAt),
      'closedAt': serializer.toJson<DateTime?>(closedAt),
      'isOffline': serializer.toJson<bool>(isOffline),
    };
  }

  Shift copyWith({
    String? id,
    String? outletId,
    Value<String?> outletDeviceId = const Value.absent(),
    Value<String?> outletDeviceName = const Value.absent(),
    String? userId,
    Value<String?> closedBy = const Value.absent(),
    Value<String?> previousShiftId = const Value.absent(),
    int? shiftNumber,
    double? openingCash,
    Value<double?> expectedOpeningCash = const Value.absent(),
    double? openingDiscrepancy,
    Value<double?> closingCash = const Value.absent(),
    double? retainedCash,
    double? depositedCash,
    Value<double?> expectedCash = const Value.absent(),
    Value<double?> totalSales = const Value.absent(),
    String? status,
    Value<String?> openingNote = const Value.absent(),
    Value<String?> closingNote = const Value.absent(),
    DateTime? openedAt,
    Value<DateTime?> closedAt = const Value.absent(),
    bool? isOffline,
  }) => Shift(
    id: id ?? this.id,
    outletId: outletId ?? this.outletId,
    outletDeviceId: outletDeviceId.present
        ? outletDeviceId.value
        : this.outletDeviceId,
    outletDeviceName: outletDeviceName.present
        ? outletDeviceName.value
        : this.outletDeviceName,
    userId: userId ?? this.userId,
    closedBy: closedBy.present ? closedBy.value : this.closedBy,
    previousShiftId: previousShiftId.present
        ? previousShiftId.value
        : this.previousShiftId,
    shiftNumber: shiftNumber ?? this.shiftNumber,
    openingCash: openingCash ?? this.openingCash,
    expectedOpeningCash: expectedOpeningCash.present
        ? expectedOpeningCash.value
        : this.expectedOpeningCash,
    openingDiscrepancy: openingDiscrepancy ?? this.openingDiscrepancy,
    closingCash: closingCash.present ? closingCash.value : this.closingCash,
    retainedCash: retainedCash ?? this.retainedCash,
    depositedCash: depositedCash ?? this.depositedCash,
    expectedCash: expectedCash.present ? expectedCash.value : this.expectedCash,
    totalSales: totalSales.present ? totalSales.value : this.totalSales,
    status: status ?? this.status,
    openingNote: openingNote.present ? openingNote.value : this.openingNote,
    closingNote: closingNote.present ? closingNote.value : this.closingNote,
    openedAt: openedAt ?? this.openedAt,
    closedAt: closedAt.present ? closedAt.value : this.closedAt,
    isOffline: isOffline ?? this.isOffline,
  );
  Shift copyWithCompanion(ShiftsCompanion data) {
    return Shift(
      id: data.id.present ? data.id.value : this.id,
      outletId: data.outletId.present ? data.outletId.value : this.outletId,
      outletDeviceId: data.outletDeviceId.present
          ? data.outletDeviceId.value
          : this.outletDeviceId,
      outletDeviceName: data.outletDeviceName.present
          ? data.outletDeviceName.value
          : this.outletDeviceName,
      userId: data.userId.present ? data.userId.value : this.userId,
      closedBy: data.closedBy.present ? data.closedBy.value : this.closedBy,
      previousShiftId: data.previousShiftId.present
          ? data.previousShiftId.value
          : this.previousShiftId,
      shiftNumber: data.shiftNumber.present
          ? data.shiftNumber.value
          : this.shiftNumber,
      openingCash: data.openingCash.present
          ? data.openingCash.value
          : this.openingCash,
      expectedOpeningCash: data.expectedOpeningCash.present
          ? data.expectedOpeningCash.value
          : this.expectedOpeningCash,
      openingDiscrepancy: data.openingDiscrepancy.present
          ? data.openingDiscrepancy.value
          : this.openingDiscrepancy,
      closingCash: data.closingCash.present
          ? data.closingCash.value
          : this.closingCash,
      retainedCash: data.retainedCash.present
          ? data.retainedCash.value
          : this.retainedCash,
      depositedCash: data.depositedCash.present
          ? data.depositedCash.value
          : this.depositedCash,
      expectedCash: data.expectedCash.present
          ? data.expectedCash.value
          : this.expectedCash,
      totalSales: data.totalSales.present
          ? data.totalSales.value
          : this.totalSales,
      status: data.status.present ? data.status.value : this.status,
      openingNote: data.openingNote.present
          ? data.openingNote.value
          : this.openingNote,
      closingNote: data.closingNote.present
          ? data.closingNote.value
          : this.closingNote,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
      closedAt: data.closedAt.present ? data.closedAt.value : this.closedAt,
      isOffline: data.isOffline.present ? data.isOffline.value : this.isOffline,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Shift(')
          ..write('id: $id, ')
          ..write('outletId: $outletId, ')
          ..write('outletDeviceId: $outletDeviceId, ')
          ..write('outletDeviceName: $outletDeviceName, ')
          ..write('userId: $userId, ')
          ..write('closedBy: $closedBy, ')
          ..write('previousShiftId: $previousShiftId, ')
          ..write('shiftNumber: $shiftNumber, ')
          ..write('openingCash: $openingCash, ')
          ..write('expectedOpeningCash: $expectedOpeningCash, ')
          ..write('openingDiscrepancy: $openingDiscrepancy, ')
          ..write('closingCash: $closingCash, ')
          ..write('retainedCash: $retainedCash, ')
          ..write('depositedCash: $depositedCash, ')
          ..write('expectedCash: $expectedCash, ')
          ..write('totalSales: $totalSales, ')
          ..write('status: $status, ')
          ..write('openingNote: $openingNote, ')
          ..write('closingNote: $closingNote, ')
          ..write('openedAt: $openedAt, ')
          ..write('closedAt: $closedAt, ')
          ..write('isOffline: $isOffline')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    outletId,
    outletDeviceId,
    outletDeviceName,
    userId,
    closedBy,
    previousShiftId,
    shiftNumber,
    openingCash,
    expectedOpeningCash,
    openingDiscrepancy,
    closingCash,
    retainedCash,
    depositedCash,
    expectedCash,
    totalSales,
    status,
    openingNote,
    closingNote,
    openedAt,
    closedAt,
    isOffline,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Shift &&
          other.id == this.id &&
          other.outletId == this.outletId &&
          other.outletDeviceId == this.outletDeviceId &&
          other.outletDeviceName == this.outletDeviceName &&
          other.userId == this.userId &&
          other.closedBy == this.closedBy &&
          other.previousShiftId == this.previousShiftId &&
          other.shiftNumber == this.shiftNumber &&
          other.openingCash == this.openingCash &&
          other.expectedOpeningCash == this.expectedOpeningCash &&
          other.openingDiscrepancy == this.openingDiscrepancy &&
          other.closingCash == this.closingCash &&
          other.retainedCash == this.retainedCash &&
          other.depositedCash == this.depositedCash &&
          other.expectedCash == this.expectedCash &&
          other.totalSales == this.totalSales &&
          other.status == this.status &&
          other.openingNote == this.openingNote &&
          other.closingNote == this.closingNote &&
          other.openedAt == this.openedAt &&
          other.closedAt == this.closedAt &&
          other.isOffline == this.isOffline);
}

class ShiftsCompanion extends UpdateCompanion<Shift> {
  final Value<String> id;
  final Value<String> outletId;
  final Value<String?> outletDeviceId;
  final Value<String?> outletDeviceName;
  final Value<String> userId;
  final Value<String?> closedBy;
  final Value<String?> previousShiftId;
  final Value<int> shiftNumber;
  final Value<double> openingCash;
  final Value<double?> expectedOpeningCash;
  final Value<double> openingDiscrepancy;
  final Value<double?> closingCash;
  final Value<double> retainedCash;
  final Value<double> depositedCash;
  final Value<double?> expectedCash;
  final Value<double?> totalSales;
  final Value<String> status;
  final Value<String?> openingNote;
  final Value<String?> closingNote;
  final Value<DateTime> openedAt;
  final Value<DateTime?> closedAt;
  final Value<bool> isOffline;
  final Value<int> rowid;
  const ShiftsCompanion({
    this.id = const Value.absent(),
    this.outletId = const Value.absent(),
    this.outletDeviceId = const Value.absent(),
    this.outletDeviceName = const Value.absent(),
    this.userId = const Value.absent(),
    this.closedBy = const Value.absent(),
    this.previousShiftId = const Value.absent(),
    this.shiftNumber = const Value.absent(),
    this.openingCash = const Value.absent(),
    this.expectedOpeningCash = const Value.absent(),
    this.openingDiscrepancy = const Value.absent(),
    this.closingCash = const Value.absent(),
    this.retainedCash = const Value.absent(),
    this.depositedCash = const Value.absent(),
    this.expectedCash = const Value.absent(),
    this.totalSales = const Value.absent(),
    this.status = const Value.absent(),
    this.openingNote = const Value.absent(),
    this.closingNote = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.isOffline = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShiftsCompanion.insert({
    required String id,
    required String outletId,
    this.outletDeviceId = const Value.absent(),
    this.outletDeviceName = const Value.absent(),
    required String userId,
    this.closedBy = const Value.absent(),
    this.previousShiftId = const Value.absent(),
    required int shiftNumber,
    required double openingCash,
    this.expectedOpeningCash = const Value.absent(),
    this.openingDiscrepancy = const Value.absent(),
    this.closingCash = const Value.absent(),
    this.retainedCash = const Value.absent(),
    this.depositedCash = const Value.absent(),
    this.expectedCash = const Value.absent(),
    this.totalSales = const Value.absent(),
    required String status,
    this.openingNote = const Value.absent(),
    this.closingNote = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.isOffline = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       outletId = Value(outletId),
       userId = Value(userId),
       shiftNumber = Value(shiftNumber),
       openingCash = Value(openingCash),
       status = Value(status);
  static Insertable<Shift> custom({
    Expression<String>? id,
    Expression<String>? outletId,
    Expression<String>? outletDeviceId,
    Expression<String>? outletDeviceName,
    Expression<String>? userId,
    Expression<String>? closedBy,
    Expression<String>? previousShiftId,
    Expression<int>? shiftNumber,
    Expression<double>? openingCash,
    Expression<double>? expectedOpeningCash,
    Expression<double>? openingDiscrepancy,
    Expression<double>? closingCash,
    Expression<double>? retainedCash,
    Expression<double>? depositedCash,
    Expression<double>? expectedCash,
    Expression<double>? totalSales,
    Expression<String>? status,
    Expression<String>? openingNote,
    Expression<String>? closingNote,
    Expression<DateTime>? openedAt,
    Expression<DateTime>? closedAt,
    Expression<bool>? isOffline,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (outletId != null) 'outlet_id': outletId,
      if (outletDeviceId != null) 'outlet_device_id': outletDeviceId,
      if (outletDeviceName != null) 'outlet_device_name': outletDeviceName,
      if (userId != null) 'user_id': userId,
      if (closedBy != null) 'closed_by': closedBy,
      if (previousShiftId != null) 'previous_shift_id': previousShiftId,
      if (shiftNumber != null) 'shift_number': shiftNumber,
      if (openingCash != null) 'opening_cash': openingCash,
      if (expectedOpeningCash != null)
        'expected_opening_cash': expectedOpeningCash,
      if (openingDiscrepancy != null) 'opening_discrepancy': openingDiscrepancy,
      if (closingCash != null) 'closing_cash': closingCash,
      if (retainedCash != null) 'retained_cash': retainedCash,
      if (depositedCash != null) 'deposited_cash': depositedCash,
      if (expectedCash != null) 'expected_cash': expectedCash,
      if (totalSales != null) 'total_sales': totalSales,
      if (status != null) 'status': status,
      if (openingNote != null) 'opening_note': openingNote,
      if (closingNote != null) 'closing_note': closingNote,
      if (openedAt != null) 'opened_at': openedAt,
      if (closedAt != null) 'closed_at': closedAt,
      if (isOffline != null) 'is_offline': isOffline,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShiftsCompanion copyWith({
    Value<String>? id,
    Value<String>? outletId,
    Value<String?>? outletDeviceId,
    Value<String?>? outletDeviceName,
    Value<String>? userId,
    Value<String?>? closedBy,
    Value<String?>? previousShiftId,
    Value<int>? shiftNumber,
    Value<double>? openingCash,
    Value<double?>? expectedOpeningCash,
    Value<double>? openingDiscrepancy,
    Value<double?>? closingCash,
    Value<double>? retainedCash,
    Value<double>? depositedCash,
    Value<double?>? expectedCash,
    Value<double?>? totalSales,
    Value<String>? status,
    Value<String?>? openingNote,
    Value<String?>? closingNote,
    Value<DateTime>? openedAt,
    Value<DateTime?>? closedAt,
    Value<bool>? isOffline,
    Value<int>? rowid,
  }) {
    return ShiftsCompanion(
      id: id ?? this.id,
      outletId: outletId ?? this.outletId,
      outletDeviceId: outletDeviceId ?? this.outletDeviceId,
      outletDeviceName: outletDeviceName ?? this.outletDeviceName,
      userId: userId ?? this.userId,
      closedBy: closedBy ?? this.closedBy,
      previousShiftId: previousShiftId ?? this.previousShiftId,
      shiftNumber: shiftNumber ?? this.shiftNumber,
      openingCash: openingCash ?? this.openingCash,
      expectedOpeningCash: expectedOpeningCash ?? this.expectedOpeningCash,
      openingDiscrepancy: openingDiscrepancy ?? this.openingDiscrepancy,
      closingCash: closingCash ?? this.closingCash,
      retainedCash: retainedCash ?? this.retainedCash,
      depositedCash: depositedCash ?? this.depositedCash,
      expectedCash: expectedCash ?? this.expectedCash,
      totalSales: totalSales ?? this.totalSales,
      status: status ?? this.status,
      openingNote: openingNote ?? this.openingNote,
      closingNote: closingNote ?? this.closingNote,
      openedAt: openedAt ?? this.openedAt,
      closedAt: closedAt ?? this.closedAt,
      isOffline: isOffline ?? this.isOffline,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (outletId.present) {
      map['outlet_id'] = Variable<String>(outletId.value);
    }
    if (outletDeviceId.present) {
      map['outlet_device_id'] = Variable<String>(outletDeviceId.value);
    }
    if (outletDeviceName.present) {
      map['outlet_device_name'] = Variable<String>(outletDeviceName.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (closedBy.present) {
      map['closed_by'] = Variable<String>(closedBy.value);
    }
    if (previousShiftId.present) {
      map['previous_shift_id'] = Variable<String>(previousShiftId.value);
    }
    if (shiftNumber.present) {
      map['shift_number'] = Variable<int>(shiftNumber.value);
    }
    if (openingCash.present) {
      map['opening_cash'] = Variable<double>(openingCash.value);
    }
    if (expectedOpeningCash.present) {
      map['expected_opening_cash'] = Variable<double>(
        expectedOpeningCash.value,
      );
    }
    if (openingDiscrepancy.present) {
      map['opening_discrepancy'] = Variable<double>(openingDiscrepancy.value);
    }
    if (closingCash.present) {
      map['closing_cash'] = Variable<double>(closingCash.value);
    }
    if (retainedCash.present) {
      map['retained_cash'] = Variable<double>(retainedCash.value);
    }
    if (depositedCash.present) {
      map['deposited_cash'] = Variable<double>(depositedCash.value);
    }
    if (expectedCash.present) {
      map['expected_cash'] = Variable<double>(expectedCash.value);
    }
    if (totalSales.present) {
      map['total_sales'] = Variable<double>(totalSales.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (openingNote.present) {
      map['opening_note'] = Variable<String>(openingNote.value);
    }
    if (closingNote.present) {
      map['closing_note'] = Variable<String>(closingNote.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<DateTime>(openedAt.value);
    }
    if (closedAt.present) {
      map['closed_at'] = Variable<DateTime>(closedAt.value);
    }
    if (isOffline.present) {
      map['is_offline'] = Variable<bool>(isOffline.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShiftsCompanion(')
          ..write('id: $id, ')
          ..write('outletId: $outletId, ')
          ..write('outletDeviceId: $outletDeviceId, ')
          ..write('outletDeviceName: $outletDeviceName, ')
          ..write('userId: $userId, ')
          ..write('closedBy: $closedBy, ')
          ..write('previousShiftId: $previousShiftId, ')
          ..write('shiftNumber: $shiftNumber, ')
          ..write('openingCash: $openingCash, ')
          ..write('expectedOpeningCash: $expectedOpeningCash, ')
          ..write('openingDiscrepancy: $openingDiscrepancy, ')
          ..write('closingCash: $closingCash, ')
          ..write('retainedCash: $retainedCash, ')
          ..write('depositedCash: $depositedCash, ')
          ..write('expectedCash: $expectedCash, ')
          ..write('totalSales: $totalSales, ')
          ..write('status: $status, ')
          ..write('openingNote: $openingNote, ')
          ..write('closingNote: $closingNote, ')
          ..write('openedAt: $openedAt, ')
          ..write('closedAt: $closedAt, ')
          ..write('isOffline: $isOffline, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShiftCashLogsTable extends ShiftCashLogs
    with TableInfo<$ShiftCashLogsTable, ShiftCashLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShiftCashLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shiftIdMeta = const VerificationMeta(
    'shiftId',
  );
  @override
  late final GeneratedColumn<String> shiftId = GeneratedColumn<String>(
    'shift_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES shifts (id)',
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
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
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
  static const VerificationMeta _isOfflineMeta = const VerificationMeta(
    'isOffline',
  );
  @override
  late final GeneratedColumn<bool> isOffline = GeneratedColumn<bool>(
    'is_offline',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_offline" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shiftId,
    type,
    amount,
    note,
    createdAt,
    isOffline,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shift_cash_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShiftCashLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('shift_id')) {
      context.handle(
        _shiftIdMeta,
        shiftId.isAcceptableOrUnknown(data['shift_id']!, _shiftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_shiftIdMeta);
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
    } else if (isInserting) {
      context.missing(_amountMeta);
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
    if (data.containsKey('is_offline')) {
      context.handle(
        _isOfflineMeta,
        isOffline.isAcceptableOrUnknown(data['is_offline']!, _isOfflineMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ShiftCashLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShiftCashLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      shiftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shift_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      isOffline: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_offline'],
      )!,
    );
  }

  @override
  $ShiftCashLogsTable createAlias(String alias) {
    return $ShiftCashLogsTable(attachedDatabase, alias);
  }
}

class ShiftCashLog extends DataClass implements Insertable<ShiftCashLog> {
  final String id;
  final String shiftId;
  final String type;
  final double amount;
  final String? note;
  final DateTime createdAt;
  final bool isOffline;
  const ShiftCashLog({
    required this.id,
    required this.shiftId,
    required this.type,
    required this.amount,
    this.note,
    required this.createdAt,
    required this.isOffline,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shift_id'] = Variable<String>(shiftId);
    map['type'] = Variable<String>(type);
    map['amount'] = Variable<double>(amount);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['is_offline'] = Variable<bool>(isOffline);
    return map;
  }

  ShiftCashLogsCompanion toCompanion(bool nullToAbsent) {
    return ShiftCashLogsCompanion(
      id: Value(id),
      shiftId: Value(shiftId),
      type: Value(type),
      amount: Value(amount),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      isOffline: Value(isOffline),
    );
  }

  factory ShiftCashLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShiftCashLog(
      id: serializer.fromJson<String>(json['id']),
      shiftId: serializer.fromJson<String>(json['shiftId']),
      type: serializer.fromJson<String>(json['type']),
      amount: serializer.fromJson<double>(json['amount']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      isOffline: serializer.fromJson<bool>(json['isOffline']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shiftId': serializer.toJson<String>(shiftId),
      'type': serializer.toJson<String>(type),
      'amount': serializer.toJson<double>(amount),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'isOffline': serializer.toJson<bool>(isOffline),
    };
  }

  ShiftCashLog copyWith({
    String? id,
    String? shiftId,
    String? type,
    double? amount,
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
    bool? isOffline,
  }) => ShiftCashLog(
    id: id ?? this.id,
    shiftId: shiftId ?? this.shiftId,
    type: type ?? this.type,
    amount: amount ?? this.amount,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    isOffline: isOffline ?? this.isOffline,
  );
  ShiftCashLog copyWithCompanion(ShiftCashLogsCompanion data) {
    return ShiftCashLog(
      id: data.id.present ? data.id.value : this.id,
      shiftId: data.shiftId.present ? data.shiftId.value : this.shiftId,
      type: data.type.present ? data.type.value : this.type,
      amount: data.amount.present ? data.amount.value : this.amount,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      isOffline: data.isOffline.present ? data.isOffline.value : this.isOffline,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShiftCashLog(')
          ..write('id: $id, ')
          ..write('shiftId: $shiftId, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('isOffline: $isOffline')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, shiftId, type, amount, note, createdAt, isOffline);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShiftCashLog &&
          other.id == this.id &&
          other.shiftId == this.shiftId &&
          other.type == this.type &&
          other.amount == this.amount &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.isOffline == this.isOffline);
}

class ShiftCashLogsCompanion extends UpdateCompanion<ShiftCashLog> {
  final Value<String> id;
  final Value<String> shiftId;
  final Value<String> type;
  final Value<double> amount;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  final Value<bool> isOffline;
  final Value<int> rowid;
  const ShiftCashLogsCompanion({
    this.id = const Value.absent(),
    this.shiftId = const Value.absent(),
    this.type = const Value.absent(),
    this.amount = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.isOffline = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShiftCashLogsCompanion.insert({
    required String id,
    required String shiftId,
    required String type,
    required double amount,
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.isOffline = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       shiftId = Value(shiftId),
       type = Value(type),
       amount = Value(amount);
  static Insertable<ShiftCashLog> custom({
    Expression<String>? id,
    Expression<String>? shiftId,
    Expression<String>? type,
    Expression<double>? amount,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<bool>? isOffline,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shiftId != null) 'shift_id': shiftId,
      if (type != null) 'type': type,
      if (amount != null) 'amount': amount,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (isOffline != null) 'is_offline': isOffline,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShiftCashLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? shiftId,
    Value<String>? type,
    Value<double>? amount,
    Value<String?>? note,
    Value<DateTime>? createdAt,
    Value<bool>? isOffline,
    Value<int>? rowid,
  }) {
    return ShiftCashLogsCompanion(
      id: id ?? this.id,
      shiftId: shiftId ?? this.shiftId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      isOffline: isOffline ?? this.isOffline,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (shiftId.present) {
      map['shift_id'] = Variable<String>(shiftId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (isOffline.present) {
      map['is_offline'] = Variable<bool>(isOffline.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShiftCashLogsCompanion(')
          ..write('id: $id, ')
          ..write('shiftId: $shiftId, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('isOffline: $isOffline, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, Transaction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outletIdMeta = const VerificationMeta(
    'outletId',
  );
  @override
  late final GeneratedColumn<String> outletId = GeneratedColumn<String>(
    'outlet_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shiftIdMeta = const VerificationMeta(
    'shiftId',
  );
  @override
  late final GeneratedColumn<String> shiftId = GeneratedColumn<String>(
    'shift_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES shifts (id)',
    ),
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  @override
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _channelMeta = const VerificationMeta(
    'channel',
  );
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pos'),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('walk_in'),
  );
  static const VerificationMeta _transactionNumberMeta = const VerificationMeta(
    'transactionNumber',
  );
  @override
  late final GeneratedColumn<String> transactionNumber =
      GeneratedColumn<String>(
        'transaction_number',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _subtotalMeta = const VerificationMeta(
    'subtotal',
  );
  @override
  late final GeneratedColumn<double> subtotal = GeneratedColumn<double>(
    'subtotal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _discountAmountMeta = const VerificationMeta(
    'discountAmount',
  );
  @override
  late final GeneratedColumn<double> discountAmount = GeneratedColumn<double>(
    'discount_amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _discountTypeMeta = const VerificationMeta(
    'discountType',
  );
  @override
  late final GeneratedColumn<String> discountType = GeneratedColumn<String>(
    'discount_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _discountValueMeta = const VerificationMeta(
    'discountValue',
  );
  @override
  late final GeneratedColumn<double> discountValue = GeneratedColumn<double>(
    'discount_value',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _promoNameMeta = const VerificationMeta(
    'promoName',
  );
  @override
  late final GeneratedColumn<String> promoName = GeneratedColumn<String>(
    'promo_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taxAmountMeta = const VerificationMeta(
    'taxAmount',
  );
  @override
  late final GeneratedColumn<double> taxAmount = GeneratedColumn<double>(
    'tax_amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _serviceChargeAmountMeta =
      const VerificationMeta('serviceChargeAmount');
  @override
  late final GeneratedColumn<double> serviceChargeAmount =
      GeneratedColumn<double>(
        'service_charge_amount',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        defaultValue: const Constant(0.0),
      );
  static const VerificationMeta _shippingFeeMeta = const VerificationMeta(
    'shippingFee',
  );
  @override
  late final GeneratedColumn<double> shippingFee = GeneratedColumn<double>(
    'shipping_fee',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<double> total = GeneratedColumn<double>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentStatusMeta = const VerificationMeta(
    'paymentStatus',
  );
  @override
  late final GeneratedColumn<String> paymentStatus = GeneratedColumn<String>(
    'payment_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isOfflineMeta = const VerificationMeta(
    'isOffline',
  );
  @override
  late final GeneratedColumn<bool> isOffline = GeneratedColumn<bool>(
    'is_offline',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_offline" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _offlineIdMeta = const VerificationMeta(
    'offlineId',
  );
  @override
  late final GeneratedColumn<String> offlineId = GeneratedColumn<String>(
    'offline_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _syncAttemptsMeta = const VerificationMeta(
    'syncAttempts',
  );
  @override
  late final GeneratedColumn<int> syncAttempts = GeneratedColumn<int>(
    'sync_attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastSyncErrorMeta = const VerificationMeta(
    'lastSyncError',
  );
  @override
  late final GeneratedColumn<String> lastSyncError = GeneratedColumn<String>(
    'last_sync_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSyncAttemptAtMeta = const VerificationMeta(
    'lastSyncAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncAttemptAt =
      GeneratedColumn<DateTime>(
        'last_sync_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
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
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    outletId,
    shiftId,
    customerId,
    channel,
    type,
    transactionNumber,
    subtotal,
    discountAmount,
    discountType,
    discountValue,
    promoName,
    taxAmount,
    serviceChargeAmount,
    shippingFee,
    total,
    paymentStatus,
    status,
    notes,
    isOffline,
    offlineId,
    syncStatus,
    syncAttempts,
    lastSyncError,
    lastSyncAttemptAt,
    dueDate,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Transaction> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('outlet_id')) {
      context.handle(
        _outletIdMeta,
        outletId.isAcceptableOrUnknown(data['outlet_id']!, _outletIdMeta),
      );
    } else if (isInserting) {
      context.missing(_outletIdMeta);
    }
    if (data.containsKey('shift_id')) {
      context.handle(
        _shiftIdMeta,
        shiftId.isAcceptableOrUnknown(data['shift_id']!, _shiftIdMeta),
      );
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    }
    if (data.containsKey('channel')) {
      context.handle(
        _channelMeta,
        channel.isAcceptableOrUnknown(data['channel']!, _channelMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('transaction_number')) {
      context.handle(
        _transactionNumberMeta,
        transactionNumber.isAcceptableOrUnknown(
          data['transaction_number']!,
          _transactionNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionNumberMeta);
    }
    if (data.containsKey('subtotal')) {
      context.handle(
        _subtotalMeta,
        subtotal.isAcceptableOrUnknown(data['subtotal']!, _subtotalMeta),
      );
    } else if (isInserting) {
      context.missing(_subtotalMeta);
    }
    if (data.containsKey('discount_amount')) {
      context.handle(
        _discountAmountMeta,
        discountAmount.isAcceptableOrUnknown(
          data['discount_amount']!,
          _discountAmountMeta,
        ),
      );
    }
    if (data.containsKey('discount_type')) {
      context.handle(
        _discountTypeMeta,
        discountType.isAcceptableOrUnknown(
          data['discount_type']!,
          _discountTypeMeta,
        ),
      );
    }
    if (data.containsKey('discount_value')) {
      context.handle(
        _discountValueMeta,
        discountValue.isAcceptableOrUnknown(
          data['discount_value']!,
          _discountValueMeta,
        ),
      );
    }
    if (data.containsKey('promo_name')) {
      context.handle(
        _promoNameMeta,
        promoName.isAcceptableOrUnknown(data['promo_name']!, _promoNameMeta),
      );
    }
    if (data.containsKey('tax_amount')) {
      context.handle(
        _taxAmountMeta,
        taxAmount.isAcceptableOrUnknown(data['tax_amount']!, _taxAmountMeta),
      );
    }
    if (data.containsKey('service_charge_amount')) {
      context.handle(
        _serviceChargeAmountMeta,
        serviceChargeAmount.isAcceptableOrUnknown(
          data['service_charge_amount']!,
          _serviceChargeAmountMeta,
        ),
      );
    }
    if (data.containsKey('shipping_fee')) {
      context.handle(
        _shippingFeeMeta,
        shippingFee.isAcceptableOrUnknown(
          data['shipping_fee']!,
          _shippingFeeMeta,
        ),
      );
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMeta);
    }
    if (data.containsKey('payment_status')) {
      context.handle(
        _paymentStatusMeta,
        paymentStatus.isAcceptableOrUnknown(
          data['payment_status']!,
          _paymentStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_paymentStatusMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('is_offline')) {
      context.handle(
        _isOfflineMeta,
        isOffline.isAcceptableOrUnknown(data['is_offline']!, _isOfflineMeta),
      );
    }
    if (data.containsKey('offline_id')) {
      context.handle(
        _offlineIdMeta,
        offlineId.isAcceptableOrUnknown(data['offline_id']!, _offlineIdMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('sync_attempts')) {
      context.handle(
        _syncAttemptsMeta,
        syncAttempts.isAcceptableOrUnknown(
          data['sync_attempts']!,
          _syncAttemptsMeta,
        ),
      );
    }
    if (data.containsKey('last_sync_error')) {
      context.handle(
        _lastSyncErrorMeta,
        lastSyncError.isAcceptableOrUnknown(
          data['last_sync_error']!,
          _lastSyncErrorMeta,
        ),
      );
    }
    if (data.containsKey('last_sync_attempt_at')) {
      context.handle(
        _lastSyncAttemptAtMeta,
        lastSyncAttemptAt.isAcceptableOrUnknown(
          data['last_sync_attempt_at']!,
          _lastSyncAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Transaction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Transaction(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      outletId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outlet_id'],
      )!,
      shiftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shift_id'],
      ),
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      ),
      channel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      transactionNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_number'],
      )!,
      subtotal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}subtotal'],
      )!,
      discountAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount_amount'],
      )!,
      discountType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}discount_type'],
      ),
      discountValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount_value'],
      ),
      promoName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}promo_name'],
      ),
      taxAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}tax_amount'],
      )!,
      serviceChargeAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}service_charge_amount'],
      )!,
      shippingFee: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}shipping_fee'],
      )!,
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total'],
      )!,
      paymentStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_status'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      isOffline: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_offline'],
      )!,
      offlineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}offline_id'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      syncAttempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_attempts'],
      )!,
      lastSyncError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_sync_error'],
      ),
      lastSyncAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_sync_attempt_at'],
      ),
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class Transaction extends DataClass implements Insertable<Transaction> {
  final String id;
  final String outletId;
  final String? shiftId;
  final String? customerId;
  final String channel;
  final String type;
  final String transactionNumber;
  final double subtotal;
  final double discountAmount;
  final String? discountType;
  final double? discountValue;
  final String? promoName;
  final double taxAmount;
  final double serviceChargeAmount;
  final double shippingFee;
  final double total;
  final String paymentStatus;
  final String status;
  final String? notes;
  final bool isOffline;
  final String? offlineId;
  final String syncStatus;
  final int syncAttempts;
  final String? lastSyncError;
  final DateTime? lastSyncAttemptAt;
  final DateTime? dueDate;
  final DateTime createdAt;
  final DateTime? updatedAt;
  const Transaction({
    required this.id,
    required this.outletId,
    this.shiftId,
    this.customerId,
    required this.channel,
    required this.type,
    required this.transactionNumber,
    required this.subtotal,
    required this.discountAmount,
    this.discountType,
    this.discountValue,
    this.promoName,
    required this.taxAmount,
    required this.serviceChargeAmount,
    required this.shippingFee,
    required this.total,
    required this.paymentStatus,
    required this.status,
    this.notes,
    required this.isOffline,
    this.offlineId,
    required this.syncStatus,
    required this.syncAttempts,
    this.lastSyncError,
    this.lastSyncAttemptAt,
    this.dueDate,
    required this.createdAt,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['outlet_id'] = Variable<String>(outletId);
    if (!nullToAbsent || shiftId != null) {
      map['shift_id'] = Variable<String>(shiftId);
    }
    if (!nullToAbsent || customerId != null) {
      map['customer_id'] = Variable<String>(customerId);
    }
    map['channel'] = Variable<String>(channel);
    map['type'] = Variable<String>(type);
    map['transaction_number'] = Variable<String>(transactionNumber);
    map['subtotal'] = Variable<double>(subtotal);
    map['discount_amount'] = Variable<double>(discountAmount);
    if (!nullToAbsent || discountType != null) {
      map['discount_type'] = Variable<String>(discountType);
    }
    if (!nullToAbsent || discountValue != null) {
      map['discount_value'] = Variable<double>(discountValue);
    }
    if (!nullToAbsent || promoName != null) {
      map['promo_name'] = Variable<String>(promoName);
    }
    map['tax_amount'] = Variable<double>(taxAmount);
    map['service_charge_amount'] = Variable<double>(serviceChargeAmount);
    map['shipping_fee'] = Variable<double>(shippingFee);
    map['total'] = Variable<double>(total);
    map['payment_status'] = Variable<String>(paymentStatus);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['is_offline'] = Variable<bool>(isOffline);
    if (!nullToAbsent || offlineId != null) {
      map['offline_id'] = Variable<String>(offlineId);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['sync_attempts'] = Variable<int>(syncAttempts);
    if (!nullToAbsent || lastSyncError != null) {
      map['last_sync_error'] = Variable<String>(lastSyncError);
    }
    if (!nullToAbsent || lastSyncAttemptAt != null) {
      map['last_sync_attempt_at'] = Variable<DateTime>(lastSyncAttemptAt);
    }
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<DateTime>(dueDate);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      outletId: Value(outletId),
      shiftId: shiftId == null && nullToAbsent
          ? const Value.absent()
          : Value(shiftId),
      customerId: customerId == null && nullToAbsent
          ? const Value.absent()
          : Value(customerId),
      channel: Value(channel),
      type: Value(type),
      transactionNumber: Value(transactionNumber),
      subtotal: Value(subtotal),
      discountAmount: Value(discountAmount),
      discountType: discountType == null && nullToAbsent
          ? const Value.absent()
          : Value(discountType),
      discountValue: discountValue == null && nullToAbsent
          ? const Value.absent()
          : Value(discountValue),
      promoName: promoName == null && nullToAbsent
          ? const Value.absent()
          : Value(promoName),
      taxAmount: Value(taxAmount),
      serviceChargeAmount: Value(serviceChargeAmount),
      shippingFee: Value(shippingFee),
      total: Value(total),
      paymentStatus: Value(paymentStatus),
      status: Value(status),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      isOffline: Value(isOffline),
      offlineId: offlineId == null && nullToAbsent
          ? const Value.absent()
          : Value(offlineId),
      syncStatus: Value(syncStatus),
      syncAttempts: Value(syncAttempts),
      lastSyncError: lastSyncError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncError),
      lastSyncAttemptAt: lastSyncAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncAttemptAt),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      createdAt: Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory Transaction.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Transaction(
      id: serializer.fromJson<String>(json['id']),
      outletId: serializer.fromJson<String>(json['outletId']),
      shiftId: serializer.fromJson<String?>(json['shiftId']),
      customerId: serializer.fromJson<String?>(json['customerId']),
      channel: serializer.fromJson<String>(json['channel']),
      type: serializer.fromJson<String>(json['type']),
      transactionNumber: serializer.fromJson<String>(json['transactionNumber']),
      subtotal: serializer.fromJson<double>(json['subtotal']),
      discountAmount: serializer.fromJson<double>(json['discountAmount']),
      discountType: serializer.fromJson<String?>(json['discountType']),
      discountValue: serializer.fromJson<double?>(json['discountValue']),
      promoName: serializer.fromJson<String?>(json['promoName']),
      taxAmount: serializer.fromJson<double>(json['taxAmount']),
      serviceChargeAmount: serializer.fromJson<double>(
        json['serviceChargeAmount'],
      ),
      shippingFee: serializer.fromJson<double>(json['shippingFee']),
      total: serializer.fromJson<double>(json['total']),
      paymentStatus: serializer.fromJson<String>(json['paymentStatus']),
      status: serializer.fromJson<String>(json['status']),
      notes: serializer.fromJson<String?>(json['notes']),
      isOffline: serializer.fromJson<bool>(json['isOffline']),
      offlineId: serializer.fromJson<String?>(json['offlineId']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      syncAttempts: serializer.fromJson<int>(json['syncAttempts']),
      lastSyncError: serializer.fromJson<String?>(json['lastSyncError']),
      lastSyncAttemptAt: serializer.fromJson<DateTime?>(
        json['lastSyncAttemptAt'],
      ),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'outletId': serializer.toJson<String>(outletId),
      'shiftId': serializer.toJson<String?>(shiftId),
      'customerId': serializer.toJson<String?>(customerId),
      'channel': serializer.toJson<String>(channel),
      'type': serializer.toJson<String>(type),
      'transactionNumber': serializer.toJson<String>(transactionNumber),
      'subtotal': serializer.toJson<double>(subtotal),
      'discountAmount': serializer.toJson<double>(discountAmount),
      'discountType': serializer.toJson<String?>(discountType),
      'discountValue': serializer.toJson<double?>(discountValue),
      'promoName': serializer.toJson<String?>(promoName),
      'taxAmount': serializer.toJson<double>(taxAmount),
      'serviceChargeAmount': serializer.toJson<double>(serviceChargeAmount),
      'shippingFee': serializer.toJson<double>(shippingFee),
      'total': serializer.toJson<double>(total),
      'paymentStatus': serializer.toJson<String>(paymentStatus),
      'status': serializer.toJson<String>(status),
      'notes': serializer.toJson<String?>(notes),
      'isOffline': serializer.toJson<bool>(isOffline),
      'offlineId': serializer.toJson<String?>(offlineId),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'syncAttempts': serializer.toJson<int>(syncAttempts),
      'lastSyncError': serializer.toJson<String?>(lastSyncError),
      'lastSyncAttemptAt': serializer.toJson<DateTime?>(lastSyncAttemptAt),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  Transaction copyWith({
    String? id,
    String? outletId,
    Value<String?> shiftId = const Value.absent(),
    Value<String?> customerId = const Value.absent(),
    String? channel,
    String? type,
    String? transactionNumber,
    double? subtotal,
    double? discountAmount,
    Value<String?> discountType = const Value.absent(),
    Value<double?> discountValue = const Value.absent(),
    Value<String?> promoName = const Value.absent(),
    double? taxAmount,
    double? serviceChargeAmount,
    double? shippingFee,
    double? total,
    String? paymentStatus,
    String? status,
    Value<String?> notes = const Value.absent(),
    bool? isOffline,
    Value<String?> offlineId = const Value.absent(),
    String? syncStatus,
    int? syncAttempts,
    Value<String?> lastSyncError = const Value.absent(),
    Value<DateTime?> lastSyncAttemptAt = const Value.absent(),
    Value<DateTime?> dueDate = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => Transaction(
    id: id ?? this.id,
    outletId: outletId ?? this.outletId,
    shiftId: shiftId.present ? shiftId.value : this.shiftId,
    customerId: customerId.present ? customerId.value : this.customerId,
    channel: channel ?? this.channel,
    type: type ?? this.type,
    transactionNumber: transactionNumber ?? this.transactionNumber,
    subtotal: subtotal ?? this.subtotal,
    discountAmount: discountAmount ?? this.discountAmount,
    discountType: discountType.present ? discountType.value : this.discountType,
    discountValue: discountValue.present
        ? discountValue.value
        : this.discountValue,
    promoName: promoName.present ? promoName.value : this.promoName,
    taxAmount: taxAmount ?? this.taxAmount,
    serviceChargeAmount: serviceChargeAmount ?? this.serviceChargeAmount,
    shippingFee: shippingFee ?? this.shippingFee,
    total: total ?? this.total,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    status: status ?? this.status,
    notes: notes.present ? notes.value : this.notes,
    isOffline: isOffline ?? this.isOffline,
    offlineId: offlineId.present ? offlineId.value : this.offlineId,
    syncStatus: syncStatus ?? this.syncStatus,
    syncAttempts: syncAttempts ?? this.syncAttempts,
    lastSyncError: lastSyncError.present
        ? lastSyncError.value
        : this.lastSyncError,
    lastSyncAttemptAt: lastSyncAttemptAt.present
        ? lastSyncAttemptAt.value
        : this.lastSyncAttemptAt,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  Transaction copyWithCompanion(TransactionsCompanion data) {
    return Transaction(
      id: data.id.present ? data.id.value : this.id,
      outletId: data.outletId.present ? data.outletId.value : this.outletId,
      shiftId: data.shiftId.present ? data.shiftId.value : this.shiftId,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      channel: data.channel.present ? data.channel.value : this.channel,
      type: data.type.present ? data.type.value : this.type,
      transactionNumber: data.transactionNumber.present
          ? data.transactionNumber.value
          : this.transactionNumber,
      subtotal: data.subtotal.present ? data.subtotal.value : this.subtotal,
      discountAmount: data.discountAmount.present
          ? data.discountAmount.value
          : this.discountAmount,
      discountType: data.discountType.present
          ? data.discountType.value
          : this.discountType,
      discountValue: data.discountValue.present
          ? data.discountValue.value
          : this.discountValue,
      promoName: data.promoName.present ? data.promoName.value : this.promoName,
      taxAmount: data.taxAmount.present ? data.taxAmount.value : this.taxAmount,
      serviceChargeAmount: data.serviceChargeAmount.present
          ? data.serviceChargeAmount.value
          : this.serviceChargeAmount,
      shippingFee: data.shippingFee.present
          ? data.shippingFee.value
          : this.shippingFee,
      total: data.total.present ? data.total.value : this.total,
      paymentStatus: data.paymentStatus.present
          ? data.paymentStatus.value
          : this.paymentStatus,
      status: data.status.present ? data.status.value : this.status,
      notes: data.notes.present ? data.notes.value : this.notes,
      isOffline: data.isOffline.present ? data.isOffline.value : this.isOffline,
      offlineId: data.offlineId.present ? data.offlineId.value : this.offlineId,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      syncAttempts: data.syncAttempts.present
          ? data.syncAttempts.value
          : this.syncAttempts,
      lastSyncError: data.lastSyncError.present
          ? data.lastSyncError.value
          : this.lastSyncError,
      lastSyncAttemptAt: data.lastSyncAttemptAt.present
          ? data.lastSyncAttemptAt.value
          : this.lastSyncAttemptAt,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Transaction(')
          ..write('id: $id, ')
          ..write('outletId: $outletId, ')
          ..write('shiftId: $shiftId, ')
          ..write('customerId: $customerId, ')
          ..write('channel: $channel, ')
          ..write('type: $type, ')
          ..write('transactionNumber: $transactionNumber, ')
          ..write('subtotal: $subtotal, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('discountType: $discountType, ')
          ..write('discountValue: $discountValue, ')
          ..write('promoName: $promoName, ')
          ..write('taxAmount: $taxAmount, ')
          ..write('serviceChargeAmount: $serviceChargeAmount, ')
          ..write('shippingFee: $shippingFee, ')
          ..write('total: $total, ')
          ..write('paymentStatus: $paymentStatus, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('isOffline: $isOffline, ')
          ..write('offlineId: $offlineId, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('syncAttempts: $syncAttempts, ')
          ..write('lastSyncError: $lastSyncError, ')
          ..write('lastSyncAttemptAt: $lastSyncAttemptAt, ')
          ..write('dueDate: $dueDate, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    outletId,
    shiftId,
    customerId,
    channel,
    type,
    transactionNumber,
    subtotal,
    discountAmount,
    discountType,
    discountValue,
    promoName,
    taxAmount,
    serviceChargeAmount,
    shippingFee,
    total,
    paymentStatus,
    status,
    notes,
    isOffline,
    offlineId,
    syncStatus,
    syncAttempts,
    lastSyncError,
    lastSyncAttemptAt,
    dueDate,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Transaction &&
          other.id == this.id &&
          other.outletId == this.outletId &&
          other.shiftId == this.shiftId &&
          other.customerId == this.customerId &&
          other.channel == this.channel &&
          other.type == this.type &&
          other.transactionNumber == this.transactionNumber &&
          other.subtotal == this.subtotal &&
          other.discountAmount == this.discountAmount &&
          other.discountType == this.discountType &&
          other.discountValue == this.discountValue &&
          other.promoName == this.promoName &&
          other.taxAmount == this.taxAmount &&
          other.serviceChargeAmount == this.serviceChargeAmount &&
          other.shippingFee == this.shippingFee &&
          other.total == this.total &&
          other.paymentStatus == this.paymentStatus &&
          other.status == this.status &&
          other.notes == this.notes &&
          other.isOffline == this.isOffline &&
          other.offlineId == this.offlineId &&
          other.syncStatus == this.syncStatus &&
          other.syncAttempts == this.syncAttempts &&
          other.lastSyncError == this.lastSyncError &&
          other.lastSyncAttemptAt == this.lastSyncAttemptAt &&
          other.dueDate == this.dueDate &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TransactionsCompanion extends UpdateCompanion<Transaction> {
  final Value<String> id;
  final Value<String> outletId;
  final Value<String?> shiftId;
  final Value<String?> customerId;
  final Value<String> channel;
  final Value<String> type;
  final Value<String> transactionNumber;
  final Value<double> subtotal;
  final Value<double> discountAmount;
  final Value<String?> discountType;
  final Value<double?> discountValue;
  final Value<String?> promoName;
  final Value<double> taxAmount;
  final Value<double> serviceChargeAmount;
  final Value<double> shippingFee;
  final Value<double> total;
  final Value<String> paymentStatus;
  final Value<String> status;
  final Value<String?> notes;
  final Value<bool> isOffline;
  final Value<String?> offlineId;
  final Value<String> syncStatus;
  final Value<int> syncAttempts;
  final Value<String?> lastSyncError;
  final Value<DateTime?> lastSyncAttemptAt;
  final Value<DateTime?> dueDate;
  final Value<DateTime> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.outletId = const Value.absent(),
    this.shiftId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.channel = const Value.absent(),
    this.type = const Value.absent(),
    this.transactionNumber = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.discountAmount = const Value.absent(),
    this.discountType = const Value.absent(),
    this.discountValue = const Value.absent(),
    this.promoName = const Value.absent(),
    this.taxAmount = const Value.absent(),
    this.serviceChargeAmount = const Value.absent(),
    this.shippingFee = const Value.absent(),
    this.total = const Value.absent(),
    this.paymentStatus = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.isOffline = const Value.absent(),
    this.offlineId = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.syncAttempts = const Value.absent(),
    this.lastSyncError = const Value.absent(),
    this.lastSyncAttemptAt = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    required String outletId,
    this.shiftId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.channel = const Value.absent(),
    this.type = const Value.absent(),
    required String transactionNumber,
    required double subtotal,
    this.discountAmount = const Value.absent(),
    this.discountType = const Value.absent(),
    this.discountValue = const Value.absent(),
    this.promoName = const Value.absent(),
    this.taxAmount = const Value.absent(),
    this.serviceChargeAmount = const Value.absent(),
    this.shippingFee = const Value.absent(),
    required double total,
    required String paymentStatus,
    required String status,
    this.notes = const Value.absent(),
    this.isOffline = const Value.absent(),
    this.offlineId = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.syncAttempts = const Value.absent(),
    this.lastSyncError = const Value.absent(),
    this.lastSyncAttemptAt = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       outletId = Value(outletId),
       transactionNumber = Value(transactionNumber),
       subtotal = Value(subtotal),
       total = Value(total),
       paymentStatus = Value(paymentStatus),
       status = Value(status);
  static Insertable<Transaction> custom({
    Expression<String>? id,
    Expression<String>? outletId,
    Expression<String>? shiftId,
    Expression<String>? customerId,
    Expression<String>? channel,
    Expression<String>? type,
    Expression<String>? transactionNumber,
    Expression<double>? subtotal,
    Expression<double>? discountAmount,
    Expression<String>? discountType,
    Expression<double>? discountValue,
    Expression<String>? promoName,
    Expression<double>? taxAmount,
    Expression<double>? serviceChargeAmount,
    Expression<double>? shippingFee,
    Expression<double>? total,
    Expression<String>? paymentStatus,
    Expression<String>? status,
    Expression<String>? notes,
    Expression<bool>? isOffline,
    Expression<String>? offlineId,
    Expression<String>? syncStatus,
    Expression<int>? syncAttempts,
    Expression<String>? lastSyncError,
    Expression<DateTime>? lastSyncAttemptAt,
    Expression<DateTime>? dueDate,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (outletId != null) 'outlet_id': outletId,
      if (shiftId != null) 'shift_id': shiftId,
      if (customerId != null) 'customer_id': customerId,
      if (channel != null) 'channel': channel,
      if (type != null) 'type': type,
      if (transactionNumber != null) 'transaction_number': transactionNumber,
      if (subtotal != null) 'subtotal': subtotal,
      if (discountAmount != null) 'discount_amount': discountAmount,
      if (discountType != null) 'discount_type': discountType,
      if (discountValue != null) 'discount_value': discountValue,
      if (promoName != null) 'promo_name': promoName,
      if (taxAmount != null) 'tax_amount': taxAmount,
      if (serviceChargeAmount != null)
        'service_charge_amount': serviceChargeAmount,
      if (shippingFee != null) 'shipping_fee': shippingFee,
      if (total != null) 'total': total,
      if (paymentStatus != null) 'payment_status': paymentStatus,
      if (status != null) 'status': status,
      if (notes != null) 'notes': notes,
      if (isOffline != null) 'is_offline': isOffline,
      if (offlineId != null) 'offline_id': offlineId,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (syncAttempts != null) 'sync_attempts': syncAttempts,
      if (lastSyncError != null) 'last_sync_error': lastSyncError,
      if (lastSyncAttemptAt != null) 'last_sync_attempt_at': lastSyncAttemptAt,
      if (dueDate != null) 'due_date': dueDate,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith({
    Value<String>? id,
    Value<String>? outletId,
    Value<String?>? shiftId,
    Value<String?>? customerId,
    Value<String>? channel,
    Value<String>? type,
    Value<String>? transactionNumber,
    Value<double>? subtotal,
    Value<double>? discountAmount,
    Value<String?>? discountType,
    Value<double?>? discountValue,
    Value<String?>? promoName,
    Value<double>? taxAmount,
    Value<double>? serviceChargeAmount,
    Value<double>? shippingFee,
    Value<double>? total,
    Value<String>? paymentStatus,
    Value<String>? status,
    Value<String?>? notes,
    Value<bool>? isOffline,
    Value<String?>? offlineId,
    Value<String>? syncStatus,
    Value<int>? syncAttempts,
    Value<String?>? lastSyncError,
    Value<DateTime?>? lastSyncAttemptAt,
    Value<DateTime?>? dueDate,
    Value<DateTime>? createdAt,
    Value<DateTime?>? updatedAt,
    Value<int>? rowid,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      outletId: outletId ?? this.outletId,
      shiftId: shiftId ?? this.shiftId,
      customerId: customerId ?? this.customerId,
      channel: channel ?? this.channel,
      type: type ?? this.type,
      transactionNumber: transactionNumber ?? this.transactionNumber,
      subtotal: subtotal ?? this.subtotal,
      discountAmount: discountAmount ?? this.discountAmount,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      promoName: promoName ?? this.promoName,
      taxAmount: taxAmount ?? this.taxAmount,
      serviceChargeAmount: serviceChargeAmount ?? this.serviceChargeAmount,
      shippingFee: shippingFee ?? this.shippingFee,
      total: total ?? this.total,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      isOffline: isOffline ?? this.isOffline,
      offlineId: offlineId ?? this.offlineId,
      syncStatus: syncStatus ?? this.syncStatus,
      syncAttempts: syncAttempts ?? this.syncAttempts,
      lastSyncError: lastSyncError ?? this.lastSyncError,
      lastSyncAttemptAt: lastSyncAttemptAt ?? this.lastSyncAttemptAt,
      dueDate: dueDate ?? this.dueDate,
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
    if (outletId.present) {
      map['outlet_id'] = Variable<String>(outletId.value);
    }
    if (shiftId.present) {
      map['shift_id'] = Variable<String>(shiftId.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (transactionNumber.present) {
      map['transaction_number'] = Variable<String>(transactionNumber.value);
    }
    if (subtotal.present) {
      map['subtotal'] = Variable<double>(subtotal.value);
    }
    if (discountAmount.present) {
      map['discount_amount'] = Variable<double>(discountAmount.value);
    }
    if (discountType.present) {
      map['discount_type'] = Variable<String>(discountType.value);
    }
    if (discountValue.present) {
      map['discount_value'] = Variable<double>(discountValue.value);
    }
    if (promoName.present) {
      map['promo_name'] = Variable<String>(promoName.value);
    }
    if (taxAmount.present) {
      map['tax_amount'] = Variable<double>(taxAmount.value);
    }
    if (serviceChargeAmount.present) {
      map['service_charge_amount'] = Variable<double>(
        serviceChargeAmount.value,
      );
    }
    if (shippingFee.present) {
      map['shipping_fee'] = Variable<double>(shippingFee.value);
    }
    if (total.present) {
      map['total'] = Variable<double>(total.value);
    }
    if (paymentStatus.present) {
      map['payment_status'] = Variable<String>(paymentStatus.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (isOffline.present) {
      map['is_offline'] = Variable<bool>(isOffline.value);
    }
    if (offlineId.present) {
      map['offline_id'] = Variable<String>(offlineId.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (syncAttempts.present) {
      map['sync_attempts'] = Variable<int>(syncAttempts.value);
    }
    if (lastSyncError.present) {
      map['last_sync_error'] = Variable<String>(lastSyncError.value);
    }
    if (lastSyncAttemptAt.present) {
      map['last_sync_attempt_at'] = Variable<DateTime>(lastSyncAttemptAt.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('outletId: $outletId, ')
          ..write('shiftId: $shiftId, ')
          ..write('customerId: $customerId, ')
          ..write('channel: $channel, ')
          ..write('type: $type, ')
          ..write('transactionNumber: $transactionNumber, ')
          ..write('subtotal: $subtotal, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('discountType: $discountType, ')
          ..write('discountValue: $discountValue, ')
          ..write('promoName: $promoName, ')
          ..write('taxAmount: $taxAmount, ')
          ..write('serviceChargeAmount: $serviceChargeAmount, ')
          ..write('shippingFee: $shippingFee, ')
          ..write('total: $total, ')
          ..write('paymentStatus: $paymentStatus, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('isOffline: $isOffline, ')
          ..write('offlineId: $offlineId, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('syncAttempts: $syncAttempts, ')
          ..write('lastSyncError: $lastSyncError, ')
          ..write('lastSyncAttemptAt: $lastSyncAttemptAt, ')
          ..write('dueDate: $dueDate, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionItemsTable extends TransactionItems
    with TableInfo<$TransactionItemsTable, TransactionItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _productItemIdMeta = const VerificationMeta(
    'productItemId',
  );
  @override
  late final GeneratedColumn<String> productItemId = GeneratedColumn<String>(
    'product_item_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inventoryItemIdMeta = const VerificationMeta(
    'inventoryItemId',
  );
  @override
  late final GeneratedColumn<String> inventoryItemId = GeneratedColumn<String>(
    'inventory_item_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _variantGroupOptionIdMeta =
      const VerificationMeta('variantGroupOptionId');
  @override
  late final GeneratedColumn<String> variantGroupOptionId =
      GeneratedColumn<String>(
        'variant_group_option_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _productNameMeta = const VerificationMeta(
    'productName',
  );
  @override
  late final GeneratedColumn<String> productName = GeneratedColumn<String>(
    'product_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<double> price = GeneratedColumn<double>(
    'price',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qtyMeta = const VerificationMeta('qty');
  @override
  late final GeneratedColumn<double> qty = GeneratedColumn<double>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _discountTypeMeta = const VerificationMeta(
    'discountType',
  );
  @override
  late final GeneratedColumn<String> discountType = GeneratedColumn<String>(
    'discount_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _discountValueMeta = const VerificationMeta(
    'discountValue',
  );
  @override
  late final GeneratedColumn<double> discountValue = GeneratedColumn<double>(
    'discount_value',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _discountAmountMeta = const VerificationMeta(
    'discountAmount',
  );
  @override
  late final GeneratedColumn<double> discountAmount = GeneratedColumn<double>(
    'discount_amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _promoNameMeta = const VerificationMeta(
    'promoName',
  );
  @override
  late final GeneratedColumn<String> promoName = GeneratedColumn<String>(
    'promo_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subtotalMeta = const VerificationMeta(
    'subtotal',
  );
  @override
  late final GeneratedColumn<double> subtotal = GeneratedColumn<double>(
    'subtotal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _metadataMeta = const VerificationMeta(
    'metadata',
  );
  @override
  late final GeneratedColumn<String> metadata = GeneratedColumn<String>(
    'metadata',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    transactionId,
    productId,
    productItemId,
    inventoryItemId,
    variantGroupOptionId,
    productName,
    price,
    qty,
    discountType,
    discountValue,
    discountAmount,
    promoName,
    subtotal,
    notes,
    metadata,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    }
    if (data.containsKey('product_item_id')) {
      context.handle(
        _productItemIdMeta,
        productItemId.isAcceptableOrUnknown(
          data['product_item_id']!,
          _productItemIdMeta,
        ),
      );
    }
    if (data.containsKey('inventory_item_id')) {
      context.handle(
        _inventoryItemIdMeta,
        inventoryItemId.isAcceptableOrUnknown(
          data['inventory_item_id']!,
          _inventoryItemIdMeta,
        ),
      );
    }
    if (data.containsKey('variant_group_option_id')) {
      context.handle(
        _variantGroupOptionIdMeta,
        variantGroupOptionId.isAcceptableOrUnknown(
          data['variant_group_option_id']!,
          _variantGroupOptionIdMeta,
        ),
      );
    }
    if (data.containsKey('product_name')) {
      context.handle(
        _productNameMeta,
        productName.isAcceptableOrUnknown(
          data['product_name']!,
          _productNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_productNameMeta);
    }
    if (data.containsKey('price')) {
      context.handle(
        _priceMeta,
        price.isAcceptableOrUnknown(data['price']!, _priceMeta),
      );
    } else if (isInserting) {
      context.missing(_priceMeta);
    }
    if (data.containsKey('qty')) {
      context.handle(
        _qtyMeta,
        qty.isAcceptableOrUnknown(data['qty']!, _qtyMeta),
      );
    } else if (isInserting) {
      context.missing(_qtyMeta);
    }
    if (data.containsKey('discount_type')) {
      context.handle(
        _discountTypeMeta,
        discountType.isAcceptableOrUnknown(
          data['discount_type']!,
          _discountTypeMeta,
        ),
      );
    }
    if (data.containsKey('discount_value')) {
      context.handle(
        _discountValueMeta,
        discountValue.isAcceptableOrUnknown(
          data['discount_value']!,
          _discountValueMeta,
        ),
      );
    }
    if (data.containsKey('discount_amount')) {
      context.handle(
        _discountAmountMeta,
        discountAmount.isAcceptableOrUnknown(
          data['discount_amount']!,
          _discountAmountMeta,
        ),
      );
    }
    if (data.containsKey('promo_name')) {
      context.handle(
        _promoNameMeta,
        promoName.isAcceptableOrUnknown(data['promo_name']!, _promoNameMeta),
      );
    }
    if (data.containsKey('subtotal')) {
      context.handle(
        _subtotalMeta,
        subtotal.isAcceptableOrUnknown(data['subtotal']!, _subtotalMeta),
      );
    } else if (isInserting) {
      context.missing(_subtotalMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('metadata')) {
      context.handle(
        _metadataMeta,
        metadata.isAcceptableOrUnknown(data['metadata']!, _metadataMeta),
      );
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
  TransactionItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      ),
      productItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_item_id'],
      ),
      inventoryItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inventory_item_id'],
      ),
      variantGroupOptionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant_group_option_id'],
      ),
      productName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_name'],
      )!,
      price: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}price'],
      )!,
      qty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}qty'],
      )!,
      discountType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}discount_type'],
      ),
      discountValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount_value'],
      ),
      discountAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount_amount'],
      )!,
      promoName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}promo_name'],
      ),
      subtotal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}subtotal'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      metadata: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TransactionItemsTable createAlias(String alias) {
    return $TransactionItemsTable(attachedDatabase, alias);
  }
}

class TransactionItem extends DataClass implements Insertable<TransactionItem> {
  final String id;
  final String transactionId;
  final String? productId;
  final String? productItemId;
  final String? inventoryItemId;
  final String? variantGroupOptionId;
  final String productName;
  final double price;
  final double qty;
  final String? discountType;
  final double? discountValue;
  final double discountAmount;
  final String? promoName;
  final double subtotal;
  final String? notes;
  final String? metadata;
  final DateTime createdAt;
  const TransactionItem({
    required this.id,
    required this.transactionId,
    this.productId,
    this.productItemId,
    this.inventoryItemId,
    this.variantGroupOptionId,
    required this.productName,
    required this.price,
    required this.qty,
    this.discountType,
    this.discountValue,
    required this.discountAmount,
    this.promoName,
    required this.subtotal,
    this.notes,
    this.metadata,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['transaction_id'] = Variable<String>(transactionId);
    if (!nullToAbsent || productId != null) {
      map['product_id'] = Variable<String>(productId);
    }
    if (!nullToAbsent || productItemId != null) {
      map['product_item_id'] = Variable<String>(productItemId);
    }
    if (!nullToAbsent || inventoryItemId != null) {
      map['inventory_item_id'] = Variable<String>(inventoryItemId);
    }
    if (!nullToAbsent || variantGroupOptionId != null) {
      map['variant_group_option_id'] = Variable<String>(variantGroupOptionId);
    }
    map['product_name'] = Variable<String>(productName);
    map['price'] = Variable<double>(price);
    map['qty'] = Variable<double>(qty);
    if (!nullToAbsent || discountType != null) {
      map['discount_type'] = Variable<String>(discountType);
    }
    if (!nullToAbsent || discountValue != null) {
      map['discount_value'] = Variable<double>(discountValue);
    }
    map['discount_amount'] = Variable<double>(discountAmount);
    if (!nullToAbsent || promoName != null) {
      map['promo_name'] = Variable<String>(promoName);
    }
    map['subtotal'] = Variable<double>(subtotal);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || metadata != null) {
      map['metadata'] = Variable<String>(metadata);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  TransactionItemsCompanion toCompanion(bool nullToAbsent) {
    return TransactionItemsCompanion(
      id: Value(id),
      transactionId: Value(transactionId),
      productId: productId == null && nullToAbsent
          ? const Value.absent()
          : Value(productId),
      productItemId: productItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(productItemId),
      inventoryItemId: inventoryItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(inventoryItemId),
      variantGroupOptionId: variantGroupOptionId == null && nullToAbsent
          ? const Value.absent()
          : Value(variantGroupOptionId),
      productName: Value(productName),
      price: Value(price),
      qty: Value(qty),
      discountType: discountType == null && nullToAbsent
          ? const Value.absent()
          : Value(discountType),
      discountValue: discountValue == null && nullToAbsent
          ? const Value.absent()
          : Value(discountValue),
      discountAmount: Value(discountAmount),
      promoName: promoName == null && nullToAbsent
          ? const Value.absent()
          : Value(promoName),
      subtotal: Value(subtotal),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      metadata: metadata == null && nullToAbsent
          ? const Value.absent()
          : Value(metadata),
      createdAt: Value(createdAt),
    );
  }

  factory TransactionItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionItem(
      id: serializer.fromJson<String>(json['id']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      productId: serializer.fromJson<String?>(json['productId']),
      productItemId: serializer.fromJson<String?>(json['productItemId']),
      inventoryItemId: serializer.fromJson<String?>(json['inventoryItemId']),
      variantGroupOptionId: serializer.fromJson<String?>(
        json['variantGroupOptionId'],
      ),
      productName: serializer.fromJson<String>(json['productName']),
      price: serializer.fromJson<double>(json['price']),
      qty: serializer.fromJson<double>(json['qty']),
      discountType: serializer.fromJson<String?>(json['discountType']),
      discountValue: serializer.fromJson<double?>(json['discountValue']),
      discountAmount: serializer.fromJson<double>(json['discountAmount']),
      promoName: serializer.fromJson<String?>(json['promoName']),
      subtotal: serializer.fromJson<double>(json['subtotal']),
      notes: serializer.fromJson<String?>(json['notes']),
      metadata: serializer.fromJson<String?>(json['metadata']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'transactionId': serializer.toJson<String>(transactionId),
      'productId': serializer.toJson<String?>(productId),
      'productItemId': serializer.toJson<String?>(productItemId),
      'inventoryItemId': serializer.toJson<String?>(inventoryItemId),
      'variantGroupOptionId': serializer.toJson<String?>(variantGroupOptionId),
      'productName': serializer.toJson<String>(productName),
      'price': serializer.toJson<double>(price),
      'qty': serializer.toJson<double>(qty),
      'discountType': serializer.toJson<String?>(discountType),
      'discountValue': serializer.toJson<double?>(discountValue),
      'discountAmount': serializer.toJson<double>(discountAmount),
      'promoName': serializer.toJson<String?>(promoName),
      'subtotal': serializer.toJson<double>(subtotal),
      'notes': serializer.toJson<String?>(notes),
      'metadata': serializer.toJson<String?>(metadata),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  TransactionItem copyWith({
    String? id,
    String? transactionId,
    Value<String?> productId = const Value.absent(),
    Value<String?> productItemId = const Value.absent(),
    Value<String?> inventoryItemId = const Value.absent(),
    Value<String?> variantGroupOptionId = const Value.absent(),
    String? productName,
    double? price,
    double? qty,
    Value<String?> discountType = const Value.absent(),
    Value<double?> discountValue = const Value.absent(),
    double? discountAmount,
    Value<String?> promoName = const Value.absent(),
    double? subtotal,
    Value<String?> notes = const Value.absent(),
    Value<String?> metadata = const Value.absent(),
    DateTime? createdAt,
  }) => TransactionItem(
    id: id ?? this.id,
    transactionId: transactionId ?? this.transactionId,
    productId: productId.present ? productId.value : this.productId,
    productItemId: productItemId.present
        ? productItemId.value
        : this.productItemId,
    inventoryItemId: inventoryItemId.present
        ? inventoryItemId.value
        : this.inventoryItemId,
    variantGroupOptionId: variantGroupOptionId.present
        ? variantGroupOptionId.value
        : this.variantGroupOptionId,
    productName: productName ?? this.productName,
    price: price ?? this.price,
    qty: qty ?? this.qty,
    discountType: discountType.present ? discountType.value : this.discountType,
    discountValue: discountValue.present
        ? discountValue.value
        : this.discountValue,
    discountAmount: discountAmount ?? this.discountAmount,
    promoName: promoName.present ? promoName.value : this.promoName,
    subtotal: subtotal ?? this.subtotal,
    notes: notes.present ? notes.value : this.notes,
    metadata: metadata.present ? metadata.value : this.metadata,
    createdAt: createdAt ?? this.createdAt,
  );
  TransactionItem copyWithCompanion(TransactionItemsCompanion data) {
    return TransactionItem(
      id: data.id.present ? data.id.value : this.id,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      productId: data.productId.present ? data.productId.value : this.productId,
      productItemId: data.productItemId.present
          ? data.productItemId.value
          : this.productItemId,
      inventoryItemId: data.inventoryItemId.present
          ? data.inventoryItemId.value
          : this.inventoryItemId,
      variantGroupOptionId: data.variantGroupOptionId.present
          ? data.variantGroupOptionId.value
          : this.variantGroupOptionId,
      productName: data.productName.present
          ? data.productName.value
          : this.productName,
      price: data.price.present ? data.price.value : this.price,
      qty: data.qty.present ? data.qty.value : this.qty,
      discountType: data.discountType.present
          ? data.discountType.value
          : this.discountType,
      discountValue: data.discountValue.present
          ? data.discountValue.value
          : this.discountValue,
      discountAmount: data.discountAmount.present
          ? data.discountAmount.value
          : this.discountAmount,
      promoName: data.promoName.present ? data.promoName.value : this.promoName,
      subtotal: data.subtotal.present ? data.subtotal.value : this.subtotal,
      notes: data.notes.present ? data.notes.value : this.notes,
      metadata: data.metadata.present ? data.metadata.value : this.metadata,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionItem(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('productId: $productId, ')
          ..write('productItemId: $productItemId, ')
          ..write('inventoryItemId: $inventoryItemId, ')
          ..write('variantGroupOptionId: $variantGroupOptionId, ')
          ..write('productName: $productName, ')
          ..write('price: $price, ')
          ..write('qty: $qty, ')
          ..write('discountType: $discountType, ')
          ..write('discountValue: $discountValue, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('promoName: $promoName, ')
          ..write('subtotal: $subtotal, ')
          ..write('notes: $notes, ')
          ..write('metadata: $metadata, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    transactionId,
    productId,
    productItemId,
    inventoryItemId,
    variantGroupOptionId,
    productName,
    price,
    qty,
    discountType,
    discountValue,
    discountAmount,
    promoName,
    subtotal,
    notes,
    metadata,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionItem &&
          other.id == this.id &&
          other.transactionId == this.transactionId &&
          other.productId == this.productId &&
          other.productItemId == this.productItemId &&
          other.inventoryItemId == this.inventoryItemId &&
          other.variantGroupOptionId == this.variantGroupOptionId &&
          other.productName == this.productName &&
          other.price == this.price &&
          other.qty == this.qty &&
          other.discountType == this.discountType &&
          other.discountValue == this.discountValue &&
          other.discountAmount == this.discountAmount &&
          other.promoName == this.promoName &&
          other.subtotal == this.subtotal &&
          other.notes == this.notes &&
          other.metadata == this.metadata &&
          other.createdAt == this.createdAt);
}

class TransactionItemsCompanion extends UpdateCompanion<TransactionItem> {
  final Value<String> id;
  final Value<String> transactionId;
  final Value<String?> productId;
  final Value<String?> productItemId;
  final Value<String?> inventoryItemId;
  final Value<String?> variantGroupOptionId;
  final Value<String> productName;
  final Value<double> price;
  final Value<double> qty;
  final Value<String?> discountType;
  final Value<double?> discountValue;
  final Value<double> discountAmount;
  final Value<String?> promoName;
  final Value<double> subtotal;
  final Value<String?> notes;
  final Value<String?> metadata;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const TransactionItemsCompanion({
    this.id = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.productId = const Value.absent(),
    this.productItemId = const Value.absent(),
    this.inventoryItemId = const Value.absent(),
    this.variantGroupOptionId = const Value.absent(),
    this.productName = const Value.absent(),
    this.price = const Value.absent(),
    this.qty = const Value.absent(),
    this.discountType = const Value.absent(),
    this.discountValue = const Value.absent(),
    this.discountAmount = const Value.absent(),
    this.promoName = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.notes = const Value.absent(),
    this.metadata = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionItemsCompanion.insert({
    required String id,
    required String transactionId,
    this.productId = const Value.absent(),
    this.productItemId = const Value.absent(),
    this.inventoryItemId = const Value.absent(),
    this.variantGroupOptionId = const Value.absent(),
    required String productName,
    required double price,
    required double qty,
    this.discountType = const Value.absent(),
    this.discountValue = const Value.absent(),
    this.discountAmount = const Value.absent(),
    this.promoName = const Value.absent(),
    required double subtotal,
    this.notes = const Value.absent(),
    this.metadata = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       transactionId = Value(transactionId),
       productName = Value(productName),
       price = Value(price),
       qty = Value(qty),
       subtotal = Value(subtotal);
  static Insertable<TransactionItem> custom({
    Expression<String>? id,
    Expression<String>? transactionId,
    Expression<String>? productId,
    Expression<String>? productItemId,
    Expression<String>? inventoryItemId,
    Expression<String>? variantGroupOptionId,
    Expression<String>? productName,
    Expression<double>? price,
    Expression<double>? qty,
    Expression<String>? discountType,
    Expression<double>? discountValue,
    Expression<double>? discountAmount,
    Expression<String>? promoName,
    Expression<double>? subtotal,
    Expression<String>? notes,
    Expression<String>? metadata,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transactionId != null) 'transaction_id': transactionId,
      if (productId != null) 'product_id': productId,
      if (productItemId != null) 'product_item_id': productItemId,
      if (inventoryItemId != null) 'inventory_item_id': inventoryItemId,
      if (variantGroupOptionId != null)
        'variant_group_option_id': variantGroupOptionId,
      if (productName != null) 'product_name': productName,
      if (price != null) 'price': price,
      if (qty != null) 'qty': qty,
      if (discountType != null) 'discount_type': discountType,
      if (discountValue != null) 'discount_value': discountValue,
      if (discountAmount != null) 'discount_amount': discountAmount,
      if (promoName != null) 'promo_name': promoName,
      if (subtotal != null) 'subtotal': subtotal,
      if (notes != null) 'notes': notes,
      if (metadata != null) 'metadata': metadata,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? transactionId,
    Value<String?>? productId,
    Value<String?>? productItemId,
    Value<String?>? inventoryItemId,
    Value<String?>? variantGroupOptionId,
    Value<String>? productName,
    Value<double>? price,
    Value<double>? qty,
    Value<String?>? discountType,
    Value<double?>? discountValue,
    Value<double>? discountAmount,
    Value<String?>? promoName,
    Value<double>? subtotal,
    Value<String?>? notes,
    Value<String?>? metadata,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return TransactionItemsCompanion(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      productId: productId ?? this.productId,
      productItemId: productItemId ?? this.productItemId,
      inventoryItemId: inventoryItemId ?? this.inventoryItemId,
      variantGroupOptionId: variantGroupOptionId ?? this.variantGroupOptionId,
      productName: productName ?? this.productName,
      price: price ?? this.price,
      qty: qty ?? this.qty,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      discountAmount: discountAmount ?? this.discountAmount,
      promoName: promoName ?? this.promoName,
      subtotal: subtotal ?? this.subtotal,
      notes: notes ?? this.notes,
      metadata: metadata ?? this.metadata,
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
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (productItemId.present) {
      map['product_item_id'] = Variable<String>(productItemId.value);
    }
    if (inventoryItemId.present) {
      map['inventory_item_id'] = Variable<String>(inventoryItemId.value);
    }
    if (variantGroupOptionId.present) {
      map['variant_group_option_id'] = Variable<String>(
        variantGroupOptionId.value,
      );
    }
    if (productName.present) {
      map['product_name'] = Variable<String>(productName.value);
    }
    if (price.present) {
      map['price'] = Variable<double>(price.value);
    }
    if (qty.present) {
      map['qty'] = Variable<double>(qty.value);
    }
    if (discountType.present) {
      map['discount_type'] = Variable<String>(discountType.value);
    }
    if (discountValue.present) {
      map['discount_value'] = Variable<double>(discountValue.value);
    }
    if (discountAmount.present) {
      map['discount_amount'] = Variable<double>(discountAmount.value);
    }
    if (promoName.present) {
      map['promo_name'] = Variable<String>(promoName.value);
    }
    if (subtotal.present) {
      map['subtotal'] = Variable<double>(subtotal.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (metadata.present) {
      map['metadata'] = Variable<String>(metadata.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionItemsCompanion(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('productId: $productId, ')
          ..write('productItemId: $productItemId, ')
          ..write('inventoryItemId: $inventoryItemId, ')
          ..write('variantGroupOptionId: $variantGroupOptionId, ')
          ..write('productName: $productName, ')
          ..write('price: $price, ')
          ..write('qty: $qty, ')
          ..write('discountType: $discountType, ')
          ..write('discountValue: $discountValue, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('promoName: $promoName, ')
          ..write('subtotal: $subtotal, ')
          ..write('notes: $notes, ')
          ..write('metadata: $metadata, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionItemModifiersTable extends TransactionItemModifiers
    with TableInfo<$TransactionItemModifiersTable, TransactionItemModifier> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionItemModifiersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionItemIdMeta = const VerificationMeta(
    'transactionItemId',
  );
  @override
  late final GeneratedColumn<String> transactionItemId =
      GeneratedColumn<String>(
        'transaction_item_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES transaction_items (id)',
        ),
      );
  static const VerificationMeta _modifierOptionIdMeta = const VerificationMeta(
    'modifierOptionId',
  );
  @override
  late final GeneratedColumn<String> modifierOptionId = GeneratedColumn<String>(
    'modifier_option_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modifierNameMeta = const VerificationMeta(
    'modifierName',
  );
  @override
  late final GeneratedColumn<String> modifierName = GeneratedColumn<String>(
    'modifier_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<double> price = GeneratedColumn<double>(
    'price',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _qtyMeta = const VerificationMeta('qty');
  @override
  late final GeneratedColumn<double> qty = GeneratedColumn<double>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    transactionItemId,
    modifierOptionId,
    modifierName,
    price,
    qty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_item_modifiers';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionItemModifier> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('transaction_item_id')) {
      context.handle(
        _transactionItemIdMeta,
        transactionItemId.isAcceptableOrUnknown(
          data['transaction_item_id']!,
          _transactionItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionItemIdMeta);
    }
    if (data.containsKey('modifier_option_id')) {
      context.handle(
        _modifierOptionIdMeta,
        modifierOptionId.isAcceptableOrUnknown(
          data['modifier_option_id']!,
          _modifierOptionIdMeta,
        ),
      );
    }
    if (data.containsKey('modifier_name')) {
      context.handle(
        _modifierNameMeta,
        modifierName.isAcceptableOrUnknown(
          data['modifier_name']!,
          _modifierNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_modifierNameMeta);
    }
    if (data.containsKey('price')) {
      context.handle(
        _priceMeta,
        price.isAcceptableOrUnknown(data['price']!, _priceMeta),
      );
    }
    if (data.containsKey('qty')) {
      context.handle(
        _qtyMeta,
        qty.isAcceptableOrUnknown(data['qty']!, _qtyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionItemModifier map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionItemModifier(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      transactionItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_item_id'],
      )!,
      modifierOptionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}modifier_option_id'],
      ),
      modifierName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}modifier_name'],
      )!,
      price: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}price'],
      )!,
      qty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}qty'],
      )!,
    );
  }

  @override
  $TransactionItemModifiersTable createAlias(String alias) {
    return $TransactionItemModifiersTable(attachedDatabase, alias);
  }
}

class TransactionItemModifier extends DataClass
    implements Insertable<TransactionItemModifier> {
  final String id;
  final String transactionItemId;
  final String? modifierOptionId;
  final String modifierName;
  final double price;
  final double qty;
  const TransactionItemModifier({
    required this.id,
    required this.transactionItemId,
    this.modifierOptionId,
    required this.modifierName,
    required this.price,
    required this.qty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['transaction_item_id'] = Variable<String>(transactionItemId);
    if (!nullToAbsent || modifierOptionId != null) {
      map['modifier_option_id'] = Variable<String>(modifierOptionId);
    }
    map['modifier_name'] = Variable<String>(modifierName);
    map['price'] = Variable<double>(price);
    map['qty'] = Variable<double>(qty);
    return map;
  }

  TransactionItemModifiersCompanion toCompanion(bool nullToAbsent) {
    return TransactionItemModifiersCompanion(
      id: Value(id),
      transactionItemId: Value(transactionItemId),
      modifierOptionId: modifierOptionId == null && nullToAbsent
          ? const Value.absent()
          : Value(modifierOptionId),
      modifierName: Value(modifierName),
      price: Value(price),
      qty: Value(qty),
    );
  }

  factory TransactionItemModifier.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionItemModifier(
      id: serializer.fromJson<String>(json['id']),
      transactionItemId: serializer.fromJson<String>(json['transactionItemId']),
      modifierOptionId: serializer.fromJson<String?>(json['modifierOptionId']),
      modifierName: serializer.fromJson<String>(json['modifierName']),
      price: serializer.fromJson<double>(json['price']),
      qty: serializer.fromJson<double>(json['qty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'transactionItemId': serializer.toJson<String>(transactionItemId),
      'modifierOptionId': serializer.toJson<String?>(modifierOptionId),
      'modifierName': serializer.toJson<String>(modifierName),
      'price': serializer.toJson<double>(price),
      'qty': serializer.toJson<double>(qty),
    };
  }

  TransactionItemModifier copyWith({
    String? id,
    String? transactionItemId,
    Value<String?> modifierOptionId = const Value.absent(),
    String? modifierName,
    double? price,
    double? qty,
  }) => TransactionItemModifier(
    id: id ?? this.id,
    transactionItemId: transactionItemId ?? this.transactionItemId,
    modifierOptionId: modifierOptionId.present
        ? modifierOptionId.value
        : this.modifierOptionId,
    modifierName: modifierName ?? this.modifierName,
    price: price ?? this.price,
    qty: qty ?? this.qty,
  );
  TransactionItemModifier copyWithCompanion(
    TransactionItemModifiersCompanion data,
  ) {
    return TransactionItemModifier(
      id: data.id.present ? data.id.value : this.id,
      transactionItemId: data.transactionItemId.present
          ? data.transactionItemId.value
          : this.transactionItemId,
      modifierOptionId: data.modifierOptionId.present
          ? data.modifierOptionId.value
          : this.modifierOptionId,
      modifierName: data.modifierName.present
          ? data.modifierName.value
          : this.modifierName,
      price: data.price.present ? data.price.value : this.price,
      qty: data.qty.present ? data.qty.value : this.qty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionItemModifier(')
          ..write('id: $id, ')
          ..write('transactionItemId: $transactionItemId, ')
          ..write('modifierOptionId: $modifierOptionId, ')
          ..write('modifierName: $modifierName, ')
          ..write('price: $price, ')
          ..write('qty: $qty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    transactionItemId,
    modifierOptionId,
    modifierName,
    price,
    qty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionItemModifier &&
          other.id == this.id &&
          other.transactionItemId == this.transactionItemId &&
          other.modifierOptionId == this.modifierOptionId &&
          other.modifierName == this.modifierName &&
          other.price == this.price &&
          other.qty == this.qty);
}

class TransactionItemModifiersCompanion
    extends UpdateCompanion<TransactionItemModifier> {
  final Value<String> id;
  final Value<String> transactionItemId;
  final Value<String?> modifierOptionId;
  final Value<String> modifierName;
  final Value<double> price;
  final Value<double> qty;
  final Value<int> rowid;
  const TransactionItemModifiersCompanion({
    this.id = const Value.absent(),
    this.transactionItemId = const Value.absent(),
    this.modifierOptionId = const Value.absent(),
    this.modifierName = const Value.absent(),
    this.price = const Value.absent(),
    this.qty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionItemModifiersCompanion.insert({
    required String id,
    required String transactionItemId,
    this.modifierOptionId = const Value.absent(),
    required String modifierName,
    this.price = const Value.absent(),
    this.qty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       transactionItemId = Value(transactionItemId),
       modifierName = Value(modifierName);
  static Insertable<TransactionItemModifier> custom({
    Expression<String>? id,
    Expression<String>? transactionItemId,
    Expression<String>? modifierOptionId,
    Expression<String>? modifierName,
    Expression<double>? price,
    Expression<double>? qty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transactionItemId != null) 'transaction_item_id': transactionItemId,
      if (modifierOptionId != null) 'modifier_option_id': modifierOptionId,
      if (modifierName != null) 'modifier_name': modifierName,
      if (price != null) 'price': price,
      if (qty != null) 'qty': qty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionItemModifiersCompanion copyWith({
    Value<String>? id,
    Value<String>? transactionItemId,
    Value<String?>? modifierOptionId,
    Value<String>? modifierName,
    Value<double>? price,
    Value<double>? qty,
    Value<int>? rowid,
  }) {
    return TransactionItemModifiersCompanion(
      id: id ?? this.id,
      transactionItemId: transactionItemId ?? this.transactionItemId,
      modifierOptionId: modifierOptionId ?? this.modifierOptionId,
      modifierName: modifierName ?? this.modifierName,
      price: price ?? this.price,
      qty: qty ?? this.qty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (transactionItemId.present) {
      map['transaction_item_id'] = Variable<String>(transactionItemId.value);
    }
    if (modifierOptionId.present) {
      map['modifier_option_id'] = Variable<String>(modifierOptionId.value);
    }
    if (modifierName.present) {
      map['modifier_name'] = Variable<String>(modifierName.value);
    }
    if (price.present) {
      map['price'] = Variable<double>(price.value);
    }
    if (qty.present) {
      map['qty'] = Variable<double>(qty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionItemModifiersCompanion(')
          ..write('id: $id, ')
          ..write('transactionItemId: $transactionItemId, ')
          ..write('modifierOptionId: $modifierOptionId, ')
          ..write('modifierName: $modifierName, ')
          ..write('price: $price, ')
          ..write('qty: $qty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionPaymentsTable extends TransactionPayments
    with TableInfo<$TransactionPaymentsTable, TransactionPayment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionPaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  static const VerificationMeta _paymentMethodIdMeta = const VerificationMeta(
    'paymentMethodId',
  );
  @override
  late final GeneratedColumn<String> paymentMethodId = GeneratedColumn<String>(
    'payment_method_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES payment_methods (id)',
    ),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _changeAmountMeta = const VerificationMeta(
    'changeAmount',
  );
  @override
  late final GeneratedColumn<double> changeAmount = GeneratedColumn<double>(
    'change_amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _paymentReferenceMeta = const VerificationMeta(
    'paymentReference',
  );
  @override
  late final GeneratedColumn<String> paymentReference = GeneratedColumn<String>(
    'payment_reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paidAtMeta = const VerificationMeta('paidAt');
  @override
  late final GeneratedColumn<DateTime> paidAt = GeneratedColumn<DateTime>(
    'paid_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    transactionId,
    paymentMethodId,
    amount,
    changeAmount,
    paymentReference,
    paidAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionPayment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('payment_method_id')) {
      context.handle(
        _paymentMethodIdMeta,
        paymentMethodId.isAcceptableOrUnknown(
          data['payment_method_id']!,
          _paymentMethodIdMeta,
        ),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('change_amount')) {
      context.handle(
        _changeAmountMeta,
        changeAmount.isAcceptableOrUnknown(
          data['change_amount']!,
          _changeAmountMeta,
        ),
      );
    }
    if (data.containsKey('payment_reference')) {
      context.handle(
        _paymentReferenceMeta,
        paymentReference.isAcceptableOrUnknown(
          data['payment_reference']!,
          _paymentReferenceMeta,
        ),
      );
    }
    if (data.containsKey('paid_at')) {
      context.handle(
        _paidAtMeta,
        paidAt.isAcceptableOrUnknown(data['paid_at']!, _paidAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionPayment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionPayment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
      paymentMethodId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method_id'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
      changeAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}change_amount'],
      )!,
      paymentReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_reference'],
      ),
      paidAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}paid_at'],
      )!,
    );
  }

  @override
  $TransactionPaymentsTable createAlias(String alias) {
    return $TransactionPaymentsTable(attachedDatabase, alias);
  }
}

class TransactionPayment extends DataClass
    implements Insertable<TransactionPayment> {
  final String id;
  final String transactionId;
  final String? paymentMethodId;
  final double amount;
  final double changeAmount;
  final String? paymentReference;
  final DateTime paidAt;
  const TransactionPayment({
    required this.id,
    required this.transactionId,
    this.paymentMethodId,
    required this.amount,
    required this.changeAmount,
    this.paymentReference,
    required this.paidAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['transaction_id'] = Variable<String>(transactionId);
    if (!nullToAbsent || paymentMethodId != null) {
      map['payment_method_id'] = Variable<String>(paymentMethodId);
    }
    map['amount'] = Variable<double>(amount);
    map['change_amount'] = Variable<double>(changeAmount);
    if (!nullToAbsent || paymentReference != null) {
      map['payment_reference'] = Variable<String>(paymentReference);
    }
    map['paid_at'] = Variable<DateTime>(paidAt);
    return map;
  }

  TransactionPaymentsCompanion toCompanion(bool nullToAbsent) {
    return TransactionPaymentsCompanion(
      id: Value(id),
      transactionId: Value(transactionId),
      paymentMethodId: paymentMethodId == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentMethodId),
      amount: Value(amount),
      changeAmount: Value(changeAmount),
      paymentReference: paymentReference == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentReference),
      paidAt: Value(paidAt),
    );
  }

  factory TransactionPayment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionPayment(
      id: serializer.fromJson<String>(json['id']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      paymentMethodId: serializer.fromJson<String?>(json['paymentMethodId']),
      amount: serializer.fromJson<double>(json['amount']),
      changeAmount: serializer.fromJson<double>(json['changeAmount']),
      paymentReference: serializer.fromJson<String?>(json['paymentReference']),
      paidAt: serializer.fromJson<DateTime>(json['paidAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'transactionId': serializer.toJson<String>(transactionId),
      'paymentMethodId': serializer.toJson<String?>(paymentMethodId),
      'amount': serializer.toJson<double>(amount),
      'changeAmount': serializer.toJson<double>(changeAmount),
      'paymentReference': serializer.toJson<String?>(paymentReference),
      'paidAt': serializer.toJson<DateTime>(paidAt),
    };
  }

  TransactionPayment copyWith({
    String? id,
    String? transactionId,
    Value<String?> paymentMethodId = const Value.absent(),
    double? amount,
    double? changeAmount,
    Value<String?> paymentReference = const Value.absent(),
    DateTime? paidAt,
  }) => TransactionPayment(
    id: id ?? this.id,
    transactionId: transactionId ?? this.transactionId,
    paymentMethodId: paymentMethodId.present
        ? paymentMethodId.value
        : this.paymentMethodId,
    amount: amount ?? this.amount,
    changeAmount: changeAmount ?? this.changeAmount,
    paymentReference: paymentReference.present
        ? paymentReference.value
        : this.paymentReference,
    paidAt: paidAt ?? this.paidAt,
  );
  TransactionPayment copyWithCompanion(TransactionPaymentsCompanion data) {
    return TransactionPayment(
      id: data.id.present ? data.id.value : this.id,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      paymentMethodId: data.paymentMethodId.present
          ? data.paymentMethodId.value
          : this.paymentMethodId,
      amount: data.amount.present ? data.amount.value : this.amount,
      changeAmount: data.changeAmount.present
          ? data.changeAmount.value
          : this.changeAmount,
      paymentReference: data.paymentReference.present
          ? data.paymentReference.value
          : this.paymentReference,
      paidAt: data.paidAt.present ? data.paidAt.value : this.paidAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionPayment(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('paymentMethodId: $paymentMethodId, ')
          ..write('amount: $amount, ')
          ..write('changeAmount: $changeAmount, ')
          ..write('paymentReference: $paymentReference, ')
          ..write('paidAt: $paidAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    transactionId,
    paymentMethodId,
    amount,
    changeAmount,
    paymentReference,
    paidAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionPayment &&
          other.id == this.id &&
          other.transactionId == this.transactionId &&
          other.paymentMethodId == this.paymentMethodId &&
          other.amount == this.amount &&
          other.changeAmount == this.changeAmount &&
          other.paymentReference == this.paymentReference &&
          other.paidAt == this.paidAt);
}

class TransactionPaymentsCompanion extends UpdateCompanion<TransactionPayment> {
  final Value<String> id;
  final Value<String> transactionId;
  final Value<String?> paymentMethodId;
  final Value<double> amount;
  final Value<double> changeAmount;
  final Value<String?> paymentReference;
  final Value<DateTime> paidAt;
  final Value<int> rowid;
  const TransactionPaymentsCompanion({
    this.id = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.paymentMethodId = const Value.absent(),
    this.amount = const Value.absent(),
    this.changeAmount = const Value.absent(),
    this.paymentReference = const Value.absent(),
    this.paidAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionPaymentsCompanion.insert({
    required String id,
    required String transactionId,
    this.paymentMethodId = const Value.absent(),
    required double amount,
    this.changeAmount = const Value.absent(),
    this.paymentReference = const Value.absent(),
    this.paidAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       transactionId = Value(transactionId),
       amount = Value(amount);
  static Insertable<TransactionPayment> custom({
    Expression<String>? id,
    Expression<String>? transactionId,
    Expression<String>? paymentMethodId,
    Expression<double>? amount,
    Expression<double>? changeAmount,
    Expression<String>? paymentReference,
    Expression<DateTime>? paidAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transactionId != null) 'transaction_id': transactionId,
      if (paymentMethodId != null) 'payment_method_id': paymentMethodId,
      if (amount != null) 'amount': amount,
      if (changeAmount != null) 'change_amount': changeAmount,
      if (paymentReference != null) 'payment_reference': paymentReference,
      if (paidAt != null) 'paid_at': paidAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionPaymentsCompanion copyWith({
    Value<String>? id,
    Value<String>? transactionId,
    Value<String?>? paymentMethodId,
    Value<double>? amount,
    Value<double>? changeAmount,
    Value<String?>? paymentReference,
    Value<DateTime>? paidAt,
    Value<int>? rowid,
  }) {
    return TransactionPaymentsCompanion(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      paymentMethodId: paymentMethodId ?? this.paymentMethodId,
      amount: amount ?? this.amount,
      changeAmount: changeAmount ?? this.changeAmount,
      paymentReference: paymentReference ?? this.paymentReference,
      paidAt: paidAt ?? this.paidAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (paymentMethodId.present) {
      map['payment_method_id'] = Variable<String>(paymentMethodId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (changeAmount.present) {
      map['change_amount'] = Variable<double>(changeAmount.value);
    }
    if (paymentReference.present) {
      map['payment_reference'] = Variable<String>(paymentReference.value);
    }
    if (paidAt.present) {
      map['paid_at'] = Variable<DateTime>(paidAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('paymentMethodId: $paymentMethodId, ')
          ..write('amount: $amount, ')
          ..write('changeAmount: $changeAmount, ')
          ..write('paymentReference: $paymentReference, ')
          ..write('paidAt: $paidAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PromosTable extends Promos with TableInfo<$PromosTable, Promo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PromosTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _promoTypeMeta = const VerificationMeta(
    'promoType',
  );
  @override
  late final GeneratedColumn<String> promoType = GeneratedColumn<String>(
    'promo_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetTypeMeta = const VerificationMeta(
    'targetType',
  );
  @override
  late final GeneratedColumn<String> targetType = GeneratedColumn<String>(
    'target_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _discountValueMeta = const VerificationMeta(
    'discountValue',
  );
  @override
  late final GeneratedColumn<double> discountValue = GeneratedColumn<double>(
    'discount_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxDiscountMeta = const VerificationMeta(
    'maxDiscount',
  );
  @override
  late final GeneratedColumn<double> maxDiscount = GeneratedColumn<double>(
    'max_discount',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _appliesToAllOutletsMeta =
      const VerificationMeta('appliesToAllOutlets');
  @override
  late final GeneratedColumn<bool> appliesToAllOutlets = GeneratedColumn<bool>(
    'applies_to_all_outlets',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("applies_to_all_outlets" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    description,
    promoType,
    targetType,
    discountValue,
    maxDiscount,
    appliesToAllOutlets,
    status,
    startDate,
    endDate,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'promos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Promo> instance, {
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
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('promo_type')) {
      context.handle(
        _promoTypeMeta,
        promoType.isAcceptableOrUnknown(data['promo_type']!, _promoTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_promoTypeMeta);
    }
    if (data.containsKey('target_type')) {
      context.handle(
        _targetTypeMeta,
        targetType.isAcceptableOrUnknown(data['target_type']!, _targetTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_targetTypeMeta);
    }
    if (data.containsKey('discount_value')) {
      context.handle(
        _discountValueMeta,
        discountValue.isAcceptableOrUnknown(
          data['discount_value']!,
          _discountValueMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_discountValueMeta);
    }
    if (data.containsKey('max_discount')) {
      context.handle(
        _maxDiscountMeta,
        maxDiscount.isAcceptableOrUnknown(
          data['max_discount']!,
          _maxDiscountMeta,
        ),
      );
    }
    if (data.containsKey('applies_to_all_outlets')) {
      context.handle(
        _appliesToAllOutletsMeta,
        appliesToAllOutlets.isAcceptableOrUnknown(
          data['applies_to_all_outlets']!,
          _appliesToAllOutletsMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Promo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Promo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      promoType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}promo_type'],
      )!,
      targetType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_type'],
      )!,
      discountValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount_value'],
      )!,
      maxDiscount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max_discount'],
      ),
      appliesToAllOutlets: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}applies_to_all_outlets'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      ),
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_date'],
      ),
    );
  }

  @override
  $PromosTable createAlias(String alias) {
    return $PromosTable(attachedDatabase, alias);
  }
}

class Promo extends DataClass implements Insertable<Promo> {
  final String id;
  final String name;
  final String? description;
  final String promoType;
  final String targetType;
  final double discountValue;
  final double? maxDiscount;
  final bool appliesToAllOutlets;
  final String status;
  final DateTime? startDate;
  final DateTime? endDate;
  const Promo({
    required this.id,
    required this.name,
    this.description,
    required this.promoType,
    required this.targetType,
    required this.discountValue,
    this.maxDiscount,
    required this.appliesToAllOutlets,
    required this.status,
    this.startDate,
    this.endDate,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['promo_type'] = Variable<String>(promoType);
    map['target_type'] = Variable<String>(targetType);
    map['discount_value'] = Variable<double>(discountValue);
    if (!nullToAbsent || maxDiscount != null) {
      map['max_discount'] = Variable<double>(maxDiscount);
    }
    map['applies_to_all_outlets'] = Variable<bool>(appliesToAllOutlets);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || startDate != null) {
      map['start_date'] = Variable<DateTime>(startDate);
    }
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<DateTime>(endDate);
    }
    return map;
  }

  PromosCompanion toCompanion(bool nullToAbsent) {
    return PromosCompanion(
      id: Value(id),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      promoType: Value(promoType),
      targetType: Value(targetType),
      discountValue: Value(discountValue),
      maxDiscount: maxDiscount == null && nullToAbsent
          ? const Value.absent()
          : Value(maxDiscount),
      appliesToAllOutlets: Value(appliesToAllOutlets),
      status: Value(status),
      startDate: startDate == null && nullToAbsent
          ? const Value.absent()
          : Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
    );
  }

  factory Promo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Promo(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      promoType: serializer.fromJson<String>(json['promoType']),
      targetType: serializer.fromJson<String>(json['targetType']),
      discountValue: serializer.fromJson<double>(json['discountValue']),
      maxDiscount: serializer.fromJson<double?>(json['maxDiscount']),
      appliesToAllOutlets: serializer.fromJson<bool>(
        json['appliesToAllOutlets'],
      ),
      status: serializer.fromJson<String>(json['status']),
      startDate: serializer.fromJson<DateTime?>(json['startDate']),
      endDate: serializer.fromJson<DateTime?>(json['endDate']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'promoType': serializer.toJson<String>(promoType),
      'targetType': serializer.toJson<String>(targetType),
      'discountValue': serializer.toJson<double>(discountValue),
      'maxDiscount': serializer.toJson<double?>(maxDiscount),
      'appliesToAllOutlets': serializer.toJson<bool>(appliesToAllOutlets),
      'status': serializer.toJson<String>(status),
      'startDate': serializer.toJson<DateTime?>(startDate),
      'endDate': serializer.toJson<DateTime?>(endDate),
    };
  }

  Promo copyWith({
    String? id,
    String? name,
    Value<String?> description = const Value.absent(),
    String? promoType,
    String? targetType,
    double? discountValue,
    Value<double?> maxDiscount = const Value.absent(),
    bool? appliesToAllOutlets,
    String? status,
    Value<DateTime?> startDate = const Value.absent(),
    Value<DateTime?> endDate = const Value.absent(),
  }) => Promo(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description.present ? description.value : this.description,
    promoType: promoType ?? this.promoType,
    targetType: targetType ?? this.targetType,
    discountValue: discountValue ?? this.discountValue,
    maxDiscount: maxDiscount.present ? maxDiscount.value : this.maxDiscount,
    appliesToAllOutlets: appliesToAllOutlets ?? this.appliesToAllOutlets,
    status: status ?? this.status,
    startDate: startDate.present ? startDate.value : this.startDate,
    endDate: endDate.present ? endDate.value : this.endDate,
  );
  Promo copyWithCompanion(PromosCompanion data) {
    return Promo(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      promoType: data.promoType.present ? data.promoType.value : this.promoType,
      targetType: data.targetType.present
          ? data.targetType.value
          : this.targetType,
      discountValue: data.discountValue.present
          ? data.discountValue.value
          : this.discountValue,
      maxDiscount: data.maxDiscount.present
          ? data.maxDiscount.value
          : this.maxDiscount,
      appliesToAllOutlets: data.appliesToAllOutlets.present
          ? data.appliesToAllOutlets.value
          : this.appliesToAllOutlets,
      status: data.status.present ? data.status.value : this.status,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Promo(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('promoType: $promoType, ')
          ..write('targetType: $targetType, ')
          ..write('discountValue: $discountValue, ')
          ..write('maxDiscount: $maxDiscount, ')
          ..write('appliesToAllOutlets: $appliesToAllOutlets, ')
          ..write('status: $status, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    promoType,
    targetType,
    discountValue,
    maxDiscount,
    appliesToAllOutlets,
    status,
    startDate,
    endDate,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Promo &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.promoType == this.promoType &&
          other.targetType == this.targetType &&
          other.discountValue == this.discountValue &&
          other.maxDiscount == this.maxDiscount &&
          other.appliesToAllOutlets == this.appliesToAllOutlets &&
          other.status == this.status &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate);
}

class PromosCompanion extends UpdateCompanion<Promo> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> description;
  final Value<String> promoType;
  final Value<String> targetType;
  final Value<double> discountValue;
  final Value<double?> maxDiscount;
  final Value<bool> appliesToAllOutlets;
  final Value<String> status;
  final Value<DateTime?> startDate;
  final Value<DateTime?> endDate;
  final Value<int> rowid;
  const PromosCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.promoType = const Value.absent(),
    this.targetType = const Value.absent(),
    this.discountValue = const Value.absent(),
    this.maxDiscount = const Value.absent(),
    this.appliesToAllOutlets = const Value.absent(),
    this.status = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PromosCompanion.insert({
    required String id,
    required String name,
    this.description = const Value.absent(),
    required String promoType,
    required String targetType,
    required double discountValue,
    this.maxDiscount = const Value.absent(),
    this.appliesToAllOutlets = const Value.absent(),
    this.status = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       promoType = Value(promoType),
       targetType = Value(targetType),
       discountValue = Value(discountValue);
  static Insertable<Promo> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? promoType,
    Expression<String>? targetType,
    Expression<double>? discountValue,
    Expression<double>? maxDiscount,
    Expression<bool>? appliesToAllOutlets,
    Expression<String>? status,
    Expression<DateTime>? startDate,
    Expression<DateTime>? endDate,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (promoType != null) 'promo_type': promoType,
      if (targetType != null) 'target_type': targetType,
      if (discountValue != null) 'discount_value': discountValue,
      if (maxDiscount != null) 'max_discount': maxDiscount,
      if (appliesToAllOutlets != null)
        'applies_to_all_outlets': appliesToAllOutlets,
      if (status != null) 'status': status,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PromosCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? description,
    Value<String>? promoType,
    Value<String>? targetType,
    Value<double>? discountValue,
    Value<double?>? maxDiscount,
    Value<bool>? appliesToAllOutlets,
    Value<String>? status,
    Value<DateTime?>? startDate,
    Value<DateTime?>? endDate,
    Value<int>? rowid,
  }) {
    return PromosCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      promoType: promoType ?? this.promoType,
      targetType: targetType ?? this.targetType,
      discountValue: discountValue ?? this.discountValue,
      maxDiscount: maxDiscount ?? this.maxDiscount,
      appliesToAllOutlets: appliesToAllOutlets ?? this.appliesToAllOutlets,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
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
    if (promoType.present) {
      map['promo_type'] = Variable<String>(promoType.value);
    }
    if (targetType.present) {
      map['target_type'] = Variable<String>(targetType.value);
    }
    if (discountValue.present) {
      map['discount_value'] = Variable<double>(discountValue.value);
    }
    if (maxDiscount.present) {
      map['max_discount'] = Variable<double>(maxDiscount.value);
    }
    if (appliesToAllOutlets.present) {
      map['applies_to_all_outlets'] = Variable<bool>(appliesToAllOutlets.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<DateTime>(endDate.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PromosCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('promoType: $promoType, ')
          ..write('targetType: $targetType, ')
          ..write('discountValue: $discountValue, ')
          ..write('maxDiscount: $maxDiscount, ')
          ..write('appliesToAllOutlets: $appliesToAllOutlets, ')
          ..write('status: $status, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionPromosTable extends TransactionPromos
    with TableInfo<$TransactionPromosTable, TransactionPromo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionPromosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  static const VerificationMeta _promoIdMeta = const VerificationMeta(
    'promoId',
  );
  @override
  late final GeneratedColumn<String> promoId = GeneratedColumn<String>(
    'promo_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES promos (id)',
    ),
  );
  static const VerificationMeta _promoNameMeta = const VerificationMeta(
    'promoName',
  );
  @override
  late final GeneratedColumn<String> promoName = GeneratedColumn<String>(
    'promo_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _promoCodeMeta = const VerificationMeta(
    'promoCode',
  );
  @override
  late final GeneratedColumn<String> promoCode = GeneratedColumn<String>(
    'promo_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _discountTypeMeta = const VerificationMeta(
    'discountType',
  );
  @override
  late final GeneratedColumn<String> discountType = GeneratedColumn<String>(
    'discount_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _discountValueMeta = const VerificationMeta(
    'discountValue',
  );
  @override
  late final GeneratedColumn<double> discountValue = GeneratedColumn<double>(
    'discount_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _discountAmountMeta = const VerificationMeta(
    'discountAmount',
  );
  @override
  late final GeneratedColumn<double> discountAmount = GeneratedColumn<double>(
    'discount_amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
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
  List<GeneratedColumn> get $columns => [
    id,
    transactionId,
    promoId,
    promoName,
    promoCode,
    discountType,
    discountValue,
    discountAmount,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_promos';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionPromo> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('promo_id')) {
      context.handle(
        _promoIdMeta,
        promoId.isAcceptableOrUnknown(data['promo_id']!, _promoIdMeta),
      );
    }
    if (data.containsKey('promo_name')) {
      context.handle(
        _promoNameMeta,
        promoName.isAcceptableOrUnknown(data['promo_name']!, _promoNameMeta),
      );
    } else if (isInserting) {
      context.missing(_promoNameMeta);
    }
    if (data.containsKey('promo_code')) {
      context.handle(
        _promoCodeMeta,
        promoCode.isAcceptableOrUnknown(data['promo_code']!, _promoCodeMeta),
      );
    }
    if (data.containsKey('discount_type')) {
      context.handle(
        _discountTypeMeta,
        discountType.isAcceptableOrUnknown(
          data['discount_type']!,
          _discountTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_discountTypeMeta);
    }
    if (data.containsKey('discount_value')) {
      context.handle(
        _discountValueMeta,
        discountValue.isAcceptableOrUnknown(
          data['discount_value']!,
          _discountValueMeta,
        ),
      );
    }
    if (data.containsKey('discount_amount')) {
      context.handle(
        _discountAmountMeta,
        discountAmount.isAcceptableOrUnknown(
          data['discount_amount']!,
          _discountAmountMeta,
        ),
      );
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
  TransactionPromo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionPromo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
      promoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}promo_id'],
      ),
      promoName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}promo_name'],
      )!,
      promoCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}promo_code'],
      ),
      discountType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}discount_type'],
      )!,
      discountValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount_value'],
      )!,
      discountAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount_amount'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TransactionPromosTable createAlias(String alias) {
    return $TransactionPromosTable(attachedDatabase, alias);
  }
}

class TransactionPromo extends DataClass
    implements Insertable<TransactionPromo> {
  final String id;
  final String transactionId;
  final String? promoId;
  final String promoName;
  final String? promoCode;
  final String discountType;
  final double discountValue;
  final double discountAmount;
  final DateTime createdAt;
  const TransactionPromo({
    required this.id,
    required this.transactionId,
    this.promoId,
    required this.promoName,
    this.promoCode,
    required this.discountType,
    required this.discountValue,
    required this.discountAmount,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['transaction_id'] = Variable<String>(transactionId);
    if (!nullToAbsent || promoId != null) {
      map['promo_id'] = Variable<String>(promoId);
    }
    map['promo_name'] = Variable<String>(promoName);
    if (!nullToAbsent || promoCode != null) {
      map['promo_code'] = Variable<String>(promoCode);
    }
    map['discount_type'] = Variable<String>(discountType);
    map['discount_value'] = Variable<double>(discountValue);
    map['discount_amount'] = Variable<double>(discountAmount);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  TransactionPromosCompanion toCompanion(bool nullToAbsent) {
    return TransactionPromosCompanion(
      id: Value(id),
      transactionId: Value(transactionId),
      promoId: promoId == null && nullToAbsent
          ? const Value.absent()
          : Value(promoId),
      promoName: Value(promoName),
      promoCode: promoCode == null && nullToAbsent
          ? const Value.absent()
          : Value(promoCode),
      discountType: Value(discountType),
      discountValue: Value(discountValue),
      discountAmount: Value(discountAmount),
      createdAt: Value(createdAt),
    );
  }

  factory TransactionPromo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionPromo(
      id: serializer.fromJson<String>(json['id']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      promoId: serializer.fromJson<String?>(json['promoId']),
      promoName: serializer.fromJson<String>(json['promoName']),
      promoCode: serializer.fromJson<String?>(json['promoCode']),
      discountType: serializer.fromJson<String>(json['discountType']),
      discountValue: serializer.fromJson<double>(json['discountValue']),
      discountAmount: serializer.fromJson<double>(json['discountAmount']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'transactionId': serializer.toJson<String>(transactionId),
      'promoId': serializer.toJson<String?>(promoId),
      'promoName': serializer.toJson<String>(promoName),
      'promoCode': serializer.toJson<String?>(promoCode),
      'discountType': serializer.toJson<String>(discountType),
      'discountValue': serializer.toJson<double>(discountValue),
      'discountAmount': serializer.toJson<double>(discountAmount),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  TransactionPromo copyWith({
    String? id,
    String? transactionId,
    Value<String?> promoId = const Value.absent(),
    String? promoName,
    Value<String?> promoCode = const Value.absent(),
    String? discountType,
    double? discountValue,
    double? discountAmount,
    DateTime? createdAt,
  }) => TransactionPromo(
    id: id ?? this.id,
    transactionId: transactionId ?? this.transactionId,
    promoId: promoId.present ? promoId.value : this.promoId,
    promoName: promoName ?? this.promoName,
    promoCode: promoCode.present ? promoCode.value : this.promoCode,
    discountType: discountType ?? this.discountType,
    discountValue: discountValue ?? this.discountValue,
    discountAmount: discountAmount ?? this.discountAmount,
    createdAt: createdAt ?? this.createdAt,
  );
  TransactionPromo copyWithCompanion(TransactionPromosCompanion data) {
    return TransactionPromo(
      id: data.id.present ? data.id.value : this.id,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      promoId: data.promoId.present ? data.promoId.value : this.promoId,
      promoName: data.promoName.present ? data.promoName.value : this.promoName,
      promoCode: data.promoCode.present ? data.promoCode.value : this.promoCode,
      discountType: data.discountType.present
          ? data.discountType.value
          : this.discountType,
      discountValue: data.discountValue.present
          ? data.discountValue.value
          : this.discountValue,
      discountAmount: data.discountAmount.present
          ? data.discountAmount.value
          : this.discountAmount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionPromo(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('promoId: $promoId, ')
          ..write('promoName: $promoName, ')
          ..write('promoCode: $promoCode, ')
          ..write('discountType: $discountType, ')
          ..write('discountValue: $discountValue, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    transactionId,
    promoId,
    promoName,
    promoCode,
    discountType,
    discountValue,
    discountAmount,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionPromo &&
          other.id == this.id &&
          other.transactionId == this.transactionId &&
          other.promoId == this.promoId &&
          other.promoName == this.promoName &&
          other.promoCode == this.promoCode &&
          other.discountType == this.discountType &&
          other.discountValue == this.discountValue &&
          other.discountAmount == this.discountAmount &&
          other.createdAt == this.createdAt);
}

class TransactionPromosCompanion extends UpdateCompanion<TransactionPromo> {
  final Value<String> id;
  final Value<String> transactionId;
  final Value<String?> promoId;
  final Value<String> promoName;
  final Value<String?> promoCode;
  final Value<String> discountType;
  final Value<double> discountValue;
  final Value<double> discountAmount;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const TransactionPromosCompanion({
    this.id = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.promoId = const Value.absent(),
    this.promoName = const Value.absent(),
    this.promoCode = const Value.absent(),
    this.discountType = const Value.absent(),
    this.discountValue = const Value.absent(),
    this.discountAmount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionPromosCompanion.insert({
    required String id,
    required String transactionId,
    this.promoId = const Value.absent(),
    required String promoName,
    this.promoCode = const Value.absent(),
    required String discountType,
    this.discountValue = const Value.absent(),
    this.discountAmount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       transactionId = Value(transactionId),
       promoName = Value(promoName),
       discountType = Value(discountType);
  static Insertable<TransactionPromo> custom({
    Expression<String>? id,
    Expression<String>? transactionId,
    Expression<String>? promoId,
    Expression<String>? promoName,
    Expression<String>? promoCode,
    Expression<String>? discountType,
    Expression<double>? discountValue,
    Expression<double>? discountAmount,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transactionId != null) 'transaction_id': transactionId,
      if (promoId != null) 'promo_id': promoId,
      if (promoName != null) 'promo_name': promoName,
      if (promoCode != null) 'promo_code': promoCode,
      if (discountType != null) 'discount_type': discountType,
      if (discountValue != null) 'discount_value': discountValue,
      if (discountAmount != null) 'discount_amount': discountAmount,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionPromosCompanion copyWith({
    Value<String>? id,
    Value<String>? transactionId,
    Value<String?>? promoId,
    Value<String>? promoName,
    Value<String?>? promoCode,
    Value<String>? discountType,
    Value<double>? discountValue,
    Value<double>? discountAmount,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return TransactionPromosCompanion(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      promoId: promoId ?? this.promoId,
      promoName: promoName ?? this.promoName,
      promoCode: promoCode ?? this.promoCode,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      discountAmount: discountAmount ?? this.discountAmount,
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
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (promoId.present) {
      map['promo_id'] = Variable<String>(promoId.value);
    }
    if (promoName.present) {
      map['promo_name'] = Variable<String>(promoName.value);
    }
    if (promoCode.present) {
      map['promo_code'] = Variable<String>(promoCode.value);
    }
    if (discountType.present) {
      map['discount_type'] = Variable<String>(discountType.value);
    }
    if (discountValue.present) {
      map['discount_value'] = Variable<double>(discountValue.value);
    }
    if (discountAmount.present) {
      map['discount_amount'] = Variable<double>(discountAmount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionPromosCompanion(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('promoId: $promoId, ')
          ..write('promoName: $promoName, ')
          ..write('promoCode: $promoCode, ')
          ..write('discountType: $discountType, ')
          ..write('discountValue: $discountValue, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EmployeesTable extends Employees
    with TableInfo<$EmployeesTable, Employee> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EmployeesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pinMeta = const VerificationMeta('pin');
  @override
  late final GeneratedColumn<String> pin = GeneratedColumn<String>(
    'pin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoMeta = const VerificationMeta('photo');
  @override
  late final GeneratedColumn<String> photo = GeneratedColumn<String>(
    'photo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _permissionsMeta = const VerificationMeta(
    'permissions',
  );
  @override
  late final GeneratedColumn<String> permissions = GeneratedColumn<String>(
    'permissions',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isRootUserMeta = const VerificationMeta(
    'isRootUser',
  );
  @override
  late final GeneratedColumn<bool> isRootUser = GeneratedColumn<bool>(
    'is_root_user',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_root_user" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    email,
    pin,
    photo,
    role,
    permissions,
    isRootUser,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'employees';
  @override
  VerificationContext validateIntegrity(
    Insertable<Employee> instance, {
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
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('pin')) {
      context.handle(
        _pinMeta,
        pin.isAcceptableOrUnknown(data['pin']!, _pinMeta),
      );
    }
    if (data.containsKey('photo')) {
      context.handle(
        _photoMeta,
        photo.isAcceptableOrUnknown(data['photo']!, _photoMeta),
      );
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    }
    if (data.containsKey('permissions')) {
      context.handle(
        _permissionsMeta,
        permissions.isAcceptableOrUnknown(
          data['permissions']!,
          _permissionsMeta,
        ),
      );
    }
    if (data.containsKey('is_root_user')) {
      context.handle(
        _isRootUserMeta,
        isRootUser.isAcceptableOrUnknown(
          data['is_root_user']!,
          _isRootUserMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Employee map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Employee(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      pin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pin'],
      ),
      photo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo'],
      ),
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      ),
      permissions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}permissions'],
      ),
      isRootUser: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_root_user'],
      )!,
    );
  }

  @override
  $EmployeesTable createAlias(String alias) {
    return $EmployeesTable(attachedDatabase, alias);
  }
}

class Employee extends DataClass implements Insertable<Employee> {
  final String id;
  final String name;
  final String? email;
  final String? pin;
  final String? photo;
  final String? role;
  final String? permissions;
  final bool isRootUser;
  const Employee({
    required this.id,
    required this.name,
    this.email,
    this.pin,
    this.photo,
    this.role,
    this.permissions,
    required this.isRootUser,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || pin != null) {
      map['pin'] = Variable<String>(pin);
    }
    if (!nullToAbsent || photo != null) {
      map['photo'] = Variable<String>(photo);
    }
    if (!nullToAbsent || role != null) {
      map['role'] = Variable<String>(role);
    }
    if (!nullToAbsent || permissions != null) {
      map['permissions'] = Variable<String>(permissions);
    }
    map['is_root_user'] = Variable<bool>(isRootUser);
    return map;
  }

  EmployeesCompanion toCompanion(bool nullToAbsent) {
    return EmployeesCompanion(
      id: Value(id),
      name: Value(name),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      pin: pin == null && nullToAbsent ? const Value.absent() : Value(pin),
      photo: photo == null && nullToAbsent
          ? const Value.absent()
          : Value(photo),
      role: role == null && nullToAbsent ? const Value.absent() : Value(role),
      permissions: permissions == null && nullToAbsent
          ? const Value.absent()
          : Value(permissions),
      isRootUser: Value(isRootUser),
    );
  }

  factory Employee.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Employee(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      email: serializer.fromJson<String?>(json['email']),
      pin: serializer.fromJson<String?>(json['pin']),
      photo: serializer.fromJson<String?>(json['photo']),
      role: serializer.fromJson<String?>(json['role']),
      permissions: serializer.fromJson<String?>(json['permissions']),
      isRootUser: serializer.fromJson<bool>(json['isRootUser']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'email': serializer.toJson<String?>(email),
      'pin': serializer.toJson<String?>(pin),
      'photo': serializer.toJson<String?>(photo),
      'role': serializer.toJson<String?>(role),
      'permissions': serializer.toJson<String?>(permissions),
      'isRootUser': serializer.toJson<bool>(isRootUser),
    };
  }

  Employee copyWith({
    String? id,
    String? name,
    Value<String?> email = const Value.absent(),
    Value<String?> pin = const Value.absent(),
    Value<String?> photo = const Value.absent(),
    Value<String?> role = const Value.absent(),
    Value<String?> permissions = const Value.absent(),
    bool? isRootUser,
  }) => Employee(
    id: id ?? this.id,
    name: name ?? this.name,
    email: email.present ? email.value : this.email,
    pin: pin.present ? pin.value : this.pin,
    photo: photo.present ? photo.value : this.photo,
    role: role.present ? role.value : this.role,
    permissions: permissions.present ? permissions.value : this.permissions,
    isRootUser: isRootUser ?? this.isRootUser,
  );
  Employee copyWithCompanion(EmployeesCompanion data) {
    return Employee(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      email: data.email.present ? data.email.value : this.email,
      pin: data.pin.present ? data.pin.value : this.pin,
      photo: data.photo.present ? data.photo.value : this.photo,
      role: data.role.present ? data.role.value : this.role,
      permissions: data.permissions.present
          ? data.permissions.value
          : this.permissions,
      isRootUser: data.isRootUser.present
          ? data.isRootUser.value
          : this.isRootUser,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Employee(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('email: $email, ')
          ..write('pin: $pin, ')
          ..write('photo: $photo, ')
          ..write('role: $role, ')
          ..write('permissions: $permissions, ')
          ..write('isRootUser: $isRootUser')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, email, pin, photo, role, permissions, isRootUser);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Employee &&
          other.id == this.id &&
          other.name == this.name &&
          other.email == this.email &&
          other.pin == this.pin &&
          other.photo == this.photo &&
          other.role == this.role &&
          other.permissions == this.permissions &&
          other.isRootUser == this.isRootUser);
}

class EmployeesCompanion extends UpdateCompanion<Employee> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> email;
  final Value<String?> pin;
  final Value<String?> photo;
  final Value<String?> role;
  final Value<String?> permissions;
  final Value<bool> isRootUser;
  final Value<int> rowid;
  const EmployeesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.email = const Value.absent(),
    this.pin = const Value.absent(),
    this.photo = const Value.absent(),
    this.role = const Value.absent(),
    this.permissions = const Value.absent(),
    this.isRootUser = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EmployeesCompanion.insert({
    required String id,
    required String name,
    this.email = const Value.absent(),
    this.pin = const Value.absent(),
    this.photo = const Value.absent(),
    this.role = const Value.absent(),
    this.permissions = const Value.absent(),
    this.isRootUser = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<Employee> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? email,
    Expression<String>? pin,
    Expression<String>? photo,
    Expression<String>? role,
    Expression<String>? permissions,
    Expression<bool>? isRootUser,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (pin != null) 'pin': pin,
      if (photo != null) 'photo': photo,
      if (role != null) 'role': role,
      if (permissions != null) 'permissions': permissions,
      if (isRootUser != null) 'is_root_user': isRootUser,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EmployeesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? email,
    Value<String?>? pin,
    Value<String?>? photo,
    Value<String?>? role,
    Value<String?>? permissions,
    Value<bool>? isRootUser,
    Value<int>? rowid,
  }) {
    return EmployeesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      pin: pin ?? this.pin,
      photo: photo ?? this.photo,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      isRootUser: isRootUser ?? this.isRootUser,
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
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (pin.present) {
      map['pin'] = Variable<String>(pin.value);
    }
    if (photo.present) {
      map['photo'] = Variable<String>(photo.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (permissions.present) {
      map['permissions'] = Variable<String>(permissions.value);
    }
    if (isRootUser.present) {
      map['is_root_user'] = Variable<bool>(isRootUser.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EmployeesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('email: $email, ')
          ..write('pin: $pin, ')
          ..write('photo: $photo, ')
          ..write('role: $role, ')
          ..write('permissions: $permissions, ')
          ..write('isRootUser: $isRootUser, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomersTable extends Customers
    with TableInfo<$CustomersTable, Customer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, phone, email, code];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'customers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Customer> instance, {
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
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Customer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Customer(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      ),
    );
  }

  @override
  $CustomersTable createAlias(String alias) {
    return $CustomersTable(attachedDatabase, alias);
  }
}

class Customer extends DataClass implements Insertable<Customer> {
  final String id;
  final String name;
  final String? phone;
  final String? email;
  final String? code;
  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.code,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || code != null) {
      map['code'] = Variable<String>(code);
    }
    return map;
  }

  CustomersCompanion toCompanion(bool nullToAbsent) {
    return CustomersCompanion(
      id: Value(id),
      name: Value(name),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      code: code == null && nullToAbsent ? const Value.absent() : Value(code),
    );
  }

  factory Customer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Customer(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String?>(json['phone']),
      email: serializer.fromJson<String?>(json['email']),
      code: serializer.fromJson<String?>(json['code']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String?>(phone),
      'email': serializer.toJson<String?>(email),
      'code': serializer.toJson<String?>(code),
    };
  }

  Customer copyWith({
    String? id,
    String? name,
    Value<String?> phone = const Value.absent(),
    Value<String?> email = const Value.absent(),
    Value<String?> code = const Value.absent(),
  }) => Customer(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone.present ? phone.value : this.phone,
    email: email.present ? email.value : this.email,
    code: code.present ? code.value : this.code,
  );
  Customer copyWithCompanion(CustomersCompanion data) {
    return Customer(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      email: data.email.present ? data.email.value : this.email,
      code: data.code.present ? data.code.value : this.code,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Customer(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('code: $code')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, phone, email, code);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Customer &&
          other.id == this.id &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.email == this.email &&
          other.code == this.code);
}

class CustomersCompanion extends UpdateCompanion<Customer> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> phone;
  final Value<String?> email;
  final Value<String?> code;
  final Value<int> rowid;
  const CustomersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    this.code = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomersCompanion.insert({
    required String id,
    required String name,
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    this.code = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<Customer> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? email,
    Expression<String>? code,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (code != null) 'code': code,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? phone,
    Value<String?>? email,
    Value<String?>? code,
    Value<int>? rowid,
  }) {
    return CustomersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      code: code ?? this.code,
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
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('code: $code, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HeldTransactionsTable extends HeldTransactions
    with TableInfo<$HeldTransactionsTable, HeldTransaction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HeldTransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outletIdMeta = const VerificationMeta(
    'outletId',
  );
  @override
  late final GeneratedColumn<String> outletId = GeneratedColumn<String>(
    'outlet_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _holdLabelMeta = const VerificationMeta(
    'holdLabel',
  );
  @override
  late final GeneratedColumn<String> holdLabel = GeneratedColumn<String>(
    'hold_label',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 100),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customerNameMeta = const VerificationMeta(
    'customerName',
  );
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tableNumberMeta = const VerificationMeta(
    'tableNumber',
  );
  @override
  late final GeneratedColumn<String> tableNumber = GeneratedColumn<String>(
    'table_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subtotalMeta = const VerificationMeta(
    'subtotal',
  );
  @override
  late final GeneratedColumn<double> subtotal = GeneratedColumn<double>(
    'subtotal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _discountAmountMeta = const VerificationMeta(
    'discountAmount',
  );
  @override
  late final GeneratedColumn<double> discountAmount = GeneratedColumn<double>(
    'discount_amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _taxAmountMeta = const VerificationMeta(
    'taxAmount',
  );
  @override
  late final GeneratedColumn<double> taxAmount = GeneratedColumn<double>(
    'tax_amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _serviceChargeAmountMeta =
      const VerificationMeta('serviceChargeAmount');
  @override
  late final GeneratedColumn<double> serviceChargeAmount =
      GeneratedColumn<double>(
        'service_charge_amount',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        defaultValue: const Constant(0.0),
      );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<double> total = GeneratedColumn<double>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cartPayloadMeta = const VerificationMeta(
    'cartPayload',
  );
  @override
  late final GeneratedColumn<String> cartPayload = GeneratedColumn<String>(
    'cart_payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heldAtMeta = const VerificationMeta('heldAt');
  @override
  late final GeneratedColumn<DateTime> heldAt = GeneratedColumn<DateTime>(
    'held_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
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
  List<GeneratedColumn> get $columns => [
    id,
    outletId,
    holdLabel,
    customerName,
    tableNumber,
    subtotal,
    discountAmount,
    taxAmount,
    serviceChargeAmount,
    total,
    cartPayload,
    notes,
    heldAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'held_transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<HeldTransaction> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('outlet_id')) {
      context.handle(
        _outletIdMeta,
        outletId.isAcceptableOrUnknown(data['outlet_id']!, _outletIdMeta),
      );
    } else if (isInserting) {
      context.missing(_outletIdMeta);
    }
    if (data.containsKey('hold_label')) {
      context.handle(
        _holdLabelMeta,
        holdLabel.isAcceptableOrUnknown(data['hold_label']!, _holdLabelMeta),
      );
    } else if (isInserting) {
      context.missing(_holdLabelMeta);
    }
    if (data.containsKey('customer_name')) {
      context.handle(
        _customerNameMeta,
        customerName.isAcceptableOrUnknown(
          data['customer_name']!,
          _customerNameMeta,
        ),
      );
    }
    if (data.containsKey('table_number')) {
      context.handle(
        _tableNumberMeta,
        tableNumber.isAcceptableOrUnknown(
          data['table_number']!,
          _tableNumberMeta,
        ),
      );
    }
    if (data.containsKey('subtotal')) {
      context.handle(
        _subtotalMeta,
        subtotal.isAcceptableOrUnknown(data['subtotal']!, _subtotalMeta),
      );
    } else if (isInserting) {
      context.missing(_subtotalMeta);
    }
    if (data.containsKey('discount_amount')) {
      context.handle(
        _discountAmountMeta,
        discountAmount.isAcceptableOrUnknown(
          data['discount_amount']!,
          _discountAmountMeta,
        ),
      );
    }
    if (data.containsKey('tax_amount')) {
      context.handle(
        _taxAmountMeta,
        taxAmount.isAcceptableOrUnknown(data['tax_amount']!, _taxAmountMeta),
      );
    }
    if (data.containsKey('service_charge_amount')) {
      context.handle(
        _serviceChargeAmountMeta,
        serviceChargeAmount.isAcceptableOrUnknown(
          data['service_charge_amount']!,
          _serviceChargeAmountMeta,
        ),
      );
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMeta);
    }
    if (data.containsKey('cart_payload')) {
      context.handle(
        _cartPayloadMeta,
        cartPayload.isAcceptableOrUnknown(
          data['cart_payload']!,
          _cartPayloadMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cartPayloadMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('held_at')) {
      context.handle(
        _heldAtMeta,
        heldAt.isAcceptableOrUnknown(data['held_at']!, _heldAtMeta),
      );
    } else if (isInserting) {
      context.missing(_heldAtMeta);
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
  HeldTransaction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HeldTransaction(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      outletId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outlet_id'],
      )!,
      holdLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hold_label'],
      )!,
      customerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_name'],
      ),
      tableNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}table_number'],
      ),
      subtotal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}subtotal'],
      )!,
      discountAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount_amount'],
      )!,
      taxAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}tax_amount'],
      )!,
      serviceChargeAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}service_charge_amount'],
      )!,
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total'],
      )!,
      cartPayload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cart_payload'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      heldAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}held_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $HeldTransactionsTable createAlias(String alias) {
    return $HeldTransactionsTable(attachedDatabase, alias);
  }
}

class HeldTransaction extends DataClass implements Insertable<HeldTransaction> {
  final String id;
  final String outletId;
  final String holdLabel;
  final String? customerName;
  final String? tableNumber;
  final double subtotal;
  final double discountAmount;
  final double taxAmount;
  final double serviceChargeAmount;
  final double total;
  final String cartPayload;
  final String? notes;
  final DateTime heldAt;
  final DateTime createdAt;
  const HeldTransaction({
    required this.id,
    required this.outletId,
    required this.holdLabel,
    this.customerName,
    this.tableNumber,
    required this.subtotal,
    required this.discountAmount,
    required this.taxAmount,
    required this.serviceChargeAmount,
    required this.total,
    required this.cartPayload,
    this.notes,
    required this.heldAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['outlet_id'] = Variable<String>(outletId);
    map['hold_label'] = Variable<String>(holdLabel);
    if (!nullToAbsent || customerName != null) {
      map['customer_name'] = Variable<String>(customerName);
    }
    if (!nullToAbsent || tableNumber != null) {
      map['table_number'] = Variable<String>(tableNumber);
    }
    map['subtotal'] = Variable<double>(subtotal);
    map['discount_amount'] = Variable<double>(discountAmount);
    map['tax_amount'] = Variable<double>(taxAmount);
    map['service_charge_amount'] = Variable<double>(serviceChargeAmount);
    map['total'] = Variable<double>(total);
    map['cart_payload'] = Variable<String>(cartPayload);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['held_at'] = Variable<DateTime>(heldAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  HeldTransactionsCompanion toCompanion(bool nullToAbsent) {
    return HeldTransactionsCompanion(
      id: Value(id),
      outletId: Value(outletId),
      holdLabel: Value(holdLabel),
      customerName: customerName == null && nullToAbsent
          ? const Value.absent()
          : Value(customerName),
      tableNumber: tableNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(tableNumber),
      subtotal: Value(subtotal),
      discountAmount: Value(discountAmount),
      taxAmount: Value(taxAmount),
      serviceChargeAmount: Value(serviceChargeAmount),
      total: Value(total),
      cartPayload: Value(cartPayload),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      heldAt: Value(heldAt),
      createdAt: Value(createdAt),
    );
  }

  factory HeldTransaction.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HeldTransaction(
      id: serializer.fromJson<String>(json['id']),
      outletId: serializer.fromJson<String>(json['outletId']),
      holdLabel: serializer.fromJson<String>(json['holdLabel']),
      customerName: serializer.fromJson<String?>(json['customerName']),
      tableNumber: serializer.fromJson<String?>(json['tableNumber']),
      subtotal: serializer.fromJson<double>(json['subtotal']),
      discountAmount: serializer.fromJson<double>(json['discountAmount']),
      taxAmount: serializer.fromJson<double>(json['taxAmount']),
      serviceChargeAmount: serializer.fromJson<double>(
        json['serviceChargeAmount'],
      ),
      total: serializer.fromJson<double>(json['total']),
      cartPayload: serializer.fromJson<String>(json['cartPayload']),
      notes: serializer.fromJson<String?>(json['notes']),
      heldAt: serializer.fromJson<DateTime>(json['heldAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'outletId': serializer.toJson<String>(outletId),
      'holdLabel': serializer.toJson<String>(holdLabel),
      'customerName': serializer.toJson<String?>(customerName),
      'tableNumber': serializer.toJson<String?>(tableNumber),
      'subtotal': serializer.toJson<double>(subtotal),
      'discountAmount': serializer.toJson<double>(discountAmount),
      'taxAmount': serializer.toJson<double>(taxAmount),
      'serviceChargeAmount': serializer.toJson<double>(serviceChargeAmount),
      'total': serializer.toJson<double>(total),
      'cartPayload': serializer.toJson<String>(cartPayload),
      'notes': serializer.toJson<String?>(notes),
      'heldAt': serializer.toJson<DateTime>(heldAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  HeldTransaction copyWith({
    String? id,
    String? outletId,
    String? holdLabel,
    Value<String?> customerName = const Value.absent(),
    Value<String?> tableNumber = const Value.absent(),
    double? subtotal,
    double? discountAmount,
    double? taxAmount,
    double? serviceChargeAmount,
    double? total,
    String? cartPayload,
    Value<String?> notes = const Value.absent(),
    DateTime? heldAt,
    DateTime? createdAt,
  }) => HeldTransaction(
    id: id ?? this.id,
    outletId: outletId ?? this.outletId,
    holdLabel: holdLabel ?? this.holdLabel,
    customerName: customerName.present ? customerName.value : this.customerName,
    tableNumber: tableNumber.present ? tableNumber.value : this.tableNumber,
    subtotal: subtotal ?? this.subtotal,
    discountAmount: discountAmount ?? this.discountAmount,
    taxAmount: taxAmount ?? this.taxAmount,
    serviceChargeAmount: serviceChargeAmount ?? this.serviceChargeAmount,
    total: total ?? this.total,
    cartPayload: cartPayload ?? this.cartPayload,
    notes: notes.present ? notes.value : this.notes,
    heldAt: heldAt ?? this.heldAt,
    createdAt: createdAt ?? this.createdAt,
  );
  HeldTransaction copyWithCompanion(HeldTransactionsCompanion data) {
    return HeldTransaction(
      id: data.id.present ? data.id.value : this.id,
      outletId: data.outletId.present ? data.outletId.value : this.outletId,
      holdLabel: data.holdLabel.present ? data.holdLabel.value : this.holdLabel,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      tableNumber: data.tableNumber.present
          ? data.tableNumber.value
          : this.tableNumber,
      subtotal: data.subtotal.present ? data.subtotal.value : this.subtotal,
      discountAmount: data.discountAmount.present
          ? data.discountAmount.value
          : this.discountAmount,
      taxAmount: data.taxAmount.present ? data.taxAmount.value : this.taxAmount,
      serviceChargeAmount: data.serviceChargeAmount.present
          ? data.serviceChargeAmount.value
          : this.serviceChargeAmount,
      total: data.total.present ? data.total.value : this.total,
      cartPayload: data.cartPayload.present
          ? data.cartPayload.value
          : this.cartPayload,
      notes: data.notes.present ? data.notes.value : this.notes,
      heldAt: data.heldAt.present ? data.heldAt.value : this.heldAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HeldTransaction(')
          ..write('id: $id, ')
          ..write('outletId: $outletId, ')
          ..write('holdLabel: $holdLabel, ')
          ..write('customerName: $customerName, ')
          ..write('tableNumber: $tableNumber, ')
          ..write('subtotal: $subtotal, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('taxAmount: $taxAmount, ')
          ..write('serviceChargeAmount: $serviceChargeAmount, ')
          ..write('total: $total, ')
          ..write('cartPayload: $cartPayload, ')
          ..write('notes: $notes, ')
          ..write('heldAt: $heldAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    outletId,
    holdLabel,
    customerName,
    tableNumber,
    subtotal,
    discountAmount,
    taxAmount,
    serviceChargeAmount,
    total,
    cartPayload,
    notes,
    heldAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HeldTransaction &&
          other.id == this.id &&
          other.outletId == this.outletId &&
          other.holdLabel == this.holdLabel &&
          other.customerName == this.customerName &&
          other.tableNumber == this.tableNumber &&
          other.subtotal == this.subtotal &&
          other.discountAmount == this.discountAmount &&
          other.taxAmount == this.taxAmount &&
          other.serviceChargeAmount == this.serviceChargeAmount &&
          other.total == this.total &&
          other.cartPayload == this.cartPayload &&
          other.notes == this.notes &&
          other.heldAt == this.heldAt &&
          other.createdAt == this.createdAt);
}

class HeldTransactionsCompanion extends UpdateCompanion<HeldTransaction> {
  final Value<String> id;
  final Value<String> outletId;
  final Value<String> holdLabel;
  final Value<String?> customerName;
  final Value<String?> tableNumber;
  final Value<double> subtotal;
  final Value<double> discountAmount;
  final Value<double> taxAmount;
  final Value<double> serviceChargeAmount;
  final Value<double> total;
  final Value<String> cartPayload;
  final Value<String?> notes;
  final Value<DateTime> heldAt;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const HeldTransactionsCompanion({
    this.id = const Value.absent(),
    this.outletId = const Value.absent(),
    this.holdLabel = const Value.absent(),
    this.customerName = const Value.absent(),
    this.tableNumber = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.discountAmount = const Value.absent(),
    this.taxAmount = const Value.absent(),
    this.serviceChargeAmount = const Value.absent(),
    this.total = const Value.absent(),
    this.cartPayload = const Value.absent(),
    this.notes = const Value.absent(),
    this.heldAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HeldTransactionsCompanion.insert({
    required String id,
    required String outletId,
    required String holdLabel,
    this.customerName = const Value.absent(),
    this.tableNumber = const Value.absent(),
    required double subtotal,
    this.discountAmount = const Value.absent(),
    this.taxAmount = const Value.absent(),
    this.serviceChargeAmount = const Value.absent(),
    required double total,
    required String cartPayload,
    this.notes = const Value.absent(),
    required DateTime heldAt,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       outletId = Value(outletId),
       holdLabel = Value(holdLabel),
       subtotal = Value(subtotal),
       total = Value(total),
       cartPayload = Value(cartPayload),
       heldAt = Value(heldAt);
  static Insertable<HeldTransaction> custom({
    Expression<String>? id,
    Expression<String>? outletId,
    Expression<String>? holdLabel,
    Expression<String>? customerName,
    Expression<String>? tableNumber,
    Expression<double>? subtotal,
    Expression<double>? discountAmount,
    Expression<double>? taxAmount,
    Expression<double>? serviceChargeAmount,
    Expression<double>? total,
    Expression<String>? cartPayload,
    Expression<String>? notes,
    Expression<DateTime>? heldAt,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (outletId != null) 'outlet_id': outletId,
      if (holdLabel != null) 'hold_label': holdLabel,
      if (customerName != null) 'customer_name': customerName,
      if (tableNumber != null) 'table_number': tableNumber,
      if (subtotal != null) 'subtotal': subtotal,
      if (discountAmount != null) 'discount_amount': discountAmount,
      if (taxAmount != null) 'tax_amount': taxAmount,
      if (serviceChargeAmount != null)
        'service_charge_amount': serviceChargeAmount,
      if (total != null) 'total': total,
      if (cartPayload != null) 'cart_payload': cartPayload,
      if (notes != null) 'notes': notes,
      if (heldAt != null) 'held_at': heldAt,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HeldTransactionsCompanion copyWith({
    Value<String>? id,
    Value<String>? outletId,
    Value<String>? holdLabel,
    Value<String?>? customerName,
    Value<String?>? tableNumber,
    Value<double>? subtotal,
    Value<double>? discountAmount,
    Value<double>? taxAmount,
    Value<double>? serviceChargeAmount,
    Value<double>? total,
    Value<String>? cartPayload,
    Value<String?>? notes,
    Value<DateTime>? heldAt,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return HeldTransactionsCompanion(
      id: id ?? this.id,
      outletId: outletId ?? this.outletId,
      holdLabel: holdLabel ?? this.holdLabel,
      customerName: customerName ?? this.customerName,
      tableNumber: tableNumber ?? this.tableNumber,
      subtotal: subtotal ?? this.subtotal,
      discountAmount: discountAmount ?? this.discountAmount,
      taxAmount: taxAmount ?? this.taxAmount,
      serviceChargeAmount: serviceChargeAmount ?? this.serviceChargeAmount,
      total: total ?? this.total,
      cartPayload: cartPayload ?? this.cartPayload,
      notes: notes ?? this.notes,
      heldAt: heldAt ?? this.heldAt,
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
    if (outletId.present) {
      map['outlet_id'] = Variable<String>(outletId.value);
    }
    if (holdLabel.present) {
      map['hold_label'] = Variable<String>(holdLabel.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (tableNumber.present) {
      map['table_number'] = Variable<String>(tableNumber.value);
    }
    if (subtotal.present) {
      map['subtotal'] = Variable<double>(subtotal.value);
    }
    if (discountAmount.present) {
      map['discount_amount'] = Variable<double>(discountAmount.value);
    }
    if (taxAmount.present) {
      map['tax_amount'] = Variable<double>(taxAmount.value);
    }
    if (serviceChargeAmount.present) {
      map['service_charge_amount'] = Variable<double>(
        serviceChargeAmount.value,
      );
    }
    if (total.present) {
      map['total'] = Variable<double>(total.value);
    }
    if (cartPayload.present) {
      map['cart_payload'] = Variable<String>(cartPayload.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (heldAt.present) {
      map['held_at'] = Variable<DateTime>(heldAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HeldTransactionsCompanion(')
          ..write('id: $id, ')
          ..write('outletId: $outletId, ')
          ..write('holdLabel: $holdLabel, ')
          ..write('customerName: $customerName, ')
          ..write('tableNumber: $tableNumber, ')
          ..write('subtotal: $subtotal, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('taxAmount: $taxAmount, ')
          ..write('serviceChargeAmount: $serviceChargeAmount, ')
          ..write('total: $total, ')
          ..write('cartPayload: $cartPayload, ')
          ..write('notes: $notes, ')
          ..write('heldAt: $heldAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxTable extends SyncOutbox
    with TableInfo<$SyncOutboxTable, SyncOutboxEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _operationTypeMeta = const VerificationMeta(
    'operationType',
  );
  @override
  late final GeneratedColumn<String> operationType = GeneratedColumn<String>(
    'operation_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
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
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
    'next_retry_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorCodeMeta = const VerificationMeta(
    'lastErrorCode',
  );
  @override
  late final GeneratedColumn<String> lastErrorCode = GeneratedColumn<String>(
    'last_error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMessageMeta = const VerificationMeta(
    'lastErrorMessage',
  );
  @override
  late final GeneratedColumn<String> lastErrorMessage = GeneratedColumn<String>(
    'last_error_message',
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
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sequence,
    idempotencyKey,
    operationType,
    entityId,
    payloadJson,
    occurredAt,
    status,
    attempts,
    nextRetryAt,
    lastErrorCode,
    lastErrorMessage,
    createdAt,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOutboxEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('operation_type')) {
      context.handle(
        _operationTypeMeta,
        operationType.isAcceptableOrUnknown(
          data['operation_type']!,
          _operationTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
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
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error_code')) {
      context.handle(
        _lastErrorCodeMeta,
        lastErrorCode.isAcceptableOrUnknown(
          data['last_error_code']!,
          _lastErrorCodeMeta,
        ),
      );
    }
    if (data.containsKey('last_error_message')) {
      context.handle(
        _lastErrorMessageMeta,
        lastErrorMessage.isAcceptableOrUnknown(
          data['last_error_message']!,
          _lastErrorMessageMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sequence};
  @override
  SyncOutboxEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxEntry(
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      operationType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at'],
      ),
      lastErrorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_code'],
      ),
      lastErrorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_message'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $SyncOutboxTable createAlias(String alias) {
    return $SyncOutboxTable(attachedDatabase, alias);
  }
}

class SyncOutboxEntry extends DataClass implements Insertable<SyncOutboxEntry> {
  /// Auto-incrementing monotonic sequence guaranteeing strict FIFO push order.
  final int sequence;

  /// UUID serving as both row identifier and server `idempotency_key`.
  final String idempotencyKey;

  /// Operation type: shift.open | shift.close | shift.cash_log | transaction.create | transaction.void
  final String operationType;

  /// Target domain entity UUID (shiftId, cashLogId, transactionId).
  final String entityId;

  /// Serialized JSON payload ready for POST /v2/pos/sync/push.
  final String payloadJson;

  /// Original client occurrence timestamp (preserved for offline sales/shifts).
  final DateTime occurredAt;

  /// pending | syncing | synced | failed
  final String status;
  final int attempts;
  final DateTime? nextRetryAt;
  final String? lastErrorCode;
  final String? lastErrorMessage;
  final DateTime createdAt;
  final DateTime? syncedAt;
  const SyncOutboxEntry({
    required this.sequence,
    required this.idempotencyKey,
    required this.operationType,
    required this.entityId,
    required this.payloadJson,
    required this.occurredAt,
    required this.status,
    required this.attempts,
    this.nextRetryAt,
    this.lastErrorCode,
    this.lastErrorMessage,
    required this.createdAt,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sequence'] = Variable<int>(sequence);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['operation_type'] = Variable<String>(operationType);
    map['entity_id'] = Variable<String>(entityId);
    map['payload_json'] = Variable<String>(payloadJson);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['status'] = Variable<String>(status);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || nextRetryAt != null) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    }
    if (!nullToAbsent || lastErrorCode != null) {
      map['last_error_code'] = Variable<String>(lastErrorCode);
    }
    if (!nullToAbsent || lastErrorMessage != null) {
      map['last_error_message'] = Variable<String>(lastErrorMessage);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      sequence: Value(sequence),
      idempotencyKey: Value(idempotencyKey),
      operationType: Value(operationType),
      entityId: Value(entityId),
      payloadJson: Value(payloadJson),
      occurredAt: Value(occurredAt),
      status: Value(status),
      attempts: Value(attempts),
      nextRetryAt: nextRetryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRetryAt),
      lastErrorCode: lastErrorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorCode),
      lastErrorMessage: lastErrorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorMessage),
      createdAt: Value(createdAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory SyncOutboxEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxEntry(
      sequence: serializer.fromJson<int>(json['sequence']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      operationType: serializer.fromJson<String>(json['operationType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      status: serializer.fromJson<String>(json['status']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextRetryAt: serializer.fromJson<DateTime?>(json['nextRetryAt']),
      lastErrorCode: serializer.fromJson<String?>(json['lastErrorCode']),
      lastErrorMessage: serializer.fromJson<String?>(json['lastErrorMessage']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sequence': serializer.toJson<int>(sequence),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'operationType': serializer.toJson<String>(operationType),
      'entityId': serializer.toJson<String>(entityId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'status': serializer.toJson<String>(status),
      'attempts': serializer.toJson<int>(attempts),
      'nextRetryAt': serializer.toJson<DateTime?>(nextRetryAt),
      'lastErrorCode': serializer.toJson<String?>(lastErrorCode),
      'lastErrorMessage': serializer.toJson<String?>(lastErrorMessage),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  SyncOutboxEntry copyWith({
    int? sequence,
    String? idempotencyKey,
    String? operationType,
    String? entityId,
    String? payloadJson,
    DateTime? occurredAt,
    String? status,
    int? attempts,
    Value<DateTime?> nextRetryAt = const Value.absent(),
    Value<String?> lastErrorCode = const Value.absent(),
    Value<String?> lastErrorMessage = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => SyncOutboxEntry(
    sequence: sequence ?? this.sequence,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    operationType: operationType ?? this.operationType,
    entityId: entityId ?? this.entityId,
    payloadJson: payloadJson ?? this.payloadJson,
    occurredAt: occurredAt ?? this.occurredAt,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    nextRetryAt: nextRetryAt.present ? nextRetryAt.value : this.nextRetryAt,
    lastErrorCode: lastErrorCode.present
        ? lastErrorCode.value
        : this.lastErrorCode,
    lastErrorMessage: lastErrorMessage.present
        ? lastErrorMessage.value
        : this.lastErrorMessage,
    createdAt: createdAt ?? this.createdAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  SyncOutboxEntry copyWithCompanion(SyncOutboxCompanion data) {
    return SyncOutboxEntry(
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      operationType: data.operationType.present
          ? data.operationType.value
          : this.operationType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      status: data.status.present ? data.status.value : this.status,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      lastErrorCode: data.lastErrorCode.present
          ? data.lastErrorCode.value
          : this.lastErrorCode,
      lastErrorMessage: data.lastErrorMessage.present
          ? data.lastErrorMessage.value
          : this.lastErrorMessage,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxEntry(')
          ..write('sequence: $sequence, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('operationType: $operationType, ')
          ..write('entityId: $entityId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('lastErrorMessage: $lastErrorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sequence,
    idempotencyKey,
    operationType,
    entityId,
    payloadJson,
    occurredAt,
    status,
    attempts,
    nextRetryAt,
    lastErrorCode,
    lastErrorMessage,
    createdAt,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxEntry &&
          other.sequence == this.sequence &&
          other.idempotencyKey == this.idempotencyKey &&
          other.operationType == this.operationType &&
          other.entityId == this.entityId &&
          other.payloadJson == this.payloadJson &&
          other.occurredAt == this.occurredAt &&
          other.status == this.status &&
          other.attempts == this.attempts &&
          other.nextRetryAt == this.nextRetryAt &&
          other.lastErrorCode == this.lastErrorCode &&
          other.lastErrorMessage == this.lastErrorMessage &&
          other.createdAt == this.createdAt &&
          other.syncedAt == this.syncedAt);
}

class SyncOutboxCompanion extends UpdateCompanion<SyncOutboxEntry> {
  final Value<int> sequence;
  final Value<String> idempotencyKey;
  final Value<String> operationType;
  final Value<String> entityId;
  final Value<String> payloadJson;
  final Value<DateTime> occurredAt;
  final Value<String> status;
  final Value<int> attempts;
  final Value<DateTime?> nextRetryAt;
  final Value<String?> lastErrorCode;
  final Value<String?> lastErrorMessage;
  final Value<DateTime> createdAt;
  final Value<DateTime?> syncedAt;
  const SyncOutboxCompanion({
    this.sequence = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.operationType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.lastErrorMessage = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    this.sequence = const Value.absent(),
    required String idempotencyKey,
    required String operationType,
    required String entityId,
    required String payloadJson,
    required DateTime occurredAt,
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.lastErrorMessage = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
  }) : idempotencyKey = Value(idempotencyKey),
       operationType = Value(operationType),
       entityId = Value(entityId),
       payloadJson = Value(payloadJson),
       occurredAt = Value(occurredAt);
  static Insertable<SyncOutboxEntry> custom({
    Expression<int>? sequence,
    Expression<String>? idempotencyKey,
    Expression<String>? operationType,
    Expression<String>? entityId,
    Expression<String>? payloadJson,
    Expression<DateTime>? occurredAt,
    Expression<String>? status,
    Expression<int>? attempts,
    Expression<DateTime>? nextRetryAt,
    Expression<String>? lastErrorCode,
    Expression<String>? lastErrorMessage,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? syncedAt,
  }) {
    return RawValuesInsertable({
      if (sequence != null) 'sequence': sequence,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (operationType != null) 'operation_type': operationType,
      if (entityId != null) 'entity_id': entityId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (status != null) 'status': status,
      if (attempts != null) 'attempts': attempts,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (lastErrorCode != null) 'last_error_code': lastErrorCode,
      if (lastErrorMessage != null) 'last_error_message': lastErrorMessage,
      if (createdAt != null) 'created_at': createdAt,
      if (syncedAt != null) 'synced_at': syncedAt,
    });
  }

  SyncOutboxCompanion copyWith({
    Value<int>? sequence,
    Value<String>? idempotencyKey,
    Value<String>? operationType,
    Value<String>? entityId,
    Value<String>? payloadJson,
    Value<DateTime>? occurredAt,
    Value<String>? status,
    Value<int>? attempts,
    Value<DateTime?>? nextRetryAt,
    Value<String?>? lastErrorCode,
    Value<String?>? lastErrorMessage,
    Value<DateTime>? createdAt,
    Value<DateTime?>? syncedAt,
  }) {
    return SyncOutboxCompanion(
      sequence: sequence ?? this.sequence,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      operationType: operationType ?? this.operationType,
      entityId: entityId ?? this.entityId,
      payloadJson: payloadJson ?? this.payloadJson,
      occurredAt: occurredAt ?? this.occurredAt,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
      lastErrorMessage: lastErrorMessage ?? this.lastErrorMessage,
      createdAt: createdAt ?? this.createdAt,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (operationType.present) {
      map['operation_type'] = Variable<String>(operationType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (lastErrorCode.present) {
      map['last_error_code'] = Variable<String>(lastErrorCode.value);
    }
    if (lastErrorMessage.present) {
      map['last_error_message'] = Variable<String>(lastErrorMessage.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('sequence: $sequence, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('operationType: $operationType, ')
          ..write('entityId: $entityId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('lastErrorMessage: $lastErrorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }
}

class $LocalStockReservationsTable extends LocalStockReservations
    with TableInfo<$LocalStockReservationsTable, LocalStockReservation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalStockReservationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outboxKeyMeta = const VerificationMeta(
    'outboxKey',
  );
  @override
  late final GeneratedColumn<String> outboxKey = GeneratedColumn<String>(
    'outbox_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inventoryItemIdMeta = const VerificationMeta(
    'inventoryItemId',
  );
  @override
  late final GeneratedColumn<String> inventoryItemId = GeneratedColumn<String>(
    'inventory_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deltaQtyMeta = const VerificationMeta(
    'deltaQty',
  );
  @override
  late final GeneratedColumn<double> deltaQty = GeneratedColumn<double>(
    'delta_qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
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
  List<GeneratedColumn> get $columns => [
    id,
    outboxKey,
    inventoryItemId,
    deltaQty,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_stock_reservations';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalStockReservation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('outbox_key')) {
      context.handle(
        _outboxKeyMeta,
        outboxKey.isAcceptableOrUnknown(data['outbox_key']!, _outboxKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_outboxKeyMeta);
    }
    if (data.containsKey('inventory_item_id')) {
      context.handle(
        _inventoryItemIdMeta,
        inventoryItemId.isAcceptableOrUnknown(
          data['inventory_item_id']!,
          _inventoryItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_inventoryItemIdMeta);
    }
    if (data.containsKey('delta_qty')) {
      context.handle(
        _deltaQtyMeta,
        deltaQty.isAcceptableOrUnknown(data['delta_qty']!, _deltaQtyMeta),
      );
    } else if (isInserting) {
      context.missing(_deltaQtyMeta);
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
  LocalStockReservation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalStockReservation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      outboxKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outbox_key'],
      )!,
      inventoryItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inventory_item_id'],
      )!,
      deltaQty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}delta_qty'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $LocalStockReservationsTable createAlias(String alias) {
    return $LocalStockReservationsTable(attachedDatabase, alias);
  }
}

class LocalStockReservation extends DataClass
    implements Insertable<LocalStockReservation> {
  final String id;
  final String outboxKey;
  final String inventoryItemId;
  final double deltaQty;
  final DateTime createdAt;
  const LocalStockReservation({
    required this.id,
    required this.outboxKey,
    required this.inventoryItemId,
    required this.deltaQty,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['outbox_key'] = Variable<String>(outboxKey);
    map['inventory_item_id'] = Variable<String>(inventoryItemId);
    map['delta_qty'] = Variable<double>(deltaQty);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalStockReservationsCompanion toCompanion(bool nullToAbsent) {
    return LocalStockReservationsCompanion(
      id: Value(id),
      outboxKey: Value(outboxKey),
      inventoryItemId: Value(inventoryItemId),
      deltaQty: Value(deltaQty),
      createdAt: Value(createdAt),
    );
  }

  factory LocalStockReservation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalStockReservation(
      id: serializer.fromJson<String>(json['id']),
      outboxKey: serializer.fromJson<String>(json['outboxKey']),
      inventoryItemId: serializer.fromJson<String>(json['inventoryItemId']),
      deltaQty: serializer.fromJson<double>(json['deltaQty']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'outboxKey': serializer.toJson<String>(outboxKey),
      'inventoryItemId': serializer.toJson<String>(inventoryItemId),
      'deltaQty': serializer.toJson<double>(deltaQty),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalStockReservation copyWith({
    String? id,
    String? outboxKey,
    String? inventoryItemId,
    double? deltaQty,
    DateTime? createdAt,
  }) => LocalStockReservation(
    id: id ?? this.id,
    outboxKey: outboxKey ?? this.outboxKey,
    inventoryItemId: inventoryItemId ?? this.inventoryItemId,
    deltaQty: deltaQty ?? this.deltaQty,
    createdAt: createdAt ?? this.createdAt,
  );
  LocalStockReservation copyWithCompanion(
    LocalStockReservationsCompanion data,
  ) {
    return LocalStockReservation(
      id: data.id.present ? data.id.value : this.id,
      outboxKey: data.outboxKey.present ? data.outboxKey.value : this.outboxKey,
      inventoryItemId: data.inventoryItemId.present
          ? data.inventoryItemId.value
          : this.inventoryItemId,
      deltaQty: data.deltaQty.present ? data.deltaQty.value : this.deltaQty,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalStockReservation(')
          ..write('id: $id, ')
          ..write('outboxKey: $outboxKey, ')
          ..write('inventoryItemId: $inventoryItemId, ')
          ..write('deltaQty: $deltaQty, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, outboxKey, inventoryItemId, deltaQty, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalStockReservation &&
          other.id == this.id &&
          other.outboxKey == this.outboxKey &&
          other.inventoryItemId == this.inventoryItemId &&
          other.deltaQty == this.deltaQty &&
          other.createdAt == this.createdAt);
}

class LocalStockReservationsCompanion
    extends UpdateCompanion<LocalStockReservation> {
  final Value<String> id;
  final Value<String> outboxKey;
  final Value<String> inventoryItemId;
  final Value<double> deltaQty;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const LocalStockReservationsCompanion({
    this.id = const Value.absent(),
    this.outboxKey = const Value.absent(),
    this.inventoryItemId = const Value.absent(),
    this.deltaQty = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalStockReservationsCompanion.insert({
    required String id,
    required String outboxKey,
    required String inventoryItemId,
    required double deltaQty,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       outboxKey = Value(outboxKey),
       inventoryItemId = Value(inventoryItemId),
       deltaQty = Value(deltaQty);
  static Insertable<LocalStockReservation> custom({
    Expression<String>? id,
    Expression<String>? outboxKey,
    Expression<String>? inventoryItemId,
    Expression<double>? deltaQty,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (outboxKey != null) 'outbox_key': outboxKey,
      if (inventoryItemId != null) 'inventory_item_id': inventoryItemId,
      if (deltaQty != null) 'delta_qty': deltaQty,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalStockReservationsCompanion copyWith({
    Value<String>? id,
    Value<String>? outboxKey,
    Value<String>? inventoryItemId,
    Value<double>? deltaQty,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return LocalStockReservationsCompanion(
      id: id ?? this.id,
      outboxKey: outboxKey ?? this.outboxKey,
      inventoryItemId: inventoryItemId ?? this.inventoryItemId,
      deltaQty: deltaQty ?? this.deltaQty,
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
    if (outboxKey.present) {
      map['outbox_key'] = Variable<String>(outboxKey.value);
    }
    if (inventoryItemId.present) {
      map['inventory_item_id'] = Variable<String>(inventoryItemId.value);
    }
    if (deltaQty.present) {
      map['delta_qty'] = Variable<double>(deltaQty.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalStockReservationsCompanion(')
          ..write('id: $id, ')
          ..write('outboxKey: $outboxKey, ')
          ..write('inventoryItemId: $inventoryItemId, ')
          ..write('deltaQty: $deltaQty, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStatesTable extends SyncStates
    with TableInfo<$SyncStatesTable, SyncStateEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverCursorMeta = const VerificationMeta(
    'serverCursor',
  );
  @override
  late final GeneratedColumn<String> serverCursor = GeneratedColumn<String>(
    'server_cursor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastFullSyncAtMeta = const VerificationMeta(
    'lastFullSyncAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastFullSyncAt =
      GeneratedColumn<DateTime>(
        'last_full_sync_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastSuccessSyncAtMeta = const VerificationMeta(
    'lastSuccessSyncAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSuccessSyncAt =
      GeneratedColumn<DateTime>(
        'last_success_sync_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    key,
    serverCursor,
    lastFullSyncAt,
    lastSuccessSyncAt,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateEntry> instance, {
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
    if (data.containsKey('server_cursor')) {
      context.handle(
        _serverCursorMeta,
        serverCursor.isAcceptableOrUnknown(
          data['server_cursor']!,
          _serverCursorMeta,
        ),
      );
    }
    if (data.containsKey('last_full_sync_at')) {
      context.handle(
        _lastFullSyncAtMeta,
        lastFullSyncAt.isAcceptableOrUnknown(
          data['last_full_sync_at']!,
          _lastFullSyncAtMeta,
        ),
      );
    }
    if (data.containsKey('last_success_sync_at')) {
      context.handle(
        _lastSuccessSyncAtMeta,
        lastSuccessSyncAt.isAcceptableOrUnknown(
          data['last_success_sync_at']!,
          _lastSuccessSyncAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncStateEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateEntry(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      serverCursor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_cursor'],
      ),
      lastFullSyncAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_full_sync_at'],
      ),
      lastSuccessSyncAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_success_sync_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $SyncStatesTable createAlias(String alias) {
    return $SyncStatesTable(attachedDatabase, alias);
  }
}

class SyncStateEntry extends DataClass implements Insertable<SyncStateEntry> {
  final String key;
  final String? serverCursor;
  final DateTime? lastFullSyncAt;
  final DateTime? lastSuccessSyncAt;
  final String? lastError;
  const SyncStateEntry({
    required this.key,
    this.serverCursor,
    this.lastFullSyncAt,
    this.lastSuccessSyncAt,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    if (!nullToAbsent || serverCursor != null) {
      map['server_cursor'] = Variable<String>(serverCursor);
    }
    if (!nullToAbsent || lastFullSyncAt != null) {
      map['last_full_sync_at'] = Variable<DateTime>(lastFullSyncAt);
    }
    if (!nullToAbsent || lastSuccessSyncAt != null) {
      map['last_success_sync_at'] = Variable<DateTime>(lastSuccessSyncAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  SyncStatesCompanion toCompanion(bool nullToAbsent) {
    return SyncStatesCompanion(
      key: Value(key),
      serverCursor: serverCursor == null && nullToAbsent
          ? const Value.absent()
          : Value(serverCursor),
      lastFullSyncAt: lastFullSyncAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastFullSyncAt),
      lastSuccessSyncAt: lastSuccessSyncAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSuccessSyncAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory SyncStateEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateEntry(
      key: serializer.fromJson<String>(json['key']),
      serverCursor: serializer.fromJson<String?>(json['serverCursor']),
      lastFullSyncAt: serializer.fromJson<DateTime?>(json['lastFullSyncAt']),
      lastSuccessSyncAt: serializer.fromJson<DateTime?>(
        json['lastSuccessSyncAt'],
      ),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'serverCursor': serializer.toJson<String?>(serverCursor),
      'lastFullSyncAt': serializer.toJson<DateTime?>(lastFullSyncAt),
      'lastSuccessSyncAt': serializer.toJson<DateTime?>(lastSuccessSyncAt),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  SyncStateEntry copyWith({
    String? key,
    Value<String?> serverCursor = const Value.absent(),
    Value<DateTime?> lastFullSyncAt = const Value.absent(),
    Value<DateTime?> lastSuccessSyncAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
  }) => SyncStateEntry(
    key: key ?? this.key,
    serverCursor: serverCursor.present ? serverCursor.value : this.serverCursor,
    lastFullSyncAt: lastFullSyncAt.present
        ? lastFullSyncAt.value
        : this.lastFullSyncAt,
    lastSuccessSyncAt: lastSuccessSyncAt.present
        ? lastSuccessSyncAt.value
        : this.lastSuccessSyncAt,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  SyncStateEntry copyWithCompanion(SyncStatesCompanion data) {
    return SyncStateEntry(
      key: data.key.present ? data.key.value : this.key,
      serverCursor: data.serverCursor.present
          ? data.serverCursor.value
          : this.serverCursor,
      lastFullSyncAt: data.lastFullSyncAt.present
          ? data.lastFullSyncAt.value
          : this.lastFullSyncAt,
      lastSuccessSyncAt: data.lastSuccessSyncAt.present
          ? data.lastSuccessSyncAt.value
          : this.lastSuccessSyncAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateEntry(')
          ..write('key: $key, ')
          ..write('serverCursor: $serverCursor, ')
          ..write('lastFullSyncAt: $lastFullSyncAt, ')
          ..write('lastSuccessSyncAt: $lastSuccessSyncAt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    key,
    serverCursor,
    lastFullSyncAt,
    lastSuccessSyncAt,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateEntry &&
          other.key == this.key &&
          other.serverCursor == this.serverCursor &&
          other.lastFullSyncAt == this.lastFullSyncAt &&
          other.lastSuccessSyncAt == this.lastSuccessSyncAt &&
          other.lastError == this.lastError);
}

class SyncStatesCompanion extends UpdateCompanion<SyncStateEntry> {
  final Value<String> key;
  final Value<String?> serverCursor;
  final Value<DateTime?> lastFullSyncAt;
  final Value<DateTime?> lastSuccessSyncAt;
  final Value<String?> lastError;
  final Value<int> rowid;
  const SyncStatesCompanion({
    this.key = const Value.absent(),
    this.serverCursor = const Value.absent(),
    this.lastFullSyncAt = const Value.absent(),
    this.lastSuccessSyncAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStatesCompanion.insert({
    required String key,
    this.serverCursor = const Value.absent(),
    this.lastFullSyncAt = const Value.absent(),
    this.lastSuccessSyncAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key);
  static Insertable<SyncStateEntry> custom({
    Expression<String>? key,
    Expression<String>? serverCursor,
    Expression<DateTime>? lastFullSyncAt,
    Expression<DateTime>? lastSuccessSyncAt,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (serverCursor != null) 'server_cursor': serverCursor,
      if (lastFullSyncAt != null) 'last_full_sync_at': lastFullSyncAt,
      if (lastSuccessSyncAt != null) 'last_success_sync_at': lastSuccessSyncAt,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStatesCompanion copyWith({
    Value<String>? key,
    Value<String?>? serverCursor,
    Value<DateTime?>? lastFullSyncAt,
    Value<DateTime?>? lastSuccessSyncAt,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return SyncStatesCompanion(
      key: key ?? this.key,
      serverCursor: serverCursor ?? this.serverCursor,
      lastFullSyncAt: lastFullSyncAt ?? this.lastFullSyncAt,
      lastSuccessSyncAt: lastSuccessSyncAt ?? this.lastSuccessSyncAt,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (serverCursor.present) {
      map['server_cursor'] = Variable<String>(serverCursor.value);
    }
    if (lastFullSyncAt.present) {
      map['last_full_sync_at'] = Variable<DateTime>(lastFullSyncAt.value);
    }
    if (lastSuccessSyncAt.present) {
      map['last_success_sync_at'] = Variable<DateTime>(lastSuccessSyncAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStatesCompanion(')
          ..write('key: $key, ')
          ..write('serverCursor: $serverCursor, ')
          ..write('lastFullSyncAt: $lastFullSyncAt, ')
          ..write('lastSuccessSyncAt: $lastSuccessSyncAt, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncActivityLogsTable extends SyncActivityLogs
    with TableInfo<$SyncActivityLogsTable, SyncActivityLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncActivityLogsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _triggerSourceMeta = const VerificationMeta(
    'triggerSource',
  );
  @override
  late final GeneratedColumn<String> triggerSource = GeneratedColumn<String>(
    'trigger_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pushedCountMeta = const VerificationMeta(
    'pushedCount',
  );
  @override
  late final GeneratedColumn<int> pushedCount = GeneratedColumn<int>(
    'pushed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _failedCountMeta = const VerificationMeta(
    'failedCount',
  );
  @override
  late final GeneratedColumn<int> failedCount = GeneratedColumn<int>(
    'failed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _pulledSummaryMeta = const VerificationMeta(
    'pulledSummary',
  );
  @override
  late final GeneratedColumn<String> pulledSummary = GeneratedColumn<String>(
    'pulled_summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    triggerSource,
    status,
    pushedCount,
    failedCount,
    pulledSummary,
    durationMs,
    errorMessage,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_activity_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncActivityLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('trigger_source')) {
      context.handle(
        _triggerSourceMeta,
        triggerSource.isAcceptableOrUnknown(
          data['trigger_source']!,
          _triggerSourceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_triggerSourceMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('pushed_count')) {
      context.handle(
        _pushedCountMeta,
        pushedCount.isAcceptableOrUnknown(
          data['pushed_count']!,
          _pushedCountMeta,
        ),
      );
    }
    if (data.containsKey('failed_count')) {
      context.handle(
        _failedCountMeta,
        failedCount.isAcceptableOrUnknown(
          data['failed_count']!,
          _failedCountMeta,
        ),
      );
    }
    if (data.containsKey('pulled_summary')) {
      context.handle(
        _pulledSummaryMeta,
        pulledSummary.isAcceptableOrUnknown(
          data['pulled_summary']!,
          _pulledSummaryMeta,
        ),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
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
  SyncActivityLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncActivityLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      triggerSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trigger_source'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      pushedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pushed_count'],
      )!,
      failedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failed_count'],
      )!,
      pulledSummary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pulled_summary'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SyncActivityLogsTable createAlias(String alias) {
    return $SyncActivityLogsTable(attachedDatabase, alias);
  }
}

class SyncActivityLog extends DataClass implements Insertable<SyncActivityLog> {
  final int id;
  final String triggerSource;
  final String status;
  final int pushedCount;
  final int failedCount;
  final String pulledSummary;
  final int durationMs;
  final String? errorMessage;
  final DateTime createdAt;
  const SyncActivityLog({
    required this.id,
    required this.triggerSource,
    required this.status,
    required this.pushedCount,
    required this.failedCount,
    required this.pulledSummary,
    required this.durationMs,
    this.errorMessage,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['trigger_source'] = Variable<String>(triggerSource);
    map['status'] = Variable<String>(status);
    map['pushed_count'] = Variable<int>(pushedCount);
    map['failed_count'] = Variable<int>(failedCount);
    map['pulled_summary'] = Variable<String>(pulledSummary);
    map['duration_ms'] = Variable<int>(durationMs);
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SyncActivityLogsCompanion toCompanion(bool nullToAbsent) {
    return SyncActivityLogsCompanion(
      id: Value(id),
      triggerSource: Value(triggerSource),
      status: Value(status),
      pushedCount: Value(pushedCount),
      failedCount: Value(failedCount),
      pulledSummary: Value(pulledSummary),
      durationMs: Value(durationMs),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      createdAt: Value(createdAt),
    );
  }

  factory SyncActivityLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncActivityLog(
      id: serializer.fromJson<int>(json['id']),
      triggerSource: serializer.fromJson<String>(json['triggerSource']),
      status: serializer.fromJson<String>(json['status']),
      pushedCount: serializer.fromJson<int>(json['pushedCount']),
      failedCount: serializer.fromJson<int>(json['failedCount']),
      pulledSummary: serializer.fromJson<String>(json['pulledSummary']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'triggerSource': serializer.toJson<String>(triggerSource),
      'status': serializer.toJson<String>(status),
      'pushedCount': serializer.toJson<int>(pushedCount),
      'failedCount': serializer.toJson<int>(failedCount),
      'pulledSummary': serializer.toJson<String>(pulledSummary),
      'durationMs': serializer.toJson<int>(durationMs),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SyncActivityLog copyWith({
    int? id,
    String? triggerSource,
    String? status,
    int? pushedCount,
    int? failedCount,
    String? pulledSummary,
    int? durationMs,
    Value<String?> errorMessage = const Value.absent(),
    DateTime? createdAt,
  }) => SyncActivityLog(
    id: id ?? this.id,
    triggerSource: triggerSource ?? this.triggerSource,
    status: status ?? this.status,
    pushedCount: pushedCount ?? this.pushedCount,
    failedCount: failedCount ?? this.failedCount,
    pulledSummary: pulledSummary ?? this.pulledSummary,
    durationMs: durationMs ?? this.durationMs,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
    createdAt: createdAt ?? this.createdAt,
  );
  SyncActivityLog copyWithCompanion(SyncActivityLogsCompanion data) {
    return SyncActivityLog(
      id: data.id.present ? data.id.value : this.id,
      triggerSource: data.triggerSource.present
          ? data.triggerSource.value
          : this.triggerSource,
      status: data.status.present ? data.status.value : this.status,
      pushedCount: data.pushedCount.present
          ? data.pushedCount.value
          : this.pushedCount,
      failedCount: data.failedCount.present
          ? data.failedCount.value
          : this.failedCount,
      pulledSummary: data.pulledSummary.present
          ? data.pulledSummary.value
          : this.pulledSummary,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncActivityLog(')
          ..write('id: $id, ')
          ..write('triggerSource: $triggerSource, ')
          ..write('status: $status, ')
          ..write('pushedCount: $pushedCount, ')
          ..write('failedCount: $failedCount, ')
          ..write('pulledSummary: $pulledSummary, ')
          ..write('durationMs: $durationMs, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    triggerSource,
    status,
    pushedCount,
    failedCount,
    pulledSummary,
    durationMs,
    errorMessage,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncActivityLog &&
          other.id == this.id &&
          other.triggerSource == this.triggerSource &&
          other.status == this.status &&
          other.pushedCount == this.pushedCount &&
          other.failedCount == this.failedCount &&
          other.pulledSummary == this.pulledSummary &&
          other.durationMs == this.durationMs &&
          other.errorMessage == this.errorMessage &&
          other.createdAt == this.createdAt);
}

class SyncActivityLogsCompanion extends UpdateCompanion<SyncActivityLog> {
  final Value<int> id;
  final Value<String> triggerSource;
  final Value<String> status;
  final Value<int> pushedCount;
  final Value<int> failedCount;
  final Value<String> pulledSummary;
  final Value<int> durationMs;
  final Value<String?> errorMessage;
  final Value<DateTime> createdAt;
  const SyncActivityLogsCompanion({
    this.id = const Value.absent(),
    this.triggerSource = const Value.absent(),
    this.status = const Value.absent(),
    this.pushedCount = const Value.absent(),
    this.failedCount = const Value.absent(),
    this.pulledSummary = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SyncActivityLogsCompanion.insert({
    this.id = const Value.absent(),
    required String triggerSource,
    required String status,
    this.pushedCount = const Value.absent(),
    this.failedCount = const Value.absent(),
    this.pulledSummary = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : triggerSource = Value(triggerSource),
       status = Value(status);
  static Insertable<SyncActivityLog> custom({
    Expression<int>? id,
    Expression<String>? triggerSource,
    Expression<String>? status,
    Expression<int>? pushedCount,
    Expression<int>? failedCount,
    Expression<String>? pulledSummary,
    Expression<int>? durationMs,
    Expression<String>? errorMessage,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (triggerSource != null) 'trigger_source': triggerSource,
      if (status != null) 'status': status,
      if (pushedCount != null) 'pushed_count': pushedCount,
      if (failedCount != null) 'failed_count': failedCount,
      if (pulledSummary != null) 'pulled_summary': pulledSummary,
      if (durationMs != null) 'duration_ms': durationMs,
      if (errorMessage != null) 'error_message': errorMessage,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SyncActivityLogsCompanion copyWith({
    Value<int>? id,
    Value<String>? triggerSource,
    Value<String>? status,
    Value<int>? pushedCount,
    Value<int>? failedCount,
    Value<String>? pulledSummary,
    Value<int>? durationMs,
    Value<String?>? errorMessage,
    Value<DateTime>? createdAt,
  }) {
    return SyncActivityLogsCompanion(
      id: id ?? this.id,
      triggerSource: triggerSource ?? this.triggerSource,
      status: status ?? this.status,
      pushedCount: pushedCount ?? this.pushedCount,
      failedCount: failedCount ?? this.failedCount,
      pulledSummary: pulledSummary ?? this.pulledSummary,
      durationMs: durationMs ?? this.durationMs,
      errorMessage: errorMessage ?? this.errorMessage,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (triggerSource.present) {
      map['trigger_source'] = Variable<String>(triggerSource.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (pushedCount.present) {
      map['pushed_count'] = Variable<int>(pushedCount.value);
    }
    if (failedCount.present) {
      map['failed_count'] = Variable<int>(failedCount.value);
    }
    if (pulledSummary.present) {
      map['pulled_summary'] = Variable<String>(pulledSummary.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncActivityLogsCompanion(')
          ..write('id: $id, ')
          ..write('triggerSource: $triggerSource, ')
          ..write('status: $status, ')
          ..write('pushedCount: $pushedCount, ')
          ..write('failedCount: $failedCount, ')
          ..write('pulledSummary: $pulledSummary, ')
          ..write('durationMs: $durationMs, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProductsTable products = $ProductsTable(this);
  late final $ProductCategoriesTable productCategories =
      $ProductCategoriesTable(this);
  late final $VariantGroupsTable variantGroups = $VariantGroupsTable(this);
  late final $VariantGroupOptionsTable variantGroupOptions =
      $VariantGroupOptionsTable(this);
  late final $ProductItemsTable productItems = $ProductItemsTable(this);
  late final $ProductItemVariantGroupOptionsTable
  productItemVariantGroupOptions = $ProductItemVariantGroupOptionsTable(this);
  late final $InventoriesTable inventories = $InventoriesTable(this);
  late final $InventoryItemVariantGroupOptionsTable
  inventoryItemVariantGroupOptions = $InventoryItemVariantGroupOptionsTable(
    this,
  );
  late final $ModifierGroupsTable modifierGroups = $ModifierGroupsTable(this);
  late final $ProductModifierGroupsTable productModifierGroups =
      $ProductModifierGroupsTable(this);
  late final $ModifierOptionsTable modifierOptions = $ModifierOptionsTable(
    this,
  );
  late final $ProductPricesTable productPrices = $ProductPricesTable(this);
  late final $PaymentMethodsTable paymentMethods = $PaymentMethodsTable(this);
  late final $ShiftsTable shifts = $ShiftsTable(this);
  late final $ShiftCashLogsTable shiftCashLogs = $ShiftCashLogsTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $TransactionItemsTable transactionItems = $TransactionItemsTable(
    this,
  );
  late final $TransactionItemModifiersTable transactionItemModifiers =
      $TransactionItemModifiersTable(this);
  late final $TransactionPaymentsTable transactionPayments =
      $TransactionPaymentsTable(this);
  late final $PromosTable promos = $PromosTable(this);
  late final $TransactionPromosTable transactionPromos =
      $TransactionPromosTable(this);
  late final $EmployeesTable employees = $EmployeesTable(this);
  late final $CustomersTable customers = $CustomersTable(this);
  late final $HeldTransactionsTable heldTransactions = $HeldTransactionsTable(
    this,
  );
  late final $SyncOutboxTable syncOutbox = $SyncOutboxTable(this);
  late final $LocalStockReservationsTable localStockReservations =
      $LocalStockReservationsTable(this);
  late final $SyncStatesTable syncStates = $SyncStatesTable(this);
  late final $SyncActivityLogsTable syncActivityLogs = $SyncActivityLogsTable(
    this,
  );
  late final Index idxVariantGroupsProductId = Index(
    'idx_variant_groups_product_id',
    'CREATE INDEX idx_variant_groups_product_id ON variant_groups (product_id)',
  );
  late final Index idxProductModifierGroupsProductId = Index(
    'idx_product_modifier_groups_product_id',
    'CREATE INDEX idx_product_modifier_groups_product_id ON product_modifier_groups (product_id)',
  );
  late final Index idxProductPricesProductId = Index(
    'idx_product_prices_product_id',
    'CREATE INDEX idx_product_prices_product_id ON product_prices (product_id)',
  );
  late final Index idxProductPricesProductItemId = Index(
    'idx_product_prices_product_item_id',
    'CREATE INDEX idx_product_prices_product_item_id ON product_prices (product_item_id)',
  );
  late final Index idxProductPricesInventoryItemId = Index(
    'idx_product_prices_inventory_item_id',
    'CREATE INDEX idx_product_prices_inventory_item_id ON product_prices (inventory_item_id)',
  );
  late final Index idxInventoriesProductId = Index(
    'idx_inventories_product_id',
    'CREATE INDEX idx_inventories_product_id ON inventories (product_id)',
  );
  late final Index idxInventoriesProductItemId = Index(
    'idx_inventories_product_item_id',
    'CREATE INDEX idx_inventories_product_item_id ON inventories (product_item_id)',
  );
  late final Index idxSyncOutboxStatusSeq = Index(
    'idx_sync_outbox_status_seq',
    'CREATE INDEX idx_sync_outbox_status_seq ON sync_outbox (status, sequence)',
  );
  late final Index idxSyncOutboxEntity = Index(
    'idx_sync_outbox_entity',
    'CREATE INDEX idx_sync_outbox_entity ON sync_outbox (entity_id)',
  );
  late final Index idxLsrInventoryItem = Index(
    'idx_lsr_inventory_item',
    'CREATE INDEX idx_lsr_inventory_item ON local_stock_reservations (inventory_item_id)',
  );
  late final Index idxLsrOutboxKey = Index(
    'idx_lsr_outbox_key',
    'CREATE INDEX idx_lsr_outbox_key ON local_stock_reservations (outbox_key)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    products,
    productCategories,
    variantGroups,
    variantGroupOptions,
    productItems,
    productItemVariantGroupOptions,
    inventories,
    inventoryItemVariantGroupOptions,
    modifierGroups,
    productModifierGroups,
    modifierOptions,
    productPrices,
    paymentMethods,
    shifts,
    shiftCashLogs,
    transactions,
    transactionItems,
    transactionItemModifiers,
    transactionPayments,
    promos,
    transactionPromos,
    employees,
    customers,
    heldTransactions,
    syncOutbox,
    localStockReservations,
    syncStates,
    syncActivityLogs,
    idxVariantGroupsProductId,
    idxProductModifierGroupsProductId,
    idxProductPricesProductId,
    idxProductPricesProductItemId,
    idxProductPricesInventoryItemId,
    idxInventoriesProductId,
    idxInventoriesProductItemId,
    idxSyncOutboxStatusSeq,
    idxSyncOutboxEntity,
    idxLsrInventoryItem,
    idxLsrOutboxKey,
  ];
}

typedef $$ProductsTableCreateCompanionBuilder =
    ProductsCompanion Function({
      required String id,
      required String name,
      Value<String?> categoryId,
      Value<String?> sku,
      Value<String?> barcode,
      Value<double> price,
      Value<bool> isAvailable,
      Value<String> productType,
      Value<String> unit,
      Value<bool> hasVariants,
      Value<bool> hasModifiers,
      Value<bool> hasRecipe,
      Value<bool> trackInventory,
      Value<int> rowid,
    });
typedef $$ProductsTableUpdateCompanionBuilder =
    ProductsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> categoryId,
      Value<String?> sku,
      Value<String?> barcode,
      Value<double> price,
      Value<bool> isAvailable,
      Value<String> productType,
      Value<String> unit,
      Value<bool> hasVariants,
      Value<bool> hasModifiers,
      Value<bool> hasRecipe,
      Value<bool> trackInventory,
      Value<int> rowid,
    });

final class $$ProductsTableReferences
    extends BaseReferences<_$AppDatabase, $ProductsTable, Product> {
  $$ProductsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$VariantGroupsTable, List<VariantGroup>>
  _variantGroupsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.variantGroups,
    aliasName: 'products__id__variant_groups__product_id',
  );

  $$VariantGroupsTableProcessedTableManager get variantGroupsRefs {
    final manager = $$VariantGroupsTableTableManager(
      $_db,
      $_db.variantGroups,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_variantGroupsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ProductItemsTable, List<ProductItem>>
  _productItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.productItems,
    aliasName: 'products__id__product_items__product_id',
  );

  $$ProductItemsTableProcessedTableManager get productItemsRefs {
    final manager = $$ProductItemsTableTableManager(
      $_db,
      $_db.productItems,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_productItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$InventoriesTable, List<Inventory>>
  _inventoriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.inventories,
    aliasName: 'products__id__inventories__product_id',
  );

  $$InventoriesTableProcessedTableManager get inventoriesRefs {
    final manager = $$InventoriesTableTableManager(
      $_db,
      $_db.inventories,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_inventoriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $ProductModifierGroupsTable,
    List<ProductModifierGroup>
  >
  _productModifierGroupsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.productModifierGroups,
        aliasName: 'products__id__product_modifier_groups__product_id',
      );

  $$ProductModifierGroupsTableProcessedTableManager
  get productModifierGroupsRefs {
    final manager = $$ProductModifierGroupsTableTableManager(
      $_db,
      $_db.productModifierGroups,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _productModifierGroupsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ProductPricesTable, List<ProductPrice>>
  _productPricesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.productPrices,
    aliasName: 'products__id__product_prices__product_id',
  );

  $$ProductPricesTableProcessedTableManager get productPricesRefs {
    final manager = $$ProductPricesTableTableManager(
      $_db,
      $_db.productPrices,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_productPricesRefsTable($_db));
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
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAvailable => $composableBuilder(
    column: $table.isAvailable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productType => $composableBuilder(
    column: $table.productType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasVariants => $composableBuilder(
    column: $table.hasVariants,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasModifiers => $composableBuilder(
    column: $table.hasModifiers,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasRecipe => $composableBuilder(
    column: $table.hasRecipe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get trackInventory => $composableBuilder(
    column: $table.trackInventory,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> variantGroupsRefs(
    Expression<bool> Function($$VariantGroupsTableFilterComposer f) f,
  ) {
    final $$VariantGroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.variantGroups,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VariantGroupsTableFilterComposer(
            $db: $db,
            $table: $db.variantGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> productItemsRefs(
    Expression<bool> Function($$ProductItemsTableFilterComposer f) f,
  ) {
    final $$ProductItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableFilterComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> inventoriesRefs(
    Expression<bool> Function($$InventoriesTableFilterComposer f) f,
  ) {
    final $$InventoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.inventories,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InventoriesTableFilterComposer(
            $db: $db,
            $table: $db.inventories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> productModifierGroupsRefs(
    Expression<bool> Function($$ProductModifierGroupsTableFilterComposer f) f,
  ) {
    final $$ProductModifierGroupsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productModifierGroups,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductModifierGroupsTableFilterComposer(
                $db: $db,
                $table: $db.productModifierGroups,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> productPricesRefs(
    Expression<bool> Function($$ProductPricesTableFilterComposer f) f,
  ) {
    final $$ProductPricesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productPrices,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductPricesTableFilterComposer(
            $db: $db,
            $table: $db.productPrices,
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
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAvailable => $composableBuilder(
    column: $table.isAvailable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productType => $composableBuilder(
    column: $table.productType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasVariants => $composableBuilder(
    column: $table.hasVariants,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasModifiers => $composableBuilder(
    column: $table.hasModifiers,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasRecipe => $composableBuilder(
    column: $table.hasRecipe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get trackInventory => $composableBuilder(
    column: $table.trackInventory,
    builder: (column) => ColumnOrderings(column),
  );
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
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<double> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<bool> get isAvailable => $composableBuilder(
    column: $table.isAvailable,
    builder: (column) => column,
  );

  GeneratedColumn<String> get productType => $composableBuilder(
    column: $table.productType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<bool> get hasVariants => $composableBuilder(
    column: $table.hasVariants,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasModifiers => $composableBuilder(
    column: $table.hasModifiers,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasRecipe =>
      $composableBuilder(column: $table.hasRecipe, builder: (column) => column);

  GeneratedColumn<bool> get trackInventory => $composableBuilder(
    column: $table.trackInventory,
    builder: (column) => column,
  );

  Expression<T> variantGroupsRefs<T extends Object>(
    Expression<T> Function($$VariantGroupsTableAnnotationComposer a) f,
  ) {
    final $$VariantGroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.variantGroups,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VariantGroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.variantGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> productItemsRefs<T extends Object>(
    Expression<T> Function($$ProductItemsTableAnnotationComposer a) f,
  ) {
    final $$ProductItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> inventoriesRefs<T extends Object>(
    Expression<T> Function($$InventoriesTableAnnotationComposer a) f,
  ) {
    final $$InventoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.inventories,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InventoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.inventories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> productModifierGroupsRefs<T extends Object>(
    Expression<T> Function($$ProductModifierGroupsTableAnnotationComposer a) f,
  ) {
    final $$ProductModifierGroupsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productModifierGroups,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductModifierGroupsTableAnnotationComposer(
                $db: $db,
                $table: $db.productModifierGroups,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> productPricesRefs<T extends Object>(
    Expression<T> Function($$ProductPricesTableAnnotationComposer a) f,
  ) {
    final $$ProductPricesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productPrices,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductPricesTableAnnotationComposer(
            $db: $db,
            $table: $db.productPrices,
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
            bool variantGroupsRefs,
            bool productItemsRefs,
            bool inventoriesRefs,
            bool productModifierGroupsRefs,
            bool productPricesRefs,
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
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> sku = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<double> price = const Value.absent(),
                Value<bool> isAvailable = const Value.absent(),
                Value<String> productType = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<bool> hasVariants = const Value.absent(),
                Value<bool> hasModifiers = const Value.absent(),
                Value<bool> hasRecipe = const Value.absent(),
                Value<bool> trackInventory = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductsCompanion(
                id: id,
                name: name,
                categoryId: categoryId,
                sku: sku,
                barcode: barcode,
                price: price,
                isAvailable: isAvailable,
                productType: productType,
                unit: unit,
                hasVariants: hasVariants,
                hasModifiers: hasModifiers,
                hasRecipe: hasRecipe,
                trackInventory: trackInventory,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> categoryId = const Value.absent(),
                Value<String?> sku = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<double> price = const Value.absent(),
                Value<bool> isAvailable = const Value.absent(),
                Value<String> productType = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<bool> hasVariants = const Value.absent(),
                Value<bool> hasModifiers = const Value.absent(),
                Value<bool> hasRecipe = const Value.absent(),
                Value<bool> trackInventory = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductsCompanion.insert(
                id: id,
                name: name,
                categoryId: categoryId,
                sku: sku,
                barcode: barcode,
                price: price,
                isAvailable: isAvailable,
                productType: productType,
                unit: unit,
                hasVariants: hasVariants,
                hasModifiers: hasModifiers,
                hasRecipe: hasRecipe,
                trackInventory: trackInventory,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ProductsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                variantGroupsRefs = false,
                productItemsRefs = false,
                inventoriesRefs = false,
                productModifierGroupsRefs = false,
                productPricesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (variantGroupsRefs) db.variantGroups,
                    if (productItemsRefs) db.productItems,
                    if (inventoriesRefs) db.inventories,
                    if (productModifierGroupsRefs) db.productModifierGroups,
                    if (productPricesRefs) db.productPrices,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (variantGroupsRefs)
                        await $_getPrefetchedData<
                          Product,
                          $ProductsTable,
                          VariantGroup
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._variantGroupsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).variantGroupsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (productItemsRefs)
                        await $_getPrefetchedData<
                          Product,
                          $ProductsTable,
                          ProductItem
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._productItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).productItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (inventoriesRefs)
                        await $_getPrefetchedData<
                          Product,
                          $ProductsTable,
                          Inventory
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._inventoriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).inventoriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (productModifierGroupsRefs)
                        await $_getPrefetchedData<
                          Product,
                          $ProductsTable,
                          ProductModifierGroup
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._productModifierGroupsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).productModifierGroupsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (productPricesRefs)
                        await $_getPrefetchedData<
                          Product,
                          $ProductsTable,
                          ProductPrice
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._productPricesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).productPricesRefs,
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
        bool variantGroupsRefs,
        bool productItemsRefs,
        bool inventoriesRefs,
        bool productModifierGroupsRefs,
        bool productPricesRefs,
      })
    >;
typedef $$ProductCategoriesTableCreateCompanionBuilder =
    ProductCategoriesCompanion Function({
      required String id,
      required String name,
      Value<String?> parentId,
      Value<int> sortOrder,
      Value<int> rowid,
    });
typedef $$ProductCategoriesTableUpdateCompanionBuilder =
    ProductCategoriesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> parentId,
      Value<int> sortOrder,
      Value<int> rowid,
    });

class $$ProductCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $ProductCategoriesTable> {
  $$ProductCategoriesTableFilterComposer({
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

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProductCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductCategoriesTable> {
  $$ProductCategoriesTableOrderingComposer({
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

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProductCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductCategoriesTable> {
  $$ProductCategoriesTableAnnotationComposer({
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

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);
}

class $$ProductCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductCategoriesTable,
          ProductCategory,
          $$ProductCategoriesTableFilterComposer,
          $$ProductCategoriesTableOrderingComposer,
          $$ProductCategoriesTableAnnotationComposer,
          $$ProductCategoriesTableCreateCompanionBuilder,
          $$ProductCategoriesTableUpdateCompanionBuilder,
          (
            ProductCategory,
            BaseReferences<
              _$AppDatabase,
              $ProductCategoriesTable,
              ProductCategory
            >,
          ),
          ProductCategory,
          PrefetchHooks Function()
        > {
  $$ProductCategoriesTableTableManager(
    _$AppDatabase db,
    $ProductCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductCategoriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductCategoriesCompanion(
                id: id,
                name: name,
                parentId: parentId,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> parentId = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductCategoriesCompanion.insert(
                id: id,
                name: name,
                parentId: parentId,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProductCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductCategoriesTable,
      ProductCategory,
      $$ProductCategoriesTableFilterComposer,
      $$ProductCategoriesTableOrderingComposer,
      $$ProductCategoriesTableAnnotationComposer,
      $$ProductCategoriesTableCreateCompanionBuilder,
      $$ProductCategoriesTableUpdateCompanionBuilder,
      (
        ProductCategory,
        BaseReferences<_$AppDatabase, $ProductCategoriesTable, ProductCategory>,
      ),
      ProductCategory,
      PrefetchHooks Function()
    >;
typedef $$VariantGroupsTableCreateCompanionBuilder =
    VariantGroupsCompanion Function({
      required String id,
      required String productId,
      required String name,
      Value<int> rowid,
    });
typedef $$VariantGroupsTableUpdateCompanionBuilder =
    VariantGroupsCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<String> name,
      Value<int> rowid,
    });

final class $$VariantGroupsTableReferences
    extends BaseReferences<_$AppDatabase, $VariantGroupsTable, VariantGroup> {
  $$VariantGroupsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ProductsTable _productIdTable(_$AppDatabase db) =>
      db.products.createAlias('variant_groups__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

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

  static MultiTypedResultKey<
    $VariantGroupOptionsTable,
    List<VariantGroupOption>
  >
  _variantGroupOptionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.variantGroupOptions,
        aliasName:
            'variant_groups__id__variant_group_options__variant_group_id',
      );

  $$VariantGroupOptionsTableProcessedTableManager get variantGroupOptionsRefs {
    final manager = $$VariantGroupOptionsTableTableManager(
      $_db,
      $_db.variantGroupOptions,
    ).filter((f) => f.variantGroupId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _variantGroupOptionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$VariantGroupsTableFilterComposer
    extends Composer<_$AppDatabase, $VariantGroupsTable> {
  $$VariantGroupsTableFilterComposer({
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

  Expression<bool> variantGroupOptionsRefs(
    Expression<bool> Function($$VariantGroupOptionsTableFilterComposer f) f,
  ) {
    final $$VariantGroupOptionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.variantGroupOptions,
      getReferencedColumn: (t) => t.variantGroupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VariantGroupOptionsTableFilterComposer(
            $db: $db,
            $table: $db.variantGroupOptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$VariantGroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $VariantGroupsTable> {
  $$VariantGroupsTableOrderingComposer({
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

class $$VariantGroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VariantGroupsTable> {
  $$VariantGroupsTableAnnotationComposer({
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

  Expression<T> variantGroupOptionsRefs<T extends Object>(
    Expression<T> Function($$VariantGroupOptionsTableAnnotationComposer a) f,
  ) {
    final $$VariantGroupOptionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.variantGroupOptions,
          getReferencedColumn: (t) => t.variantGroupId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$VariantGroupOptionsTableAnnotationComposer(
                $db: $db,
                $table: $db.variantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$VariantGroupsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VariantGroupsTable,
          VariantGroup,
          $$VariantGroupsTableFilterComposer,
          $$VariantGroupsTableOrderingComposer,
          $$VariantGroupsTableAnnotationComposer,
          $$VariantGroupsTableCreateCompanionBuilder,
          $$VariantGroupsTableUpdateCompanionBuilder,
          (VariantGroup, $$VariantGroupsTableReferences),
          VariantGroup,
          PrefetchHooks Function({bool productId, bool variantGroupOptionsRefs})
        > {
  $$VariantGroupsTableTableManager(_$AppDatabase db, $VariantGroupsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VariantGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VariantGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VariantGroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VariantGroupsCompanion(
                id: id,
                productId: productId,
                name: name,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                required String name,
                Value<int> rowid = const Value.absent(),
              }) => VariantGroupsCompanion.insert(
                id: id,
                productId: productId,
                name: name,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$VariantGroupsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({productId = false, variantGroupOptionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (variantGroupOptionsRefs) db.variantGroupOptions,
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
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.productId,
                                    referencedTable:
                                        $$VariantGroupsTableReferences
                                            ._productIdTable(db),
                                    referencedColumn:
                                        $$VariantGroupsTableReferences
                                            ._productIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (variantGroupOptionsRefs)
                        await $_getPrefetchedData<
                          VariantGroup,
                          $VariantGroupsTable,
                          VariantGroupOption
                        >(
                          currentTable: table,
                          referencedTable: $$VariantGroupsTableReferences
                              ._variantGroupOptionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$VariantGroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).variantGroupOptionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.variantGroupId == item.id,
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

typedef $$VariantGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VariantGroupsTable,
      VariantGroup,
      $$VariantGroupsTableFilterComposer,
      $$VariantGroupsTableOrderingComposer,
      $$VariantGroupsTableAnnotationComposer,
      $$VariantGroupsTableCreateCompanionBuilder,
      $$VariantGroupsTableUpdateCompanionBuilder,
      (VariantGroup, $$VariantGroupsTableReferences),
      VariantGroup,
      PrefetchHooks Function({bool productId, bool variantGroupOptionsRefs})
    >;
typedef $$VariantGroupOptionsTableCreateCompanionBuilder =
    VariantGroupOptionsCompanion Function({
      required String id,
      required String variantGroupId,
      required String name,
      Value<int> rowid,
    });
typedef $$VariantGroupOptionsTableUpdateCompanionBuilder =
    VariantGroupOptionsCompanion Function({
      Value<String> id,
      Value<String> variantGroupId,
      Value<String> name,
      Value<int> rowid,
    });

final class $$VariantGroupOptionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $VariantGroupOptionsTable,
          VariantGroupOption
        > {
  $$VariantGroupOptionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $VariantGroupsTable _variantGroupIdTable(_$AppDatabase db) =>
      db.variantGroups.createAlias(
        'variant_group_options__variant_group_id__variant_groups__id',
      );

  $$VariantGroupsTableProcessedTableManager get variantGroupId {
    final $_column = $_itemColumn<String>('variant_group_id')!;

    final manager = $$VariantGroupsTableTableManager(
      $_db,
      $_db.variantGroups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_variantGroupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $ProductItemVariantGroupOptionsTable,
    List<ProductItemVariantGroupOption>
  >
  _productItemVariantGroupOptionsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.productItemVariantGroupOptions,
    aliasName:
        'variant_group_options__id__product_item_variant_group_options__variant_group_option_id',
  );

  $$ProductItemVariantGroupOptionsTableProcessedTableManager
  get productItemVariantGroupOptionsRefs {
    final manager =
        $$ProductItemVariantGroupOptionsTableTableManager(
          $_db,
          $_db.productItemVariantGroupOptions,
        ).filter(
          (f) =>
              f.variantGroupOptionId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _productItemVariantGroupOptionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $InventoryItemVariantGroupOptionsTable,
    List<InventoryItemVariantGroupOption>
  >
  _inventoryItemVariantGroupOptionsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.inventoryItemVariantGroupOptions,
    aliasName:
        'variant_group_options__id__inventory_item_variant_group_options__variant_group_option_id',
  );

  $$InventoryItemVariantGroupOptionsTableProcessedTableManager
  get inventoryItemVariantGroupOptionsRefs {
    final manager =
        $$InventoryItemVariantGroupOptionsTableTableManager(
          $_db,
          $_db.inventoryItemVariantGroupOptions,
        ).filter(
          (f) =>
              f.variantGroupOptionId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _inventoryItemVariantGroupOptionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$VariantGroupOptionsTableFilterComposer
    extends Composer<_$AppDatabase, $VariantGroupOptionsTable> {
  $$VariantGroupOptionsTableFilterComposer({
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

  $$VariantGroupsTableFilterComposer get variantGroupId {
    final $$VariantGroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.variantGroupId,
      referencedTable: $db.variantGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VariantGroupsTableFilterComposer(
            $db: $db,
            $table: $db.variantGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> productItemVariantGroupOptionsRefs(
    Expression<bool> Function(
      $$ProductItemVariantGroupOptionsTableFilterComposer f,
    )
    f,
  ) {
    final $$ProductItemVariantGroupOptionsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productItemVariantGroupOptions,
          getReferencedColumn: (t) => t.variantGroupOptionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductItemVariantGroupOptionsTableFilterComposer(
                $db: $db,
                $table: $db.productItemVariantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> inventoryItemVariantGroupOptionsRefs(
    Expression<bool> Function(
      $$InventoryItemVariantGroupOptionsTableFilterComposer f,
    )
    f,
  ) {
    final $$InventoryItemVariantGroupOptionsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryItemVariantGroupOptions,
          getReferencedColumn: (t) => t.variantGroupOptionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryItemVariantGroupOptionsTableFilterComposer(
                $db: $db,
                $table: $db.inventoryItemVariantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$VariantGroupOptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $VariantGroupOptionsTable> {
  $$VariantGroupOptionsTableOrderingComposer({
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

  $$VariantGroupsTableOrderingComposer get variantGroupId {
    final $$VariantGroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.variantGroupId,
      referencedTable: $db.variantGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VariantGroupsTableOrderingComposer(
            $db: $db,
            $table: $db.variantGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VariantGroupOptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VariantGroupOptionsTable> {
  $$VariantGroupOptionsTableAnnotationComposer({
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

  $$VariantGroupsTableAnnotationComposer get variantGroupId {
    final $$VariantGroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.variantGroupId,
      referencedTable: $db.variantGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VariantGroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.variantGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> productItemVariantGroupOptionsRefs<T extends Object>(
    Expression<T> Function(
      $$ProductItemVariantGroupOptionsTableAnnotationComposer a,
    )
    f,
  ) {
    final $$ProductItemVariantGroupOptionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productItemVariantGroupOptions,
          getReferencedColumn: (t) => t.variantGroupOptionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductItemVariantGroupOptionsTableAnnotationComposer(
                $db: $db,
                $table: $db.productItemVariantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> inventoryItemVariantGroupOptionsRefs<T extends Object>(
    Expression<T> Function(
      $$InventoryItemVariantGroupOptionsTableAnnotationComposer a,
    )
    f,
  ) {
    final $$InventoryItemVariantGroupOptionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryItemVariantGroupOptions,
          getReferencedColumn: (t) => t.variantGroupOptionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryItemVariantGroupOptionsTableAnnotationComposer(
                $db: $db,
                $table: $db.inventoryItemVariantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$VariantGroupOptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VariantGroupOptionsTable,
          VariantGroupOption,
          $$VariantGroupOptionsTableFilterComposer,
          $$VariantGroupOptionsTableOrderingComposer,
          $$VariantGroupOptionsTableAnnotationComposer,
          $$VariantGroupOptionsTableCreateCompanionBuilder,
          $$VariantGroupOptionsTableUpdateCompanionBuilder,
          (VariantGroupOption, $$VariantGroupOptionsTableReferences),
          VariantGroupOption,
          PrefetchHooks Function({
            bool variantGroupId,
            bool productItemVariantGroupOptionsRefs,
            bool inventoryItemVariantGroupOptionsRefs,
          })
        > {
  $$VariantGroupOptionsTableTableManager(
    _$AppDatabase db,
    $VariantGroupOptionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VariantGroupOptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VariantGroupOptionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$VariantGroupOptionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> variantGroupId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VariantGroupOptionsCompanion(
                id: id,
                variantGroupId: variantGroupId,
                name: name,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String variantGroupId,
                required String name,
                Value<int> rowid = const Value.absent(),
              }) => VariantGroupOptionsCompanion.insert(
                id: id,
                variantGroupId: variantGroupId,
                name: name,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$VariantGroupOptionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                variantGroupId = false,
                productItemVariantGroupOptionsRefs = false,
                inventoryItemVariantGroupOptionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (productItemVariantGroupOptionsRefs)
                      db.productItemVariantGroupOptions,
                    if (inventoryItemVariantGroupOptionsRefs)
                      db.inventoryItemVariantGroupOptions,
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
                        if (variantGroupId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.variantGroupId,
                                    referencedTable:
                                        $$VariantGroupOptionsTableReferences
                                            ._variantGroupIdTable(db),
                                    referencedColumn:
                                        $$VariantGroupOptionsTableReferences
                                            ._variantGroupIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (productItemVariantGroupOptionsRefs)
                        await $_getPrefetchedData<
                          VariantGroupOption,
                          $VariantGroupOptionsTable,
                          ProductItemVariantGroupOption
                        >(
                          currentTable: table,
                          referencedTable: $$VariantGroupOptionsTableReferences
                              ._productItemVariantGroupOptionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$VariantGroupOptionsTableReferences(
                                db,
                                table,
                                p0,
                              ).productItemVariantGroupOptionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.variantGroupOptionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (inventoryItemVariantGroupOptionsRefs)
                        await $_getPrefetchedData<
                          VariantGroupOption,
                          $VariantGroupOptionsTable,
                          InventoryItemVariantGroupOption
                        >(
                          currentTable: table,
                          referencedTable: $$VariantGroupOptionsTableReferences
                              ._inventoryItemVariantGroupOptionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$VariantGroupOptionsTableReferences(
                                db,
                                table,
                                p0,
                              ).inventoryItemVariantGroupOptionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.variantGroupOptionId == item.id,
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

typedef $$VariantGroupOptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VariantGroupOptionsTable,
      VariantGroupOption,
      $$VariantGroupOptionsTableFilterComposer,
      $$VariantGroupOptionsTableOrderingComposer,
      $$VariantGroupOptionsTableAnnotationComposer,
      $$VariantGroupOptionsTableCreateCompanionBuilder,
      $$VariantGroupOptionsTableUpdateCompanionBuilder,
      (VariantGroupOption, $$VariantGroupOptionsTableReferences),
      VariantGroupOption,
      PrefetchHooks Function({
        bool variantGroupId,
        bool productItemVariantGroupOptionsRefs,
        bool inventoryItemVariantGroupOptionsRefs,
      })
    >;
typedef $$ProductItemsTableCreateCompanionBuilder =
    ProductItemsCompanion Function({
      required String id,
      required String productId,
      required String name,
      Value<String?> variantCombination,
      Value<String?> sku,
      Value<String?> barcode,
      Value<bool> trackInventory,
      Value<bool> isActive,
      Value<String> unit,
      Value<int> rowid,
    });
typedef $$ProductItemsTableUpdateCompanionBuilder =
    ProductItemsCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<String> name,
      Value<String?> variantCombination,
      Value<String?> sku,
      Value<String?> barcode,
      Value<bool> trackInventory,
      Value<bool> isActive,
      Value<String> unit,
      Value<int> rowid,
    });

final class $$ProductItemsTableReferences
    extends BaseReferences<_$AppDatabase, $ProductItemsTable, ProductItem> {
  $$ProductItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProductsTable _productIdTable(_$AppDatabase db) =>
      db.products.createAlias('product_items__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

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

  static MultiTypedResultKey<
    $ProductItemVariantGroupOptionsTable,
    List<ProductItemVariantGroupOption>
  >
  _productItemVariantGroupOptionsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.productItemVariantGroupOptions,
    aliasName:
        'product_items__id__product_item_variant_group_options__product_item_id',
  );

  $$ProductItemVariantGroupOptionsTableProcessedTableManager
  get productItemVariantGroupOptionsRefs {
    final manager = $$ProductItemVariantGroupOptionsTableTableManager(
      $_db,
      $_db.productItemVariantGroupOptions,
    ).filter((f) => f.productItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _productItemVariantGroupOptionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$InventoriesTable, List<Inventory>>
  _inventoriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.inventories,
    aliasName: 'product_items__id__inventories__product_item_id',
  );

  $$InventoriesTableProcessedTableManager get inventoriesRefs {
    final manager = $$InventoriesTableTableManager(
      $_db,
      $_db.inventories,
    ).filter((f) => f.productItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_inventoriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ProductPricesTable, List<ProductPrice>>
  _productPricesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.productPrices,
    aliasName: 'product_items__id__product_prices__product_item_id',
  );

  $$ProductPricesTableProcessedTableManager get productPricesRefs {
    final manager = $$ProductPricesTableTableManager(
      $_db,
      $_db.productPrices,
    ).filter((f) => f.productItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_productPricesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ProductItemsTableFilterComposer
    extends Composer<_$AppDatabase, $ProductItemsTable> {
  $$ProductItemsTableFilterComposer({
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

  ColumnFilters<String> get variantCombination => $composableBuilder(
    column: $table.variantCombination,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get trackInventory => $composableBuilder(
    column: $table.trackInventory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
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

  Expression<bool> productItemVariantGroupOptionsRefs(
    Expression<bool> Function(
      $$ProductItemVariantGroupOptionsTableFilterComposer f,
    )
    f,
  ) {
    final $$ProductItemVariantGroupOptionsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productItemVariantGroupOptions,
          getReferencedColumn: (t) => t.productItemId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductItemVariantGroupOptionsTableFilterComposer(
                $db: $db,
                $table: $db.productItemVariantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> inventoriesRefs(
    Expression<bool> Function($$InventoriesTableFilterComposer f) f,
  ) {
    final $$InventoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.inventories,
      getReferencedColumn: (t) => t.productItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InventoriesTableFilterComposer(
            $db: $db,
            $table: $db.inventories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> productPricesRefs(
    Expression<bool> Function($$ProductPricesTableFilterComposer f) f,
  ) {
    final $$ProductPricesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productPrices,
      getReferencedColumn: (t) => t.productItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductPricesTableFilterComposer(
            $db: $db,
            $table: $db.productPrices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProductItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductItemsTable> {
  $$ProductItemsTableOrderingComposer({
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

  ColumnOrderings<String> get variantCombination => $composableBuilder(
    column: $table.variantCombination,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get trackInventory => $composableBuilder(
    column: $table.trackInventory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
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

class $$ProductItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductItemsTable> {
  $$ProductItemsTableAnnotationComposer({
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

  GeneratedColumn<String> get variantCombination => $composableBuilder(
    column: $table.variantCombination,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<bool> get trackInventory => $composableBuilder(
    column: $table.trackInventory,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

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

  Expression<T> productItemVariantGroupOptionsRefs<T extends Object>(
    Expression<T> Function(
      $$ProductItemVariantGroupOptionsTableAnnotationComposer a,
    )
    f,
  ) {
    final $$ProductItemVariantGroupOptionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productItemVariantGroupOptions,
          getReferencedColumn: (t) => t.productItemId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductItemVariantGroupOptionsTableAnnotationComposer(
                $db: $db,
                $table: $db.productItemVariantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> inventoriesRefs<T extends Object>(
    Expression<T> Function($$InventoriesTableAnnotationComposer a) f,
  ) {
    final $$InventoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.inventories,
      getReferencedColumn: (t) => t.productItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InventoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.inventories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> productPricesRefs<T extends Object>(
    Expression<T> Function($$ProductPricesTableAnnotationComposer a) f,
  ) {
    final $$ProductPricesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productPrices,
      getReferencedColumn: (t) => t.productItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductPricesTableAnnotationComposer(
            $db: $db,
            $table: $db.productPrices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProductItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductItemsTable,
          ProductItem,
          $$ProductItemsTableFilterComposer,
          $$ProductItemsTableOrderingComposer,
          $$ProductItemsTableAnnotationComposer,
          $$ProductItemsTableCreateCompanionBuilder,
          $$ProductItemsTableUpdateCompanionBuilder,
          (ProductItem, $$ProductItemsTableReferences),
          ProductItem,
          PrefetchHooks Function({
            bool productId,
            bool productItemVariantGroupOptionsRefs,
            bool inventoriesRefs,
            bool productPricesRefs,
          })
        > {
  $$ProductItemsTableTableManager(_$AppDatabase db, $ProductItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> variantCombination = const Value.absent(),
                Value<String?> sku = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<bool> trackInventory = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductItemsCompanion(
                id: id,
                productId: productId,
                name: name,
                variantCombination: variantCombination,
                sku: sku,
                barcode: barcode,
                trackInventory: trackInventory,
                isActive: isActive,
                unit: unit,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                required String name,
                Value<String?> variantCombination = const Value.absent(),
                Value<String?> sku = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<bool> trackInventory = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductItemsCompanion.insert(
                id: id,
                productId: productId,
                name: name,
                variantCombination: variantCombination,
                sku: sku,
                barcode: barcode,
                trackInventory: trackInventory,
                isActive: isActive,
                unit: unit,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ProductItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                productId = false,
                productItemVariantGroupOptionsRefs = false,
                inventoriesRefs = false,
                productPricesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (productItemVariantGroupOptionsRefs)
                      db.productItemVariantGroupOptions,
                    if (inventoriesRefs) db.inventories,
                    if (productPricesRefs) db.productPrices,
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
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.productId,
                                    referencedTable:
                                        $$ProductItemsTableReferences
                                            ._productIdTable(db),
                                    referencedColumn:
                                        $$ProductItemsTableReferences
                                            ._productIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (productItemVariantGroupOptionsRefs)
                        await $_getPrefetchedData<
                          ProductItem,
                          $ProductItemsTable,
                          ProductItemVariantGroupOption
                        >(
                          currentTable: table,
                          referencedTable: $$ProductItemsTableReferences
                              ._productItemVariantGroupOptionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).productItemVariantGroupOptionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productItemId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (inventoriesRefs)
                        await $_getPrefetchedData<
                          ProductItem,
                          $ProductItemsTable,
                          Inventory
                        >(
                          currentTable: table,
                          referencedTable: $$ProductItemsTableReferences
                              ._inventoriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).inventoriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productItemId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (productPricesRefs)
                        await $_getPrefetchedData<
                          ProductItem,
                          $ProductItemsTable,
                          ProductPrice
                        >(
                          currentTable: table,
                          referencedTable: $$ProductItemsTableReferences
                              ._productPricesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).productPricesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productItemId == item.id,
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

typedef $$ProductItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductItemsTable,
      ProductItem,
      $$ProductItemsTableFilterComposer,
      $$ProductItemsTableOrderingComposer,
      $$ProductItemsTableAnnotationComposer,
      $$ProductItemsTableCreateCompanionBuilder,
      $$ProductItemsTableUpdateCompanionBuilder,
      (ProductItem, $$ProductItemsTableReferences),
      ProductItem,
      PrefetchHooks Function({
        bool productId,
        bool productItemVariantGroupOptionsRefs,
        bool inventoriesRefs,
        bool productPricesRefs,
      })
    >;
typedef $$ProductItemVariantGroupOptionsTableCreateCompanionBuilder =
    ProductItemVariantGroupOptionsCompanion Function({
      required String productItemId,
      required String variantGroupOptionId,
      Value<int> rowid,
    });
typedef $$ProductItemVariantGroupOptionsTableUpdateCompanionBuilder =
    ProductItemVariantGroupOptionsCompanion Function({
      Value<String> productItemId,
      Value<String> variantGroupOptionId,
      Value<int> rowid,
    });

final class $$ProductItemVariantGroupOptionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ProductItemVariantGroupOptionsTable,
          ProductItemVariantGroupOption
        > {
  $$ProductItemVariantGroupOptionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ProductItemsTable _productItemIdTable(
    _$AppDatabase db,
  ) => db.productItems.createAlias(
    'product_item_variant_group_options__product_item_id__product_items__id',
  );

  $$ProductItemsTableProcessedTableManager get productItemId {
    final $_column = $_itemColumn<String>('product_item_id')!;

    final manager = $$ProductItemsTableTableManager(
      $_db,
      $_db.productItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $VariantGroupOptionsTable _variantGroupOptionIdTable(
    _$AppDatabase db,
  ) => db.variantGroupOptions.createAlias(
    'product_item_variant_group_options__variant_group_option_id__variant_group_options__id',
  );

  $$VariantGroupOptionsTableProcessedTableManager get variantGroupOptionId {
    final $_column = $_itemColumn<String>('variant_group_option_id')!;

    final manager = $$VariantGroupOptionsTableTableManager(
      $_db,
      $_db.variantGroupOptions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(
      _variantGroupOptionIdTable($_db),
    );
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ProductItemVariantGroupOptionsTableFilterComposer
    extends Composer<_$AppDatabase, $ProductItemVariantGroupOptionsTable> {
  $$ProductItemVariantGroupOptionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ProductItemsTableFilterComposer get productItemId {
    final $$ProductItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productItemId,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableFilterComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$VariantGroupOptionsTableFilterComposer get variantGroupOptionId {
    final $$VariantGroupOptionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.variantGroupOptionId,
      referencedTable: $db.variantGroupOptions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VariantGroupOptionsTableFilterComposer(
            $db: $db,
            $table: $db.variantGroupOptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductItemVariantGroupOptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductItemVariantGroupOptionsTable> {
  $$ProductItemVariantGroupOptionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ProductItemsTableOrderingComposer get productItemId {
    final $$ProductItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productItemId,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableOrderingComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$VariantGroupOptionsTableOrderingComposer get variantGroupOptionId {
    final $$VariantGroupOptionsTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.variantGroupOptionId,
          referencedTable: $db.variantGroupOptions,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$VariantGroupOptionsTableOrderingComposer(
                $db: $db,
                $table: $db.variantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$ProductItemVariantGroupOptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductItemVariantGroupOptionsTable> {
  $$ProductItemVariantGroupOptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ProductItemsTableAnnotationComposer get productItemId {
    final $$ProductItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productItemId,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$VariantGroupOptionsTableAnnotationComposer get variantGroupOptionId {
    final $$VariantGroupOptionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.variantGroupOptionId,
          referencedTable: $db.variantGroupOptions,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$VariantGroupOptionsTableAnnotationComposer(
                $db: $db,
                $table: $db.variantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$ProductItemVariantGroupOptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductItemVariantGroupOptionsTable,
          ProductItemVariantGroupOption,
          $$ProductItemVariantGroupOptionsTableFilterComposer,
          $$ProductItemVariantGroupOptionsTableOrderingComposer,
          $$ProductItemVariantGroupOptionsTableAnnotationComposer,
          $$ProductItemVariantGroupOptionsTableCreateCompanionBuilder,
          $$ProductItemVariantGroupOptionsTableUpdateCompanionBuilder,
          (
            ProductItemVariantGroupOption,
            $$ProductItemVariantGroupOptionsTableReferences,
          ),
          ProductItemVariantGroupOption,
          PrefetchHooks Function({
            bool productItemId,
            bool variantGroupOptionId,
          })
        > {
  $$ProductItemVariantGroupOptionsTableTableManager(
    _$AppDatabase db,
    $ProductItemVariantGroupOptionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductItemVariantGroupOptionsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ProductItemVariantGroupOptionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ProductItemVariantGroupOptionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> productItemId = const Value.absent(),
                Value<String> variantGroupOptionId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductItemVariantGroupOptionsCompanion(
                productItemId: productItemId,
                variantGroupOptionId: variantGroupOptionId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String productItemId,
                required String variantGroupOptionId,
                Value<int> rowid = const Value.absent(),
              }) => ProductItemVariantGroupOptionsCompanion.insert(
                productItemId: productItemId,
                variantGroupOptionId: variantGroupOptionId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ProductItemVariantGroupOptionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productItemId = false, variantGroupOptionId = false}) {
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
                    if (productItemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.productItemId,
                                referencedTable:
                                    $$ProductItemVariantGroupOptionsTableReferences
                                        ._productItemIdTable(db),
                                referencedColumn:
                                    $$ProductItemVariantGroupOptionsTableReferences
                                        ._productItemIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (variantGroupOptionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.variantGroupOptionId,
                                referencedTable:
                                    $$ProductItemVariantGroupOptionsTableReferences
                                        ._variantGroupOptionIdTable(db),
                                referencedColumn:
                                    $$ProductItemVariantGroupOptionsTableReferences
                                        ._variantGroupOptionIdTable(db)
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

typedef $$ProductItemVariantGroupOptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductItemVariantGroupOptionsTable,
      ProductItemVariantGroupOption,
      $$ProductItemVariantGroupOptionsTableFilterComposer,
      $$ProductItemVariantGroupOptionsTableOrderingComposer,
      $$ProductItemVariantGroupOptionsTableAnnotationComposer,
      $$ProductItemVariantGroupOptionsTableCreateCompanionBuilder,
      $$ProductItemVariantGroupOptionsTableUpdateCompanionBuilder,
      (
        ProductItemVariantGroupOption,
        $$ProductItemVariantGroupOptionsTableReferences,
      ),
      ProductItemVariantGroupOption,
      PrefetchHooks Function({bool productItemId, bool variantGroupOptionId})
    >;
typedef $$InventoriesTableCreateCompanionBuilder =
    InventoriesCompanion Function({
      required String id,
      required String productId,
      Value<String?> productItemId,
      required String name,
      Value<String?> sku,
      Value<String?> barcode,
      Value<bool> trackInventory,
      Value<bool> isActive,
      Value<double> stock,
      Value<String> unit,
      Value<int> rowid,
    });
typedef $$InventoriesTableUpdateCompanionBuilder =
    InventoriesCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<String?> productItemId,
      Value<String> name,
      Value<String?> sku,
      Value<String?> barcode,
      Value<bool> trackInventory,
      Value<bool> isActive,
      Value<double> stock,
      Value<String> unit,
      Value<int> rowid,
    });

final class $$InventoriesTableReferences
    extends BaseReferences<_$AppDatabase, $InventoriesTable, Inventory> {
  $$InventoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProductsTable _productIdTable(_$AppDatabase db) =>
      db.products.createAlias('inventories__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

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

  static $ProductItemsTable _productItemIdTable(_$AppDatabase db) => db
      .productItems
      .createAlias('inventories__product_item_id__product_items__id');

  $$ProductItemsTableProcessedTableManager? get productItemId {
    final $_column = $_itemColumn<String>('product_item_id');
    if ($_column == null) return null;
    final manager = $$ProductItemsTableTableManager(
      $_db,
      $_db.productItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $InventoryItemVariantGroupOptionsTable,
    List<InventoryItemVariantGroupOption>
  >
  _inventoryItemVariantGroupOptionsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.inventoryItemVariantGroupOptions,
    aliasName:
        'inventories__id__inventory_item_variant_group_options__inventory_item_id',
  );

  $$InventoryItemVariantGroupOptionsTableProcessedTableManager
  get inventoryItemVariantGroupOptionsRefs {
    final manager =
        $$InventoryItemVariantGroupOptionsTableTableManager(
          $_db,
          $_db.inventoryItemVariantGroupOptions,
        ).filter(
          (f) => f.inventoryItemId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _inventoryItemVariantGroupOptionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ProductPricesTable, List<ProductPrice>>
  _productPricesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.productPrices,
    aliasName: 'inventories__id__product_prices__inventory_item_id',
  );

  $$ProductPricesTableProcessedTableManager get productPricesRefs {
    final manager = $$ProductPricesTableTableManager($_db, $_db.productPrices)
        .filter(
          (f) => f.inventoryItemId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(_productPricesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$InventoriesTableFilterComposer
    extends Composer<_$AppDatabase, $InventoriesTable> {
  $$InventoriesTableFilterComposer({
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

  ColumnFilters<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get trackInventory => $composableBuilder(
    column: $table.trackInventory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stock => $composableBuilder(
    column: $table.stock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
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

  $$ProductItemsTableFilterComposer get productItemId {
    final $$ProductItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productItemId,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableFilterComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> inventoryItemVariantGroupOptionsRefs(
    Expression<bool> Function(
      $$InventoryItemVariantGroupOptionsTableFilterComposer f,
    )
    f,
  ) {
    final $$InventoryItemVariantGroupOptionsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryItemVariantGroupOptions,
          getReferencedColumn: (t) => t.inventoryItemId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryItemVariantGroupOptionsTableFilterComposer(
                $db: $db,
                $table: $db.inventoryItemVariantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> productPricesRefs(
    Expression<bool> Function($$ProductPricesTableFilterComposer f) f,
  ) {
    final $$ProductPricesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productPrices,
      getReferencedColumn: (t) => t.inventoryItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductPricesTableFilterComposer(
            $db: $db,
            $table: $db.productPrices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$InventoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $InventoriesTable> {
  $$InventoriesTableOrderingComposer({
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

  ColumnOrderings<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get trackInventory => $composableBuilder(
    column: $table.trackInventory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stock => $composableBuilder(
    column: $table.stock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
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

  $$ProductItemsTableOrderingComposer get productItemId {
    final $$ProductItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productItemId,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableOrderingComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InventoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $InventoriesTable> {
  $$InventoriesTableAnnotationComposer({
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

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<bool> get trackInventory => $composableBuilder(
    column: $table.trackInventory,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<double> get stock =>
      $composableBuilder(column: $table.stock, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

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

  $$ProductItemsTableAnnotationComposer get productItemId {
    final $$ProductItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productItemId,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> inventoryItemVariantGroupOptionsRefs<T extends Object>(
    Expression<T> Function(
      $$InventoryItemVariantGroupOptionsTableAnnotationComposer a,
    )
    f,
  ) {
    final $$InventoryItemVariantGroupOptionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryItemVariantGroupOptions,
          getReferencedColumn: (t) => t.inventoryItemId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryItemVariantGroupOptionsTableAnnotationComposer(
                $db: $db,
                $table: $db.inventoryItemVariantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> productPricesRefs<T extends Object>(
    Expression<T> Function($$ProductPricesTableAnnotationComposer a) f,
  ) {
    final $$ProductPricesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productPrices,
      getReferencedColumn: (t) => t.inventoryItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductPricesTableAnnotationComposer(
            $db: $db,
            $table: $db.productPrices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$InventoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InventoriesTable,
          Inventory,
          $$InventoriesTableFilterComposer,
          $$InventoriesTableOrderingComposer,
          $$InventoriesTableAnnotationComposer,
          $$InventoriesTableCreateCompanionBuilder,
          $$InventoriesTableUpdateCompanionBuilder,
          (Inventory, $$InventoriesTableReferences),
          Inventory,
          PrefetchHooks Function({
            bool productId,
            bool productItemId,
            bool inventoryItemVariantGroupOptionsRefs,
            bool productPricesRefs,
          })
        > {
  $$InventoriesTableTableManager(_$AppDatabase db, $InventoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InventoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InventoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String?> productItemId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> sku = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<bool> trackInventory = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<double> stock = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoriesCompanion(
                id: id,
                productId: productId,
                productItemId: productItemId,
                name: name,
                sku: sku,
                barcode: barcode,
                trackInventory: trackInventory,
                isActive: isActive,
                stock: stock,
                unit: unit,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                Value<String?> productItemId = const Value.absent(),
                required String name,
                Value<String?> sku = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<bool> trackInventory = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<double> stock = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoriesCompanion.insert(
                id: id,
                productId: productId,
                productItemId: productItemId,
                name: name,
                sku: sku,
                barcode: barcode,
                trackInventory: trackInventory,
                isActive: isActive,
                stock: stock,
                unit: unit,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$InventoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                productId = false,
                productItemId = false,
                inventoryItemVariantGroupOptionsRefs = false,
                productPricesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (inventoryItemVariantGroupOptionsRefs)
                      db.inventoryItemVariantGroupOptions,
                    if (productPricesRefs) db.productPrices,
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
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.productId,
                                    referencedTable:
                                        $$InventoriesTableReferences
                                            ._productIdTable(db),
                                    referencedColumn:
                                        $$InventoriesTableReferences
                                            ._productIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (productItemId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.productItemId,
                                    referencedTable:
                                        $$InventoriesTableReferences
                                            ._productItemIdTable(db),
                                    referencedColumn:
                                        $$InventoriesTableReferences
                                            ._productItemIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (inventoryItemVariantGroupOptionsRefs)
                        await $_getPrefetchedData<
                          Inventory,
                          $InventoriesTable,
                          InventoryItemVariantGroupOption
                        >(
                          currentTable: table,
                          referencedTable: $$InventoriesTableReferences
                              ._inventoryItemVariantGroupOptionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$InventoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).inventoryItemVariantGroupOptionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.inventoryItemId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (productPricesRefs)
                        await $_getPrefetchedData<
                          Inventory,
                          $InventoriesTable,
                          ProductPrice
                        >(
                          currentTable: table,
                          referencedTable: $$InventoriesTableReferences
                              ._productPricesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$InventoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).productPricesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.inventoryItemId == item.id,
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

typedef $$InventoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InventoriesTable,
      Inventory,
      $$InventoriesTableFilterComposer,
      $$InventoriesTableOrderingComposer,
      $$InventoriesTableAnnotationComposer,
      $$InventoriesTableCreateCompanionBuilder,
      $$InventoriesTableUpdateCompanionBuilder,
      (Inventory, $$InventoriesTableReferences),
      Inventory,
      PrefetchHooks Function({
        bool productId,
        bool productItemId,
        bool inventoryItemVariantGroupOptionsRefs,
        bool productPricesRefs,
      })
    >;
typedef $$InventoryItemVariantGroupOptionsTableCreateCompanionBuilder =
    InventoryItemVariantGroupOptionsCompanion Function({
      required String inventoryItemId,
      required String variantGroupOptionId,
      Value<int> rowid,
    });
typedef $$InventoryItemVariantGroupOptionsTableUpdateCompanionBuilder =
    InventoryItemVariantGroupOptionsCompanion Function({
      Value<String> inventoryItemId,
      Value<String> variantGroupOptionId,
      Value<int> rowid,
    });

final class $$InventoryItemVariantGroupOptionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $InventoryItemVariantGroupOptionsTable,
          InventoryItemVariantGroupOption
        > {
  $$InventoryItemVariantGroupOptionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $InventoriesTable _inventoryItemIdTable(
    _$AppDatabase db,
  ) => db.inventories.createAlias(
    'inventory_item_variant_group_options__inventory_item_id__inventories__id',
  );

  $$InventoriesTableProcessedTableManager get inventoryItemId {
    final $_column = $_itemColumn<String>('inventory_item_id')!;

    final manager = $$InventoriesTableTableManager(
      $_db,
      $_db.inventories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_inventoryItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $VariantGroupOptionsTable _variantGroupOptionIdTable(
    _$AppDatabase db,
  ) => db.variantGroupOptions.createAlias(
    'inventory_item_variant_group_options__variant_group_option_id__variant_group_options__id',
  );

  $$VariantGroupOptionsTableProcessedTableManager get variantGroupOptionId {
    final $_column = $_itemColumn<String>('variant_group_option_id')!;

    final manager = $$VariantGroupOptionsTableTableManager(
      $_db,
      $_db.variantGroupOptions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(
      _variantGroupOptionIdTable($_db),
    );
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$InventoryItemVariantGroupOptionsTableFilterComposer
    extends Composer<_$AppDatabase, $InventoryItemVariantGroupOptionsTable> {
  $$InventoryItemVariantGroupOptionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$InventoriesTableFilterComposer get inventoryItemId {
    final $$InventoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inventoryItemId,
      referencedTable: $db.inventories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InventoriesTableFilterComposer(
            $db: $db,
            $table: $db.inventories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$VariantGroupOptionsTableFilterComposer get variantGroupOptionId {
    final $$VariantGroupOptionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.variantGroupOptionId,
      referencedTable: $db.variantGroupOptions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VariantGroupOptionsTableFilterComposer(
            $db: $db,
            $table: $db.variantGroupOptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InventoryItemVariantGroupOptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $InventoryItemVariantGroupOptionsTable> {
  $$InventoryItemVariantGroupOptionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$InventoriesTableOrderingComposer get inventoryItemId {
    final $$InventoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inventoryItemId,
      referencedTable: $db.inventories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InventoriesTableOrderingComposer(
            $db: $db,
            $table: $db.inventories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$VariantGroupOptionsTableOrderingComposer get variantGroupOptionId {
    final $$VariantGroupOptionsTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.variantGroupOptionId,
          referencedTable: $db.variantGroupOptions,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$VariantGroupOptionsTableOrderingComposer(
                $db: $db,
                $table: $db.variantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$InventoryItemVariantGroupOptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InventoryItemVariantGroupOptionsTable> {
  $$InventoryItemVariantGroupOptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$InventoriesTableAnnotationComposer get inventoryItemId {
    final $$InventoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inventoryItemId,
      referencedTable: $db.inventories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InventoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.inventories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$VariantGroupOptionsTableAnnotationComposer get variantGroupOptionId {
    final $$VariantGroupOptionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.variantGroupOptionId,
          referencedTable: $db.variantGroupOptions,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$VariantGroupOptionsTableAnnotationComposer(
                $db: $db,
                $table: $db.variantGroupOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$InventoryItemVariantGroupOptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InventoryItemVariantGroupOptionsTable,
          InventoryItemVariantGroupOption,
          $$InventoryItemVariantGroupOptionsTableFilterComposer,
          $$InventoryItemVariantGroupOptionsTableOrderingComposer,
          $$InventoryItemVariantGroupOptionsTableAnnotationComposer,
          $$InventoryItemVariantGroupOptionsTableCreateCompanionBuilder,
          $$InventoryItemVariantGroupOptionsTableUpdateCompanionBuilder,
          (
            InventoryItemVariantGroupOption,
            $$InventoryItemVariantGroupOptionsTableReferences,
          ),
          InventoryItemVariantGroupOption,
          PrefetchHooks Function({
            bool inventoryItemId,
            bool variantGroupOptionId,
          })
        > {
  $$InventoryItemVariantGroupOptionsTableTableManager(
    _$AppDatabase db,
    $InventoryItemVariantGroupOptionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventoryItemVariantGroupOptionsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$InventoryItemVariantGroupOptionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$InventoryItemVariantGroupOptionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> inventoryItemId = const Value.absent(),
                Value<String> variantGroupOptionId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoryItemVariantGroupOptionsCompanion(
                inventoryItemId: inventoryItemId,
                variantGroupOptionId: variantGroupOptionId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String inventoryItemId,
                required String variantGroupOptionId,
                Value<int> rowid = const Value.absent(),
              }) => InventoryItemVariantGroupOptionsCompanion.insert(
                inventoryItemId: inventoryItemId,
                variantGroupOptionId: variantGroupOptionId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$InventoryItemVariantGroupOptionsTableReferences(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({inventoryItemId = false, variantGroupOptionId = false}) {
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
                    if (inventoryItemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.inventoryItemId,
                                referencedTable:
                                    $$InventoryItemVariantGroupOptionsTableReferences
                                        ._inventoryItemIdTable(db),
                                referencedColumn:
                                    $$InventoryItemVariantGroupOptionsTableReferences
                                        ._inventoryItemIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (variantGroupOptionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.variantGroupOptionId,
                                referencedTable:
                                    $$InventoryItemVariantGroupOptionsTableReferences
                                        ._variantGroupOptionIdTable(db),
                                referencedColumn:
                                    $$InventoryItemVariantGroupOptionsTableReferences
                                        ._variantGroupOptionIdTable(db)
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

typedef $$InventoryItemVariantGroupOptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InventoryItemVariantGroupOptionsTable,
      InventoryItemVariantGroupOption,
      $$InventoryItemVariantGroupOptionsTableFilterComposer,
      $$InventoryItemVariantGroupOptionsTableOrderingComposer,
      $$InventoryItemVariantGroupOptionsTableAnnotationComposer,
      $$InventoryItemVariantGroupOptionsTableCreateCompanionBuilder,
      $$InventoryItemVariantGroupOptionsTableUpdateCompanionBuilder,
      (
        InventoryItemVariantGroupOption,
        $$InventoryItemVariantGroupOptionsTableReferences,
      ),
      InventoryItemVariantGroupOption,
      PrefetchHooks Function({bool inventoryItemId, bool variantGroupOptionId})
    >;
typedef $$ModifierGroupsTableCreateCompanionBuilder =
    ModifierGroupsCompanion Function({
      required String id,
      required String name,
      Value<String?> type,
      Value<int> minSelected,
      Value<int> maxSelected,
      Value<int> rowid,
    });
typedef $$ModifierGroupsTableUpdateCompanionBuilder =
    ModifierGroupsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> type,
      Value<int> minSelected,
      Value<int> maxSelected,
      Value<int> rowid,
    });

final class $$ModifierGroupsTableReferences
    extends BaseReferences<_$AppDatabase, $ModifierGroupsTable, ModifierGroup> {
  $$ModifierGroupsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<
    $ProductModifierGroupsTable,
    List<ProductModifierGroup>
  >
  _productModifierGroupsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.productModifierGroups,
        aliasName:
            'modifier_groups__id__product_modifier_groups__modifier_group_id',
      );

  $$ProductModifierGroupsTableProcessedTableManager
  get productModifierGroupsRefs {
    final manager =
        $$ProductModifierGroupsTableTableManager(
          $_db,
          $_db.productModifierGroups,
        ).filter(
          (f) => f.modifierGroupId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _productModifierGroupsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ModifierOptionsTable, List<ModifierOption>>
  _modifierOptionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.modifierOptions,
    aliasName: 'modifier_groups__id__modifier_options__modifier_group_id',
  );

  $$ModifierOptionsTableProcessedTableManager get modifierOptionsRefs {
    final manager =
        $$ModifierOptionsTableTableManager($_db, $_db.modifierOptions).filter(
          (f) => f.modifierGroupId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _modifierOptionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ModifierGroupsTableFilterComposer
    extends Composer<_$AppDatabase, $ModifierGroupsTable> {
  $$ModifierGroupsTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minSelected => $composableBuilder(
    column: $table.minSelected,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxSelected => $composableBuilder(
    column: $table.maxSelected,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> productModifierGroupsRefs(
    Expression<bool> Function($$ProductModifierGroupsTableFilterComposer f) f,
  ) {
    final $$ProductModifierGroupsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productModifierGroups,
          getReferencedColumn: (t) => t.modifierGroupId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductModifierGroupsTableFilterComposer(
                $db: $db,
                $table: $db.productModifierGroups,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> modifierOptionsRefs(
    Expression<bool> Function($$ModifierOptionsTableFilterComposer f) f,
  ) {
    final $$ModifierOptionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.modifierOptions,
      getReferencedColumn: (t) => t.modifierGroupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModifierOptionsTableFilterComposer(
            $db: $db,
            $table: $db.modifierOptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ModifierGroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $ModifierGroupsTable> {
  $$ModifierGroupsTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minSelected => $composableBuilder(
    column: $table.minSelected,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxSelected => $composableBuilder(
    column: $table.maxSelected,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ModifierGroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ModifierGroupsTable> {
  $$ModifierGroupsTableAnnotationComposer({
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

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get minSelected => $composableBuilder(
    column: $table.minSelected,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxSelected => $composableBuilder(
    column: $table.maxSelected,
    builder: (column) => column,
  );

  Expression<T> productModifierGroupsRefs<T extends Object>(
    Expression<T> Function($$ProductModifierGroupsTableAnnotationComposer a) f,
  ) {
    final $$ProductModifierGroupsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productModifierGroups,
          getReferencedColumn: (t) => t.modifierGroupId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductModifierGroupsTableAnnotationComposer(
                $db: $db,
                $table: $db.productModifierGroups,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> modifierOptionsRefs<T extends Object>(
    Expression<T> Function($$ModifierOptionsTableAnnotationComposer a) f,
  ) {
    final $$ModifierOptionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.modifierOptions,
      getReferencedColumn: (t) => t.modifierGroupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModifierOptionsTableAnnotationComposer(
            $db: $db,
            $table: $db.modifierOptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ModifierGroupsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ModifierGroupsTable,
          ModifierGroup,
          $$ModifierGroupsTableFilterComposer,
          $$ModifierGroupsTableOrderingComposer,
          $$ModifierGroupsTableAnnotationComposer,
          $$ModifierGroupsTableCreateCompanionBuilder,
          $$ModifierGroupsTableUpdateCompanionBuilder,
          (ModifierGroup, $$ModifierGroupsTableReferences),
          ModifierGroup,
          PrefetchHooks Function({
            bool productModifierGroupsRefs,
            bool modifierOptionsRefs,
          })
        > {
  $$ModifierGroupsTableTableManager(
    _$AppDatabase db,
    $ModifierGroupsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ModifierGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ModifierGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ModifierGroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> type = const Value.absent(),
                Value<int> minSelected = const Value.absent(),
                Value<int> maxSelected = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModifierGroupsCompanion(
                id: id,
                name: name,
                type: type,
                minSelected: minSelected,
                maxSelected: maxSelected,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> type = const Value.absent(),
                Value<int> minSelected = const Value.absent(),
                Value<int> maxSelected = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModifierGroupsCompanion.insert(
                id: id,
                name: name,
                type: type,
                minSelected: minSelected,
                maxSelected: maxSelected,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ModifierGroupsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                productModifierGroupsRefs = false,
                modifierOptionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (productModifierGroupsRefs) db.productModifierGroups,
                    if (modifierOptionsRefs) db.modifierOptions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (productModifierGroupsRefs)
                        await $_getPrefetchedData<
                          ModifierGroup,
                          $ModifierGroupsTable,
                          ProductModifierGroup
                        >(
                          currentTable: table,
                          referencedTable: $$ModifierGroupsTableReferences
                              ._productModifierGroupsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ModifierGroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).productModifierGroupsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.modifierGroupId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (modifierOptionsRefs)
                        await $_getPrefetchedData<
                          ModifierGroup,
                          $ModifierGroupsTable,
                          ModifierOption
                        >(
                          currentTable: table,
                          referencedTable: $$ModifierGroupsTableReferences
                              ._modifierOptionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ModifierGroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).modifierOptionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.modifierGroupId == item.id,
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

typedef $$ModifierGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ModifierGroupsTable,
      ModifierGroup,
      $$ModifierGroupsTableFilterComposer,
      $$ModifierGroupsTableOrderingComposer,
      $$ModifierGroupsTableAnnotationComposer,
      $$ModifierGroupsTableCreateCompanionBuilder,
      $$ModifierGroupsTableUpdateCompanionBuilder,
      (ModifierGroup, $$ModifierGroupsTableReferences),
      ModifierGroup,
      PrefetchHooks Function({
        bool productModifierGroupsRefs,
        bool modifierOptionsRefs,
      })
    >;
typedef $$ProductModifierGroupsTableCreateCompanionBuilder =
    ProductModifierGroupsCompanion Function({
      required String productId,
      required String modifierGroupId,
      Value<int> rowid,
    });
typedef $$ProductModifierGroupsTableUpdateCompanionBuilder =
    ProductModifierGroupsCompanion Function({
      Value<String> productId,
      Value<String> modifierGroupId,
      Value<int> rowid,
    });

final class $$ProductModifierGroupsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ProductModifierGroupsTable,
          ProductModifierGroup
        > {
  $$ProductModifierGroupsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ProductsTable _productIdTable(_$AppDatabase db) => db.products
      .createAlias('product_modifier_groups__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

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

  static $ModifierGroupsTable _modifierGroupIdTable(_$AppDatabase db) =>
      db.modifierGroups.createAlias(
        'product_modifier_groups__modifier_group_id__modifier_groups__id',
      );

  $$ModifierGroupsTableProcessedTableManager get modifierGroupId {
    final $_column = $_itemColumn<String>('modifier_group_id')!;

    final manager = $$ModifierGroupsTableTableManager(
      $_db,
      $_db.modifierGroups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_modifierGroupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ProductModifierGroupsTableFilterComposer
    extends Composer<_$AppDatabase, $ProductModifierGroupsTable> {
  $$ProductModifierGroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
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

  $$ModifierGroupsTableFilterComposer get modifierGroupId {
    final $$ModifierGroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modifierGroupId,
      referencedTable: $db.modifierGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModifierGroupsTableFilterComposer(
            $db: $db,
            $table: $db.modifierGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductModifierGroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductModifierGroupsTable> {
  $$ProductModifierGroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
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

  $$ModifierGroupsTableOrderingComposer get modifierGroupId {
    final $$ModifierGroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modifierGroupId,
      referencedTable: $db.modifierGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModifierGroupsTableOrderingComposer(
            $db: $db,
            $table: $db.modifierGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductModifierGroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductModifierGroupsTable> {
  $$ProductModifierGroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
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

  $$ModifierGroupsTableAnnotationComposer get modifierGroupId {
    final $$ModifierGroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modifierGroupId,
      referencedTable: $db.modifierGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModifierGroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.modifierGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductModifierGroupsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductModifierGroupsTable,
          ProductModifierGroup,
          $$ProductModifierGroupsTableFilterComposer,
          $$ProductModifierGroupsTableOrderingComposer,
          $$ProductModifierGroupsTableAnnotationComposer,
          $$ProductModifierGroupsTableCreateCompanionBuilder,
          $$ProductModifierGroupsTableUpdateCompanionBuilder,
          (ProductModifierGroup, $$ProductModifierGroupsTableReferences),
          ProductModifierGroup,
          PrefetchHooks Function({bool productId, bool modifierGroupId})
        > {
  $$ProductModifierGroupsTableTableManager(
    _$AppDatabase db,
    $ProductModifierGroupsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductModifierGroupsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ProductModifierGroupsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ProductModifierGroupsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> productId = const Value.absent(),
                Value<String> modifierGroupId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductModifierGroupsCompanion(
                productId: productId,
                modifierGroupId: modifierGroupId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String productId,
                required String modifierGroupId,
                Value<int> rowid = const Value.absent(),
              }) => ProductModifierGroupsCompanion.insert(
                productId: productId,
                modifierGroupId: modifierGroupId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ProductModifierGroupsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({productId = false, modifierGroupId = false}) {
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
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.productId,
                                    referencedTable:
                                        $$ProductModifierGroupsTableReferences
                                            ._productIdTable(db),
                                    referencedColumn:
                                        $$ProductModifierGroupsTableReferences
                                            ._productIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (modifierGroupId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.modifierGroupId,
                                    referencedTable:
                                        $$ProductModifierGroupsTableReferences
                                            ._modifierGroupIdTable(db),
                                    referencedColumn:
                                        $$ProductModifierGroupsTableReferences
                                            ._modifierGroupIdTable(db)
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

typedef $$ProductModifierGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductModifierGroupsTable,
      ProductModifierGroup,
      $$ProductModifierGroupsTableFilterComposer,
      $$ProductModifierGroupsTableOrderingComposer,
      $$ProductModifierGroupsTableAnnotationComposer,
      $$ProductModifierGroupsTableCreateCompanionBuilder,
      $$ProductModifierGroupsTableUpdateCompanionBuilder,
      (ProductModifierGroup, $$ProductModifierGroupsTableReferences),
      ProductModifierGroup,
      PrefetchHooks Function({bool productId, bool modifierGroupId})
    >;
typedef $$ModifierOptionsTableCreateCompanionBuilder =
    ModifierOptionsCompanion Function({
      required String id,
      required String modifierGroupId,
      required String name,
      Value<double> price,
      Value<int> rowid,
    });
typedef $$ModifierOptionsTableUpdateCompanionBuilder =
    ModifierOptionsCompanion Function({
      Value<String> id,
      Value<String> modifierGroupId,
      Value<String> name,
      Value<double> price,
      Value<int> rowid,
    });

final class $$ModifierOptionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ModifierOptionsTable, ModifierOption> {
  $$ModifierOptionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ModifierGroupsTable _modifierGroupIdTable(_$AppDatabase db) => db
      .modifierGroups
      .createAlias('modifier_options__modifier_group_id__modifier_groups__id');

  $$ModifierGroupsTableProcessedTableManager get modifierGroupId {
    final $_column = $_itemColumn<String>('modifier_group_id')!;

    final manager = $$ModifierGroupsTableTableManager(
      $_db,
      $_db.modifierGroups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_modifierGroupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ModifierOptionsTableFilterComposer
    extends Composer<_$AppDatabase, $ModifierOptionsTable> {
  $$ModifierOptionsTableFilterComposer({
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

  ColumnFilters<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnFilters(column),
  );

  $$ModifierGroupsTableFilterComposer get modifierGroupId {
    final $$ModifierGroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modifierGroupId,
      referencedTable: $db.modifierGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModifierGroupsTableFilterComposer(
            $db: $db,
            $table: $db.modifierGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModifierOptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ModifierOptionsTable> {
  $$ModifierOptionsTableOrderingComposer({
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

  ColumnOrderings<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnOrderings(column),
  );

  $$ModifierGroupsTableOrderingComposer get modifierGroupId {
    final $$ModifierGroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modifierGroupId,
      referencedTable: $db.modifierGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModifierGroupsTableOrderingComposer(
            $db: $db,
            $table: $db.modifierGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModifierOptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ModifierOptionsTable> {
  $$ModifierOptionsTableAnnotationComposer({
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

  GeneratedColumn<double> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  $$ModifierGroupsTableAnnotationComposer get modifierGroupId {
    final $$ModifierGroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modifierGroupId,
      referencedTable: $db.modifierGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModifierGroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.modifierGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModifierOptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ModifierOptionsTable,
          ModifierOption,
          $$ModifierOptionsTableFilterComposer,
          $$ModifierOptionsTableOrderingComposer,
          $$ModifierOptionsTableAnnotationComposer,
          $$ModifierOptionsTableCreateCompanionBuilder,
          $$ModifierOptionsTableUpdateCompanionBuilder,
          (ModifierOption, $$ModifierOptionsTableReferences),
          ModifierOption,
          PrefetchHooks Function({bool modifierGroupId})
        > {
  $$ModifierOptionsTableTableManager(
    _$AppDatabase db,
    $ModifierOptionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ModifierOptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ModifierOptionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ModifierOptionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> modifierGroupId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double> price = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModifierOptionsCompanion(
                id: id,
                modifierGroupId: modifierGroupId,
                name: name,
                price: price,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String modifierGroupId,
                required String name,
                Value<double> price = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModifierOptionsCompanion.insert(
                id: id,
                modifierGroupId: modifierGroupId,
                name: name,
                price: price,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ModifierOptionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({modifierGroupId = false}) {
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
                    if (modifierGroupId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.modifierGroupId,
                                referencedTable:
                                    $$ModifierOptionsTableReferences
                                        ._modifierGroupIdTable(db),
                                referencedColumn:
                                    $$ModifierOptionsTableReferences
                                        ._modifierGroupIdTable(db)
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

typedef $$ModifierOptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ModifierOptionsTable,
      ModifierOption,
      $$ModifierOptionsTableFilterComposer,
      $$ModifierOptionsTableOrderingComposer,
      $$ModifierOptionsTableAnnotationComposer,
      $$ModifierOptionsTableCreateCompanionBuilder,
      $$ModifierOptionsTableUpdateCompanionBuilder,
      (ModifierOption, $$ModifierOptionsTableReferences),
      ModifierOption,
      PrefetchHooks Function({bool modifierGroupId})
    >;
typedef $$ProductPricesTableCreateCompanionBuilder =
    ProductPricesCompanion Function({
      required String id,
      required String productId,
      Value<String?> productItemId,
      Value<String?> inventoryItemId,
      Value<double> amount,
      Value<int> rowid,
    });
typedef $$ProductPricesTableUpdateCompanionBuilder =
    ProductPricesCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<String?> productItemId,
      Value<String?> inventoryItemId,
      Value<double> amount,
      Value<int> rowid,
    });

final class $$ProductPricesTableReferences
    extends BaseReferences<_$AppDatabase, $ProductPricesTable, ProductPrice> {
  $$ProductPricesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ProductsTable _productIdTable(_$AppDatabase db) =>
      db.products.createAlias('product_prices__product_id__products__id');

  $$ProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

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

  static $ProductItemsTable _productItemIdTable(_$AppDatabase db) => db
      .productItems
      .createAlias('product_prices__product_item_id__product_items__id');

  $$ProductItemsTableProcessedTableManager? get productItemId {
    final $_column = $_itemColumn<String>('product_item_id');
    if ($_column == null) return null;
    final manager = $$ProductItemsTableTableManager(
      $_db,
      $_db.productItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $InventoriesTable _inventoryItemIdTable(_$AppDatabase db) => db
      .inventories
      .createAlias('product_prices__inventory_item_id__inventories__id');

  $$InventoriesTableProcessedTableManager? get inventoryItemId {
    final $_column = $_itemColumn<String>('inventory_item_id');
    if ($_column == null) return null;
    final manager = $$InventoriesTableTableManager(
      $_db,
      $_db.inventories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_inventoryItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ProductPricesTableFilterComposer
    extends Composer<_$AppDatabase, $ProductPricesTable> {
  $$ProductPricesTableFilterComposer({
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

  ColumnFilters<double> get amount => $composableBuilder(
    column: $table.amount,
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

  $$ProductItemsTableFilterComposer get productItemId {
    final $$ProductItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productItemId,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableFilterComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InventoriesTableFilterComposer get inventoryItemId {
    final $$InventoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inventoryItemId,
      referencedTable: $db.inventories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InventoriesTableFilterComposer(
            $db: $db,
            $table: $db.inventories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductPricesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductPricesTable> {
  $$ProductPricesTableOrderingComposer({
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

  ColumnOrderings<double> get amount => $composableBuilder(
    column: $table.amount,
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

  $$ProductItemsTableOrderingComposer get productItemId {
    final $$ProductItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productItemId,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableOrderingComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InventoriesTableOrderingComposer get inventoryItemId {
    final $$InventoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inventoryItemId,
      referencedTable: $db.inventories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InventoriesTableOrderingComposer(
            $db: $db,
            $table: $db.inventories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductPricesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductPricesTable> {
  $$ProductPricesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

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

  $$ProductItemsTableAnnotationComposer get productItemId {
    final $$ProductItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productItemId,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InventoriesTableAnnotationComposer get inventoryItemId {
    final $$InventoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inventoryItemId,
      referencedTable: $db.inventories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InventoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.inventories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductPricesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductPricesTable,
          ProductPrice,
          $$ProductPricesTableFilterComposer,
          $$ProductPricesTableOrderingComposer,
          $$ProductPricesTableAnnotationComposer,
          $$ProductPricesTableCreateCompanionBuilder,
          $$ProductPricesTableUpdateCompanionBuilder,
          (ProductPrice, $$ProductPricesTableReferences),
          ProductPrice,
          PrefetchHooks Function({
            bool productId,
            bool productItemId,
            bool inventoryItemId,
          })
        > {
  $$ProductPricesTableTableManager(_$AppDatabase db, $ProductPricesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductPricesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductPricesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductPricesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String?> productItemId = const Value.absent(),
                Value<String?> inventoryItemId = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductPricesCompanion(
                id: id,
                productId: productId,
                productItemId: productItemId,
                inventoryItemId: inventoryItemId,
                amount: amount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                Value<String?> productItemId = const Value.absent(),
                Value<String?> inventoryItemId = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductPricesCompanion.insert(
                id: id,
                productId: productId,
                productItemId: productItemId,
                inventoryItemId: inventoryItemId,
                amount: amount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ProductPricesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                productId = false,
                productItemId = false,
                inventoryItemId = false,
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
                        if (productId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.productId,
                                    referencedTable:
                                        $$ProductPricesTableReferences
                                            ._productIdTable(db),
                                    referencedColumn:
                                        $$ProductPricesTableReferences
                                            ._productIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (productItemId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.productItemId,
                                    referencedTable:
                                        $$ProductPricesTableReferences
                                            ._productItemIdTable(db),
                                    referencedColumn:
                                        $$ProductPricesTableReferences
                                            ._productItemIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (inventoryItemId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.inventoryItemId,
                                    referencedTable:
                                        $$ProductPricesTableReferences
                                            ._inventoryItemIdTable(db),
                                    referencedColumn:
                                        $$ProductPricesTableReferences
                                            ._inventoryItemIdTable(db)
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

typedef $$ProductPricesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductPricesTable,
      ProductPrice,
      $$ProductPricesTableFilterComposer,
      $$ProductPricesTableOrderingComposer,
      $$ProductPricesTableAnnotationComposer,
      $$ProductPricesTableCreateCompanionBuilder,
      $$ProductPricesTableUpdateCompanionBuilder,
      (ProductPrice, $$ProductPricesTableReferences),
      ProductPrice,
      PrefetchHooks Function({
        bool productId,
        bool productItemId,
        bool inventoryItemId,
      })
    >;
typedef $$PaymentMethodsTableCreateCompanionBuilder =
    PaymentMethodsCompanion Function({
      required String id,
      required String name,
      required String type,
      Value<String?> provider,
      Value<String?> accountNumber,
      Value<String?> accountName,
      Value<String> referencePolicy,
      Value<bool> openCashDrawer,
      Value<String?> instructions,
      Value<String?> qrImageUrl,
      Value<bool> isSystem,
      Value<bool> isActive,
      Value<int> rowid,
    });
typedef $$PaymentMethodsTableUpdateCompanionBuilder =
    PaymentMethodsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> type,
      Value<String?> provider,
      Value<String?> accountNumber,
      Value<String?> accountName,
      Value<String> referencePolicy,
      Value<bool> openCashDrawer,
      Value<String?> instructions,
      Value<String?> qrImageUrl,
      Value<bool> isSystem,
      Value<bool> isActive,
      Value<int> rowid,
    });

final class $$PaymentMethodsTableReferences
    extends BaseReferences<_$AppDatabase, $PaymentMethodsTable, PaymentMethod> {
  $$PaymentMethodsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<
    $TransactionPaymentsTable,
    List<TransactionPayment>
  >
  _transactionPaymentsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionPayments,
        aliasName:
            'payment_methods__id__transaction_payments__payment_method_id',
      );

  $$TransactionPaymentsTableProcessedTableManager get transactionPaymentsRefs {
    final manager =
        $$TransactionPaymentsTableTableManager(
          $_db,
          $_db.transactionPayments,
        ).filter(
          (f) => f.paymentMethodId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _transactionPaymentsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PaymentMethodsTableFilterComposer
    extends Composer<_$AppDatabase, $PaymentMethodsTable> {
  $$PaymentMethodsTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountNumber => $composableBuilder(
    column: $table.accountNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountName => $composableBuilder(
    column: $table.accountName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get referencePolicy => $composableBuilder(
    column: $table.referencePolicy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get openCashDrawer => $composableBuilder(
    column: $table.openCashDrawer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get qrImageUrl => $composableBuilder(
    column: $table.qrImageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSystem => $composableBuilder(
    column: $table.isSystem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> transactionPaymentsRefs(
    Expression<bool> Function($$TransactionPaymentsTableFilterComposer f) f,
  ) {
    final $$TransactionPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionPayments,
      getReferencedColumn: (t) => t.paymentMethodId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.transactionPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PaymentMethodsTableOrderingComposer
    extends Composer<_$AppDatabase, $PaymentMethodsTable> {
  $$PaymentMethodsTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountNumber => $composableBuilder(
    column: $table.accountNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountName => $composableBuilder(
    column: $table.accountName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get referencePolicy => $composableBuilder(
    column: $table.referencePolicy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get openCashDrawer => $composableBuilder(
    column: $table.openCashDrawer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get qrImageUrl => $composableBuilder(
    column: $table.qrImageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSystem => $composableBuilder(
    column: $table.isSystem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PaymentMethodsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PaymentMethodsTable> {
  $$PaymentMethodsTableAnnotationComposer({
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

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get provider =>
      $composableBuilder(column: $table.provider, builder: (column) => column);

  GeneratedColumn<String> get accountNumber => $composableBuilder(
    column: $table.accountNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountName => $composableBuilder(
    column: $table.accountName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get referencePolicy => $composableBuilder(
    column: $table.referencePolicy,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get openCashDrawer => $composableBuilder(
    column: $table.openCashDrawer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => column,
  );

  GeneratedColumn<String> get qrImageUrl => $composableBuilder(
    column: $table.qrImageUrl,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSystem =>
      $composableBuilder(column: $table.isSystem, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  Expression<T> transactionPaymentsRefs<T extends Object>(
    Expression<T> Function($$TransactionPaymentsTableAnnotationComposer a) f,
  ) {
    final $$TransactionPaymentsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionPayments,
          getReferencedColumn: (t) => t.paymentMethodId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionPaymentsTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionPayments,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PaymentMethodsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PaymentMethodsTable,
          PaymentMethod,
          $$PaymentMethodsTableFilterComposer,
          $$PaymentMethodsTableOrderingComposer,
          $$PaymentMethodsTableAnnotationComposer,
          $$PaymentMethodsTableCreateCompanionBuilder,
          $$PaymentMethodsTableUpdateCompanionBuilder,
          (PaymentMethod, $$PaymentMethodsTableReferences),
          PaymentMethod,
          PrefetchHooks Function({bool transactionPaymentsRefs})
        > {
  $$PaymentMethodsTableTableManager(
    _$AppDatabase db,
    $PaymentMethodsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaymentMethodsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaymentMethodsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaymentMethodsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> provider = const Value.absent(),
                Value<String?> accountNumber = const Value.absent(),
                Value<String?> accountName = const Value.absent(),
                Value<String> referencePolicy = const Value.absent(),
                Value<bool> openCashDrawer = const Value.absent(),
                Value<String?> instructions = const Value.absent(),
                Value<String?> qrImageUrl = const Value.absent(),
                Value<bool> isSystem = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentMethodsCompanion(
                id: id,
                name: name,
                type: type,
                provider: provider,
                accountNumber: accountNumber,
                accountName: accountName,
                referencePolicy: referencePolicy,
                openCashDrawer: openCashDrawer,
                instructions: instructions,
                qrImageUrl: qrImageUrl,
                isSystem: isSystem,
                isActive: isActive,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String type,
                Value<String?> provider = const Value.absent(),
                Value<String?> accountNumber = const Value.absent(),
                Value<String?> accountName = const Value.absent(),
                Value<String> referencePolicy = const Value.absent(),
                Value<bool> openCashDrawer = const Value.absent(),
                Value<String?> instructions = const Value.absent(),
                Value<String?> qrImageUrl = const Value.absent(),
                Value<bool> isSystem = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentMethodsCompanion.insert(
                id: id,
                name: name,
                type: type,
                provider: provider,
                accountNumber: accountNumber,
                accountName: accountName,
                referencePolicy: referencePolicy,
                openCashDrawer: openCashDrawer,
                instructions: instructions,
                qrImageUrl: qrImageUrl,
                isSystem: isSystem,
                isActive: isActive,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PaymentMethodsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionPaymentsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (transactionPaymentsRefs) db.transactionPayments,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (transactionPaymentsRefs)
                    await $_getPrefetchedData<
                      PaymentMethod,
                      $PaymentMethodsTable,
                      TransactionPayment
                    >(
                      currentTable: table,
                      referencedTable: $$PaymentMethodsTableReferences
                          ._transactionPaymentsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$PaymentMethodsTableReferences(
                            db,
                            table,
                            p0,
                          ).transactionPaymentsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where(
                            (e) => e.paymentMethodId == item.id,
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

typedef $$PaymentMethodsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PaymentMethodsTable,
      PaymentMethod,
      $$PaymentMethodsTableFilterComposer,
      $$PaymentMethodsTableOrderingComposer,
      $$PaymentMethodsTableAnnotationComposer,
      $$PaymentMethodsTableCreateCompanionBuilder,
      $$PaymentMethodsTableUpdateCompanionBuilder,
      (PaymentMethod, $$PaymentMethodsTableReferences),
      PaymentMethod,
      PrefetchHooks Function({bool transactionPaymentsRefs})
    >;
typedef $$ShiftsTableCreateCompanionBuilder =
    ShiftsCompanion Function({
      required String id,
      required String outletId,
      Value<String?> outletDeviceId,
      Value<String?> outletDeviceName,
      required String userId,
      Value<String?> closedBy,
      Value<String?> previousShiftId,
      required int shiftNumber,
      required double openingCash,
      Value<double?> expectedOpeningCash,
      Value<double> openingDiscrepancy,
      Value<double?> closingCash,
      Value<double> retainedCash,
      Value<double> depositedCash,
      Value<double?> expectedCash,
      Value<double?> totalSales,
      required String status,
      Value<String?> openingNote,
      Value<String?> closingNote,
      Value<DateTime> openedAt,
      Value<DateTime?> closedAt,
      Value<bool> isOffline,
      Value<int> rowid,
    });
typedef $$ShiftsTableUpdateCompanionBuilder =
    ShiftsCompanion Function({
      Value<String> id,
      Value<String> outletId,
      Value<String?> outletDeviceId,
      Value<String?> outletDeviceName,
      Value<String> userId,
      Value<String?> closedBy,
      Value<String?> previousShiftId,
      Value<int> shiftNumber,
      Value<double> openingCash,
      Value<double?> expectedOpeningCash,
      Value<double> openingDiscrepancy,
      Value<double?> closingCash,
      Value<double> retainedCash,
      Value<double> depositedCash,
      Value<double?> expectedCash,
      Value<double?> totalSales,
      Value<String> status,
      Value<String?> openingNote,
      Value<String?> closingNote,
      Value<DateTime> openedAt,
      Value<DateTime?> closedAt,
      Value<bool> isOffline,
      Value<int> rowid,
    });

final class $$ShiftsTableReferences
    extends BaseReferences<_$AppDatabase, $ShiftsTable, Shift> {
  $$ShiftsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ShiftCashLogsTable, List<ShiftCashLog>>
  _shiftCashLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.shiftCashLogs,
    aliasName: 'shifts__id__shift_cash_logs__shift_id',
  );

  $$ShiftCashLogsTableProcessedTableManager get shiftCashLogsRefs {
    final manager = $$ShiftCashLogsTableTableManager(
      $_db,
      $_db.shiftCashLogs,
    ).filter((f) => f.shiftId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_shiftCashLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<Transaction>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'shifts__id__transactions__shift_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.shiftId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ShiftsTableFilterComposer
    extends Composer<_$AppDatabase, $ShiftsTable> {
  $$ShiftsTableFilterComposer({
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

  ColumnFilters<String> get outletId => $composableBuilder(
    column: $table.outletId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outletDeviceId => $composableBuilder(
    column: $table.outletDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outletDeviceName => $composableBuilder(
    column: $table.outletDeviceName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get closedBy => $composableBuilder(
    column: $table.closedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousShiftId => $composableBuilder(
    column: $table.previousShiftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get shiftNumber => $composableBuilder(
    column: $table.shiftNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get openingCash => $composableBuilder(
    column: $table.openingCash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get expectedOpeningCash => $composableBuilder(
    column: $table.expectedOpeningCash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get openingDiscrepancy => $composableBuilder(
    column: $table.openingDiscrepancy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get closingCash => $composableBuilder(
    column: $table.closingCash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get retainedCash => $composableBuilder(
    column: $table.retainedCash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get depositedCash => $composableBuilder(
    column: $table.depositedCash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get expectedCash => $composableBuilder(
    column: $table.expectedCash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get totalSales => $composableBuilder(
    column: $table.totalSales,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get openingNote => $composableBuilder(
    column: $table.openingNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get closingNote => $composableBuilder(
    column: $table.closingNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOffline => $composableBuilder(
    column: $table.isOffline,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> shiftCashLogsRefs(
    Expression<bool> Function($$ShiftCashLogsTableFilterComposer f) f,
  ) {
    final $$ShiftCashLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shiftCashLogs,
      getReferencedColumn: (t) => t.shiftId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftCashLogsTableFilterComposer(
            $db: $db,
            $table: $db.shiftCashLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.shiftId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ShiftsTableOrderingComposer
    extends Composer<_$AppDatabase, $ShiftsTable> {
  $$ShiftsTableOrderingComposer({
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

  ColumnOrderings<String> get outletId => $composableBuilder(
    column: $table.outletId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outletDeviceId => $composableBuilder(
    column: $table.outletDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outletDeviceName => $composableBuilder(
    column: $table.outletDeviceName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get closedBy => $composableBuilder(
    column: $table.closedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousShiftId => $composableBuilder(
    column: $table.previousShiftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get shiftNumber => $composableBuilder(
    column: $table.shiftNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get openingCash => $composableBuilder(
    column: $table.openingCash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get expectedOpeningCash => $composableBuilder(
    column: $table.expectedOpeningCash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get openingDiscrepancy => $composableBuilder(
    column: $table.openingDiscrepancy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get closingCash => $composableBuilder(
    column: $table.closingCash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get retainedCash => $composableBuilder(
    column: $table.retainedCash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get depositedCash => $composableBuilder(
    column: $table.depositedCash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get expectedCash => $composableBuilder(
    column: $table.expectedCash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get totalSales => $composableBuilder(
    column: $table.totalSales,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get openingNote => $composableBuilder(
    column: $table.openingNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get closingNote => $composableBuilder(
    column: $table.closingNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOffline => $composableBuilder(
    column: $table.isOffline,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ShiftsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ShiftsTable> {
  $$ShiftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get outletId =>
      $composableBuilder(column: $table.outletId, builder: (column) => column);

  GeneratedColumn<String> get outletDeviceId => $composableBuilder(
    column: $table.outletDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outletDeviceName => $composableBuilder(
    column: $table.outletDeviceName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get closedBy =>
      $composableBuilder(column: $table.closedBy, builder: (column) => column);

  GeneratedColumn<String> get previousShiftId => $composableBuilder(
    column: $table.previousShiftId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get shiftNumber => $composableBuilder(
    column: $table.shiftNumber,
    builder: (column) => column,
  );

  GeneratedColumn<double> get openingCash => $composableBuilder(
    column: $table.openingCash,
    builder: (column) => column,
  );

  GeneratedColumn<double> get expectedOpeningCash => $composableBuilder(
    column: $table.expectedOpeningCash,
    builder: (column) => column,
  );

  GeneratedColumn<double> get openingDiscrepancy => $composableBuilder(
    column: $table.openingDiscrepancy,
    builder: (column) => column,
  );

  GeneratedColumn<double> get closingCash => $composableBuilder(
    column: $table.closingCash,
    builder: (column) => column,
  );

  GeneratedColumn<double> get retainedCash => $composableBuilder(
    column: $table.retainedCash,
    builder: (column) => column,
  );

  GeneratedColumn<double> get depositedCash => $composableBuilder(
    column: $table.depositedCash,
    builder: (column) => column,
  );

  GeneratedColumn<double> get expectedCash => $composableBuilder(
    column: $table.expectedCash,
    builder: (column) => column,
  );

  GeneratedColumn<double> get totalSales => $composableBuilder(
    column: $table.totalSales,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get openingNote => $composableBuilder(
    column: $table.openingNote,
    builder: (column) => column,
  );

  GeneratedColumn<String> get closingNote => $composableBuilder(
    column: $table.closingNote,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => column);

  GeneratedColumn<bool> get isOffline =>
      $composableBuilder(column: $table.isOffline, builder: (column) => column);

  Expression<T> shiftCashLogsRefs<T extends Object>(
    Expression<T> Function($$ShiftCashLogsTableAnnotationComposer a) f,
  ) {
    final $$ShiftCashLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shiftCashLogs,
      getReferencedColumn: (t) => t.shiftId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftCashLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftCashLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.shiftId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ShiftsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ShiftsTable,
          Shift,
          $$ShiftsTableFilterComposer,
          $$ShiftsTableOrderingComposer,
          $$ShiftsTableAnnotationComposer,
          $$ShiftsTableCreateCompanionBuilder,
          $$ShiftsTableUpdateCompanionBuilder,
          (Shift, $$ShiftsTableReferences),
          Shift,
          PrefetchHooks Function({
            bool shiftCashLogsRefs,
            bool transactionsRefs,
          })
        > {
  $$ShiftsTableTableManager(_$AppDatabase db, $ShiftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShiftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShiftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShiftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> outletId = const Value.absent(),
                Value<String?> outletDeviceId = const Value.absent(),
                Value<String?> outletDeviceName = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String?> closedBy = const Value.absent(),
                Value<String?> previousShiftId = const Value.absent(),
                Value<int> shiftNumber = const Value.absent(),
                Value<double> openingCash = const Value.absent(),
                Value<double?> expectedOpeningCash = const Value.absent(),
                Value<double> openingDiscrepancy = const Value.absent(),
                Value<double?> closingCash = const Value.absent(),
                Value<double> retainedCash = const Value.absent(),
                Value<double> depositedCash = const Value.absent(),
                Value<double?> expectedCash = const Value.absent(),
                Value<double?> totalSales = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> openingNote = const Value.absent(),
                Value<String?> closingNote = const Value.absent(),
                Value<DateTime> openedAt = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<bool> isOffline = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShiftsCompanion(
                id: id,
                outletId: outletId,
                outletDeviceId: outletDeviceId,
                outletDeviceName: outletDeviceName,
                userId: userId,
                closedBy: closedBy,
                previousShiftId: previousShiftId,
                shiftNumber: shiftNumber,
                openingCash: openingCash,
                expectedOpeningCash: expectedOpeningCash,
                openingDiscrepancy: openingDiscrepancy,
                closingCash: closingCash,
                retainedCash: retainedCash,
                depositedCash: depositedCash,
                expectedCash: expectedCash,
                totalSales: totalSales,
                status: status,
                openingNote: openingNote,
                closingNote: closingNote,
                openedAt: openedAt,
                closedAt: closedAt,
                isOffline: isOffline,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String outletId,
                Value<String?> outletDeviceId = const Value.absent(),
                Value<String?> outletDeviceName = const Value.absent(),
                required String userId,
                Value<String?> closedBy = const Value.absent(),
                Value<String?> previousShiftId = const Value.absent(),
                required int shiftNumber,
                required double openingCash,
                Value<double?> expectedOpeningCash = const Value.absent(),
                Value<double> openingDiscrepancy = const Value.absent(),
                Value<double?> closingCash = const Value.absent(),
                Value<double> retainedCash = const Value.absent(),
                Value<double> depositedCash = const Value.absent(),
                Value<double?> expectedCash = const Value.absent(),
                Value<double?> totalSales = const Value.absent(),
                required String status,
                Value<String?> openingNote = const Value.absent(),
                Value<String?> closingNote = const Value.absent(),
                Value<DateTime> openedAt = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<bool> isOffline = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShiftsCompanion.insert(
                id: id,
                outletId: outletId,
                outletDeviceId: outletDeviceId,
                outletDeviceName: outletDeviceName,
                userId: userId,
                closedBy: closedBy,
                previousShiftId: previousShiftId,
                shiftNumber: shiftNumber,
                openingCash: openingCash,
                expectedOpeningCash: expectedOpeningCash,
                openingDiscrepancy: openingDiscrepancy,
                closingCash: closingCash,
                retainedCash: retainedCash,
                depositedCash: depositedCash,
                expectedCash: expectedCash,
                totalSales: totalSales,
                status: status,
                openingNote: openingNote,
                closingNote: closingNote,
                openedAt: openedAt,
                closedAt: closedAt,
                isOffline: isOffline,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$ShiftsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({shiftCashLogsRefs = false, transactionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (shiftCashLogsRefs) db.shiftCashLogs,
                    if (transactionsRefs) db.transactions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (shiftCashLogsRefs)
                        await $_getPrefetchedData<
                          Shift,
                          $ShiftsTable,
                          ShiftCashLog
                        >(
                          currentTable: table,
                          referencedTable: $$ShiftsTableReferences
                              ._shiftCashLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ShiftsTableReferences(
                                db,
                                table,
                                p0,
                              ).shiftCashLogsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.shiftId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (transactionsRefs)
                        await $_getPrefetchedData<
                          Shift,
                          $ShiftsTable,
                          Transaction
                        >(
                          currentTable: table,
                          referencedTable: $$ShiftsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ShiftsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.shiftId == item.id,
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

typedef $$ShiftsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ShiftsTable,
      Shift,
      $$ShiftsTableFilterComposer,
      $$ShiftsTableOrderingComposer,
      $$ShiftsTableAnnotationComposer,
      $$ShiftsTableCreateCompanionBuilder,
      $$ShiftsTableUpdateCompanionBuilder,
      (Shift, $$ShiftsTableReferences),
      Shift,
      PrefetchHooks Function({bool shiftCashLogsRefs, bool transactionsRefs})
    >;
typedef $$ShiftCashLogsTableCreateCompanionBuilder =
    ShiftCashLogsCompanion Function({
      required String id,
      required String shiftId,
      required String type,
      required double amount,
      Value<String?> note,
      Value<DateTime> createdAt,
      Value<bool> isOffline,
      Value<int> rowid,
    });
typedef $$ShiftCashLogsTableUpdateCompanionBuilder =
    ShiftCashLogsCompanion Function({
      Value<String> id,
      Value<String> shiftId,
      Value<String> type,
      Value<double> amount,
      Value<String?> note,
      Value<DateTime> createdAt,
      Value<bool> isOffline,
      Value<int> rowid,
    });

final class $$ShiftCashLogsTableReferences
    extends BaseReferences<_$AppDatabase, $ShiftCashLogsTable, ShiftCashLog> {
  $$ShiftCashLogsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ShiftsTable _shiftIdTable(_$AppDatabase db) =>
      db.shifts.createAlias('shift_cash_logs__shift_id__shifts__id');

  $$ShiftsTableProcessedTableManager get shiftId {
    final $_column = $_itemColumn<String>('shift_id')!;

    final manager = $$ShiftsTableTableManager(
      $_db,
      $_db.shifts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_shiftIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ShiftCashLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ShiftCashLogsTable> {
  $$ShiftCashLogsTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get amount => $composableBuilder(
    column: $table.amount,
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

  ColumnFilters<bool> get isOffline => $composableBuilder(
    column: $table.isOffline,
    builder: (column) => ColumnFilters(column),
  );

  $$ShiftsTableFilterComposer get shiftId {
    final $$ShiftsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shifts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftsTableFilterComposer(
            $db: $db,
            $table: $db.shifts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ShiftCashLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ShiftCashLogsTable> {
  $$ShiftCashLogsTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get amount => $composableBuilder(
    column: $table.amount,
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

  ColumnOrderings<bool> get isOffline => $composableBuilder(
    column: $table.isOffline,
    builder: (column) => ColumnOrderings(column),
  );

  $$ShiftsTableOrderingComposer get shiftId {
    final $$ShiftsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shifts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftsTableOrderingComposer(
            $db: $db,
            $table: $db.shifts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ShiftCashLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ShiftCashLogsTable> {
  $$ShiftCashLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get isOffline =>
      $composableBuilder(column: $table.isOffline, builder: (column) => column);

  $$ShiftsTableAnnotationComposer get shiftId {
    final $$ShiftsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shifts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftsTableAnnotationComposer(
            $db: $db,
            $table: $db.shifts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ShiftCashLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ShiftCashLogsTable,
          ShiftCashLog,
          $$ShiftCashLogsTableFilterComposer,
          $$ShiftCashLogsTableOrderingComposer,
          $$ShiftCashLogsTableAnnotationComposer,
          $$ShiftCashLogsTableCreateCompanionBuilder,
          $$ShiftCashLogsTableUpdateCompanionBuilder,
          (ShiftCashLog, $$ShiftCashLogsTableReferences),
          ShiftCashLog,
          PrefetchHooks Function({bool shiftId})
        > {
  $$ShiftCashLogsTableTableManager(_$AppDatabase db, $ShiftCashLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShiftCashLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShiftCashLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShiftCashLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> shiftId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<bool> isOffline = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShiftCashLogsCompanion(
                id: id,
                shiftId: shiftId,
                type: type,
                amount: amount,
                note: note,
                createdAt: createdAt,
                isOffline: isOffline,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String shiftId,
                required String type,
                required double amount,
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<bool> isOffline = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShiftCashLogsCompanion.insert(
                id: id,
                shiftId: shiftId,
                type: type,
                amount: amount,
                note: note,
                createdAt: createdAt,
                isOffline: isOffline,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ShiftCashLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({shiftId = false}) {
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
                    if (shiftId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.shiftId,
                                referencedTable: $$ShiftCashLogsTableReferences
                                    ._shiftIdTable(db),
                                referencedColumn: $$ShiftCashLogsTableReferences
                                    ._shiftIdTable(db)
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

typedef $$ShiftCashLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ShiftCashLogsTable,
      ShiftCashLog,
      $$ShiftCashLogsTableFilterComposer,
      $$ShiftCashLogsTableOrderingComposer,
      $$ShiftCashLogsTableAnnotationComposer,
      $$ShiftCashLogsTableCreateCompanionBuilder,
      $$ShiftCashLogsTableUpdateCompanionBuilder,
      (ShiftCashLog, $$ShiftCashLogsTableReferences),
      ShiftCashLog,
      PrefetchHooks Function({bool shiftId})
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      required String id,
      required String outletId,
      Value<String?> shiftId,
      Value<String?> customerId,
      Value<String> channel,
      Value<String> type,
      required String transactionNumber,
      required double subtotal,
      Value<double> discountAmount,
      Value<String?> discountType,
      Value<double?> discountValue,
      Value<String?> promoName,
      Value<double> taxAmount,
      Value<double> serviceChargeAmount,
      Value<double> shippingFee,
      required double total,
      required String paymentStatus,
      required String status,
      Value<String?> notes,
      Value<bool> isOffline,
      Value<String?> offlineId,
      Value<String> syncStatus,
      Value<int> syncAttempts,
      Value<String?> lastSyncError,
      Value<DateTime?> lastSyncAttemptAt,
      Value<DateTime?> dueDate,
      Value<DateTime> createdAt,
      Value<DateTime?> updatedAt,
      Value<int> rowid,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<String> id,
      Value<String> outletId,
      Value<String?> shiftId,
      Value<String?> customerId,
      Value<String> channel,
      Value<String> type,
      Value<String> transactionNumber,
      Value<double> subtotal,
      Value<double> discountAmount,
      Value<String?> discountType,
      Value<double?> discountValue,
      Value<String?> promoName,
      Value<double> taxAmount,
      Value<double> serviceChargeAmount,
      Value<double> shippingFee,
      Value<double> total,
      Value<String> paymentStatus,
      Value<String> status,
      Value<String?> notes,
      Value<bool> isOffline,
      Value<String?> offlineId,
      Value<String> syncStatus,
      Value<int> syncAttempts,
      Value<String?> lastSyncError,
      Value<DateTime?> lastSyncAttemptAt,
      Value<DateTime?> dueDate,
      Value<DateTime> createdAt,
      Value<DateTime?> updatedAt,
      Value<int> rowid,
    });

final class $$TransactionsTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionsTable, Transaction> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ShiftsTable _shiftIdTable(_$AppDatabase db) =>
      db.shifts.createAlias('transactions__shift_id__shifts__id');

  $$ShiftsTableProcessedTableManager? get shiftId {
    final $_column = $_itemColumn<String>('shift_id');
    if ($_column == null) return null;
    final manager = $$ShiftsTableTableManager(
      $_db,
      $_db.shifts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_shiftIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionItemsTable, List<TransactionItem>>
  _transactionItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactionItems,
    aliasName: 'transactions__id__transaction_items__transaction_id',
  );

  $$TransactionItemsTableProcessedTableManager get transactionItemsRefs {
    final manager = $$TransactionItemsTableTableManager(
      $_db,
      $_db.transactionItems,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $TransactionPaymentsTable,
    List<TransactionPayment>
  >
  _transactionPaymentsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionPayments,
        aliasName: 'transactions__id__transaction_payments__transaction_id',
      );

  $$TransactionPaymentsTableProcessedTableManager get transactionPaymentsRefs {
    final manager = $$TransactionPaymentsTableTableManager(
      $_db,
      $_db.transactionPayments,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionPaymentsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionPromosTable, List<TransactionPromo>>
  _transactionPromosRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionPromos,
        aliasName: 'transactions__id__transaction_promos__transaction_id',
      );

  $$TransactionPromosTableProcessedTableManager get transactionPromosRefs {
    final manager = $$TransactionPromosTableTableManager(
      $_db,
      $_db.transactionPromos,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionPromosRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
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

  ColumnFilters<String> get outletId => $composableBuilder(
    column: $table.outletId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transactionNumber => $composableBuilder(
    column: $table.transactionNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get subtotal => $composableBuilder(
    column: $table.subtotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get discountType => $composableBuilder(
    column: $table.discountType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promoName => $composableBuilder(
    column: $table.promoName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get taxAmount => $composableBuilder(
    column: $table.taxAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get serviceChargeAmount => $composableBuilder(
    column: $table.serviceChargeAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get shippingFee => $composableBuilder(
    column: $table.shippingFee,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentStatus => $composableBuilder(
    column: $table.paymentStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOffline => $composableBuilder(
    column: $table.isOffline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get offlineId => $composableBuilder(
    column: $table.offlineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncAttempts => $composableBuilder(
    column: $table.syncAttempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastSyncError => $composableBuilder(
    column: $table.lastSyncError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncAttemptAt => $composableBuilder(
    column: $table.lastSyncAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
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

  $$ShiftsTableFilterComposer get shiftId {
    final $$ShiftsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shifts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftsTableFilterComposer(
            $db: $db,
            $table: $db.shifts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionItemsRefs(
    Expression<bool> Function($$TransactionItemsTableFilterComposer f) f,
  ) {
    final $$TransactionItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionItems,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionItemsTableFilterComposer(
            $db: $db,
            $table: $db.transactionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionPaymentsRefs(
    Expression<bool> Function($$TransactionPaymentsTableFilterComposer f) f,
  ) {
    final $$TransactionPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionPayments,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.transactionPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionPromosRefs(
    Expression<bool> Function($$TransactionPromosTableFilterComposer f) f,
  ) {
    final $$TransactionPromosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionPromos,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionPromosTableFilterComposer(
            $db: $db,
            $table: $db.transactionPromos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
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

  ColumnOrderings<String> get outletId => $composableBuilder(
    column: $table.outletId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transactionNumber => $composableBuilder(
    column: $table.transactionNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get subtotal => $composableBuilder(
    column: $table.subtotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get discountType => $composableBuilder(
    column: $table.discountType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promoName => $composableBuilder(
    column: $table.promoName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get taxAmount => $composableBuilder(
    column: $table.taxAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get serviceChargeAmount => $composableBuilder(
    column: $table.serviceChargeAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get shippingFee => $composableBuilder(
    column: $table.shippingFee,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentStatus => $composableBuilder(
    column: $table.paymentStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOffline => $composableBuilder(
    column: $table.isOffline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get offlineId => $composableBuilder(
    column: $table.offlineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncAttempts => $composableBuilder(
    column: $table.syncAttempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastSyncError => $composableBuilder(
    column: $table.lastSyncError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncAttemptAt => $composableBuilder(
    column: $table.lastSyncAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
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

  $$ShiftsTableOrderingComposer get shiftId {
    final $$ShiftsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shifts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftsTableOrderingComposer(
            $db: $db,
            $table: $db.shifts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get outletId =>
      $composableBuilder(column: $table.outletId, builder: (column) => column);

  GeneratedColumn<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get transactionNumber => $composableBuilder(
    column: $table.transactionNumber,
    builder: (column) => column,
  );

  GeneratedColumn<double> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => column);

  GeneratedColumn<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get discountType => $composableBuilder(
    column: $table.discountType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get promoName =>
      $composableBuilder(column: $table.promoName, builder: (column) => column);

  GeneratedColumn<double> get taxAmount =>
      $composableBuilder(column: $table.taxAmount, builder: (column) => column);

  GeneratedColumn<double> get serviceChargeAmount => $composableBuilder(
    column: $table.serviceChargeAmount,
    builder: (column) => column,
  );

  GeneratedColumn<double> get shippingFee => $composableBuilder(
    column: $table.shippingFee,
    builder: (column) => column,
  );

  GeneratedColumn<double> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<String> get paymentStatus => $composableBuilder(
    column: $table.paymentStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get isOffline =>
      $composableBuilder(column: $table.isOffline, builder: (column) => column);

  GeneratedColumn<String> get offlineId =>
      $composableBuilder(column: $table.offlineId, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncAttempts => $composableBuilder(
    column: $table.syncAttempts,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastSyncError => $composableBuilder(
    column: $table.lastSyncError,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSyncAttemptAt => $composableBuilder(
    column: $table.lastSyncAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ShiftsTableAnnotationComposer get shiftId {
    final $$ShiftsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shifts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftsTableAnnotationComposer(
            $db: $db,
            $table: $db.shifts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionItemsRefs<T extends Object>(
    Expression<T> Function($$TransactionItemsTableAnnotationComposer a) f,
  ) {
    final $$TransactionItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionItems,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionPaymentsRefs<T extends Object>(
    Expression<T> Function($$TransactionPaymentsTableAnnotationComposer a) f,
  ) {
    final $$TransactionPaymentsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionPayments,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionPaymentsTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionPayments,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> transactionPromosRefs<T extends Object>(
    Expression<T> Function($$TransactionPromosTableAnnotationComposer a) f,
  ) {
    final $$TransactionPromosTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionPromos,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionPromosTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionPromos,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          Transaction,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (Transaction, $$TransactionsTableReferences),
          Transaction,
          PrefetchHooks Function({
            bool shiftId,
            bool transactionItemsRefs,
            bool transactionPaymentsRefs,
            bool transactionPromosRefs,
          })
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> outletId = const Value.absent(),
                Value<String?> shiftId = const Value.absent(),
                Value<String?> customerId = const Value.absent(),
                Value<String> channel = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> transactionNumber = const Value.absent(),
                Value<double> subtotal = const Value.absent(),
                Value<double> discountAmount = const Value.absent(),
                Value<String?> discountType = const Value.absent(),
                Value<double?> discountValue = const Value.absent(),
                Value<String?> promoName = const Value.absent(),
                Value<double> taxAmount = const Value.absent(),
                Value<double> serviceChargeAmount = const Value.absent(),
                Value<double> shippingFee = const Value.absent(),
                Value<double> total = const Value.absent(),
                Value<String> paymentStatus = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<bool> isOffline = const Value.absent(),
                Value<String?> offlineId = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> syncAttempts = const Value.absent(),
                Value<String?> lastSyncError = const Value.absent(),
                Value<DateTime?> lastSyncAttemptAt = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                outletId: outletId,
                shiftId: shiftId,
                customerId: customerId,
                channel: channel,
                type: type,
                transactionNumber: transactionNumber,
                subtotal: subtotal,
                discountAmount: discountAmount,
                discountType: discountType,
                discountValue: discountValue,
                promoName: promoName,
                taxAmount: taxAmount,
                serviceChargeAmount: serviceChargeAmount,
                shippingFee: shippingFee,
                total: total,
                paymentStatus: paymentStatus,
                status: status,
                notes: notes,
                isOffline: isOffline,
                offlineId: offlineId,
                syncStatus: syncStatus,
                syncAttempts: syncAttempts,
                lastSyncError: lastSyncError,
                lastSyncAttemptAt: lastSyncAttemptAt,
                dueDate: dueDate,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String outletId,
                Value<String?> shiftId = const Value.absent(),
                Value<String?> customerId = const Value.absent(),
                Value<String> channel = const Value.absent(),
                Value<String> type = const Value.absent(),
                required String transactionNumber,
                required double subtotal,
                Value<double> discountAmount = const Value.absent(),
                Value<String?> discountType = const Value.absent(),
                Value<double?> discountValue = const Value.absent(),
                Value<String?> promoName = const Value.absent(),
                Value<double> taxAmount = const Value.absent(),
                Value<double> serviceChargeAmount = const Value.absent(),
                Value<double> shippingFee = const Value.absent(),
                required double total,
                required String paymentStatus,
                required String status,
                Value<String?> notes = const Value.absent(),
                Value<bool> isOffline = const Value.absent(),
                Value<String?> offlineId = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> syncAttempts = const Value.absent(),
                Value<String?> lastSyncError = const Value.absent(),
                Value<DateTime?> lastSyncAttemptAt = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                outletId: outletId,
                shiftId: shiftId,
                customerId: customerId,
                channel: channel,
                type: type,
                transactionNumber: transactionNumber,
                subtotal: subtotal,
                discountAmount: discountAmount,
                discountType: discountType,
                discountValue: discountValue,
                promoName: promoName,
                taxAmount: taxAmount,
                serviceChargeAmount: serviceChargeAmount,
                shippingFee: shippingFee,
                total: total,
                paymentStatus: paymentStatus,
                status: status,
                notes: notes,
                isOffline: isOffline,
                offlineId: offlineId,
                syncStatus: syncStatus,
                syncAttempts: syncAttempts,
                lastSyncError: lastSyncError,
                lastSyncAttemptAt: lastSyncAttemptAt,
                dueDate: dueDate,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                shiftId = false,
                transactionItemsRefs = false,
                transactionPaymentsRefs = false,
                transactionPromosRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionItemsRefs) db.transactionItems,
                    if (transactionPaymentsRefs) db.transactionPayments,
                    if (transactionPromosRefs) db.transactionPromos,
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
                        if (shiftId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.shiftId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._shiftIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._shiftIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionItemsRefs)
                        await $_getPrefetchedData<
                          Transaction,
                          $TransactionsTable,
                          TransactionItem
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._transactionItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.transactionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (transactionPaymentsRefs)
                        await $_getPrefetchedData<
                          Transaction,
                          $TransactionsTable,
                          TransactionPayment
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._transactionPaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionPaymentsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.transactionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (transactionPromosRefs)
                        await $_getPrefetchedData<
                          Transaction,
                          $TransactionsTable,
                          TransactionPromo
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._transactionPromosRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionPromosRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.transactionId == item.id,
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

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      Transaction,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (Transaction, $$TransactionsTableReferences),
      Transaction,
      PrefetchHooks Function({
        bool shiftId,
        bool transactionItemsRefs,
        bool transactionPaymentsRefs,
        bool transactionPromosRefs,
      })
    >;
typedef $$TransactionItemsTableCreateCompanionBuilder =
    TransactionItemsCompanion Function({
      required String id,
      required String transactionId,
      Value<String?> productId,
      Value<String?> productItemId,
      Value<String?> inventoryItemId,
      Value<String?> variantGroupOptionId,
      required String productName,
      required double price,
      required double qty,
      Value<String?> discountType,
      Value<double?> discountValue,
      Value<double> discountAmount,
      Value<String?> promoName,
      required double subtotal,
      Value<String?> notes,
      Value<String?> metadata,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$TransactionItemsTableUpdateCompanionBuilder =
    TransactionItemsCompanion Function({
      Value<String> id,
      Value<String> transactionId,
      Value<String?> productId,
      Value<String?> productItemId,
      Value<String?> inventoryItemId,
      Value<String?> variantGroupOptionId,
      Value<String> productName,
      Value<double> price,
      Value<double> qty,
      Value<String?> discountType,
      Value<double?> discountValue,
      Value<double> discountAmount,
      Value<String?> promoName,
      Value<double> subtotal,
      Value<String?> notes,
      Value<String?> metadata,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$TransactionItemsTableReferences
    extends
        BaseReferences<_$AppDatabase, $TransactionItemsTable, TransactionItem> {
  $$TransactionItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) => db
      .transactions
      .createAlias('transaction_items__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<String>('transaction_id')!;

    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $TransactionItemModifiersTable,
    List<TransactionItemModifier>
  >
  _transactionItemModifiersRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.transactionItemModifiers,
    aliasName:
        'transaction_items__id__transaction_item_modifiers__transaction_item_id',
  );

  $$TransactionItemModifiersTableProcessedTableManager
  get transactionItemModifiersRefs {
    final manager =
        $$TransactionItemModifiersTableTableManager(
          $_db,
          $_db.transactionItemModifiers,
        ).filter(
          (f) => f.transactionItemId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _transactionItemModifiersRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TransactionItemsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionItemsTable> {
  $$TransactionItemsTableFilterComposer({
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

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productItemId => $composableBuilder(
    column: $table.productItemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inventoryItemId => $composableBuilder(
    column: $table.inventoryItemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get variantGroupOptionId => $composableBuilder(
    column: $table.variantGroupOptionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productName => $composableBuilder(
    column: $table.productName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get discountType => $composableBuilder(
    column: $table.discountType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promoName => $composableBuilder(
    column: $table.promoName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get subtotal => $composableBuilder(
    column: $table.subtotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadata => $composableBuilder(
    column: $table.metadata,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionItemModifiersRefs(
    Expression<bool> Function($$TransactionItemModifiersTableFilterComposer f)
    f,
  ) {
    final $$TransactionItemModifiersTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionItemModifiers,
          getReferencedColumn: (t) => t.transactionItemId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionItemModifiersTableFilterComposer(
                $db: $db,
                $table: $db.transactionItemModifiers,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TransactionItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionItemsTable> {
  $$TransactionItemsTableOrderingComposer({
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

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productItemId => $composableBuilder(
    column: $table.productItemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inventoryItemId => $composableBuilder(
    column: $table.inventoryItemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get variantGroupOptionId => $composableBuilder(
    column: $table.variantGroupOptionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productName => $composableBuilder(
    column: $table.productName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get discountType => $composableBuilder(
    column: $table.discountType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promoName => $composableBuilder(
    column: $table.promoName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get subtotal => $composableBuilder(
    column: $table.subtotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadata => $composableBuilder(
    column: $table.metadata,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionItemsTable> {
  $$TransactionItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get productItemId => $composableBuilder(
    column: $table.productItemId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get inventoryItemId => $composableBuilder(
    column: $table.inventoryItemId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get variantGroupOptionId => $composableBuilder(
    column: $table.variantGroupOptionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get productName => $composableBuilder(
    column: $table.productName,
    builder: (column) => column,
  );

  GeneratedColumn<double> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<double> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumn<String> get discountType => $composableBuilder(
    column: $table.discountType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => column,
  );

  GeneratedColumn<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get promoName =>
      $composableBuilder(column: $table.promoName, builder: (column) => column);

  GeneratedColumn<double> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get metadata =>
      $composableBuilder(column: $table.metadata, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionItemModifiersRefs<T extends Object>(
    Expression<T> Function($$TransactionItemModifiersTableAnnotationComposer a)
    f,
  ) {
    final $$TransactionItemModifiersTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionItemModifiers,
          getReferencedColumn: (t) => t.transactionItemId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionItemModifiersTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionItemModifiers,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TransactionItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionItemsTable,
          TransactionItem,
          $$TransactionItemsTableFilterComposer,
          $$TransactionItemsTableOrderingComposer,
          $$TransactionItemsTableAnnotationComposer,
          $$TransactionItemsTableCreateCompanionBuilder,
          $$TransactionItemsTableUpdateCompanionBuilder,
          (TransactionItem, $$TransactionItemsTableReferences),
          TransactionItem,
          PrefetchHooks Function({
            bool transactionId,
            bool transactionItemModifiersRefs,
          })
        > {
  $$TransactionItemsTableTableManager(
    _$AppDatabase db,
    $TransactionItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> transactionId = const Value.absent(),
                Value<String?> productId = const Value.absent(),
                Value<String?> productItemId = const Value.absent(),
                Value<String?> inventoryItemId = const Value.absent(),
                Value<String?> variantGroupOptionId = const Value.absent(),
                Value<String> productName = const Value.absent(),
                Value<double> price = const Value.absent(),
                Value<double> qty = const Value.absent(),
                Value<String?> discountType = const Value.absent(),
                Value<double?> discountValue = const Value.absent(),
                Value<double> discountAmount = const Value.absent(),
                Value<String?> promoName = const Value.absent(),
                Value<double> subtotal = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> metadata = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionItemsCompanion(
                id: id,
                transactionId: transactionId,
                productId: productId,
                productItemId: productItemId,
                inventoryItemId: inventoryItemId,
                variantGroupOptionId: variantGroupOptionId,
                productName: productName,
                price: price,
                qty: qty,
                discountType: discountType,
                discountValue: discountValue,
                discountAmount: discountAmount,
                promoName: promoName,
                subtotal: subtotal,
                notes: notes,
                metadata: metadata,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String transactionId,
                Value<String?> productId = const Value.absent(),
                Value<String?> productItemId = const Value.absent(),
                Value<String?> inventoryItemId = const Value.absent(),
                Value<String?> variantGroupOptionId = const Value.absent(),
                required String productName,
                required double price,
                required double qty,
                Value<String?> discountType = const Value.absent(),
                Value<double?> discountValue = const Value.absent(),
                Value<double> discountAmount = const Value.absent(),
                Value<String?> promoName = const Value.absent(),
                required double subtotal,
                Value<String?> notes = const Value.absent(),
                Value<String?> metadata = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionItemsCompanion.insert(
                id: id,
                transactionId: transactionId,
                productId: productId,
                productItemId: productItemId,
                inventoryItemId: inventoryItemId,
                variantGroupOptionId: variantGroupOptionId,
                productName: productName,
                price: price,
                qty: qty,
                discountType: discountType,
                discountValue: discountValue,
                discountAmount: discountAmount,
                promoName: promoName,
                subtotal: subtotal,
                notes: notes,
                metadata: metadata,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TransactionItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({transactionId = false, transactionItemModifiersRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionItemModifiersRefs)
                      db.transactionItemModifiers,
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
                        if (transactionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.transactionId,
                                    referencedTable:
                                        $$TransactionItemsTableReferences
                                            ._transactionIdTable(db),
                                    referencedColumn:
                                        $$TransactionItemsTableReferences
                                            ._transactionIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionItemModifiersRefs)
                        await $_getPrefetchedData<
                          TransactionItem,
                          $TransactionItemsTable,
                          TransactionItemModifier
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionItemsTableReferences
                              ._transactionItemModifiersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionItemModifiersRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.transactionItemId == item.id,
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

typedef $$TransactionItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionItemsTable,
      TransactionItem,
      $$TransactionItemsTableFilterComposer,
      $$TransactionItemsTableOrderingComposer,
      $$TransactionItemsTableAnnotationComposer,
      $$TransactionItemsTableCreateCompanionBuilder,
      $$TransactionItemsTableUpdateCompanionBuilder,
      (TransactionItem, $$TransactionItemsTableReferences),
      TransactionItem,
      PrefetchHooks Function({
        bool transactionId,
        bool transactionItemModifiersRefs,
      })
    >;
typedef $$TransactionItemModifiersTableCreateCompanionBuilder =
    TransactionItemModifiersCompanion Function({
      required String id,
      required String transactionItemId,
      Value<String?> modifierOptionId,
      required String modifierName,
      Value<double> price,
      Value<double> qty,
      Value<int> rowid,
    });
typedef $$TransactionItemModifiersTableUpdateCompanionBuilder =
    TransactionItemModifiersCompanion Function({
      Value<String> id,
      Value<String> transactionItemId,
      Value<String?> modifierOptionId,
      Value<String> modifierName,
      Value<double> price,
      Value<double> qty,
      Value<int> rowid,
    });

final class $$TransactionItemModifiersTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TransactionItemModifiersTable,
          TransactionItemModifier
        > {
  $$TransactionItemModifiersTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TransactionItemsTable _transactionItemIdTable(
    _$AppDatabase db,
  ) => db.transactionItems.createAlias(
    'transaction_item_modifiers__transaction_item_id__transaction_items__id',
  );

  $$TransactionItemsTableProcessedTableManager get transactionItemId {
    final $_column = $_itemColumn<String>('transaction_item_id')!;

    final manager = $$TransactionItemsTableTableManager(
      $_db,
      $_db.transactionItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionItemModifiersTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionItemModifiersTable> {
  $$TransactionItemModifiersTableFilterComposer({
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

  ColumnFilters<String> get modifierOptionId => $composableBuilder(
    column: $table.modifierOptionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modifierName => $composableBuilder(
    column: $table.modifierName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnFilters(column),
  );

  $$TransactionItemsTableFilterComposer get transactionItemId {
    final $$TransactionItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionItemId,
      referencedTable: $db.transactionItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionItemsTableFilterComposer(
            $db: $db,
            $table: $db.transactionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionItemModifiersTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionItemModifiersTable> {
  $$TransactionItemModifiersTableOrderingComposer({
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

  ColumnOrderings<String> get modifierOptionId => $composableBuilder(
    column: $table.modifierOptionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modifierName => $composableBuilder(
    column: $table.modifierName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnOrderings(column),
  );

  $$TransactionItemsTableOrderingComposer get transactionItemId {
    final $$TransactionItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionItemId,
      referencedTable: $db.transactionItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionItemsTableOrderingComposer(
            $db: $db,
            $table: $db.transactionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionItemModifiersTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionItemModifiersTable> {
  $$TransactionItemModifiersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get modifierOptionId => $composableBuilder(
    column: $table.modifierOptionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get modifierName => $composableBuilder(
    column: $table.modifierName,
    builder: (column) => column,
  );

  GeneratedColumn<double> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<double> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  $$TransactionItemsTableAnnotationComposer get transactionItemId {
    final $$TransactionItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionItemId,
      referencedTable: $db.transactionItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionItemModifiersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionItemModifiersTable,
          TransactionItemModifier,
          $$TransactionItemModifiersTableFilterComposer,
          $$TransactionItemModifiersTableOrderingComposer,
          $$TransactionItemModifiersTableAnnotationComposer,
          $$TransactionItemModifiersTableCreateCompanionBuilder,
          $$TransactionItemModifiersTableUpdateCompanionBuilder,
          (TransactionItemModifier, $$TransactionItemModifiersTableReferences),
          TransactionItemModifier,
          PrefetchHooks Function({bool transactionItemId})
        > {
  $$TransactionItemModifiersTableTableManager(
    _$AppDatabase db,
    $TransactionItemModifiersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionItemModifiersTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$TransactionItemModifiersTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$TransactionItemModifiersTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> transactionItemId = const Value.absent(),
                Value<String?> modifierOptionId = const Value.absent(),
                Value<String> modifierName = const Value.absent(),
                Value<double> price = const Value.absent(),
                Value<double> qty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionItemModifiersCompanion(
                id: id,
                transactionItemId: transactionItemId,
                modifierOptionId: modifierOptionId,
                modifierName: modifierName,
                price: price,
                qty: qty,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String transactionItemId,
                Value<String?> modifierOptionId = const Value.absent(),
                required String modifierName,
                Value<double> price = const Value.absent(),
                Value<double> qty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionItemModifiersCompanion.insert(
                id: id,
                transactionItemId: transactionItemId,
                modifierOptionId: modifierOptionId,
                modifierName: modifierName,
                price: price,
                qty: qty,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TransactionItemModifiersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionItemId = false}) {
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
                    if (transactionItemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.transactionItemId,
                                referencedTable:
                                    $$TransactionItemModifiersTableReferences
                                        ._transactionItemIdTable(db),
                                referencedColumn:
                                    $$TransactionItemModifiersTableReferences
                                        ._transactionItemIdTable(db)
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

typedef $$TransactionItemModifiersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionItemModifiersTable,
      TransactionItemModifier,
      $$TransactionItemModifiersTableFilterComposer,
      $$TransactionItemModifiersTableOrderingComposer,
      $$TransactionItemModifiersTableAnnotationComposer,
      $$TransactionItemModifiersTableCreateCompanionBuilder,
      $$TransactionItemModifiersTableUpdateCompanionBuilder,
      (TransactionItemModifier, $$TransactionItemModifiersTableReferences),
      TransactionItemModifier,
      PrefetchHooks Function({bool transactionItemId})
    >;
typedef $$TransactionPaymentsTableCreateCompanionBuilder =
    TransactionPaymentsCompanion Function({
      required String id,
      required String transactionId,
      Value<String?> paymentMethodId,
      required double amount,
      Value<double> changeAmount,
      Value<String?> paymentReference,
      Value<DateTime> paidAt,
      Value<int> rowid,
    });
typedef $$TransactionPaymentsTableUpdateCompanionBuilder =
    TransactionPaymentsCompanion Function({
      Value<String> id,
      Value<String> transactionId,
      Value<String?> paymentMethodId,
      Value<double> amount,
      Value<double> changeAmount,
      Value<String?> paymentReference,
      Value<DateTime> paidAt,
      Value<int> rowid,
    });

final class $$TransactionPaymentsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TransactionPaymentsTable,
          TransactionPayment
        > {
  $$TransactionPaymentsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) => db
      .transactions
      .createAlias('transaction_payments__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<String>('transaction_id')!;

    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PaymentMethodsTable _paymentMethodIdTable(_$AppDatabase db) =>
      db.paymentMethods.createAlias(
        'transaction_payments__payment_method_id__payment_methods__id',
      );

  $$PaymentMethodsTableProcessedTableManager? get paymentMethodId {
    final $_column = $_itemColumn<String>('payment_method_id');
    if ($_column == null) return null;
    final manager = $$PaymentMethodsTableTableManager(
      $_db,
      $_db.paymentMethods,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paymentMethodIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionPaymentsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionPaymentsTable> {
  $$TransactionPaymentsTableFilterComposer({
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

  ColumnFilters<double> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get changeAmount => $composableBuilder(
    column: $table.changeAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentReference => $composableBuilder(
    column: $table.paymentReference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentMethodsTableFilterComposer get paymentMethodId {
    final $$PaymentMethodsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentMethodId,
      referencedTable: $db.paymentMethods,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaymentMethodsTableFilterComposer(
            $db: $db,
            $table: $db.paymentMethods,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionPaymentsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionPaymentsTable> {
  $$TransactionPaymentsTableOrderingComposer({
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

  ColumnOrderings<double> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get changeAmount => $composableBuilder(
    column: $table.changeAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentReference => $composableBuilder(
    column: $table.paymentReference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentMethodsTableOrderingComposer get paymentMethodId {
    final $$PaymentMethodsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentMethodId,
      referencedTable: $db.paymentMethods,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaymentMethodsTableOrderingComposer(
            $db: $db,
            $table: $db.paymentMethods,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionPaymentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionPaymentsTable> {
  $$TransactionPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<double> get changeAmount => $composableBuilder(
    column: $table.changeAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paymentReference => $composableBuilder(
    column: $table.paymentReference,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get paidAt =>
      $composableBuilder(column: $table.paidAt, builder: (column) => column);

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentMethodsTableAnnotationComposer get paymentMethodId {
    final $$PaymentMethodsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentMethodId,
      referencedTable: $db.paymentMethods,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaymentMethodsTableAnnotationComposer(
            $db: $db,
            $table: $db.paymentMethods,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionPaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionPaymentsTable,
          TransactionPayment,
          $$TransactionPaymentsTableFilterComposer,
          $$TransactionPaymentsTableOrderingComposer,
          $$TransactionPaymentsTableAnnotationComposer,
          $$TransactionPaymentsTableCreateCompanionBuilder,
          $$TransactionPaymentsTableUpdateCompanionBuilder,
          (TransactionPayment, $$TransactionPaymentsTableReferences),
          TransactionPayment,
          PrefetchHooks Function({bool transactionId, bool paymentMethodId})
        > {
  $$TransactionPaymentsTableTableManager(
    _$AppDatabase db,
    $TransactionPaymentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionPaymentsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$TransactionPaymentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> transactionId = const Value.absent(),
                Value<String?> paymentMethodId = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<double> changeAmount = const Value.absent(),
                Value<String?> paymentReference = const Value.absent(),
                Value<DateTime> paidAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionPaymentsCompanion(
                id: id,
                transactionId: transactionId,
                paymentMethodId: paymentMethodId,
                amount: amount,
                changeAmount: changeAmount,
                paymentReference: paymentReference,
                paidAt: paidAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String transactionId,
                Value<String?> paymentMethodId = const Value.absent(),
                required double amount,
                Value<double> changeAmount = const Value.absent(),
                Value<String?> paymentReference = const Value.absent(),
                Value<DateTime> paidAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionPaymentsCompanion.insert(
                id: id,
                transactionId: transactionId,
                paymentMethodId: paymentMethodId,
                amount: amount,
                changeAmount: changeAmount,
                paymentReference: paymentReference,
                paidAt: paidAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TransactionPaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({transactionId = false, paymentMethodId = false}) {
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
                        if (transactionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.transactionId,
                                    referencedTable:
                                        $$TransactionPaymentsTableReferences
                                            ._transactionIdTable(db),
                                    referencedColumn:
                                        $$TransactionPaymentsTableReferences
                                            ._transactionIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (paymentMethodId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.paymentMethodId,
                                    referencedTable:
                                        $$TransactionPaymentsTableReferences
                                            ._paymentMethodIdTable(db),
                                    referencedColumn:
                                        $$TransactionPaymentsTableReferences
                                            ._paymentMethodIdTable(db)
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

typedef $$TransactionPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionPaymentsTable,
      TransactionPayment,
      $$TransactionPaymentsTableFilterComposer,
      $$TransactionPaymentsTableOrderingComposer,
      $$TransactionPaymentsTableAnnotationComposer,
      $$TransactionPaymentsTableCreateCompanionBuilder,
      $$TransactionPaymentsTableUpdateCompanionBuilder,
      (TransactionPayment, $$TransactionPaymentsTableReferences),
      TransactionPayment,
      PrefetchHooks Function({bool transactionId, bool paymentMethodId})
    >;
typedef $$PromosTableCreateCompanionBuilder =
    PromosCompanion Function({
      required String id,
      required String name,
      Value<String?> description,
      required String promoType,
      required String targetType,
      required double discountValue,
      Value<double?> maxDiscount,
      Value<bool> appliesToAllOutlets,
      Value<String> status,
      Value<DateTime?> startDate,
      Value<DateTime?> endDate,
      Value<int> rowid,
    });
typedef $$PromosTableUpdateCompanionBuilder =
    PromosCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> description,
      Value<String> promoType,
      Value<String> targetType,
      Value<double> discountValue,
      Value<double?> maxDiscount,
      Value<bool> appliesToAllOutlets,
      Value<String> status,
      Value<DateTime?> startDate,
      Value<DateTime?> endDate,
      Value<int> rowid,
    });

final class $$PromosTableReferences
    extends BaseReferences<_$AppDatabase, $PromosTable, Promo> {
  $$PromosTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionPromosTable, List<TransactionPromo>>
  _transactionPromosRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionPromos,
        aliasName: 'promos__id__transaction_promos__promo_id',
      );

  $$TransactionPromosTableProcessedTableManager get transactionPromosRefs {
    final manager = $$TransactionPromosTableTableManager(
      $_db,
      $_db.transactionPromos,
    ).filter((f) => f.promoId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionPromosRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PromosTableFilterComposer
    extends Composer<_$AppDatabase, $PromosTable> {
  $$PromosTableFilterComposer({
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

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promoType => $composableBuilder(
    column: $table.promoType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetType => $composableBuilder(
    column: $table.targetType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxDiscount => $composableBuilder(
    column: $table.maxDiscount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get appliesToAllOutlets => $composableBuilder(
    column: $table.appliesToAllOutlets,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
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

  Expression<bool> transactionPromosRefs(
    Expression<bool> Function($$TransactionPromosTableFilterComposer f) f,
  ) {
    final $$TransactionPromosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionPromos,
      getReferencedColumn: (t) => t.promoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionPromosTableFilterComposer(
            $db: $db,
            $table: $db.transactionPromos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PromosTableOrderingComposer
    extends Composer<_$AppDatabase, $PromosTable> {
  $$PromosTableOrderingComposer({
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

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promoType => $composableBuilder(
    column: $table.promoType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetType => $composableBuilder(
    column: $table.targetType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxDiscount => $composableBuilder(
    column: $table.maxDiscount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get appliesToAllOutlets => $composableBuilder(
    column: $table.appliesToAllOutlets,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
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
}

class $$PromosTableAnnotationComposer
    extends Composer<_$AppDatabase, $PromosTable> {
  $$PromosTableAnnotationComposer({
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
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get promoType =>
      $composableBuilder(column: $table.promoType, builder: (column) => column);

  GeneratedColumn<String> get targetType => $composableBuilder(
    column: $table.targetType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => column,
  );

  GeneratedColumn<double> get maxDiscount => $composableBuilder(
    column: $table.maxDiscount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get appliesToAllOutlets => $composableBuilder(
    column: $table.appliesToAllOutlets,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  Expression<T> transactionPromosRefs<T extends Object>(
    Expression<T> Function($$TransactionPromosTableAnnotationComposer a) f,
  ) {
    final $$TransactionPromosTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionPromos,
          getReferencedColumn: (t) => t.promoId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionPromosTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionPromos,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PromosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PromosTable,
          Promo,
          $$PromosTableFilterComposer,
          $$PromosTableOrderingComposer,
          $$PromosTableAnnotationComposer,
          $$PromosTableCreateCompanionBuilder,
          $$PromosTableUpdateCompanionBuilder,
          (Promo, $$PromosTableReferences),
          Promo,
          PrefetchHooks Function({bool transactionPromosRefs})
        > {
  $$PromosTableTableManager(_$AppDatabase db, $PromosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PromosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PromosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PromosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> promoType = const Value.absent(),
                Value<String> targetType = const Value.absent(),
                Value<double> discountValue = const Value.absent(),
                Value<double?> maxDiscount = const Value.absent(),
                Value<bool> appliesToAllOutlets = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> startDate = const Value.absent(),
                Value<DateTime?> endDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PromosCompanion(
                id: id,
                name: name,
                description: description,
                promoType: promoType,
                targetType: targetType,
                discountValue: discountValue,
                maxDiscount: maxDiscount,
                appliesToAllOutlets: appliesToAllOutlets,
                status: status,
                startDate: startDate,
                endDate: endDate,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> description = const Value.absent(),
                required String promoType,
                required String targetType,
                required double discountValue,
                Value<double?> maxDiscount = const Value.absent(),
                Value<bool> appliesToAllOutlets = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> startDate = const Value.absent(),
                Value<DateTime?> endDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PromosCompanion.insert(
                id: id,
                name: name,
                description: description,
                promoType: promoType,
                targetType: targetType,
                discountValue: discountValue,
                maxDiscount: maxDiscount,
                appliesToAllOutlets: appliesToAllOutlets,
                status: status,
                startDate: startDate,
                endDate: endDate,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$PromosTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({transactionPromosRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (transactionPromosRefs) db.transactionPromos,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (transactionPromosRefs)
                    await $_getPrefetchedData<
                      Promo,
                      $PromosTable,
                      TransactionPromo
                    >(
                      currentTable: table,
                      referencedTable: $$PromosTableReferences
                          ._transactionPromosRefsTable(db),
                      managerFromTypedResult: (p0) => $$PromosTableReferences(
                        db,
                        table,
                        p0,
                      ).transactionPromosRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.promoId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PromosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PromosTable,
      Promo,
      $$PromosTableFilterComposer,
      $$PromosTableOrderingComposer,
      $$PromosTableAnnotationComposer,
      $$PromosTableCreateCompanionBuilder,
      $$PromosTableUpdateCompanionBuilder,
      (Promo, $$PromosTableReferences),
      Promo,
      PrefetchHooks Function({bool transactionPromosRefs})
    >;
typedef $$TransactionPromosTableCreateCompanionBuilder =
    TransactionPromosCompanion Function({
      required String id,
      required String transactionId,
      Value<String?> promoId,
      required String promoName,
      Value<String?> promoCode,
      required String discountType,
      Value<double> discountValue,
      Value<double> discountAmount,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$TransactionPromosTableUpdateCompanionBuilder =
    TransactionPromosCompanion Function({
      Value<String> id,
      Value<String> transactionId,
      Value<String?> promoId,
      Value<String> promoName,
      Value<String?> promoCode,
      Value<String> discountType,
      Value<double> discountValue,
      Value<double> discountAmount,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$TransactionPromosTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TransactionPromosTable,
          TransactionPromo
        > {
  $$TransactionPromosTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) => db
      .transactions
      .createAlias('transaction_promos__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<String>('transaction_id')!;

    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PromosTable _promoIdTable(_$AppDatabase db) =>
      db.promos.createAlias('transaction_promos__promo_id__promos__id');

  $$PromosTableProcessedTableManager? get promoId {
    final $_column = $_itemColumn<String>('promo_id');
    if ($_column == null) return null;
    final manager = $$PromosTableTableManager(
      $_db,
      $_db.promos,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_promoIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionPromosTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionPromosTable> {
  $$TransactionPromosTableFilterComposer({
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

  ColumnFilters<String> get promoName => $composableBuilder(
    column: $table.promoName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promoCode => $composableBuilder(
    column: $table.promoCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get discountType => $composableBuilder(
    column: $table.discountType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PromosTableFilterComposer get promoId {
    final $$PromosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.promoId,
      referencedTable: $db.promos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PromosTableFilterComposer(
            $db: $db,
            $table: $db.promos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionPromosTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionPromosTable> {
  $$TransactionPromosTableOrderingComposer({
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

  ColumnOrderings<String> get promoName => $composableBuilder(
    column: $table.promoName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promoCode => $composableBuilder(
    column: $table.promoCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get discountType => $composableBuilder(
    column: $table.discountType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PromosTableOrderingComposer get promoId {
    final $$PromosTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.promoId,
      referencedTable: $db.promos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PromosTableOrderingComposer(
            $db: $db,
            $table: $db.promos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionPromosTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionPromosTable> {
  $$TransactionPromosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get promoName =>
      $composableBuilder(column: $table.promoName, builder: (column) => column);

  GeneratedColumn<String> get promoCode =>
      $composableBuilder(column: $table.promoCode, builder: (column) => column);

  GeneratedColumn<String> get discountType => $composableBuilder(
    column: $table.discountType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get discountValue => $composableBuilder(
    column: $table.discountValue,
    builder: (column) => column,
  );

  GeneratedColumn<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PromosTableAnnotationComposer get promoId {
    final $$PromosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.promoId,
      referencedTable: $db.promos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PromosTableAnnotationComposer(
            $db: $db,
            $table: $db.promos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionPromosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionPromosTable,
          TransactionPromo,
          $$TransactionPromosTableFilterComposer,
          $$TransactionPromosTableOrderingComposer,
          $$TransactionPromosTableAnnotationComposer,
          $$TransactionPromosTableCreateCompanionBuilder,
          $$TransactionPromosTableUpdateCompanionBuilder,
          (TransactionPromo, $$TransactionPromosTableReferences),
          TransactionPromo,
          PrefetchHooks Function({bool transactionId, bool promoId})
        > {
  $$TransactionPromosTableTableManager(
    _$AppDatabase db,
    $TransactionPromosTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionPromosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionPromosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionPromosTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> transactionId = const Value.absent(),
                Value<String?> promoId = const Value.absent(),
                Value<String> promoName = const Value.absent(),
                Value<String?> promoCode = const Value.absent(),
                Value<String> discountType = const Value.absent(),
                Value<double> discountValue = const Value.absent(),
                Value<double> discountAmount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionPromosCompanion(
                id: id,
                transactionId: transactionId,
                promoId: promoId,
                promoName: promoName,
                promoCode: promoCode,
                discountType: discountType,
                discountValue: discountValue,
                discountAmount: discountAmount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String transactionId,
                Value<String?> promoId = const Value.absent(),
                required String promoName,
                Value<String?> promoCode = const Value.absent(),
                required String discountType,
                Value<double> discountValue = const Value.absent(),
                Value<double> discountAmount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionPromosCompanion.insert(
                id: id,
                transactionId: transactionId,
                promoId: promoId,
                promoName: promoName,
                promoCode: promoCode,
                discountType: discountType,
                discountValue: discountValue,
                discountAmount: discountAmount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TransactionPromosTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionId = false, promoId = false}) {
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
                    if (transactionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.transactionId,
                                referencedTable:
                                    $$TransactionPromosTableReferences
                                        ._transactionIdTable(db),
                                referencedColumn:
                                    $$TransactionPromosTableReferences
                                        ._transactionIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (promoId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.promoId,
                                referencedTable:
                                    $$TransactionPromosTableReferences
                                        ._promoIdTable(db),
                                referencedColumn:
                                    $$TransactionPromosTableReferences
                                        ._promoIdTable(db)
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

typedef $$TransactionPromosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionPromosTable,
      TransactionPromo,
      $$TransactionPromosTableFilterComposer,
      $$TransactionPromosTableOrderingComposer,
      $$TransactionPromosTableAnnotationComposer,
      $$TransactionPromosTableCreateCompanionBuilder,
      $$TransactionPromosTableUpdateCompanionBuilder,
      (TransactionPromo, $$TransactionPromosTableReferences),
      TransactionPromo,
      PrefetchHooks Function({bool transactionId, bool promoId})
    >;
typedef $$EmployeesTableCreateCompanionBuilder =
    EmployeesCompanion Function({
      required String id,
      required String name,
      Value<String?> email,
      Value<String?> pin,
      Value<String?> photo,
      Value<String?> role,
      Value<String?> permissions,
      Value<bool> isRootUser,
      Value<int> rowid,
    });
typedef $$EmployeesTableUpdateCompanionBuilder =
    EmployeesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> email,
      Value<String?> pin,
      Value<String?> photo,
      Value<String?> role,
      Value<String?> permissions,
      Value<bool> isRootUser,
      Value<int> rowid,
    });

class $$EmployeesTableFilterComposer
    extends Composer<_$AppDatabase, $EmployeesTable> {
  $$EmployeesTableFilterComposer({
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

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pin => $composableBuilder(
    column: $table.pin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get permissions => $composableBuilder(
    column: $table.permissions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRootUser => $composableBuilder(
    column: $table.isRootUser,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EmployeesTableOrderingComposer
    extends Composer<_$AppDatabase, $EmployeesTable> {
  $$EmployeesTableOrderingComposer({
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

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pin => $composableBuilder(
    column: $table.pin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get permissions => $composableBuilder(
    column: $table.permissions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRootUser => $composableBuilder(
    column: $table.isRootUser,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EmployeesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EmployeesTable> {
  $$EmployeesTableAnnotationComposer({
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

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get pin =>
      $composableBuilder(column: $table.pin, builder: (column) => column);

  GeneratedColumn<String> get photo =>
      $composableBuilder(column: $table.photo, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get permissions => $composableBuilder(
    column: $table.permissions,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isRootUser => $composableBuilder(
    column: $table.isRootUser,
    builder: (column) => column,
  );
}

class $$EmployeesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EmployeesTable,
          Employee,
          $$EmployeesTableFilterComposer,
          $$EmployeesTableOrderingComposer,
          $$EmployeesTableAnnotationComposer,
          $$EmployeesTableCreateCompanionBuilder,
          $$EmployeesTableUpdateCompanionBuilder,
          (Employee, BaseReferences<_$AppDatabase, $EmployeesTable, Employee>),
          Employee,
          PrefetchHooks Function()
        > {
  $$EmployeesTableTableManager(_$AppDatabase db, $EmployeesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EmployeesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EmployeesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EmployeesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> pin = const Value.absent(),
                Value<String?> photo = const Value.absent(),
                Value<String?> role = const Value.absent(),
                Value<String?> permissions = const Value.absent(),
                Value<bool> isRootUser = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EmployeesCompanion(
                id: id,
                name: name,
                email: email,
                pin: pin,
                photo: photo,
                role: role,
                permissions: permissions,
                isRootUser: isRootUser,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> email = const Value.absent(),
                Value<String?> pin = const Value.absent(),
                Value<String?> photo = const Value.absent(),
                Value<String?> role = const Value.absent(),
                Value<String?> permissions = const Value.absent(),
                Value<bool> isRootUser = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EmployeesCompanion.insert(
                id: id,
                name: name,
                email: email,
                pin: pin,
                photo: photo,
                role: role,
                permissions: permissions,
                isRootUser: isRootUser,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EmployeesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EmployeesTable,
      Employee,
      $$EmployeesTableFilterComposer,
      $$EmployeesTableOrderingComposer,
      $$EmployeesTableAnnotationComposer,
      $$EmployeesTableCreateCompanionBuilder,
      $$EmployeesTableUpdateCompanionBuilder,
      (Employee, BaseReferences<_$AppDatabase, $EmployeesTable, Employee>),
      Employee,
      PrefetchHooks Function()
    >;
typedef $$CustomersTableCreateCompanionBuilder =
    CustomersCompanion Function({
      required String id,
      required String name,
      Value<String?> phone,
      Value<String?> email,
      Value<String?> code,
      Value<int> rowid,
    });
typedef $$CustomersTableUpdateCompanionBuilder =
    CustomersCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> phone,
      Value<String?> email,
      Value<String?> code,
      Value<int> rowid,
    });

class $$CustomersTableFilterComposer
    extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableFilterComposer({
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

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CustomersTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableOrderingComposer({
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

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableAnnotationComposer({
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

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);
}

class $$CustomersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomersTable,
          Customer,
          $$CustomersTableFilterComposer,
          $$CustomersTableOrderingComposer,
          $$CustomersTableAnnotationComposer,
          $$CustomersTableCreateCompanionBuilder,
          $$CustomersTableUpdateCompanionBuilder,
          (Customer, BaseReferences<_$AppDatabase, $CustomersTable, Customer>),
          Customer,
          PrefetchHooks Function()
        > {
  $$CustomersTableTableManager(_$AppDatabase db, $CustomersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> code = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomersCompanion(
                id: id,
                name: name,
                phone: phone,
                email: email,
                code: code,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> phone = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> code = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomersCompanion.insert(
                id: id,
                name: name,
                phone: phone,
                email: email,
                code: code,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomersTable,
      Customer,
      $$CustomersTableFilterComposer,
      $$CustomersTableOrderingComposer,
      $$CustomersTableAnnotationComposer,
      $$CustomersTableCreateCompanionBuilder,
      $$CustomersTableUpdateCompanionBuilder,
      (Customer, BaseReferences<_$AppDatabase, $CustomersTable, Customer>),
      Customer,
      PrefetchHooks Function()
    >;
typedef $$HeldTransactionsTableCreateCompanionBuilder =
    HeldTransactionsCompanion Function({
      required String id,
      required String outletId,
      required String holdLabel,
      Value<String?> customerName,
      Value<String?> tableNumber,
      required double subtotal,
      Value<double> discountAmount,
      Value<double> taxAmount,
      Value<double> serviceChargeAmount,
      required double total,
      required String cartPayload,
      Value<String?> notes,
      required DateTime heldAt,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$HeldTransactionsTableUpdateCompanionBuilder =
    HeldTransactionsCompanion Function({
      Value<String> id,
      Value<String> outletId,
      Value<String> holdLabel,
      Value<String?> customerName,
      Value<String?> tableNumber,
      Value<double> subtotal,
      Value<double> discountAmount,
      Value<double> taxAmount,
      Value<double> serviceChargeAmount,
      Value<double> total,
      Value<String> cartPayload,
      Value<String?> notes,
      Value<DateTime> heldAt,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$HeldTransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $HeldTransactionsTable> {
  $$HeldTransactionsTableFilterComposer({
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

  ColumnFilters<String> get outletId => $composableBuilder(
    column: $table.outletId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get holdLabel => $composableBuilder(
    column: $table.holdLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tableNumber => $composableBuilder(
    column: $table.tableNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get subtotal => $composableBuilder(
    column: $table.subtotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get taxAmount => $composableBuilder(
    column: $table.taxAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get serviceChargeAmount => $composableBuilder(
    column: $table.serviceChargeAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cartPayload => $composableBuilder(
    column: $table.cartPayload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get heldAt => $composableBuilder(
    column: $table.heldAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HeldTransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $HeldTransactionsTable> {
  $$HeldTransactionsTableOrderingComposer({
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

  ColumnOrderings<String> get outletId => $composableBuilder(
    column: $table.outletId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get holdLabel => $composableBuilder(
    column: $table.holdLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tableNumber => $composableBuilder(
    column: $table.tableNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get subtotal => $composableBuilder(
    column: $table.subtotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get taxAmount => $composableBuilder(
    column: $table.taxAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get serviceChargeAmount => $composableBuilder(
    column: $table.serviceChargeAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cartPayload => $composableBuilder(
    column: $table.cartPayload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get heldAt => $composableBuilder(
    column: $table.heldAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HeldTransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HeldTransactionsTable> {
  $$HeldTransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get outletId =>
      $composableBuilder(column: $table.outletId, builder: (column) => column);

  GeneratedColumn<String> get holdLabel =>
      $composableBuilder(column: $table.holdLabel, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tableNumber => $composableBuilder(
    column: $table.tableNumber,
    builder: (column) => column,
  );

  GeneratedColumn<double> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => column);

  GeneratedColumn<double> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => column,
  );

  GeneratedColumn<double> get taxAmount =>
      $composableBuilder(column: $table.taxAmount, builder: (column) => column);

  GeneratedColumn<double> get serviceChargeAmount => $composableBuilder(
    column: $table.serviceChargeAmount,
    builder: (column) => column,
  );

  GeneratedColumn<double> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<String> get cartPayload => $composableBuilder(
    column: $table.cartPayload,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get heldAt =>
      $composableBuilder(column: $table.heldAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$HeldTransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HeldTransactionsTable,
          HeldTransaction,
          $$HeldTransactionsTableFilterComposer,
          $$HeldTransactionsTableOrderingComposer,
          $$HeldTransactionsTableAnnotationComposer,
          $$HeldTransactionsTableCreateCompanionBuilder,
          $$HeldTransactionsTableUpdateCompanionBuilder,
          (
            HeldTransaction,
            BaseReferences<
              _$AppDatabase,
              $HeldTransactionsTable,
              HeldTransaction
            >,
          ),
          HeldTransaction,
          PrefetchHooks Function()
        > {
  $$HeldTransactionsTableTableManager(
    _$AppDatabase db,
    $HeldTransactionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HeldTransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HeldTransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HeldTransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> outletId = const Value.absent(),
                Value<String> holdLabel = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<String?> tableNumber = const Value.absent(),
                Value<double> subtotal = const Value.absent(),
                Value<double> discountAmount = const Value.absent(),
                Value<double> taxAmount = const Value.absent(),
                Value<double> serviceChargeAmount = const Value.absent(),
                Value<double> total = const Value.absent(),
                Value<String> cartPayload = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> heldAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HeldTransactionsCompanion(
                id: id,
                outletId: outletId,
                holdLabel: holdLabel,
                customerName: customerName,
                tableNumber: tableNumber,
                subtotal: subtotal,
                discountAmount: discountAmount,
                taxAmount: taxAmount,
                serviceChargeAmount: serviceChargeAmount,
                total: total,
                cartPayload: cartPayload,
                notes: notes,
                heldAt: heldAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String outletId,
                required String holdLabel,
                Value<String?> customerName = const Value.absent(),
                Value<String?> tableNumber = const Value.absent(),
                required double subtotal,
                Value<double> discountAmount = const Value.absent(),
                Value<double> taxAmount = const Value.absent(),
                Value<double> serviceChargeAmount = const Value.absent(),
                required double total,
                required String cartPayload,
                Value<String?> notes = const Value.absent(),
                required DateTime heldAt,
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HeldTransactionsCompanion.insert(
                id: id,
                outletId: outletId,
                holdLabel: holdLabel,
                customerName: customerName,
                tableNumber: tableNumber,
                subtotal: subtotal,
                discountAmount: discountAmount,
                taxAmount: taxAmount,
                serviceChargeAmount: serviceChargeAmount,
                total: total,
                cartPayload: cartPayload,
                notes: notes,
                heldAt: heldAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HeldTransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HeldTransactionsTable,
      HeldTransaction,
      $$HeldTransactionsTableFilterComposer,
      $$HeldTransactionsTableOrderingComposer,
      $$HeldTransactionsTableAnnotationComposer,
      $$HeldTransactionsTableCreateCompanionBuilder,
      $$HeldTransactionsTableUpdateCompanionBuilder,
      (
        HeldTransaction,
        BaseReferences<_$AppDatabase, $HeldTransactionsTable, HeldTransaction>,
      ),
      HeldTransaction,
      PrefetchHooks Function()
    >;
typedef $$SyncOutboxTableCreateCompanionBuilder =
    SyncOutboxCompanion Function({
      Value<int> sequence,
      required String idempotencyKey,
      required String operationType,
      required String entityId,
      required String payloadJson,
      required DateTime occurredAt,
      Value<String> status,
      Value<int> attempts,
      Value<DateTime?> nextRetryAt,
      Value<String?> lastErrorCode,
      Value<String?> lastErrorMessage,
      Value<DateTime> createdAt,
      Value<DateTime?> syncedAt,
    });
typedef $$SyncOutboxTableUpdateCompanionBuilder =
    SyncOutboxCompanion Function({
      Value<int> sequence,
      Value<String> idempotencyKey,
      Value<String> operationType,
      Value<String> entityId,
      Value<String> payloadJson,
      Value<DateTime> occurredAt,
      Value<String> status,
      Value<int> attempts,
      Value<DateTime?> nextRetryAt,
      Value<String?> lastErrorCode,
      Value<String?> lastErrorMessage,
      Value<DateTime> createdAt,
      Value<DateTime?> syncedAt,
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
  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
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
  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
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
  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$SyncOutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncOutboxTable,
          SyncOutboxEntry,
          $$SyncOutboxTableFilterComposer,
          $$SyncOutboxTableOrderingComposer,
          $$SyncOutboxTableAnnotationComposer,
          $$SyncOutboxTableCreateCompanionBuilder,
          $$SyncOutboxTableUpdateCompanionBuilder,
          (
            SyncOutboxEntry,
            BaseReferences<_$AppDatabase, $SyncOutboxTable, SyncOutboxEntry>,
          ),
          SyncOutboxEntry,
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
                Value<int> sequence = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<String> operationType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<String?> lastErrorMessage = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
              }) => SyncOutboxCompanion(
                sequence: sequence,
                idempotencyKey: idempotencyKey,
                operationType: operationType,
                entityId: entityId,
                payloadJson: payloadJson,
                occurredAt: occurredAt,
                status: status,
                attempts: attempts,
                nextRetryAt: nextRetryAt,
                lastErrorCode: lastErrorCode,
                lastErrorMessage: lastErrorMessage,
                createdAt: createdAt,
                syncedAt: syncedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                required String idempotencyKey,
                required String operationType,
                required String entityId,
                required String payloadJson,
                required DateTime occurredAt,
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<String?> lastErrorMessage = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
              }) => SyncOutboxCompanion.insert(
                sequence: sequence,
                idempotencyKey: idempotencyKey,
                operationType: operationType,
                entityId: entityId,
                payloadJson: payloadJson,
                occurredAt: occurredAt,
                status: status,
                attempts: attempts,
                nextRetryAt: nextRetryAt,
                lastErrorCode: lastErrorCode,
                lastErrorMessage: lastErrorMessage,
                createdAt: createdAt,
                syncedAt: syncedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncOutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncOutboxTable,
      SyncOutboxEntry,
      $$SyncOutboxTableFilterComposer,
      $$SyncOutboxTableOrderingComposer,
      $$SyncOutboxTableAnnotationComposer,
      $$SyncOutboxTableCreateCompanionBuilder,
      $$SyncOutboxTableUpdateCompanionBuilder,
      (
        SyncOutboxEntry,
        BaseReferences<_$AppDatabase, $SyncOutboxTable, SyncOutboxEntry>,
      ),
      SyncOutboxEntry,
      PrefetchHooks Function()
    >;
typedef $$LocalStockReservationsTableCreateCompanionBuilder =
    LocalStockReservationsCompanion Function({
      required String id,
      required String outboxKey,
      required String inventoryItemId,
      required double deltaQty,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$LocalStockReservationsTableUpdateCompanionBuilder =
    LocalStockReservationsCompanion Function({
      Value<String> id,
      Value<String> outboxKey,
      Value<String> inventoryItemId,
      Value<double> deltaQty,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$LocalStockReservationsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalStockReservationsTable> {
  $$LocalStockReservationsTableFilterComposer({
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

  ColumnFilters<String> get outboxKey => $composableBuilder(
    column: $table.outboxKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inventoryItemId => $composableBuilder(
    column: $table.inventoryItemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get deltaQty => $composableBuilder(
    column: $table.deltaQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalStockReservationsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalStockReservationsTable> {
  $$LocalStockReservationsTableOrderingComposer({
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

  ColumnOrderings<String> get outboxKey => $composableBuilder(
    column: $table.outboxKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inventoryItemId => $composableBuilder(
    column: $table.inventoryItemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get deltaQty => $composableBuilder(
    column: $table.deltaQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalStockReservationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalStockReservationsTable> {
  $$LocalStockReservationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get outboxKey =>
      $composableBuilder(column: $table.outboxKey, builder: (column) => column);

  GeneratedColumn<String> get inventoryItemId => $composableBuilder(
    column: $table.inventoryItemId,
    builder: (column) => column,
  );

  GeneratedColumn<double> get deltaQty =>
      $composableBuilder(column: $table.deltaQty, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$LocalStockReservationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalStockReservationsTable,
          LocalStockReservation,
          $$LocalStockReservationsTableFilterComposer,
          $$LocalStockReservationsTableOrderingComposer,
          $$LocalStockReservationsTableAnnotationComposer,
          $$LocalStockReservationsTableCreateCompanionBuilder,
          $$LocalStockReservationsTableUpdateCompanionBuilder,
          (
            LocalStockReservation,
            BaseReferences<
              _$AppDatabase,
              $LocalStockReservationsTable,
              LocalStockReservation
            >,
          ),
          LocalStockReservation,
          PrefetchHooks Function()
        > {
  $$LocalStockReservationsTableTableManager(
    _$AppDatabase db,
    $LocalStockReservationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalStockReservationsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocalStockReservationsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalStockReservationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> outboxKey = const Value.absent(),
                Value<String> inventoryItemId = const Value.absent(),
                Value<double> deltaQty = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalStockReservationsCompanion(
                id: id,
                outboxKey: outboxKey,
                inventoryItemId: inventoryItemId,
                deltaQty: deltaQty,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String outboxKey,
                required String inventoryItemId,
                required double deltaQty,
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalStockReservationsCompanion.insert(
                id: id,
                outboxKey: outboxKey,
                inventoryItemId: inventoryItemId,
                deltaQty: deltaQty,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalStockReservationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalStockReservationsTable,
      LocalStockReservation,
      $$LocalStockReservationsTableFilterComposer,
      $$LocalStockReservationsTableOrderingComposer,
      $$LocalStockReservationsTableAnnotationComposer,
      $$LocalStockReservationsTableCreateCompanionBuilder,
      $$LocalStockReservationsTableUpdateCompanionBuilder,
      (
        LocalStockReservation,
        BaseReferences<
          _$AppDatabase,
          $LocalStockReservationsTable,
          LocalStockReservation
        >,
      ),
      LocalStockReservation,
      PrefetchHooks Function()
    >;
typedef $$SyncStatesTableCreateCompanionBuilder =
    SyncStatesCompanion Function({
      required String key,
      Value<String?> serverCursor,
      Value<DateTime?> lastFullSyncAt,
      Value<DateTime?> lastSuccessSyncAt,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $$SyncStatesTableUpdateCompanionBuilder =
    SyncStatesCompanion Function({
      Value<String> key,
      Value<String?> serverCursor,
      Value<DateTime?> lastFullSyncAt,
      Value<DateTime?> lastSuccessSyncAt,
      Value<String?> lastError,
      Value<int> rowid,
    });

class $$SyncStatesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableFilterComposer({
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

  ColumnFilters<String> get serverCursor => $composableBuilder(
    column: $table.serverCursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastFullSyncAt => $composableBuilder(
    column: $table.lastFullSyncAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSuccessSyncAt => $composableBuilder(
    column: $table.lastSuccessSyncAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableOrderingComposer({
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

  ColumnOrderings<String> get serverCursor => $composableBuilder(
    column: $table.serverCursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastFullSyncAt => $composableBuilder(
    column: $table.lastFullSyncAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSuccessSyncAt => $composableBuilder(
    column: $table.lastSuccessSyncAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get serverCursor => $composableBuilder(
    column: $table.serverCursor,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastFullSyncAt => $composableBuilder(
    column: $table.lastFullSyncAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSuccessSyncAt => $composableBuilder(
    column: $table.lastSuccessSyncAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$SyncStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStatesTable,
          SyncStateEntry,
          $$SyncStatesTableFilterComposer,
          $$SyncStatesTableOrderingComposer,
          $$SyncStatesTableAnnotationComposer,
          $$SyncStatesTableCreateCompanionBuilder,
          $$SyncStatesTableUpdateCompanionBuilder,
          (
            SyncStateEntry,
            BaseReferences<_$AppDatabase, $SyncStatesTable, SyncStateEntry>,
          ),
          SyncStateEntry,
          PrefetchHooks Function()
        > {
  $$SyncStatesTableTableManager(_$AppDatabase db, $SyncStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String?> serverCursor = const Value.absent(),
                Value<DateTime?> lastFullSyncAt = const Value.absent(),
                Value<DateTime?> lastSuccessSyncAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStatesCompanion(
                key: key,
                serverCursor: serverCursor,
                lastFullSyncAt: lastFullSyncAt,
                lastSuccessSyncAt: lastSuccessSyncAt,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                Value<String?> serverCursor = const Value.absent(),
                Value<DateTime?> lastFullSyncAt = const Value.absent(),
                Value<DateTime?> lastSuccessSyncAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStatesCompanion.insert(
                key: key,
                serverCursor: serverCursor,
                lastFullSyncAt: lastFullSyncAt,
                lastSuccessSyncAt: lastSuccessSyncAt,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStatesTable,
      SyncStateEntry,
      $$SyncStatesTableFilterComposer,
      $$SyncStatesTableOrderingComposer,
      $$SyncStatesTableAnnotationComposer,
      $$SyncStatesTableCreateCompanionBuilder,
      $$SyncStatesTableUpdateCompanionBuilder,
      (
        SyncStateEntry,
        BaseReferences<_$AppDatabase, $SyncStatesTable, SyncStateEntry>,
      ),
      SyncStateEntry,
      PrefetchHooks Function()
    >;
typedef $$SyncActivityLogsTableCreateCompanionBuilder =
    SyncActivityLogsCompanion Function({
      Value<int> id,
      required String triggerSource,
      required String status,
      Value<int> pushedCount,
      Value<int> failedCount,
      Value<String> pulledSummary,
      Value<int> durationMs,
      Value<String?> errorMessage,
      Value<DateTime> createdAt,
    });
typedef $$SyncActivityLogsTableUpdateCompanionBuilder =
    SyncActivityLogsCompanion Function({
      Value<int> id,
      Value<String> triggerSource,
      Value<String> status,
      Value<int> pushedCount,
      Value<int> failedCount,
      Value<String> pulledSummary,
      Value<int> durationMs,
      Value<String?> errorMessage,
      Value<DateTime> createdAt,
    });

class $$SyncActivityLogsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncActivityLogsTable> {
  $$SyncActivityLogsTableFilterComposer({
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

  ColumnFilters<String> get triggerSource => $composableBuilder(
    column: $table.triggerSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pushedCount => $composableBuilder(
    column: $table.pushedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failedCount => $composableBuilder(
    column: $table.failedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pulledSummary => $composableBuilder(
    column: $table.pulledSummary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncActivityLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncActivityLogsTable> {
  $$SyncActivityLogsTableOrderingComposer({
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

  ColumnOrderings<String> get triggerSource => $composableBuilder(
    column: $table.triggerSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pushedCount => $composableBuilder(
    column: $table.pushedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failedCount => $composableBuilder(
    column: $table.failedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pulledSummary => $composableBuilder(
    column: $table.pulledSummary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncActivityLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncActivityLogsTable> {
  $$SyncActivityLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get triggerSource => $composableBuilder(
    column: $table.triggerSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get pushedCount => $composableBuilder(
    column: $table.pushedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get failedCount => $composableBuilder(
    column: $table.failedCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pulledSummary => $composableBuilder(
    column: $table.pulledSummary,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SyncActivityLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncActivityLogsTable,
          SyncActivityLog,
          $$SyncActivityLogsTableFilterComposer,
          $$SyncActivityLogsTableOrderingComposer,
          $$SyncActivityLogsTableAnnotationComposer,
          $$SyncActivityLogsTableCreateCompanionBuilder,
          $$SyncActivityLogsTableUpdateCompanionBuilder,
          (
            SyncActivityLog,
            BaseReferences<
              _$AppDatabase,
              $SyncActivityLogsTable,
              SyncActivityLog
            >,
          ),
          SyncActivityLog,
          PrefetchHooks Function()
        > {
  $$SyncActivityLogsTableTableManager(
    _$AppDatabase db,
    $SyncActivityLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncActivityLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncActivityLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncActivityLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> triggerSource = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> pushedCount = const Value.absent(),
                Value<int> failedCount = const Value.absent(),
                Value<String> pulledSummary = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SyncActivityLogsCompanion(
                id: id,
                triggerSource: triggerSource,
                status: status,
                pushedCount: pushedCount,
                failedCount: failedCount,
                pulledSummary: pulledSummary,
                durationMs: durationMs,
                errorMessage: errorMessage,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String triggerSource,
                required String status,
                Value<int> pushedCount = const Value.absent(),
                Value<int> failedCount = const Value.absent(),
                Value<String> pulledSummary = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SyncActivityLogsCompanion.insert(
                id: id,
                triggerSource: triggerSource,
                status: status,
                pushedCount: pushedCount,
                failedCount: failedCount,
                pulledSummary: pulledSummary,
                durationMs: durationMs,
                errorMessage: errorMessage,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncActivityLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncActivityLogsTable,
      SyncActivityLog,
      $$SyncActivityLogsTableFilterComposer,
      $$SyncActivityLogsTableOrderingComposer,
      $$SyncActivityLogsTableAnnotationComposer,
      $$SyncActivityLogsTableCreateCompanionBuilder,
      $$SyncActivityLogsTableUpdateCompanionBuilder,
      (
        SyncActivityLog,
        BaseReferences<_$AppDatabase, $SyncActivityLogsTable, SyncActivityLog>,
      ),
      SyncActivityLog,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProductsTableTableManager get products =>
      $$ProductsTableTableManager(_db, _db.products);
  $$ProductCategoriesTableTableManager get productCategories =>
      $$ProductCategoriesTableTableManager(_db, _db.productCategories);
  $$VariantGroupsTableTableManager get variantGroups =>
      $$VariantGroupsTableTableManager(_db, _db.variantGroups);
  $$VariantGroupOptionsTableTableManager get variantGroupOptions =>
      $$VariantGroupOptionsTableTableManager(_db, _db.variantGroupOptions);
  $$ProductItemsTableTableManager get productItems =>
      $$ProductItemsTableTableManager(_db, _db.productItems);
  $$ProductItemVariantGroupOptionsTableTableManager
  get productItemVariantGroupOptions =>
      $$ProductItemVariantGroupOptionsTableTableManager(
        _db,
        _db.productItemVariantGroupOptions,
      );
  $$InventoriesTableTableManager get inventories =>
      $$InventoriesTableTableManager(_db, _db.inventories);
  $$InventoryItemVariantGroupOptionsTableTableManager
  get inventoryItemVariantGroupOptions =>
      $$InventoryItemVariantGroupOptionsTableTableManager(
        _db,
        _db.inventoryItemVariantGroupOptions,
      );
  $$ModifierGroupsTableTableManager get modifierGroups =>
      $$ModifierGroupsTableTableManager(_db, _db.modifierGroups);
  $$ProductModifierGroupsTableTableManager get productModifierGroups =>
      $$ProductModifierGroupsTableTableManager(_db, _db.productModifierGroups);
  $$ModifierOptionsTableTableManager get modifierOptions =>
      $$ModifierOptionsTableTableManager(_db, _db.modifierOptions);
  $$ProductPricesTableTableManager get productPrices =>
      $$ProductPricesTableTableManager(_db, _db.productPrices);
  $$PaymentMethodsTableTableManager get paymentMethods =>
      $$PaymentMethodsTableTableManager(_db, _db.paymentMethods);
  $$ShiftsTableTableManager get shifts =>
      $$ShiftsTableTableManager(_db, _db.shifts);
  $$ShiftCashLogsTableTableManager get shiftCashLogs =>
      $$ShiftCashLogsTableTableManager(_db, _db.shiftCashLogs);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$TransactionItemsTableTableManager get transactionItems =>
      $$TransactionItemsTableTableManager(_db, _db.transactionItems);
  $$TransactionItemModifiersTableTableManager get transactionItemModifiers =>
      $$TransactionItemModifiersTableTableManager(
        _db,
        _db.transactionItemModifiers,
      );
  $$TransactionPaymentsTableTableManager get transactionPayments =>
      $$TransactionPaymentsTableTableManager(_db, _db.transactionPayments);
  $$PromosTableTableManager get promos =>
      $$PromosTableTableManager(_db, _db.promos);
  $$TransactionPromosTableTableManager get transactionPromos =>
      $$TransactionPromosTableTableManager(_db, _db.transactionPromos);
  $$EmployeesTableTableManager get employees =>
      $$EmployeesTableTableManager(_db, _db.employees);
  $$CustomersTableTableManager get customers =>
      $$CustomersTableTableManager(_db, _db.customers);
  $$HeldTransactionsTableTableManager get heldTransactions =>
      $$HeldTransactionsTableTableManager(_db, _db.heldTransactions);
  $$SyncOutboxTableTableManager get syncOutbox =>
      $$SyncOutboxTableTableManager(_db, _db.syncOutbox);
  $$LocalStockReservationsTableTableManager get localStockReservations =>
      $$LocalStockReservationsTableTableManager(
        _db,
        _db.localStockReservations,
      );
  $$SyncStatesTableTableManager get syncStates =>
      $$SyncStatesTableTableManager(_db, _db.syncStates);
  $$SyncActivityLogsTableTableManager get syncActivityLogs =>
      $$SyncActivityLogsTableTableManager(_db, _db.syncActivityLogs);
}
