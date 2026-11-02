// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $DeviceTable extends Device with TableInfo<$DeviceTable, DeviceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
      'label', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _platformMeta =
      const VerificationMeta('platform');
  @override
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
      'platform', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [id, label, platform, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device';
  @override
  VerificationContext validateIntegrity(Insertable<DeviceRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
          _labelMeta, label.isAcceptableOrUnknown(data['label']!, _labelMeta));
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('platform')) {
      context.handle(_platformMeta,
          platform.isAcceptableOrUnknown(data['platform']!, _platformMeta));
    } else if (isInserting) {
      context.missing(_platformMeta);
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
  DeviceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      label: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}label'])!,
      platform: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}platform'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $DeviceTable createAlias(String alias) {
    return $DeviceTable(attachedDatabase, alias);
  }
}

class DeviceRow extends DataClass implements Insertable<DeviceRow> {
  final String id;

  /// User-visible name, for a future sync screen.
  final String label;

  /// `windows` or `android`.
  final String platform;
  final int createdAt;
  const DeviceRow(
      {required this.id,
      required this.label,
      required this.platform,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['label'] = Variable<String>(label);
    map['platform'] = Variable<String>(platform);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  DeviceCompanion toCompanion(bool nullToAbsent) {
    return DeviceCompanion(
      id: Value(id),
      label: Value(label),
      platform: Value(platform),
      createdAt: Value(createdAt),
    );
  }

  factory DeviceRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceRow(
      id: serializer.fromJson<String>(json['id']),
      label: serializer.fromJson<String>(json['label']),
      platform: serializer.fromJson<String>(json['platform']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'label': serializer.toJson<String>(label),
      'platform': serializer.toJson<String>(platform),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  DeviceRow copyWith(
          {String? id, String? label, String? platform, int? createdAt}) =>
      DeviceRow(
        id: id ?? this.id,
        label: label ?? this.label,
        platform: platform ?? this.platform,
        createdAt: createdAt ?? this.createdAt,
      );
  DeviceRow copyWithCompanion(DeviceCompanion data) {
    return DeviceRow(
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      platform: data.platform.present ? data.platform.value : this.platform,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceRow(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('platform: $platform, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, label, platform, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceRow &&
          other.id == this.id &&
          other.label == this.label &&
          other.platform == this.platform &&
          other.createdAt == this.createdAt);
}

class DeviceCompanion extends UpdateCompanion<DeviceRow> {
  final Value<String> id;
  final Value<String> label;
  final Value<String> platform;
  final Value<int> createdAt;
  final Value<int> rowid;
  const DeviceCompanion({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.platform = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeviceCompanion.insert({
    required String id,
    required String label,
    required String platform,
    required int createdAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        label = Value(label),
        platform = Value(platform),
        createdAt = Value(createdAt);
  static Insertable<DeviceRow> custom({
    Expression<String>? id,
    Expression<String>? label,
    Expression<String>? platform,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (platform != null) 'platform': platform,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeviceCompanion copyWith(
      {Value<String>? id,
      Value<String>? label,
      Value<String>? platform,
      Value<int>? createdAt,
      Value<int>? rowid}) {
    return DeviceCompanion(
      id: id ?? this.id,
      label: label ?? this.label,
      platform: platform ?? this.platform,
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
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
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
    return (StringBuffer('DeviceCompanion(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('platform: $platform, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DevicePreferencesTable extends DevicePreferences
    with TableInfo<$DevicePreferencesTable, DevicePreferenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DevicePreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deviceIdMeta =
      const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
      'device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES device(id) ON DELETE CASCADE');
  static const VerificationMeta _preferenceKeyMeta =
      const VerificationMeta('preferenceKey');
  @override
  late final GeneratedColumn<String> preferenceKey = GeneratedColumn<String>(
      'preference_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _preferenceValueMeta =
      const VerificationMeta('preferenceValue');
  @override
  late final GeneratedColumn<String> preferenceValue = GeneratedColumn<String>(
      'preference_value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, deviceId, preferenceKey, preferenceValue];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_preferences';
  @override
  VerificationContext validateIntegrity(
      Insertable<DevicePreferenceRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(_deviceIdMeta,
          deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta));
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('preference_key')) {
      context.handle(
          _preferenceKeyMeta,
          preferenceKey.isAcceptableOrUnknown(
              data['preference_key']!, _preferenceKeyMeta));
    } else if (isInserting) {
      context.missing(_preferenceKeyMeta);
    }
    if (data.containsKey('preference_value')) {
      context.handle(
          _preferenceValueMeta,
          preferenceValue.isAcceptableOrUnknown(
              data['preference_value']!, _preferenceValueMeta));
    } else if (isInserting) {
      context.missing(_preferenceValueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DevicePreferenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DevicePreferenceRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}device_id'])!,
      preferenceKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}preference_key'])!,
      preferenceValue: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}preference_value'])!,
    );
  }

  @override
  $DevicePreferencesTable createAlias(String alias) {
    return $DevicePreferencesTable(attachedDatabase, alias);
  }
}

class DevicePreferenceRow extends DataClass
    implements Insertable<DevicePreferenceRow> {
  final String id;
  final String deviceId;

  /// Named `preference_key` rather than `key`, which is a keyword in enough
  /// SQL dialects and tools to be worth avoiding in a column name.
  final String preferenceKey;
  final String preferenceValue;
  const DevicePreferenceRow(
      {required this.id,
      required this.deviceId,
      required this.preferenceKey,
      required this.preferenceValue});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['device_id'] = Variable<String>(deviceId);
    map['preference_key'] = Variable<String>(preferenceKey);
    map['preference_value'] = Variable<String>(preferenceValue);
    return map;
  }

  DevicePreferencesCompanion toCompanion(bool nullToAbsent) {
    return DevicePreferencesCompanion(
      id: Value(id),
      deviceId: Value(deviceId),
      preferenceKey: Value(preferenceKey),
      preferenceValue: Value(preferenceValue),
    );
  }

  factory DevicePreferenceRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DevicePreferenceRow(
      id: serializer.fromJson<String>(json['id']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      preferenceKey: serializer.fromJson<String>(json['preferenceKey']),
      preferenceValue: serializer.fromJson<String>(json['preferenceValue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deviceId': serializer.toJson<String>(deviceId),
      'preferenceKey': serializer.toJson<String>(preferenceKey),
      'preferenceValue': serializer.toJson<String>(preferenceValue),
    };
  }

  DevicePreferenceRow copyWith(
          {String? id,
          String? deviceId,
          String? preferenceKey,
          String? preferenceValue}) =>
      DevicePreferenceRow(
        id: id ?? this.id,
        deviceId: deviceId ?? this.deviceId,
        preferenceKey: preferenceKey ?? this.preferenceKey,
        preferenceValue: preferenceValue ?? this.preferenceValue,
      );
  DevicePreferenceRow copyWithCompanion(DevicePreferencesCompanion data) {
    return DevicePreferenceRow(
      id: data.id.present ? data.id.value : this.id,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      preferenceKey: data.preferenceKey.present
          ? data.preferenceKey.value
          : this.preferenceKey,
      preferenceValue: data.preferenceValue.present
          ? data.preferenceValue.value
          : this.preferenceValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DevicePreferenceRow(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('preferenceKey: $preferenceKey, ')
          ..write('preferenceValue: $preferenceValue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, deviceId, preferenceKey, preferenceValue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DevicePreferenceRow &&
          other.id == this.id &&
          other.deviceId == this.deviceId &&
          other.preferenceKey == this.preferenceKey &&
          other.preferenceValue == this.preferenceValue);
}

class DevicePreferencesCompanion extends UpdateCompanion<DevicePreferenceRow> {
  final Value<String> id;
  final Value<String> deviceId;
  final Value<String> preferenceKey;
  final Value<String> preferenceValue;
  final Value<int> rowid;
  const DevicePreferencesCompanion({
    this.id = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.preferenceKey = const Value.absent(),
    this.preferenceValue = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DevicePreferencesCompanion.insert({
    required String id,
    required String deviceId,
    required String preferenceKey,
    required String preferenceValue,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        deviceId = Value(deviceId),
        preferenceKey = Value(preferenceKey),
        preferenceValue = Value(preferenceValue);
  static Insertable<DevicePreferenceRow> custom({
    Expression<String>? id,
    Expression<String>? deviceId,
    Expression<String>? preferenceKey,
    Expression<String>? preferenceValue,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deviceId != null) 'device_id': deviceId,
      if (preferenceKey != null) 'preference_key': preferenceKey,
      if (preferenceValue != null) 'preference_value': preferenceValue,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DevicePreferencesCompanion copyWith(
      {Value<String>? id,
      Value<String>? deviceId,
      Value<String>? preferenceKey,
      Value<String>? preferenceValue,
      Value<int>? rowid}) {
    return DevicePreferencesCompanion(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      preferenceKey: preferenceKey ?? this.preferenceKey,
      preferenceValue: preferenceValue ?? this.preferenceValue,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (preferenceKey.present) {
      map['preference_key'] = Variable<String>(preferenceKey.value);
    }
    if (preferenceValue.present) {
      map['preference_value'] = Variable<String>(preferenceValue.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DevicePreferencesCompanion(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('preferenceKey: $preferenceKey, ')
          ..write('preferenceValue: $preferenceValue, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AreasTable extends Areas with TableInfo<$AreasTable, AreaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AreasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<String> colour = GeneratedColumn<String>(
      'colour', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
      'icon', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _archivedMeta =
      const VerificationMeta('archived');
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
      'archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _legacyJsonMeta =
      const VerificationMeta('legacyJson');
  @override
  late final GeneratedColumn<String> legacyJson = GeneratedColumn<String>(
      'legacy_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        name,
        colour,
        icon,
        position,
        archived,
        description,
        legacyJson
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'areas';
  @override
  VerificationContext validateIntegrity(Insertable<AreaRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('colour')) {
      context.handle(_colourMeta,
          colour.isAcceptableOrUnknown(data['colour']!, _colourMeta));
    }
    if (data.containsKey('icon')) {
      context.handle(
          _iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    if (data.containsKey('archived')) {
      context.handle(_archivedMeta,
          archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('legacy_json')) {
      context.handle(
          _legacyJsonMeta,
          legacyJson.isAcceptableOrUnknown(
              data['legacy_json']!, _legacyJsonMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AreaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AreaRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      colour: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}colour']),
      icon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon']),
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      archived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}archived'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      legacyJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}legacy_json']),
    );
  }

  @override
  $AreasTable createAlias(String alias) {
    return $AreasTable(attachedDatabase, alias);
  }
}

class AreaRow extends DataClass implements Insertable<AreaRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String name;
  final String? colour;
  final String? icon;
  final int position;
  final bool archived;

  /// Schema v3.
  final String? description;

  /// Schema v3. Opaque JSON of old-app fields with no column here. The UI
  /// never reads it; import and export round-trip it. An ordinary Class 1
  /// field for sync.
  final String? legacyJson;
  const AreaRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.name,
      this.colour,
      this.icon,
      required this.position,
      required this.archived,
      this.description,
      this.legacyJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || colour != null) {
      map['colour'] = Variable<String>(colour);
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    map['position'] = Variable<int>(position);
    map['archived'] = Variable<bool>(archived);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || legacyJson != null) {
      map['legacy_json'] = Variable<String>(legacyJson);
    }
    return map;
  }

  AreasCompanion toCompanion(bool nullToAbsent) {
    return AreasCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
      colour:
          colour == null && nullToAbsent ? const Value.absent() : Value(colour),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      position: Value(position),
      archived: Value(archived),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      legacyJson: legacyJson == null && nullToAbsent
          ? const Value.absent()
          : Value(legacyJson),
    );
  }

  factory AreaRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AreaRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      colour: serializer.fromJson<String?>(json['colour']),
      icon: serializer.fromJson<String?>(json['icon']),
      position: serializer.fromJson<int>(json['position']),
      archived: serializer.fromJson<bool>(json['archived']),
      description: serializer.fromJson<String?>(json['description']),
      legacyJson: serializer.fromJson<String?>(json['legacyJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'colour': serializer.toJson<String?>(colour),
      'icon': serializer.toJson<String?>(icon),
      'position': serializer.toJson<int>(position),
      'archived': serializer.toJson<bool>(archived),
      'description': serializer.toJson<String?>(description),
      'legacyJson': serializer.toJson<String?>(legacyJson),
    };
  }

  AreaRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? name,
          Value<String?> colour = const Value.absent(),
          Value<String?> icon = const Value.absent(),
          int? position,
          bool? archived,
          Value<String?> description = const Value.absent(),
          Value<String?> legacyJson = const Value.absent()}) =>
      AreaRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        name: name ?? this.name,
        colour: colour.present ? colour.value : this.colour,
        icon: icon.present ? icon.value : this.icon,
        position: position ?? this.position,
        archived: archived ?? this.archived,
        description: description.present ? description.value : this.description,
        legacyJson: legacyJson.present ? legacyJson.value : this.legacyJson,
      );
  AreaRow copyWithCompanion(AreasCompanion data) {
    return AreaRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      colour: data.colour.present ? data.colour.value : this.colour,
      icon: data.icon.present ? data.icon.value : this.icon,
      position: data.position.present ? data.position.value : this.position,
      archived: data.archived.present ? data.archived.value : this.archived,
      description:
          data.description.present ? data.description.value : this.description,
      legacyJson:
          data.legacyJson.present ? data.legacyJson.value : this.legacyJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AreaRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('position: $position, ')
          ..write('archived: $archived, ')
          ..write('description: $description, ')
          ..write('legacyJson: $legacyJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      name, colour, icon, position, archived, description, legacyJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AreaRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.colour == this.colour &&
          other.icon == this.icon &&
          other.position == this.position &&
          other.archived == this.archived &&
          other.description == this.description &&
          other.legacyJson == this.legacyJson);
}

class AreasCompanion extends UpdateCompanion<AreaRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> name;
  final Value<String?> colour;
  final Value<String?> icon;
  final Value<int> position;
  final Value<bool> archived;
  final Value<String?> description;
  final Value<String?> legacyJson;
  final Value<int> rowid;
  const AreasCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.colour = const Value.absent(),
    this.icon = const Value.absent(),
    this.position = const Value.absent(),
    this.archived = const Value.absent(),
    this.description = const Value.absent(),
    this.legacyJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AreasCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String name,
    this.colour = const Value.absent(),
    this.icon = const Value.absent(),
    this.position = const Value.absent(),
    this.archived = const Value.absent(),
    this.description = const Value.absent(),
    this.legacyJson = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        name = Value(name);
  static Insertable<AreaRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<String>? colour,
    Expression<String>? icon,
    Expression<int>? position,
    Expression<bool>? archived,
    Expression<String>? description,
    Expression<String>? legacyJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (colour != null) 'colour': colour,
      if (icon != null) 'icon': icon,
      if (position != null) 'position': position,
      if (archived != null) 'archived': archived,
      if (description != null) 'description': description,
      if (legacyJson != null) 'legacy_json': legacyJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AreasCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? name,
      Value<String?>? colour,
      Value<String?>? icon,
      Value<int>? position,
      Value<bool>? archived,
      Value<String?>? description,
      Value<String?>? legacyJson,
      Value<int>? rowid}) {
    return AreasCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      colour: colour ?? this.colour,
      icon: icon ?? this.icon,
      position: position ?? this.position,
      archived: archived ?? this.archived,
      description: description ?? this.description,
      legacyJson: legacyJson ?? this.legacyJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colour.present) {
      map['colour'] = Variable<String>(colour.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (legacyJson.present) {
      map['legacy_json'] = Variable<String>(legacyJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AreasCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('position: $position, ')
          ..write('archived: $archived, ')
          ..write('description: $description, ')
          ..write('legacyJson: $legacyJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProjectsTable extends Projects
    with TableInfo<$ProjectsTable, ProjectRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _areaIdMeta = const VerificationMeta('areaId');
  @override
  late final GeneratedColumn<String> areaId = GeneratedColumn<String>(
      'area_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'NULL COLLATE BINARY REFERENCES areas(id) ON DELETE RESTRICT');
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<String> colour = GeneratedColumn<String>(
      'colour', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _archivedMeta =
      const VerificationMeta('archived');
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
      'archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String> startDate =
      GeneratedColumn<String>('start_date', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<LocalDate?>($ProjectsTable.$converterstartDaten);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String> dueDate =
      GeneratedColumn<String>('due_date', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<LocalDate?>($ProjectsTable.$converterdueDaten);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('active'));
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
      'icon', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _legacyJsonMeta =
      const VerificationMeta('legacyJson');
  @override
  late final GeneratedColumn<String> legacyJson = GeneratedColumn<String>(
      'legacy_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        areaId,
        name,
        description,
        colour,
        position,
        archived,
        startDate,
        dueDate,
        status,
        icon,
        legacyJson
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'projects';
  @override
  VerificationContext validateIntegrity(Insertable<ProjectRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('area_id')) {
      context.handle(_areaIdMeta,
          areaId.isAcceptableOrUnknown(data['area_id']!, _areaIdMeta));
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
    if (data.containsKey('colour')) {
      context.handle(_colourMeta,
          colour.isAcceptableOrUnknown(data['colour']!, _colourMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    if (data.containsKey('archived')) {
      context.handle(_archivedMeta,
          archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('icon')) {
      context.handle(
          _iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    }
    if (data.containsKey('legacy_json')) {
      context.handle(
          _legacyJsonMeta,
          legacyJson.isAcceptableOrUnknown(
              data['legacy_json']!, _legacyJsonMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProjectRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProjectRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      areaId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}area_id']),
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      colour: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}colour']),
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      archived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}archived'])!,
      startDate: $ProjectsTable.$converterstartDaten.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}start_date'])),
      dueDate: $ProjectsTable.$converterdueDaten.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}due_date'])),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      icon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon']),
      legacyJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}legacy_json']),
    );
  }

  @override
  $ProjectsTable createAlias(String alias) {
    return $ProjectsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterstartDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converterstartDaten =
      NullAwareTypeConverter.wrap($converterstartDate);
  static TypeConverter<LocalDate, String> $converterdueDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converterdueDaten =
      NullAwareTypeConverter.wrap($converterdueDate);
}

class ProjectRow extends DataClass implements Insertable<ProjectRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;

  /// Nullable: a project need not belong to an area.
  final String? areaId;
  final String name;
  final String? description;
  final String? colour;
  final int position;
  final bool archived;

  /// Calendar dates, never instants. See [LocalDateConverter].
  final LocalDate? startDate;
  final LocalDate? dueDate;

  /// Schema v3. `active`, `paused`, `completed` or `archived` (P1 D12).
  /// `status` is the source of truth; the repository keeps [archived]
  /// mirrored (true iff status is `archived`) until a later migration drops
  /// it. Validated by the repository, like the other enum-like text columns.
  final String status;

  /// Schema v3.
  final String? icon;

  /// Schema v3. See [Areas.legacyJson].
  final String? legacyJson;
  const ProjectRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      this.areaId,
      required this.name,
      this.description,
      this.colour,
      required this.position,
      required this.archived,
      this.startDate,
      this.dueDate,
      required this.status,
      this.icon,
      this.legacyJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    if (!nullToAbsent || areaId != null) {
      map['area_id'] = Variable<String>(areaId);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || colour != null) {
      map['colour'] = Variable<String>(colour);
    }
    map['position'] = Variable<int>(position);
    map['archived'] = Variable<bool>(archived);
    if (!nullToAbsent || startDate != null) {
      map['start_date'] = Variable<String>(
          $ProjectsTable.$converterstartDaten.toSql(startDate));
    }
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] =
          Variable<String>($ProjectsTable.$converterdueDaten.toSql(dueDate));
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || legacyJson != null) {
      map['legacy_json'] = Variable<String>(legacyJson);
    }
    return map;
  }

  ProjectsCompanion toCompanion(bool nullToAbsent) {
    return ProjectsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      areaId:
          areaId == null && nullToAbsent ? const Value.absent() : Value(areaId),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      colour:
          colour == null && nullToAbsent ? const Value.absent() : Value(colour),
      position: Value(position),
      archived: Value(archived),
      startDate: startDate == null && nullToAbsent
          ? const Value.absent()
          : Value(startDate),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      status: Value(status),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      legacyJson: legacyJson == null && nullToAbsent
          ? const Value.absent()
          : Value(legacyJson),
    );
  }

  factory ProjectRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProjectRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      areaId: serializer.fromJson<String?>(json['areaId']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      colour: serializer.fromJson<String?>(json['colour']),
      position: serializer.fromJson<int>(json['position']),
      archived: serializer.fromJson<bool>(json['archived']),
      startDate: serializer.fromJson<LocalDate?>(json['startDate']),
      dueDate: serializer.fromJson<LocalDate?>(json['dueDate']),
      status: serializer.fromJson<String>(json['status']),
      icon: serializer.fromJson<String?>(json['icon']),
      legacyJson: serializer.fromJson<String?>(json['legacyJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'areaId': serializer.toJson<String?>(areaId),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'colour': serializer.toJson<String?>(colour),
      'position': serializer.toJson<int>(position),
      'archived': serializer.toJson<bool>(archived),
      'startDate': serializer.toJson<LocalDate?>(startDate),
      'dueDate': serializer.toJson<LocalDate?>(dueDate),
      'status': serializer.toJson<String>(status),
      'icon': serializer.toJson<String?>(icon),
      'legacyJson': serializer.toJson<String?>(legacyJson),
    };
  }

  ProjectRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          Value<String?> areaId = const Value.absent(),
          String? name,
          Value<String?> description = const Value.absent(),
          Value<String?> colour = const Value.absent(),
          int? position,
          bool? archived,
          Value<LocalDate?> startDate = const Value.absent(),
          Value<LocalDate?> dueDate = const Value.absent(),
          String? status,
          Value<String?> icon = const Value.absent(),
          Value<String?> legacyJson = const Value.absent()}) =>
      ProjectRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        areaId: areaId.present ? areaId.value : this.areaId,
        name: name ?? this.name,
        description: description.present ? description.value : this.description,
        colour: colour.present ? colour.value : this.colour,
        position: position ?? this.position,
        archived: archived ?? this.archived,
        startDate: startDate.present ? startDate.value : this.startDate,
        dueDate: dueDate.present ? dueDate.value : this.dueDate,
        status: status ?? this.status,
        icon: icon.present ? icon.value : this.icon,
        legacyJson: legacyJson.present ? legacyJson.value : this.legacyJson,
      );
  ProjectRow copyWithCompanion(ProjectsCompanion data) {
    return ProjectRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      areaId: data.areaId.present ? data.areaId.value : this.areaId,
      name: data.name.present ? data.name.value : this.name,
      description:
          data.description.present ? data.description.value : this.description,
      colour: data.colour.present ? data.colour.value : this.colour,
      position: data.position.present ? data.position.value : this.position,
      archived: data.archived.present ? data.archived.value : this.archived,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      status: data.status.present ? data.status.value : this.status,
      icon: data.icon.present ? data.icon.value : this.icon,
      legacyJson:
          data.legacyJson.present ? data.legacyJson.value : this.legacyJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProjectRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('areaId: $areaId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('colour: $colour, ')
          ..write('position: $position, ')
          ..write('archived: $archived, ')
          ..write('startDate: $startDate, ')
          ..write('dueDate: $dueDate, ')
          ..write('status: $status, ')
          ..write('icon: $icon, ')
          ..write('legacyJson: $legacyJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      hlc,
      updatedAt,
      lastDeviceId,
      deletedAt,
      areaId,
      name,
      description,
      colour,
      position,
      archived,
      startDate,
      dueDate,
      status,
      icon,
      legacyJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProjectRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.areaId == this.areaId &&
          other.name == this.name &&
          other.description == this.description &&
          other.colour == this.colour &&
          other.position == this.position &&
          other.archived == this.archived &&
          other.startDate == this.startDate &&
          other.dueDate == this.dueDate &&
          other.status == this.status &&
          other.icon == this.icon &&
          other.legacyJson == this.legacyJson);
}

class ProjectsCompanion extends UpdateCompanion<ProjectRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String?> areaId;
  final Value<String> name;
  final Value<String?> description;
  final Value<String?> colour;
  final Value<int> position;
  final Value<bool> archived;
  final Value<LocalDate?> startDate;
  final Value<LocalDate?> dueDate;
  final Value<String> status;
  final Value<String?> icon;
  final Value<String?> legacyJson;
  final Value<int> rowid;
  const ProjectsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.areaId = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.colour = const Value.absent(),
    this.position = const Value.absent(),
    this.archived = const Value.absent(),
    this.startDate = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.status = const Value.absent(),
    this.icon = const Value.absent(),
    this.legacyJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProjectsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    this.areaId = const Value.absent(),
    required String name,
    this.description = const Value.absent(),
    this.colour = const Value.absent(),
    this.position = const Value.absent(),
    this.archived = const Value.absent(),
    this.startDate = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.status = const Value.absent(),
    this.icon = const Value.absent(),
    this.legacyJson = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        name = Value(name);
  static Insertable<ProjectRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? areaId,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? colour,
    Expression<int>? position,
    Expression<bool>? archived,
    Expression<String>? startDate,
    Expression<String>? dueDate,
    Expression<String>? status,
    Expression<String>? icon,
    Expression<String>? legacyJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (areaId != null) 'area_id': areaId,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (colour != null) 'colour': colour,
      if (position != null) 'position': position,
      if (archived != null) 'archived': archived,
      if (startDate != null) 'start_date': startDate,
      if (dueDate != null) 'due_date': dueDate,
      if (status != null) 'status': status,
      if (icon != null) 'icon': icon,
      if (legacyJson != null) 'legacy_json': legacyJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProjectsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String?>? areaId,
      Value<String>? name,
      Value<String?>? description,
      Value<String?>? colour,
      Value<int>? position,
      Value<bool>? archived,
      Value<LocalDate?>? startDate,
      Value<LocalDate?>? dueDate,
      Value<String>? status,
      Value<String?>? icon,
      Value<String?>? legacyJson,
      Value<int>? rowid}) {
    return ProjectsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      areaId: areaId ?? this.areaId,
      name: name ?? this.name,
      description: description ?? this.description,
      colour: colour ?? this.colour,
      position: position ?? this.position,
      archived: archived ?? this.archived,
      startDate: startDate ?? this.startDate,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      icon: icon ?? this.icon,
      legacyJson: legacyJson ?? this.legacyJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (areaId.present) {
      map['area_id'] = Variable<String>(areaId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (colour.present) {
      map['colour'] = Variable<String>(colour.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(
          $ProjectsTable.$converterstartDaten.toSql(startDate.value));
    }
    if (dueDate.present) {
      map['due_date'] = Variable<String>(
          $ProjectsTable.$converterdueDaten.toSql(dueDate.value));
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (legacyJson.present) {
      map['legacy_json'] = Variable<String>(legacyJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProjectsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('areaId: $areaId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('colour: $colour, ')
          ..write('position: $position, ')
          ..write('archived: $archived, ')
          ..write('startDate: $startDate, ')
          ..write('dueDate: $dueDate, ')
          ..write('status: $status, ')
          ..write('icon: $icon, ')
          ..write('legacyJson: $legacyJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TasksTable extends Tasks with TableInfo<$TasksTable, TaskRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TasksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _projectIdMeta =
      const VerificationMeta('projectId');
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
      'project_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'NULL COLLATE BINARY REFERENCES projects(id) ON DELETE RESTRICT');
  static const VerificationMeta _taskNumberMeta =
      const VerificationMeta('taskNumber');
  @override
  late final GeneratedColumn<String> taskNumber = GeneratedColumn<String>(
      'task_number', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<TaskStatus, String> status =
      GeneratedColumn<String>('status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<TaskStatus>($TasksTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<Priority, String> priority =
      GeneratedColumn<String>('priority', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<Priority>($TasksTable.$converterpriority);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String> dueDate =
      GeneratedColumn<String>('due_date', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<LocalDate?>($TasksTable.$converterdueDaten);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String>
      scheduledDate = GeneratedColumn<String>(
              'scheduled_date', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<LocalDate?>($TasksTable.$converterscheduledDaten);
  static const VerificationMeta _completedAtMeta =
      const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<int> completedAt = GeneratedColumn<int>(
      'completed_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String> startDate =
      GeneratedColumn<String>('start_date', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<LocalDate?>($TasksTable.$converterstartDaten);
  static const VerificationMeta _dueTimeMinuteMeta =
      const VerificationMeta('dueTimeMinute');
  @override
  late final GeneratedColumn<int> dueTimeMinute = GeneratedColumn<int>(
      'due_time_minute', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      $customConstraints:
          'NULL CHECK (due_time_minute IS NULL OR (due_time_minute >= 0 AND due_time_minute <= 1439))');
  static const VerificationMeta _estimateMinutesMeta =
      const VerificationMeta('estimateMinutes');
  @override
  late final GeneratedColumn<int> estimateMinutes = GeneratedColumn<int>(
      'estimate_minutes', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _isSomedayMeta =
      const VerificationMeta('isSomeday');
  @override
  late final GeneratedColumn<bool> isSomeday = GeneratedColumn<bool>(
      'is_someday', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_someday" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isPinnedMeta =
      const VerificationMeta('isPinned');
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
      'is_pinned', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_pinned" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isTemplateMeta =
      const VerificationMeta('isTemplate');
  @override
  late final GeneratedColumn<bool> isTemplate = GeneratedColumn<bool>(
      'is_template', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_template" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _legacyJsonMeta =
      const VerificationMeta('legacyJson');
  @override
  late final GeneratedColumn<String> legacyJson = GeneratedColumn<String>(
      'legacy_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _scheduledStartMinuteMeta =
      const VerificationMeta('scheduledStartMinute');
  @override
  late final GeneratedColumn<int> scheduledStartMinute = GeneratedColumn<int>(
      'scheduled_start_minute', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      $customConstraints:
          'NULL CHECK (scheduled_start_minute IS NULL OR (scheduled_start_minute >= 0 AND scheduled_start_minute <= 1439))');
  static const VerificationMeta _milestoneIdMeta =
      const VerificationMeta('milestoneId');
  @override
  late final GeneratedColumn<String> milestoneId = GeneratedColumn<String>(
      'milestone_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'NULL COLLATE BINARY');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        projectId,
        taskNumber,
        title,
        notes,
        status,
        priority,
        dueDate,
        scheduledDate,
        completedAt,
        position,
        startDate,
        dueTimeMinute,
        estimateMinutes,
        isSomeday,
        isPinned,
        isArchived,
        isTemplate,
        category,
        legacyJson,
        scheduledStartMinute,
        milestoneId
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tasks';
  @override
  VerificationContext validateIntegrity(Insertable<TaskRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('project_id')) {
      context.handle(_projectIdMeta,
          projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta));
    }
    if (data.containsKey('task_number')) {
      context.handle(
          _taskNumberMeta,
          taskNumber.isAcceptableOrUnknown(
              data['task_number']!, _taskNumberMeta));
    } else if (isInserting) {
      context.missing(_taskNumberMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('completed_at')) {
      context.handle(
          _completedAtMeta,
          completedAt.isAcceptableOrUnknown(
              data['completed_at']!, _completedAtMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    if (data.containsKey('due_time_minute')) {
      context.handle(
          _dueTimeMinuteMeta,
          dueTimeMinute.isAcceptableOrUnknown(
              data['due_time_minute']!, _dueTimeMinuteMeta));
    }
    if (data.containsKey('estimate_minutes')) {
      context.handle(
          _estimateMinutesMeta,
          estimateMinutes.isAcceptableOrUnknown(
              data['estimate_minutes']!, _estimateMinutesMeta));
    }
    if (data.containsKey('is_someday')) {
      context.handle(_isSomedayMeta,
          isSomeday.isAcceptableOrUnknown(data['is_someday']!, _isSomedayMeta));
    }
    if (data.containsKey('is_pinned')) {
      context.handle(_isPinnedMeta,
          isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('is_template')) {
      context.handle(
          _isTemplateMeta,
          isTemplate.isAcceptableOrUnknown(
              data['is_template']!, _isTemplateMeta));
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    }
    if (data.containsKey('legacy_json')) {
      context.handle(
          _legacyJsonMeta,
          legacyJson.isAcceptableOrUnknown(
              data['legacy_json']!, _legacyJsonMeta));
    }
    if (data.containsKey('scheduled_start_minute')) {
      context.handle(
          _scheduledStartMinuteMeta,
          scheduledStartMinute.isAcceptableOrUnknown(
              data['scheduled_start_minute']!, _scheduledStartMinuteMeta));
    }
    if (data.containsKey('milestone_id')) {
      context.handle(
          _milestoneIdMeta,
          milestoneId.isAcceptableOrUnknown(
              data['milestone_id']!, _milestoneIdMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TaskRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      projectId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}project_id']),
      taskNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}task_number'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      status: $TasksTable.$converterstatus.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!),
      priority: $TasksTable.$converterpriority.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}priority'])!),
      dueDate: $TasksTable.$converterdueDaten.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}due_date'])),
      scheduledDate: $TasksTable.$converterscheduledDaten.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}scheduled_date'])),
      completedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}completed_at']),
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      startDate: $TasksTable.$converterstartDaten.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}start_date'])),
      dueTimeMinute: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}due_time_minute']),
      estimateMinutes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}estimate_minutes']),
      isSomeday: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_someday'])!,
      isPinned: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_pinned'])!,
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
      isTemplate: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_template'])!,
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category']),
      legacyJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}legacy_json']),
      scheduledStartMinute: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}scheduled_start_minute']),
      milestoneId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}milestone_id']),
    );
  }

  @override
  $TasksTable createAlias(String alias) {
    return $TasksTable(attachedDatabase, alias);
  }

  static TypeConverter<TaskStatus, String> $converterstatus =
      const TaskStatusConverter();
  static TypeConverter<Priority, String> $converterpriority =
      const PriorityConverter();
  static TypeConverter<LocalDate, String> $converterdueDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converterdueDaten =
      NullAwareTypeConverter.wrap($converterdueDate);
  static TypeConverter<LocalDate, String> $converterscheduledDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converterscheduledDaten =
      NullAwareTypeConverter.wrap($converterscheduledDate);
  static TypeConverter<LocalDate, String> $converterstartDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converterstartDaten =
      NullAwareTypeConverter.wrap($converterstartDate);
}

class TaskRow extends DataClass implements Insertable<TaskRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String? projectId;

  /// Human-facing identifier, device-prefixed per section 4.3 (`A-42`).
  ///
  /// The prefix is hidden in the UI while only one device exists, so a
  /// single-device user sees exactly what they see today. A bare sequential
  /// counter cannot survive sync: two offline devices both allocate 42.
  ///
  /// Uniqueness is a **partial** index (`WHERE deleted_at IS NULL`) declared
  /// in `database.dart`, not a table constraint here. A soft-deleted task's
  /// row still physically exists, and a table-level `UNIQUE` cannot tell a
  /// live collision from a tombstoned one — it would refuse a legitimately
  /// available number just because a deleted task once held it.
  final String taskNumber;
  final String title;

  /// Class 6 long text. Last-writer-wins for the live value; a losing version
  /// is preserved rather than discarded.
  final String? notes;
  final TaskStatus status;
  final Priority priority;
  final LocalDate? dueDate;
  final LocalDate? scheduledDate;

  /// When the task was closed, as wall-clock millis. Display only.
  final int? completedAt;
  final int position;

  /// The first day the task can be worked on. Calendar date, not an instant.
  final LocalDate? startDate;

  /// Time of day the task is due, as minutes after local midnight. Floating
  /// local time (P1 R13): it means "that wall-clock time wherever the device
  /// is", never an instant. 0..1439.
  final int? dueTimeMinute;
  final int? estimateMinutes;
  final bool isSomeday;
  final bool isPinned;
  final bool isArchived;

  /// True for the host task of a recurring template (what the importer makes
  /// for a legacy recurring task). A template is not a task the user does:
  /// EVERY task list, count and smart view must filter it out (P1-T02). It is
  /// set explicitly by whoever creates the host, never inferred from "has a
  /// recurrence rule".
  final bool isTemplate;

  /// The old app's free-text category (`#` in quick add). No category entity
  /// exists yet.
  final String? category;

  /// See [Areas.legacyJson].
  final String? legacyJson;

  /// When the task's time block starts, as minutes after local midnight on
  /// [scheduledDate]. Floating local time (like [dueTimeMinute]): "09:00
  /// wherever the device is", never an instant. 0..1439.
  ///
  /// A time block is `scheduled_date` + this + [estimateMinutes] (the length;
  /// the layout defaults a missing one). A task with a date but no start is
  /// all-day / unscheduled for the day. There is no separate blocks table: a
  /// block is a view of the task, so moving it is one Class 1 field edit that
  /// merges against a concurrent title edit.
  final int? scheduledStartMinute;

  /// The milestone this task counts toward, if any (`milestones`, declared in
  /// `tables_p4.dart`). A Class 1 field of the task.
  ///
  /// **A soft reference: no foreign key and no dependency edge, on purpose.**
  /// The sync store applies a batch with foreign keys deferred, so a task that
  /// links a milestone which has not arrived yet (made on a third device)
  /// would fail the WHOLE batch at commit; and a restrict-style key would
  /// block the garbage collector from purging a milestone tombstone that a
  /// concurrent link still points at. Instead the milestone repository clears
  /// this column on the tasks when it deletes a milestone, and readers treat a
  /// link to a deleted or missing milestone as no link.
  final String? milestoneId;
  const TaskRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      this.projectId,
      required this.taskNumber,
      required this.title,
      this.notes,
      required this.status,
      required this.priority,
      this.dueDate,
      this.scheduledDate,
      this.completedAt,
      required this.position,
      this.startDate,
      this.dueTimeMinute,
      this.estimateMinutes,
      required this.isSomeday,
      required this.isPinned,
      required this.isArchived,
      required this.isTemplate,
      this.category,
      this.legacyJson,
      this.scheduledStartMinute,
      this.milestoneId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    if (!nullToAbsent || projectId != null) {
      map['project_id'] = Variable<String>(projectId);
    }
    map['task_number'] = Variable<String>(taskNumber);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    {
      map['status'] =
          Variable<String>($TasksTable.$converterstatus.toSql(status));
    }
    {
      map['priority'] =
          Variable<String>($TasksTable.$converterpriority.toSql(priority));
    }
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] =
          Variable<String>($TasksTable.$converterdueDaten.toSql(dueDate));
    }
    if (!nullToAbsent || scheduledDate != null) {
      map['scheduled_date'] = Variable<String>(
          $TasksTable.$converterscheduledDaten.toSql(scheduledDate));
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<int>(completedAt);
    }
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || startDate != null) {
      map['start_date'] =
          Variable<String>($TasksTable.$converterstartDaten.toSql(startDate));
    }
    if (!nullToAbsent || dueTimeMinute != null) {
      map['due_time_minute'] = Variable<int>(dueTimeMinute);
    }
    if (!nullToAbsent || estimateMinutes != null) {
      map['estimate_minutes'] = Variable<int>(estimateMinutes);
    }
    map['is_someday'] = Variable<bool>(isSomeday);
    map['is_pinned'] = Variable<bool>(isPinned);
    map['is_archived'] = Variable<bool>(isArchived);
    map['is_template'] = Variable<bool>(isTemplate);
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    if (!nullToAbsent || legacyJson != null) {
      map['legacy_json'] = Variable<String>(legacyJson);
    }
    if (!nullToAbsent || scheduledStartMinute != null) {
      map['scheduled_start_minute'] = Variable<int>(scheduledStartMinute);
    }
    if (!nullToAbsent || milestoneId != null) {
      map['milestone_id'] = Variable<String>(milestoneId);
    }
    return map;
  }

  TasksCompanion toCompanion(bool nullToAbsent) {
    return TasksCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      projectId: projectId == null && nullToAbsent
          ? const Value.absent()
          : Value(projectId),
      taskNumber: Value(taskNumber),
      title: Value(title),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      status: Value(status),
      priority: Value(priority),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      scheduledDate: scheduledDate == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduledDate),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      position: Value(position),
      startDate: startDate == null && nullToAbsent
          ? const Value.absent()
          : Value(startDate),
      dueTimeMinute: dueTimeMinute == null && nullToAbsent
          ? const Value.absent()
          : Value(dueTimeMinute),
      estimateMinutes: estimateMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(estimateMinutes),
      isSomeday: Value(isSomeday),
      isPinned: Value(isPinned),
      isArchived: Value(isArchived),
      isTemplate: Value(isTemplate),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      legacyJson: legacyJson == null && nullToAbsent
          ? const Value.absent()
          : Value(legacyJson),
      scheduledStartMinute: scheduledStartMinute == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduledStartMinute),
      milestoneId: milestoneId == null && nullToAbsent
          ? const Value.absent()
          : Value(milestoneId),
    );
  }

  factory TaskRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      projectId: serializer.fromJson<String?>(json['projectId']),
      taskNumber: serializer.fromJson<String>(json['taskNumber']),
      title: serializer.fromJson<String>(json['title']),
      notes: serializer.fromJson<String?>(json['notes']),
      status: serializer.fromJson<TaskStatus>(json['status']),
      priority: serializer.fromJson<Priority>(json['priority']),
      dueDate: serializer.fromJson<LocalDate?>(json['dueDate']),
      scheduledDate: serializer.fromJson<LocalDate?>(json['scheduledDate']),
      completedAt: serializer.fromJson<int?>(json['completedAt']),
      position: serializer.fromJson<int>(json['position']),
      startDate: serializer.fromJson<LocalDate?>(json['startDate']),
      dueTimeMinute: serializer.fromJson<int?>(json['dueTimeMinute']),
      estimateMinutes: serializer.fromJson<int?>(json['estimateMinutes']),
      isSomeday: serializer.fromJson<bool>(json['isSomeday']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      isTemplate: serializer.fromJson<bool>(json['isTemplate']),
      category: serializer.fromJson<String?>(json['category']),
      legacyJson: serializer.fromJson<String?>(json['legacyJson']),
      scheduledStartMinute:
          serializer.fromJson<int?>(json['scheduledStartMinute']),
      milestoneId: serializer.fromJson<String?>(json['milestoneId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'projectId': serializer.toJson<String?>(projectId),
      'taskNumber': serializer.toJson<String>(taskNumber),
      'title': serializer.toJson<String>(title),
      'notes': serializer.toJson<String?>(notes),
      'status': serializer.toJson<TaskStatus>(status),
      'priority': serializer.toJson<Priority>(priority),
      'dueDate': serializer.toJson<LocalDate?>(dueDate),
      'scheduledDate': serializer.toJson<LocalDate?>(scheduledDate),
      'completedAt': serializer.toJson<int?>(completedAt),
      'position': serializer.toJson<int>(position),
      'startDate': serializer.toJson<LocalDate?>(startDate),
      'dueTimeMinute': serializer.toJson<int?>(dueTimeMinute),
      'estimateMinutes': serializer.toJson<int?>(estimateMinutes),
      'isSomeday': serializer.toJson<bool>(isSomeday),
      'isPinned': serializer.toJson<bool>(isPinned),
      'isArchived': serializer.toJson<bool>(isArchived),
      'isTemplate': serializer.toJson<bool>(isTemplate),
      'category': serializer.toJson<String?>(category),
      'legacyJson': serializer.toJson<String?>(legacyJson),
      'scheduledStartMinute': serializer.toJson<int?>(scheduledStartMinute),
      'milestoneId': serializer.toJson<String?>(milestoneId),
    };
  }

  TaskRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          Value<String?> projectId = const Value.absent(),
          String? taskNumber,
          String? title,
          Value<String?> notes = const Value.absent(),
          TaskStatus? status,
          Priority? priority,
          Value<LocalDate?> dueDate = const Value.absent(),
          Value<LocalDate?> scheduledDate = const Value.absent(),
          Value<int?> completedAt = const Value.absent(),
          int? position,
          Value<LocalDate?> startDate = const Value.absent(),
          Value<int?> dueTimeMinute = const Value.absent(),
          Value<int?> estimateMinutes = const Value.absent(),
          bool? isSomeday,
          bool? isPinned,
          bool? isArchived,
          bool? isTemplate,
          Value<String?> category = const Value.absent(),
          Value<String?> legacyJson = const Value.absent(),
          Value<int?> scheduledStartMinute = const Value.absent(),
          Value<String?> milestoneId = const Value.absent()}) =>
      TaskRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        projectId: projectId.present ? projectId.value : this.projectId,
        taskNumber: taskNumber ?? this.taskNumber,
        title: title ?? this.title,
        notes: notes.present ? notes.value : this.notes,
        status: status ?? this.status,
        priority: priority ?? this.priority,
        dueDate: dueDate.present ? dueDate.value : this.dueDate,
        scheduledDate:
            scheduledDate.present ? scheduledDate.value : this.scheduledDate,
        completedAt: completedAt.present ? completedAt.value : this.completedAt,
        position: position ?? this.position,
        startDate: startDate.present ? startDate.value : this.startDate,
        dueTimeMinute:
            dueTimeMinute.present ? dueTimeMinute.value : this.dueTimeMinute,
        estimateMinutes: estimateMinutes.present
            ? estimateMinutes.value
            : this.estimateMinutes,
        isSomeday: isSomeday ?? this.isSomeday,
        isPinned: isPinned ?? this.isPinned,
        isArchived: isArchived ?? this.isArchived,
        isTemplate: isTemplate ?? this.isTemplate,
        category: category.present ? category.value : this.category,
        legacyJson: legacyJson.present ? legacyJson.value : this.legacyJson,
        scheduledStartMinute: scheduledStartMinute.present
            ? scheduledStartMinute.value
            : this.scheduledStartMinute,
        milestoneId: milestoneId.present ? milestoneId.value : this.milestoneId,
      );
  TaskRow copyWithCompanion(TasksCompanion data) {
    return TaskRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      taskNumber:
          data.taskNumber.present ? data.taskNumber.value : this.taskNumber,
      title: data.title.present ? data.title.value : this.title,
      notes: data.notes.present ? data.notes.value : this.notes,
      status: data.status.present ? data.status.value : this.status,
      priority: data.priority.present ? data.priority.value : this.priority,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      scheduledDate: data.scheduledDate.present
          ? data.scheduledDate.value
          : this.scheduledDate,
      completedAt:
          data.completedAt.present ? data.completedAt.value : this.completedAt,
      position: data.position.present ? data.position.value : this.position,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      dueTimeMinute: data.dueTimeMinute.present
          ? data.dueTimeMinute.value
          : this.dueTimeMinute,
      estimateMinutes: data.estimateMinutes.present
          ? data.estimateMinutes.value
          : this.estimateMinutes,
      isSomeday: data.isSomeday.present ? data.isSomeday.value : this.isSomeday,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      isTemplate:
          data.isTemplate.present ? data.isTemplate.value : this.isTemplate,
      category: data.category.present ? data.category.value : this.category,
      legacyJson:
          data.legacyJson.present ? data.legacyJson.value : this.legacyJson,
      scheduledStartMinute: data.scheduledStartMinute.present
          ? data.scheduledStartMinute.value
          : this.scheduledStartMinute,
      milestoneId:
          data.milestoneId.present ? data.milestoneId.value : this.milestoneId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('projectId: $projectId, ')
          ..write('taskNumber: $taskNumber, ')
          ..write('title: $title, ')
          ..write('notes: $notes, ')
          ..write('status: $status, ')
          ..write('priority: $priority, ')
          ..write('dueDate: $dueDate, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('completedAt: $completedAt, ')
          ..write('position: $position, ')
          ..write('startDate: $startDate, ')
          ..write('dueTimeMinute: $dueTimeMinute, ')
          ..write('estimateMinutes: $estimateMinutes, ')
          ..write('isSomeday: $isSomeday, ')
          ..write('isPinned: $isPinned, ')
          ..write('isArchived: $isArchived, ')
          ..write('isTemplate: $isTemplate, ')
          ..write('category: $category, ')
          ..write('legacyJson: $legacyJson, ')
          ..write('scheduledStartMinute: $scheduledStartMinute, ')
          ..write('milestoneId: $milestoneId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        projectId,
        taskNumber,
        title,
        notes,
        status,
        priority,
        dueDate,
        scheduledDate,
        completedAt,
        position,
        startDate,
        dueTimeMinute,
        estimateMinutes,
        isSomeday,
        isPinned,
        isArchived,
        isTemplate,
        category,
        legacyJson,
        scheduledStartMinute,
        milestoneId
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.projectId == this.projectId &&
          other.taskNumber == this.taskNumber &&
          other.title == this.title &&
          other.notes == this.notes &&
          other.status == this.status &&
          other.priority == this.priority &&
          other.dueDate == this.dueDate &&
          other.scheduledDate == this.scheduledDate &&
          other.completedAt == this.completedAt &&
          other.position == this.position &&
          other.startDate == this.startDate &&
          other.dueTimeMinute == this.dueTimeMinute &&
          other.estimateMinutes == this.estimateMinutes &&
          other.isSomeday == this.isSomeday &&
          other.isPinned == this.isPinned &&
          other.isArchived == this.isArchived &&
          other.isTemplate == this.isTemplate &&
          other.category == this.category &&
          other.legacyJson == this.legacyJson &&
          other.scheduledStartMinute == this.scheduledStartMinute &&
          other.milestoneId == this.milestoneId);
}

class TasksCompanion extends UpdateCompanion<TaskRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String?> projectId;
  final Value<String> taskNumber;
  final Value<String> title;
  final Value<String?> notes;
  final Value<TaskStatus> status;
  final Value<Priority> priority;
  final Value<LocalDate?> dueDate;
  final Value<LocalDate?> scheduledDate;
  final Value<int?> completedAt;
  final Value<int> position;
  final Value<LocalDate?> startDate;
  final Value<int?> dueTimeMinute;
  final Value<int?> estimateMinutes;
  final Value<bool> isSomeday;
  final Value<bool> isPinned;
  final Value<bool> isArchived;
  final Value<bool> isTemplate;
  final Value<String?> category;
  final Value<String?> legacyJson;
  final Value<int?> scheduledStartMinute;
  final Value<String?> milestoneId;
  final Value<int> rowid;
  const TasksCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.projectId = const Value.absent(),
    this.taskNumber = const Value.absent(),
    this.title = const Value.absent(),
    this.notes = const Value.absent(),
    this.status = const Value.absent(),
    this.priority = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.scheduledDate = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.position = const Value.absent(),
    this.startDate = const Value.absent(),
    this.dueTimeMinute = const Value.absent(),
    this.estimateMinutes = const Value.absent(),
    this.isSomeday = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isTemplate = const Value.absent(),
    this.category = const Value.absent(),
    this.legacyJson = const Value.absent(),
    this.scheduledStartMinute = const Value.absent(),
    this.milestoneId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TasksCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    this.projectId = const Value.absent(),
    required String taskNumber,
    required String title,
    this.notes = const Value.absent(),
    required TaskStatus status,
    required Priority priority,
    this.dueDate = const Value.absent(),
    this.scheduledDate = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.position = const Value.absent(),
    this.startDate = const Value.absent(),
    this.dueTimeMinute = const Value.absent(),
    this.estimateMinutes = const Value.absent(),
    this.isSomeday = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isTemplate = const Value.absent(),
    this.category = const Value.absent(),
    this.legacyJson = const Value.absent(),
    this.scheduledStartMinute = const Value.absent(),
    this.milestoneId = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        taskNumber = Value(taskNumber),
        title = Value(title),
        status = Value(status),
        priority = Value(priority);
  static Insertable<TaskRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? projectId,
    Expression<String>? taskNumber,
    Expression<String>? title,
    Expression<String>? notes,
    Expression<String>? status,
    Expression<String>? priority,
    Expression<String>? dueDate,
    Expression<String>? scheduledDate,
    Expression<int>? completedAt,
    Expression<int>? position,
    Expression<String>? startDate,
    Expression<int>? dueTimeMinute,
    Expression<int>? estimateMinutes,
    Expression<bool>? isSomeday,
    Expression<bool>? isPinned,
    Expression<bool>? isArchived,
    Expression<bool>? isTemplate,
    Expression<String>? category,
    Expression<String>? legacyJson,
    Expression<int>? scheduledStartMinute,
    Expression<String>? milestoneId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (projectId != null) 'project_id': projectId,
      if (taskNumber != null) 'task_number': taskNumber,
      if (title != null) 'title': title,
      if (notes != null) 'notes': notes,
      if (status != null) 'status': status,
      if (priority != null) 'priority': priority,
      if (dueDate != null) 'due_date': dueDate,
      if (scheduledDate != null) 'scheduled_date': scheduledDate,
      if (completedAt != null) 'completed_at': completedAt,
      if (position != null) 'position': position,
      if (startDate != null) 'start_date': startDate,
      if (dueTimeMinute != null) 'due_time_minute': dueTimeMinute,
      if (estimateMinutes != null) 'estimate_minutes': estimateMinutes,
      if (isSomeday != null) 'is_someday': isSomeday,
      if (isPinned != null) 'is_pinned': isPinned,
      if (isArchived != null) 'is_archived': isArchived,
      if (isTemplate != null) 'is_template': isTemplate,
      if (category != null) 'category': category,
      if (legacyJson != null) 'legacy_json': legacyJson,
      if (scheduledStartMinute != null)
        'scheduled_start_minute': scheduledStartMinute,
      if (milestoneId != null) 'milestone_id': milestoneId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TasksCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String?>? projectId,
      Value<String>? taskNumber,
      Value<String>? title,
      Value<String?>? notes,
      Value<TaskStatus>? status,
      Value<Priority>? priority,
      Value<LocalDate?>? dueDate,
      Value<LocalDate?>? scheduledDate,
      Value<int?>? completedAt,
      Value<int>? position,
      Value<LocalDate?>? startDate,
      Value<int?>? dueTimeMinute,
      Value<int?>? estimateMinutes,
      Value<bool>? isSomeday,
      Value<bool>? isPinned,
      Value<bool>? isArchived,
      Value<bool>? isTemplate,
      Value<String?>? category,
      Value<String?>? legacyJson,
      Value<int?>? scheduledStartMinute,
      Value<String?>? milestoneId,
      Value<int>? rowid}) {
    return TasksCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      projectId: projectId ?? this.projectId,
      taskNumber: taskNumber ?? this.taskNumber,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      dueDate: dueDate ?? this.dueDate,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      completedAt: completedAt ?? this.completedAt,
      position: position ?? this.position,
      startDate: startDate ?? this.startDate,
      dueTimeMinute: dueTimeMinute ?? this.dueTimeMinute,
      estimateMinutes: estimateMinutes ?? this.estimateMinutes,
      isSomeday: isSomeday ?? this.isSomeday,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      isTemplate: isTemplate ?? this.isTemplate,
      category: category ?? this.category,
      legacyJson: legacyJson ?? this.legacyJson,
      scheduledStartMinute: scheduledStartMinute ?? this.scheduledStartMinute,
      milestoneId: milestoneId ?? this.milestoneId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (taskNumber.present) {
      map['task_number'] = Variable<String>(taskNumber.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (status.present) {
      map['status'] =
          Variable<String>($TasksTable.$converterstatus.toSql(status.value));
    }
    if (priority.present) {
      map['priority'] = Variable<String>(
          $TasksTable.$converterpriority.toSql(priority.value));
    }
    if (dueDate.present) {
      map['due_date'] =
          Variable<String>($TasksTable.$converterdueDaten.toSql(dueDate.value));
    }
    if (scheduledDate.present) {
      map['scheduled_date'] = Variable<String>(
          $TasksTable.$converterscheduledDaten.toSql(scheduledDate.value));
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<int>(completedAt.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(
          $TasksTable.$converterstartDaten.toSql(startDate.value));
    }
    if (dueTimeMinute.present) {
      map['due_time_minute'] = Variable<int>(dueTimeMinute.value);
    }
    if (estimateMinutes.present) {
      map['estimate_minutes'] = Variable<int>(estimateMinutes.value);
    }
    if (isSomeday.present) {
      map['is_someday'] = Variable<bool>(isSomeday.value);
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (isTemplate.present) {
      map['is_template'] = Variable<bool>(isTemplate.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (legacyJson.present) {
      map['legacy_json'] = Variable<String>(legacyJson.value);
    }
    if (scheduledStartMinute.present) {
      map['scheduled_start_minute'] = Variable<int>(scheduledStartMinute.value);
    }
    if (milestoneId.present) {
      map['milestone_id'] = Variable<String>(milestoneId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TasksCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('projectId: $projectId, ')
          ..write('taskNumber: $taskNumber, ')
          ..write('title: $title, ')
          ..write('notes: $notes, ')
          ..write('status: $status, ')
          ..write('priority: $priority, ')
          ..write('dueDate: $dueDate, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('completedAt: $completedAt, ')
          ..write('position: $position, ')
          ..write('startDate: $startDate, ')
          ..write('dueTimeMinute: $dueTimeMinute, ')
          ..write('estimateMinutes: $estimateMinutes, ')
          ..write('isSomeday: $isSomeday, ')
          ..write('isPinned: $isPinned, ')
          ..write('isArchived: $isArchived, ')
          ..write('isTemplate: $isTemplate, ')
          ..write('category: $category, ')
          ..write('legacyJson: $legacyJson, ')
          ..write('scheduledStartMinute: $scheduledStartMinute, ')
          ..write('milestoneId: $milestoneId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SubtasksTable extends Subtasks
    with TableInfo<$SubtasksTable, SubtaskRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubtasksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
      'task_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT');
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _doneMeta = const VerificationMeta('done');
  @override
  late final GeneratedColumn<bool> done = GeneratedColumn<bool>(
      'done', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("done" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _legacyJsonMeta =
      const VerificationMeta('legacyJson');
  @override
  late final GeneratedColumn<String> legacyJson = GeneratedColumn<String>(
      'legacy_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        taskId,
        title,
        done,
        position,
        legacyJson
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subtasks';
  @override
  VerificationContext validateIntegrity(Insertable<SubtaskRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('task_id')) {
      context.handle(_taskIdMeta,
          taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta));
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('done')) {
      context.handle(
          _doneMeta, done.isAcceptableOrUnknown(data['done']!, _doneMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    if (data.containsKey('legacy_json')) {
      context.handle(
          _legacyJsonMeta,
          legacyJson.isAcceptableOrUnknown(
              data['legacy_json']!, _legacyJsonMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SubtaskRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubtaskRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      taskId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}task_id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      done: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}done'])!,
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      legacyJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}legacy_json']),
    );
  }

  @override
  $SubtasksTable createAlias(String alias) {
    return $SubtasksTable(attachedDatabase, alias);
  }
}

class SubtaskRow extends DataClass implements Insertable<SubtaskRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String taskId;
  final String title;
  final bool done;
  final int position;

  /// Schema v3. See [Areas.legacyJson].
  final String? legacyJson;
  const SubtaskRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.taskId,
      required this.title,
      required this.done,
      required this.position,
      this.legacyJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['task_id'] = Variable<String>(taskId);
    map['title'] = Variable<String>(title);
    map['done'] = Variable<bool>(done);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || legacyJson != null) {
      map['legacy_json'] = Variable<String>(legacyJson);
    }
    return map;
  }

  SubtasksCompanion toCompanion(bool nullToAbsent) {
    return SubtasksCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      taskId: Value(taskId),
      title: Value(title),
      done: Value(done),
      position: Value(position),
      legacyJson: legacyJson == null && nullToAbsent
          ? const Value.absent()
          : Value(legacyJson),
    );
  }

  factory SubtaskRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubtaskRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      taskId: serializer.fromJson<String>(json['taskId']),
      title: serializer.fromJson<String>(json['title']),
      done: serializer.fromJson<bool>(json['done']),
      position: serializer.fromJson<int>(json['position']),
      legacyJson: serializer.fromJson<String?>(json['legacyJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'taskId': serializer.toJson<String>(taskId),
      'title': serializer.toJson<String>(title),
      'done': serializer.toJson<bool>(done),
      'position': serializer.toJson<int>(position),
      'legacyJson': serializer.toJson<String?>(legacyJson),
    };
  }

  SubtaskRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? taskId,
          String? title,
          bool? done,
          int? position,
          Value<String?> legacyJson = const Value.absent()}) =>
      SubtaskRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        taskId: taskId ?? this.taskId,
        title: title ?? this.title,
        done: done ?? this.done,
        position: position ?? this.position,
        legacyJson: legacyJson.present ? legacyJson.value : this.legacyJson,
      );
  SubtaskRow copyWithCompanion(SubtasksCompanion data) {
    return SubtaskRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      title: data.title.present ? data.title.value : this.title,
      done: data.done.present ? data.done.value : this.done,
      position: data.position.present ? data.position.value : this.position,
      legacyJson:
          data.legacyJson.present ? data.legacyJson.value : this.legacyJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubtaskRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('taskId: $taskId, ')
          ..write('title: $title, ')
          ..write('done: $done, ')
          ..write('position: $position, ')
          ..write('legacyJson: $legacyJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      taskId, title, done, position, legacyJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubtaskRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.taskId == this.taskId &&
          other.title == this.title &&
          other.done == this.done &&
          other.position == this.position &&
          other.legacyJson == this.legacyJson);
}

class SubtasksCompanion extends UpdateCompanion<SubtaskRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> taskId;
  final Value<String> title;
  final Value<bool> done;
  final Value<int> position;
  final Value<String?> legacyJson;
  final Value<int> rowid;
  const SubtasksCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.taskId = const Value.absent(),
    this.title = const Value.absent(),
    this.done = const Value.absent(),
    this.position = const Value.absent(),
    this.legacyJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SubtasksCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String taskId,
    required String title,
    this.done = const Value.absent(),
    this.position = const Value.absent(),
    this.legacyJson = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        taskId = Value(taskId),
        title = Value(title);
  static Insertable<SubtaskRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? taskId,
    Expression<String>? title,
    Expression<bool>? done,
    Expression<int>? position,
    Expression<String>? legacyJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (taskId != null) 'task_id': taskId,
      if (title != null) 'title': title,
      if (done != null) 'done': done,
      if (position != null) 'position': position,
      if (legacyJson != null) 'legacy_json': legacyJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SubtasksCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? taskId,
      Value<String>? title,
      Value<bool>? done,
      Value<int>? position,
      Value<String?>? legacyJson,
      Value<int>? rowid}) {
    return SubtasksCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      done: done ?? this.done,
      position: position ?? this.position,
      legacyJson: legacyJson ?? this.legacyJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (legacyJson.present) {
      map['legacy_json'] = Variable<String>(legacyJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubtasksCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('taskId: $taskId, ')
          ..write('title: $title, ')
          ..write('done: $done, ')
          ..write('position: $position, ')
          ..write('legacyJson: $legacyJson, ')
          ..write('rowid: $rowid')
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
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<String> colour = GeneratedColumn<String>(
      'colour', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, hlc, updatedAt, lastDeviceId, deletedAt, name, colour];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(Insertable<TagRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('colour')) {
      context.handle(_colourMeta,
          colour.isAcceptableOrUnknown(data['colour']!, _colourMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TagRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      colour: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}colour']),
    );
  }

  @override
  $TagsTable createAlias(String alias) {
    return $TagsTable(attachedDatabase, alias);
  }
}

class TagRow extends DataClass implements Insertable<TagRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String name;
  final String? colour;
  const TagRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.name,
      this.colour});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || colour != null) {
      map['colour'] = Variable<String>(colour);
    }
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
      colour:
          colour == null && nullToAbsent ? const Value.absent() : Value(colour),
    );
  }

  factory TagRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TagRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      colour: serializer.fromJson<String?>(json['colour']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'colour': serializer.toJson<String?>(colour),
    };
  }

  TagRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? name,
          Value<String?> colour = const Value.absent()}) =>
      TagRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        name: name ?? this.name,
        colour: colour.present ? colour.value : this.colour,
      );
  TagRow copyWithCompanion(TagsCompanion data) {
    return TagRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      colour: data.colour.present ? data.colour.value : this.colour,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TagRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('colour: $colour')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt, name, colour);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TagRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.colour == this.colour);
}

class TagsCompanion extends UpdateCompanion<TagRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> name;
  final Value<String?> colour;
  final Value<int> rowid;
  const TagsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.colour = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String name,
    this.colour = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        name = Value(name);
  static Insertable<TagRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<String>? colour,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (colour != null) 'colour': colour,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? name,
      Value<String?>? colour,
      Value<int>? rowid}) {
    return TagsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      colour: colour ?? this.colour,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colour.present) {
      map['colour'] = Variable<String>(colour.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TaskTagsTable extends TaskTags
    with TableInfo<$TaskTagsTable, TaskTagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TaskTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
      'task_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT');
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<String> tagId = GeneratedColumn<String>(
      'tag_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES tags(id) ON DELETE RESTRICT');
  @override
  List<GeneratedColumn> get $columns =>
      [id, hlc, updatedAt, lastDeviceId, deletedAt, taskId, tagId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_tags';
  @override
  VerificationContext validateIntegrity(Insertable<TaskTagRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('task_id')) {
      context.handle(_taskIdMeta,
          taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta));
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
          _tagIdMeta, tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta));
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TaskTagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskTagRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      taskId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}task_id'])!,
      tagId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tag_id'])!,
    );
  }

  @override
  $TaskTagsTable createAlias(String alias) {
    return $TaskTagsTable(attachedDatabase, alias);
  }
}

class TaskTagRow extends DataClass implements Insertable<TaskTagRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String taskId;
  final String tagId;
  const TaskTagRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.taskId,
      required this.tagId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['task_id'] = Variable<String>(taskId);
    map['tag_id'] = Variable<String>(tagId);
    return map;
  }

  TaskTagsCompanion toCompanion(bool nullToAbsent) {
    return TaskTagsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      taskId: Value(taskId),
      tagId: Value(tagId),
    );
  }

  factory TaskTagRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskTagRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      taskId: serializer.fromJson<String>(json['taskId']),
      tagId: serializer.fromJson<String>(json['tagId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'taskId': serializer.toJson<String>(taskId),
      'tagId': serializer.toJson<String>(tagId),
    };
  }

  TaskTagRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? taskId,
          String? tagId}) =>
      TaskTagRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        taskId: taskId ?? this.taskId,
        tagId: tagId ?? this.tagId,
      );
  TaskTagRow copyWithCompanion(TaskTagsCompanion data) {
    return TaskTagRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskTagRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('taskId: $taskId, ')
          ..write('tagId: $tagId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt, taskId, tagId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskTagRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.taskId == this.taskId &&
          other.tagId == this.tagId);
}

class TaskTagsCompanion extends UpdateCompanion<TaskTagRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> taskId;
  final Value<String> tagId;
  final Value<int> rowid;
  const TaskTagsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.taskId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TaskTagsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String taskId,
    required String tagId,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        taskId = Value(taskId),
        tagId = Value(tagId);
  static Insertable<TaskTagRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? taskId,
    Expression<String>? tagId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (taskId != null) 'task_id': taskId,
      if (tagId != null) 'tag_id': tagId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TaskTagsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? taskId,
      Value<String>? tagId,
      Value<int>? rowid}) {
    return TaskTagsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      taskId: taskId ?? this.taskId,
      tagId: tagId ?? this.tagId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<String>(tagId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskTagsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('taskId: $taskId, ')
          ..write('tagId: $tagId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HabitsTable extends Habits with TableInfo<$HabitsTable, HabitRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<String> colour = GeneratedColumn<String>(
      'colour', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
      'icon', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _scheduleDaysMeta =
      const VerificationMeta('scheduleDays');
  @override
  late final GeneratedColumn<String> scheduleDays = GeneratedColumn<String>(
      'schedule_days', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> startDate =
      GeneratedColumn<String>('start_date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($HabitsTable.$converterstartDate);
  static const VerificationMeta _shieldsAvailableMeta =
      const VerificationMeta('shieldsAvailable');
  @override
  late final GeneratedColumn<int> shieldsAvailable = GeneratedColumn<int>(
      'shields_available', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _archivedMeta =
      const VerificationMeta('archived');
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
      'archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _reminderTimeMeta =
      const VerificationMeta('reminderTime');
  @override
  late final GeneratedColumn<String> reminderTime = GeneratedColumn<String>(
      'reminder_time', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _stackAfterHabitIdMeta =
      const VerificationMeta('stackAfterHabitId');
  @override
  late final GeneratedColumn<String> stackAfterHabitId =
      GeneratedColumn<String>('stack_after_habit_id', aliasedName, true,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          $customConstraints: 'NULL COLLATE BINARY');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        name,
        colour,
        icon,
        scheduleDays,
        startDate,
        shieldsAvailable,
        archived,
        description,
        reminderTime,
        position,
        stackAfterHabitId
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habits';
  @override
  VerificationContext validateIntegrity(Insertable<HabitRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('colour')) {
      context.handle(_colourMeta,
          colour.isAcceptableOrUnknown(data['colour']!, _colourMeta));
    }
    if (data.containsKey('icon')) {
      context.handle(
          _iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    }
    if (data.containsKey('schedule_days')) {
      context.handle(
          _scheduleDaysMeta,
          scheduleDays.isAcceptableOrUnknown(
              data['schedule_days']!, _scheduleDaysMeta));
    } else if (isInserting) {
      context.missing(_scheduleDaysMeta);
    }
    if (data.containsKey('shields_available')) {
      context.handle(
          _shieldsAvailableMeta,
          shieldsAvailable.isAcceptableOrUnknown(
              data['shields_available']!, _shieldsAvailableMeta));
    }
    if (data.containsKey('archived')) {
      context.handle(_archivedMeta,
          archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('reminder_time')) {
      context.handle(
          _reminderTimeMeta,
          reminderTime.isAcceptableOrUnknown(
              data['reminder_time']!, _reminderTimeMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    if (data.containsKey('stack_after_habit_id')) {
      context.handle(
          _stackAfterHabitIdMeta,
          stackAfterHabitId.isAcceptableOrUnknown(
              data['stack_after_habit_id']!, _stackAfterHabitIdMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HabitRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HabitRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      colour: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}colour']),
      icon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon']),
      scheduleDays: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}schedule_days'])!,
      startDate: $HabitsTable.$converterstartDate.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}start_date'])!),
      shieldsAvailable: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}shields_available'])!,
      archived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}archived'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      reminderTime: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reminder_time']),
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      stackAfterHabitId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}stack_after_habit_id']),
    );
  }

  @override
  $HabitsTable createAlias(String alias) {
    return $HabitsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterstartDate =
      const LocalDateConverter();
}

class HabitRow extends DataClass implements Insertable<HabitRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String name;
  final String? colour;
  final String? icon;

  /// ISO weekdays this habit is scheduled on, as sorted digits: `1234567` for
  /// daily, `135` for Monday/Wednesday/Friday.
  ///
  /// A fixed small set stored as text rather than a join table, because it is
  /// never queried across habits and a `habit_target_days` table would add a
  /// Class 5 membership problem for no benefit.
  final String scheduleDays;
  final LocalDate startDate;

  /// How many missed days the user may bridge. A present-tense resource, not
  /// history: spending one never rewrites the longest streak.
  final int shieldsAvailable;
  final bool archived;

  /// Class 6 long text (a concurrent edit keeps the loser in `sync_conflict`).
  final String? description;

  /// Local wall-clock time of day the habit is reminded at, `HH:mm`. Floating
  /// local time, like a task's due time. Scheduling is the reminder service's.
  final String? reminderTime;
  final int position;

  /// Habit stacking ("after habit A"). **A soft reference: no foreign key**,
  /// for the reason given on `Tasks.milestoneId` (a stack that names a habit
  /// which has not arrived yet must not fail a sync batch, and a tombstone
  /// that something still names must stay purgeable). A stack that points at a
  /// deleted or missing habit is read as no stack; a delete writes nothing
  /// here, so a delete and its undo have nothing to put back. Cycles are
  /// refused by the repository; two devices can still close one by concurrent
  /// edits, which readers must tolerate (`findStackCycle`).
  final String? stackAfterHabitId;
  const HabitRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.name,
      this.colour,
      this.icon,
      required this.scheduleDays,
      required this.startDate,
      required this.shieldsAvailable,
      required this.archived,
      this.description,
      this.reminderTime,
      required this.position,
      this.stackAfterHabitId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || colour != null) {
      map['colour'] = Variable<String>(colour);
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    map['schedule_days'] = Variable<String>(scheduleDays);
    {
      map['start_date'] =
          Variable<String>($HabitsTable.$converterstartDate.toSql(startDate));
    }
    map['shields_available'] = Variable<int>(shieldsAvailable);
    map['archived'] = Variable<bool>(archived);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || reminderTime != null) {
      map['reminder_time'] = Variable<String>(reminderTime);
    }
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || stackAfterHabitId != null) {
      map['stack_after_habit_id'] = Variable<String>(stackAfterHabitId);
    }
    return map;
  }

  HabitsCompanion toCompanion(bool nullToAbsent) {
    return HabitsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
      colour:
          colour == null && nullToAbsent ? const Value.absent() : Value(colour),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      scheduleDays: Value(scheduleDays),
      startDate: Value(startDate),
      shieldsAvailable: Value(shieldsAvailable),
      archived: Value(archived),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      reminderTime: reminderTime == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderTime),
      position: Value(position),
      stackAfterHabitId: stackAfterHabitId == null && nullToAbsent
          ? const Value.absent()
          : Value(stackAfterHabitId),
    );
  }

  factory HabitRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HabitRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      colour: serializer.fromJson<String?>(json['colour']),
      icon: serializer.fromJson<String?>(json['icon']),
      scheduleDays: serializer.fromJson<String>(json['scheduleDays']),
      startDate: serializer.fromJson<LocalDate>(json['startDate']),
      shieldsAvailable: serializer.fromJson<int>(json['shieldsAvailable']),
      archived: serializer.fromJson<bool>(json['archived']),
      description: serializer.fromJson<String?>(json['description']),
      reminderTime: serializer.fromJson<String?>(json['reminderTime']),
      position: serializer.fromJson<int>(json['position']),
      stackAfterHabitId:
          serializer.fromJson<String?>(json['stackAfterHabitId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'colour': serializer.toJson<String?>(colour),
      'icon': serializer.toJson<String?>(icon),
      'scheduleDays': serializer.toJson<String>(scheduleDays),
      'startDate': serializer.toJson<LocalDate>(startDate),
      'shieldsAvailable': serializer.toJson<int>(shieldsAvailable),
      'archived': serializer.toJson<bool>(archived),
      'description': serializer.toJson<String?>(description),
      'reminderTime': serializer.toJson<String?>(reminderTime),
      'position': serializer.toJson<int>(position),
      'stackAfterHabitId': serializer.toJson<String?>(stackAfterHabitId),
    };
  }

  HabitRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? name,
          Value<String?> colour = const Value.absent(),
          Value<String?> icon = const Value.absent(),
          String? scheduleDays,
          LocalDate? startDate,
          int? shieldsAvailable,
          bool? archived,
          Value<String?> description = const Value.absent(),
          Value<String?> reminderTime = const Value.absent(),
          int? position,
          Value<String?> stackAfterHabitId = const Value.absent()}) =>
      HabitRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        name: name ?? this.name,
        colour: colour.present ? colour.value : this.colour,
        icon: icon.present ? icon.value : this.icon,
        scheduleDays: scheduleDays ?? this.scheduleDays,
        startDate: startDate ?? this.startDate,
        shieldsAvailable: shieldsAvailable ?? this.shieldsAvailable,
        archived: archived ?? this.archived,
        description: description.present ? description.value : this.description,
        reminderTime:
            reminderTime.present ? reminderTime.value : this.reminderTime,
        position: position ?? this.position,
        stackAfterHabitId: stackAfterHabitId.present
            ? stackAfterHabitId.value
            : this.stackAfterHabitId,
      );
  HabitRow copyWithCompanion(HabitsCompanion data) {
    return HabitRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      colour: data.colour.present ? data.colour.value : this.colour,
      icon: data.icon.present ? data.icon.value : this.icon,
      scheduleDays: data.scheduleDays.present
          ? data.scheduleDays.value
          : this.scheduleDays,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      shieldsAvailable: data.shieldsAvailable.present
          ? data.shieldsAvailable.value
          : this.shieldsAvailable,
      archived: data.archived.present ? data.archived.value : this.archived,
      description:
          data.description.present ? data.description.value : this.description,
      reminderTime: data.reminderTime.present
          ? data.reminderTime.value
          : this.reminderTime,
      position: data.position.present ? data.position.value : this.position,
      stackAfterHabitId: data.stackAfterHabitId.present
          ? data.stackAfterHabitId.value
          : this.stackAfterHabitId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HabitRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('scheduleDays: $scheduleDays, ')
          ..write('startDate: $startDate, ')
          ..write('shieldsAvailable: $shieldsAvailable, ')
          ..write('archived: $archived, ')
          ..write('description: $description, ')
          ..write('reminderTime: $reminderTime, ')
          ..write('position: $position, ')
          ..write('stackAfterHabitId: $stackAfterHabitId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      hlc,
      updatedAt,
      lastDeviceId,
      deletedAt,
      name,
      colour,
      icon,
      scheduleDays,
      startDate,
      shieldsAvailable,
      archived,
      description,
      reminderTime,
      position,
      stackAfterHabitId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HabitRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.colour == this.colour &&
          other.icon == this.icon &&
          other.scheduleDays == this.scheduleDays &&
          other.startDate == this.startDate &&
          other.shieldsAvailable == this.shieldsAvailable &&
          other.archived == this.archived &&
          other.description == this.description &&
          other.reminderTime == this.reminderTime &&
          other.position == this.position &&
          other.stackAfterHabitId == this.stackAfterHabitId);
}

class HabitsCompanion extends UpdateCompanion<HabitRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> name;
  final Value<String?> colour;
  final Value<String?> icon;
  final Value<String> scheduleDays;
  final Value<LocalDate> startDate;
  final Value<int> shieldsAvailable;
  final Value<bool> archived;
  final Value<String?> description;
  final Value<String?> reminderTime;
  final Value<int> position;
  final Value<String?> stackAfterHabitId;
  final Value<int> rowid;
  const HabitsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.colour = const Value.absent(),
    this.icon = const Value.absent(),
    this.scheduleDays = const Value.absent(),
    this.startDate = const Value.absent(),
    this.shieldsAvailable = const Value.absent(),
    this.archived = const Value.absent(),
    this.description = const Value.absent(),
    this.reminderTime = const Value.absent(),
    this.position = const Value.absent(),
    this.stackAfterHabitId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HabitsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String name,
    this.colour = const Value.absent(),
    this.icon = const Value.absent(),
    required String scheduleDays,
    required LocalDate startDate,
    this.shieldsAvailable = const Value.absent(),
    this.archived = const Value.absent(),
    this.description = const Value.absent(),
    this.reminderTime = const Value.absent(),
    this.position = const Value.absent(),
    this.stackAfterHabitId = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        name = Value(name),
        scheduleDays = Value(scheduleDays),
        startDate = Value(startDate);
  static Insertable<HabitRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<String>? colour,
    Expression<String>? icon,
    Expression<String>? scheduleDays,
    Expression<String>? startDate,
    Expression<int>? shieldsAvailable,
    Expression<bool>? archived,
    Expression<String>? description,
    Expression<String>? reminderTime,
    Expression<int>? position,
    Expression<String>? stackAfterHabitId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (colour != null) 'colour': colour,
      if (icon != null) 'icon': icon,
      if (scheduleDays != null) 'schedule_days': scheduleDays,
      if (startDate != null) 'start_date': startDate,
      if (shieldsAvailable != null) 'shields_available': shieldsAvailable,
      if (archived != null) 'archived': archived,
      if (description != null) 'description': description,
      if (reminderTime != null) 'reminder_time': reminderTime,
      if (position != null) 'position': position,
      if (stackAfterHabitId != null) 'stack_after_habit_id': stackAfterHabitId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HabitsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? name,
      Value<String?>? colour,
      Value<String?>? icon,
      Value<String>? scheduleDays,
      Value<LocalDate>? startDate,
      Value<int>? shieldsAvailable,
      Value<bool>? archived,
      Value<String?>? description,
      Value<String?>? reminderTime,
      Value<int>? position,
      Value<String?>? stackAfterHabitId,
      Value<int>? rowid}) {
    return HabitsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      colour: colour ?? this.colour,
      icon: icon ?? this.icon,
      scheduleDays: scheduleDays ?? this.scheduleDays,
      startDate: startDate ?? this.startDate,
      shieldsAvailable: shieldsAvailable ?? this.shieldsAvailable,
      archived: archived ?? this.archived,
      description: description ?? this.description,
      reminderTime: reminderTime ?? this.reminderTime,
      position: position ?? this.position,
      stackAfterHabitId: stackAfterHabitId ?? this.stackAfterHabitId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colour.present) {
      map['colour'] = Variable<String>(colour.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (scheduleDays.present) {
      map['schedule_days'] = Variable<String>(scheduleDays.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(
          $HabitsTable.$converterstartDate.toSql(startDate.value));
    }
    if (shieldsAvailable.present) {
      map['shields_available'] = Variable<int>(shieldsAvailable.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (reminderTime.present) {
      map['reminder_time'] = Variable<String>(reminderTime.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (stackAfterHabitId.present) {
      map['stack_after_habit_id'] = Variable<String>(stackAfterHabitId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('scheduleDays: $scheduleDays, ')
          ..write('startDate: $startDate, ')
          ..write('shieldsAvailable: $shieldsAvailable, ')
          ..write('archived: $archived, ')
          ..write('description: $description, ')
          ..write('reminderTime: $reminderTime, ')
          ..write('position: $position, ')
          ..write('stackAfterHabitId: $stackAfterHabitId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HabitCompletionsTable extends HabitCompletions
    with TableInfo<$HabitCompletionsTable, HabitCompletionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitCompletionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _habitIdMeta =
      const VerificationMeta('habitId');
  @override
  late final GeneratedColumn<String> habitId = GeneratedColumn<String>(
      'habit_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES habits(id) ON DELETE RESTRICT');
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>('date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($HabitCompletionsTable.$converterdate);
  static const VerificationMeta _recordedAtMeta =
      const VerificationMeta('recordedAt');
  @override
  late final GeneratedColumn<int> recordedAt = GeneratedColumn<int>(
      'recorded_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, hlc, updatedAt, lastDeviceId, deletedAt, habitId, date, recordedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habit_completions';
  @override
  VerificationContext validateIntegrity(Insertable<HabitCompletionRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('habit_id')) {
      context.handle(_habitIdMeta,
          habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta));
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
          _recordedAtMeta,
          recordedAt.isAcceptableOrUnknown(
              data['recorded_at']!, _recordedAtMeta));
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HabitCompletionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HabitCompletionRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      habitId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}habit_id'])!,
      date: $HabitCompletionsTable.$converterdate.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!),
      recordedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}recorded_at'])!,
    );
  }

  @override
  $HabitCompletionsTable createAlias(String alias) {
    return $HabitCompletionsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
}

class HabitCompletionRow extends DataClass
    implements Insertable<HabitCompletionRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String habitId;
  final LocalDate date;

  /// Wall-clock millis the completion was recorded. Display only; [date] is
  /// what any rule reads.
  final int recordedAt;
  const HabitCompletionRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.habitId,
      required this.date,
      required this.recordedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['habit_id'] = Variable<String>(habitId);
    {
      map['date'] =
          Variable<String>($HabitCompletionsTable.$converterdate.toSql(date));
    }
    map['recorded_at'] = Variable<int>(recordedAt);
    return map;
  }

  HabitCompletionsCompanion toCompanion(bool nullToAbsent) {
    return HabitCompletionsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      habitId: Value(habitId),
      date: Value(date),
      recordedAt: Value(recordedAt),
    );
  }

  factory HabitCompletionRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HabitCompletionRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      habitId: serializer.fromJson<String>(json['habitId']),
      date: serializer.fromJson<LocalDate>(json['date']),
      recordedAt: serializer.fromJson<int>(json['recordedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'habitId': serializer.toJson<String>(habitId),
      'date': serializer.toJson<LocalDate>(date),
      'recordedAt': serializer.toJson<int>(recordedAt),
    };
  }

  HabitCompletionRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? habitId,
          LocalDate? date,
          int? recordedAt}) =>
      HabitCompletionRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        habitId: habitId ?? this.habitId,
        date: date ?? this.date,
        recordedAt: recordedAt ?? this.recordedAt,
      );
  HabitCompletionRow copyWithCompanion(HabitCompletionsCompanion data) {
    return HabitCompletionRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      date: data.date.present ? data.date.value : this.date,
      recordedAt:
          data.recordedAt.present ? data.recordedAt.value : this.recordedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HabitCompletionRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('habitId: $habitId, ')
          ..write('date: $date, ')
          ..write('recordedAt: $recordedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, hlc, updatedAt, lastDeviceId, deletedAt, habitId, date, recordedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HabitCompletionRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.habitId == this.habitId &&
          other.date == this.date &&
          other.recordedAt == this.recordedAt);
}

class HabitCompletionsCompanion extends UpdateCompanion<HabitCompletionRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> habitId;
  final Value<LocalDate> date;
  final Value<int> recordedAt;
  final Value<int> rowid;
  const HabitCompletionsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.habitId = const Value.absent(),
    this.date = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HabitCompletionsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String habitId,
    required LocalDate date,
    required int recordedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        habitId = Value(habitId),
        date = Value(date),
        recordedAt = Value(recordedAt);
  static Insertable<HabitCompletionRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? habitId,
    Expression<String>? date,
    Expression<int>? recordedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (habitId != null) 'habit_id': habitId,
      if (date != null) 'date': date,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HabitCompletionsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? habitId,
      Value<LocalDate>? date,
      Value<int>? recordedAt,
      Value<int>? rowid}) {
    return HabitCompletionsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      recordedAt: recordedAt ?? this.recordedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (habitId.present) {
      map['habit_id'] = Variable<String>(habitId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(
          $HabitCompletionsTable.$converterdate.toSql(date.value));
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<int>(recordedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitCompletionsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('habitId: $habitId, ')
          ..write('date: $date, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HabitSkipsTable extends HabitSkips
    with TableInfo<$HabitSkipsTable, HabitSkipRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitSkipsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _habitIdMeta =
      const VerificationMeta('habitId');
  @override
  late final GeneratedColumn<String> habitId = GeneratedColumn<String>(
      'habit_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES habits(id) ON DELETE RESTRICT');
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>('date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($HabitSkipsTable.$converterdate);
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
      'reason', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, hlc, updatedAt, lastDeviceId, deletedAt, habitId, date, reason];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habit_skips';
  @override
  VerificationContext validateIntegrity(Insertable<HabitSkipRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('habit_id')) {
      context.handle(_habitIdMeta,
          habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta));
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta,
          reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HabitSkipRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HabitSkipRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      habitId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}habit_id'])!,
      date: $HabitSkipsTable.$converterdate.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!),
      reason: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reason']),
    );
  }

  @override
  $HabitSkipsTable createAlias(String alias) {
    return $HabitSkipsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
}

class HabitSkipRow extends DataClass implements Insertable<HabitSkipRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String habitId;
  final LocalDate date;
  final String? reason;
  const HabitSkipRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.habitId,
      required this.date,
      this.reason});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['habit_id'] = Variable<String>(habitId);
    {
      map['date'] =
          Variable<String>($HabitSkipsTable.$converterdate.toSql(date));
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    return map;
  }

  HabitSkipsCompanion toCompanion(bool nullToAbsent) {
    return HabitSkipsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      habitId: Value(habitId),
      date: Value(date),
      reason:
          reason == null && nullToAbsent ? const Value.absent() : Value(reason),
    );
  }

  factory HabitSkipRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HabitSkipRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      habitId: serializer.fromJson<String>(json['habitId']),
      date: serializer.fromJson<LocalDate>(json['date']),
      reason: serializer.fromJson<String?>(json['reason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'habitId': serializer.toJson<String>(habitId),
      'date': serializer.toJson<LocalDate>(date),
      'reason': serializer.toJson<String?>(reason),
    };
  }

  HabitSkipRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? habitId,
          LocalDate? date,
          Value<String?> reason = const Value.absent()}) =>
      HabitSkipRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        habitId: habitId ?? this.habitId,
        date: date ?? this.date,
        reason: reason.present ? reason.value : this.reason,
      );
  HabitSkipRow copyWithCompanion(HabitSkipsCompanion data) {
    return HabitSkipRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      date: data.date.present ? data.date.value : this.date,
      reason: data.reason.present ? data.reason.value : this.reason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HabitSkipRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('habitId: $habitId, ')
          ..write('date: $date, ')
          ..write('reason: $reason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, hlc, updatedAt, lastDeviceId, deletedAt, habitId, date, reason);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HabitSkipRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.habitId == this.habitId &&
          other.date == this.date &&
          other.reason == this.reason);
}

class HabitSkipsCompanion extends UpdateCompanion<HabitSkipRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> habitId;
  final Value<LocalDate> date;
  final Value<String?> reason;
  final Value<int> rowid;
  const HabitSkipsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.habitId = const Value.absent(),
    this.date = const Value.absent(),
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HabitSkipsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String habitId,
    required LocalDate date,
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        habitId = Value(habitId),
        date = Value(date);
  static Insertable<HabitSkipRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? habitId,
    Expression<String>? date,
    Expression<String>? reason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (habitId != null) 'habit_id': habitId,
      if (date != null) 'date': date,
      if (reason != null) 'reason': reason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HabitSkipsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? habitId,
      Value<LocalDate>? date,
      Value<String?>? reason,
      Value<int>? rowid}) {
    return HabitSkipsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      reason: reason ?? this.reason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (habitId.present) {
      map['habit_id'] = Variable<String>(habitId.value);
    }
    if (date.present) {
      map['date'] =
          Variable<String>($HabitSkipsTable.$converterdate.toSql(date.value));
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitSkipsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('habitId: $habitId, ')
          ..write('date: $date, ')
          ..write('reason: $reason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurrenceRulesTable extends RecurrenceRules
    with TableInfo<$RecurrenceRulesTable, RecurrenceRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurrenceRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
      'task_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT');
  static const VerificationMeta _frequencyMeta =
      const VerificationMeta('frequency');
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
      'frequency', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _intervalMeta =
      const VerificationMeta('interval');
  @override
  late final GeneratedColumn<int> interval = GeneratedColumn<int>(
      'interval', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> startDate =
      GeneratedColumn<String>('start_date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($RecurrenceRulesTable.$converterstartDate);
  static const VerificationMeta _endKindMeta =
      const VerificationMeta('endKind');
  @override
  late final GeneratedColumn<String> endKind = GeneratedColumn<String>(
      'end_kind', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('never'));
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String> endDate =
      GeneratedColumn<String>('end_date', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<LocalDate?>($RecurrenceRulesTable.$converterendDaten);
  static const VerificationMeta _endAfterOccurrencesMeta =
      const VerificationMeta('endAfterOccurrences');
  @override
  late final GeneratedColumn<int> endAfterOccurrences = GeneratedColumn<int>(
      'end_after_occurrences', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _pausedAtMeta =
      const VerificationMeta('pausedAt');
  @override
  late final GeneratedColumn<int> pausedAt = GeneratedColumn<int>(
      'paused_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _legacyJsonMeta =
      const VerificationMeta('legacyJson');
  @override
  late final GeneratedColumn<String> legacyJson = GeneratedColumn<String>(
      'legacy_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        taskId,
        frequency,
        interval,
        startDate,
        endKind,
        endDate,
        endAfterOccurrences,
        pausedAt,
        legacyJson
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurrence_rules';
  @override
  VerificationContext validateIntegrity(Insertable<RecurrenceRuleRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('task_id')) {
      context.handle(_taskIdMeta,
          taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta));
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('frequency')) {
      context.handle(_frequencyMeta,
          frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta));
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('interval')) {
      context.handle(_intervalMeta,
          interval.isAcceptableOrUnknown(data['interval']!, _intervalMeta));
    }
    if (data.containsKey('end_kind')) {
      context.handle(_endKindMeta,
          endKind.isAcceptableOrUnknown(data['end_kind']!, _endKindMeta));
    }
    if (data.containsKey('end_after_occurrences')) {
      context.handle(
          _endAfterOccurrencesMeta,
          endAfterOccurrences.isAcceptableOrUnknown(
              data['end_after_occurrences']!, _endAfterOccurrencesMeta));
    }
    if (data.containsKey('paused_at')) {
      context.handle(_pausedAtMeta,
          pausedAt.isAcceptableOrUnknown(data['paused_at']!, _pausedAtMeta));
    }
    if (data.containsKey('legacy_json')) {
      context.handle(
          _legacyJsonMeta,
          legacyJson.isAcceptableOrUnknown(
              data['legacy_json']!, _legacyJsonMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurrenceRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurrenceRuleRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      taskId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}task_id'])!,
      frequency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}frequency'])!,
      interval: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}interval'])!,
      startDate: $RecurrenceRulesTable.$converterstartDate.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}start_date'])!),
      endKind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}end_kind'])!,
      endDate: $RecurrenceRulesTable.$converterendDaten.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}end_date'])),
      endAfterOccurrences: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}end_after_occurrences']),
      pausedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}paused_at']),
      legacyJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}legacy_json']),
    );
  }

  @override
  $RecurrenceRulesTable createAlias(String alias) {
    return $RecurrenceRulesTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterstartDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate, String> $converterendDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converterendDaten =
      NullAwareTypeConverter.wrap($converterendDate);
}

class RecurrenceRuleRow extends DataClass
    implements Insertable<RecurrenceRuleRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String taskId;

  /// `daily`, `weekdays`, `weekly`, `biweekly`, `monthly`, `lastDayOfMonth`,
  /// `custom`.
  final String frequency;

  /// Step size for `custom`, in days.
  final int interval;

  /// The anchor. Every occurrence is computed from this date by index, never
  /// by stepping from the previous one, so a rule anchored on the 31st clamps
  /// to 28 February and then returns to 31 March instead of drifting.
  final LocalDate startDate;

  /// `never`, `onDate` or `afterOccurrences`. The old schema had no end
  /// condition at all, so every rule ran forever.
  final String endKind;
  final LocalDate? endDate;
  final int? endAfterOccurrences;

  /// Schema v3 (P1 D8). When the rule was paused, as wall-clock millis; null
  /// means active. A paused rule plans no occurrences.
  final int? pausedAt;

  /// Schema v3. See [Areas.legacyJson].
  final String? legacyJson;
  const RecurrenceRuleRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.taskId,
      required this.frequency,
      required this.interval,
      required this.startDate,
      required this.endKind,
      this.endDate,
      this.endAfterOccurrences,
      this.pausedAt,
      this.legacyJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['task_id'] = Variable<String>(taskId);
    map['frequency'] = Variable<String>(frequency);
    map['interval'] = Variable<int>(interval);
    {
      map['start_date'] = Variable<String>(
          $RecurrenceRulesTable.$converterstartDate.toSql(startDate));
    }
    map['end_kind'] = Variable<String>(endKind);
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<String>(
          $RecurrenceRulesTable.$converterendDaten.toSql(endDate));
    }
    if (!nullToAbsent || endAfterOccurrences != null) {
      map['end_after_occurrences'] = Variable<int>(endAfterOccurrences);
    }
    if (!nullToAbsent || pausedAt != null) {
      map['paused_at'] = Variable<int>(pausedAt);
    }
    if (!nullToAbsent || legacyJson != null) {
      map['legacy_json'] = Variable<String>(legacyJson);
    }
    return map;
  }

  RecurrenceRulesCompanion toCompanion(bool nullToAbsent) {
    return RecurrenceRulesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      taskId: Value(taskId),
      frequency: Value(frequency),
      interval: Value(interval),
      startDate: Value(startDate),
      endKind: Value(endKind),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      endAfterOccurrences: endAfterOccurrences == null && nullToAbsent
          ? const Value.absent()
          : Value(endAfterOccurrences),
      pausedAt: pausedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(pausedAt),
      legacyJson: legacyJson == null && nullToAbsent
          ? const Value.absent()
          : Value(legacyJson),
    );
  }

  factory RecurrenceRuleRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurrenceRuleRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      taskId: serializer.fromJson<String>(json['taskId']),
      frequency: serializer.fromJson<String>(json['frequency']),
      interval: serializer.fromJson<int>(json['interval']),
      startDate: serializer.fromJson<LocalDate>(json['startDate']),
      endKind: serializer.fromJson<String>(json['endKind']),
      endDate: serializer.fromJson<LocalDate?>(json['endDate']),
      endAfterOccurrences:
          serializer.fromJson<int?>(json['endAfterOccurrences']),
      pausedAt: serializer.fromJson<int?>(json['pausedAt']),
      legacyJson: serializer.fromJson<String?>(json['legacyJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'taskId': serializer.toJson<String>(taskId),
      'frequency': serializer.toJson<String>(frequency),
      'interval': serializer.toJson<int>(interval),
      'startDate': serializer.toJson<LocalDate>(startDate),
      'endKind': serializer.toJson<String>(endKind),
      'endDate': serializer.toJson<LocalDate?>(endDate),
      'endAfterOccurrences': serializer.toJson<int?>(endAfterOccurrences),
      'pausedAt': serializer.toJson<int?>(pausedAt),
      'legacyJson': serializer.toJson<String?>(legacyJson),
    };
  }

  RecurrenceRuleRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? taskId,
          String? frequency,
          int? interval,
          LocalDate? startDate,
          String? endKind,
          Value<LocalDate?> endDate = const Value.absent(),
          Value<int?> endAfterOccurrences = const Value.absent(),
          Value<int?> pausedAt = const Value.absent(),
          Value<String?> legacyJson = const Value.absent()}) =>
      RecurrenceRuleRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        taskId: taskId ?? this.taskId,
        frequency: frequency ?? this.frequency,
        interval: interval ?? this.interval,
        startDate: startDate ?? this.startDate,
        endKind: endKind ?? this.endKind,
        endDate: endDate.present ? endDate.value : this.endDate,
        endAfterOccurrences: endAfterOccurrences.present
            ? endAfterOccurrences.value
            : this.endAfterOccurrences,
        pausedAt: pausedAt.present ? pausedAt.value : this.pausedAt,
        legacyJson: legacyJson.present ? legacyJson.value : this.legacyJson,
      );
  RecurrenceRuleRow copyWithCompanion(RecurrenceRulesCompanion data) {
    return RecurrenceRuleRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      interval: data.interval.present ? data.interval.value : this.interval,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endKind: data.endKind.present ? data.endKind.value : this.endKind,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      endAfterOccurrences: data.endAfterOccurrences.present
          ? data.endAfterOccurrences.value
          : this.endAfterOccurrences,
      pausedAt: data.pausedAt.present ? data.pausedAt.value : this.pausedAt,
      legacyJson:
          data.legacyJson.present ? data.legacyJson.value : this.legacyJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurrenceRuleRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('taskId: $taskId, ')
          ..write('frequency: $frequency, ')
          ..write('interval: $interval, ')
          ..write('startDate: $startDate, ')
          ..write('endKind: $endKind, ')
          ..write('endDate: $endDate, ')
          ..write('endAfterOccurrences: $endAfterOccurrences, ')
          ..write('pausedAt: $pausedAt, ')
          ..write('legacyJson: $legacyJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      hlc,
      updatedAt,
      lastDeviceId,
      deletedAt,
      taskId,
      frequency,
      interval,
      startDate,
      endKind,
      endDate,
      endAfterOccurrences,
      pausedAt,
      legacyJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurrenceRuleRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.taskId == this.taskId &&
          other.frequency == this.frequency &&
          other.interval == this.interval &&
          other.startDate == this.startDate &&
          other.endKind == this.endKind &&
          other.endDate == this.endDate &&
          other.endAfterOccurrences == this.endAfterOccurrences &&
          other.pausedAt == this.pausedAt &&
          other.legacyJson == this.legacyJson);
}

class RecurrenceRulesCompanion extends UpdateCompanion<RecurrenceRuleRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> taskId;
  final Value<String> frequency;
  final Value<int> interval;
  final Value<LocalDate> startDate;
  final Value<String> endKind;
  final Value<LocalDate?> endDate;
  final Value<int?> endAfterOccurrences;
  final Value<int?> pausedAt;
  final Value<String?> legacyJson;
  final Value<int> rowid;
  const RecurrenceRulesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.taskId = const Value.absent(),
    this.frequency = const Value.absent(),
    this.interval = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endKind = const Value.absent(),
    this.endDate = const Value.absent(),
    this.endAfterOccurrences = const Value.absent(),
    this.pausedAt = const Value.absent(),
    this.legacyJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurrenceRulesCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String taskId,
    required String frequency,
    this.interval = const Value.absent(),
    required LocalDate startDate,
    this.endKind = const Value.absent(),
    this.endDate = const Value.absent(),
    this.endAfterOccurrences = const Value.absent(),
    this.pausedAt = const Value.absent(),
    this.legacyJson = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        taskId = Value(taskId),
        frequency = Value(frequency),
        startDate = Value(startDate);
  static Insertable<RecurrenceRuleRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? taskId,
    Expression<String>? frequency,
    Expression<int>? interval,
    Expression<String>? startDate,
    Expression<String>? endKind,
    Expression<String>? endDate,
    Expression<int>? endAfterOccurrences,
    Expression<int>? pausedAt,
    Expression<String>? legacyJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (taskId != null) 'task_id': taskId,
      if (frequency != null) 'frequency': frequency,
      if (interval != null) 'interval': interval,
      if (startDate != null) 'start_date': startDate,
      if (endKind != null) 'end_kind': endKind,
      if (endDate != null) 'end_date': endDate,
      if (endAfterOccurrences != null)
        'end_after_occurrences': endAfterOccurrences,
      if (pausedAt != null) 'paused_at': pausedAt,
      if (legacyJson != null) 'legacy_json': legacyJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurrenceRulesCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? taskId,
      Value<String>? frequency,
      Value<int>? interval,
      Value<LocalDate>? startDate,
      Value<String>? endKind,
      Value<LocalDate?>? endDate,
      Value<int?>? endAfterOccurrences,
      Value<int?>? pausedAt,
      Value<String?>? legacyJson,
      Value<int>? rowid}) {
    return RecurrenceRulesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      taskId: taskId ?? this.taskId,
      frequency: frequency ?? this.frequency,
      interval: interval ?? this.interval,
      startDate: startDate ?? this.startDate,
      endKind: endKind ?? this.endKind,
      endDate: endDate ?? this.endDate,
      endAfterOccurrences: endAfterOccurrences ?? this.endAfterOccurrences,
      pausedAt: pausedAt ?? this.pausedAt,
      legacyJson: legacyJson ?? this.legacyJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (interval.present) {
      map['interval'] = Variable<int>(interval.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(
          $RecurrenceRulesTable.$converterstartDate.toSql(startDate.value));
    }
    if (endKind.present) {
      map['end_kind'] = Variable<String>(endKind.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(
          $RecurrenceRulesTable.$converterendDaten.toSql(endDate.value));
    }
    if (endAfterOccurrences.present) {
      map['end_after_occurrences'] = Variable<int>(endAfterOccurrences.value);
    }
    if (pausedAt.present) {
      map['paused_at'] = Variable<int>(pausedAt.value);
    }
    if (legacyJson.present) {
      map['legacy_json'] = Variable<String>(legacyJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurrenceRulesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('taskId: $taskId, ')
          ..write('frequency: $frequency, ')
          ..write('interval: $interval, ')
          ..write('startDate: $startDate, ')
          ..write('endKind: $endKind, ')
          ..write('endDate: $endDate, ')
          ..write('endAfterOccurrences: $endAfterOccurrences, ')
          ..write('pausedAt: $pausedAt, ')
          ..write('legacyJson: $legacyJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurrenceOverridesTable extends RecurrenceOverrides
    with TableInfo<$RecurrenceOverridesTable, RecurrenceOverrideRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurrenceOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _ruleIdMeta = const VerificationMeta('ruleId');
  @override
  late final GeneratedColumn<String> ruleId = GeneratedColumn<String>(
      'rule_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES recurrence_rules(id) ON DELETE RESTRICT');
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String>
      occurrenceDate = GeneratedColumn<String>(
              'occurrence_date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>(
              $RecurrenceOverridesTable.$converteroccurrenceDate);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String>
      rescheduledTo = GeneratedColumn<String>(
              'rescheduled_to', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<LocalDate?>(
              $RecurrenceOverridesTable.$converterrescheduledTon);
  @override
  late final GeneratedColumnWithTypeConverter<TaskStatus?, String> status =
      GeneratedColumn<String>('status', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<TaskStatus?>(
              $RecurrenceOverridesTable.$converterstatusn);
  @override
  late final GeneratedColumnWithTypeConverter<Priority?, String> priority =
      GeneratedColumn<String>('priority', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<Priority?>(
              $RecurrenceOverridesTable.$converterpriorityn);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        ruleId,
        occurrenceDate,
        rescheduledTo,
        status,
        priority,
        notes
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurrence_overrides';
  @override
  VerificationContext validateIntegrity(
      Insertable<RecurrenceOverrideRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('rule_id')) {
      context.handle(_ruleIdMeta,
          ruleId.isAcceptableOrUnknown(data['rule_id']!, _ruleIdMeta));
    } else if (isInserting) {
      context.missing(_ruleIdMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurrenceOverrideRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurrenceOverrideRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      ruleId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}rule_id'])!,
      occurrenceDate: $RecurrenceOverridesTable.$converteroccurrenceDate
          .fromSql(attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}occurrence_date'])!),
      rescheduledTo: $RecurrenceOverridesTable.$converterrescheduledTon.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}rescheduled_to'])),
      status: $RecurrenceOverridesTable.$converterstatusn.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.string, data['${effectivePrefix}status'])),
      priority: $RecurrenceOverridesTable.$converterpriorityn.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.string, data['${effectivePrefix}priority'])),
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
    );
  }

  @override
  $RecurrenceOverridesTable createAlias(String alias) {
    return $RecurrenceOverridesTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converteroccurrenceDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate, String> $converterrescheduledTo =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converterrescheduledTon =
      NullAwareTypeConverter.wrap($converterrescheduledTo);
  static TypeConverter<TaskStatus, String> $converterstatus =
      const TaskStatusConverter();
  static TypeConverter<TaskStatus?, String?> $converterstatusn =
      NullAwareTypeConverter.wrap($converterstatus);
  static TypeConverter<Priority, String> $converterpriority =
      const PriorityConverter();
  static TypeConverter<Priority?, String?> $converterpriorityn =
      NullAwareTypeConverter.wrap($converterpriority);
}

class RecurrenceOverrideRow extends DataClass
    implements Insertable<RecurrenceOverrideRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String ruleId;

  /// Identity is the **scheduled** date, never the rescheduled one. Moving
  /// Tuesday's instance to Thursday must not collide with Thursday's own
  /// instance, and moving it again must update this row rather than add one.
  final LocalDate occurrenceDate;
  final LocalDate? rescheduledTo;
  final TaskStatus? status;
  final Priority? priority;
  final String? notes;
  const RecurrenceOverrideRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.ruleId,
      required this.occurrenceDate,
      this.rescheduledTo,
      this.status,
      this.priority,
      this.notes});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['rule_id'] = Variable<String>(ruleId);
    {
      map['occurrence_date'] = Variable<String>($RecurrenceOverridesTable
          .$converteroccurrenceDate
          .toSql(occurrenceDate));
    }
    if (!nullToAbsent || rescheduledTo != null) {
      map['rescheduled_to'] = Variable<String>($RecurrenceOverridesTable
          .$converterrescheduledTon
          .toSql(rescheduledTo));
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(
          $RecurrenceOverridesTable.$converterstatusn.toSql(status));
    }
    if (!nullToAbsent || priority != null) {
      map['priority'] = Variable<String>(
          $RecurrenceOverridesTable.$converterpriorityn.toSql(priority));
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  RecurrenceOverridesCompanion toCompanion(bool nullToAbsent) {
    return RecurrenceOverridesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      ruleId: Value(ruleId),
      occurrenceDate: Value(occurrenceDate),
      rescheduledTo: rescheduledTo == null && nullToAbsent
          ? const Value.absent()
          : Value(rescheduledTo),
      status:
          status == null && nullToAbsent ? const Value.absent() : Value(status),
      priority: priority == null && nullToAbsent
          ? const Value.absent()
          : Value(priority),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
    );
  }

  factory RecurrenceOverrideRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurrenceOverrideRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      ruleId: serializer.fromJson<String>(json['ruleId']),
      occurrenceDate: serializer.fromJson<LocalDate>(json['occurrenceDate']),
      rescheduledTo: serializer.fromJson<LocalDate?>(json['rescheduledTo']),
      status: serializer.fromJson<TaskStatus?>(json['status']),
      priority: serializer.fromJson<Priority?>(json['priority']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'ruleId': serializer.toJson<String>(ruleId),
      'occurrenceDate': serializer.toJson<LocalDate>(occurrenceDate),
      'rescheduledTo': serializer.toJson<LocalDate?>(rescheduledTo),
      'status': serializer.toJson<TaskStatus?>(status),
      'priority': serializer.toJson<Priority?>(priority),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  RecurrenceOverrideRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? ruleId,
          LocalDate? occurrenceDate,
          Value<LocalDate?> rescheduledTo = const Value.absent(),
          Value<TaskStatus?> status = const Value.absent(),
          Value<Priority?> priority = const Value.absent(),
          Value<String?> notes = const Value.absent()}) =>
      RecurrenceOverrideRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        ruleId: ruleId ?? this.ruleId,
        occurrenceDate: occurrenceDate ?? this.occurrenceDate,
        rescheduledTo:
            rescheduledTo.present ? rescheduledTo.value : this.rescheduledTo,
        status: status.present ? status.value : this.status,
        priority: priority.present ? priority.value : this.priority,
        notes: notes.present ? notes.value : this.notes,
      );
  RecurrenceOverrideRow copyWithCompanion(RecurrenceOverridesCompanion data) {
    return RecurrenceOverrideRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      ruleId: data.ruleId.present ? data.ruleId.value : this.ruleId,
      occurrenceDate: data.occurrenceDate.present
          ? data.occurrenceDate.value
          : this.occurrenceDate,
      rescheduledTo: data.rescheduledTo.present
          ? data.rescheduledTo.value
          : this.rescheduledTo,
      status: data.status.present ? data.status.value : this.status,
      priority: data.priority.present ? data.priority.value : this.priority,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurrenceOverrideRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('ruleId: $ruleId, ')
          ..write('occurrenceDate: $occurrenceDate, ')
          ..write('rescheduledTo: $rescheduledTo, ')
          ..write('status: $status, ')
          ..write('priority: $priority, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      ruleId, occurrenceDate, rescheduledTo, status, priority, notes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurrenceOverrideRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.ruleId == this.ruleId &&
          other.occurrenceDate == this.occurrenceDate &&
          other.rescheduledTo == this.rescheduledTo &&
          other.status == this.status &&
          other.priority == this.priority &&
          other.notes == this.notes);
}

class RecurrenceOverridesCompanion
    extends UpdateCompanion<RecurrenceOverrideRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> ruleId;
  final Value<LocalDate> occurrenceDate;
  final Value<LocalDate?> rescheduledTo;
  final Value<TaskStatus?> status;
  final Value<Priority?> priority;
  final Value<String?> notes;
  final Value<int> rowid;
  const RecurrenceOverridesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.ruleId = const Value.absent(),
    this.occurrenceDate = const Value.absent(),
    this.rescheduledTo = const Value.absent(),
    this.status = const Value.absent(),
    this.priority = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurrenceOverridesCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String ruleId,
    required LocalDate occurrenceDate,
    this.rescheduledTo = const Value.absent(),
    this.status = const Value.absent(),
    this.priority = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        ruleId = Value(ruleId),
        occurrenceDate = Value(occurrenceDate);
  static Insertable<RecurrenceOverrideRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? ruleId,
    Expression<String>? occurrenceDate,
    Expression<String>? rescheduledTo,
    Expression<String>? status,
    Expression<String>? priority,
    Expression<String>? notes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (ruleId != null) 'rule_id': ruleId,
      if (occurrenceDate != null) 'occurrence_date': occurrenceDate,
      if (rescheduledTo != null) 'rescheduled_to': rescheduledTo,
      if (status != null) 'status': status,
      if (priority != null) 'priority': priority,
      if (notes != null) 'notes': notes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurrenceOverridesCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? ruleId,
      Value<LocalDate>? occurrenceDate,
      Value<LocalDate?>? rescheduledTo,
      Value<TaskStatus?>? status,
      Value<Priority?>? priority,
      Value<String?>? notes,
      Value<int>? rowid}) {
    return RecurrenceOverridesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      ruleId: ruleId ?? this.ruleId,
      occurrenceDate: occurrenceDate ?? this.occurrenceDate,
      rescheduledTo: rescheduledTo ?? this.rescheduledTo,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      notes: notes ?? this.notes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (ruleId.present) {
      map['rule_id'] = Variable<String>(ruleId.value);
    }
    if (occurrenceDate.present) {
      map['occurrence_date'] = Variable<String>($RecurrenceOverridesTable
          .$converteroccurrenceDate
          .toSql(occurrenceDate.value));
    }
    if (rescheduledTo.present) {
      map['rescheduled_to'] = Variable<String>($RecurrenceOverridesTable
          .$converterrescheduledTon
          .toSql(rescheduledTo.value));
    }
    if (status.present) {
      map['status'] = Variable<String>(
          $RecurrenceOverridesTable.$converterstatusn.toSql(status.value));
    }
    if (priority.present) {
      map['priority'] = Variable<String>(
          $RecurrenceOverridesTable.$converterpriorityn.toSql(priority.value));
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurrenceOverridesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('ruleId: $ruleId, ')
          ..write('occurrenceDate: $occurrenceDate, ')
          ..write('rescheduledTo: $rescheduledTo, ')
          ..write('status: $status, ')
          ..write('priority: $priority, ')
          ..write('notes: $notes, ')
          ..write('rowid: $rowid')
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
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<Currency, String> currency =
      GeneratedColumn<String>('currency', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<Currency>($AccountsTable.$convertercurrency);
  static const VerificationMeta _openingBalanceMinorMeta =
      const VerificationMeta('openingBalanceMinor');
  @override
  late final GeneratedColumn<int> openingBalanceMinor = GeneratedColumn<int>(
      'opening_balance_minor', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _archivedMeta =
      const VerificationMeta('archived');
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
      'archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        name,
        kind,
        currency,
        openingBalanceMinor,
        archived,
        position
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(Insertable<AccountRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('opening_balance_minor')) {
      context.handle(
          _openingBalanceMinorMeta,
          openingBalanceMinor.isAcceptableOrUnknown(
              data['opening_balance_minor']!, _openingBalanceMinorMeta));
    } else if (isInserting) {
      context.missing(_openingBalanceMinorMeta);
    }
    if (data.containsKey('archived')) {
      context.handle(_archivedMeta,
          archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      currency: $AccountsTable.$convertercurrency.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!),
      openingBalanceMinor: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}opening_balance_minor'])!,
      archived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}archived'])!,
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  static TypeConverter<Currency, String> $convertercurrency =
      const CurrencyConverter();
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String name;

  /// `cash`, `bank`, `card`, `wallet`.
  final String kind;
  final Currency currency;

  /// What the account held before any recorded transaction. Set once at
  /// creation.
  ///
  /// This is **not** a running total. There is deliberately no `balance`
  /// column: a balance is `opening_balance + sum(live records)`, computed on
  /// demand. The old app stored one and updated it in place while also
  /// recomputing it from transactions, so the two drifted and `contributeToGoal`
  /// silently erased contributions.
  final int openingBalanceMinor;
  final bool archived;
  final int position;
  const AccountRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.name,
      required this.kind,
      required this.currency,
      required this.openingBalanceMinor,
      required this.archived,
      required this.position});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['name'] = Variable<String>(name);
    map['kind'] = Variable<String>(kind);
    {
      map['currency'] =
          Variable<String>($AccountsTable.$convertercurrency.toSql(currency));
    }
    map['opening_balance_minor'] = Variable<int>(openingBalanceMinor);
    map['archived'] = Variable<bool>(archived);
    map['position'] = Variable<int>(position);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
      kind: Value(kind),
      currency: Value(currency),
      openingBalanceMinor: Value(openingBalanceMinor),
      archived: Value(archived),
      position: Value(position),
    );
  }

  factory AccountRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<String>(json['kind']),
      currency: serializer.fromJson<Currency>(json['currency']),
      openingBalanceMinor:
          serializer.fromJson<int>(json['openingBalanceMinor']),
      archived: serializer.fromJson<bool>(json['archived']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(kind),
      'currency': serializer.toJson<Currency>(currency),
      'openingBalanceMinor': serializer.toJson<int>(openingBalanceMinor),
      'archived': serializer.toJson<bool>(archived),
      'position': serializer.toJson<int>(position),
    };
  }

  AccountRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? name,
          String? kind,
          Currency? currency,
          int? openingBalanceMinor,
          bool? archived,
          int? position}) =>
      AccountRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        currency: currency ?? this.currency,
        openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
        archived: archived ?? this.archived,
        position: position ?? this.position,
      );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      currency: data.currency.present ? data.currency.value : this.currency,
      openingBalanceMinor: data.openingBalanceMinor.present
          ? data.openingBalanceMinor.value
          : this.openingBalanceMinor,
      archived: data.archived.present ? data.archived.value : this.archived,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('currency: $currency, ')
          ..write('openingBalanceMinor: $openingBalanceMinor, ')
          ..write('archived: $archived, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      name, kind, currency, openingBalanceMinor, archived, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.currency == this.currency &&
          other.openingBalanceMinor == this.openingBalanceMinor &&
          other.archived == this.archived &&
          other.position == this.position);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> name;
  final Value<String> kind;
  final Value<Currency> currency;
  final Value<int> openingBalanceMinor;
  final Value<bool> archived;
  final Value<int> position;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.currency = const Value.absent(),
    this.openingBalanceMinor = const Value.absent(),
    this.archived = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String name,
    required String kind,
    required Currency currency,
    required int openingBalanceMinor,
    this.archived = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        name = Value(name),
        kind = Value(kind),
        currency = Value(currency),
        openingBalanceMinor = Value(openingBalanceMinor);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<String>? currency,
    Expression<int>? openingBalanceMinor,
    Expression<bool>? archived,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (currency != null) 'currency': currency,
      if (openingBalanceMinor != null)
        'opening_balance_minor': openingBalanceMinor,
      if (archived != null) 'archived': archived,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? name,
      Value<String>? kind,
      Value<Currency>? currency,
      Value<int>? openingBalanceMinor,
      Value<bool>? archived,
      Value<int>? position,
      Value<int>? rowid}) {
    return AccountsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      currency: currency ?? this.currency,
      openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
      archived: archived ?? this.archived,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(
          $AccountsTable.$convertercurrency.toSql(currency.value));
    }
    if (openingBalanceMinor.present) {
      map['opening_balance_minor'] = Variable<int>(openingBalanceMinor.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('currency: $currency, ')
          ..write('openingBalanceMinor: $openingBalanceMinor, ')
          ..write('archived: $archived, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FinanceCategoriesTable extends FinanceCategories
    with TableInfo<$FinanceCategoriesTable, FinanceCategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FinanceCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<String> colour = GeneratedColumn<String>(
      'colour', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
      'icon', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, hlc, updatedAt, lastDeviceId, deletedAt, name, kind, colour, icon];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'finance_categories';
  @override
  VerificationContext validateIntegrity(Insertable<FinanceCategoryRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('colour')) {
      context.handle(_colourMeta,
          colour.isAcceptableOrUnknown(data['colour']!, _colourMeta));
    }
    if (data.containsKey('icon')) {
      context.handle(
          _iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FinanceCategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FinanceCategoryRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      colour: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}colour']),
      icon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon']),
    );
  }

  @override
  $FinanceCategoriesTable createAlias(String alias) {
    return $FinanceCategoriesTable(attachedDatabase, alias);
  }
}

class FinanceCategoryRow extends DataClass
    implements Insertable<FinanceCategoryRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String name;

  /// `income` or `expense`.
  final String kind;
  final String? colour;
  final String? icon;
  const FinanceCategoryRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.name,
      required this.kind,
      this.colour,
      this.icon});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['name'] = Variable<String>(name);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || colour != null) {
      map['colour'] = Variable<String>(colour);
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    return map;
  }

  FinanceCategoriesCompanion toCompanion(bool nullToAbsent) {
    return FinanceCategoriesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
      kind: Value(kind),
      colour:
          colour == null && nullToAbsent ? const Value.absent() : Value(colour),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
    );
  }

  factory FinanceCategoryRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FinanceCategoryRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<String>(json['kind']),
      colour: serializer.fromJson<String?>(json['colour']),
      icon: serializer.fromJson<String?>(json['icon']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(kind),
      'colour': serializer.toJson<String?>(colour),
      'icon': serializer.toJson<String?>(icon),
    };
  }

  FinanceCategoryRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? name,
          String? kind,
          Value<String?> colour = const Value.absent(),
          Value<String?> icon = const Value.absent()}) =>
      FinanceCategoryRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        colour: colour.present ? colour.value : this.colour,
        icon: icon.present ? icon.value : this.icon,
      );
  FinanceCategoryRow copyWithCompanion(FinanceCategoriesCompanion data) {
    return FinanceCategoryRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      colour: data.colour.present ? data.colour.value : this.colour,
      icon: data.icon.present ? data.icon.value : this.icon,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FinanceCategoryRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, hlc, updatedAt, lastDeviceId, deletedAt, name, kind, colour, icon);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FinanceCategoryRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.colour == this.colour &&
          other.icon == this.icon);
}

class FinanceCategoriesCompanion extends UpdateCompanion<FinanceCategoryRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> name;
  final Value<String> kind;
  final Value<String?> colour;
  final Value<String?> icon;
  final Value<int> rowid;
  const FinanceCategoriesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.colour = const Value.absent(),
    this.icon = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FinanceCategoriesCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String name,
    required String kind,
    this.colour = const Value.absent(),
    this.icon = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        name = Value(name),
        kind = Value(kind);
  static Insertable<FinanceCategoryRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<String>? colour,
    Expression<String>? icon,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (colour != null) 'colour': colour,
      if (icon != null) 'icon': icon,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FinanceCategoriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? name,
      Value<String>? kind,
      Value<String?>? colour,
      Value<String?>? icon,
      Value<int>? rowid}) {
    return FinanceCategoriesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      colour: colour ?? this.colour,
      icon: icon ?? this.icon,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (colour.present) {
      map['colour'] = Variable<String>(colour.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FinanceCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, TransactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _supersedesIdMeta =
      const VerificationMeta('supersedesId');
  @override
  late final GeneratedColumn<String> supersedesId = GeneratedColumn<String>(
      'supersedes_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'NULL COLLATE BINARY');
  static const VerificationMeta _supersededByIdMeta =
      const VerificationMeta('supersededById');
  @override
  late final GeneratedColumn<String> supersededById = GeneratedColumn<String>(
      'superseded_by_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'NULL COLLATE BINARY');
  static const VerificationMeta _reversesIdMeta =
      const VerificationMeta('reversesId');
  @override
  late final GeneratedColumn<String> reversesId = GeneratedColumn<String>(
      'reverses_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'NULL COLLATE BINARY');
  static const VerificationMeta _voidedAtMeta =
      const VerificationMeta('voidedAt');
  @override
  late final GeneratedColumn<int> voidedAt = GeneratedColumn<int>(
      'voided_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _voidReasonMeta =
      const VerificationMeta('voidReason');
  @override
  late final GeneratedColumn<String> voidReason = GeneratedColumn<String>(
      'void_reason', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _accountIdMeta =
      const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
      'account_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES accounts(id) ON DELETE RESTRICT');
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'NULL COLLATE BINARY REFERENCES finance_categories(id) ON DELETE RESTRICT');
  static const VerificationMeta _entryTypeMeta =
      const VerificationMeta('entryType');
  @override
  late final GeneratedColumn<String> entryType = GeneratedColumn<String>(
      'entry_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountMinorMeta =
      const VerificationMeta('amountMinor');
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
      'amount_minor', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<Currency, String> currency =
      GeneratedColumn<String>('currency', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<Currency>($TransactionsTable.$convertercurrency);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>('date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($TransactionsTable.$converterdate);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        supersedesId,
        supersededById,
        reversesId,
        voidedAt,
        voidReason,
        accountId,
        categoryId,
        entryType,
        amountMinor,
        currency,
        date,
        description
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(Insertable<TransactionRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('supersedes_id')) {
      context.handle(
          _supersedesIdMeta,
          supersedesId.isAcceptableOrUnknown(
              data['supersedes_id']!, _supersedesIdMeta));
    }
    if (data.containsKey('superseded_by_id')) {
      context.handle(
          _supersededByIdMeta,
          supersededById.isAcceptableOrUnknown(
              data['superseded_by_id']!, _supersededByIdMeta));
    }
    if (data.containsKey('reverses_id')) {
      context.handle(
          _reversesIdMeta,
          reversesId.isAcceptableOrUnknown(
              data['reverses_id']!, _reversesIdMeta));
    }
    if (data.containsKey('voided_at')) {
      context.handle(_voidedAtMeta,
          voidedAt.isAcceptableOrUnknown(data['voided_at']!, _voidedAtMeta));
    }
    if (data.containsKey('void_reason')) {
      context.handle(
          _voidReasonMeta,
          voidReason.isAcceptableOrUnknown(
              data['void_reason']!, _voidReasonMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta,
          accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('entry_type')) {
      context.handle(_entryTypeMeta,
          entryType.isAcceptableOrUnknown(data['entry_type']!, _entryTypeMeta));
    } else if (isInserting) {
      context.missing(_entryTypeMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
          _amountMinorMeta,
          amountMinor.isAcceptableOrUnknown(
              data['amount_minor']!, _amountMinorMeta));
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      supersedesId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}supersedes_id']),
      supersededById: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}superseded_by_id']),
      reversesId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reverses_id']),
      voidedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}voided_at']),
      voidReason: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}void_reason']),
      accountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id']),
      entryType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entry_type'])!,
      amountMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount_minor'])!,
      currency: $TransactionsTable.$convertercurrency.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!),
      date: $TransactionsTable.$converterdate.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!),
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }

  static TypeConverter<Currency, String> $convertercurrency =
      const CurrencyConverter();
  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
}

class TransactionRow extends DataClass implements Insertable<TransactionRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;

  /// The row this one corrects, if it is a correction.
  ///
  /// The foreign key is declared per table rather than here, because each money
  /// table's correction chain stays inside itself: a corrected transfer
  /// supersedes a transfer, never a transaction. See each table's
  /// [Table.customConstraints].
  final String? supersedesId;

  /// The inverse of [supersedesId]. Set on the row that has been corrected.
  ///
  /// Balance queries filter on this being null, so computing a total never has
  /// to walk the chain.
  final String? supersededById;

  /// The row this one reverses, if it is a reversal.
  ///
  /// A reversal is not a correction. The original really happened and stays
  /// counted; the two net to zero and both remain visible. Refunds are common
  /// enough in a personal finance app to deserve their own path.
  final String? reversesId;

  /// Void marker: excluded from every total, retained in the audit view.
  ///
  /// Deliberately **not** the sync tombstone. `deleted_at` means gone and will
  /// be purged; `voided_at` means this fact does not count but the record of it
  /// does. Reconciling against a real bank statement months later needs to see
  /// what was voided and when.
  final int? voidedAt;

  /// Optional user note explaining the void.
  final String? voidReason;

  /// `RESTRICT` by policy, not only by sync class. Deleting an account that
  /// still has transactions must be refused; the user reassigns them first.
  final String accountId;
  final String? categoryId;

  /// `income` or `expense`.
  final String entryType;
  final int amountMinor;
  final Currency currency;
  final LocalDate date;

  /// Description and category are **not** money facts, so editing them happens
  /// in place and writes no supersession row. Recategorising a year of
  /// groceries must not produce 200 correction records.
  final String? description;
  const TransactionRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      this.supersedesId,
      this.supersededById,
      this.reversesId,
      this.voidedAt,
      this.voidReason,
      required this.accountId,
      this.categoryId,
      required this.entryType,
      required this.amountMinor,
      required this.currency,
      required this.date,
      this.description});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    if (!nullToAbsent || supersedesId != null) {
      map['supersedes_id'] = Variable<String>(supersedesId);
    }
    if (!nullToAbsent || supersededById != null) {
      map['superseded_by_id'] = Variable<String>(supersededById);
    }
    if (!nullToAbsent || reversesId != null) {
      map['reverses_id'] = Variable<String>(reversesId);
    }
    if (!nullToAbsent || voidedAt != null) {
      map['voided_at'] = Variable<int>(voidedAt);
    }
    if (!nullToAbsent || voidReason != null) {
      map['void_reason'] = Variable<String>(voidReason);
    }
    map['account_id'] = Variable<String>(accountId);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['entry_type'] = Variable<String>(entryType);
    map['amount_minor'] = Variable<int>(amountMinor);
    {
      map['currency'] = Variable<String>(
          $TransactionsTable.$convertercurrency.toSql(currency));
    }
    {
      map['date'] =
          Variable<String>($TransactionsTable.$converterdate.toSql(date));
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      supersedesId: supersedesId == null && nullToAbsent
          ? const Value.absent()
          : Value(supersedesId),
      supersededById: supersededById == null && nullToAbsent
          ? const Value.absent()
          : Value(supersededById),
      reversesId: reversesId == null && nullToAbsent
          ? const Value.absent()
          : Value(reversesId),
      voidedAt: voidedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(voidedAt),
      voidReason: voidReason == null && nullToAbsent
          ? const Value.absent()
          : Value(voidReason),
      accountId: Value(accountId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      entryType: Value(entryType),
      amountMinor: Value(amountMinor),
      currency: Value(currency),
      date: Value(date),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
    );
  }

  factory TransactionRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      supersedesId: serializer.fromJson<String?>(json['supersedesId']),
      supersededById: serializer.fromJson<String?>(json['supersededById']),
      reversesId: serializer.fromJson<String?>(json['reversesId']),
      voidedAt: serializer.fromJson<int?>(json['voidedAt']),
      voidReason: serializer.fromJson<String?>(json['voidReason']),
      accountId: serializer.fromJson<String>(json['accountId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      entryType: serializer.fromJson<String>(json['entryType']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      currency: serializer.fromJson<Currency>(json['currency']),
      date: serializer.fromJson<LocalDate>(json['date']),
      description: serializer.fromJson<String?>(json['description']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'supersedesId': serializer.toJson<String?>(supersedesId),
      'supersededById': serializer.toJson<String?>(supersededById),
      'reversesId': serializer.toJson<String?>(reversesId),
      'voidedAt': serializer.toJson<int?>(voidedAt),
      'voidReason': serializer.toJson<String?>(voidReason),
      'accountId': serializer.toJson<String>(accountId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'entryType': serializer.toJson<String>(entryType),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'currency': serializer.toJson<Currency>(currency),
      'date': serializer.toJson<LocalDate>(date),
      'description': serializer.toJson<String?>(description),
    };
  }

  TransactionRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          Value<String?> supersedesId = const Value.absent(),
          Value<String?> supersededById = const Value.absent(),
          Value<String?> reversesId = const Value.absent(),
          Value<int?> voidedAt = const Value.absent(),
          Value<String?> voidReason = const Value.absent(),
          String? accountId,
          Value<String?> categoryId = const Value.absent(),
          String? entryType,
          int? amountMinor,
          Currency? currency,
          LocalDate? date,
          Value<String?> description = const Value.absent()}) =>
      TransactionRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        supersedesId:
            supersedesId.present ? supersedesId.value : this.supersedesId,
        supersededById:
            supersededById.present ? supersededById.value : this.supersededById,
        reversesId: reversesId.present ? reversesId.value : this.reversesId,
        voidedAt: voidedAt.present ? voidedAt.value : this.voidedAt,
        voidReason: voidReason.present ? voidReason.value : this.voidReason,
        accountId: accountId ?? this.accountId,
        categoryId: categoryId.present ? categoryId.value : this.categoryId,
        entryType: entryType ?? this.entryType,
        amountMinor: amountMinor ?? this.amountMinor,
        currency: currency ?? this.currency,
        date: date ?? this.date,
        description: description.present ? description.value : this.description,
      );
  TransactionRow copyWithCompanion(TransactionsCompanion data) {
    return TransactionRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      supersedesId: data.supersedesId.present
          ? data.supersedesId.value
          : this.supersedesId,
      supersededById: data.supersededById.present
          ? data.supersededById.value
          : this.supersededById,
      reversesId:
          data.reversesId.present ? data.reversesId.value : this.reversesId,
      voidedAt: data.voidedAt.present ? data.voidedAt.value : this.voidedAt,
      voidReason:
          data.voidReason.present ? data.voidReason.value : this.voidReason,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      entryType: data.entryType.present ? data.entryType.value : this.entryType,
      amountMinor:
          data.amountMinor.present ? data.amountMinor.value : this.amountMinor,
      currency: data.currency.present ? data.currency.value : this.currency,
      date: data.date.present ? data.date.value : this.date,
      description:
          data.description.present ? data.description.value : this.description,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('supersedesId: $supersedesId, ')
          ..write('supersededById: $supersededById, ')
          ..write('reversesId: $reversesId, ')
          ..write('voidedAt: $voidedAt, ')
          ..write('voidReason: $voidReason, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('entryType: $entryType, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('date: $date, ')
          ..write('description: $description')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      hlc,
      updatedAt,
      lastDeviceId,
      deletedAt,
      supersedesId,
      supersededById,
      reversesId,
      voidedAt,
      voidReason,
      accountId,
      categoryId,
      entryType,
      amountMinor,
      currency,
      date,
      description);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.supersedesId == this.supersedesId &&
          other.supersededById == this.supersededById &&
          other.reversesId == this.reversesId &&
          other.voidedAt == this.voidedAt &&
          other.voidReason == this.voidReason &&
          other.accountId == this.accountId &&
          other.categoryId == this.categoryId &&
          other.entryType == this.entryType &&
          other.amountMinor == this.amountMinor &&
          other.currency == this.currency &&
          other.date == this.date &&
          other.description == this.description);
}

class TransactionsCompanion extends UpdateCompanion<TransactionRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String?> supersedesId;
  final Value<String?> supersededById;
  final Value<String?> reversesId;
  final Value<int?> voidedAt;
  final Value<String?> voidReason;
  final Value<String> accountId;
  final Value<String?> categoryId;
  final Value<String> entryType;
  final Value<int> amountMinor;
  final Value<Currency> currency;
  final Value<LocalDate> date;
  final Value<String?> description;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.supersedesId = const Value.absent(),
    this.supersededById = const Value.absent(),
    this.reversesId = const Value.absent(),
    this.voidedAt = const Value.absent(),
    this.voidReason = const Value.absent(),
    this.accountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.entryType = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.currency = const Value.absent(),
    this.date = const Value.absent(),
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    this.supersedesId = const Value.absent(),
    this.supersededById = const Value.absent(),
    this.reversesId = const Value.absent(),
    this.voidedAt = const Value.absent(),
    this.voidReason = const Value.absent(),
    required String accountId,
    this.categoryId = const Value.absent(),
    required String entryType,
    required int amountMinor,
    required Currency currency,
    required LocalDate date,
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        accountId = Value(accountId),
        entryType = Value(entryType),
        amountMinor = Value(amountMinor),
        currency = Value(currency),
        date = Value(date);
  static Insertable<TransactionRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? supersedesId,
    Expression<String>? supersededById,
    Expression<String>? reversesId,
    Expression<int>? voidedAt,
    Expression<String>? voidReason,
    Expression<String>? accountId,
    Expression<String>? categoryId,
    Expression<String>? entryType,
    Expression<int>? amountMinor,
    Expression<String>? currency,
    Expression<String>? date,
    Expression<String>? description,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (supersedesId != null) 'supersedes_id': supersedesId,
      if (supersededById != null) 'superseded_by_id': supersededById,
      if (reversesId != null) 'reverses_id': reversesId,
      if (voidedAt != null) 'voided_at': voidedAt,
      if (voidReason != null) 'void_reason': voidReason,
      if (accountId != null) 'account_id': accountId,
      if (categoryId != null) 'category_id': categoryId,
      if (entryType != null) 'entry_type': entryType,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (currency != null) 'currency': currency,
      if (date != null) 'date': date,
      if (description != null) 'description': description,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String?>? supersedesId,
      Value<String?>? supersededById,
      Value<String?>? reversesId,
      Value<int?>? voidedAt,
      Value<String?>? voidReason,
      Value<String>? accountId,
      Value<String?>? categoryId,
      Value<String>? entryType,
      Value<int>? amountMinor,
      Value<Currency>? currency,
      Value<LocalDate>? date,
      Value<String?>? description,
      Value<int>? rowid}) {
    return TransactionsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      supersedesId: supersedesId ?? this.supersedesId,
      supersededById: supersededById ?? this.supersededById,
      reversesId: reversesId ?? this.reversesId,
      voidedAt: voidedAt ?? this.voidedAt,
      voidReason: voidReason ?? this.voidReason,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      entryType: entryType ?? this.entryType,
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency ?? this.currency,
      date: date ?? this.date,
      description: description ?? this.description,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (supersedesId.present) {
      map['supersedes_id'] = Variable<String>(supersedesId.value);
    }
    if (supersededById.present) {
      map['superseded_by_id'] = Variable<String>(supersededById.value);
    }
    if (reversesId.present) {
      map['reverses_id'] = Variable<String>(reversesId.value);
    }
    if (voidedAt.present) {
      map['voided_at'] = Variable<int>(voidedAt.value);
    }
    if (voidReason.present) {
      map['void_reason'] = Variable<String>(voidReason.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (entryType.present) {
      map['entry_type'] = Variable<String>(entryType.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(
          $TransactionsTable.$convertercurrency.toSql(currency.value));
    }
    if (date.present) {
      map['date'] =
          Variable<String>($TransactionsTable.$converterdate.toSql(date.value));
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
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
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('supersedesId: $supersedesId, ')
          ..write('supersededById: $supersededById, ')
          ..write('reversesId: $reversesId, ')
          ..write('voidedAt: $voidedAt, ')
          ..write('voidReason: $voidReason, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('entryType: $entryType, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('date: $date, ')
          ..write('description: $description, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransfersTable extends Transfers
    with TableInfo<$TransfersTable, TransferRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransfersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _supersedesIdMeta =
      const VerificationMeta('supersedesId');
  @override
  late final GeneratedColumn<String> supersedesId = GeneratedColumn<String>(
      'supersedes_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'NULL COLLATE BINARY');
  static const VerificationMeta _supersededByIdMeta =
      const VerificationMeta('supersededById');
  @override
  late final GeneratedColumn<String> supersededById = GeneratedColumn<String>(
      'superseded_by_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'NULL COLLATE BINARY');
  static const VerificationMeta _reversesIdMeta =
      const VerificationMeta('reversesId');
  @override
  late final GeneratedColumn<String> reversesId = GeneratedColumn<String>(
      'reverses_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'NULL COLLATE BINARY');
  static const VerificationMeta _voidedAtMeta =
      const VerificationMeta('voidedAt');
  @override
  late final GeneratedColumn<int> voidedAt = GeneratedColumn<int>(
      'voided_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _voidReasonMeta =
      const VerificationMeta('voidReason');
  @override
  late final GeneratedColumn<String> voidReason = GeneratedColumn<String>(
      'void_reason', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _fromAccountIdMeta =
      const VerificationMeta('fromAccountId');
  @override
  late final GeneratedColumn<String> fromAccountId = GeneratedColumn<String>(
      'from_account_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES accounts(id) ON DELETE RESTRICT');
  static const VerificationMeta _toAccountIdMeta =
      const VerificationMeta('toAccountId');
  @override
  late final GeneratedColumn<String> toAccountId = GeneratedColumn<String>(
      'to_account_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES accounts(id) ON DELETE RESTRICT');
  static const VerificationMeta _amountMinorMeta =
      const VerificationMeta('amountMinor');
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
      'amount_minor', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<Currency, String> currency =
      GeneratedColumn<String>('currency', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<Currency>($TransfersTable.$convertercurrency);
  static const VerificationMeta _feeMinorMeta =
      const VerificationMeta('feeMinor');
  @override
  late final GeneratedColumn<int> feeMinor = GeneratedColumn<int>(
      'fee_minor', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _feeAccountIdMeta =
      const VerificationMeta('feeAccountId');
  @override
  late final GeneratedColumn<String> feeAccountId = GeneratedColumn<String>(
      'fee_account_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'NULL COLLATE BINARY REFERENCES accounts(id) ON DELETE RESTRICT');
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>('date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($TransfersTable.$converterdate);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        supersedesId,
        supersededById,
        reversesId,
        voidedAt,
        voidReason,
        fromAccountId,
        toAccountId,
        amountMinor,
        currency,
        feeMinor,
        feeAccountId,
        date,
        description
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transfers';
  @override
  VerificationContext validateIntegrity(Insertable<TransferRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('supersedes_id')) {
      context.handle(
          _supersedesIdMeta,
          supersedesId.isAcceptableOrUnknown(
              data['supersedes_id']!, _supersedesIdMeta));
    }
    if (data.containsKey('superseded_by_id')) {
      context.handle(
          _supersededByIdMeta,
          supersededById.isAcceptableOrUnknown(
              data['superseded_by_id']!, _supersededByIdMeta));
    }
    if (data.containsKey('reverses_id')) {
      context.handle(
          _reversesIdMeta,
          reversesId.isAcceptableOrUnknown(
              data['reverses_id']!, _reversesIdMeta));
    }
    if (data.containsKey('voided_at')) {
      context.handle(_voidedAtMeta,
          voidedAt.isAcceptableOrUnknown(data['voided_at']!, _voidedAtMeta));
    }
    if (data.containsKey('void_reason')) {
      context.handle(
          _voidReasonMeta,
          voidReason.isAcceptableOrUnknown(
              data['void_reason']!, _voidReasonMeta));
    }
    if (data.containsKey('from_account_id')) {
      context.handle(
          _fromAccountIdMeta,
          fromAccountId.isAcceptableOrUnknown(
              data['from_account_id']!, _fromAccountIdMeta));
    } else if (isInserting) {
      context.missing(_fromAccountIdMeta);
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
          _toAccountIdMeta,
          toAccountId.isAcceptableOrUnknown(
              data['to_account_id']!, _toAccountIdMeta));
    } else if (isInserting) {
      context.missing(_toAccountIdMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
          _amountMinorMeta,
          amountMinor.isAcceptableOrUnknown(
              data['amount_minor']!, _amountMinorMeta));
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('fee_minor')) {
      context.handle(_feeMinorMeta,
          feeMinor.isAcceptableOrUnknown(data['fee_minor']!, _feeMinorMeta));
    }
    if (data.containsKey('fee_account_id')) {
      context.handle(
          _feeAccountIdMeta,
          feeAccountId.isAcceptableOrUnknown(
              data['fee_account_id']!, _feeAccountIdMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransferRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransferRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      supersedesId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}supersedes_id']),
      supersededById: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}superseded_by_id']),
      reversesId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reverses_id']),
      voidedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}voided_at']),
      voidReason: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}void_reason']),
      fromAccountId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}from_account_id'])!,
      toAccountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}to_account_id'])!,
      amountMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount_minor'])!,
      currency: $TransfersTable.$convertercurrency.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!),
      feeMinor: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fee_minor'])!,
      feeAccountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}fee_account_id']),
      date: $TransfersTable.$converterdate.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!),
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
    );
  }

  @override
  $TransfersTable createAlias(String alias) {
    return $TransfersTable(attachedDatabase, alias);
  }

  static TypeConverter<Currency, String> $convertercurrency =
      const CurrencyConverter();
  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
}

class TransferRow extends DataClass implements Insertable<TransferRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;

  /// The row this one corrects, if it is a correction.
  ///
  /// The foreign key is declared per table rather than here, because each money
  /// table's correction chain stays inside itself: a corrected transfer
  /// supersedes a transfer, never a transaction. See each table's
  /// [Table.customConstraints].
  final String? supersedesId;

  /// The inverse of [supersedesId]. Set on the row that has been corrected.
  ///
  /// Balance queries filter on this being null, so computing a total never has
  /// to walk the chain.
  final String? supersededById;

  /// The row this one reverses, if it is a reversal.
  ///
  /// A reversal is not a correction. The original really happened and stays
  /// counted; the two net to zero and both remain visible. Refunds are common
  /// enough in a personal finance app to deserve their own path.
  final String? reversesId;

  /// Void marker: excluded from every total, retained in the audit view.
  ///
  /// Deliberately **not** the sync tombstone. `deleted_at` means gone and will
  /// be purged; `voided_at` means this fact does not count but the record of it
  /// does. Reconciling against a real bank statement months later needs to see
  /// what was voided and when.
  final int? voidedAt;

  /// Optional user note explaining the void.
  final String? voidReason;
  final String fromAccountId;
  final String toAccountId;
  final int amountMinor;
  final Currency currency;

  /// A transfer fee, charged separately rather than folded into the amount, so
  /// it stays visible in spending analysis.
  final int feeMinor;

  /// Which account bears the fee. Null means [fromAccountId].
  final String? feeAccountId;
  final LocalDate date;
  final String? description;
  const TransferRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      this.supersedesId,
      this.supersededById,
      this.reversesId,
      this.voidedAt,
      this.voidReason,
      required this.fromAccountId,
      required this.toAccountId,
      required this.amountMinor,
      required this.currency,
      required this.feeMinor,
      this.feeAccountId,
      required this.date,
      this.description});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    if (!nullToAbsent || supersedesId != null) {
      map['supersedes_id'] = Variable<String>(supersedesId);
    }
    if (!nullToAbsent || supersededById != null) {
      map['superseded_by_id'] = Variable<String>(supersededById);
    }
    if (!nullToAbsent || reversesId != null) {
      map['reverses_id'] = Variable<String>(reversesId);
    }
    if (!nullToAbsent || voidedAt != null) {
      map['voided_at'] = Variable<int>(voidedAt);
    }
    if (!nullToAbsent || voidReason != null) {
      map['void_reason'] = Variable<String>(voidReason);
    }
    map['from_account_id'] = Variable<String>(fromAccountId);
    map['to_account_id'] = Variable<String>(toAccountId);
    map['amount_minor'] = Variable<int>(amountMinor);
    {
      map['currency'] =
          Variable<String>($TransfersTable.$convertercurrency.toSql(currency));
    }
    map['fee_minor'] = Variable<int>(feeMinor);
    if (!nullToAbsent || feeAccountId != null) {
      map['fee_account_id'] = Variable<String>(feeAccountId);
    }
    {
      map['date'] =
          Variable<String>($TransfersTable.$converterdate.toSql(date));
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    return map;
  }

  TransfersCompanion toCompanion(bool nullToAbsent) {
    return TransfersCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      supersedesId: supersedesId == null && nullToAbsent
          ? const Value.absent()
          : Value(supersedesId),
      supersededById: supersededById == null && nullToAbsent
          ? const Value.absent()
          : Value(supersededById),
      reversesId: reversesId == null && nullToAbsent
          ? const Value.absent()
          : Value(reversesId),
      voidedAt: voidedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(voidedAt),
      voidReason: voidReason == null && nullToAbsent
          ? const Value.absent()
          : Value(voidReason),
      fromAccountId: Value(fromAccountId),
      toAccountId: Value(toAccountId),
      amountMinor: Value(amountMinor),
      currency: Value(currency),
      feeMinor: Value(feeMinor),
      feeAccountId: feeAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(feeAccountId),
      date: Value(date),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
    );
  }

  factory TransferRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransferRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      supersedesId: serializer.fromJson<String?>(json['supersedesId']),
      supersededById: serializer.fromJson<String?>(json['supersededById']),
      reversesId: serializer.fromJson<String?>(json['reversesId']),
      voidedAt: serializer.fromJson<int?>(json['voidedAt']),
      voidReason: serializer.fromJson<String?>(json['voidReason']),
      fromAccountId: serializer.fromJson<String>(json['fromAccountId']),
      toAccountId: serializer.fromJson<String>(json['toAccountId']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      currency: serializer.fromJson<Currency>(json['currency']),
      feeMinor: serializer.fromJson<int>(json['feeMinor']),
      feeAccountId: serializer.fromJson<String?>(json['feeAccountId']),
      date: serializer.fromJson<LocalDate>(json['date']),
      description: serializer.fromJson<String?>(json['description']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'supersedesId': serializer.toJson<String?>(supersedesId),
      'supersededById': serializer.toJson<String?>(supersededById),
      'reversesId': serializer.toJson<String?>(reversesId),
      'voidedAt': serializer.toJson<int?>(voidedAt),
      'voidReason': serializer.toJson<String?>(voidReason),
      'fromAccountId': serializer.toJson<String>(fromAccountId),
      'toAccountId': serializer.toJson<String>(toAccountId),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'currency': serializer.toJson<Currency>(currency),
      'feeMinor': serializer.toJson<int>(feeMinor),
      'feeAccountId': serializer.toJson<String?>(feeAccountId),
      'date': serializer.toJson<LocalDate>(date),
      'description': serializer.toJson<String?>(description),
    };
  }

  TransferRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          Value<String?> supersedesId = const Value.absent(),
          Value<String?> supersededById = const Value.absent(),
          Value<String?> reversesId = const Value.absent(),
          Value<int?> voidedAt = const Value.absent(),
          Value<String?> voidReason = const Value.absent(),
          String? fromAccountId,
          String? toAccountId,
          int? amountMinor,
          Currency? currency,
          int? feeMinor,
          Value<String?> feeAccountId = const Value.absent(),
          LocalDate? date,
          Value<String?> description = const Value.absent()}) =>
      TransferRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        supersedesId:
            supersedesId.present ? supersedesId.value : this.supersedesId,
        supersededById:
            supersededById.present ? supersededById.value : this.supersededById,
        reversesId: reversesId.present ? reversesId.value : this.reversesId,
        voidedAt: voidedAt.present ? voidedAt.value : this.voidedAt,
        voidReason: voidReason.present ? voidReason.value : this.voidReason,
        fromAccountId: fromAccountId ?? this.fromAccountId,
        toAccountId: toAccountId ?? this.toAccountId,
        amountMinor: amountMinor ?? this.amountMinor,
        currency: currency ?? this.currency,
        feeMinor: feeMinor ?? this.feeMinor,
        feeAccountId:
            feeAccountId.present ? feeAccountId.value : this.feeAccountId,
        date: date ?? this.date,
        description: description.present ? description.value : this.description,
      );
  TransferRow copyWithCompanion(TransfersCompanion data) {
    return TransferRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      supersedesId: data.supersedesId.present
          ? data.supersedesId.value
          : this.supersedesId,
      supersededById: data.supersededById.present
          ? data.supersededById.value
          : this.supersededById,
      reversesId:
          data.reversesId.present ? data.reversesId.value : this.reversesId,
      voidedAt: data.voidedAt.present ? data.voidedAt.value : this.voidedAt,
      voidReason:
          data.voidReason.present ? data.voidReason.value : this.voidReason,
      fromAccountId: data.fromAccountId.present
          ? data.fromAccountId.value
          : this.fromAccountId,
      toAccountId:
          data.toAccountId.present ? data.toAccountId.value : this.toAccountId,
      amountMinor:
          data.amountMinor.present ? data.amountMinor.value : this.amountMinor,
      currency: data.currency.present ? data.currency.value : this.currency,
      feeMinor: data.feeMinor.present ? data.feeMinor.value : this.feeMinor,
      feeAccountId: data.feeAccountId.present
          ? data.feeAccountId.value
          : this.feeAccountId,
      date: data.date.present ? data.date.value : this.date,
      description:
          data.description.present ? data.description.value : this.description,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransferRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('supersedesId: $supersedesId, ')
          ..write('supersededById: $supersededById, ')
          ..write('reversesId: $reversesId, ')
          ..write('voidedAt: $voidedAt, ')
          ..write('voidReason: $voidReason, ')
          ..write('fromAccountId: $fromAccountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('feeMinor: $feeMinor, ')
          ..write('feeAccountId: $feeAccountId, ')
          ..write('date: $date, ')
          ..write('description: $description')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      hlc,
      updatedAt,
      lastDeviceId,
      deletedAt,
      supersedesId,
      supersededById,
      reversesId,
      voidedAt,
      voidReason,
      fromAccountId,
      toAccountId,
      amountMinor,
      currency,
      feeMinor,
      feeAccountId,
      date,
      description);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransferRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.supersedesId == this.supersedesId &&
          other.supersededById == this.supersededById &&
          other.reversesId == this.reversesId &&
          other.voidedAt == this.voidedAt &&
          other.voidReason == this.voidReason &&
          other.fromAccountId == this.fromAccountId &&
          other.toAccountId == this.toAccountId &&
          other.amountMinor == this.amountMinor &&
          other.currency == this.currency &&
          other.feeMinor == this.feeMinor &&
          other.feeAccountId == this.feeAccountId &&
          other.date == this.date &&
          other.description == this.description);
}

class TransfersCompanion extends UpdateCompanion<TransferRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String?> supersedesId;
  final Value<String?> supersededById;
  final Value<String?> reversesId;
  final Value<int?> voidedAt;
  final Value<String?> voidReason;
  final Value<String> fromAccountId;
  final Value<String> toAccountId;
  final Value<int> amountMinor;
  final Value<Currency> currency;
  final Value<int> feeMinor;
  final Value<String?> feeAccountId;
  final Value<LocalDate> date;
  final Value<String?> description;
  final Value<int> rowid;
  const TransfersCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.supersedesId = const Value.absent(),
    this.supersededById = const Value.absent(),
    this.reversesId = const Value.absent(),
    this.voidedAt = const Value.absent(),
    this.voidReason = const Value.absent(),
    this.fromAccountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.currency = const Value.absent(),
    this.feeMinor = const Value.absent(),
    this.feeAccountId = const Value.absent(),
    this.date = const Value.absent(),
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransfersCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    this.supersedesId = const Value.absent(),
    this.supersededById = const Value.absent(),
    this.reversesId = const Value.absent(),
    this.voidedAt = const Value.absent(),
    this.voidReason = const Value.absent(),
    required String fromAccountId,
    required String toAccountId,
    required int amountMinor,
    required Currency currency,
    this.feeMinor = const Value.absent(),
    this.feeAccountId = const Value.absent(),
    required LocalDate date,
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        fromAccountId = Value(fromAccountId),
        toAccountId = Value(toAccountId),
        amountMinor = Value(amountMinor),
        currency = Value(currency),
        date = Value(date);
  static Insertable<TransferRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? supersedesId,
    Expression<String>? supersededById,
    Expression<String>? reversesId,
    Expression<int>? voidedAt,
    Expression<String>? voidReason,
    Expression<String>? fromAccountId,
    Expression<String>? toAccountId,
    Expression<int>? amountMinor,
    Expression<String>? currency,
    Expression<int>? feeMinor,
    Expression<String>? feeAccountId,
    Expression<String>? date,
    Expression<String>? description,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (supersedesId != null) 'supersedes_id': supersedesId,
      if (supersededById != null) 'superseded_by_id': supersededById,
      if (reversesId != null) 'reverses_id': reversesId,
      if (voidedAt != null) 'voided_at': voidedAt,
      if (voidReason != null) 'void_reason': voidReason,
      if (fromAccountId != null) 'from_account_id': fromAccountId,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (currency != null) 'currency': currency,
      if (feeMinor != null) 'fee_minor': feeMinor,
      if (feeAccountId != null) 'fee_account_id': feeAccountId,
      if (date != null) 'date': date,
      if (description != null) 'description': description,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransfersCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String?>? supersedesId,
      Value<String?>? supersededById,
      Value<String?>? reversesId,
      Value<int?>? voidedAt,
      Value<String?>? voidReason,
      Value<String>? fromAccountId,
      Value<String>? toAccountId,
      Value<int>? amountMinor,
      Value<Currency>? currency,
      Value<int>? feeMinor,
      Value<String?>? feeAccountId,
      Value<LocalDate>? date,
      Value<String?>? description,
      Value<int>? rowid}) {
    return TransfersCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      supersedesId: supersedesId ?? this.supersedesId,
      supersededById: supersededById ?? this.supersededById,
      reversesId: reversesId ?? this.reversesId,
      voidedAt: voidedAt ?? this.voidedAt,
      voidReason: voidReason ?? this.voidReason,
      fromAccountId: fromAccountId ?? this.fromAccountId,
      toAccountId: toAccountId ?? this.toAccountId,
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency ?? this.currency,
      feeMinor: feeMinor ?? this.feeMinor,
      feeAccountId: feeAccountId ?? this.feeAccountId,
      date: date ?? this.date,
      description: description ?? this.description,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (supersedesId.present) {
      map['supersedes_id'] = Variable<String>(supersedesId.value);
    }
    if (supersededById.present) {
      map['superseded_by_id'] = Variable<String>(supersededById.value);
    }
    if (reversesId.present) {
      map['reverses_id'] = Variable<String>(reversesId.value);
    }
    if (voidedAt.present) {
      map['voided_at'] = Variable<int>(voidedAt.value);
    }
    if (voidReason.present) {
      map['void_reason'] = Variable<String>(voidReason.value);
    }
    if (fromAccountId.present) {
      map['from_account_id'] = Variable<String>(fromAccountId.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<String>(toAccountId.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(
          $TransfersTable.$convertercurrency.toSql(currency.value));
    }
    if (feeMinor.present) {
      map['fee_minor'] = Variable<int>(feeMinor.value);
    }
    if (feeAccountId.present) {
      map['fee_account_id'] = Variable<String>(feeAccountId.value);
    }
    if (date.present) {
      map['date'] =
          Variable<String>($TransfersTable.$converterdate.toSql(date.value));
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransfersCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('supersedesId: $supersedesId, ')
          ..write('supersededById: $supersededById, ')
          ..write('reversesId: $reversesId, ')
          ..write('voidedAt: $voidedAt, ')
          ..write('voidReason: $voidReason, ')
          ..write('fromAccountId: $fromAccountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('feeMinor: $feeMinor, ')
          ..write('feeAccountId: $feeAccountId, ')
          ..write('date: $date, ')
          ..write('description: $description, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ImportRunsTable extends ImportRuns
    with TableInfo<$ImportRunsTable, ImportRunRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportRunsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _startedAtMeta =
      const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
      'started_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _finishedAtMeta =
      const VerificationMeta('finishedAt');
  @override
  late final GeneratedColumn<int> finishedAt = GeneratedColumn<int>(
      'finished_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _sourceSha256Meta =
      const VerificationMeta('sourceSha256');
  @override
  late final GeneratedColumn<String> sourceSha256 = GeneratedColumn<String>(
      'source_sha256', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sourceExportedAtMeta =
      const VerificationMeta('sourceExportedAt');
  @override
  late final GeneratedColumn<String> sourceExportedAt = GeneratedColumn<String>(
      'source_exported_at', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _sourceVersionMeta =
      const VerificationMeta('sourceVersion');
  @override
  late final GeneratedColumn<int> sourceVersion = GeneratedColumn<int>(
      'source_version', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _mappingVersionMeta =
      const VerificationMeta('mappingVersion');
  @override
  late final GeneratedColumn<int> mappingVersion = GeneratedColumn<int>(
      'mapping_version', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _reportJsonMeta =
      const VerificationMeta('reportJson');
  @override
  late final GeneratedColumn<String> reportJson = GeneratedColumn<String>(
      'report_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        startedAt,
        finishedAt,
        sourceSha256,
        sourceExportedAt,
        sourceVersion,
        mappingVersion,
        status,
        reportJson
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'import_runs';
  @override
  VerificationContext validateIntegrity(Insertable<ImportRunRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta,
          startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
          _finishedAtMeta,
          finishedAt.isAcceptableOrUnknown(
              data['finished_at']!, _finishedAtMeta));
    }
    if (data.containsKey('source_sha256')) {
      context.handle(
          _sourceSha256Meta,
          sourceSha256.isAcceptableOrUnknown(
              data['source_sha256']!, _sourceSha256Meta));
    } else if (isInserting) {
      context.missing(_sourceSha256Meta);
    }
    if (data.containsKey('source_exported_at')) {
      context.handle(
          _sourceExportedAtMeta,
          sourceExportedAt.isAcceptableOrUnknown(
              data['source_exported_at']!, _sourceExportedAtMeta));
    }
    if (data.containsKey('source_version')) {
      context.handle(
          _sourceVersionMeta,
          sourceVersion.isAcceptableOrUnknown(
              data['source_version']!, _sourceVersionMeta));
    }
    if (data.containsKey('mapping_version')) {
      context.handle(
          _mappingVersionMeta,
          mappingVersion.isAcceptableOrUnknown(
              data['mapping_version']!, _mappingVersionMeta));
    } else if (isInserting) {
      context.missing(_mappingVersionMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('report_json')) {
      context.handle(
          _reportJsonMeta,
          reportJson.isAcceptableOrUnknown(
              data['report_json']!, _reportJsonMeta));
    } else if (isInserting) {
      context.missing(_reportJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ImportRunRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportRunRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      startedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}started_at'])!,
      finishedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}finished_at']),
      sourceSha256: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source_sha256'])!,
      sourceExportedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}source_exported_at']),
      sourceVersion: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}source_version']),
      mappingVersion: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}mapping_version'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      reportJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}report_json'])!,
    );
  }

  @override
  $ImportRunsTable createAlias(String alias) {
    return $ImportRunsTable(attachedDatabase, alias);
  }
}

class ImportRunRow extends DataClass implements Insertable<ImportRunRow> {
  final String id;

  /// Wall-clock millis. Display and ordering of runs only.
  final int startedAt;
  final int? finishedAt;

  /// Hex sha256 of the ORIGINAL file bytes (before gunzip).
  final String sourceSha256;

  /// The export's own `exportedAt`, verbatim, as the old app wrote it.
  final String? sourceExportedAt;
  final int? sourceVersion;

  /// The mapping rules that produced this run's rows. Bumped whenever a rule
  /// changes the output for existing input.
  final int mappingVersion;

  /// `completed`, `failed` or `cancelled`.
  final String status;

  /// The full machine-readable report (`reportVersion` 1), as JSON text.
  final String reportJson;
  const ImportRunRow(
      {required this.id,
      required this.startedAt,
      this.finishedAt,
      required this.sourceSha256,
      this.sourceExportedAt,
      this.sourceVersion,
      required this.mappingVersion,
      required this.status,
      required this.reportJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['started_at'] = Variable<int>(startedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<int>(finishedAt);
    }
    map['source_sha256'] = Variable<String>(sourceSha256);
    if (!nullToAbsent || sourceExportedAt != null) {
      map['source_exported_at'] = Variable<String>(sourceExportedAt);
    }
    if (!nullToAbsent || sourceVersion != null) {
      map['source_version'] = Variable<int>(sourceVersion);
    }
    map['mapping_version'] = Variable<int>(mappingVersion);
    map['status'] = Variable<String>(status);
    map['report_json'] = Variable<String>(reportJson);
    return map;
  }

  ImportRunsCompanion toCompanion(bool nullToAbsent) {
    return ImportRunsCompanion(
      id: Value(id),
      startedAt: Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      sourceSha256: Value(sourceSha256),
      sourceExportedAt: sourceExportedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceExportedAt),
      sourceVersion: sourceVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceVersion),
      mappingVersion: Value(mappingVersion),
      status: Value(status),
      reportJson: Value(reportJson),
    );
  }

  factory ImportRunRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportRunRow(
      id: serializer.fromJson<String>(json['id']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
      finishedAt: serializer.fromJson<int?>(json['finishedAt']),
      sourceSha256: serializer.fromJson<String>(json['sourceSha256']),
      sourceExportedAt: serializer.fromJson<String?>(json['sourceExportedAt']),
      sourceVersion: serializer.fromJson<int?>(json['sourceVersion']),
      mappingVersion: serializer.fromJson<int>(json['mappingVersion']),
      status: serializer.fromJson<String>(json['status']),
      reportJson: serializer.fromJson<String>(json['reportJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'startedAt': serializer.toJson<int>(startedAt),
      'finishedAt': serializer.toJson<int?>(finishedAt),
      'sourceSha256': serializer.toJson<String>(sourceSha256),
      'sourceExportedAt': serializer.toJson<String?>(sourceExportedAt),
      'sourceVersion': serializer.toJson<int?>(sourceVersion),
      'mappingVersion': serializer.toJson<int>(mappingVersion),
      'status': serializer.toJson<String>(status),
      'reportJson': serializer.toJson<String>(reportJson),
    };
  }

  ImportRunRow copyWith(
          {String? id,
          int? startedAt,
          Value<int?> finishedAt = const Value.absent(),
          String? sourceSha256,
          Value<String?> sourceExportedAt = const Value.absent(),
          Value<int?> sourceVersion = const Value.absent(),
          int? mappingVersion,
          String? status,
          String? reportJson}) =>
      ImportRunRow(
        id: id ?? this.id,
        startedAt: startedAt ?? this.startedAt,
        finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
        sourceSha256: sourceSha256 ?? this.sourceSha256,
        sourceExportedAt: sourceExportedAt.present
            ? sourceExportedAt.value
            : this.sourceExportedAt,
        sourceVersion:
            sourceVersion.present ? sourceVersion.value : this.sourceVersion,
        mappingVersion: mappingVersion ?? this.mappingVersion,
        status: status ?? this.status,
        reportJson: reportJson ?? this.reportJson,
      );
  ImportRunRow copyWithCompanion(ImportRunsCompanion data) {
    return ImportRunRow(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt:
          data.finishedAt.present ? data.finishedAt.value : this.finishedAt,
      sourceSha256: data.sourceSha256.present
          ? data.sourceSha256.value
          : this.sourceSha256,
      sourceExportedAt: data.sourceExportedAt.present
          ? data.sourceExportedAt.value
          : this.sourceExportedAt,
      sourceVersion: data.sourceVersion.present
          ? data.sourceVersion.value
          : this.sourceVersion,
      mappingVersion: data.mappingVersion.present
          ? data.mappingVersion.value
          : this.mappingVersion,
      status: data.status.present ? data.status.value : this.status,
      reportJson:
          data.reportJson.present ? data.reportJson.value : this.reportJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportRunRow(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('sourceSha256: $sourceSha256, ')
          ..write('sourceExportedAt: $sourceExportedAt, ')
          ..write('sourceVersion: $sourceVersion, ')
          ..write('mappingVersion: $mappingVersion, ')
          ..write('status: $status, ')
          ..write('reportJson: $reportJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, startedAt, finishedAt, sourceSha256,
      sourceExportedAt, sourceVersion, mappingVersion, status, reportJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportRunRow &&
          other.id == this.id &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.sourceSha256 == this.sourceSha256 &&
          other.sourceExportedAt == this.sourceExportedAt &&
          other.sourceVersion == this.sourceVersion &&
          other.mappingVersion == this.mappingVersion &&
          other.status == this.status &&
          other.reportJson == this.reportJson);
}

class ImportRunsCompanion extends UpdateCompanion<ImportRunRow> {
  final Value<String> id;
  final Value<int> startedAt;
  final Value<int?> finishedAt;
  final Value<String> sourceSha256;
  final Value<String?> sourceExportedAt;
  final Value<int?> sourceVersion;
  final Value<int> mappingVersion;
  final Value<String> status;
  final Value<String> reportJson;
  final Value<int> rowid;
  const ImportRunsCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.sourceSha256 = const Value.absent(),
    this.sourceExportedAt = const Value.absent(),
    this.sourceVersion = const Value.absent(),
    this.mappingVersion = const Value.absent(),
    this.status = const Value.absent(),
    this.reportJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImportRunsCompanion.insert({
    required String id,
    required int startedAt,
    this.finishedAt = const Value.absent(),
    required String sourceSha256,
    this.sourceExportedAt = const Value.absent(),
    this.sourceVersion = const Value.absent(),
    required int mappingVersion,
    required String status,
    required String reportJson,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        startedAt = Value(startedAt),
        sourceSha256 = Value(sourceSha256),
        mappingVersion = Value(mappingVersion),
        status = Value(status),
        reportJson = Value(reportJson);
  static Insertable<ImportRunRow> custom({
    Expression<String>? id,
    Expression<int>? startedAt,
    Expression<int>? finishedAt,
    Expression<String>? sourceSha256,
    Expression<String>? sourceExportedAt,
    Expression<int>? sourceVersion,
    Expression<int>? mappingVersion,
    Expression<String>? status,
    Expression<String>? reportJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (sourceSha256 != null) 'source_sha256': sourceSha256,
      if (sourceExportedAt != null) 'source_exported_at': sourceExportedAt,
      if (sourceVersion != null) 'source_version': sourceVersion,
      if (mappingVersion != null) 'mapping_version': mappingVersion,
      if (status != null) 'status': status,
      if (reportJson != null) 'report_json': reportJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImportRunsCompanion copyWith(
      {Value<String>? id,
      Value<int>? startedAt,
      Value<int?>? finishedAt,
      Value<String>? sourceSha256,
      Value<String?>? sourceExportedAt,
      Value<int?>? sourceVersion,
      Value<int>? mappingVersion,
      Value<String>? status,
      Value<String>? reportJson,
      Value<int>? rowid}) {
    return ImportRunsCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      sourceSha256: sourceSha256 ?? this.sourceSha256,
      sourceExportedAt: sourceExportedAt ?? this.sourceExportedAt,
      sourceVersion: sourceVersion ?? this.sourceVersion,
      mappingVersion: mappingVersion ?? this.mappingVersion,
      status: status ?? this.status,
      reportJson: reportJson ?? this.reportJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<int>(finishedAt.value);
    }
    if (sourceSha256.present) {
      map['source_sha256'] = Variable<String>(sourceSha256.value);
    }
    if (sourceExportedAt.present) {
      map['source_exported_at'] = Variable<String>(sourceExportedAt.value);
    }
    if (sourceVersion.present) {
      map['source_version'] = Variable<int>(sourceVersion.value);
    }
    if (mappingVersion.present) {
      map['mapping_version'] = Variable<int>(mappingVersion.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (reportJson.present) {
      map['report_json'] = Variable<String>(reportJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportRunsCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('sourceSha256: $sourceSha256, ')
          ..write('sourceExportedAt: $sourceExportedAt, ')
          ..write('sourceVersion: $sourceVersion, ')
          ..write('mappingVersion: $mappingVersion, ')
          ..write('status: $status, ')
          ..write('reportJson: $reportJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ImportRecordsTable extends ImportRecords
    with TableInfo<$ImportRecordsTable, ImportRecordRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _legacyCollectionMeta =
      const VerificationMeta('legacyCollection');
  @override
  late final GeneratedColumn<String> legacyCollection = GeneratedColumn<String>(
      'legacy_collection', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _legacyIdMeta =
      const VerificationMeta('legacyId');
  @override
  late final GeneratedColumn<String> legacyId = GeneratedColumn<String>(
      'legacy_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _targetTableMeta =
      const VerificationMeta('targetTable');
  @override
  late final GeneratedColumn<String> targetTable = GeneratedColumn<String>(
      'target_table', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _targetIdMeta =
      const VerificationMeta('targetId');
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
      'target_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _contentHashMeta =
      const VerificationMeta('contentHash');
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
      'content_hash', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _targetHlcMeta =
      const VerificationMeta('targetHlc');
  @override
  late final GeneratedColumn<String> targetHlc = GeneratedColumn<String>(
      'target_hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<String> runId = GeneratedColumn<String>(
      'run_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _mappingVersionMeta =
      const VerificationMeta('mappingVersion');
  @override
  late final GeneratedColumn<int> mappingVersion = GeneratedColumn<int>(
      'mapping_version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        legacyCollection,
        legacyId,
        targetTable,
        targetId,
        contentHash,
        targetHlc,
        runId,
        mappingVersion
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'import_records';
  @override
  VerificationContext validateIntegrity(Insertable<ImportRecordRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('legacy_collection')) {
      context.handle(
          _legacyCollectionMeta,
          legacyCollection.isAcceptableOrUnknown(
              data['legacy_collection']!, _legacyCollectionMeta));
    } else if (isInserting) {
      context.missing(_legacyCollectionMeta);
    }
    if (data.containsKey('legacy_id')) {
      context.handle(_legacyIdMeta,
          legacyId.isAcceptableOrUnknown(data['legacy_id']!, _legacyIdMeta));
    } else if (isInserting) {
      context.missing(_legacyIdMeta);
    }
    if (data.containsKey('target_table')) {
      context.handle(
          _targetTableMeta,
          targetTable.isAcceptableOrUnknown(
              data['target_table']!, _targetTableMeta));
    } else if (isInserting) {
      context.missing(_targetTableMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(_targetIdMeta,
          targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta));
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('content_hash')) {
      context.handle(
          _contentHashMeta,
          contentHash.isAcceptableOrUnknown(
              data['content_hash']!, _contentHashMeta));
    } else if (isInserting) {
      context.missing(_contentHashMeta);
    }
    if (data.containsKey('target_hlc')) {
      context.handle(_targetHlcMeta,
          targetHlc.isAcceptableOrUnknown(data['target_hlc']!, _targetHlcMeta));
    } else if (isInserting) {
      context.missing(_targetHlcMeta);
    }
    if (data.containsKey('run_id')) {
      context.handle(
          _runIdMeta, runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta));
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('mapping_version')) {
      context.handle(
          _mappingVersionMeta,
          mappingVersion.isAcceptableOrUnknown(
              data['mapping_version']!, _mappingVersionMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {legacyCollection, legacyId};
  @override
  ImportRecordRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportRecordRow(
      legacyCollection: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}legacy_collection'])!,
      legacyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}legacy_id'])!,
      targetTable: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_table'])!,
      targetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_id'])!,
      contentHash: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}content_hash'])!,
      targetHlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_hlc'])!,
      runId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}run_id'])!,
      mappingVersion: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}mapping_version'])!,
    );
  }

  @override
  $ImportRecordsTable createAlias(String alias) {
    return $ImportRecordsTable(attachedDatabase, alias);
  }
}

class ImportRecordRow extends DataClass implements Insertable<ImportRecordRow> {
  /// The `AppData` collection key, e.g. `tasks`, or a derived kind such as
  /// `tags` for rows the legacy data only implies.
  final String legacyCollection;

  /// The legacy row id (or derived natural key), verbatim.
  final String legacyId;

  /// The destination table name.
  final String targetTable;

  /// The destination primary key.
  final String targetId;

  /// sha256 of the canonical JSON of the SOURCE record. Equal hash means the
  /// source did not change since the last run.
  final String contentHash;

  /// The `hlc` the importer stamped on the target row. If the target's `hlc`
  /// differs, the row was edited in Flutter since and must not be overwritten.
  final String targetHlc;

  /// The run that last wrote or confirmed this row.
  final String runId;

  /// Schema v3. The mapping version that produced the target row, so a later
  /// mapping bump can find records written by an older rule (P0 DEVIATIONS:
  /// "mapping version bumps are not applied to unchanged rows"). Rows from
  /// before v3 are backfilled from their run's `mapping_version`.
  final int mappingVersion;
  const ImportRecordRow(
      {required this.legacyCollection,
      required this.legacyId,
      required this.targetTable,
      required this.targetId,
      required this.contentHash,
      required this.targetHlc,
      required this.runId,
      required this.mappingVersion});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['legacy_collection'] = Variable<String>(legacyCollection);
    map['legacy_id'] = Variable<String>(legacyId);
    map['target_table'] = Variable<String>(targetTable);
    map['target_id'] = Variable<String>(targetId);
    map['content_hash'] = Variable<String>(contentHash);
    map['target_hlc'] = Variable<String>(targetHlc);
    map['run_id'] = Variable<String>(runId);
    map['mapping_version'] = Variable<int>(mappingVersion);
    return map;
  }

  ImportRecordsCompanion toCompanion(bool nullToAbsent) {
    return ImportRecordsCompanion(
      legacyCollection: Value(legacyCollection),
      legacyId: Value(legacyId),
      targetTable: Value(targetTable),
      targetId: Value(targetId),
      contentHash: Value(contentHash),
      targetHlc: Value(targetHlc),
      runId: Value(runId),
      mappingVersion: Value(mappingVersion),
    );
  }

  factory ImportRecordRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportRecordRow(
      legacyCollection: serializer.fromJson<String>(json['legacyCollection']),
      legacyId: serializer.fromJson<String>(json['legacyId']),
      targetTable: serializer.fromJson<String>(json['targetTable']),
      targetId: serializer.fromJson<String>(json['targetId']),
      contentHash: serializer.fromJson<String>(json['contentHash']),
      targetHlc: serializer.fromJson<String>(json['targetHlc']),
      runId: serializer.fromJson<String>(json['runId']),
      mappingVersion: serializer.fromJson<int>(json['mappingVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'legacyCollection': serializer.toJson<String>(legacyCollection),
      'legacyId': serializer.toJson<String>(legacyId),
      'targetTable': serializer.toJson<String>(targetTable),
      'targetId': serializer.toJson<String>(targetId),
      'contentHash': serializer.toJson<String>(contentHash),
      'targetHlc': serializer.toJson<String>(targetHlc),
      'runId': serializer.toJson<String>(runId),
      'mappingVersion': serializer.toJson<int>(mappingVersion),
    };
  }

  ImportRecordRow copyWith(
          {String? legacyCollection,
          String? legacyId,
          String? targetTable,
          String? targetId,
          String? contentHash,
          String? targetHlc,
          String? runId,
          int? mappingVersion}) =>
      ImportRecordRow(
        legacyCollection: legacyCollection ?? this.legacyCollection,
        legacyId: legacyId ?? this.legacyId,
        targetTable: targetTable ?? this.targetTable,
        targetId: targetId ?? this.targetId,
        contentHash: contentHash ?? this.contentHash,
        targetHlc: targetHlc ?? this.targetHlc,
        runId: runId ?? this.runId,
        mappingVersion: mappingVersion ?? this.mappingVersion,
      );
  ImportRecordRow copyWithCompanion(ImportRecordsCompanion data) {
    return ImportRecordRow(
      legacyCollection: data.legacyCollection.present
          ? data.legacyCollection.value
          : this.legacyCollection,
      legacyId: data.legacyId.present ? data.legacyId.value : this.legacyId,
      targetTable:
          data.targetTable.present ? data.targetTable.value : this.targetTable,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      contentHash:
          data.contentHash.present ? data.contentHash.value : this.contentHash,
      targetHlc: data.targetHlc.present ? data.targetHlc.value : this.targetHlc,
      runId: data.runId.present ? data.runId.value : this.runId,
      mappingVersion: data.mappingVersion.present
          ? data.mappingVersion.value
          : this.mappingVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportRecordRow(')
          ..write('legacyCollection: $legacyCollection, ')
          ..write('legacyId: $legacyId, ')
          ..write('targetTable: $targetTable, ')
          ..write('targetId: $targetId, ')
          ..write('contentHash: $contentHash, ')
          ..write('targetHlc: $targetHlc, ')
          ..write('runId: $runId, ')
          ..write('mappingVersion: $mappingVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(legacyCollection, legacyId, targetTable,
      targetId, contentHash, targetHlc, runId, mappingVersion);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportRecordRow &&
          other.legacyCollection == this.legacyCollection &&
          other.legacyId == this.legacyId &&
          other.targetTable == this.targetTable &&
          other.targetId == this.targetId &&
          other.contentHash == this.contentHash &&
          other.targetHlc == this.targetHlc &&
          other.runId == this.runId &&
          other.mappingVersion == this.mappingVersion);
}

class ImportRecordsCompanion extends UpdateCompanion<ImportRecordRow> {
  final Value<String> legacyCollection;
  final Value<String> legacyId;
  final Value<String> targetTable;
  final Value<String> targetId;
  final Value<String> contentHash;
  final Value<String> targetHlc;
  final Value<String> runId;
  final Value<int> mappingVersion;
  final Value<int> rowid;
  const ImportRecordsCompanion({
    this.legacyCollection = const Value.absent(),
    this.legacyId = const Value.absent(),
    this.targetTable = const Value.absent(),
    this.targetId = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.targetHlc = const Value.absent(),
    this.runId = const Value.absent(),
    this.mappingVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImportRecordsCompanion.insert({
    required String legacyCollection,
    required String legacyId,
    required String targetTable,
    required String targetId,
    required String contentHash,
    required String targetHlc,
    required String runId,
    this.mappingVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : legacyCollection = Value(legacyCollection),
        legacyId = Value(legacyId),
        targetTable = Value(targetTable),
        targetId = Value(targetId),
        contentHash = Value(contentHash),
        targetHlc = Value(targetHlc),
        runId = Value(runId);
  static Insertable<ImportRecordRow> custom({
    Expression<String>? legacyCollection,
    Expression<String>? legacyId,
    Expression<String>? targetTable,
    Expression<String>? targetId,
    Expression<String>? contentHash,
    Expression<String>? targetHlc,
    Expression<String>? runId,
    Expression<int>? mappingVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (legacyCollection != null) 'legacy_collection': legacyCollection,
      if (legacyId != null) 'legacy_id': legacyId,
      if (targetTable != null) 'target_table': targetTable,
      if (targetId != null) 'target_id': targetId,
      if (contentHash != null) 'content_hash': contentHash,
      if (targetHlc != null) 'target_hlc': targetHlc,
      if (runId != null) 'run_id': runId,
      if (mappingVersion != null) 'mapping_version': mappingVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImportRecordsCompanion copyWith(
      {Value<String>? legacyCollection,
      Value<String>? legacyId,
      Value<String>? targetTable,
      Value<String>? targetId,
      Value<String>? contentHash,
      Value<String>? targetHlc,
      Value<String>? runId,
      Value<int>? mappingVersion,
      Value<int>? rowid}) {
    return ImportRecordsCompanion(
      legacyCollection: legacyCollection ?? this.legacyCollection,
      legacyId: legacyId ?? this.legacyId,
      targetTable: targetTable ?? this.targetTable,
      targetId: targetId ?? this.targetId,
      contentHash: contentHash ?? this.contentHash,
      targetHlc: targetHlc ?? this.targetHlc,
      runId: runId ?? this.runId,
      mappingVersion: mappingVersion ?? this.mappingVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (legacyCollection.present) {
      map['legacy_collection'] = Variable<String>(legacyCollection.value);
    }
    if (legacyId.present) {
      map['legacy_id'] = Variable<String>(legacyId.value);
    }
    if (targetTable.present) {
      map['target_table'] = Variable<String>(targetTable.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (targetHlc.present) {
      map['target_hlc'] = Variable<String>(targetHlc.value);
    }
    if (runId.present) {
      map['run_id'] = Variable<String>(runId.value);
    }
    if (mappingVersion.present) {
      map['mapping_version'] = Variable<int>(mappingVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportRecordsCompanion(')
          ..write('legacyCollection: $legacyCollection, ')
          ..write('legacyId: $legacyId, ')
          ..write('targetTable: $targetTable, ')
          ..write('targetId: $targetId, ')
          ..write('contentHash: $contentHash, ')
          ..write('targetHlc: $targetHlc, ')
          ..write('runId: $runId, ')
          ..write('mappingVersion: $mappingVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RemindersTable extends Reminders
    with TableInfo<$RemindersTable, ReminderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemindersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
      'task_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT');
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
      'mode', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _offsetMinutesMeta =
      const VerificationMeta('offsetMinutes');
  @override
  late final GeneratedColumn<int> offsetMinutes = GeneratedColumn<int>(
      'offset_minutes', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String> remindDate =
      GeneratedColumn<String>('remind_date', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<LocalDate?>($RemindersTable.$converterremindDaten);
  static const VerificationMeta _remindMinuteMeta =
      const VerificationMeta('remindMinute');
  @override
  late final GeneratedColumn<int> remindMinute = GeneratedColumn<int>(
      'remind_minute', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _dismissedAtMeta =
      const VerificationMeta('dismissedAt');
  @override
  late final GeneratedColumn<int> dismissedAt = GeneratedColumn<int>(
      'dismissed_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        taskId,
        mode,
        offsetMinutes,
        remindDate,
        remindMinute,
        dismissedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminders';
  @override
  VerificationContext validateIntegrity(Insertable<ReminderRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('task_id')) {
      context.handle(_taskIdMeta,
          taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta));
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
          _modeMeta, mode.isAcceptableOrUnknown(data['mode']!, _modeMeta));
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('offset_minutes')) {
      context.handle(
          _offsetMinutesMeta,
          offsetMinutes.isAcceptableOrUnknown(
              data['offset_minutes']!, _offsetMinutesMeta));
    }
    if (data.containsKey('remind_minute')) {
      context.handle(
          _remindMinuteMeta,
          remindMinute.isAcceptableOrUnknown(
              data['remind_minute']!, _remindMinuteMeta));
    }
    if (data.containsKey('dismissed_at')) {
      context.handle(
          _dismissedAtMeta,
          dismissedAt.isAcceptableOrUnknown(
              data['dismissed_at']!, _dismissedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      taskId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}task_id'])!,
      mode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mode'])!,
      offsetMinutes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}offset_minutes']),
      remindDate: $RemindersTable.$converterremindDaten.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}remind_date'])),
      remindMinute: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}remind_minute']),
      dismissedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}dismissed_at']),
    );
  }

  @override
  $RemindersTable createAlias(String alias) {
    return $RemindersTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterremindDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converterremindDaten =
      NullAwareTypeConverter.wrap($converterremindDate);
}

class ReminderRow extends DataClass implements Insertable<ReminderRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String taskId;

  /// `at_due`, `before_due` or `absolute`. Validated by the repository.
  final String mode;

  /// Minutes before the due moment, for `before_due`.
  final int? offsetMinutes;

  /// For `absolute`: the calendar date and minute after local midnight
  /// (floating local time, like [Tasks.dueTimeMinute]).
  final LocalDate? remindDate;
  final int? remindMinute;

  /// When the user dismissed it, wall-clock millis. Null while pending.
  final int? dismissedAt;
  const ReminderRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.taskId,
      required this.mode,
      this.offsetMinutes,
      this.remindDate,
      this.remindMinute,
      this.dismissedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['task_id'] = Variable<String>(taskId);
    map['mode'] = Variable<String>(mode);
    if (!nullToAbsent || offsetMinutes != null) {
      map['offset_minutes'] = Variable<int>(offsetMinutes);
    }
    if (!nullToAbsent || remindDate != null) {
      map['remind_date'] = Variable<String>(
          $RemindersTable.$converterremindDaten.toSql(remindDate));
    }
    if (!nullToAbsent || remindMinute != null) {
      map['remind_minute'] = Variable<int>(remindMinute);
    }
    if (!nullToAbsent || dismissedAt != null) {
      map['dismissed_at'] = Variable<int>(dismissedAt);
    }
    return map;
  }

  RemindersCompanion toCompanion(bool nullToAbsent) {
    return RemindersCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      taskId: Value(taskId),
      mode: Value(mode),
      offsetMinutes: offsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(offsetMinutes),
      remindDate: remindDate == null && nullToAbsent
          ? const Value.absent()
          : Value(remindDate),
      remindMinute: remindMinute == null && nullToAbsent
          ? const Value.absent()
          : Value(remindMinute),
      dismissedAt: dismissedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(dismissedAt),
    );
  }

  factory ReminderRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      taskId: serializer.fromJson<String>(json['taskId']),
      mode: serializer.fromJson<String>(json['mode']),
      offsetMinutes: serializer.fromJson<int?>(json['offsetMinutes']),
      remindDate: serializer.fromJson<LocalDate?>(json['remindDate']),
      remindMinute: serializer.fromJson<int?>(json['remindMinute']),
      dismissedAt: serializer.fromJson<int?>(json['dismissedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'taskId': serializer.toJson<String>(taskId),
      'mode': serializer.toJson<String>(mode),
      'offsetMinutes': serializer.toJson<int?>(offsetMinutes),
      'remindDate': serializer.toJson<LocalDate?>(remindDate),
      'remindMinute': serializer.toJson<int?>(remindMinute),
      'dismissedAt': serializer.toJson<int?>(dismissedAt),
    };
  }

  ReminderRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? taskId,
          String? mode,
          Value<int?> offsetMinutes = const Value.absent(),
          Value<LocalDate?> remindDate = const Value.absent(),
          Value<int?> remindMinute = const Value.absent(),
          Value<int?> dismissedAt = const Value.absent()}) =>
      ReminderRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        taskId: taskId ?? this.taskId,
        mode: mode ?? this.mode,
        offsetMinutes:
            offsetMinutes.present ? offsetMinutes.value : this.offsetMinutes,
        remindDate: remindDate.present ? remindDate.value : this.remindDate,
        remindMinute:
            remindMinute.present ? remindMinute.value : this.remindMinute,
        dismissedAt: dismissedAt.present ? dismissedAt.value : this.dismissedAt,
      );
  ReminderRow copyWithCompanion(RemindersCompanion data) {
    return ReminderRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      mode: data.mode.present ? data.mode.value : this.mode,
      offsetMinutes: data.offsetMinutes.present
          ? data.offsetMinutes.value
          : this.offsetMinutes,
      remindDate:
          data.remindDate.present ? data.remindDate.value : this.remindDate,
      remindMinute: data.remindMinute.present
          ? data.remindMinute.value
          : this.remindMinute,
      dismissedAt:
          data.dismissedAt.present ? data.dismissedAt.value : this.dismissedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('taskId: $taskId, ')
          ..write('mode: $mode, ')
          ..write('offsetMinutes: $offsetMinutes, ')
          ..write('remindDate: $remindDate, ')
          ..write('remindMinute: $remindMinute, ')
          ..write('dismissedAt: $dismissedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      taskId, mode, offsetMinutes, remindDate, remindMinute, dismissedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.taskId == this.taskId &&
          other.mode == this.mode &&
          other.offsetMinutes == this.offsetMinutes &&
          other.remindDate == this.remindDate &&
          other.remindMinute == this.remindMinute &&
          other.dismissedAt == this.dismissedAt);
}

class RemindersCompanion extends UpdateCompanion<ReminderRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> taskId;
  final Value<String> mode;
  final Value<int?> offsetMinutes;
  final Value<LocalDate?> remindDate;
  final Value<int?> remindMinute;
  final Value<int?> dismissedAt;
  final Value<int> rowid;
  const RemindersCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.taskId = const Value.absent(),
    this.mode = const Value.absent(),
    this.offsetMinutes = const Value.absent(),
    this.remindDate = const Value.absent(),
    this.remindMinute = const Value.absent(),
    this.dismissedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RemindersCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String taskId,
    required String mode,
    this.offsetMinutes = const Value.absent(),
    this.remindDate = const Value.absent(),
    this.remindMinute = const Value.absent(),
    this.dismissedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        taskId = Value(taskId),
        mode = Value(mode);
  static Insertable<ReminderRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? taskId,
    Expression<String>? mode,
    Expression<int>? offsetMinutes,
    Expression<String>? remindDate,
    Expression<int>? remindMinute,
    Expression<int>? dismissedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (taskId != null) 'task_id': taskId,
      if (mode != null) 'mode': mode,
      if (offsetMinutes != null) 'offset_minutes': offsetMinutes,
      if (remindDate != null) 'remind_date': remindDate,
      if (remindMinute != null) 'remind_minute': remindMinute,
      if (dismissedAt != null) 'dismissed_at': dismissedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RemindersCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? taskId,
      Value<String>? mode,
      Value<int?>? offsetMinutes,
      Value<LocalDate?>? remindDate,
      Value<int?>? remindMinute,
      Value<int?>? dismissedAt,
      Value<int>? rowid}) {
    return RemindersCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      taskId: taskId ?? this.taskId,
      mode: mode ?? this.mode,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      remindDate: remindDate ?? this.remindDate,
      remindMinute: remindMinute ?? this.remindMinute,
      dismissedAt: dismissedAt ?? this.dismissedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (offsetMinutes.present) {
      map['offset_minutes'] = Variable<int>(offsetMinutes.value);
    }
    if (remindDate.present) {
      map['remind_date'] = Variable<String>(
          $RemindersTable.$converterremindDaten.toSql(remindDate.value));
    }
    if (remindMinute.present) {
      map['remind_minute'] = Variable<int>(remindMinute.value);
    }
    if (dismissedAt.present) {
      map['dismissed_at'] = Variable<int>(dismissedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemindersCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('taskId: $taskId, ')
          ..write('mode: $mode, ')
          ..write('offsetMinutes: $offsetMinutes, ')
          ..write('remindDate: $remindDate, ')
          ..write('remindMinute: $remindMinute, ')
          ..write('dismissedAt: $dismissedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderRegistrationsTable extends ReminderRegistrations
    with TableInfo<$ReminderRegistrationsTable, ReminderRegistrationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderRegistrationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _reminderIdMeta =
      const VerificationMeta('reminderId');
  @override
  late final GeneratedColumn<String> reminderId = GeneratedColumn<String>(
      'reminder_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String>
      occurrenceDate = GeneratedColumn<String>(
              'occurrence_date', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<LocalDate?>(
              $ReminderRegistrationsTable.$converteroccurrenceDaten);
  static const VerificationMeta _fireAtUtcMsMeta =
      const VerificationMeta('fireAtUtcMs');
  @override
  late final GeneratedColumn<int> fireAtUtcMs = GeneratedColumn<int>(
      'fire_at_utc_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _osIdMeta = const VerificationMeta('osId');
  @override
  late final GeneratedColumn<int> osId = GeneratedColumn<int>(
      'os_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
      'error', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _registeredAtMeta =
      const VerificationMeta('registeredAt');
  @override
  late final GeneratedColumn<int> registeredAt = GeneratedColumn<int>(
      'registered_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        reminderId,
        occurrenceDate,
        fireAtUtcMs,
        osId,
        status,
        error,
        registeredAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_registrations';
  @override
  VerificationContext validateIntegrity(
      Insertable<ReminderRegistrationRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('reminder_id')) {
      context.handle(
          _reminderIdMeta,
          reminderId.isAcceptableOrUnknown(
              data['reminder_id']!, _reminderIdMeta));
    } else if (isInserting) {
      context.missing(_reminderIdMeta);
    }
    if (data.containsKey('fire_at_utc_ms')) {
      context.handle(
          _fireAtUtcMsMeta,
          fireAtUtcMs.isAcceptableOrUnknown(
              data['fire_at_utc_ms']!, _fireAtUtcMsMeta));
    } else if (isInserting) {
      context.missing(_fireAtUtcMsMeta);
    }
    if (data.containsKey('os_id')) {
      context.handle(
          _osIdMeta, osId.isAcceptableOrUnknown(data['os_id']!, _osIdMeta));
    } else if (isInserting) {
      context.missing(_osIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('error')) {
      context.handle(
          _errorMeta, error.isAcceptableOrUnknown(data['error']!, _errorMeta));
    }
    if (data.containsKey('registered_at')) {
      context.handle(
          _registeredAtMeta,
          registeredAt.isAcceptableOrUnknown(
              data['registered_at']!, _registeredAtMeta));
    } else if (isInserting) {
      context.missing(_registeredAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderRegistrationRow map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderRegistrationRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      reminderId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reminder_id'])!,
      occurrenceDate: $ReminderRegistrationsTable.$converteroccurrenceDaten
          .fromSql(attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}occurrence_date'])),
      fireAtUtcMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fire_at_utc_ms'])!,
      osId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}os_id'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      error: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}error']),
      registeredAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}registered_at'])!,
    );
  }

  @override
  $ReminderRegistrationsTable createAlias(String alias) {
    return $ReminderRegistrationsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converteroccurrenceDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converteroccurrenceDaten =
      NullAwareTypeConverter.wrap($converteroccurrenceDate);
}

class ReminderRegistrationRow extends DataClass
    implements Insertable<ReminderRegistrationRow> {
  final String id;
  final String reminderId;

  /// For a recurring task, which occurrence this registration is for.
  final LocalDate? occurrenceDate;

  /// The instant it was set to fire, UTC millis.
  final int fireAtUtcMs;

  /// The id handed to the OS notification API.
  final int osId;

  /// `registered`, `failed`, `cancelled` or `fired`.
  final String status;

  /// Why registration failed, for the status screen. Never a raw exception.
  final String? error;
  final int registeredAt;
  const ReminderRegistrationRow(
      {required this.id,
      required this.reminderId,
      this.occurrenceDate,
      required this.fireAtUtcMs,
      required this.osId,
      required this.status,
      this.error,
      required this.registeredAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['reminder_id'] = Variable<String>(reminderId);
    if (!nullToAbsent || occurrenceDate != null) {
      map['occurrence_date'] = Variable<String>($ReminderRegistrationsTable
          .$converteroccurrenceDaten
          .toSql(occurrenceDate));
    }
    map['fire_at_utc_ms'] = Variable<int>(fireAtUtcMs);
    map['os_id'] = Variable<int>(osId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    map['registered_at'] = Variable<int>(registeredAt);
    return map;
  }

  ReminderRegistrationsCompanion toCompanion(bool nullToAbsent) {
    return ReminderRegistrationsCompanion(
      id: Value(id),
      reminderId: Value(reminderId),
      occurrenceDate: occurrenceDate == null && nullToAbsent
          ? const Value.absent()
          : Value(occurrenceDate),
      fireAtUtcMs: Value(fireAtUtcMs),
      osId: Value(osId),
      status: Value(status),
      error:
          error == null && nullToAbsent ? const Value.absent() : Value(error),
      registeredAt: Value(registeredAt),
    );
  }

  factory ReminderRegistrationRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderRegistrationRow(
      id: serializer.fromJson<String>(json['id']),
      reminderId: serializer.fromJson<String>(json['reminderId']),
      occurrenceDate: serializer.fromJson<LocalDate?>(json['occurrenceDate']),
      fireAtUtcMs: serializer.fromJson<int>(json['fireAtUtcMs']),
      osId: serializer.fromJson<int>(json['osId']),
      status: serializer.fromJson<String>(json['status']),
      error: serializer.fromJson<String?>(json['error']),
      registeredAt: serializer.fromJson<int>(json['registeredAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'reminderId': serializer.toJson<String>(reminderId),
      'occurrenceDate': serializer.toJson<LocalDate?>(occurrenceDate),
      'fireAtUtcMs': serializer.toJson<int>(fireAtUtcMs),
      'osId': serializer.toJson<int>(osId),
      'status': serializer.toJson<String>(status),
      'error': serializer.toJson<String?>(error),
      'registeredAt': serializer.toJson<int>(registeredAt),
    };
  }

  ReminderRegistrationRow copyWith(
          {String? id,
          String? reminderId,
          Value<LocalDate?> occurrenceDate = const Value.absent(),
          int? fireAtUtcMs,
          int? osId,
          String? status,
          Value<String?> error = const Value.absent(),
          int? registeredAt}) =>
      ReminderRegistrationRow(
        id: id ?? this.id,
        reminderId: reminderId ?? this.reminderId,
        occurrenceDate:
            occurrenceDate.present ? occurrenceDate.value : this.occurrenceDate,
        fireAtUtcMs: fireAtUtcMs ?? this.fireAtUtcMs,
        osId: osId ?? this.osId,
        status: status ?? this.status,
        error: error.present ? error.value : this.error,
        registeredAt: registeredAt ?? this.registeredAt,
      );
  ReminderRegistrationRow copyWithCompanion(
      ReminderRegistrationsCompanion data) {
    return ReminderRegistrationRow(
      id: data.id.present ? data.id.value : this.id,
      reminderId:
          data.reminderId.present ? data.reminderId.value : this.reminderId,
      occurrenceDate: data.occurrenceDate.present
          ? data.occurrenceDate.value
          : this.occurrenceDate,
      fireAtUtcMs:
          data.fireAtUtcMs.present ? data.fireAtUtcMs.value : this.fireAtUtcMs,
      osId: data.osId.present ? data.osId.value : this.osId,
      status: data.status.present ? data.status.value : this.status,
      error: data.error.present ? data.error.value : this.error,
      registeredAt: data.registeredAt.present
          ? data.registeredAt.value
          : this.registeredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderRegistrationRow(')
          ..write('id: $id, ')
          ..write('reminderId: $reminderId, ')
          ..write('occurrenceDate: $occurrenceDate, ')
          ..write('fireAtUtcMs: $fireAtUtcMs, ')
          ..write('osId: $osId, ')
          ..write('status: $status, ')
          ..write('error: $error, ')
          ..write('registeredAt: $registeredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, reminderId, occurrenceDate, fireAtUtcMs,
      osId, status, error, registeredAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderRegistrationRow &&
          other.id == this.id &&
          other.reminderId == this.reminderId &&
          other.occurrenceDate == this.occurrenceDate &&
          other.fireAtUtcMs == this.fireAtUtcMs &&
          other.osId == this.osId &&
          other.status == this.status &&
          other.error == this.error &&
          other.registeredAt == this.registeredAt);
}

class ReminderRegistrationsCompanion
    extends UpdateCompanion<ReminderRegistrationRow> {
  final Value<String> id;
  final Value<String> reminderId;
  final Value<LocalDate?> occurrenceDate;
  final Value<int> fireAtUtcMs;
  final Value<int> osId;
  final Value<String> status;
  final Value<String?> error;
  final Value<int> registeredAt;
  final Value<int> rowid;
  const ReminderRegistrationsCompanion({
    this.id = const Value.absent(),
    this.reminderId = const Value.absent(),
    this.occurrenceDate = const Value.absent(),
    this.fireAtUtcMs = const Value.absent(),
    this.osId = const Value.absent(),
    this.status = const Value.absent(),
    this.error = const Value.absent(),
    this.registeredAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderRegistrationsCompanion.insert({
    required String id,
    required String reminderId,
    this.occurrenceDate = const Value.absent(),
    required int fireAtUtcMs,
    required int osId,
    required String status,
    this.error = const Value.absent(),
    required int registeredAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        reminderId = Value(reminderId),
        fireAtUtcMs = Value(fireAtUtcMs),
        osId = Value(osId),
        status = Value(status),
        registeredAt = Value(registeredAt);
  static Insertable<ReminderRegistrationRow> custom({
    Expression<String>? id,
    Expression<String>? reminderId,
    Expression<String>? occurrenceDate,
    Expression<int>? fireAtUtcMs,
    Expression<int>? osId,
    Expression<String>? status,
    Expression<String>? error,
    Expression<int>? registeredAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reminderId != null) 'reminder_id': reminderId,
      if (occurrenceDate != null) 'occurrence_date': occurrenceDate,
      if (fireAtUtcMs != null) 'fire_at_utc_ms': fireAtUtcMs,
      if (osId != null) 'os_id': osId,
      if (status != null) 'status': status,
      if (error != null) 'error': error,
      if (registeredAt != null) 'registered_at': registeredAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderRegistrationsCompanion copyWith(
      {Value<String>? id,
      Value<String>? reminderId,
      Value<LocalDate?>? occurrenceDate,
      Value<int>? fireAtUtcMs,
      Value<int>? osId,
      Value<String>? status,
      Value<String?>? error,
      Value<int>? registeredAt,
      Value<int>? rowid}) {
    return ReminderRegistrationsCompanion(
      id: id ?? this.id,
      reminderId: reminderId ?? this.reminderId,
      occurrenceDate: occurrenceDate ?? this.occurrenceDate,
      fireAtUtcMs: fireAtUtcMs ?? this.fireAtUtcMs,
      osId: osId ?? this.osId,
      status: status ?? this.status,
      error: error ?? this.error,
      registeredAt: registeredAt ?? this.registeredAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (reminderId.present) {
      map['reminder_id'] = Variable<String>(reminderId.value);
    }
    if (occurrenceDate.present) {
      map['occurrence_date'] = Variable<String>($ReminderRegistrationsTable
          .$converteroccurrenceDaten
          .toSql(occurrenceDate.value));
    }
    if (fireAtUtcMs.present) {
      map['fire_at_utc_ms'] = Variable<int>(fireAtUtcMs.value);
    }
    if (osId.present) {
      map['os_id'] = Variable<int>(osId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (registeredAt.present) {
      map['registered_at'] = Variable<int>(registeredAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderRegistrationsCompanion(')
          ..write('id: $id, ')
          ..write('reminderId: $reminderId, ')
          ..write('occurrenceDate: $occurrenceDate, ')
          ..write('fireAtUtcMs: $fireAtUtcMs, ')
          ..write('osId: $osId, ')
          ..write('status: $status, ')
          ..write('error: $error, ')
          ..write('registeredAt: $registeredAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncFieldClocksTable extends SyncFieldClocks
    with TableInfo<$SyncFieldClocksTable, SyncFieldClockRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncFieldClocksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entityTableMeta =
      const VerificationMeta('entityTable');
  @override
  late final GeneratedColumn<String> entityTable = GeneratedColumn<String>(
      'entity_table', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<String> rowId = GeneratedColumn<String>(
      'row_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _columnNameMeta =
      const VerificationMeta('columnName');
  @override
  late final GeneratedColumn<String> columnName = GeneratedColumn<String>(
      'column_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _prevHlcMeta =
      const VerificationMeta('prevHlc');
  @override
  late final GeneratedColumn<String> prevHlc = GeneratedColumn<String>(
      'prev_hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NULL COLLATE BINARY');
  @override
  List<GeneratedColumn> get $columns =>
      [entityTable, rowId, columnName, hlc, prevHlc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_field_clock';
  @override
  VerificationContext validateIntegrity(Insertable<SyncFieldClockRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entity_table')) {
      context.handle(
          _entityTableMeta,
          entityTable.isAcceptableOrUnknown(
              data['entity_table']!, _entityTableMeta));
    } else if (isInserting) {
      context.missing(_entityTableMeta);
    }
    if (data.containsKey('row_id')) {
      context.handle(
          _rowIdMeta, rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta));
    } else if (isInserting) {
      context.missing(_rowIdMeta);
    }
    if (data.containsKey('column_name')) {
      context.handle(
          _columnNameMeta,
          columnName.isAcceptableOrUnknown(
              data['column_name']!, _columnNameMeta));
    } else if (isInserting) {
      context.missing(_columnNameMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('prev_hlc')) {
      context.handle(_prevHlcMeta,
          prevHlc.isAcceptableOrUnknown(data['prev_hlc']!, _prevHlcMeta));
    } else if (isInserting) {
      context.missing(_prevHlcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entityTable, rowId, columnName};
  @override
  SyncFieldClockRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncFieldClockRow(
      entityTable: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_table'])!,
      rowId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}row_id'])!,
      columnName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}column_name'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      prevHlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}prev_hlc'])!,
    );
  }

  @override
  $SyncFieldClocksTable createAlias(String alias) {
    return $SyncFieldClocksTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SyncFieldClockRow extends DataClass
    implements Insertable<SyncFieldClockRow> {
  final String entityTable;
  final String rowId;
  final String columnName;

  /// The clock of the write that last changed the field. `COLLATE BINARY` for
  /// the same reason as on the entity tables (04-SR 5.1.2).
  final String hlc;

  /// The field's clock before that write: the "what did the writer see" input
  /// of concurrent long-text detection (plan 2.4, Class 6).
  final String prevHlc;
  const SyncFieldClockRow(
      {required this.entityTable,
      required this.rowId,
      required this.columnName,
      required this.hlc,
      required this.prevHlc});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entity_table'] = Variable<String>(entityTable);
    map['row_id'] = Variable<String>(rowId);
    map['column_name'] = Variable<String>(columnName);
    map['hlc'] = Variable<String>(hlc);
    map['prev_hlc'] = Variable<String>(prevHlc);
    return map;
  }

  SyncFieldClocksCompanion toCompanion(bool nullToAbsent) {
    return SyncFieldClocksCompanion(
      entityTable: Value(entityTable),
      rowId: Value(rowId),
      columnName: Value(columnName),
      hlc: Value(hlc),
      prevHlc: Value(prevHlc),
    );
  }

  factory SyncFieldClockRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncFieldClockRow(
      entityTable: serializer.fromJson<String>(json['entityTable']),
      rowId: serializer.fromJson<String>(json['rowId']),
      columnName: serializer.fromJson<String>(json['columnName']),
      hlc: serializer.fromJson<String>(json['hlc']),
      prevHlc: serializer.fromJson<String>(json['prevHlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entityTable': serializer.toJson<String>(entityTable),
      'rowId': serializer.toJson<String>(rowId),
      'columnName': serializer.toJson<String>(columnName),
      'hlc': serializer.toJson<String>(hlc),
      'prevHlc': serializer.toJson<String>(prevHlc),
    };
  }

  SyncFieldClockRow copyWith(
          {String? entityTable,
          String? rowId,
          String? columnName,
          String? hlc,
          String? prevHlc}) =>
      SyncFieldClockRow(
        entityTable: entityTable ?? this.entityTable,
        rowId: rowId ?? this.rowId,
        columnName: columnName ?? this.columnName,
        hlc: hlc ?? this.hlc,
        prevHlc: prevHlc ?? this.prevHlc,
      );
  SyncFieldClockRow copyWithCompanion(SyncFieldClocksCompanion data) {
    return SyncFieldClockRow(
      entityTable:
          data.entityTable.present ? data.entityTable.value : this.entityTable,
      rowId: data.rowId.present ? data.rowId.value : this.rowId,
      columnName:
          data.columnName.present ? data.columnName.value : this.columnName,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      prevHlc: data.prevHlc.present ? data.prevHlc.value : this.prevHlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncFieldClockRow(')
          ..write('entityTable: $entityTable, ')
          ..write('rowId: $rowId, ')
          ..write('columnName: $columnName, ')
          ..write('hlc: $hlc, ')
          ..write('prevHlc: $prevHlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entityTable, rowId, columnName, hlc, prevHlc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncFieldClockRow &&
          other.entityTable == this.entityTable &&
          other.rowId == this.rowId &&
          other.columnName == this.columnName &&
          other.hlc == this.hlc &&
          other.prevHlc == this.prevHlc);
}

class SyncFieldClocksCompanion extends UpdateCompanion<SyncFieldClockRow> {
  final Value<String> entityTable;
  final Value<String> rowId;
  final Value<String> columnName;
  final Value<String> hlc;
  final Value<String> prevHlc;
  const SyncFieldClocksCompanion({
    this.entityTable = const Value.absent(),
    this.rowId = const Value.absent(),
    this.columnName = const Value.absent(),
    this.hlc = const Value.absent(),
    this.prevHlc = const Value.absent(),
  });
  SyncFieldClocksCompanion.insert({
    required String entityTable,
    required String rowId,
    required String columnName,
    required String hlc,
    required String prevHlc,
  })  : entityTable = Value(entityTable),
        rowId = Value(rowId),
        columnName = Value(columnName),
        hlc = Value(hlc),
        prevHlc = Value(prevHlc);
  static Insertable<SyncFieldClockRow> custom({
    Expression<String>? entityTable,
    Expression<String>? rowId,
    Expression<String>? columnName,
    Expression<String>? hlc,
    Expression<String>? prevHlc,
  }) {
    return RawValuesInsertable({
      if (entityTable != null) 'entity_table': entityTable,
      if (rowId != null) 'row_id': rowId,
      if (columnName != null) 'column_name': columnName,
      if (hlc != null) 'hlc': hlc,
      if (prevHlc != null) 'prev_hlc': prevHlc,
    });
  }

  SyncFieldClocksCompanion copyWith(
      {Value<String>? entityTable,
      Value<String>? rowId,
      Value<String>? columnName,
      Value<String>? hlc,
      Value<String>? prevHlc}) {
    return SyncFieldClocksCompanion(
      entityTable: entityTable ?? this.entityTable,
      rowId: rowId ?? this.rowId,
      columnName: columnName ?? this.columnName,
      hlc: hlc ?? this.hlc,
      prevHlc: prevHlc ?? this.prevHlc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entityTable.present) {
      map['entity_table'] = Variable<String>(entityTable.value);
    }
    if (rowId.present) {
      map['row_id'] = Variable<String>(rowId.value);
    }
    if (columnName.present) {
      map['column_name'] = Variable<String>(columnName.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (prevHlc.present) {
      map['prev_hlc'] = Variable<String>(prevHlc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncFieldClocksCompanion(')
          ..write('entityTable: $entityTable, ')
          ..write('rowId: $rowId, ')
          ..write('columnName: $columnName, ')
          ..write('hlc: $hlc, ')
          ..write('prevHlc: $prevHlc')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxEntriesTable extends SyncOutboxEntries
    with TableInfo<$SyncOutboxEntriesTable, SyncOutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
      'seq', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _entityTableMeta =
      const VerificationMeta('entityTable');
  @override
  late final GeneratedColumn<String> entityTable = GeneratedColumn<String>(
      'entity_table', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<String> rowId = GeneratedColumn<String>(
      'row_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  @override
  List<GeneratedColumn> get $columns => [seq, entityTable, rowId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(Insertable<SyncOutboxRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
          _seqMeta, seq.isAcceptableOrUnknown(data['seq']!, _seqMeta));
    }
    if (data.containsKey('entity_table')) {
      context.handle(
          _entityTableMeta,
          entityTable.isAcceptableOrUnknown(
              data['entity_table']!, _entityTableMeta));
    } else if (isInserting) {
      context.missing(_entityTableMeta);
    }
    if (data.containsKey('row_id')) {
      context.handle(
          _rowIdMeta, rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta));
    } else if (isInserting) {
      context.missing(_rowIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  SyncOutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxRow(
      seq: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}seq'])!,
      entityTable: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_table'])!,
      rowId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}row_id'])!,
    );
  }

  @override
  $SyncOutboxEntriesTable createAlias(String alias) {
    return $SyncOutboxEntriesTable(attachedDatabase, alias);
  }
}

class SyncOutboxRow extends DataClass implements Insertable<SyncOutboxRow> {
  final int seq;
  final String entityTable;
  final String rowId;
  const SyncOutboxRow(
      {required this.seq, required this.entityTable, required this.rowId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['entity_table'] = Variable<String>(entityTable);
    map['row_id'] = Variable<String>(rowId);
    return map;
  }

  SyncOutboxEntriesCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxEntriesCompanion(
      seq: Value(seq),
      entityTable: Value(entityTable),
      rowId: Value(rowId),
    );
  }

  factory SyncOutboxRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxRow(
      seq: serializer.fromJson<int>(json['seq']),
      entityTable: serializer.fromJson<String>(json['entityTable']),
      rowId: serializer.fromJson<String>(json['rowId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'entityTable': serializer.toJson<String>(entityTable),
      'rowId': serializer.toJson<String>(rowId),
    };
  }

  SyncOutboxRow copyWith({int? seq, String? entityTable, String? rowId}) =>
      SyncOutboxRow(
        seq: seq ?? this.seq,
        entityTable: entityTable ?? this.entityTable,
        rowId: rowId ?? this.rowId,
      );
  SyncOutboxRow copyWithCompanion(SyncOutboxEntriesCompanion data) {
    return SyncOutboxRow(
      seq: data.seq.present ? data.seq.value : this.seq,
      entityTable:
          data.entityTable.present ? data.entityTable.value : this.entityTable,
      rowId: data.rowId.present ? data.rowId.value : this.rowId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxRow(')
          ..write('seq: $seq, ')
          ..write('entityTable: $entityTable, ')
          ..write('rowId: $rowId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(seq, entityTable, rowId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxRow &&
          other.seq == this.seq &&
          other.entityTable == this.entityTable &&
          other.rowId == this.rowId);
}

class SyncOutboxEntriesCompanion extends UpdateCompanion<SyncOutboxRow> {
  final Value<int> seq;
  final Value<String> entityTable;
  final Value<String> rowId;
  const SyncOutboxEntriesCompanion({
    this.seq = const Value.absent(),
    this.entityTable = const Value.absent(),
    this.rowId = const Value.absent(),
  });
  SyncOutboxEntriesCompanion.insert({
    this.seq = const Value.absent(),
    required String entityTable,
    required String rowId,
  })  : entityTable = Value(entityTable),
        rowId = Value(rowId);
  static Insertable<SyncOutboxRow> custom({
    Expression<int>? seq,
    Expression<String>? entityTable,
    Expression<String>? rowId,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (entityTable != null) 'entity_table': entityTable,
      if (rowId != null) 'row_id': rowId,
    });
  }

  SyncOutboxEntriesCompanion copyWith(
      {Value<int>? seq, Value<String>? entityTable, Value<String>? rowId}) {
    return SyncOutboxEntriesCompanion(
      seq: seq ?? this.seq,
      entityTable: entityTable ?? this.entityTable,
      rowId: rowId ?? this.rowId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (entityTable.present) {
      map['entity_table'] = Variable<String>(entityTable.value);
    }
    if (rowId.present) {
      map['row_id'] = Variable<String>(rowId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxEntriesCompanion(')
          ..write('seq: $seq, ')
          ..write('entityTable: $entityTable, ')
          ..write('rowId: $rowId')
          ..write(')'))
        .toString();
  }
}

class $SyncApplyStatesTable extends SyncApplyStates
    with TableInfo<$SyncApplyStatesTable, SyncApplyStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncApplyStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      $customConstraints: 'NOT NULL CHECK (id = 1)');
  static const VerificationMeta _applyingMeta =
      const VerificationMeta('applying');
  @override
  late final GeneratedColumn<int> applying = GeneratedColumn<int>(
      'applying', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [id, applying];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_apply_state';
  @override
  VerificationContext validateIntegrity(Insertable<SyncApplyStateRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('applying')) {
      context.handle(_applyingMeta,
          applying.isAcceptableOrUnknown(data['applying']!, _applyingMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncApplyStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncApplyStateRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      applying: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}applying'])!,
    );
  }

  @override
  $SyncApplyStatesTable createAlias(String alias) {
    return $SyncApplyStatesTable(attachedDatabase, alias);
  }
}

class SyncApplyStateRow extends DataClass
    implements Insertable<SyncApplyStateRow> {
  final int id;
  final int applying;
  const SyncApplyStateRow({required this.id, required this.applying});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['applying'] = Variable<int>(applying);
    return map;
  }

  SyncApplyStatesCompanion toCompanion(bool nullToAbsent) {
    return SyncApplyStatesCompanion(
      id: Value(id),
      applying: Value(applying),
    );
  }

  factory SyncApplyStateRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncApplyStateRow(
      id: serializer.fromJson<int>(json['id']),
      applying: serializer.fromJson<int>(json['applying']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'applying': serializer.toJson<int>(applying),
    };
  }

  SyncApplyStateRow copyWith({int? id, int? applying}) => SyncApplyStateRow(
        id: id ?? this.id,
        applying: applying ?? this.applying,
      );
  SyncApplyStateRow copyWithCompanion(SyncApplyStatesCompanion data) {
    return SyncApplyStateRow(
      id: data.id.present ? data.id.value : this.id,
      applying: data.applying.present ? data.applying.value : this.applying,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncApplyStateRow(')
          ..write('id: $id, ')
          ..write('applying: $applying')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, applying);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncApplyStateRow &&
          other.id == this.id &&
          other.applying == this.applying);
}

class SyncApplyStatesCompanion extends UpdateCompanion<SyncApplyStateRow> {
  final Value<int> id;
  final Value<int> applying;
  const SyncApplyStatesCompanion({
    this.id = const Value.absent(),
    this.applying = const Value.absent(),
  });
  SyncApplyStatesCompanion.insert({
    this.id = const Value.absent(),
    this.applying = const Value.absent(),
  });
  static Insertable<SyncApplyStateRow> custom({
    Expression<int>? id,
    Expression<int>? applying,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (applying != null) 'applying': applying,
    });
  }

  SyncApplyStatesCompanion copyWith({Value<int>? id, Value<int>? applying}) {
    return SyncApplyStatesCompanion(
      id: id ?? this.id,
      applying: applying ?? this.applying,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (applying.present) {
      map['applying'] = Variable<int>(applying.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncApplyStatesCompanion(')
          ..write('id: $id, ')
          ..write('applying: $applying')
          ..write(')'))
        .toString();
  }
}

class $SyncStateEntriesTable extends SyncStateEntries
    with TableInfo<$SyncStateEntriesTable, SyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(Insertable<SyncStateRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateRow(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SyncStateEntriesTable createAlias(String alias) {
    return $SyncStateEntriesTable(attachedDatabase, alias);
  }
}

class SyncStateRow extends DataClass implements Insertable<SyncStateRow> {
  final String key;
  final String value;
  const SyncStateRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncStateEntriesCompanion toCompanion(bool nullToAbsent) {
    return SyncStateEntriesCompanion(
      key: Value(key),
      value: Value(value),
    );
  }

  factory SyncStateRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SyncStateRow copyWith({String? key, String? value}) => SyncStateRow(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  SyncStateRow copyWithCompanion(SyncStateEntriesCompanion data) {
    return SyncStateRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateRow(')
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
      (other is SyncStateRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncStateEntriesCompanion extends UpdateCompanion<SyncStateRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncStateEntriesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateEntriesCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<SyncStateRow> custom({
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

  SyncStateEntriesCompanion copyWith(
      {Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SyncStateEntriesCompanion(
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
    return (StringBuffer('SyncStateEntriesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncPeersTable extends SyncPeers
    with TableInfo<$SyncPeersTable, SyncPeerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncPeersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _peerIdMeta = const VerificationMeta('peerId');
  @override
  late final GeneratedColumn<String> peerId = GeneratedColumn<String>(
      'peer_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
      'label', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _platformMeta =
      const VerificationMeta('platform');
  @override
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
      'platform', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _schemaVersionMeta =
      const VerificationMeta('schemaVersion');
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
      'schema_version', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _lastSeenMsMeta =
      const VerificationMeta('lastSeenMs');
  @override
  late final GeneratedColumn<int> lastSeenMs = GeneratedColumn<int>(
      'last_seen_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _ackedJsonMeta =
      const VerificationMeta('ackedJson');
  @override
  late final GeneratedColumn<String> ackedJson = GeneratedColumn<String>(
      'acked_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _staleMeta = const VerificationMeta('stale');
  @override
  late final GeneratedColumn<int> stale = GeneratedColumn<int>(
      'stale', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns =>
      [peerId, label, platform, schemaVersion, lastSeenMs, ackedJson, stale];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_peer';
  @override
  VerificationContext validateIntegrity(Insertable<SyncPeerRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('peer_id')) {
      context.handle(_peerIdMeta,
          peerId.isAcceptableOrUnknown(data['peer_id']!, _peerIdMeta));
    } else if (isInserting) {
      context.missing(_peerIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
          _labelMeta, label.isAcceptableOrUnknown(data['label']!, _labelMeta));
    }
    if (data.containsKey('platform')) {
      context.handle(_platformMeta,
          platform.isAcceptableOrUnknown(data['platform']!, _platformMeta));
    }
    if (data.containsKey('schema_version')) {
      context.handle(
          _schemaVersionMeta,
          schemaVersion.isAcceptableOrUnknown(
              data['schema_version']!, _schemaVersionMeta));
    }
    if (data.containsKey('last_seen_ms')) {
      context.handle(
          _lastSeenMsMeta,
          lastSeenMs.isAcceptableOrUnknown(
              data['last_seen_ms']!, _lastSeenMsMeta));
    }
    if (data.containsKey('acked_json')) {
      context.handle(_ackedJsonMeta,
          ackedJson.isAcceptableOrUnknown(data['acked_json']!, _ackedJsonMeta));
    }
    if (data.containsKey('stale')) {
      context.handle(
          _staleMeta, stale.isAcceptableOrUnknown(data['stale']!, _staleMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {peerId};
  @override
  SyncPeerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncPeerRow(
      peerId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}peer_id'])!,
      label: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}label']),
      platform: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}platform']),
      schemaVersion: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}schema_version']),
      lastSeenMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}last_seen_ms']),
      ackedJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}acked_json']),
      stale: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}stale'])!,
    );
  }

  @override
  $SyncPeersTable createAlias(String alias) {
    return $SyncPeersTable(attachedDatabase, alias);
  }
}

class SyncPeerRow extends DataClass implements Insertable<SyncPeerRow> {
  final String peerId;
  final String? label;
  final String? platform;
  final int? schemaVersion;
  final int? lastSeenMs;

  /// JSON map of the highest clock this peer has acknowledged per peer.
  final String? ackedJson;
  final int stale;
  const SyncPeerRow(
      {required this.peerId,
      this.label,
      this.platform,
      this.schemaVersion,
      this.lastSeenMs,
      this.ackedJson,
      required this.stale});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['peer_id'] = Variable<String>(peerId);
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    if (!nullToAbsent || platform != null) {
      map['platform'] = Variable<String>(platform);
    }
    if (!nullToAbsent || schemaVersion != null) {
      map['schema_version'] = Variable<int>(schemaVersion);
    }
    if (!nullToAbsent || lastSeenMs != null) {
      map['last_seen_ms'] = Variable<int>(lastSeenMs);
    }
    if (!nullToAbsent || ackedJson != null) {
      map['acked_json'] = Variable<String>(ackedJson);
    }
    map['stale'] = Variable<int>(stale);
    return map;
  }

  SyncPeersCompanion toCompanion(bool nullToAbsent) {
    return SyncPeersCompanion(
      peerId: Value(peerId),
      label:
          label == null && nullToAbsent ? const Value.absent() : Value(label),
      platform: platform == null && nullToAbsent
          ? const Value.absent()
          : Value(platform),
      schemaVersion: schemaVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(schemaVersion),
      lastSeenMs: lastSeenMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSeenMs),
      ackedJson: ackedJson == null && nullToAbsent
          ? const Value.absent()
          : Value(ackedJson),
      stale: Value(stale),
    );
  }

  factory SyncPeerRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncPeerRow(
      peerId: serializer.fromJson<String>(json['peerId']),
      label: serializer.fromJson<String?>(json['label']),
      platform: serializer.fromJson<String?>(json['platform']),
      schemaVersion: serializer.fromJson<int?>(json['schemaVersion']),
      lastSeenMs: serializer.fromJson<int?>(json['lastSeenMs']),
      ackedJson: serializer.fromJson<String?>(json['ackedJson']),
      stale: serializer.fromJson<int>(json['stale']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'peerId': serializer.toJson<String>(peerId),
      'label': serializer.toJson<String?>(label),
      'platform': serializer.toJson<String?>(platform),
      'schemaVersion': serializer.toJson<int?>(schemaVersion),
      'lastSeenMs': serializer.toJson<int?>(lastSeenMs),
      'ackedJson': serializer.toJson<String?>(ackedJson),
      'stale': serializer.toJson<int>(stale),
    };
  }

  SyncPeerRow copyWith(
          {String? peerId,
          Value<String?> label = const Value.absent(),
          Value<String?> platform = const Value.absent(),
          Value<int?> schemaVersion = const Value.absent(),
          Value<int?> lastSeenMs = const Value.absent(),
          Value<String?> ackedJson = const Value.absent(),
          int? stale}) =>
      SyncPeerRow(
        peerId: peerId ?? this.peerId,
        label: label.present ? label.value : this.label,
        platform: platform.present ? platform.value : this.platform,
        schemaVersion:
            schemaVersion.present ? schemaVersion.value : this.schemaVersion,
        lastSeenMs: lastSeenMs.present ? lastSeenMs.value : this.lastSeenMs,
        ackedJson: ackedJson.present ? ackedJson.value : this.ackedJson,
        stale: stale ?? this.stale,
      );
  SyncPeerRow copyWithCompanion(SyncPeersCompanion data) {
    return SyncPeerRow(
      peerId: data.peerId.present ? data.peerId.value : this.peerId,
      label: data.label.present ? data.label.value : this.label,
      platform: data.platform.present ? data.platform.value : this.platform,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
      lastSeenMs:
          data.lastSeenMs.present ? data.lastSeenMs.value : this.lastSeenMs,
      ackedJson: data.ackedJson.present ? data.ackedJson.value : this.ackedJson,
      stale: data.stale.present ? data.stale.value : this.stale,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncPeerRow(')
          ..write('peerId: $peerId, ')
          ..write('label: $label, ')
          ..write('platform: $platform, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('lastSeenMs: $lastSeenMs, ')
          ..write('ackedJson: $ackedJson, ')
          ..write('stale: $stale')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      peerId, label, platform, schemaVersion, lastSeenMs, ackedJson, stale);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncPeerRow &&
          other.peerId == this.peerId &&
          other.label == this.label &&
          other.platform == this.platform &&
          other.schemaVersion == this.schemaVersion &&
          other.lastSeenMs == this.lastSeenMs &&
          other.ackedJson == this.ackedJson &&
          other.stale == this.stale);
}

class SyncPeersCompanion extends UpdateCompanion<SyncPeerRow> {
  final Value<String> peerId;
  final Value<String?> label;
  final Value<String?> platform;
  final Value<int?> schemaVersion;
  final Value<int?> lastSeenMs;
  final Value<String?> ackedJson;
  final Value<int> stale;
  final Value<int> rowid;
  const SyncPeersCompanion({
    this.peerId = const Value.absent(),
    this.label = const Value.absent(),
    this.platform = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.lastSeenMs = const Value.absent(),
    this.ackedJson = const Value.absent(),
    this.stale = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncPeersCompanion.insert({
    required String peerId,
    this.label = const Value.absent(),
    this.platform = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.lastSeenMs = const Value.absent(),
    this.ackedJson = const Value.absent(),
    this.stale = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : peerId = Value(peerId);
  static Insertable<SyncPeerRow> custom({
    Expression<String>? peerId,
    Expression<String>? label,
    Expression<String>? platform,
    Expression<int>? schemaVersion,
    Expression<int>? lastSeenMs,
    Expression<String>? ackedJson,
    Expression<int>? stale,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (peerId != null) 'peer_id': peerId,
      if (label != null) 'label': label,
      if (platform != null) 'platform': platform,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (lastSeenMs != null) 'last_seen_ms': lastSeenMs,
      if (ackedJson != null) 'acked_json': ackedJson,
      if (stale != null) 'stale': stale,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncPeersCompanion copyWith(
      {Value<String>? peerId,
      Value<String?>? label,
      Value<String?>? platform,
      Value<int?>? schemaVersion,
      Value<int?>? lastSeenMs,
      Value<String?>? ackedJson,
      Value<int>? stale,
      Value<int>? rowid}) {
    return SyncPeersCompanion(
      peerId: peerId ?? this.peerId,
      label: label ?? this.label,
      platform: platform ?? this.platform,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      lastSeenMs: lastSeenMs ?? this.lastSeenMs,
      ackedJson: ackedJson ?? this.ackedJson,
      stale: stale ?? this.stale,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (peerId.present) {
      map['peer_id'] = Variable<String>(peerId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (lastSeenMs.present) {
      map['last_seen_ms'] = Variable<int>(lastSeenMs.value);
    }
    if (ackedJson.present) {
      map['acked_json'] = Variable<String>(ackedJson.value);
    }
    if (stale.present) {
      map['stale'] = Variable<int>(stale.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncPeersCompanion(')
          ..write('peerId: $peerId, ')
          ..write('label: $label, ')
          ..write('platform: $platform, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('lastSeenMs: $lastSeenMs, ')
          ..write('ackedJson: $ackedJson, ')
          ..write('stale: $stale, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncConflictsTable extends SyncConflicts
    with TableInfo<$SyncConflictsTable, SyncConflictRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncConflictsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _entityTableMeta =
      const VerificationMeta('entityTable');
  @override
  late final GeneratedColumn<String> entityTable = GeneratedColumn<String>(
      'entity_table', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<String> rowId = GeneratedColumn<String>(
      'row_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _columnNameMeta =
      const VerificationMeta('columnName');
  @override
  late final GeneratedColumn<String> columnName = GeneratedColumn<String>(
      'column_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _lostValueMeta =
      const VerificationMeta('lostValue');
  @override
  late final GeneratedColumn<String> lostValue = GeneratedColumn<String>(
      'lost_value', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _lostHlcMeta =
      const VerificationMeta('lostHlc');
  @override
  late final GeneratedColumn<String> lostHlc = GeneratedColumn<String>(
      'lost_hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _lostDeviceMeta =
      const VerificationMeta('lostDevice');
  @override
  late final GeneratedColumn<String> lostDevice = GeneratedColumn<String>(
      'lost_device', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _keptHlcMeta =
      const VerificationMeta('keptHlc');
  @override
  late final GeneratedColumn<String> keptHlc = GeneratedColumn<String>(
      'kept_hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NULL COLLATE BINARY');
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _resolvedMeta =
      const VerificationMeta('resolved');
  @override
  late final GeneratedColumn<int> resolved = GeneratedColumn<int>(
      'resolved', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        entityTable,
        rowId,
        columnName,
        lostValue,
        lostHlc,
        lostDevice,
        keptHlc,
        createdAt,
        resolved
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_conflict';
  @override
  VerificationContext validateIntegrity(Insertable<SyncConflictRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entity_table')) {
      context.handle(
          _entityTableMeta,
          entityTable.isAcceptableOrUnknown(
              data['entity_table']!, _entityTableMeta));
    } else if (isInserting) {
      context.missing(_entityTableMeta);
    }
    if (data.containsKey('row_id')) {
      context.handle(
          _rowIdMeta, rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta));
    } else if (isInserting) {
      context.missing(_rowIdMeta);
    }
    if (data.containsKey('column_name')) {
      context.handle(
          _columnNameMeta,
          columnName.isAcceptableOrUnknown(
              data['column_name']!, _columnNameMeta));
    } else if (isInserting) {
      context.missing(_columnNameMeta);
    }
    if (data.containsKey('lost_value')) {
      context.handle(_lostValueMeta,
          lostValue.isAcceptableOrUnknown(data['lost_value']!, _lostValueMeta));
    }
    if (data.containsKey('lost_hlc')) {
      context.handle(_lostHlcMeta,
          lostHlc.isAcceptableOrUnknown(data['lost_hlc']!, _lostHlcMeta));
    } else if (isInserting) {
      context.missing(_lostHlcMeta);
    }
    if (data.containsKey('lost_device')) {
      context.handle(
          _lostDeviceMeta,
          lostDevice.isAcceptableOrUnknown(
              data['lost_device']!, _lostDeviceMeta));
    }
    if (data.containsKey('kept_hlc')) {
      context.handle(_keptHlcMeta,
          keptHlc.isAcceptableOrUnknown(data['kept_hlc']!, _keptHlcMeta));
    } else if (isInserting) {
      context.missing(_keptHlcMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('resolved')) {
      context.handle(_resolvedMeta,
          resolved.isAcceptableOrUnknown(data['resolved']!, _resolvedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncConflictRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncConflictRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      entityTable: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_table'])!,
      rowId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}row_id'])!,
      columnName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}column_name'])!,
      lostValue: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lost_value']),
      lostHlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lost_hlc'])!,
      lostDevice: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lost_device']),
      keptHlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kept_hlc'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      resolved: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}resolved'])!,
    );
  }

  @override
  $SyncConflictsTable createAlias(String alias) {
    return $SyncConflictsTable(attachedDatabase, alias);
  }
}

class SyncConflictRow extends DataClass implements Insertable<SyncConflictRow> {
  final String id;
  final String entityTable;
  final String rowId;
  final String columnName;
  final String? lostValue;
  final String lostHlc;
  final String? lostDevice;
  final String keptHlc;
  final int createdAt;
  final int resolved;
  const SyncConflictRow(
      {required this.id,
      required this.entityTable,
      required this.rowId,
      required this.columnName,
      this.lostValue,
      required this.lostHlc,
      this.lostDevice,
      required this.keptHlc,
      required this.createdAt,
      required this.resolved});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entity_table'] = Variable<String>(entityTable);
    map['row_id'] = Variable<String>(rowId);
    map['column_name'] = Variable<String>(columnName);
    if (!nullToAbsent || lostValue != null) {
      map['lost_value'] = Variable<String>(lostValue);
    }
    map['lost_hlc'] = Variable<String>(lostHlc);
    if (!nullToAbsent || lostDevice != null) {
      map['lost_device'] = Variable<String>(lostDevice);
    }
    map['kept_hlc'] = Variable<String>(keptHlc);
    map['created_at'] = Variable<int>(createdAt);
    map['resolved'] = Variable<int>(resolved);
    return map;
  }

  SyncConflictsCompanion toCompanion(bool nullToAbsent) {
    return SyncConflictsCompanion(
      id: Value(id),
      entityTable: Value(entityTable),
      rowId: Value(rowId),
      columnName: Value(columnName),
      lostValue: lostValue == null && nullToAbsent
          ? const Value.absent()
          : Value(lostValue),
      lostHlc: Value(lostHlc),
      lostDevice: lostDevice == null && nullToAbsent
          ? const Value.absent()
          : Value(lostDevice),
      keptHlc: Value(keptHlc),
      createdAt: Value(createdAt),
      resolved: Value(resolved),
    );
  }

  factory SyncConflictRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncConflictRow(
      id: serializer.fromJson<String>(json['id']),
      entityTable: serializer.fromJson<String>(json['entityTable']),
      rowId: serializer.fromJson<String>(json['rowId']),
      columnName: serializer.fromJson<String>(json['columnName']),
      lostValue: serializer.fromJson<String?>(json['lostValue']),
      lostHlc: serializer.fromJson<String>(json['lostHlc']),
      lostDevice: serializer.fromJson<String?>(json['lostDevice']),
      keptHlc: serializer.fromJson<String>(json['keptHlc']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      resolved: serializer.fromJson<int>(json['resolved']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entityTable': serializer.toJson<String>(entityTable),
      'rowId': serializer.toJson<String>(rowId),
      'columnName': serializer.toJson<String>(columnName),
      'lostValue': serializer.toJson<String?>(lostValue),
      'lostHlc': serializer.toJson<String>(lostHlc),
      'lostDevice': serializer.toJson<String?>(lostDevice),
      'keptHlc': serializer.toJson<String>(keptHlc),
      'createdAt': serializer.toJson<int>(createdAt),
      'resolved': serializer.toJson<int>(resolved),
    };
  }

  SyncConflictRow copyWith(
          {String? id,
          String? entityTable,
          String? rowId,
          String? columnName,
          Value<String?> lostValue = const Value.absent(),
          String? lostHlc,
          Value<String?> lostDevice = const Value.absent(),
          String? keptHlc,
          int? createdAt,
          int? resolved}) =>
      SyncConflictRow(
        id: id ?? this.id,
        entityTable: entityTable ?? this.entityTable,
        rowId: rowId ?? this.rowId,
        columnName: columnName ?? this.columnName,
        lostValue: lostValue.present ? lostValue.value : this.lostValue,
        lostHlc: lostHlc ?? this.lostHlc,
        lostDevice: lostDevice.present ? lostDevice.value : this.lostDevice,
        keptHlc: keptHlc ?? this.keptHlc,
        createdAt: createdAt ?? this.createdAt,
        resolved: resolved ?? this.resolved,
      );
  SyncConflictRow copyWithCompanion(SyncConflictsCompanion data) {
    return SyncConflictRow(
      id: data.id.present ? data.id.value : this.id,
      entityTable:
          data.entityTable.present ? data.entityTable.value : this.entityTable,
      rowId: data.rowId.present ? data.rowId.value : this.rowId,
      columnName:
          data.columnName.present ? data.columnName.value : this.columnName,
      lostValue: data.lostValue.present ? data.lostValue.value : this.lostValue,
      lostHlc: data.lostHlc.present ? data.lostHlc.value : this.lostHlc,
      lostDevice:
          data.lostDevice.present ? data.lostDevice.value : this.lostDevice,
      keptHlc: data.keptHlc.present ? data.keptHlc.value : this.keptHlc,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      resolved: data.resolved.present ? data.resolved.value : this.resolved,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflictRow(')
          ..write('id: $id, ')
          ..write('entityTable: $entityTable, ')
          ..write('rowId: $rowId, ')
          ..write('columnName: $columnName, ')
          ..write('lostValue: $lostValue, ')
          ..write('lostHlc: $lostHlc, ')
          ..write('lostDevice: $lostDevice, ')
          ..write('keptHlc: $keptHlc, ')
          ..write('createdAt: $createdAt, ')
          ..write('resolved: $resolved')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, entityTable, rowId, columnName, lostValue,
      lostHlc, lostDevice, keptHlc, createdAt, resolved);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncConflictRow &&
          other.id == this.id &&
          other.entityTable == this.entityTable &&
          other.rowId == this.rowId &&
          other.columnName == this.columnName &&
          other.lostValue == this.lostValue &&
          other.lostHlc == this.lostHlc &&
          other.lostDevice == this.lostDevice &&
          other.keptHlc == this.keptHlc &&
          other.createdAt == this.createdAt &&
          other.resolved == this.resolved);
}

class SyncConflictsCompanion extends UpdateCompanion<SyncConflictRow> {
  final Value<String> id;
  final Value<String> entityTable;
  final Value<String> rowId;
  final Value<String> columnName;
  final Value<String?> lostValue;
  final Value<String> lostHlc;
  final Value<String?> lostDevice;
  final Value<String> keptHlc;
  final Value<int> createdAt;
  final Value<int> resolved;
  final Value<int> rowid;
  const SyncConflictsCompanion({
    this.id = const Value.absent(),
    this.entityTable = const Value.absent(),
    this.rowId = const Value.absent(),
    this.columnName = const Value.absent(),
    this.lostValue = const Value.absent(),
    this.lostHlc = const Value.absent(),
    this.lostDevice = const Value.absent(),
    this.keptHlc = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.resolved = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncConflictsCompanion.insert({
    required String id,
    required String entityTable,
    required String rowId,
    required String columnName,
    this.lostValue = const Value.absent(),
    required String lostHlc,
    this.lostDevice = const Value.absent(),
    required String keptHlc,
    required int createdAt,
    this.resolved = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        entityTable = Value(entityTable),
        rowId = Value(rowId),
        columnName = Value(columnName),
        lostHlc = Value(lostHlc),
        keptHlc = Value(keptHlc),
        createdAt = Value(createdAt);
  static Insertable<SyncConflictRow> custom({
    Expression<String>? id,
    Expression<String>? entityTable,
    Expression<String>? rowId,
    Expression<String>? columnName,
    Expression<String>? lostValue,
    Expression<String>? lostHlc,
    Expression<String>? lostDevice,
    Expression<String>? keptHlc,
    Expression<int>? createdAt,
    Expression<int>? resolved,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entityTable != null) 'entity_table': entityTable,
      if (rowId != null) 'row_id': rowId,
      if (columnName != null) 'column_name': columnName,
      if (lostValue != null) 'lost_value': lostValue,
      if (lostHlc != null) 'lost_hlc': lostHlc,
      if (lostDevice != null) 'lost_device': lostDevice,
      if (keptHlc != null) 'kept_hlc': keptHlc,
      if (createdAt != null) 'created_at': createdAt,
      if (resolved != null) 'resolved': resolved,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncConflictsCompanion copyWith(
      {Value<String>? id,
      Value<String>? entityTable,
      Value<String>? rowId,
      Value<String>? columnName,
      Value<String?>? lostValue,
      Value<String>? lostHlc,
      Value<String?>? lostDevice,
      Value<String>? keptHlc,
      Value<int>? createdAt,
      Value<int>? resolved,
      Value<int>? rowid}) {
    return SyncConflictsCompanion(
      id: id ?? this.id,
      entityTable: entityTable ?? this.entityTable,
      rowId: rowId ?? this.rowId,
      columnName: columnName ?? this.columnName,
      lostValue: lostValue ?? this.lostValue,
      lostHlc: lostHlc ?? this.lostHlc,
      lostDevice: lostDevice ?? this.lostDevice,
      keptHlc: keptHlc ?? this.keptHlc,
      createdAt: createdAt ?? this.createdAt,
      resolved: resolved ?? this.resolved,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entityTable.present) {
      map['entity_table'] = Variable<String>(entityTable.value);
    }
    if (rowId.present) {
      map['row_id'] = Variable<String>(rowId.value);
    }
    if (columnName.present) {
      map['column_name'] = Variable<String>(columnName.value);
    }
    if (lostValue.present) {
      map['lost_value'] = Variable<String>(lostValue.value);
    }
    if (lostHlc.present) {
      map['lost_hlc'] = Variable<String>(lostHlc.value);
    }
    if (lostDevice.present) {
      map['lost_device'] = Variable<String>(lostDevice.value);
    }
    if (keptHlc.present) {
      map['kept_hlc'] = Variable<String>(keptHlc.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (resolved.present) {
      map['resolved'] = Variable<int>(resolved.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflictsCompanion(')
          ..write('id: $id, ')
          ..write('entityTable: $entityTable, ')
          ..write('rowId: $rowId, ')
          ..write('columnName: $columnName, ')
          ..write('lostValue: $lostValue, ')
          ..write('lostHlc: $lostHlc, ')
          ..write('lostDevice: $lostDevice, ')
          ..write('keptHlc: $keptHlc, ')
          ..write('createdAt: $createdAt, ')
          ..write('resolved: $resolved, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncParkedRowsTable extends SyncParkedRows
    with TableInfo<$SyncParkedRowsTable, SyncParkedRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncParkedRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entityTableMeta =
      const VerificationMeta('entityTable');
  @override
  late final GeneratedColumn<String> entityTable = GeneratedColumn<String>(
      'entity_table', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<String> rowId = GeneratedColumn<String>(
      'row_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _stateJsonMeta =
      const VerificationMeta('stateJson');
  @override
  late final GeneratedColumn<String> stateJson = GeneratedColumn<String>(
      'state_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
      'reason', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [entityTable, rowId, stateJson, reason];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_parked';
  @override
  VerificationContext validateIntegrity(Insertable<SyncParkedRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entity_table')) {
      context.handle(
          _entityTableMeta,
          entityTable.isAcceptableOrUnknown(
              data['entity_table']!, _entityTableMeta));
    } else if (isInserting) {
      context.missing(_entityTableMeta);
    }
    if (data.containsKey('row_id')) {
      context.handle(
          _rowIdMeta, rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta));
    } else if (isInserting) {
      context.missing(_rowIdMeta);
    }
    if (data.containsKey('state_json')) {
      context.handle(_stateJsonMeta,
          stateJson.isAcceptableOrUnknown(data['state_json']!, _stateJsonMeta));
    } else if (isInserting) {
      context.missing(_stateJsonMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta,
          reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entityTable, rowId};
  @override
  SyncParkedRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncParkedRow(
      entityTable: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_table'])!,
      rowId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}row_id'])!,
      stateJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}state_json'])!,
      reason: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reason'])!,
    );
  }

  @override
  $SyncParkedRowsTable createAlias(String alias) {
    return $SyncParkedRowsTable(attachedDatabase, alias);
  }
}

class SyncParkedRow extends DataClass implements Insertable<SyncParkedRow> {
  final String entityTable;
  final String rowId;
  final String stateJson;
  final String reason;
  const SyncParkedRow(
      {required this.entityTable,
      required this.rowId,
      required this.stateJson,
      required this.reason});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entity_table'] = Variable<String>(entityTable);
    map['row_id'] = Variable<String>(rowId);
    map['state_json'] = Variable<String>(stateJson);
    map['reason'] = Variable<String>(reason);
    return map;
  }

  SyncParkedRowsCompanion toCompanion(bool nullToAbsent) {
    return SyncParkedRowsCompanion(
      entityTable: Value(entityTable),
      rowId: Value(rowId),
      stateJson: Value(stateJson),
      reason: Value(reason),
    );
  }

  factory SyncParkedRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncParkedRow(
      entityTable: serializer.fromJson<String>(json['entityTable']),
      rowId: serializer.fromJson<String>(json['rowId']),
      stateJson: serializer.fromJson<String>(json['stateJson']),
      reason: serializer.fromJson<String>(json['reason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entityTable': serializer.toJson<String>(entityTable),
      'rowId': serializer.toJson<String>(rowId),
      'stateJson': serializer.toJson<String>(stateJson),
      'reason': serializer.toJson<String>(reason),
    };
  }

  SyncParkedRow copyWith(
          {String? entityTable,
          String? rowId,
          String? stateJson,
          String? reason}) =>
      SyncParkedRow(
        entityTable: entityTable ?? this.entityTable,
        rowId: rowId ?? this.rowId,
        stateJson: stateJson ?? this.stateJson,
        reason: reason ?? this.reason,
      );
  SyncParkedRow copyWithCompanion(SyncParkedRowsCompanion data) {
    return SyncParkedRow(
      entityTable:
          data.entityTable.present ? data.entityTable.value : this.entityTable,
      rowId: data.rowId.present ? data.rowId.value : this.rowId,
      stateJson: data.stateJson.present ? data.stateJson.value : this.stateJson,
      reason: data.reason.present ? data.reason.value : this.reason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncParkedRow(')
          ..write('entityTable: $entityTable, ')
          ..write('rowId: $rowId, ')
          ..write('stateJson: $stateJson, ')
          ..write('reason: $reason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entityTable, rowId, stateJson, reason);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncParkedRow &&
          other.entityTable == this.entityTable &&
          other.rowId == this.rowId &&
          other.stateJson == this.stateJson &&
          other.reason == this.reason);
}

class SyncParkedRowsCompanion extends UpdateCompanion<SyncParkedRow> {
  final Value<String> entityTable;
  final Value<String> rowId;
  final Value<String> stateJson;
  final Value<String> reason;
  final Value<int> rowid;
  const SyncParkedRowsCompanion({
    this.entityTable = const Value.absent(),
    this.rowId = const Value.absent(),
    this.stateJson = const Value.absent(),
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncParkedRowsCompanion.insert({
    required String entityTable,
    required String rowId,
    required String stateJson,
    required String reason,
    this.rowid = const Value.absent(),
  })  : entityTable = Value(entityTable),
        rowId = Value(rowId),
        stateJson = Value(stateJson),
        reason = Value(reason);
  static Insertable<SyncParkedRow> custom({
    Expression<String>? entityTable,
    Expression<String>? rowId,
    Expression<String>? stateJson,
    Expression<String>? reason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entityTable != null) 'entity_table': entityTable,
      if (rowId != null) 'row_id': rowId,
      if (stateJson != null) 'state_json': stateJson,
      if (reason != null) 'reason': reason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncParkedRowsCompanion copyWith(
      {Value<String>? entityTable,
      Value<String>? rowId,
      Value<String>? stateJson,
      Value<String>? reason,
      Value<int>? rowid}) {
    return SyncParkedRowsCompanion(
      entityTable: entityTable ?? this.entityTable,
      rowId: rowId ?? this.rowId,
      stateJson: stateJson ?? this.stateJson,
      reason: reason ?? this.reason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entityTable.present) {
      map['entity_table'] = Variable<String>(entityTable.value);
    }
    if (rowId.present) {
      map['row_id'] = Variable<String>(rowId.value);
    }
    if (stateJson.present) {
      map['state_json'] = Variable<String>(stateJson.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncParkedRowsCompanion(')
          ..write('entityTable: $entityTable, ')
          ..write('rowId: $rowId, ')
          ..write('stateJson: $stateJson, ')
          ..write('reason: $reason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FocusSessionsTable extends FocusSessions
    with TableInfo<$FocusSessionsTable, FocusSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FocusSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
      'task_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints: 'NULL COLLATE BINARY');
  static const VerificationMeta _taskTitleSnapshotMeta =
      const VerificationMeta('taskTitleSnapshot');
  @override
  late final GeneratedColumn<String> taskTitleSnapshot =
      GeneratedColumn<String>('task_title_snapshot', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _startedAtMeta =
      const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
      'started_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _endedAtMeta =
      const VerificationMeta('endedAt');
  @override
  late final GeneratedColumn<int> endedAt = GeneratedColumn<int>(
      'ended_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _plannedSecondsMeta =
      const VerificationMeta('plannedSeconds');
  @override
  late final GeneratedColumn<int> plannedSeconds = GeneratedColumn<int>(
      'planned_seconds', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _actualSecondsMeta =
      const VerificationMeta('actualSeconds');
  @override
  late final GeneratedColumn<int> actualSeconds = GeneratedColumn<int>(
      'actual_seconds', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _completedMeta =
      const VerificationMeta('completed');
  @override
  late final GeneratedColumn<bool> completed = GeneratedColumn<bool>(
      'completed', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("completed" IN (0, 1))'));
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> localDate =
      GeneratedColumn<String>('local_date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($FocusSessionsTable.$converterlocalDate);
  static const VerificationMeta _soundUsedMeta =
      const VerificationMeta('soundUsed');
  @override
  late final GeneratedColumn<String> soundUsed = GeneratedColumn<String>(
      'sound_used', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        taskId,
        taskTitleSnapshot,
        kind,
        startedAt,
        endedAt,
        plannedSeconds,
        actualSeconds,
        completed,
        localDate,
        soundUsed
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'focus_sessions';
  @override
  VerificationContext validateIntegrity(Insertable<FocusSessionRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('task_id')) {
      context.handle(_taskIdMeta,
          taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta));
    }
    if (data.containsKey('task_title_snapshot')) {
      context.handle(
          _taskTitleSnapshotMeta,
          taskTitleSnapshot.isAcceptableOrUnknown(
              data['task_title_snapshot']!, _taskTitleSnapshotMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta,
          startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(_endedAtMeta,
          endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta));
    } else if (isInserting) {
      context.missing(_endedAtMeta);
    }
    if (data.containsKey('planned_seconds')) {
      context.handle(
          _plannedSecondsMeta,
          plannedSeconds.isAcceptableOrUnknown(
              data['planned_seconds']!, _plannedSecondsMeta));
    } else if (isInserting) {
      context.missing(_plannedSecondsMeta);
    }
    if (data.containsKey('actual_seconds')) {
      context.handle(
          _actualSecondsMeta,
          actualSeconds.isAcceptableOrUnknown(
              data['actual_seconds']!, _actualSecondsMeta));
    } else if (isInserting) {
      context.missing(_actualSecondsMeta);
    }
    if (data.containsKey('completed')) {
      context.handle(_completedMeta,
          completed.isAcceptableOrUnknown(data['completed']!, _completedMeta));
    } else if (isInserting) {
      context.missing(_completedMeta);
    }
    if (data.containsKey('sound_used')) {
      context.handle(_soundUsedMeta,
          soundUsed.isAcceptableOrUnknown(data['sound_used']!, _soundUsedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FocusSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FocusSessionRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      taskId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}task_id']),
      taskTitleSnapshot: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}task_title_snapshot']),
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      startedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}started_at'])!,
      endedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}ended_at'])!,
      plannedSeconds: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}planned_seconds'])!,
      actualSeconds: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}actual_seconds'])!,
      completed: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}completed'])!,
      localDate: $FocusSessionsTable.$converterlocalDate.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}local_date'])!),
      soundUsed: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sound_used']),
    );
  }

  @override
  $FocusSessionsTable createAlias(String alias) {
    return $FocusSessionsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterlocalDate =
      const LocalDateConverter();
}

class FocusSessionRow extends DataClass implements Insertable<FocusSessionRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;

  /// The task worked on, if any. Not a reference the database checks.
  final String? taskId;

  /// The task's title when the phase ended.
  final String? taskTitleSnapshot;

  /// `work`, `short_break` or `long_break`. Validated by the repository.
  final String kind;

  /// Wall-clock millis the phase started and ended. Display and ordering of
  /// the history only; never a sync ordering key.
  final int startedAt;
  final int endedAt;
  final int plannedSeconds;
  final int actualSeconds;

  /// True only when the phase ran to its end.
  final bool completed;

  /// The date the phase STARTED on (D11): a session spanning midnight counts
  /// for the day it began.
  final LocalDate localDate;

  /// Which ambient sound was playing, if any (P7).
  final String? soundUsed;
  const FocusSessionRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      this.taskId,
      this.taskTitleSnapshot,
      required this.kind,
      required this.startedAt,
      required this.endedAt,
      required this.plannedSeconds,
      required this.actualSeconds,
      required this.completed,
      required this.localDate,
      this.soundUsed});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    if (!nullToAbsent || taskTitleSnapshot != null) {
      map['task_title_snapshot'] = Variable<String>(taskTitleSnapshot);
    }
    map['kind'] = Variable<String>(kind);
    map['started_at'] = Variable<int>(startedAt);
    map['ended_at'] = Variable<int>(endedAt);
    map['planned_seconds'] = Variable<int>(plannedSeconds);
    map['actual_seconds'] = Variable<int>(actualSeconds);
    map['completed'] = Variable<bool>(completed);
    {
      map['local_date'] = Variable<String>(
          $FocusSessionsTable.$converterlocalDate.toSql(localDate));
    }
    if (!nullToAbsent || soundUsed != null) {
      map['sound_used'] = Variable<String>(soundUsed);
    }
    return map;
  }

  FocusSessionsCompanion toCompanion(bool nullToAbsent) {
    return FocusSessionsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      taskId:
          taskId == null && nullToAbsent ? const Value.absent() : Value(taskId),
      taskTitleSnapshot: taskTitleSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(taskTitleSnapshot),
      kind: Value(kind),
      startedAt: Value(startedAt),
      endedAt: Value(endedAt),
      plannedSeconds: Value(plannedSeconds),
      actualSeconds: Value(actualSeconds),
      completed: Value(completed),
      localDate: Value(localDate),
      soundUsed: soundUsed == null && nullToAbsent
          ? const Value.absent()
          : Value(soundUsed),
    );
  }

  factory FocusSessionRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FocusSessionRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      taskId: serializer.fromJson<String?>(json['taskId']),
      taskTitleSnapshot:
          serializer.fromJson<String?>(json['taskTitleSnapshot']),
      kind: serializer.fromJson<String>(json['kind']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
      endedAt: serializer.fromJson<int>(json['endedAt']),
      plannedSeconds: serializer.fromJson<int>(json['plannedSeconds']),
      actualSeconds: serializer.fromJson<int>(json['actualSeconds']),
      completed: serializer.fromJson<bool>(json['completed']),
      localDate: serializer.fromJson<LocalDate>(json['localDate']),
      soundUsed: serializer.fromJson<String?>(json['soundUsed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'taskId': serializer.toJson<String?>(taskId),
      'taskTitleSnapshot': serializer.toJson<String?>(taskTitleSnapshot),
      'kind': serializer.toJson<String>(kind),
      'startedAt': serializer.toJson<int>(startedAt),
      'endedAt': serializer.toJson<int>(endedAt),
      'plannedSeconds': serializer.toJson<int>(plannedSeconds),
      'actualSeconds': serializer.toJson<int>(actualSeconds),
      'completed': serializer.toJson<bool>(completed),
      'localDate': serializer.toJson<LocalDate>(localDate),
      'soundUsed': serializer.toJson<String?>(soundUsed),
    };
  }

  FocusSessionRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          Value<String?> taskId = const Value.absent(),
          Value<String?> taskTitleSnapshot = const Value.absent(),
          String? kind,
          int? startedAt,
          int? endedAt,
          int? plannedSeconds,
          int? actualSeconds,
          bool? completed,
          LocalDate? localDate,
          Value<String?> soundUsed = const Value.absent()}) =>
      FocusSessionRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        taskId: taskId.present ? taskId.value : this.taskId,
        taskTitleSnapshot: taskTitleSnapshot.present
            ? taskTitleSnapshot.value
            : this.taskTitleSnapshot,
        kind: kind ?? this.kind,
        startedAt: startedAt ?? this.startedAt,
        endedAt: endedAt ?? this.endedAt,
        plannedSeconds: plannedSeconds ?? this.plannedSeconds,
        actualSeconds: actualSeconds ?? this.actualSeconds,
        completed: completed ?? this.completed,
        localDate: localDate ?? this.localDate,
        soundUsed: soundUsed.present ? soundUsed.value : this.soundUsed,
      );
  FocusSessionRow copyWithCompanion(FocusSessionsCompanion data) {
    return FocusSessionRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      taskTitleSnapshot: data.taskTitleSnapshot.present
          ? data.taskTitleSnapshot.value
          : this.taskTitleSnapshot,
      kind: data.kind.present ? data.kind.value : this.kind,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      plannedSeconds: data.plannedSeconds.present
          ? data.plannedSeconds.value
          : this.plannedSeconds,
      actualSeconds: data.actualSeconds.present
          ? data.actualSeconds.value
          : this.actualSeconds,
      completed: data.completed.present ? data.completed.value : this.completed,
      localDate: data.localDate.present ? data.localDate.value : this.localDate,
      soundUsed: data.soundUsed.present ? data.soundUsed.value : this.soundUsed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FocusSessionRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('taskId: $taskId, ')
          ..write('taskTitleSnapshot: $taskTitleSnapshot, ')
          ..write('kind: $kind, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('plannedSeconds: $plannedSeconds, ')
          ..write('actualSeconds: $actualSeconds, ')
          ..write('completed: $completed, ')
          ..write('localDate: $localDate, ')
          ..write('soundUsed: $soundUsed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      hlc,
      updatedAt,
      lastDeviceId,
      deletedAt,
      taskId,
      taskTitleSnapshot,
      kind,
      startedAt,
      endedAt,
      plannedSeconds,
      actualSeconds,
      completed,
      localDate,
      soundUsed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FocusSessionRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.taskId == this.taskId &&
          other.taskTitleSnapshot == this.taskTitleSnapshot &&
          other.kind == this.kind &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.plannedSeconds == this.plannedSeconds &&
          other.actualSeconds == this.actualSeconds &&
          other.completed == this.completed &&
          other.localDate == this.localDate &&
          other.soundUsed == this.soundUsed);
}

class FocusSessionsCompanion extends UpdateCompanion<FocusSessionRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String?> taskId;
  final Value<String?> taskTitleSnapshot;
  final Value<String> kind;
  final Value<int> startedAt;
  final Value<int> endedAt;
  final Value<int> plannedSeconds;
  final Value<int> actualSeconds;
  final Value<bool> completed;
  final Value<LocalDate> localDate;
  final Value<String?> soundUsed;
  final Value<int> rowid;
  const FocusSessionsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.taskId = const Value.absent(),
    this.taskTitleSnapshot = const Value.absent(),
    this.kind = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.plannedSeconds = const Value.absent(),
    this.actualSeconds = const Value.absent(),
    this.completed = const Value.absent(),
    this.localDate = const Value.absent(),
    this.soundUsed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FocusSessionsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    this.taskId = const Value.absent(),
    this.taskTitleSnapshot = const Value.absent(),
    required String kind,
    required int startedAt,
    required int endedAt,
    required int plannedSeconds,
    required int actualSeconds,
    required bool completed,
    required LocalDate localDate,
    this.soundUsed = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        kind = Value(kind),
        startedAt = Value(startedAt),
        endedAt = Value(endedAt),
        plannedSeconds = Value(plannedSeconds),
        actualSeconds = Value(actualSeconds),
        completed = Value(completed),
        localDate = Value(localDate);
  static Insertable<FocusSessionRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? taskId,
    Expression<String>? taskTitleSnapshot,
    Expression<String>? kind,
    Expression<int>? startedAt,
    Expression<int>? endedAt,
    Expression<int>? plannedSeconds,
    Expression<int>? actualSeconds,
    Expression<bool>? completed,
    Expression<String>? localDate,
    Expression<String>? soundUsed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (taskId != null) 'task_id': taskId,
      if (taskTitleSnapshot != null) 'task_title_snapshot': taskTitleSnapshot,
      if (kind != null) 'kind': kind,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (plannedSeconds != null) 'planned_seconds': plannedSeconds,
      if (actualSeconds != null) 'actual_seconds': actualSeconds,
      if (completed != null) 'completed': completed,
      if (localDate != null) 'local_date': localDate,
      if (soundUsed != null) 'sound_used': soundUsed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FocusSessionsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String?>? taskId,
      Value<String?>? taskTitleSnapshot,
      Value<String>? kind,
      Value<int>? startedAt,
      Value<int>? endedAt,
      Value<int>? plannedSeconds,
      Value<int>? actualSeconds,
      Value<bool>? completed,
      Value<LocalDate>? localDate,
      Value<String?>? soundUsed,
      Value<int>? rowid}) {
    return FocusSessionsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      taskId: taskId ?? this.taskId,
      taskTitleSnapshot: taskTitleSnapshot ?? this.taskTitleSnapshot,
      kind: kind ?? this.kind,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      plannedSeconds: plannedSeconds ?? this.plannedSeconds,
      actualSeconds: actualSeconds ?? this.actualSeconds,
      completed: completed ?? this.completed,
      localDate: localDate ?? this.localDate,
      soundUsed: soundUsed ?? this.soundUsed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (taskTitleSnapshot.present) {
      map['task_title_snapshot'] = Variable<String>(taskTitleSnapshot.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<int>(endedAt.value);
    }
    if (plannedSeconds.present) {
      map['planned_seconds'] = Variable<int>(plannedSeconds.value);
    }
    if (actualSeconds.present) {
      map['actual_seconds'] = Variable<int>(actualSeconds.value);
    }
    if (completed.present) {
      map['completed'] = Variable<bool>(completed.value);
    }
    if (localDate.present) {
      map['local_date'] = Variable<String>(
          $FocusSessionsTable.$converterlocalDate.toSql(localDate.value));
    }
    if (soundUsed.present) {
      map['sound_used'] = Variable<String>(soundUsed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FocusSessionsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('taskId: $taskId, ')
          ..write('taskTitleSnapshot: $taskTitleSnapshot, ')
          ..write('kind: $kind, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('plannedSeconds: $plannedSeconds, ')
          ..write('actualSeconds: $actualSeconds, ')
          ..write('completed: $completed, ')
          ..write('localDate: $localDate, ')
          ..write('soundUsed: $soundUsed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EnergyZonesTable extends EnergyZones
    with TableInfo<$EnergyZonesTable, EnergyZoneRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EnergyZonesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _startMinuteMeta =
      const VerificationMeta('startMinute');
  @override
  late final GeneratedColumn<int> startMinute = GeneratedColumn<int>(
      'start_minute', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _endMinuteMeta =
      const VerificationMeta('endMinute');
  @override
  late final GeneratedColumn<int> endMinute = GeneratedColumn<int>(
      'end_minute', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
      'level', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        startMinute,
        endMinute,
        level,
        position
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'energy_zones';
  @override
  VerificationContext validateIntegrity(Insertable<EnergyZoneRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('start_minute')) {
      context.handle(
          _startMinuteMeta,
          startMinute.isAcceptableOrUnknown(
              data['start_minute']!, _startMinuteMeta));
    } else if (isInserting) {
      context.missing(_startMinuteMeta);
    }
    if (data.containsKey('end_minute')) {
      context.handle(_endMinuteMeta,
          endMinute.isAcceptableOrUnknown(data['end_minute']!, _endMinuteMeta));
    } else if (isInserting) {
      context.missing(_endMinuteMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
          _levelMeta, level.isAcceptableOrUnknown(data['level']!, _levelMeta));
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EnergyZoneRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EnergyZoneRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      startMinute: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}start_minute'])!,
      endMinute: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}end_minute'])!,
      level: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}level'])!,
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
    );
  }

  @override
  $EnergyZonesTable createAlias(String alias) {
    return $EnergyZonesTable(attachedDatabase, alias);
  }
}

class EnergyZoneRow extends DataClass implements Insertable<EnergyZoneRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;

  /// Minutes after local midnight; `start_minute < end_minute <= 1440`.
  final int startMinute;
  final int endMinute;

  /// `peak`, `good` or `low`.
  final String level;
  final int position;
  const EnergyZoneRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.startMinute,
      required this.endMinute,
      required this.level,
      required this.position});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['start_minute'] = Variable<int>(startMinute);
    map['end_minute'] = Variable<int>(endMinute);
    map['level'] = Variable<String>(level);
    map['position'] = Variable<int>(position);
    return map;
  }

  EnergyZonesCompanion toCompanion(bool nullToAbsent) {
    return EnergyZonesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      startMinute: Value(startMinute),
      endMinute: Value(endMinute),
      level: Value(level),
      position: Value(position),
    );
  }

  factory EnergyZoneRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EnergyZoneRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      startMinute: serializer.fromJson<int>(json['startMinute']),
      endMinute: serializer.fromJson<int>(json['endMinute']),
      level: serializer.fromJson<String>(json['level']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'startMinute': serializer.toJson<int>(startMinute),
      'endMinute': serializer.toJson<int>(endMinute),
      'level': serializer.toJson<String>(level),
      'position': serializer.toJson<int>(position),
    };
  }

  EnergyZoneRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          int? startMinute,
          int? endMinute,
          String? level,
          int? position}) =>
      EnergyZoneRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        startMinute: startMinute ?? this.startMinute,
        endMinute: endMinute ?? this.endMinute,
        level: level ?? this.level,
        position: position ?? this.position,
      );
  EnergyZoneRow copyWithCompanion(EnergyZonesCompanion data) {
    return EnergyZoneRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      startMinute:
          data.startMinute.present ? data.startMinute.value : this.startMinute,
      endMinute: data.endMinute.present ? data.endMinute.value : this.endMinute,
      level: data.level.present ? data.level.value : this.level,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EnergyZoneRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('startMinute: $startMinute, ')
          ..write('endMinute: $endMinute, ')
          ..write('level: $level, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      startMinute, endMinute, level, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EnergyZoneRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.startMinute == this.startMinute &&
          other.endMinute == this.endMinute &&
          other.level == this.level &&
          other.position == this.position);
}

class EnergyZonesCompanion extends UpdateCompanion<EnergyZoneRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<int> startMinute;
  final Value<int> endMinute;
  final Value<String> level;
  final Value<int> position;
  final Value<int> rowid;
  const EnergyZonesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.startMinute = const Value.absent(),
    this.endMinute = const Value.absent(),
    this.level = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EnergyZonesCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required int startMinute,
    required int endMinute,
    required String level,
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        startMinute = Value(startMinute),
        endMinute = Value(endMinute),
        level = Value(level);
  static Insertable<EnergyZoneRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<int>? startMinute,
    Expression<int>? endMinute,
    Expression<String>? level,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (startMinute != null) 'start_minute': startMinute,
      if (endMinute != null) 'end_minute': endMinute,
      if (level != null) 'level': level,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EnergyZonesCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<int>? startMinute,
      Value<int>? endMinute,
      Value<String>? level,
      Value<int>? position,
      Value<int>? rowid}) {
    return EnergyZonesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      startMinute: startMinute ?? this.startMinute,
      endMinute: endMinute ?? this.endMinute,
      level: level ?? this.level,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (startMinute.present) {
      map['start_minute'] = Variable<int>(startMinute.value);
    }
    if (endMinute.present) {
      map['end_minute'] = Variable<int>(endMinute.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EnergyZonesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('startMinute: $startMinute, ')
          ..write('endMinute: $endMinute, ')
          ..write('level: $level, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FocusTimerStatesTable extends FocusTimerStates
    with TableInfo<$FocusTimerStatesTable, FocusTimerStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FocusTimerStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY CHECK (id = \'singleton\')');
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _phaseMeta = const VerificationMeta('phase');
  @override
  late final GeneratedColumn<String> phase = GeneratedColumn<String>(
      'phase', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
      'task_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _taskTitleMeta =
      const VerificationMeta('taskTitle');
  @override
  late final GeneratedColumn<String> taskTitle = GeneratedColumn<String>(
      'task_title', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _phaseStartedAtMeta =
      const VerificationMeta('phaseStartedAt');
  @override
  late final GeneratedColumn<int> phaseStartedAt = GeneratedColumn<int>(
      'phase_started_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _phaseEndsAtMeta =
      const VerificationMeta('phaseEndsAt');
  @override
  late final GeneratedColumn<int> phaseEndsAt = GeneratedColumn<int>(
      'phase_ends_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _phasePlannedMsMeta =
      const VerificationMeta('phasePlannedMs');
  @override
  late final GeneratedColumn<int> phasePlannedMs = GeneratedColumn<int>(
      'phase_planned_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _pausedRemainingMsMeta =
      const VerificationMeta('pausedRemainingMs');
  @override
  late final GeneratedColumn<int> pausedRemainingMs = GeneratedColumn<int>(
      'paused_remaining_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _cycleIndexMeta =
      const VerificationMeta('cycleIndex');
  @override
  late final GeneratedColumn<int> cycleIndex = GeneratedColumn<int>(
      'cycle_index', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastSeenAtMeta =
      const VerificationMeta('lastSeenAt');
  @override
  late final GeneratedColumn<int> lastSeenAt = GeneratedColumn<int>(
      'last_seen_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _settingsJsonMeta =
      const VerificationMeta('settingsJson');
  @override
  late final GeneratedColumn<String> settingsJson = GeneratedColumn<String>(
      'settings_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        status,
        phase,
        taskId,
        taskTitle,
        phaseStartedAt,
        phaseEndsAt,
        phasePlannedMs,
        pausedRemainingMs,
        cycleIndex,
        lastSeenAt,
        settingsJson
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'focus_timer_state';
  @override
  VerificationContext validateIntegrity(Insertable<FocusTimerStateRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('phase')) {
      context.handle(
          _phaseMeta, phase.isAcceptableOrUnknown(data['phase']!, _phaseMeta));
    } else if (isInserting) {
      context.missing(_phaseMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(_taskIdMeta,
          taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta));
    }
    if (data.containsKey('task_title')) {
      context.handle(_taskTitleMeta,
          taskTitle.isAcceptableOrUnknown(data['task_title']!, _taskTitleMeta));
    }
    if (data.containsKey('phase_started_at')) {
      context.handle(
          _phaseStartedAtMeta,
          phaseStartedAt.isAcceptableOrUnknown(
              data['phase_started_at']!, _phaseStartedAtMeta));
    } else if (isInserting) {
      context.missing(_phaseStartedAtMeta);
    }
    if (data.containsKey('phase_ends_at')) {
      context.handle(
          _phaseEndsAtMeta,
          phaseEndsAt.isAcceptableOrUnknown(
              data['phase_ends_at']!, _phaseEndsAtMeta));
    } else if (isInserting) {
      context.missing(_phaseEndsAtMeta);
    }
    if (data.containsKey('phase_planned_ms')) {
      context.handle(
          _phasePlannedMsMeta,
          phasePlannedMs.isAcceptableOrUnknown(
              data['phase_planned_ms']!, _phasePlannedMsMeta));
    } else if (isInserting) {
      context.missing(_phasePlannedMsMeta);
    }
    if (data.containsKey('paused_remaining_ms')) {
      context.handle(
          _pausedRemainingMsMeta,
          pausedRemainingMs.isAcceptableOrUnknown(
              data['paused_remaining_ms']!, _pausedRemainingMsMeta));
    } else if (isInserting) {
      context.missing(_pausedRemainingMsMeta);
    }
    if (data.containsKey('cycle_index')) {
      context.handle(
          _cycleIndexMeta,
          cycleIndex.isAcceptableOrUnknown(
              data['cycle_index']!, _cycleIndexMeta));
    } else if (isInserting) {
      context.missing(_cycleIndexMeta);
    }
    if (data.containsKey('last_seen_at')) {
      context.handle(
          _lastSeenAtMeta,
          lastSeenAt.isAcceptableOrUnknown(
              data['last_seen_at']!, _lastSeenAtMeta));
    } else if (isInserting) {
      context.missing(_lastSeenAtMeta);
    }
    if (data.containsKey('settings_json')) {
      context.handle(
          _settingsJsonMeta,
          settingsJson.isAcceptableOrUnknown(
              data['settings_json']!, _settingsJsonMeta));
    } else if (isInserting) {
      context.missing(_settingsJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FocusTimerStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FocusTimerStateRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      phase: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}phase'])!,
      taskId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}task_id']),
      taskTitle: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}task_title']),
      phaseStartedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}phase_started_at'])!,
      phaseEndsAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}phase_ends_at'])!,
      phasePlannedMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}phase_planned_ms'])!,
      pausedRemainingMs: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}paused_remaining_ms'])!,
      cycleIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}cycle_index'])!,
      lastSeenAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}last_seen_at'])!,
      settingsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}settings_json'])!,
    );
  }

  @override
  $FocusTimerStatesTable createAlias(String alias) {
    return $FocusTimerStatesTable(attachedDatabase, alias);
  }
}

class FocusTimerStateRow extends DataClass
    implements Insertable<FocusTimerStateRow> {
  final String id;

  /// `idle`, `running`, `paused` or `overrun`.
  final String status;

  /// `work`, `short_break` or `long_break`.
  final String phase;
  final String? taskId;
  final String? taskTitle;
  final int phaseStartedAt;

  /// Absolute end of the running phase; remaining time is always derived from
  /// this, never from accumulated ticks.
  final int phaseEndsAt;
  final int phasePlannedMs;
  final int pausedRemainingMs;
  final int cycleIndex;
  final int lastSeenAt;

  /// `FocusSettings.toJson`, so a settings change cannot rewrite a session in
  /// flight.
  final String settingsJson;
  const FocusTimerStateRow(
      {required this.id,
      required this.status,
      required this.phase,
      this.taskId,
      this.taskTitle,
      required this.phaseStartedAt,
      required this.phaseEndsAt,
      required this.phasePlannedMs,
      required this.pausedRemainingMs,
      required this.cycleIndex,
      required this.lastSeenAt,
      required this.settingsJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['status'] = Variable<String>(status);
    map['phase'] = Variable<String>(phase);
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    if (!nullToAbsent || taskTitle != null) {
      map['task_title'] = Variable<String>(taskTitle);
    }
    map['phase_started_at'] = Variable<int>(phaseStartedAt);
    map['phase_ends_at'] = Variable<int>(phaseEndsAt);
    map['phase_planned_ms'] = Variable<int>(phasePlannedMs);
    map['paused_remaining_ms'] = Variable<int>(pausedRemainingMs);
    map['cycle_index'] = Variable<int>(cycleIndex);
    map['last_seen_at'] = Variable<int>(lastSeenAt);
    map['settings_json'] = Variable<String>(settingsJson);
    return map;
  }

  FocusTimerStatesCompanion toCompanion(bool nullToAbsent) {
    return FocusTimerStatesCompanion(
      id: Value(id),
      status: Value(status),
      phase: Value(phase),
      taskId:
          taskId == null && nullToAbsent ? const Value.absent() : Value(taskId),
      taskTitle: taskTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(taskTitle),
      phaseStartedAt: Value(phaseStartedAt),
      phaseEndsAt: Value(phaseEndsAt),
      phasePlannedMs: Value(phasePlannedMs),
      pausedRemainingMs: Value(pausedRemainingMs),
      cycleIndex: Value(cycleIndex),
      lastSeenAt: Value(lastSeenAt),
      settingsJson: Value(settingsJson),
    );
  }

  factory FocusTimerStateRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FocusTimerStateRow(
      id: serializer.fromJson<String>(json['id']),
      status: serializer.fromJson<String>(json['status']),
      phase: serializer.fromJson<String>(json['phase']),
      taskId: serializer.fromJson<String?>(json['taskId']),
      taskTitle: serializer.fromJson<String?>(json['taskTitle']),
      phaseStartedAt: serializer.fromJson<int>(json['phaseStartedAt']),
      phaseEndsAt: serializer.fromJson<int>(json['phaseEndsAt']),
      phasePlannedMs: serializer.fromJson<int>(json['phasePlannedMs']),
      pausedRemainingMs: serializer.fromJson<int>(json['pausedRemainingMs']),
      cycleIndex: serializer.fromJson<int>(json['cycleIndex']),
      lastSeenAt: serializer.fromJson<int>(json['lastSeenAt']),
      settingsJson: serializer.fromJson<String>(json['settingsJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'status': serializer.toJson<String>(status),
      'phase': serializer.toJson<String>(phase),
      'taskId': serializer.toJson<String?>(taskId),
      'taskTitle': serializer.toJson<String?>(taskTitle),
      'phaseStartedAt': serializer.toJson<int>(phaseStartedAt),
      'phaseEndsAt': serializer.toJson<int>(phaseEndsAt),
      'phasePlannedMs': serializer.toJson<int>(phasePlannedMs),
      'pausedRemainingMs': serializer.toJson<int>(pausedRemainingMs),
      'cycleIndex': serializer.toJson<int>(cycleIndex),
      'lastSeenAt': serializer.toJson<int>(lastSeenAt),
      'settingsJson': serializer.toJson<String>(settingsJson),
    };
  }

  FocusTimerStateRow copyWith(
          {String? id,
          String? status,
          String? phase,
          Value<String?> taskId = const Value.absent(),
          Value<String?> taskTitle = const Value.absent(),
          int? phaseStartedAt,
          int? phaseEndsAt,
          int? phasePlannedMs,
          int? pausedRemainingMs,
          int? cycleIndex,
          int? lastSeenAt,
          String? settingsJson}) =>
      FocusTimerStateRow(
        id: id ?? this.id,
        status: status ?? this.status,
        phase: phase ?? this.phase,
        taskId: taskId.present ? taskId.value : this.taskId,
        taskTitle: taskTitle.present ? taskTitle.value : this.taskTitle,
        phaseStartedAt: phaseStartedAt ?? this.phaseStartedAt,
        phaseEndsAt: phaseEndsAt ?? this.phaseEndsAt,
        phasePlannedMs: phasePlannedMs ?? this.phasePlannedMs,
        pausedRemainingMs: pausedRemainingMs ?? this.pausedRemainingMs,
        cycleIndex: cycleIndex ?? this.cycleIndex,
        lastSeenAt: lastSeenAt ?? this.lastSeenAt,
        settingsJson: settingsJson ?? this.settingsJson,
      );
  FocusTimerStateRow copyWithCompanion(FocusTimerStatesCompanion data) {
    return FocusTimerStateRow(
      id: data.id.present ? data.id.value : this.id,
      status: data.status.present ? data.status.value : this.status,
      phase: data.phase.present ? data.phase.value : this.phase,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      taskTitle: data.taskTitle.present ? data.taskTitle.value : this.taskTitle,
      phaseStartedAt: data.phaseStartedAt.present
          ? data.phaseStartedAt.value
          : this.phaseStartedAt,
      phaseEndsAt:
          data.phaseEndsAt.present ? data.phaseEndsAt.value : this.phaseEndsAt,
      phasePlannedMs: data.phasePlannedMs.present
          ? data.phasePlannedMs.value
          : this.phasePlannedMs,
      pausedRemainingMs: data.pausedRemainingMs.present
          ? data.pausedRemainingMs.value
          : this.pausedRemainingMs,
      cycleIndex:
          data.cycleIndex.present ? data.cycleIndex.value : this.cycleIndex,
      lastSeenAt:
          data.lastSeenAt.present ? data.lastSeenAt.value : this.lastSeenAt,
      settingsJson: data.settingsJson.present
          ? data.settingsJson.value
          : this.settingsJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FocusTimerStateRow(')
          ..write('id: $id, ')
          ..write('status: $status, ')
          ..write('phase: $phase, ')
          ..write('taskId: $taskId, ')
          ..write('taskTitle: $taskTitle, ')
          ..write('phaseStartedAt: $phaseStartedAt, ')
          ..write('phaseEndsAt: $phaseEndsAt, ')
          ..write('phasePlannedMs: $phasePlannedMs, ')
          ..write('pausedRemainingMs: $pausedRemainingMs, ')
          ..write('cycleIndex: $cycleIndex, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('settingsJson: $settingsJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      status,
      phase,
      taskId,
      taskTitle,
      phaseStartedAt,
      phaseEndsAt,
      phasePlannedMs,
      pausedRemainingMs,
      cycleIndex,
      lastSeenAt,
      settingsJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FocusTimerStateRow &&
          other.id == this.id &&
          other.status == this.status &&
          other.phase == this.phase &&
          other.taskId == this.taskId &&
          other.taskTitle == this.taskTitle &&
          other.phaseStartedAt == this.phaseStartedAt &&
          other.phaseEndsAt == this.phaseEndsAt &&
          other.phasePlannedMs == this.phasePlannedMs &&
          other.pausedRemainingMs == this.pausedRemainingMs &&
          other.cycleIndex == this.cycleIndex &&
          other.lastSeenAt == this.lastSeenAt &&
          other.settingsJson == this.settingsJson);
}

class FocusTimerStatesCompanion extends UpdateCompanion<FocusTimerStateRow> {
  final Value<String> id;
  final Value<String> status;
  final Value<String> phase;
  final Value<String?> taskId;
  final Value<String?> taskTitle;
  final Value<int> phaseStartedAt;
  final Value<int> phaseEndsAt;
  final Value<int> phasePlannedMs;
  final Value<int> pausedRemainingMs;
  final Value<int> cycleIndex;
  final Value<int> lastSeenAt;
  final Value<String> settingsJson;
  final Value<int> rowid;
  const FocusTimerStatesCompanion({
    this.id = const Value.absent(),
    this.status = const Value.absent(),
    this.phase = const Value.absent(),
    this.taskId = const Value.absent(),
    this.taskTitle = const Value.absent(),
    this.phaseStartedAt = const Value.absent(),
    this.phaseEndsAt = const Value.absent(),
    this.phasePlannedMs = const Value.absent(),
    this.pausedRemainingMs = const Value.absent(),
    this.cycleIndex = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    this.settingsJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FocusTimerStatesCompanion.insert({
    required String id,
    required String status,
    required String phase,
    this.taskId = const Value.absent(),
    this.taskTitle = const Value.absent(),
    required int phaseStartedAt,
    required int phaseEndsAt,
    required int phasePlannedMs,
    required int pausedRemainingMs,
    required int cycleIndex,
    required int lastSeenAt,
    required String settingsJson,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        status = Value(status),
        phase = Value(phase),
        phaseStartedAt = Value(phaseStartedAt),
        phaseEndsAt = Value(phaseEndsAt),
        phasePlannedMs = Value(phasePlannedMs),
        pausedRemainingMs = Value(pausedRemainingMs),
        cycleIndex = Value(cycleIndex),
        lastSeenAt = Value(lastSeenAt),
        settingsJson = Value(settingsJson);
  static Insertable<FocusTimerStateRow> custom({
    Expression<String>? id,
    Expression<String>? status,
    Expression<String>? phase,
    Expression<String>? taskId,
    Expression<String>? taskTitle,
    Expression<int>? phaseStartedAt,
    Expression<int>? phaseEndsAt,
    Expression<int>? phasePlannedMs,
    Expression<int>? pausedRemainingMs,
    Expression<int>? cycleIndex,
    Expression<int>? lastSeenAt,
    Expression<String>? settingsJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (status != null) 'status': status,
      if (phase != null) 'phase': phase,
      if (taskId != null) 'task_id': taskId,
      if (taskTitle != null) 'task_title': taskTitle,
      if (phaseStartedAt != null) 'phase_started_at': phaseStartedAt,
      if (phaseEndsAt != null) 'phase_ends_at': phaseEndsAt,
      if (phasePlannedMs != null) 'phase_planned_ms': phasePlannedMs,
      if (pausedRemainingMs != null) 'paused_remaining_ms': pausedRemainingMs,
      if (cycleIndex != null) 'cycle_index': cycleIndex,
      if (lastSeenAt != null) 'last_seen_at': lastSeenAt,
      if (settingsJson != null) 'settings_json': settingsJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FocusTimerStatesCompanion copyWith(
      {Value<String>? id,
      Value<String>? status,
      Value<String>? phase,
      Value<String?>? taskId,
      Value<String?>? taskTitle,
      Value<int>? phaseStartedAt,
      Value<int>? phaseEndsAt,
      Value<int>? phasePlannedMs,
      Value<int>? pausedRemainingMs,
      Value<int>? cycleIndex,
      Value<int>? lastSeenAt,
      Value<String>? settingsJson,
      Value<int>? rowid}) {
    return FocusTimerStatesCompanion(
      id: id ?? this.id,
      status: status ?? this.status,
      phase: phase ?? this.phase,
      taskId: taskId ?? this.taskId,
      taskTitle: taskTitle ?? this.taskTitle,
      phaseStartedAt: phaseStartedAt ?? this.phaseStartedAt,
      phaseEndsAt: phaseEndsAt ?? this.phaseEndsAt,
      phasePlannedMs: phasePlannedMs ?? this.phasePlannedMs,
      pausedRemainingMs: pausedRemainingMs ?? this.pausedRemainingMs,
      cycleIndex: cycleIndex ?? this.cycleIndex,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      settingsJson: settingsJson ?? this.settingsJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (phase.present) {
      map['phase'] = Variable<String>(phase.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (taskTitle.present) {
      map['task_title'] = Variable<String>(taskTitle.value);
    }
    if (phaseStartedAt.present) {
      map['phase_started_at'] = Variable<int>(phaseStartedAt.value);
    }
    if (phaseEndsAt.present) {
      map['phase_ends_at'] = Variable<int>(phaseEndsAt.value);
    }
    if (phasePlannedMs.present) {
      map['phase_planned_ms'] = Variable<int>(phasePlannedMs.value);
    }
    if (pausedRemainingMs.present) {
      map['paused_remaining_ms'] = Variable<int>(pausedRemainingMs.value);
    }
    if (cycleIndex.present) {
      map['cycle_index'] = Variable<int>(cycleIndex.value);
    }
    if (lastSeenAt.present) {
      map['last_seen_at'] = Variable<int>(lastSeenAt.value);
    }
    if (settingsJson.present) {
      map['settings_json'] = Variable<String>(settingsJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FocusTimerStatesCompanion(')
          ..write('id: $id, ')
          ..write('status: $status, ')
          ..write('phase: $phase, ')
          ..write('taskId: $taskId, ')
          ..write('taskTitle: $taskTitle, ')
          ..write('phaseStartedAt: $phaseStartedAt, ')
          ..write('phaseEndsAt: $phaseEndsAt, ')
          ..write('phasePlannedMs: $phasePlannedMs, ')
          ..write('pausedRemainingMs: $pausedRemainingMs, ')
          ..write('cycleIndex: $cycleIndex, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('settingsJson: $settingsJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HabitChallengesTable extends HabitChallenges
    with TableInfo<$HabitChallengesTable, HabitChallengeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitChallengesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _habitIdMeta =
      const VerificationMeta('habitId');
  @override
  late final GeneratedColumn<String> habitId = GeneratedColumn<String>(
      'habit_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES habits(id) ON DELETE RESTRICT');
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _targetDaysMeta =
      const VerificationMeta('targetDays');
  @override
  late final GeneratedColumn<int> targetDays = GeneratedColumn<int>(
      'target_days', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> startDate =
      GeneratedColumn<String>('start_date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($HabitChallengesTable.$converterstartDate);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> endDate =
      GeneratedColumn<String>('end_date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($HabitChallengesTable.$converterendDate);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('active'));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        habitId,
        title,
        targetDays,
        startDate,
        endDate,
        status
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habit_challenges';
  @override
  VerificationContext validateIntegrity(Insertable<HabitChallengeRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('habit_id')) {
      context.handle(_habitIdMeta,
          habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta));
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('target_days')) {
      context.handle(
          _targetDaysMeta,
          targetDays.isAcceptableOrUnknown(
              data['target_days']!, _targetDaysMeta));
    } else if (isInserting) {
      context.missing(_targetDaysMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HabitChallengeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HabitChallengeRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      habitId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}habit_id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      targetDays: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}target_days'])!,
      startDate: $HabitChallengesTable.$converterstartDate.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}start_date'])!),
      endDate: $HabitChallengesTable.$converterendDate.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}end_date'])!),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
    );
  }

  @override
  $HabitChallengesTable createAlias(String alias) {
    return $HabitChallengesTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterstartDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate, String> $converterendDate =
      const LocalDateConverter();
}

class HabitChallengeRow extends DataClass
    implements Insertable<HabitChallengeRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String habitId;
  final String title;
  final int targetDays;
  final LocalDate startDate;
  final LocalDate endDate;

  /// `active`, `completed`, `failed` or `abandoned`.
  final String status;
  const HabitChallengeRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.habitId,
      required this.title,
      required this.targetDays,
      required this.startDate,
      required this.endDate,
      required this.status});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['habit_id'] = Variable<String>(habitId);
    map['title'] = Variable<String>(title);
    map['target_days'] = Variable<int>(targetDays);
    {
      map['start_date'] = Variable<String>(
          $HabitChallengesTable.$converterstartDate.toSql(startDate));
    }
    {
      map['end_date'] = Variable<String>(
          $HabitChallengesTable.$converterendDate.toSql(endDate));
    }
    map['status'] = Variable<String>(status);
    return map;
  }

  HabitChallengesCompanion toCompanion(bool nullToAbsent) {
    return HabitChallengesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      habitId: Value(habitId),
      title: Value(title),
      targetDays: Value(targetDays),
      startDate: Value(startDate),
      endDate: Value(endDate),
      status: Value(status),
    );
  }

  factory HabitChallengeRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HabitChallengeRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      habitId: serializer.fromJson<String>(json['habitId']),
      title: serializer.fromJson<String>(json['title']),
      targetDays: serializer.fromJson<int>(json['targetDays']),
      startDate: serializer.fromJson<LocalDate>(json['startDate']),
      endDate: serializer.fromJson<LocalDate>(json['endDate']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'habitId': serializer.toJson<String>(habitId),
      'title': serializer.toJson<String>(title),
      'targetDays': serializer.toJson<int>(targetDays),
      'startDate': serializer.toJson<LocalDate>(startDate),
      'endDate': serializer.toJson<LocalDate>(endDate),
      'status': serializer.toJson<String>(status),
    };
  }

  HabitChallengeRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? habitId,
          String? title,
          int? targetDays,
          LocalDate? startDate,
          LocalDate? endDate,
          String? status}) =>
      HabitChallengeRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        habitId: habitId ?? this.habitId,
        title: title ?? this.title,
        targetDays: targetDays ?? this.targetDays,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        status: status ?? this.status,
      );
  HabitChallengeRow copyWithCompanion(HabitChallengesCompanion data) {
    return HabitChallengeRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      title: data.title.present ? data.title.value : this.title,
      targetDays:
          data.targetDays.present ? data.targetDays.value : this.targetDays,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HabitChallengeRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('habitId: $habitId, ')
          ..write('title: $title, ')
          ..write('targetDays: $targetDays, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      habitId, title, targetDays, startDate, endDate, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HabitChallengeRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.habitId == this.habitId &&
          other.title == this.title &&
          other.targetDays == this.targetDays &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.status == this.status);
}

class HabitChallengesCompanion extends UpdateCompanion<HabitChallengeRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> habitId;
  final Value<String> title;
  final Value<int> targetDays;
  final Value<LocalDate> startDate;
  final Value<LocalDate> endDate;
  final Value<String> status;
  final Value<int> rowid;
  const HabitChallengesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.habitId = const Value.absent(),
    this.title = const Value.absent(),
    this.targetDays = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HabitChallengesCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String habitId,
    required String title,
    required int targetDays,
    required LocalDate startDate,
    required LocalDate endDate,
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        habitId = Value(habitId),
        title = Value(title),
        targetDays = Value(targetDays),
        startDate = Value(startDate),
        endDate = Value(endDate);
  static Insertable<HabitChallengeRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? habitId,
    Expression<String>? title,
    Expression<int>? targetDays,
    Expression<String>? startDate,
    Expression<String>? endDate,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (habitId != null) 'habit_id': habitId,
      if (title != null) 'title': title,
      if (targetDays != null) 'target_days': targetDays,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HabitChallengesCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? habitId,
      Value<String>? title,
      Value<int>? targetDays,
      Value<LocalDate>? startDate,
      Value<LocalDate>? endDate,
      Value<String>? status,
      Value<int>? rowid}) {
    return HabitChallengesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      habitId: habitId ?? this.habitId,
      title: title ?? this.title,
      targetDays: targetDays ?? this.targetDays,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (habitId.present) {
      map['habit_id'] = Variable<String>(habitId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (targetDays.present) {
      map['target_days'] = Variable<int>(targetDays.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(
          $HabitChallengesTable.$converterstartDate.toSql(startDate.value));
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(
          $HabitChallengesTable.$converterendDate.toSql(endDate.value));
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitChallengesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('habitId: $habitId, ')
          ..write('title: $title, ')
          ..write('targetDays: $targetDays, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RoutineItemsTable extends RoutineItems
    with TableInfo<$RoutineItemsTable, RoutineItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoutineItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
      'icon', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<String> colour = GeneratedColumn<String>(
      'colour', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('check'));
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<int> target = GeneratedColumn<int>(
      'target', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _archivedMeta =
      const VerificationMeta('archived');
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
      'archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        name,
        icon,
        colour,
        kind,
        target,
        position,
        archived
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routine_items';
  @override
  VerificationContext validateIntegrity(Insertable<RoutineItemRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
          _iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    }
    if (data.containsKey('colour')) {
      context.handle(_colourMeta,
          colour.isAcceptableOrUnknown(data['colour']!, _colourMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    }
    if (data.containsKey('target')) {
      context.handle(_targetMeta,
          target.isAcceptableOrUnknown(data['target']!, _targetMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    if (data.containsKey('archived')) {
      context.handle(_archivedMeta,
          archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RoutineItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoutineItemRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      icon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon']),
      colour: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}colour']),
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      target: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}target'])!,
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      archived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}archived'])!,
    );
  }

  @override
  $RoutineItemsTable createAlias(String alias) {
    return $RoutineItemsTable(attachedDatabase, alias);
  }
}

class RoutineItemRow extends DataClass implements Insertable<RoutineItemRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String name;
  final String? icon;
  final String? colour;

  /// `check` (done or not) or `counter` (reach [target]).
  final String kind;

  /// What counts as done: 1 for a check, the count for a counter.
  final int target;
  final int position;
  final bool archived;
  const RoutineItemRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.name,
      this.icon,
      this.colour,
      required this.kind,
      required this.target,
      required this.position,
      required this.archived});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || colour != null) {
      map['colour'] = Variable<String>(colour);
    }
    map['kind'] = Variable<String>(kind);
    map['target'] = Variable<int>(target);
    map['position'] = Variable<int>(position);
    map['archived'] = Variable<bool>(archived);
    return map;
  }

  RoutineItemsCompanion toCompanion(bool nullToAbsent) {
    return RoutineItemsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      colour:
          colour == null && nullToAbsent ? const Value.absent() : Value(colour),
      kind: Value(kind),
      target: Value(target),
      position: Value(position),
      archived: Value(archived),
    );
  }

  factory RoutineItemRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoutineItemRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String?>(json['icon']),
      colour: serializer.fromJson<String?>(json['colour']),
      kind: serializer.fromJson<String>(json['kind']),
      target: serializer.fromJson<int>(json['target']),
      position: serializer.fromJson<int>(json['position']),
      archived: serializer.fromJson<bool>(json['archived']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String?>(icon),
      'colour': serializer.toJson<String?>(colour),
      'kind': serializer.toJson<String>(kind),
      'target': serializer.toJson<int>(target),
      'position': serializer.toJson<int>(position),
      'archived': serializer.toJson<bool>(archived),
    };
  }

  RoutineItemRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? name,
          Value<String?> icon = const Value.absent(),
          Value<String?> colour = const Value.absent(),
          String? kind,
          int? target,
          int? position,
          bool? archived}) =>
      RoutineItemRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        name: name ?? this.name,
        icon: icon.present ? icon.value : this.icon,
        colour: colour.present ? colour.value : this.colour,
        kind: kind ?? this.kind,
        target: target ?? this.target,
        position: position ?? this.position,
        archived: archived ?? this.archived,
      );
  RoutineItemRow copyWithCompanion(RoutineItemsCompanion data) {
    return RoutineItemRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      colour: data.colour.present ? data.colour.value : this.colour,
      kind: data.kind.present ? data.kind.value : this.kind,
      target: data.target.present ? data.target.value : this.target,
      position: data.position.present ? data.position.value : this.position,
      archived: data.archived.present ? data.archived.value : this.archived,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoutineItemRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colour: $colour, ')
          ..write('kind: $kind, ')
          ..write('target: $target, ')
          ..write('position: $position, ')
          ..write('archived: $archived')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      name, icon, colour, kind, target, position, archived);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoutineItemRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.colour == this.colour &&
          other.kind == this.kind &&
          other.target == this.target &&
          other.position == this.position &&
          other.archived == this.archived);
}

class RoutineItemsCompanion extends UpdateCompanion<RoutineItemRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> name;
  final Value<String?> icon;
  final Value<String?> colour;
  final Value<String> kind;
  final Value<int> target;
  final Value<int> position;
  final Value<bool> archived;
  final Value<int> rowid;
  const RoutineItemsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.colour = const Value.absent(),
    this.kind = const Value.absent(),
    this.target = const Value.absent(),
    this.position = const Value.absent(),
    this.archived = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoutineItemsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String name,
    this.icon = const Value.absent(),
    this.colour = const Value.absent(),
    this.kind = const Value.absent(),
    this.target = const Value.absent(),
    this.position = const Value.absent(),
    this.archived = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        name = Value(name);
  static Insertable<RoutineItemRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? colour,
    Expression<String>? kind,
    Expression<int>? target,
    Expression<int>? position,
    Expression<bool>? archived,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (colour != null) 'colour': colour,
      if (kind != null) 'kind': kind,
      if (target != null) 'target': target,
      if (position != null) 'position': position,
      if (archived != null) 'archived': archived,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoutineItemsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? name,
      Value<String?>? icon,
      Value<String?>? colour,
      Value<String>? kind,
      Value<int>? target,
      Value<int>? position,
      Value<bool>? archived,
      Value<int>? rowid}) {
    return RoutineItemsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colour: colour ?? this.colour,
      kind: kind ?? this.kind,
      target: target ?? this.target,
      position: position ?? this.position,
      archived: archived ?? this.archived,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colour.present) {
      map['colour'] = Variable<String>(colour.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (target.present) {
      map['target'] = Variable<int>(target.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutineItemsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colour: $colour, ')
          ..write('kind: $kind, ')
          ..write('target: $target, ')
          ..write('position: $position, ')
          ..write('archived: $archived, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RoutineLogsTable extends RoutineLogs
    with TableInfo<$RoutineLogsTable, RoutineLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoutineLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
      'item_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES routine_items(id) ON DELETE RESTRICT');
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>('date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($RoutineLogsTable.$converterdate);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<int> value = GeneratedColumn<int>(
      'value', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns =>
      [id, hlc, updatedAt, lastDeviceId, deletedAt, itemId, date, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routine_logs';
  @override
  VerificationContext validateIntegrity(Insertable<RoutineLogRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta,
          itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RoutineLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoutineLogRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      itemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_id'])!,
      date: $RoutineLogsTable.$converterdate.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!),
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $RoutineLogsTable createAlias(String alias) {
    return $RoutineLogsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
}

class RoutineLogRow extends DataClass implements Insertable<RoutineLogRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String itemId;
  final LocalDate date;
  final int value;
  const RoutineLogRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.itemId,
      required this.date,
      required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['item_id'] = Variable<String>(itemId);
    {
      map['date'] =
          Variable<String>($RoutineLogsTable.$converterdate.toSql(date));
    }
    map['value'] = Variable<int>(value);
    return map;
  }

  RoutineLogsCompanion toCompanion(bool nullToAbsent) {
    return RoutineLogsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      itemId: Value(itemId),
      date: Value(date),
      value: Value(value),
    );
  }

  factory RoutineLogRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoutineLogRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      itemId: serializer.fromJson<String>(json['itemId']),
      date: serializer.fromJson<LocalDate>(json['date']),
      value: serializer.fromJson<int>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'itemId': serializer.toJson<String>(itemId),
      'date': serializer.toJson<LocalDate>(date),
      'value': serializer.toJson<int>(value),
    };
  }

  RoutineLogRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? itemId,
          LocalDate? date,
          int? value}) =>
      RoutineLogRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        itemId: itemId ?? this.itemId,
        date: date ?? this.date,
        value: value ?? this.value,
      );
  RoutineLogRow copyWithCompanion(RoutineLogsCompanion data) {
    return RoutineLogRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      date: data.date.present ? data.date.value : this.date,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoutineLogRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('itemId: $itemId, ')
          ..write('date: $date, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, hlc, updatedAt, lastDeviceId, deletedAt, itemId, date, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoutineLogRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.itemId == this.itemId &&
          other.date == this.date &&
          other.value == this.value);
}

class RoutineLogsCompanion extends UpdateCompanion<RoutineLogRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> itemId;
  final Value<LocalDate> date;
  final Value<int> value;
  final Value<int> rowid;
  const RoutineLogsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.itemId = const Value.absent(),
    this.date = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoutineLogsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String itemId,
    required LocalDate date,
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        itemId = Value(itemId),
        date = Value(date);
  static Insertable<RoutineLogRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? itemId,
    Expression<String>? date,
    Expression<int>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (itemId != null) 'item_id': itemId,
      if (date != null) 'date': date,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoutineLogsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? itemId,
      Value<LocalDate>? date,
      Value<int>? value,
      Value<int>? rowid}) {
    return RoutineLogsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      itemId: itemId ?? this.itemId,
      date: date ?? this.date,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (date.present) {
      map['date'] =
          Variable<String>($RoutineLogsTable.$converterdate.toSql(date.value));
    }
    if (value.present) {
      map['value'] = Variable<int>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutineLogsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('itemId: $itemId, ')
          ..write('date: $date, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MoodLogsTable extends MoodLogs
    with TableInfo<$MoodLogsTable, MoodLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MoodLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>('date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($MoodLogsTable.$converterdate);
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<int> level = GeneratedColumn<int>(
      'level', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, hlc, updatedAt, lastDeviceId, deletedAt, date, level, note];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mood_logs';
  @override
  VerificationContext validateIntegrity(Insertable<MoodLogRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('level')) {
      context.handle(
          _levelMeta, level.isAcceptableOrUnknown(data['level']!, _levelMeta));
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MoodLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MoodLogRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      date: $MoodLogsTable.$converterdate.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!),
      level: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}level'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
    );
  }

  @override
  $MoodLogsTable createAlias(String alias) {
    return $MoodLogsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
}

class MoodLogRow extends DataClass implements Insertable<MoodLogRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final LocalDate date;

  /// 1 (lowest) to 5.
  final int level;

  /// Class 6 long text.
  final String? note;
  const MoodLogRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.date,
      required this.level,
      this.note});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    {
      map['date'] = Variable<String>($MoodLogsTable.$converterdate.toSql(date));
    }
    map['level'] = Variable<int>(level);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  MoodLogsCompanion toCompanion(bool nullToAbsent) {
    return MoodLogsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      date: Value(date),
      level: Value(level),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory MoodLogRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MoodLogRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      date: serializer.fromJson<LocalDate>(json['date']),
      level: serializer.fromJson<int>(json['level']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'date': serializer.toJson<LocalDate>(date),
      'level': serializer.toJson<int>(level),
      'note': serializer.toJson<String?>(note),
    };
  }

  MoodLogRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          LocalDate? date,
          int? level,
          Value<String?> note = const Value.absent()}) =>
      MoodLogRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        date: date ?? this.date,
        level: level ?? this.level,
        note: note.present ? note.value : this.note,
      );
  MoodLogRow copyWithCompanion(MoodLogsCompanion data) {
    return MoodLogRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      date: data.date.present ? data.date.value : this.date,
      level: data.level.present ? data.level.value : this.level,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MoodLogRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('date: $date, ')
          ..write('level: $level, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, hlc, updatedAt, lastDeviceId, deletedAt, date, level, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MoodLogRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.date == this.date &&
          other.level == this.level &&
          other.note == this.note);
}

class MoodLogsCompanion extends UpdateCompanion<MoodLogRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<LocalDate> date;
  final Value<int> level;
  final Value<String?> note;
  final Value<int> rowid;
  const MoodLogsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.date = const Value.absent(),
    this.level = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MoodLogsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required LocalDate date,
    required int level,
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        date = Value(date),
        level = Value(level);
  static Insertable<MoodLogRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? date,
    Expression<int>? level,
    Expression<String>? note,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (date != null) 'date': date,
      if (level != null) 'level': level,
      if (note != null) 'note': note,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MoodLogsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<LocalDate>? date,
      Value<int>? level,
      Value<String?>? note,
      Value<int>? rowid}) {
    return MoodLogsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      date: date ?? this.date,
      level: level ?? this.level,
      note: note ?? this.note,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (date.present) {
      map['date'] =
          Variable<String>($MoodLogsTable.$converterdate.toSql(date.value));
    }
    if (level.present) {
      map['level'] = Variable<int>(level.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MoodLogsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('date: $date, ')
          ..write('level: $level, ')
          ..write('note: $note, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SleepLogsTable extends SleepLogs
    with TableInfo<$SleepLogsTable, SleepLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SleepLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>('date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($SleepLogsTable.$converterdate);
  static const VerificationMeta _bedtimeMeta =
      const VerificationMeta('bedtime');
  @override
  late final GeneratedColumn<String> bedtime = GeneratedColumn<String>(
      'bedtime', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _wakeTimeMeta =
      const VerificationMeta('wakeTime');
  @override
  late final GeneratedColumn<String> wakeTime = GeneratedColumn<String>(
      'wake_time', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _qualityMeta =
      const VerificationMeta('quality');
  @override
  late final GeneratedColumn<int> quality = GeneratedColumn<int>(
      'quality', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        date,
        bedtime,
        wakeTime,
        quality,
        notes
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sleep_logs';
  @override
  VerificationContext validateIntegrity(Insertable<SleepLogRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('bedtime')) {
      context.handle(_bedtimeMeta,
          bedtime.isAcceptableOrUnknown(data['bedtime']!, _bedtimeMeta));
    } else if (isInserting) {
      context.missing(_bedtimeMeta);
    }
    if (data.containsKey('wake_time')) {
      context.handle(_wakeTimeMeta,
          wakeTime.isAcceptableOrUnknown(data['wake_time']!, _wakeTimeMeta));
    } else if (isInserting) {
      context.missing(_wakeTimeMeta);
    }
    if (data.containsKey('quality')) {
      context.handle(_qualityMeta,
          quality.isAcceptableOrUnknown(data['quality']!, _qualityMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SleepLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SleepLogRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      date: $SleepLogsTable.$converterdate.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!),
      bedtime: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}bedtime'])!,
      wakeTime: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}wake_time'])!,
      quality: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}quality']),
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
    );
  }

  @override
  $SleepLogsTable createAlias(String alias) {
    return $SleepLogsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
}

class SleepLogRow extends DataClass implements Insertable<SleepLogRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final LocalDate date;
  final String bedtime;
  final String wakeTime;

  /// 1 to 5, optional.
  final int? quality;

  /// Class 6 long text.
  final String? notes;
  const SleepLogRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.date,
      required this.bedtime,
      required this.wakeTime,
      this.quality,
      this.notes});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    {
      map['date'] =
          Variable<String>($SleepLogsTable.$converterdate.toSql(date));
    }
    map['bedtime'] = Variable<String>(bedtime);
    map['wake_time'] = Variable<String>(wakeTime);
    if (!nullToAbsent || quality != null) {
      map['quality'] = Variable<int>(quality);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  SleepLogsCompanion toCompanion(bool nullToAbsent) {
    return SleepLogsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      date: Value(date),
      bedtime: Value(bedtime),
      wakeTime: Value(wakeTime),
      quality: quality == null && nullToAbsent
          ? const Value.absent()
          : Value(quality),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
    );
  }

  factory SleepLogRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SleepLogRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      date: serializer.fromJson<LocalDate>(json['date']),
      bedtime: serializer.fromJson<String>(json['bedtime']),
      wakeTime: serializer.fromJson<String>(json['wakeTime']),
      quality: serializer.fromJson<int?>(json['quality']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'date': serializer.toJson<LocalDate>(date),
      'bedtime': serializer.toJson<String>(bedtime),
      'wakeTime': serializer.toJson<String>(wakeTime),
      'quality': serializer.toJson<int?>(quality),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  SleepLogRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          LocalDate? date,
          String? bedtime,
          String? wakeTime,
          Value<int?> quality = const Value.absent(),
          Value<String?> notes = const Value.absent()}) =>
      SleepLogRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        date: date ?? this.date,
        bedtime: bedtime ?? this.bedtime,
        wakeTime: wakeTime ?? this.wakeTime,
        quality: quality.present ? quality.value : this.quality,
        notes: notes.present ? notes.value : this.notes,
      );
  SleepLogRow copyWithCompanion(SleepLogsCompanion data) {
    return SleepLogRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      date: data.date.present ? data.date.value : this.date,
      bedtime: data.bedtime.present ? data.bedtime.value : this.bedtime,
      wakeTime: data.wakeTime.present ? data.wakeTime.value : this.wakeTime,
      quality: data.quality.present ? data.quality.value : this.quality,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SleepLogRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('date: $date, ')
          ..write('bedtime: $bedtime, ')
          ..write('wakeTime: $wakeTime, ')
          ..write('quality: $quality, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      date, bedtime, wakeTime, quality, notes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SleepLogRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.date == this.date &&
          other.bedtime == this.bedtime &&
          other.wakeTime == this.wakeTime &&
          other.quality == this.quality &&
          other.notes == this.notes);
}

class SleepLogsCompanion extends UpdateCompanion<SleepLogRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<LocalDate> date;
  final Value<String> bedtime;
  final Value<String> wakeTime;
  final Value<int?> quality;
  final Value<String?> notes;
  final Value<int> rowid;
  const SleepLogsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.date = const Value.absent(),
    this.bedtime = const Value.absent(),
    this.wakeTime = const Value.absent(),
    this.quality = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SleepLogsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required LocalDate date,
    required String bedtime,
    required String wakeTime,
    this.quality = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        date = Value(date),
        bedtime = Value(bedtime),
        wakeTime = Value(wakeTime);
  static Insertable<SleepLogRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? date,
    Expression<String>? bedtime,
    Expression<String>? wakeTime,
    Expression<int>? quality,
    Expression<String>? notes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (date != null) 'date': date,
      if (bedtime != null) 'bedtime': bedtime,
      if (wakeTime != null) 'wake_time': wakeTime,
      if (quality != null) 'quality': quality,
      if (notes != null) 'notes': notes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SleepLogsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<LocalDate>? date,
      Value<String>? bedtime,
      Value<String>? wakeTime,
      Value<int?>? quality,
      Value<String?>? notes,
      Value<int>? rowid}) {
    return SleepLogsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      date: date ?? this.date,
      bedtime: bedtime ?? this.bedtime,
      wakeTime: wakeTime ?? this.wakeTime,
      quality: quality ?? this.quality,
      notes: notes ?? this.notes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (date.present) {
      map['date'] =
          Variable<String>($SleepLogsTable.$converterdate.toSql(date.value));
    }
    if (bedtime.present) {
      map['bedtime'] = Variable<String>(bedtime.value);
    }
    if (wakeTime.present) {
      map['wake_time'] = Variable<String>(wakeTime.value);
    }
    if (quality.present) {
      map['quality'] = Variable<int>(quality.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SleepLogsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('date: $date, ')
          ..write('bedtime: $bedtime, ')
          ..write('wakeTime: $wakeTime, ')
          ..write('quality: $quality, ')
          ..write('notes: $notes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GratitudeEntriesTable extends GratitudeEntries
    with TableInfo<$GratitudeEntriesTable, GratitudeEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GratitudeEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>('date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($GratitudeEntriesTable.$converterdate);
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
      'body', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, hlc, updatedAt, lastDeviceId, deletedAt, date, position, body];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gratitude_entries';
  @override
  VerificationContext validateIntegrity(Insertable<GratitudeEntryRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    if (data.containsKey('body')) {
      context.handle(
          _bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GratitudeEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GratitudeEntryRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      date: $GratitudeEntriesTable.$converterdate.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!),
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      body: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body'])!,
    );
  }

  @override
  $GratitudeEntriesTable createAlias(String alias) {
    return $GratitudeEntriesTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
}

class GratitudeEntryRow extends DataClass
    implements Insertable<GratitudeEntryRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final LocalDate date;

  /// The slot within the day, from 0.
  final int position;
  final String body;
  const GratitudeEntryRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.date,
      required this.position,
      required this.body});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    {
      map['date'] =
          Variable<String>($GratitudeEntriesTable.$converterdate.toSql(date));
    }
    map['position'] = Variable<int>(position);
    map['body'] = Variable<String>(body);
    return map;
  }

  GratitudeEntriesCompanion toCompanion(bool nullToAbsent) {
    return GratitudeEntriesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      date: Value(date),
      position: Value(position),
      body: Value(body),
    );
  }

  factory GratitudeEntryRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GratitudeEntryRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      date: serializer.fromJson<LocalDate>(json['date']),
      position: serializer.fromJson<int>(json['position']),
      body: serializer.fromJson<String>(json['body']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'date': serializer.toJson<LocalDate>(date),
      'position': serializer.toJson<int>(position),
      'body': serializer.toJson<String>(body),
    };
  }

  GratitudeEntryRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          LocalDate? date,
          int? position,
          String? body}) =>
      GratitudeEntryRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        date: date ?? this.date,
        position: position ?? this.position,
        body: body ?? this.body,
      );
  GratitudeEntryRow copyWithCompanion(GratitudeEntriesCompanion data) {
    return GratitudeEntryRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      date: data.date.present ? data.date.value : this.date,
      position: data.position.present ? data.position.value : this.position,
      body: data.body.present ? data.body.value : this.body,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GratitudeEntryRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('date: $date, ')
          ..write('position: $position, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, hlc, updatedAt, lastDeviceId, deletedAt, date, position, body);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GratitudeEntryRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.date == this.date &&
          other.position == this.position &&
          other.body == this.body);
}

class GratitudeEntriesCompanion extends UpdateCompanion<GratitudeEntryRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<LocalDate> date;
  final Value<int> position;
  final Value<String> body;
  final Value<int> rowid;
  const GratitudeEntriesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.date = const Value.absent(),
    this.position = const Value.absent(),
    this.body = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GratitudeEntriesCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required LocalDate date,
    this.position = const Value.absent(),
    required String body,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        date = Value(date),
        body = Value(body);
  static Insertable<GratitudeEntryRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? date,
    Expression<int>? position,
    Expression<String>? body,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (date != null) 'date': date,
      if (position != null) 'position': position,
      if (body != null) 'body': body,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GratitudeEntriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<LocalDate>? date,
      Value<int>? position,
      Value<String>? body,
      Value<int>? rowid}) {
    return GratitudeEntriesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      date: date ?? this.date,
      position: position ?? this.position,
      body: body ?? this.body,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(
          $GratitudeEntriesTable.$converterdate.toSql(date.value));
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GratitudeEntriesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('date: $date, ')
          ..write('position: $position, ')
          ..write('body: $body, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WellnessDaysTable extends WellnessDays
    with TableInfo<$WellnessDaysTable, WellnessDayRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WellnessDaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>('date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($WellnessDaysTable.$converterdate);
  static const VerificationMeta _waterCountMeta =
      const VerificationMeta('waterCount');
  @override
  late final GeneratedColumn<int> waterCount = GeneratedColumn<int>(
      'water_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _stepsMeta = const VerificationMeta('steps');
  @override
  late final GeneratedColumn<int> steps = GeneratedColumn<int>(
      'steps', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns =>
      [id, hlc, updatedAt, lastDeviceId, deletedAt, date, waterCount, steps];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wellness_days';
  @override
  VerificationContext validateIntegrity(Insertable<WellnessDayRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('water_count')) {
      context.handle(
          _waterCountMeta,
          waterCount.isAcceptableOrUnknown(
              data['water_count']!, _waterCountMeta));
    }
    if (data.containsKey('steps')) {
      context.handle(
          _stepsMeta, steps.isAcceptableOrUnknown(data['steps']!, _stepsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WellnessDayRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WellnessDayRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      date: $WellnessDaysTable.$converterdate.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!),
      waterCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}water_count'])!,
      steps: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}steps'])!,
    );
  }

  @override
  $WellnessDaysTable createAlias(String alias) {
    return $WellnessDaysTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
}

class WellnessDayRow extends DataClass implements Insertable<WellnessDayRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final LocalDate date;
  final int waterCount;
  final int steps;
  const WellnessDayRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.date,
      required this.waterCount,
      required this.steps});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    {
      map['date'] =
          Variable<String>($WellnessDaysTable.$converterdate.toSql(date));
    }
    map['water_count'] = Variable<int>(waterCount);
    map['steps'] = Variable<int>(steps);
    return map;
  }

  WellnessDaysCompanion toCompanion(bool nullToAbsent) {
    return WellnessDaysCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      date: Value(date),
      waterCount: Value(waterCount),
      steps: Value(steps),
    );
  }

  factory WellnessDayRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WellnessDayRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      date: serializer.fromJson<LocalDate>(json['date']),
      waterCount: serializer.fromJson<int>(json['waterCount']),
      steps: serializer.fromJson<int>(json['steps']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'date': serializer.toJson<LocalDate>(date),
      'waterCount': serializer.toJson<int>(waterCount),
      'steps': serializer.toJson<int>(steps),
    };
  }

  WellnessDayRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          LocalDate? date,
          int? waterCount,
          int? steps}) =>
      WellnessDayRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        date: date ?? this.date,
        waterCount: waterCount ?? this.waterCount,
        steps: steps ?? this.steps,
      );
  WellnessDayRow copyWithCompanion(WellnessDaysCompanion data) {
    return WellnessDayRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      date: data.date.present ? data.date.value : this.date,
      waterCount:
          data.waterCount.present ? data.waterCount.value : this.waterCount,
      steps: data.steps.present ? data.steps.value : this.steps,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WellnessDayRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('date: $date, ')
          ..write('waterCount: $waterCount, ')
          ..write('steps: $steps')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, hlc, updatedAt, lastDeviceId, deletedAt, date, waterCount, steps);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WellnessDayRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.date == this.date &&
          other.waterCount == this.waterCount &&
          other.steps == this.steps);
}

class WellnessDaysCompanion extends UpdateCompanion<WellnessDayRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<LocalDate> date;
  final Value<int> waterCount;
  final Value<int> steps;
  final Value<int> rowid;
  const WellnessDaysCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.date = const Value.absent(),
    this.waterCount = const Value.absent(),
    this.steps = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WellnessDaysCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required LocalDate date,
    this.waterCount = const Value.absent(),
    this.steps = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        date = Value(date);
  static Insertable<WellnessDayRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? date,
    Expression<int>? waterCount,
    Expression<int>? steps,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (date != null) 'date': date,
      if (waterCount != null) 'water_count': waterCount,
      if (steps != null) 'steps': steps,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WellnessDaysCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<LocalDate>? date,
      Value<int>? waterCount,
      Value<int>? steps,
      Value<int>? rowid}) {
    return WellnessDaysCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      date: date ?? this.date,
      waterCount: waterCount ?? this.waterCount,
      steps: steps ?? this.steps,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (date.present) {
      map['date'] =
          Variable<String>($WellnessDaysTable.$converterdate.toSql(date.value));
    }
    if (waterCount.present) {
      map['water_count'] = Variable<int>(waterCount.value);
    }
    if (steps.present) {
      map['steps'] = Variable<int>(steps.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WellnessDaysCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('date: $date, ')
          ..write('waterCount: $waterCount, ')
          ..write('steps: $steps, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GoalsTable extends Goals with TableInfo<$GoalsTable, GoalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GoalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _quarterMeta =
      const VerificationMeta('quarter');
  @override
  late final GeneratedColumn<String> quarter = GeneratedColumn<String>(
      'quarter', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
      'icon', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<String> colour = GeneratedColumn<String>(
      'colour', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('active'));
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        title,
        description,
        quarter,
        icon,
        colour,
        status,
        position
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goals';
  @override
  VerificationContext validateIntegrity(Insertable<GoalRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('quarter')) {
      context.handle(_quarterMeta,
          quarter.isAcceptableOrUnknown(data['quarter']!, _quarterMeta));
    } else if (isInserting) {
      context.missing(_quarterMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
          _iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    }
    if (data.containsKey('colour')) {
      context.handle(_colourMeta,
          colour.isAcceptableOrUnknown(data['colour']!, _colourMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GoalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      quarter: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}quarter'])!,
      icon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon']),
      colour: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}colour']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
    );
  }

  @override
  $GoalsTable createAlias(String alias) {
    return $GoalsTable(attachedDatabase, alias);
  }
}

class GoalRow extends DataClass implements Insertable<GoalRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String title;

  /// Class 6 long text.
  final String? description;

  /// `YYYY-Qn`.
  final String quarter;
  final String? icon;
  final String? colour;

  /// `active`, `achieved` or `abandoned`.
  final String status;
  final int position;
  const GoalRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.title,
      this.description,
      required this.quarter,
      this.icon,
      this.colour,
      required this.status,
      required this.position});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['quarter'] = Variable<String>(quarter);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || colour != null) {
      map['colour'] = Variable<String>(colour);
    }
    map['status'] = Variable<String>(status);
    map['position'] = Variable<int>(position);
    return map;
  }

  GoalsCompanion toCompanion(bool nullToAbsent) {
    return GoalsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      quarter: Value(quarter),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      colour:
          colour == null && nullToAbsent ? const Value.absent() : Value(colour),
      status: Value(status),
      position: Value(position),
    );
  }

  factory GoalRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      quarter: serializer.fromJson<String>(json['quarter']),
      icon: serializer.fromJson<String?>(json['icon']),
      colour: serializer.fromJson<String?>(json['colour']),
      status: serializer.fromJson<String>(json['status']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'quarter': serializer.toJson<String>(quarter),
      'icon': serializer.toJson<String?>(icon),
      'colour': serializer.toJson<String?>(colour),
      'status': serializer.toJson<String>(status),
      'position': serializer.toJson<int>(position),
    };
  }

  GoalRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? title,
          Value<String?> description = const Value.absent(),
          String? quarter,
          Value<String?> icon = const Value.absent(),
          Value<String?> colour = const Value.absent(),
          String? status,
          int? position}) =>
      GoalRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        title: title ?? this.title,
        description: description.present ? description.value : this.description,
        quarter: quarter ?? this.quarter,
        icon: icon.present ? icon.value : this.icon,
        colour: colour.present ? colour.value : this.colour,
        status: status ?? this.status,
        position: position ?? this.position,
      );
  GoalRow copyWithCompanion(GoalsCompanion data) {
    return GoalRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      title: data.title.present ? data.title.value : this.title,
      description:
          data.description.present ? data.description.value : this.description,
      quarter: data.quarter.present ? data.quarter.value : this.quarter,
      icon: data.icon.present ? data.icon.value : this.icon,
      colour: data.colour.present ? data.colour.value : this.colour,
      status: data.status.present ? data.status.value : this.status,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('quarter: $quarter, ')
          ..write('icon: $icon, ')
          ..write('colour: $colour, ')
          ..write('status: $status, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      title, description, quarter, icon, colour, status, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.title == this.title &&
          other.description == this.description &&
          other.quarter == this.quarter &&
          other.icon == this.icon &&
          other.colour == this.colour &&
          other.status == this.status &&
          other.position == this.position);
}

class GoalsCompanion extends UpdateCompanion<GoalRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> title;
  final Value<String?> description;
  final Value<String> quarter;
  final Value<String?> icon;
  final Value<String?> colour;
  final Value<String> status;
  final Value<int> position;
  final Value<int> rowid;
  const GoalsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.quarter = const Value.absent(),
    this.icon = const Value.absent(),
    this.colour = const Value.absent(),
    this.status = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GoalsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String title,
    this.description = const Value.absent(),
    required String quarter,
    this.icon = const Value.absent(),
    this.colour = const Value.absent(),
    this.status = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        title = Value(title),
        quarter = Value(quarter);
  static Insertable<GoalRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? quarter,
    Expression<String>? icon,
    Expression<String>? colour,
    Expression<String>? status,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (quarter != null) 'quarter': quarter,
      if (icon != null) 'icon': icon,
      if (colour != null) 'colour': colour,
      if (status != null) 'status': status,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GoalsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? title,
      Value<String?>? description,
      Value<String>? quarter,
      Value<String?>? icon,
      Value<String?>? colour,
      Value<String>? status,
      Value<int>? position,
      Value<int>? rowid}) {
    return GoalsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      title: title ?? this.title,
      description: description ?? this.description,
      quarter: quarter ?? this.quarter,
      icon: icon ?? this.icon,
      colour: colour ?? this.colour,
      status: status ?? this.status,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (quarter.present) {
      map['quarter'] = Variable<String>(quarter.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colour.present) {
      map['colour'] = Variable<String>(colour.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('quarter: $quarter, ')
          ..write('icon: $icon, ')
          ..write('colour: $colour, ')
          ..write('status: $status, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KeyResultsTable extends KeyResults
    with TableInfo<$KeyResultsTable, KeyResultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KeyResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _goalIdMeta = const VerificationMeta('goalId');
  @override
  late final GeneratedColumn<String> goalId = GeneratedColumn<String>(
      'goal_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES goals(id) ON DELETE RESTRICT');
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _currentValueMeta =
      const VerificationMeta('currentValue');
  @override
  late final GeneratedColumn<double> currentValue = GeneratedColumn<double>(
      'current_value', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _targetValueMeta =
      const VerificationMeta('targetValue');
  @override
  late final GeneratedColumn<double> targetValue = GeneratedColumn<double>(
      'target_value', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
      'unit', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        goalId,
        title,
        currentValue,
        targetValue,
        unit,
        position
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'key_results';
  @override
  VerificationContext validateIntegrity(Insertable<KeyResultRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('goal_id')) {
      context.handle(_goalIdMeta,
          goalId.isAcceptableOrUnknown(data['goal_id']!, _goalIdMeta));
    } else if (isInserting) {
      context.missing(_goalIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('current_value')) {
      context.handle(
          _currentValueMeta,
          currentValue.isAcceptableOrUnknown(
              data['current_value']!, _currentValueMeta));
    }
    if (data.containsKey('target_value')) {
      context.handle(
          _targetValueMeta,
          targetValue.isAcceptableOrUnknown(
              data['target_value']!, _targetValueMeta));
    }
    if (data.containsKey('unit')) {
      context.handle(
          _unitMeta, unit.isAcceptableOrUnknown(data['unit']!, _unitMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KeyResultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KeyResultRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      goalId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}goal_id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      currentValue: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}current_value'])!,
      targetValue: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}target_value'])!,
      unit: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}unit']),
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
    );
  }

  @override
  $KeyResultsTable createAlias(String alias) {
    return $KeyResultsTable(attachedDatabase, alias);
  }
}

class KeyResultRow extends DataClass implements Insertable<KeyResultRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String goalId;
  final String title;
  final double currentValue;
  final double targetValue;
  final String? unit;
  final int position;
  const KeyResultRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.goalId,
      required this.title,
      required this.currentValue,
      required this.targetValue,
      this.unit,
      required this.position});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['goal_id'] = Variable<String>(goalId);
    map['title'] = Variable<String>(title);
    map['current_value'] = Variable<double>(currentValue);
    map['target_value'] = Variable<double>(targetValue);
    if (!nullToAbsent || unit != null) {
      map['unit'] = Variable<String>(unit);
    }
    map['position'] = Variable<int>(position);
    return map;
  }

  KeyResultsCompanion toCompanion(bool nullToAbsent) {
    return KeyResultsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      goalId: Value(goalId),
      title: Value(title),
      currentValue: Value(currentValue),
      targetValue: Value(targetValue),
      unit: unit == null && nullToAbsent ? const Value.absent() : Value(unit),
      position: Value(position),
    );
  }

  factory KeyResultRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KeyResultRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      goalId: serializer.fromJson<String>(json['goalId']),
      title: serializer.fromJson<String>(json['title']),
      currentValue: serializer.fromJson<double>(json['currentValue']),
      targetValue: serializer.fromJson<double>(json['targetValue']),
      unit: serializer.fromJson<String?>(json['unit']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'goalId': serializer.toJson<String>(goalId),
      'title': serializer.toJson<String>(title),
      'currentValue': serializer.toJson<double>(currentValue),
      'targetValue': serializer.toJson<double>(targetValue),
      'unit': serializer.toJson<String?>(unit),
      'position': serializer.toJson<int>(position),
    };
  }

  KeyResultRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? goalId,
          String? title,
          double? currentValue,
          double? targetValue,
          Value<String?> unit = const Value.absent(),
          int? position}) =>
      KeyResultRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        goalId: goalId ?? this.goalId,
        title: title ?? this.title,
        currentValue: currentValue ?? this.currentValue,
        targetValue: targetValue ?? this.targetValue,
        unit: unit.present ? unit.value : this.unit,
        position: position ?? this.position,
      );
  KeyResultRow copyWithCompanion(KeyResultsCompanion data) {
    return KeyResultRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      goalId: data.goalId.present ? data.goalId.value : this.goalId,
      title: data.title.present ? data.title.value : this.title,
      currentValue: data.currentValue.present
          ? data.currentValue.value
          : this.currentValue,
      targetValue:
          data.targetValue.present ? data.targetValue.value : this.targetValue,
      unit: data.unit.present ? data.unit.value : this.unit,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KeyResultRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('goalId: $goalId, ')
          ..write('title: $title, ')
          ..write('currentValue: $currentValue, ')
          ..write('targetValue: $targetValue, ')
          ..write('unit: $unit, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      goalId, title, currentValue, targetValue, unit, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KeyResultRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.goalId == this.goalId &&
          other.title == this.title &&
          other.currentValue == this.currentValue &&
          other.targetValue == this.targetValue &&
          other.unit == this.unit &&
          other.position == this.position);
}

class KeyResultsCompanion extends UpdateCompanion<KeyResultRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> goalId;
  final Value<String> title;
  final Value<double> currentValue;
  final Value<double> targetValue;
  final Value<String?> unit;
  final Value<int> position;
  final Value<int> rowid;
  const KeyResultsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.goalId = const Value.absent(),
    this.title = const Value.absent(),
    this.currentValue = const Value.absent(),
    this.targetValue = const Value.absent(),
    this.unit = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KeyResultsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String goalId,
    required String title,
    this.currentValue = const Value.absent(),
    this.targetValue = const Value.absent(),
    this.unit = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        goalId = Value(goalId),
        title = Value(title);
  static Insertable<KeyResultRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? goalId,
    Expression<String>? title,
    Expression<double>? currentValue,
    Expression<double>? targetValue,
    Expression<String>? unit,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (goalId != null) 'goal_id': goalId,
      if (title != null) 'title': title,
      if (currentValue != null) 'current_value': currentValue,
      if (targetValue != null) 'target_value': targetValue,
      if (unit != null) 'unit': unit,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KeyResultsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? goalId,
      Value<String>? title,
      Value<double>? currentValue,
      Value<double>? targetValue,
      Value<String?>? unit,
      Value<int>? position,
      Value<int>? rowid}) {
    return KeyResultsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      goalId: goalId ?? this.goalId,
      title: title ?? this.title,
      currentValue: currentValue ?? this.currentValue,
      targetValue: targetValue ?? this.targetValue,
      unit: unit ?? this.unit,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (goalId.present) {
      map['goal_id'] = Variable<String>(goalId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (currentValue.present) {
      map['current_value'] = Variable<double>(currentValue.value);
    }
    if (targetValue.present) {
      map['target_value'] = Variable<double>(targetValue.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KeyResultsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('goalId: $goalId, ')
          ..write('title: $title, ')
          ..write('currentValue: $currentValue, ')
          ..write('targetValue: $targetValue, ')
          ..write('unit: $unit, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GoalLinksTable extends GoalLinks
    with TableInfo<$GoalLinksTable, GoalLinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GoalLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _goalIdMeta = const VerificationMeta('goalId');
  @override
  late final GeneratedColumn<String> goalId = GeneratedColumn<String>(
      'goal_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES goals(id) ON DELETE RESTRICT');
  static const VerificationMeta _targetTypeMeta =
      const VerificationMeta('targetType');
  @override
  late final GeneratedColumn<String> targetType = GeneratedColumn<String>(
      'target_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _targetIdMeta =
      const VerificationMeta('targetId');
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
      'target_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        goalId,
        targetType,
        targetId
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goal_links';
  @override
  VerificationContext validateIntegrity(Insertable<GoalLinkRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('goal_id')) {
      context.handle(_goalIdMeta,
          goalId.isAcceptableOrUnknown(data['goal_id']!, _goalIdMeta));
    } else if (isInserting) {
      context.missing(_goalIdMeta);
    }
    if (data.containsKey('target_type')) {
      context.handle(
          _targetTypeMeta,
          targetType.isAcceptableOrUnknown(
              data['target_type']!, _targetTypeMeta));
    } else if (isInserting) {
      context.missing(_targetTypeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(_targetIdMeta,
          targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta));
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GoalLinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalLinkRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      goalId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}goal_id'])!,
      targetType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_type'])!,
      targetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_id'])!,
    );
  }

  @override
  $GoalLinksTable createAlias(String alias) {
    return $GoalLinksTable(attachedDatabase, alias);
  }
}

class GoalLinkRow extends DataClass implements Insertable<GoalLinkRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String goalId;

  /// `task`, `habit` or `project`.
  final String targetType;
  final String targetId;
  const GoalLinkRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.goalId,
      required this.targetType,
      required this.targetId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['goal_id'] = Variable<String>(goalId);
    map['target_type'] = Variable<String>(targetType);
    map['target_id'] = Variable<String>(targetId);
    return map;
  }

  GoalLinksCompanion toCompanion(bool nullToAbsent) {
    return GoalLinksCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      goalId: Value(goalId),
      targetType: Value(targetType),
      targetId: Value(targetId),
    );
  }

  factory GoalLinkRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalLinkRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      goalId: serializer.fromJson<String>(json['goalId']),
      targetType: serializer.fromJson<String>(json['targetType']),
      targetId: serializer.fromJson<String>(json['targetId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'goalId': serializer.toJson<String>(goalId),
      'targetType': serializer.toJson<String>(targetType),
      'targetId': serializer.toJson<String>(targetId),
    };
  }

  GoalLinkRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? goalId,
          String? targetType,
          String? targetId}) =>
      GoalLinkRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        goalId: goalId ?? this.goalId,
        targetType: targetType ?? this.targetType,
        targetId: targetId ?? this.targetId,
      );
  GoalLinkRow copyWithCompanion(GoalLinksCompanion data) {
    return GoalLinkRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      goalId: data.goalId.present ? data.goalId.value : this.goalId,
      targetType:
          data.targetType.present ? data.targetType.value : this.targetType,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalLinkRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('goalId: $goalId, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      goalId, targetType, targetId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalLinkRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.goalId == this.goalId &&
          other.targetType == this.targetType &&
          other.targetId == this.targetId);
}

class GoalLinksCompanion extends UpdateCompanion<GoalLinkRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> goalId;
  final Value<String> targetType;
  final Value<String> targetId;
  final Value<int> rowid;
  const GoalLinksCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.goalId = const Value.absent(),
    this.targetType = const Value.absent(),
    this.targetId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GoalLinksCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String goalId,
    required String targetType,
    required String targetId,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        goalId = Value(goalId),
        targetType = Value(targetType),
        targetId = Value(targetId);
  static Insertable<GoalLinkRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? goalId,
    Expression<String>? targetType,
    Expression<String>? targetId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (goalId != null) 'goal_id': goalId,
      if (targetType != null) 'target_type': targetType,
      if (targetId != null) 'target_id': targetId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GoalLinksCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? goalId,
      Value<String>? targetType,
      Value<String>? targetId,
      Value<int>? rowid}) {
    return GoalLinksCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      goalId: goalId ?? this.goalId,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (goalId.present) {
      map['goal_id'] = Variable<String>(goalId.value);
    }
    if (targetType.present) {
      map['target_type'] = Variable<String>(targetType.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalLinksCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('goalId: $goalId, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MilestonesTable extends Milestones
    with TableInfo<$MilestonesTable, MilestoneRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MilestonesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _projectIdMeta =
      const VerificationMeta('projectId');
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
      'project_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL COLLATE BINARY REFERENCES projects(id) ON DELETE RESTRICT');
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String> dueDate =
      GeneratedColumn<String>('due_date', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<LocalDate?>($MilestonesTable.$converterdueDaten);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('upcoming'));
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        projectId,
        name,
        description,
        dueDate,
        status,
        position
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'milestones';
  @override
  VerificationContext validateIntegrity(Insertable<MilestoneRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('project_id')) {
      context.handle(_projectIdMeta,
          projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta));
    } else if (isInserting) {
      context.missing(_projectIdMeta);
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
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MilestoneRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MilestoneRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      projectId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}project_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      dueDate: $MilestonesTable.$converterdueDaten.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}due_date'])),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
    );
  }

  @override
  $MilestonesTable createAlias(String alias) {
    return $MilestonesTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdueDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converterdueDaten =
      NullAwareTypeConverter.wrap($converterdueDate);
}

class MilestoneRow extends DataClass implements Insertable<MilestoneRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;
  final String projectId;
  final String name;

  /// Class 6 long text.
  final String? description;
  final LocalDate? dueDate;

  /// `upcoming`, `in_progress`, `completed` or `missed` (the last is only ever
  /// derived, but the column accepts it so an imported value is not lost).
  final String status;
  final int position;
  const MilestoneRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.projectId,
      required this.name,
      this.description,
      this.dueDate,
      required this.status,
      required this.position});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['project_id'] = Variable<String>(projectId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] =
          Variable<String>($MilestonesTable.$converterdueDaten.toSql(dueDate));
    }
    map['status'] = Variable<String>(status);
    map['position'] = Variable<int>(position);
    return map;
  }

  MilestonesCompanion toCompanion(bool nullToAbsent) {
    return MilestonesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      projectId: Value(projectId),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      status: Value(status),
      position: Value(position),
    );
  }

  factory MilestoneRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MilestoneRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      projectId: serializer.fromJson<String>(json['projectId']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      dueDate: serializer.fromJson<LocalDate?>(json['dueDate']),
      status: serializer.fromJson<String>(json['status']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'projectId': serializer.toJson<String>(projectId),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'dueDate': serializer.toJson<LocalDate?>(dueDate),
      'status': serializer.toJson<String>(status),
      'position': serializer.toJson<int>(position),
    };
  }

  MilestoneRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? projectId,
          String? name,
          Value<String?> description = const Value.absent(),
          Value<LocalDate?> dueDate = const Value.absent(),
          String? status,
          int? position}) =>
      MilestoneRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        projectId: projectId ?? this.projectId,
        name: name ?? this.name,
        description: description.present ? description.value : this.description,
        dueDate: dueDate.present ? dueDate.value : this.dueDate,
        status: status ?? this.status,
        position: position ?? this.position,
      );
  MilestoneRow copyWithCompanion(MilestonesCompanion data) {
    return MilestoneRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      name: data.name.present ? data.name.value : this.name,
      description:
          data.description.present ? data.description.value : this.description,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      status: data.status.present ? data.status.value : this.status,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MilestoneRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('projectId: $projectId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('dueDate: $dueDate, ')
          ..write('status: $status, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      projectId, name, description, dueDate, status, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MilestoneRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.projectId == this.projectId &&
          other.name == this.name &&
          other.description == this.description &&
          other.dueDate == this.dueDate &&
          other.status == this.status &&
          other.position == this.position);
}

class MilestonesCompanion extends UpdateCompanion<MilestoneRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> projectId;
  final Value<String> name;
  final Value<String?> description;
  final Value<LocalDate?> dueDate;
  final Value<String> status;
  final Value<int> position;
  final Value<int> rowid;
  const MilestonesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.projectId = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.status = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MilestonesCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String projectId,
    required String name,
    this.description = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.status = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        projectId = Value(projectId),
        name = Value(name);
  static Insertable<MilestoneRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? projectId,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? dueDate,
    Expression<String>? status,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (projectId != null) 'project_id': projectId,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (dueDate != null) 'due_date': dueDate,
      if (status != null) 'status': status,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MilestonesCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? projectId,
      Value<String>? name,
      Value<String?>? description,
      Value<LocalDate?>? dueDate,
      Value<String>? status,
      Value<int>? position,
      Value<int>? rowid}) {
    return MilestonesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      projectId: projectId ?? this.projectId,
      name: name ?? this.name,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<String>(
          $MilestonesTable.$converterdueDaten.toSql(dueDate.value));
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MilestonesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('projectId: $projectId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('dueDate: $dueDate, ')
          ..write('status: $status, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RitualLogsTable extends RitualLogs
    with TableInfo<$RitualLogsTable, RitualLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RitualLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>('date', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($RitualLogsTable.$converterdate);
  static const VerificationMeta _intentionMeta =
      const VerificationMeta('intention');
  @override
  late final GeneratedColumn<String> intention = GeneratedColumn<String>(
      'intention', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _reflectionMeta =
      const VerificationMeta('reflection');
  @override
  late final GeneratedColumn<String> reflection = GeneratedColumn<String>(
      'reflection', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _winsMeta = const VerificationMeta('wins');
  @override
  late final GeneratedColumn<String> wins = GeneratedColumn<String>(
      'wins', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _taskIdsJsonMeta =
      const VerificationMeta('taskIdsJson');
  @override
  late final GeneratedColumn<String> taskIdsJson = GeneratedColumn<String>(
      'task_ids_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _stepMeta = const VerificationMeta('step');
  @override
  late final GeneratedColumn<int> step = GeneratedColumn<int>(
      'step', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _completedAtMeta =
      const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<int> completedAt = GeneratedColumn<int>(
      'completed_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        kind,
        date,
        intention,
        reflection,
        wins,
        taskIdsJson,
        step,
        completedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ritual_logs';
  @override
  VerificationContext validateIntegrity(Insertable<RitualLogRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('intention')) {
      context.handle(_intentionMeta,
          intention.isAcceptableOrUnknown(data['intention']!, _intentionMeta));
    }
    if (data.containsKey('reflection')) {
      context.handle(
          _reflectionMeta,
          reflection.isAcceptableOrUnknown(
              data['reflection']!, _reflectionMeta));
    }
    if (data.containsKey('wins')) {
      context.handle(
          _winsMeta, wins.isAcceptableOrUnknown(data['wins']!, _winsMeta));
    }
    if (data.containsKey('task_ids_json')) {
      context.handle(
          _taskIdsJsonMeta,
          taskIdsJson.isAcceptableOrUnknown(
              data['task_ids_json']!, _taskIdsJsonMeta));
    }
    if (data.containsKey('step')) {
      context.handle(
          _stepMeta, step.isAcceptableOrUnknown(data['step']!, _stepMeta));
    }
    if (data.containsKey('completed_at')) {
      context.handle(
          _completedAtMeta,
          completedAt.isAcceptableOrUnknown(
              data['completed_at']!, _completedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RitualLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RitualLogRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      date: $RitualLogsTable.$converterdate.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!),
      intention: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}intention']),
      reflection: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reflection']),
      wins: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}wins']),
      taskIdsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}task_ids_json']),
      step: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}step'])!,
      completedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}completed_at']),
    );
  }

  @override
  $RitualLogsTable createAlias(String alias) {
    return $RitualLogsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
}

class RitualLogRow extends DataClass implements Insertable<RitualLogRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;

  /// `morning` or `evening`.
  final String kind;
  final LocalDate date;
  final String? intention;
  final String? reflection;
  final String? wins;

  /// JSON list of task ids shown in the ritual (Top 3, unfinished).
  final String? taskIdsJson;

  /// The wizard step the user reached, so a draft resumes where it stopped.
  final int step;

  /// Wall-clock millis the ritual was completed; null while it is a draft.
  final int? completedAt;
  const RitualLogRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.kind,
      required this.date,
      this.intention,
      this.reflection,
      this.wins,
      this.taskIdsJson,
      required this.step,
      this.completedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['kind'] = Variable<String>(kind);
    {
      map['date'] =
          Variable<String>($RitualLogsTable.$converterdate.toSql(date));
    }
    if (!nullToAbsent || intention != null) {
      map['intention'] = Variable<String>(intention);
    }
    if (!nullToAbsent || reflection != null) {
      map['reflection'] = Variable<String>(reflection);
    }
    if (!nullToAbsent || wins != null) {
      map['wins'] = Variable<String>(wins);
    }
    if (!nullToAbsent || taskIdsJson != null) {
      map['task_ids_json'] = Variable<String>(taskIdsJson);
    }
    map['step'] = Variable<int>(step);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<int>(completedAt);
    }
    return map;
  }

  RitualLogsCompanion toCompanion(bool nullToAbsent) {
    return RitualLogsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      kind: Value(kind),
      date: Value(date),
      intention: intention == null && nullToAbsent
          ? const Value.absent()
          : Value(intention),
      reflection: reflection == null && nullToAbsent
          ? const Value.absent()
          : Value(reflection),
      wins: wins == null && nullToAbsent ? const Value.absent() : Value(wins),
      taskIdsJson: taskIdsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(taskIdsJson),
      step: Value(step),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
    );
  }

  factory RitualLogRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RitualLogRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      kind: serializer.fromJson<String>(json['kind']),
      date: serializer.fromJson<LocalDate>(json['date']),
      intention: serializer.fromJson<String?>(json['intention']),
      reflection: serializer.fromJson<String?>(json['reflection']),
      wins: serializer.fromJson<String?>(json['wins']),
      taskIdsJson: serializer.fromJson<String?>(json['taskIdsJson']),
      step: serializer.fromJson<int>(json['step']),
      completedAt: serializer.fromJson<int?>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'kind': serializer.toJson<String>(kind),
      'date': serializer.toJson<LocalDate>(date),
      'intention': serializer.toJson<String?>(intention),
      'reflection': serializer.toJson<String?>(reflection),
      'wins': serializer.toJson<String?>(wins),
      'taskIdsJson': serializer.toJson<String?>(taskIdsJson),
      'step': serializer.toJson<int>(step),
      'completedAt': serializer.toJson<int?>(completedAt),
    };
  }

  RitualLogRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          String? kind,
          LocalDate? date,
          Value<String?> intention = const Value.absent(),
          Value<String?> reflection = const Value.absent(),
          Value<String?> wins = const Value.absent(),
          Value<String?> taskIdsJson = const Value.absent(),
          int? step,
          Value<int?> completedAt = const Value.absent()}) =>
      RitualLogRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        kind: kind ?? this.kind,
        date: date ?? this.date,
        intention: intention.present ? intention.value : this.intention,
        reflection: reflection.present ? reflection.value : this.reflection,
        wins: wins.present ? wins.value : this.wins,
        taskIdsJson: taskIdsJson.present ? taskIdsJson.value : this.taskIdsJson,
        step: step ?? this.step,
        completedAt: completedAt.present ? completedAt.value : this.completedAt,
      );
  RitualLogRow copyWithCompanion(RitualLogsCompanion data) {
    return RitualLogRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      kind: data.kind.present ? data.kind.value : this.kind,
      date: data.date.present ? data.date.value : this.date,
      intention: data.intention.present ? data.intention.value : this.intention,
      reflection:
          data.reflection.present ? data.reflection.value : this.reflection,
      wins: data.wins.present ? data.wins.value : this.wins,
      taskIdsJson:
          data.taskIdsJson.present ? data.taskIdsJson.value : this.taskIdsJson,
      step: data.step.present ? data.step.value : this.step,
      completedAt:
          data.completedAt.present ? data.completedAt.value : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RitualLogRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('kind: $kind, ')
          ..write('date: $date, ')
          ..write('intention: $intention, ')
          ..write('reflection: $reflection, ')
          ..write('wins: $wins, ')
          ..write('taskIdsJson: $taskIdsJson, ')
          ..write('step: $step, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, updatedAt, lastDeviceId, deletedAt,
      kind, date, intention, reflection, wins, taskIdsJson, step, completedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RitualLogRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.kind == this.kind &&
          other.date == this.date &&
          other.intention == this.intention &&
          other.reflection == this.reflection &&
          other.wins == this.wins &&
          other.taskIdsJson == this.taskIdsJson &&
          other.step == this.step &&
          other.completedAt == this.completedAt);
}

class RitualLogsCompanion extends UpdateCompanion<RitualLogRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<String> kind;
  final Value<LocalDate> date;
  final Value<String?> intention;
  final Value<String?> reflection;
  final Value<String?> wins;
  final Value<String?> taskIdsJson;
  final Value<int> step;
  final Value<int?> completedAt;
  final Value<int> rowid;
  const RitualLogsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.kind = const Value.absent(),
    this.date = const Value.absent(),
    this.intention = const Value.absent(),
    this.reflection = const Value.absent(),
    this.wins = const Value.absent(),
    this.taskIdsJson = const Value.absent(),
    this.step = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RitualLogsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required String kind,
    required LocalDate date,
    this.intention = const Value.absent(),
    this.reflection = const Value.absent(),
    this.wins = const Value.absent(),
    this.taskIdsJson = const Value.absent(),
    this.step = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        kind = Value(kind),
        date = Value(date);
  static Insertable<RitualLogRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? kind,
    Expression<String>? date,
    Expression<String>? intention,
    Expression<String>? reflection,
    Expression<String>? wins,
    Expression<String>? taskIdsJson,
    Expression<int>? step,
    Expression<int>? completedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (kind != null) 'kind': kind,
      if (date != null) 'date': date,
      if (intention != null) 'intention': intention,
      if (reflection != null) 'reflection': reflection,
      if (wins != null) 'wins': wins,
      if (taskIdsJson != null) 'task_ids_json': taskIdsJson,
      if (step != null) 'step': step,
      if (completedAt != null) 'completed_at': completedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RitualLogsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<String>? kind,
      Value<LocalDate>? date,
      Value<String?>? intention,
      Value<String?>? reflection,
      Value<String?>? wins,
      Value<String?>? taskIdsJson,
      Value<int>? step,
      Value<int?>? completedAt,
      Value<int>? rowid}) {
    return RitualLogsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      kind: kind ?? this.kind,
      date: date ?? this.date,
      intention: intention ?? this.intention,
      reflection: reflection ?? this.reflection,
      wins: wins ?? this.wins,
      taskIdsJson: taskIdsJson ?? this.taskIdsJson,
      step: step ?? this.step,
      completedAt: completedAt ?? this.completedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (date.present) {
      map['date'] =
          Variable<String>($RitualLogsTable.$converterdate.toSql(date.value));
    }
    if (intention.present) {
      map['intention'] = Variable<String>(intention.value);
    }
    if (reflection.present) {
      map['reflection'] = Variable<String>(reflection.value);
    }
    if (wins.present) {
      map['wins'] = Variable<String>(wins.value);
    }
    if (taskIdsJson.present) {
      map['task_ids_json'] = Variable<String>(taskIdsJson.value);
    }
    if (step.present) {
      map['step'] = Variable<int>(step.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<int>(completedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RitualLogsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('kind: $kind, ')
          ..write('date: $date, ')
          ..write('intention: $intention, ')
          ..write('reflection: $reflection, ')
          ..write('wins: $wins, ')
          ..write('taskIdsJson: $taskIdsJson, ')
          ..write('step: $step, ')
          ..write('completedAt: $completedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WeeklyReviewsTable extends WeeklyReviews
    with TableInfo<$WeeklyReviewsTable, WeeklyReviewRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeeklyReviewsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
      'hlc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _lastDeviceIdMeta =
      const VerificationMeta('lastDeviceId');
  @override
  late final GeneratedColumn<String> lastDeviceId = GeneratedColumn<String>(
      'last_device_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL COLLATE BINARY');
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> weekStart =
      GeneratedColumn<String>('week_start', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LocalDate>($WeeklyReviewsTable.$converterweekStart);
  static const VerificationMeta _reflectionMeta =
      const VerificationMeta('reflection');
  @override
  late final GeneratedColumn<String> reflection = GeneratedColumn<String>(
      'reflection', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _nextPrioritiesJsonMeta =
      const VerificationMeta('nextPrioritiesJson');
  @override
  late final GeneratedColumn<String> nextPrioritiesJson =
      GeneratedColumn<String>('next_priorities_json', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _carriedOverJsonMeta =
      const VerificationMeta('carriedOverJson');
  @override
  late final GeneratedColumn<String> carriedOverJson = GeneratedColumn<String>(
      'carried_over_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _goalsSnapshotJsonMeta =
      const VerificationMeta('goalsSnapshotJson');
  @override
  late final GeneratedColumn<String> goalsSnapshotJson =
      GeneratedColumn<String>('goals_snapshot_json', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _stepMeta = const VerificationMeta('step');
  @override
  late final GeneratedColumn<int> step = GeneratedColumn<int>(
      'step', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _completedAtMeta =
      const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<int> completedAt = GeneratedColumn<int>(
      'completed_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        hlc,
        updatedAt,
        lastDeviceId,
        deletedAt,
        weekStart,
        reflection,
        nextPrioritiesJson,
        carriedOverJson,
        goalsSnapshotJson,
        step,
        completedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'weekly_reviews';
  @override
  VerificationContext validateIntegrity(Insertable<WeeklyReviewRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
          _hlcMeta, hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta));
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_device_id')) {
      context.handle(
          _lastDeviceIdMeta,
          lastDeviceId.isAcceptableOrUnknown(
              data['last_device_id']!, _lastDeviceIdMeta));
    } else if (isInserting) {
      context.missing(_lastDeviceIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('reflection')) {
      context.handle(
          _reflectionMeta,
          reflection.isAcceptableOrUnknown(
              data['reflection']!, _reflectionMeta));
    }
    if (data.containsKey('next_priorities_json')) {
      context.handle(
          _nextPrioritiesJsonMeta,
          nextPrioritiesJson.isAcceptableOrUnknown(
              data['next_priorities_json']!, _nextPrioritiesJsonMeta));
    }
    if (data.containsKey('carried_over_json')) {
      context.handle(
          _carriedOverJsonMeta,
          carriedOverJson.isAcceptableOrUnknown(
              data['carried_over_json']!, _carriedOverJsonMeta));
    }
    if (data.containsKey('goals_snapshot_json')) {
      context.handle(
          _goalsSnapshotJsonMeta,
          goalsSnapshotJson.isAcceptableOrUnknown(
              data['goals_snapshot_json']!, _goalsSnapshotJsonMeta));
    }
    if (data.containsKey('step')) {
      context.handle(
          _stepMeta, step.isAcceptableOrUnknown(data['step']!, _stepMeta));
    }
    if (data.containsKey('completed_at')) {
      context.handle(
          _completedAtMeta,
          completedAt.isAcceptableOrUnknown(
              data['completed_at']!, _completedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WeeklyReviewRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeeklyReviewRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hlc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hlc'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      lastDeviceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_device_id'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
      weekStart: $WeeklyReviewsTable.$converterweekStart.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}week_start'])!),
      reflection: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reflection']),
      nextPrioritiesJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}next_priorities_json']),
      carriedOverJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}carried_over_json']),
      goalsSnapshotJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}goals_snapshot_json']),
      step: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}step'])!,
      completedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}completed_at']),
    );
  }

  @override
  $WeeklyReviewsTable createAlias(String alias) {
    return $WeeklyReviewsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterweekStart =
      const LocalDateConverter();
}

class WeeklyReviewRow extends DataClass implements Insertable<WeeklyReviewRow> {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  final String id;

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  final String hlc;

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  final int updatedAt;

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  final String lastDeviceId;

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  final int? deletedAt;

  /// The Monday the week starts on.
  final LocalDate weekStart;
  final String? reflection;
  final String? nextPrioritiesJson;
  final String? carriedOverJson;
  final String? goalsSnapshotJson;
  final int step;
  final int? completedAt;
  const WeeklyReviewRow(
      {required this.id,
      required this.hlc,
      required this.updatedAt,
      required this.lastDeviceId,
      this.deletedAt,
      required this.weekStart,
      this.reflection,
      this.nextPrioritiesJson,
      this.carriedOverJson,
      this.goalsSnapshotJson,
      required this.step,
      this.completedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['updated_at'] = Variable<int>(updatedAt);
    map['last_device_id'] = Variable<String>(lastDeviceId);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    {
      map['week_start'] = Variable<String>(
          $WeeklyReviewsTable.$converterweekStart.toSql(weekStart));
    }
    if (!nullToAbsent || reflection != null) {
      map['reflection'] = Variable<String>(reflection);
    }
    if (!nullToAbsent || nextPrioritiesJson != null) {
      map['next_priorities_json'] = Variable<String>(nextPrioritiesJson);
    }
    if (!nullToAbsent || carriedOverJson != null) {
      map['carried_over_json'] = Variable<String>(carriedOverJson);
    }
    if (!nullToAbsent || goalsSnapshotJson != null) {
      map['goals_snapshot_json'] = Variable<String>(goalsSnapshotJson);
    }
    map['step'] = Variable<int>(step);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<int>(completedAt);
    }
    return map;
  }

  WeeklyReviewsCompanion toCompanion(bool nullToAbsent) {
    return WeeklyReviewsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      updatedAt: Value(updatedAt),
      lastDeviceId: Value(lastDeviceId),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      weekStart: Value(weekStart),
      reflection: reflection == null && nullToAbsent
          ? const Value.absent()
          : Value(reflection),
      nextPrioritiesJson: nextPrioritiesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(nextPrioritiesJson),
      carriedOverJson: carriedOverJson == null && nullToAbsent
          ? const Value.absent()
          : Value(carriedOverJson),
      goalsSnapshotJson: goalsSnapshotJson == null && nullToAbsent
          ? const Value.absent()
          : Value(goalsSnapshotJson),
      step: Value(step),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
    );
  }

  factory WeeklyReviewRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WeeklyReviewRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastDeviceId: serializer.fromJson<String>(json['lastDeviceId']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      weekStart: serializer.fromJson<LocalDate>(json['weekStart']),
      reflection: serializer.fromJson<String?>(json['reflection']),
      nextPrioritiesJson:
          serializer.fromJson<String?>(json['nextPrioritiesJson']),
      carriedOverJson: serializer.fromJson<String?>(json['carriedOverJson']),
      goalsSnapshotJson:
          serializer.fromJson<String?>(json['goalsSnapshotJson']),
      step: serializer.fromJson<int>(json['step']),
      completedAt: serializer.fromJson<int?>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastDeviceId': serializer.toJson<String>(lastDeviceId),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'weekStart': serializer.toJson<LocalDate>(weekStart),
      'reflection': serializer.toJson<String?>(reflection),
      'nextPrioritiesJson': serializer.toJson<String?>(nextPrioritiesJson),
      'carriedOverJson': serializer.toJson<String?>(carriedOverJson),
      'goalsSnapshotJson': serializer.toJson<String?>(goalsSnapshotJson),
      'step': serializer.toJson<int>(step),
      'completedAt': serializer.toJson<int?>(completedAt),
    };
  }

  WeeklyReviewRow copyWith(
          {String? id,
          String? hlc,
          int? updatedAt,
          String? lastDeviceId,
          Value<int?> deletedAt = const Value.absent(),
          LocalDate? weekStart,
          Value<String?> reflection = const Value.absent(),
          Value<String?> nextPrioritiesJson = const Value.absent(),
          Value<String?> carriedOverJson = const Value.absent(),
          Value<String?> goalsSnapshotJson = const Value.absent(),
          int? step,
          Value<int?> completedAt = const Value.absent()}) =>
      WeeklyReviewRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        updatedAt: updatedAt ?? this.updatedAt,
        lastDeviceId: lastDeviceId ?? this.lastDeviceId,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        weekStart: weekStart ?? this.weekStart,
        reflection: reflection.present ? reflection.value : this.reflection,
        nextPrioritiesJson: nextPrioritiesJson.present
            ? nextPrioritiesJson.value
            : this.nextPrioritiesJson,
        carriedOverJson: carriedOverJson.present
            ? carriedOverJson.value
            : this.carriedOverJson,
        goalsSnapshotJson: goalsSnapshotJson.present
            ? goalsSnapshotJson.value
            : this.goalsSnapshotJson,
        step: step ?? this.step,
        completedAt: completedAt.present ? completedAt.value : this.completedAt,
      );
  WeeklyReviewRow copyWithCompanion(WeeklyReviewsCompanion data) {
    return WeeklyReviewRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastDeviceId: data.lastDeviceId.present
          ? data.lastDeviceId.value
          : this.lastDeviceId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      weekStart: data.weekStart.present ? data.weekStart.value : this.weekStart,
      reflection:
          data.reflection.present ? data.reflection.value : this.reflection,
      nextPrioritiesJson: data.nextPrioritiesJson.present
          ? data.nextPrioritiesJson.value
          : this.nextPrioritiesJson,
      carriedOverJson: data.carriedOverJson.present
          ? data.carriedOverJson.value
          : this.carriedOverJson,
      goalsSnapshotJson: data.goalsSnapshotJson.present
          ? data.goalsSnapshotJson.value
          : this.goalsSnapshotJson,
      step: data.step.present ? data.step.value : this.step,
      completedAt:
          data.completedAt.present ? data.completedAt.value : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WeeklyReviewRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('weekStart: $weekStart, ')
          ..write('reflection: $reflection, ')
          ..write('nextPrioritiesJson: $nextPrioritiesJson, ')
          ..write('carriedOverJson: $carriedOverJson, ')
          ..write('goalsSnapshotJson: $goalsSnapshotJson, ')
          ..write('step: $step, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      hlc,
      updatedAt,
      lastDeviceId,
      deletedAt,
      weekStart,
      reflection,
      nextPrioritiesJson,
      carriedOverJson,
      goalsSnapshotJson,
      step,
      completedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WeeklyReviewRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.updatedAt == this.updatedAt &&
          other.lastDeviceId == this.lastDeviceId &&
          other.deletedAt == this.deletedAt &&
          other.weekStart == this.weekStart &&
          other.reflection == this.reflection &&
          other.nextPrioritiesJson == this.nextPrioritiesJson &&
          other.carriedOverJson == this.carriedOverJson &&
          other.goalsSnapshotJson == this.goalsSnapshotJson &&
          other.step == this.step &&
          other.completedAt == this.completedAt);
}

class WeeklyReviewsCompanion extends UpdateCompanion<WeeklyReviewRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<int> updatedAt;
  final Value<String> lastDeviceId;
  final Value<int?> deletedAt;
  final Value<LocalDate> weekStart;
  final Value<String?> reflection;
  final Value<String?> nextPrioritiesJson;
  final Value<String?> carriedOverJson;
  final Value<String?> goalsSnapshotJson;
  final Value<int> step;
  final Value<int?> completedAt;
  final Value<int> rowid;
  const WeeklyReviewsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastDeviceId = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.weekStart = const Value.absent(),
    this.reflection = const Value.absent(),
    this.nextPrioritiesJson = const Value.absent(),
    this.carriedOverJson = const Value.absent(),
    this.goalsSnapshotJson = const Value.absent(),
    this.step = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WeeklyReviewsCompanion.insert({
    required String id,
    required String hlc,
    required int updatedAt,
    required String lastDeviceId,
    this.deletedAt = const Value.absent(),
    required LocalDate weekStart,
    this.reflection = const Value.absent(),
    this.nextPrioritiesJson = const Value.absent(),
    this.carriedOverJson = const Value.absent(),
    this.goalsSnapshotJson = const Value.absent(),
    this.step = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        hlc = Value(hlc),
        updatedAt = Value(updatedAt),
        lastDeviceId = Value(lastDeviceId),
        weekStart = Value(weekStart);
  static Insertable<WeeklyReviewRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<int>? updatedAt,
    Expression<String>? lastDeviceId,
    Expression<int>? deletedAt,
    Expression<String>? weekStart,
    Expression<String>? reflection,
    Expression<String>? nextPrioritiesJson,
    Expression<String>? carriedOverJson,
    Expression<String>? goalsSnapshotJson,
    Expression<int>? step,
    Expression<int>? completedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastDeviceId != null) 'last_device_id': lastDeviceId,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (weekStart != null) 'week_start': weekStart,
      if (reflection != null) 'reflection': reflection,
      if (nextPrioritiesJson != null)
        'next_priorities_json': nextPrioritiesJson,
      if (carriedOverJson != null) 'carried_over_json': carriedOverJson,
      if (goalsSnapshotJson != null) 'goals_snapshot_json': goalsSnapshotJson,
      if (step != null) 'step': step,
      if (completedAt != null) 'completed_at': completedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WeeklyReviewsCompanion copyWith(
      {Value<String>? id,
      Value<String>? hlc,
      Value<int>? updatedAt,
      Value<String>? lastDeviceId,
      Value<int?>? deletedAt,
      Value<LocalDate>? weekStart,
      Value<String?>? reflection,
      Value<String?>? nextPrioritiesJson,
      Value<String?>? carriedOverJson,
      Value<String?>? goalsSnapshotJson,
      Value<int>? step,
      Value<int?>? completedAt,
      Value<int>? rowid}) {
    return WeeklyReviewsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      updatedAt: updatedAt ?? this.updatedAt,
      lastDeviceId: lastDeviceId ?? this.lastDeviceId,
      deletedAt: deletedAt ?? this.deletedAt,
      weekStart: weekStart ?? this.weekStart,
      reflection: reflection ?? this.reflection,
      nextPrioritiesJson: nextPrioritiesJson ?? this.nextPrioritiesJson,
      carriedOverJson: carriedOverJson ?? this.carriedOverJson,
      goalsSnapshotJson: goalsSnapshotJson ?? this.goalsSnapshotJson,
      step: step ?? this.step,
      completedAt: completedAt ?? this.completedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastDeviceId.present) {
      map['last_device_id'] = Variable<String>(lastDeviceId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (weekStart.present) {
      map['week_start'] = Variable<String>(
          $WeeklyReviewsTable.$converterweekStart.toSql(weekStart.value));
    }
    if (reflection.present) {
      map['reflection'] = Variable<String>(reflection.value);
    }
    if (nextPrioritiesJson.present) {
      map['next_priorities_json'] = Variable<String>(nextPrioritiesJson.value);
    }
    if (carriedOverJson.present) {
      map['carried_over_json'] = Variable<String>(carriedOverJson.value);
    }
    if (goalsSnapshotJson.present) {
      map['goals_snapshot_json'] = Variable<String>(goalsSnapshotJson.value);
    }
    if (step.present) {
      map['step'] = Variable<int>(step.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<int>(completedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeeklyReviewsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastDeviceId: $lastDeviceId, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('weekStart: $weekStart, ')
          ..write('reflection: $reflection, ')
          ..write('nextPrioritiesJson: $nextPrioritiesJson, ')
          ..write('carriedOverJson: $carriedOverJson, ')
          ..write('goalsSnapshotJson: $goalsSnapshotJson, ')
          ..write('step: $step, ')
          ..write('completedAt: $completedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$TaskFlowDatabase extends GeneratedDatabase {
  _$TaskFlowDatabase(QueryExecutor e) : super(e);
  late final $DeviceTable device = $DeviceTable(this);
  late final $DevicePreferencesTable devicePreferences =
      $DevicePreferencesTable(this);
  late final $AreasTable areas = $AreasTable(this);
  late final $ProjectsTable projects = $ProjectsTable(this);
  late final $TasksTable tasks = $TasksTable(this);
  late final $SubtasksTable subtasks = $SubtasksTable(this);
  late final $TagsTable tags = $TagsTable(this);
  late final $TaskTagsTable taskTags = $TaskTagsTable(this);
  late final $HabitsTable habits = $HabitsTable(this);
  late final $HabitCompletionsTable habitCompletions =
      $HabitCompletionsTable(this);
  late final $HabitSkipsTable habitSkips = $HabitSkipsTable(this);
  late final $RecurrenceRulesTable recurrenceRules =
      $RecurrenceRulesTable(this);
  late final $RecurrenceOverridesTable recurrenceOverrides =
      $RecurrenceOverridesTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $FinanceCategoriesTable financeCategories =
      $FinanceCategoriesTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $TransfersTable transfers = $TransfersTable(this);
  late final $ImportRunsTable importRuns = $ImportRunsTable(this);
  late final $ImportRecordsTable importRecords = $ImportRecordsTable(this);
  late final $RemindersTable reminders = $RemindersTable(this);
  late final $ReminderRegistrationsTable reminderRegistrations =
      $ReminderRegistrationsTable(this);
  late final $SyncFieldClocksTable syncFieldClocks =
      $SyncFieldClocksTable(this);
  late final $SyncOutboxEntriesTable syncOutboxEntries =
      $SyncOutboxEntriesTable(this);
  late final $SyncApplyStatesTable syncApplyStates =
      $SyncApplyStatesTable(this);
  late final $SyncStateEntriesTable syncStateEntries =
      $SyncStateEntriesTable(this);
  late final $SyncPeersTable syncPeers = $SyncPeersTable(this);
  late final $SyncConflictsTable syncConflicts = $SyncConflictsTable(this);
  late final $SyncParkedRowsTable syncParkedRows = $SyncParkedRowsTable(this);
  late final $FocusSessionsTable focusSessions = $FocusSessionsTable(this);
  late final $EnergyZonesTable energyZones = $EnergyZonesTable(this);
  late final $FocusTimerStatesTable focusTimerStates =
      $FocusTimerStatesTable(this);
  late final $HabitChallengesTable habitChallenges =
      $HabitChallengesTable(this);
  late final $RoutineItemsTable routineItems = $RoutineItemsTable(this);
  late final $RoutineLogsTable routineLogs = $RoutineLogsTable(this);
  late final $MoodLogsTable moodLogs = $MoodLogsTable(this);
  late final $SleepLogsTable sleepLogs = $SleepLogsTable(this);
  late final $GratitudeEntriesTable gratitudeEntries =
      $GratitudeEntriesTable(this);
  late final $WellnessDaysTable wellnessDays = $WellnessDaysTable(this);
  late final $GoalsTable goals = $GoalsTable(this);
  late final $KeyResultsTable keyResults = $KeyResultsTable(this);
  late final $GoalLinksTable goalLinks = $GoalLinksTable(this);
  late final $MilestonesTable milestones = $MilestonesTable(this);
  late final $RitualLogsTable ritualLogs = $RitualLogsTable(this);
  late final $WeeklyReviewsTable weeklyReviews = $WeeklyReviewsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        device,
        devicePreferences,
        areas,
        projects,
        tasks,
        subtasks,
        tags,
        taskTags,
        habits,
        habitCompletions,
        habitSkips,
        recurrenceRules,
        recurrenceOverrides,
        accounts,
        financeCategories,
        transactions,
        transfers,
        importRuns,
        importRecords,
        reminders,
        reminderRegistrations,
        syncFieldClocks,
        syncOutboxEntries,
        syncApplyStates,
        syncStateEntries,
        syncPeers,
        syncConflicts,
        syncParkedRows,
        focusSessions,
        energyZones,
        focusTimerStates,
        habitChallenges,
        routineItems,
        routineLogs,
        moodLogs,
        sleepLogs,
        gratitudeEntries,
        wellnessDays,
        goals,
        keyResults,
        goalLinks,
        milestones,
        ritualLogs,
        weeklyReviews
      ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('device',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('device_preferences', kind: UpdateKind.delete),
            ],
          ),
        ],
      );
}
