// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $UsersTable extends Users with TableInfo<$UsersTable, User> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 2, maxTextLength: 80),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
      'role', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _pinHashMeta =
      const VerificationMeta('pinHash');
  @override
  late final GeneratedColumn<String> pinHash = GeneratedColumn<String>(
      'pin_hash', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, role, pinHash, isActive, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'users';
  @override
  VerificationContext validateIntegrity(Insertable<User> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
          _roleMeta, role.isAcceptableOrUnknown(data['role']!, _roleMeta));
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('pin_hash')) {
      context.handle(_pinHashMeta,
          pinHash.isAcceptableOrUnknown(data['pin_hash']!, _pinHashMeta));
    } else if (isInserting) {
      context.missing(_pinHashMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  User map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return User(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      role: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}role'])!,
      pinHash: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}pin_hash'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $UsersTable createAlias(String alias) {
    return $UsersTable(attachedDatabase, alias);
  }
}

class User extends DataClass implements Insertable<User> {
  final int id;
  final String name;
  final String role;
  final String pinHash;
  final bool isActive;
  final DateTime createdAt;
  const User(
      {required this.id,
      required this.name,
      required this.role,
      required this.pinHash,
      required this.isActive,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['role'] = Variable<String>(role);
    map['pin_hash'] = Variable<String>(pinHash);
    map['is_active'] = Variable<bool>(isActive);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  UsersCompanion toCompanion(bool nullToAbsent) {
    return UsersCompanion(
      id: Value(id),
      name: Value(name),
      role: Value(role),
      pinHash: Value(pinHash),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
    );
  }

  factory User.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return User(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      role: serializer.fromJson<String>(json['role']),
      pinHash: serializer.fromJson<String>(json['pinHash']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'role': serializer.toJson<String>(role),
      'pinHash': serializer.toJson<String>(pinHash),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  User copyWith(
          {int? id,
          String? name,
          String? role,
          String? pinHash,
          bool? isActive,
          DateTime? createdAt}) =>
      User(
        id: id ?? this.id,
        name: name ?? this.name,
        role: role ?? this.role,
        pinHash: pinHash ?? this.pinHash,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt ?? this.createdAt,
      );
  User copyWithCompanion(UsersCompanion data) {
    return User(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      role: data.role.present ? data.role.value : this.role,
      pinHash: data.pinHash.present ? data.pinHash.value : this.pinHash,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('User(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('role: $role, ')
          ..write('pinHash: $pinHash, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, role, pinHash, isActive, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is User &&
          other.id == this.id &&
          other.name == this.name &&
          other.role == this.role &&
          other.pinHash == this.pinHash &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt);
}

class UsersCompanion extends UpdateCompanion<User> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> role;
  final Value<String> pinHash;
  final Value<bool> isActive;
  final Value<DateTime> createdAt;
  const UsersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.role = const Value.absent(),
    this.pinHash = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  UsersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String role,
    required String pinHash,
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : name = Value(name),
        role = Value(role),
        pinHash = Value(pinHash);
  static Insertable<User> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? role,
    Expression<String>? pinHash,
    Expression<bool>? isActive,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (role != null) 'role': role,
      if (pinHash != null) 'pin_hash': pinHash,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  UsersCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<String>? role,
      Value<String>? pinHash,
      Value<bool>? isActive,
      Value<DateTime>? createdAt}) {
    return UsersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      pinHash: pinHash ?? this.pinHash,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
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
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (pinHash.present) {
      map['pin_hash'] = Variable<String>(pinHash.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('role: $role, ')
          ..write('pinHash: $pinHash, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ServiceOrdersTable extends ServiceOrders
    with TableInfo<$ServiceOrdersTable, ServiceOrder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServiceOrdersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _syncUuidMeta =
      const VerificationMeta('syncUuid');
  @override
  late final GeneratedColumn<String> syncUuid = GeneratedColumn<String>(
      'sync_uuid', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 4, maxTextLength: 80),
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _serviceCodeMeta =
      const VerificationMeta('serviceCode');
  @override
  late final GeneratedColumn<String> serviceCode = GeneratedColumn<String>(
      'service_code', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 3, maxTextLength: 40),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _customerNameMeta =
      const VerificationMeta('customerName');
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
      'customer_name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _customerPhoneMeta =
      const VerificationMeta('customerPhone');
  @override
  late final GeneratedColumn<String> customerPhone = GeneratedColumn<String>(
      'customer_phone', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _deviceTypeMeta =
      const VerificationMeta('deviceType');
  @override
  late final GeneratedColumn<String> deviceType = GeneratedColumn<String>(
      'device_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _brandModelMeta =
      const VerificationMeta('brandModel');
  @override
  late final GeneratedColumn<String> brandModel = GeneratedColumn<String>(
      'brand_model', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 160),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _serialNumberMeta =
      const VerificationMeta('serialNumber');
  @override
  late final GeneratedColumn<String> serialNumber = GeneratedColumn<String>(
      'serial_number', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _accessoriesMeta =
      const VerificationMeta('accessories');
  @override
  late final GeneratedColumn<String> accessories = GeneratedColumn<String>(
      'accessories', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _physicalConditionMeta =
      const VerificationMeta('physicalCondition');
  @override
  late final GeneratedColumn<String> physicalCondition =
      GeneratedColumn<String>('physical_condition', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultValue: const Constant(''));
  static const VerificationMeta _complaintMeta =
      const VerificationMeta('complaint');
  @override
  late final GeneratedColumn<String> complaint = GeneratedColumn<String>(
      'complaint', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _diagnosisMeta =
      const VerificationMeta('diagnosis');
  @override
  late final GeneratedColumn<String> diagnosis = GeneratedColumn<String>(
      'diagnosis', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _repairActionMeta =
      const VerificationMeta('repairAction');
  @override
  late final GeneratedColumn<String> repairAction = GeneratedColumn<String>(
      'repair_action', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('diterima'));
  static const VerificationMeta _cancelReasonMeta =
      const VerificationMeta('cancelReason');
  @override
  late final GeneratedColumn<String> cancelReason = GeneratedColumn<String>(
      'cancel_reason', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _cancelNoteMeta =
      const VerificationMeta('cancelNote');
  @override
  late final GeneratedColumn<String> cancelNote = GeneratedColumn<String>(
      'cancel_note', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _estimatedCostMeta =
      const VerificationMeta('estimatedCost');
  @override
  late final GeneratedColumn<int> estimatedCost = GeneratedColumn<int>(
      'estimated_cost', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _finalCostMeta =
      const VerificationMeta('finalCost');
  @override
  late final GeneratedColumn<int> finalCost = GeneratedColumn<int>(
      'final_cost', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _internalCostMeta =
      const VerificationMeta('internalCost');
  @override
  late final GeneratedColumn<int> internalCost = GeneratedColumn<int>(
      'internal_cost', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _paymentMethodMeta =
      const VerificationMeta('paymentMethod');
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
      'payment_method', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _technicianNameMeta =
      const VerificationMeta('technicianName');
  @override
  late final GeneratedColumn<String> technicianName = GeneratedColumn<String>(
      'technician_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _receivedByNameMeta =
      const VerificationMeta('receivedByName');
  @override
  late final GeneratedColumn<String> receivedByName = GeneratedColumn<String>(
      'received_by_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _pickedUpByMeta =
      const VerificationMeta('pickedUpBy');
  @override
  late final GeneratedColumn<String> pickedUpBy = GeneratedColumn<String>(
      'picked_up_by', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _receivedAtMeta =
      const VerificationMeta('receivedAt');
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
      'received_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _checkStartedAtMeta =
      const VerificationMeta('checkStartedAt');
  @override
  late final GeneratedColumn<DateTime> checkStartedAt =
      GeneratedColumn<DateTime>('check_started_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _checkAlarmAtMeta =
      const VerificationMeta('checkAlarmAt');
  @override
  late final GeneratedColumn<DateTime> checkAlarmAt = GeneratedColumn<DateTime>(
      'check_alarm_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _checkFollowupAtMeta =
      const VerificationMeta('checkFollowupAt');
  @override
  late final GeneratedColumn<DateTime> checkFollowupAt =
      GeneratedColumn<DateTime>('check_followup_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _workStartedAtMeta =
      const VerificationMeta('workStartedAt');
  @override
  late final GeneratedColumn<DateTime> workStartedAt =
      GeneratedColumn<DateTime>('work_started_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _workDeadlineAtMeta =
      const VerificationMeta('workDeadlineAt');
  @override
  late final GeneratedColumn<DateTime> workDeadlineAt =
      GeneratedColumn<DateTime>('work_deadline_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _completedAtMeta =
      const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
      'completed_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _pickupDeadlineAtMeta =
      const VerificationMeta('pickupDeadlineAt');
  @override
  late final GeneratedColumn<DateTime> pickupDeadlineAt =
      GeneratedColumn<DateTime>('pickup_deadline_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _pickedUpAtMeta =
      const VerificationMeta('pickedUpAt');
  @override
  late final GeneratedColumn<DateTime> pickedUpAt = GeneratedColumn<DateTime>(
      'picked_up_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _cancelledAtMeta =
      const VerificationMeta('cancelledAt');
  @override
  late final GeneratedColumn<DateTime> cancelledAt = GeneratedColumn<DateTime>(
      'cancelled_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        syncUuid,
        serviceCode,
        customerName,
        customerPhone,
        deviceType,
        brandModel,
        serialNumber,
        accessories,
        physicalCondition,
        complaint,
        diagnosis,
        repairAction,
        status,
        cancelReason,
        cancelNote,
        estimatedCost,
        finalCost,
        internalCost,
        paymentMethod,
        technicianName,
        receivedByName,
        pickedUpBy,
        notes,
        receivedAt,
        checkStartedAt,
        checkAlarmAt,
        checkFollowupAt,
        workStartedAt,
        workDeadlineAt,
        completedAt,
        pickupDeadlineAt,
        pickedUpAt,
        cancelledAt,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'service_orders';
  @override
  VerificationContext validateIntegrity(Insertable<ServiceOrder> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sync_uuid')) {
      context.handle(_syncUuidMeta,
          syncUuid.isAcceptableOrUnknown(data['sync_uuid']!, _syncUuidMeta));
    } else if (isInserting) {
      context.missing(_syncUuidMeta);
    }
    if (data.containsKey('service_code')) {
      context.handle(
          _serviceCodeMeta,
          serviceCode.isAcceptableOrUnknown(
              data['service_code']!, _serviceCodeMeta));
    } else if (isInserting) {
      context.missing(_serviceCodeMeta);
    }
    if (data.containsKey('customer_name')) {
      context.handle(
          _customerNameMeta,
          customerName.isAcceptableOrUnknown(
              data['customer_name']!, _customerNameMeta));
    } else if (isInserting) {
      context.missing(_customerNameMeta);
    }
    if (data.containsKey('customer_phone')) {
      context.handle(
          _customerPhoneMeta,
          customerPhone.isAcceptableOrUnknown(
              data['customer_phone']!, _customerPhoneMeta));
    }
    if (data.containsKey('device_type')) {
      context.handle(
          _deviceTypeMeta,
          deviceType.isAcceptableOrUnknown(
              data['device_type']!, _deviceTypeMeta));
    } else if (isInserting) {
      context.missing(_deviceTypeMeta);
    }
    if (data.containsKey('brand_model')) {
      context.handle(
          _brandModelMeta,
          brandModel.isAcceptableOrUnknown(
              data['brand_model']!, _brandModelMeta));
    } else if (isInserting) {
      context.missing(_brandModelMeta);
    }
    if (data.containsKey('serial_number')) {
      context.handle(
          _serialNumberMeta,
          serialNumber.isAcceptableOrUnknown(
              data['serial_number']!, _serialNumberMeta));
    }
    if (data.containsKey('accessories')) {
      context.handle(
          _accessoriesMeta,
          accessories.isAcceptableOrUnknown(
              data['accessories']!, _accessoriesMeta));
    }
    if (data.containsKey('physical_condition')) {
      context.handle(
          _physicalConditionMeta,
          physicalCondition.isAcceptableOrUnknown(
              data['physical_condition']!, _physicalConditionMeta));
    }
    if (data.containsKey('complaint')) {
      context.handle(_complaintMeta,
          complaint.isAcceptableOrUnknown(data['complaint']!, _complaintMeta));
    } else if (isInserting) {
      context.missing(_complaintMeta);
    }
    if (data.containsKey('diagnosis')) {
      context.handle(_diagnosisMeta,
          diagnosis.isAcceptableOrUnknown(data['diagnosis']!, _diagnosisMeta));
    }
    if (data.containsKey('repair_action')) {
      context.handle(
          _repairActionMeta,
          repairAction.isAcceptableOrUnknown(
              data['repair_action']!, _repairActionMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('cancel_reason')) {
      context.handle(
          _cancelReasonMeta,
          cancelReason.isAcceptableOrUnknown(
              data['cancel_reason']!, _cancelReasonMeta));
    }
    if (data.containsKey('cancel_note')) {
      context.handle(
          _cancelNoteMeta,
          cancelNote.isAcceptableOrUnknown(
              data['cancel_note']!, _cancelNoteMeta));
    }
    if (data.containsKey('estimated_cost')) {
      context.handle(
          _estimatedCostMeta,
          estimatedCost.isAcceptableOrUnknown(
              data['estimated_cost']!, _estimatedCostMeta));
    }
    if (data.containsKey('final_cost')) {
      context.handle(_finalCostMeta,
          finalCost.isAcceptableOrUnknown(data['final_cost']!, _finalCostMeta));
    }
    if (data.containsKey('internal_cost')) {
      context.handle(
          _internalCostMeta,
          internalCost.isAcceptableOrUnknown(
              data['internal_cost']!, _internalCostMeta));
    }
    if (data.containsKey('payment_method')) {
      context.handle(
          _paymentMethodMeta,
          paymentMethod.isAcceptableOrUnknown(
              data['payment_method']!, _paymentMethodMeta));
    }
    if (data.containsKey('technician_name')) {
      context.handle(
          _technicianNameMeta,
          technicianName.isAcceptableOrUnknown(
              data['technician_name']!, _technicianNameMeta));
    }
    if (data.containsKey('received_by_name')) {
      context.handle(
          _receivedByNameMeta,
          receivedByName.isAcceptableOrUnknown(
              data['received_by_name']!, _receivedByNameMeta));
    }
    if (data.containsKey('picked_up_by')) {
      context.handle(
          _pickedUpByMeta,
          pickedUpBy.isAcceptableOrUnknown(
              data['picked_up_by']!, _pickedUpByMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('received_at')) {
      context.handle(
          _receivedAtMeta,
          receivedAt.isAcceptableOrUnknown(
              data['received_at']!, _receivedAtMeta));
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('check_started_at')) {
      context.handle(
          _checkStartedAtMeta,
          checkStartedAt.isAcceptableOrUnknown(
              data['check_started_at']!, _checkStartedAtMeta));
    }
    if (data.containsKey('check_alarm_at')) {
      context.handle(
          _checkAlarmAtMeta,
          checkAlarmAt.isAcceptableOrUnknown(
              data['check_alarm_at']!, _checkAlarmAtMeta));
    }
    if (data.containsKey('check_followup_at')) {
      context.handle(
          _checkFollowupAtMeta,
          checkFollowupAt.isAcceptableOrUnknown(
              data['check_followup_at']!, _checkFollowupAtMeta));
    }
    if (data.containsKey('work_started_at')) {
      context.handle(
          _workStartedAtMeta,
          workStartedAt.isAcceptableOrUnknown(
              data['work_started_at']!, _workStartedAtMeta));
    }
    if (data.containsKey('work_deadline_at')) {
      context.handle(
          _workDeadlineAtMeta,
          workDeadlineAt.isAcceptableOrUnknown(
              data['work_deadline_at']!, _workDeadlineAtMeta));
    }
    if (data.containsKey('completed_at')) {
      context.handle(
          _completedAtMeta,
          completedAt.isAcceptableOrUnknown(
              data['completed_at']!, _completedAtMeta));
    }
    if (data.containsKey('pickup_deadline_at')) {
      context.handle(
          _pickupDeadlineAtMeta,
          pickupDeadlineAt.isAcceptableOrUnknown(
              data['pickup_deadline_at']!, _pickupDeadlineAtMeta));
    }
    if (data.containsKey('picked_up_at')) {
      context.handle(
          _pickedUpAtMeta,
          pickedUpAt.isAcceptableOrUnknown(
              data['picked_up_at']!, _pickedUpAtMeta));
    }
    if (data.containsKey('cancelled_at')) {
      context.handle(
          _cancelledAtMeta,
          cancelledAt.isAcceptableOrUnknown(
              data['cancelled_at']!, _cancelledAtMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ServiceOrder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServiceOrder(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      syncUuid: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_uuid'])!,
      serviceCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}service_code'])!,
      customerName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}customer_name'])!,
      customerPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}customer_phone'])!,
      deviceType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}device_type'])!,
      brandModel: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}brand_model'])!,
      serialNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}serial_number'])!,
      accessories: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}accessories'])!,
      physicalCondition: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}physical_condition'])!,
      complaint: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}complaint'])!,
      diagnosis: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}diagnosis'])!,
      repairAction: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}repair_action'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      cancelReason: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cancel_reason'])!,
      cancelNote: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cancel_note'])!,
      estimatedCost: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}estimated_cost'])!,
      finalCost: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}final_cost'])!,
      internalCost: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}internal_cost'])!,
      paymentMethod: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payment_method'])!,
      technicianName: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}technician_name'])!,
      receivedByName: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}received_by_name'])!,
      pickedUpBy: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}picked_up_by'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      receivedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}received_at'])!,
      checkStartedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}check_started_at']),
      checkAlarmAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}check_alarm_at']),
      checkFollowupAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}check_followup_at']),
      workStartedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}work_started_at']),
      workDeadlineAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}work_deadline_at']),
      completedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}completed_at']),
      pickupDeadlineAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}pickup_deadline_at']),
      pickedUpAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}picked_up_at']),
      cancelledAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}cancelled_at']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ServiceOrdersTable createAlias(String alias) {
    return $ServiceOrdersTable(attachedDatabase, alias);
  }
}

class ServiceOrder extends DataClass implements Insertable<ServiceOrder> {
  final int id;
  final String syncUuid;
  final String serviceCode;
  final String customerName;
  final String customerPhone;
  final String deviceType;
  final String brandModel;
  final String serialNumber;
  final String accessories;
  final String physicalCondition;
  final String complaint;
  final String diagnosis;
  final String repairAction;
  final String status;
  final String cancelReason;
  final String cancelNote;
  final int estimatedCost;
  final int finalCost;
  final int internalCost;
  final String paymentMethod;
  final String technicianName;
  final String receivedByName;
  final String pickedUpBy;
  final String notes;
  final DateTime receivedAt;
  final DateTime? checkStartedAt;
  final DateTime? checkAlarmAt;
  final DateTime? checkFollowupAt;
  final DateTime? workStartedAt;
  final DateTime? workDeadlineAt;
  final DateTime? completedAt;
  final DateTime? pickupDeadlineAt;
  final DateTime? pickedUpAt;
  final DateTime? cancelledAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ServiceOrder(
      {required this.id,
      required this.syncUuid,
      required this.serviceCode,
      required this.customerName,
      required this.customerPhone,
      required this.deviceType,
      required this.brandModel,
      required this.serialNumber,
      required this.accessories,
      required this.physicalCondition,
      required this.complaint,
      required this.diagnosis,
      required this.repairAction,
      required this.status,
      required this.cancelReason,
      required this.cancelNote,
      required this.estimatedCost,
      required this.finalCost,
      required this.internalCost,
      required this.paymentMethod,
      required this.technicianName,
      required this.receivedByName,
      required this.pickedUpBy,
      required this.notes,
      required this.receivedAt,
      this.checkStartedAt,
      this.checkAlarmAt,
      this.checkFollowupAt,
      this.workStartedAt,
      this.workDeadlineAt,
      this.completedAt,
      this.pickupDeadlineAt,
      this.pickedUpAt,
      this.cancelledAt,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sync_uuid'] = Variable<String>(syncUuid);
    map['service_code'] = Variable<String>(serviceCode);
    map['customer_name'] = Variable<String>(customerName);
    map['customer_phone'] = Variable<String>(customerPhone);
    map['device_type'] = Variable<String>(deviceType);
    map['brand_model'] = Variable<String>(brandModel);
    map['serial_number'] = Variable<String>(serialNumber);
    map['accessories'] = Variable<String>(accessories);
    map['physical_condition'] = Variable<String>(physicalCondition);
    map['complaint'] = Variable<String>(complaint);
    map['diagnosis'] = Variable<String>(diagnosis);
    map['repair_action'] = Variable<String>(repairAction);
    map['status'] = Variable<String>(status);
    map['cancel_reason'] = Variable<String>(cancelReason);
    map['cancel_note'] = Variable<String>(cancelNote);
    map['estimated_cost'] = Variable<int>(estimatedCost);
    map['final_cost'] = Variable<int>(finalCost);
    map['internal_cost'] = Variable<int>(internalCost);
    map['payment_method'] = Variable<String>(paymentMethod);
    map['technician_name'] = Variable<String>(technicianName);
    map['received_by_name'] = Variable<String>(receivedByName);
    map['picked_up_by'] = Variable<String>(pickedUpBy);
    map['notes'] = Variable<String>(notes);
    map['received_at'] = Variable<DateTime>(receivedAt);
    if (!nullToAbsent || checkStartedAt != null) {
      map['check_started_at'] = Variable<DateTime>(checkStartedAt);
    }
    if (!nullToAbsent || checkAlarmAt != null) {
      map['check_alarm_at'] = Variable<DateTime>(checkAlarmAt);
    }
    if (!nullToAbsent || checkFollowupAt != null) {
      map['check_followup_at'] = Variable<DateTime>(checkFollowupAt);
    }
    if (!nullToAbsent || workStartedAt != null) {
      map['work_started_at'] = Variable<DateTime>(workStartedAt);
    }
    if (!nullToAbsent || workDeadlineAt != null) {
      map['work_deadline_at'] = Variable<DateTime>(workDeadlineAt);
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    if (!nullToAbsent || pickupDeadlineAt != null) {
      map['pickup_deadline_at'] = Variable<DateTime>(pickupDeadlineAt);
    }
    if (!nullToAbsent || pickedUpAt != null) {
      map['picked_up_at'] = Variable<DateTime>(pickedUpAt);
    }
    if (!nullToAbsent || cancelledAt != null) {
      map['cancelled_at'] = Variable<DateTime>(cancelledAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ServiceOrdersCompanion toCompanion(bool nullToAbsent) {
    return ServiceOrdersCompanion(
      id: Value(id),
      syncUuid: Value(syncUuid),
      serviceCode: Value(serviceCode),
      customerName: Value(customerName),
      customerPhone: Value(customerPhone),
      deviceType: Value(deviceType),
      brandModel: Value(brandModel),
      serialNumber: Value(serialNumber),
      accessories: Value(accessories),
      physicalCondition: Value(physicalCondition),
      complaint: Value(complaint),
      diagnosis: Value(diagnosis),
      repairAction: Value(repairAction),
      status: Value(status),
      cancelReason: Value(cancelReason),
      cancelNote: Value(cancelNote),
      estimatedCost: Value(estimatedCost),
      finalCost: Value(finalCost),
      internalCost: Value(internalCost),
      paymentMethod: Value(paymentMethod),
      technicianName: Value(technicianName),
      receivedByName: Value(receivedByName),
      pickedUpBy: Value(pickedUpBy),
      notes: Value(notes),
      receivedAt: Value(receivedAt),
      checkStartedAt: checkStartedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkStartedAt),
      checkAlarmAt: checkAlarmAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkAlarmAt),
      checkFollowupAt: checkFollowupAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkFollowupAt),
      workStartedAt: workStartedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(workStartedAt),
      workDeadlineAt: workDeadlineAt == null && nullToAbsent
          ? const Value.absent()
          : Value(workDeadlineAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      pickupDeadlineAt: pickupDeadlineAt == null && nullToAbsent
          ? const Value.absent()
          : Value(pickupDeadlineAt),
      pickedUpAt: pickedUpAt == null && nullToAbsent
          ? const Value.absent()
          : Value(pickedUpAt),
      cancelledAt: cancelledAt == null && nullToAbsent
          ? const Value.absent()
          : Value(cancelledAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ServiceOrder.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServiceOrder(
      id: serializer.fromJson<int>(json['id']),
      syncUuid: serializer.fromJson<String>(json['syncUuid']),
      serviceCode: serializer.fromJson<String>(json['serviceCode']),
      customerName: serializer.fromJson<String>(json['customerName']),
      customerPhone: serializer.fromJson<String>(json['customerPhone']),
      deviceType: serializer.fromJson<String>(json['deviceType']),
      brandModel: serializer.fromJson<String>(json['brandModel']),
      serialNumber: serializer.fromJson<String>(json['serialNumber']),
      accessories: serializer.fromJson<String>(json['accessories']),
      physicalCondition: serializer.fromJson<String>(json['physicalCondition']),
      complaint: serializer.fromJson<String>(json['complaint']),
      diagnosis: serializer.fromJson<String>(json['diagnosis']),
      repairAction: serializer.fromJson<String>(json['repairAction']),
      status: serializer.fromJson<String>(json['status']),
      cancelReason: serializer.fromJson<String>(json['cancelReason']),
      cancelNote: serializer.fromJson<String>(json['cancelNote']),
      estimatedCost: serializer.fromJson<int>(json['estimatedCost']),
      finalCost: serializer.fromJson<int>(json['finalCost']),
      internalCost: serializer.fromJson<int>(json['internalCost']),
      paymentMethod: serializer.fromJson<String>(json['paymentMethod']),
      technicianName: serializer.fromJson<String>(json['technicianName']),
      receivedByName: serializer.fromJson<String>(json['receivedByName']),
      pickedUpBy: serializer.fromJson<String>(json['pickedUpBy']),
      notes: serializer.fromJson<String>(json['notes']),
      receivedAt: serializer.fromJson<DateTime>(json['receivedAt']),
      checkStartedAt: serializer.fromJson<DateTime?>(json['checkStartedAt']),
      checkAlarmAt: serializer.fromJson<DateTime?>(json['checkAlarmAt']),
      checkFollowupAt: serializer.fromJson<DateTime?>(json['checkFollowupAt']),
      workStartedAt: serializer.fromJson<DateTime?>(json['workStartedAt']),
      workDeadlineAt: serializer.fromJson<DateTime?>(json['workDeadlineAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      pickupDeadlineAt:
          serializer.fromJson<DateTime?>(json['pickupDeadlineAt']),
      pickedUpAt: serializer.fromJson<DateTime?>(json['pickedUpAt']),
      cancelledAt: serializer.fromJson<DateTime?>(json['cancelledAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'syncUuid': serializer.toJson<String>(syncUuid),
      'serviceCode': serializer.toJson<String>(serviceCode),
      'customerName': serializer.toJson<String>(customerName),
      'customerPhone': serializer.toJson<String>(customerPhone),
      'deviceType': serializer.toJson<String>(deviceType),
      'brandModel': serializer.toJson<String>(brandModel),
      'serialNumber': serializer.toJson<String>(serialNumber),
      'accessories': serializer.toJson<String>(accessories),
      'physicalCondition': serializer.toJson<String>(physicalCondition),
      'complaint': serializer.toJson<String>(complaint),
      'diagnosis': serializer.toJson<String>(diagnosis),
      'repairAction': serializer.toJson<String>(repairAction),
      'status': serializer.toJson<String>(status),
      'cancelReason': serializer.toJson<String>(cancelReason),
      'cancelNote': serializer.toJson<String>(cancelNote),
      'estimatedCost': serializer.toJson<int>(estimatedCost),
      'finalCost': serializer.toJson<int>(finalCost),
      'internalCost': serializer.toJson<int>(internalCost),
      'paymentMethod': serializer.toJson<String>(paymentMethod),
      'technicianName': serializer.toJson<String>(technicianName),
      'receivedByName': serializer.toJson<String>(receivedByName),
      'pickedUpBy': serializer.toJson<String>(pickedUpBy),
      'notes': serializer.toJson<String>(notes),
      'receivedAt': serializer.toJson<DateTime>(receivedAt),
      'checkStartedAt': serializer.toJson<DateTime?>(checkStartedAt),
      'checkAlarmAt': serializer.toJson<DateTime?>(checkAlarmAt),
      'checkFollowupAt': serializer.toJson<DateTime?>(checkFollowupAt),
      'workStartedAt': serializer.toJson<DateTime?>(workStartedAt),
      'workDeadlineAt': serializer.toJson<DateTime?>(workDeadlineAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'pickupDeadlineAt': serializer.toJson<DateTime?>(pickupDeadlineAt),
      'pickedUpAt': serializer.toJson<DateTime?>(pickedUpAt),
      'cancelledAt': serializer.toJson<DateTime?>(cancelledAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ServiceOrder copyWith(
          {int? id,
          String? syncUuid,
          String? serviceCode,
          String? customerName,
          String? customerPhone,
          String? deviceType,
          String? brandModel,
          String? serialNumber,
          String? accessories,
          String? physicalCondition,
          String? complaint,
          String? diagnosis,
          String? repairAction,
          String? status,
          String? cancelReason,
          String? cancelNote,
          int? estimatedCost,
          int? finalCost,
          int? internalCost,
          String? paymentMethod,
          String? technicianName,
          String? receivedByName,
          String? pickedUpBy,
          String? notes,
          DateTime? receivedAt,
          Value<DateTime?> checkStartedAt = const Value.absent(),
          Value<DateTime?> checkAlarmAt = const Value.absent(),
          Value<DateTime?> checkFollowupAt = const Value.absent(),
          Value<DateTime?> workStartedAt = const Value.absent(),
          Value<DateTime?> workDeadlineAt = const Value.absent(),
          Value<DateTime?> completedAt = const Value.absent(),
          Value<DateTime?> pickupDeadlineAt = const Value.absent(),
          Value<DateTime?> pickedUpAt = const Value.absent(),
          Value<DateTime?> cancelledAt = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      ServiceOrder(
        id: id ?? this.id,
        syncUuid: syncUuid ?? this.syncUuid,
        serviceCode: serviceCode ?? this.serviceCode,
        customerName: customerName ?? this.customerName,
        customerPhone: customerPhone ?? this.customerPhone,
        deviceType: deviceType ?? this.deviceType,
        brandModel: brandModel ?? this.brandModel,
        serialNumber: serialNumber ?? this.serialNumber,
        accessories: accessories ?? this.accessories,
        physicalCondition: physicalCondition ?? this.physicalCondition,
        complaint: complaint ?? this.complaint,
        diagnosis: diagnosis ?? this.diagnosis,
        repairAction: repairAction ?? this.repairAction,
        status: status ?? this.status,
        cancelReason: cancelReason ?? this.cancelReason,
        cancelNote: cancelNote ?? this.cancelNote,
        estimatedCost: estimatedCost ?? this.estimatedCost,
        finalCost: finalCost ?? this.finalCost,
        internalCost: internalCost ?? this.internalCost,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        technicianName: technicianName ?? this.technicianName,
        receivedByName: receivedByName ?? this.receivedByName,
        pickedUpBy: pickedUpBy ?? this.pickedUpBy,
        notes: notes ?? this.notes,
        receivedAt: receivedAt ?? this.receivedAt,
        checkStartedAt:
            checkStartedAt.present ? checkStartedAt.value : this.checkStartedAt,
        checkAlarmAt:
            checkAlarmAt.present ? checkAlarmAt.value : this.checkAlarmAt,
        checkFollowupAt: checkFollowupAt.present
            ? checkFollowupAt.value
            : this.checkFollowupAt,
        workStartedAt:
            workStartedAt.present ? workStartedAt.value : this.workStartedAt,
        workDeadlineAt:
            workDeadlineAt.present ? workDeadlineAt.value : this.workDeadlineAt,
        completedAt: completedAt.present ? completedAt.value : this.completedAt,
        pickupDeadlineAt: pickupDeadlineAt.present
            ? pickupDeadlineAt.value
            : this.pickupDeadlineAt,
        pickedUpAt: pickedUpAt.present ? pickedUpAt.value : this.pickedUpAt,
        cancelledAt: cancelledAt.present ? cancelledAt.value : this.cancelledAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  ServiceOrder copyWithCompanion(ServiceOrdersCompanion data) {
    return ServiceOrder(
      id: data.id.present ? data.id.value : this.id,
      syncUuid: data.syncUuid.present ? data.syncUuid.value : this.syncUuid,
      serviceCode:
          data.serviceCode.present ? data.serviceCode.value : this.serviceCode,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      customerPhone: data.customerPhone.present
          ? data.customerPhone.value
          : this.customerPhone,
      deviceType:
          data.deviceType.present ? data.deviceType.value : this.deviceType,
      brandModel:
          data.brandModel.present ? data.brandModel.value : this.brandModel,
      serialNumber: data.serialNumber.present
          ? data.serialNumber.value
          : this.serialNumber,
      accessories:
          data.accessories.present ? data.accessories.value : this.accessories,
      physicalCondition: data.physicalCondition.present
          ? data.physicalCondition.value
          : this.physicalCondition,
      complaint: data.complaint.present ? data.complaint.value : this.complaint,
      diagnosis: data.diagnosis.present ? data.diagnosis.value : this.diagnosis,
      repairAction: data.repairAction.present
          ? data.repairAction.value
          : this.repairAction,
      status: data.status.present ? data.status.value : this.status,
      cancelReason: data.cancelReason.present
          ? data.cancelReason.value
          : this.cancelReason,
      cancelNote:
          data.cancelNote.present ? data.cancelNote.value : this.cancelNote,
      estimatedCost: data.estimatedCost.present
          ? data.estimatedCost.value
          : this.estimatedCost,
      finalCost: data.finalCost.present ? data.finalCost.value : this.finalCost,
      internalCost: data.internalCost.present
          ? data.internalCost.value
          : this.internalCost,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      technicianName: data.technicianName.present
          ? data.technicianName.value
          : this.technicianName,
      receivedByName: data.receivedByName.present
          ? data.receivedByName.value
          : this.receivedByName,
      pickedUpBy:
          data.pickedUpBy.present ? data.pickedUpBy.value : this.pickedUpBy,
      notes: data.notes.present ? data.notes.value : this.notes,
      receivedAt:
          data.receivedAt.present ? data.receivedAt.value : this.receivedAt,
      checkStartedAt: data.checkStartedAt.present
          ? data.checkStartedAt.value
          : this.checkStartedAt,
      checkAlarmAt: data.checkAlarmAt.present
          ? data.checkAlarmAt.value
          : this.checkAlarmAt,
      checkFollowupAt: data.checkFollowupAt.present
          ? data.checkFollowupAt.value
          : this.checkFollowupAt,
      workStartedAt: data.workStartedAt.present
          ? data.workStartedAt.value
          : this.workStartedAt,
      workDeadlineAt: data.workDeadlineAt.present
          ? data.workDeadlineAt.value
          : this.workDeadlineAt,
      completedAt:
          data.completedAt.present ? data.completedAt.value : this.completedAt,
      pickupDeadlineAt: data.pickupDeadlineAt.present
          ? data.pickupDeadlineAt.value
          : this.pickupDeadlineAt,
      pickedUpAt:
          data.pickedUpAt.present ? data.pickedUpAt.value : this.pickedUpAt,
      cancelledAt:
          data.cancelledAt.present ? data.cancelledAt.value : this.cancelledAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ServiceOrder(')
          ..write('id: $id, ')
          ..write('syncUuid: $syncUuid, ')
          ..write('serviceCode: $serviceCode, ')
          ..write('customerName: $customerName, ')
          ..write('customerPhone: $customerPhone, ')
          ..write('deviceType: $deviceType, ')
          ..write('brandModel: $brandModel, ')
          ..write('serialNumber: $serialNumber, ')
          ..write('accessories: $accessories, ')
          ..write('physicalCondition: $physicalCondition, ')
          ..write('complaint: $complaint, ')
          ..write('diagnosis: $diagnosis, ')
          ..write('repairAction: $repairAction, ')
          ..write('status: $status, ')
          ..write('cancelReason: $cancelReason, ')
          ..write('cancelNote: $cancelNote, ')
          ..write('estimatedCost: $estimatedCost, ')
          ..write('finalCost: $finalCost, ')
          ..write('internalCost: $internalCost, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('technicianName: $technicianName, ')
          ..write('receivedByName: $receivedByName, ')
          ..write('pickedUpBy: $pickedUpBy, ')
          ..write('notes: $notes, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('checkStartedAt: $checkStartedAt, ')
          ..write('checkAlarmAt: $checkAlarmAt, ')
          ..write('checkFollowupAt: $checkFollowupAt, ')
          ..write('workStartedAt: $workStartedAt, ')
          ..write('workDeadlineAt: $workDeadlineAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('pickupDeadlineAt: $pickupDeadlineAt, ')
          ..write('pickedUpAt: $pickedUpAt, ')
          ..write('cancelledAt: $cancelledAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        syncUuid,
        serviceCode,
        customerName,
        customerPhone,
        deviceType,
        brandModel,
        serialNumber,
        accessories,
        physicalCondition,
        complaint,
        diagnosis,
        repairAction,
        status,
        cancelReason,
        cancelNote,
        estimatedCost,
        finalCost,
        internalCost,
        paymentMethod,
        technicianName,
        receivedByName,
        pickedUpBy,
        notes,
        receivedAt,
        checkStartedAt,
        checkAlarmAt,
        checkFollowupAt,
        workStartedAt,
        workDeadlineAt,
        completedAt,
        pickupDeadlineAt,
        pickedUpAt,
        cancelledAt,
        createdAt,
        updatedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServiceOrder &&
          other.id == this.id &&
          other.syncUuid == this.syncUuid &&
          other.serviceCode == this.serviceCode &&
          other.customerName == this.customerName &&
          other.customerPhone == this.customerPhone &&
          other.deviceType == this.deviceType &&
          other.brandModel == this.brandModel &&
          other.serialNumber == this.serialNumber &&
          other.accessories == this.accessories &&
          other.physicalCondition == this.physicalCondition &&
          other.complaint == this.complaint &&
          other.diagnosis == this.diagnosis &&
          other.repairAction == this.repairAction &&
          other.status == this.status &&
          other.cancelReason == this.cancelReason &&
          other.cancelNote == this.cancelNote &&
          other.estimatedCost == this.estimatedCost &&
          other.finalCost == this.finalCost &&
          other.internalCost == this.internalCost &&
          other.paymentMethod == this.paymentMethod &&
          other.technicianName == this.technicianName &&
          other.receivedByName == this.receivedByName &&
          other.pickedUpBy == this.pickedUpBy &&
          other.notes == this.notes &&
          other.receivedAt == this.receivedAt &&
          other.checkStartedAt == this.checkStartedAt &&
          other.checkAlarmAt == this.checkAlarmAt &&
          other.checkFollowupAt == this.checkFollowupAt &&
          other.workStartedAt == this.workStartedAt &&
          other.workDeadlineAt == this.workDeadlineAt &&
          other.completedAt == this.completedAt &&
          other.pickupDeadlineAt == this.pickupDeadlineAt &&
          other.pickedUpAt == this.pickedUpAt &&
          other.cancelledAt == this.cancelledAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ServiceOrdersCompanion extends UpdateCompanion<ServiceOrder> {
  final Value<int> id;
  final Value<String> syncUuid;
  final Value<String> serviceCode;
  final Value<String> customerName;
  final Value<String> customerPhone;
  final Value<String> deviceType;
  final Value<String> brandModel;
  final Value<String> serialNumber;
  final Value<String> accessories;
  final Value<String> physicalCondition;
  final Value<String> complaint;
  final Value<String> diagnosis;
  final Value<String> repairAction;
  final Value<String> status;
  final Value<String> cancelReason;
  final Value<String> cancelNote;
  final Value<int> estimatedCost;
  final Value<int> finalCost;
  final Value<int> internalCost;
  final Value<String> paymentMethod;
  final Value<String> technicianName;
  final Value<String> receivedByName;
  final Value<String> pickedUpBy;
  final Value<String> notes;
  final Value<DateTime> receivedAt;
  final Value<DateTime?> checkStartedAt;
  final Value<DateTime?> checkAlarmAt;
  final Value<DateTime?> checkFollowupAt;
  final Value<DateTime?> workStartedAt;
  final Value<DateTime?> workDeadlineAt;
  final Value<DateTime?> completedAt;
  final Value<DateTime?> pickupDeadlineAt;
  final Value<DateTime?> pickedUpAt;
  final Value<DateTime?> cancelledAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const ServiceOrdersCompanion({
    this.id = const Value.absent(),
    this.syncUuid = const Value.absent(),
    this.serviceCode = const Value.absent(),
    this.customerName = const Value.absent(),
    this.customerPhone = const Value.absent(),
    this.deviceType = const Value.absent(),
    this.brandModel = const Value.absent(),
    this.serialNumber = const Value.absent(),
    this.accessories = const Value.absent(),
    this.physicalCondition = const Value.absent(),
    this.complaint = const Value.absent(),
    this.diagnosis = const Value.absent(),
    this.repairAction = const Value.absent(),
    this.status = const Value.absent(),
    this.cancelReason = const Value.absent(),
    this.cancelNote = const Value.absent(),
    this.estimatedCost = const Value.absent(),
    this.finalCost = const Value.absent(),
    this.internalCost = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.technicianName = const Value.absent(),
    this.receivedByName = const Value.absent(),
    this.pickedUpBy = const Value.absent(),
    this.notes = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.checkStartedAt = const Value.absent(),
    this.checkAlarmAt = const Value.absent(),
    this.checkFollowupAt = const Value.absent(),
    this.workStartedAt = const Value.absent(),
    this.workDeadlineAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.pickupDeadlineAt = const Value.absent(),
    this.pickedUpAt = const Value.absent(),
    this.cancelledAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ServiceOrdersCompanion.insert({
    this.id = const Value.absent(),
    required String syncUuid,
    required String serviceCode,
    required String customerName,
    this.customerPhone = const Value.absent(),
    required String deviceType,
    required String brandModel,
    this.serialNumber = const Value.absent(),
    this.accessories = const Value.absent(),
    this.physicalCondition = const Value.absent(),
    required String complaint,
    this.diagnosis = const Value.absent(),
    this.repairAction = const Value.absent(),
    this.status = const Value.absent(),
    this.cancelReason = const Value.absent(),
    this.cancelNote = const Value.absent(),
    this.estimatedCost = const Value.absent(),
    this.finalCost = const Value.absent(),
    this.internalCost = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.technicianName = const Value.absent(),
    this.receivedByName = const Value.absent(),
    this.pickedUpBy = const Value.absent(),
    this.notes = const Value.absent(),
    required DateTime receivedAt,
    this.checkStartedAt = const Value.absent(),
    this.checkAlarmAt = const Value.absent(),
    this.checkFollowupAt = const Value.absent(),
    this.workStartedAt = const Value.absent(),
    this.workDeadlineAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.pickupDeadlineAt = const Value.absent(),
    this.pickedUpAt = const Value.absent(),
    this.cancelledAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : syncUuid = Value(syncUuid),
        serviceCode = Value(serviceCode),
        customerName = Value(customerName),
        deviceType = Value(deviceType),
        brandModel = Value(brandModel),
        complaint = Value(complaint),
        receivedAt = Value(receivedAt);
  static Insertable<ServiceOrder> custom({
    Expression<int>? id,
    Expression<String>? syncUuid,
    Expression<String>? serviceCode,
    Expression<String>? customerName,
    Expression<String>? customerPhone,
    Expression<String>? deviceType,
    Expression<String>? brandModel,
    Expression<String>? serialNumber,
    Expression<String>? accessories,
    Expression<String>? physicalCondition,
    Expression<String>? complaint,
    Expression<String>? diagnosis,
    Expression<String>? repairAction,
    Expression<String>? status,
    Expression<String>? cancelReason,
    Expression<String>? cancelNote,
    Expression<int>? estimatedCost,
    Expression<int>? finalCost,
    Expression<int>? internalCost,
    Expression<String>? paymentMethod,
    Expression<String>? technicianName,
    Expression<String>? receivedByName,
    Expression<String>? pickedUpBy,
    Expression<String>? notes,
    Expression<DateTime>? receivedAt,
    Expression<DateTime>? checkStartedAt,
    Expression<DateTime>? checkAlarmAt,
    Expression<DateTime>? checkFollowupAt,
    Expression<DateTime>? workStartedAt,
    Expression<DateTime>? workDeadlineAt,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? pickupDeadlineAt,
    Expression<DateTime>? pickedUpAt,
    Expression<DateTime>? cancelledAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (syncUuid != null) 'sync_uuid': syncUuid,
      if (serviceCode != null) 'service_code': serviceCode,
      if (customerName != null) 'customer_name': customerName,
      if (customerPhone != null) 'customer_phone': customerPhone,
      if (deviceType != null) 'device_type': deviceType,
      if (brandModel != null) 'brand_model': brandModel,
      if (serialNumber != null) 'serial_number': serialNumber,
      if (accessories != null) 'accessories': accessories,
      if (physicalCondition != null) 'physical_condition': physicalCondition,
      if (complaint != null) 'complaint': complaint,
      if (diagnosis != null) 'diagnosis': diagnosis,
      if (repairAction != null) 'repair_action': repairAction,
      if (status != null) 'status': status,
      if (cancelReason != null) 'cancel_reason': cancelReason,
      if (cancelNote != null) 'cancel_note': cancelNote,
      if (estimatedCost != null) 'estimated_cost': estimatedCost,
      if (finalCost != null) 'final_cost': finalCost,
      if (internalCost != null) 'internal_cost': internalCost,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (technicianName != null) 'technician_name': technicianName,
      if (receivedByName != null) 'received_by_name': receivedByName,
      if (pickedUpBy != null) 'picked_up_by': pickedUpBy,
      if (notes != null) 'notes': notes,
      if (receivedAt != null) 'received_at': receivedAt,
      if (checkStartedAt != null) 'check_started_at': checkStartedAt,
      if (checkAlarmAt != null) 'check_alarm_at': checkAlarmAt,
      if (checkFollowupAt != null) 'check_followup_at': checkFollowupAt,
      if (workStartedAt != null) 'work_started_at': workStartedAt,
      if (workDeadlineAt != null) 'work_deadline_at': workDeadlineAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (pickupDeadlineAt != null) 'pickup_deadline_at': pickupDeadlineAt,
      if (pickedUpAt != null) 'picked_up_at': pickedUpAt,
      if (cancelledAt != null) 'cancelled_at': cancelledAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ServiceOrdersCompanion copyWith(
      {Value<int>? id,
      Value<String>? syncUuid,
      Value<String>? serviceCode,
      Value<String>? customerName,
      Value<String>? customerPhone,
      Value<String>? deviceType,
      Value<String>? brandModel,
      Value<String>? serialNumber,
      Value<String>? accessories,
      Value<String>? physicalCondition,
      Value<String>? complaint,
      Value<String>? diagnosis,
      Value<String>? repairAction,
      Value<String>? status,
      Value<String>? cancelReason,
      Value<String>? cancelNote,
      Value<int>? estimatedCost,
      Value<int>? finalCost,
      Value<int>? internalCost,
      Value<String>? paymentMethod,
      Value<String>? technicianName,
      Value<String>? receivedByName,
      Value<String>? pickedUpBy,
      Value<String>? notes,
      Value<DateTime>? receivedAt,
      Value<DateTime?>? checkStartedAt,
      Value<DateTime?>? checkAlarmAt,
      Value<DateTime?>? checkFollowupAt,
      Value<DateTime?>? workStartedAt,
      Value<DateTime?>? workDeadlineAt,
      Value<DateTime?>? completedAt,
      Value<DateTime?>? pickupDeadlineAt,
      Value<DateTime?>? pickedUpAt,
      Value<DateTime?>? cancelledAt,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt}) {
    return ServiceOrdersCompanion(
      id: id ?? this.id,
      syncUuid: syncUuid ?? this.syncUuid,
      serviceCode: serviceCode ?? this.serviceCode,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      deviceType: deviceType ?? this.deviceType,
      brandModel: brandModel ?? this.brandModel,
      serialNumber: serialNumber ?? this.serialNumber,
      accessories: accessories ?? this.accessories,
      physicalCondition: physicalCondition ?? this.physicalCondition,
      complaint: complaint ?? this.complaint,
      diagnosis: diagnosis ?? this.diagnosis,
      repairAction: repairAction ?? this.repairAction,
      status: status ?? this.status,
      cancelReason: cancelReason ?? this.cancelReason,
      cancelNote: cancelNote ?? this.cancelNote,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      finalCost: finalCost ?? this.finalCost,
      internalCost: internalCost ?? this.internalCost,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      technicianName: technicianName ?? this.technicianName,
      receivedByName: receivedByName ?? this.receivedByName,
      pickedUpBy: pickedUpBy ?? this.pickedUpBy,
      notes: notes ?? this.notes,
      receivedAt: receivedAt ?? this.receivedAt,
      checkStartedAt: checkStartedAt ?? this.checkStartedAt,
      checkAlarmAt: checkAlarmAt ?? this.checkAlarmAt,
      checkFollowupAt: checkFollowupAt ?? this.checkFollowupAt,
      workStartedAt: workStartedAt ?? this.workStartedAt,
      workDeadlineAt: workDeadlineAt ?? this.workDeadlineAt,
      completedAt: completedAt ?? this.completedAt,
      pickupDeadlineAt: pickupDeadlineAt ?? this.pickupDeadlineAt,
      pickedUpAt: pickedUpAt ?? this.pickedUpAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (syncUuid.present) {
      map['sync_uuid'] = Variable<String>(syncUuid.value);
    }
    if (serviceCode.present) {
      map['service_code'] = Variable<String>(serviceCode.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (customerPhone.present) {
      map['customer_phone'] = Variable<String>(customerPhone.value);
    }
    if (deviceType.present) {
      map['device_type'] = Variable<String>(deviceType.value);
    }
    if (brandModel.present) {
      map['brand_model'] = Variable<String>(brandModel.value);
    }
    if (serialNumber.present) {
      map['serial_number'] = Variable<String>(serialNumber.value);
    }
    if (accessories.present) {
      map['accessories'] = Variable<String>(accessories.value);
    }
    if (physicalCondition.present) {
      map['physical_condition'] = Variable<String>(physicalCondition.value);
    }
    if (complaint.present) {
      map['complaint'] = Variable<String>(complaint.value);
    }
    if (diagnosis.present) {
      map['diagnosis'] = Variable<String>(diagnosis.value);
    }
    if (repairAction.present) {
      map['repair_action'] = Variable<String>(repairAction.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (cancelReason.present) {
      map['cancel_reason'] = Variable<String>(cancelReason.value);
    }
    if (cancelNote.present) {
      map['cancel_note'] = Variable<String>(cancelNote.value);
    }
    if (estimatedCost.present) {
      map['estimated_cost'] = Variable<int>(estimatedCost.value);
    }
    if (finalCost.present) {
      map['final_cost'] = Variable<int>(finalCost.value);
    }
    if (internalCost.present) {
      map['internal_cost'] = Variable<int>(internalCost.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (technicianName.present) {
      map['technician_name'] = Variable<String>(technicianName.value);
    }
    if (receivedByName.present) {
      map['received_by_name'] = Variable<String>(receivedByName.value);
    }
    if (pickedUpBy.present) {
      map['picked_up_by'] = Variable<String>(pickedUpBy.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (checkStartedAt.present) {
      map['check_started_at'] = Variable<DateTime>(checkStartedAt.value);
    }
    if (checkAlarmAt.present) {
      map['check_alarm_at'] = Variable<DateTime>(checkAlarmAt.value);
    }
    if (checkFollowupAt.present) {
      map['check_followup_at'] = Variable<DateTime>(checkFollowupAt.value);
    }
    if (workStartedAt.present) {
      map['work_started_at'] = Variable<DateTime>(workStartedAt.value);
    }
    if (workDeadlineAt.present) {
      map['work_deadline_at'] = Variable<DateTime>(workDeadlineAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (pickupDeadlineAt.present) {
      map['pickup_deadline_at'] = Variable<DateTime>(pickupDeadlineAt.value);
    }
    if (pickedUpAt.present) {
      map['picked_up_at'] = Variable<DateTime>(pickedUpAt.value);
    }
    if (cancelledAt.present) {
      map['cancelled_at'] = Variable<DateTime>(cancelledAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServiceOrdersCompanion(')
          ..write('id: $id, ')
          ..write('syncUuid: $syncUuid, ')
          ..write('serviceCode: $serviceCode, ')
          ..write('customerName: $customerName, ')
          ..write('customerPhone: $customerPhone, ')
          ..write('deviceType: $deviceType, ')
          ..write('brandModel: $brandModel, ')
          ..write('serialNumber: $serialNumber, ')
          ..write('accessories: $accessories, ')
          ..write('physicalCondition: $physicalCondition, ')
          ..write('complaint: $complaint, ')
          ..write('diagnosis: $diagnosis, ')
          ..write('repairAction: $repairAction, ')
          ..write('status: $status, ')
          ..write('cancelReason: $cancelReason, ')
          ..write('cancelNote: $cancelNote, ')
          ..write('estimatedCost: $estimatedCost, ')
          ..write('finalCost: $finalCost, ')
          ..write('internalCost: $internalCost, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('technicianName: $technicianName, ')
          ..write('receivedByName: $receivedByName, ')
          ..write('pickedUpBy: $pickedUpBy, ')
          ..write('notes: $notes, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('checkStartedAt: $checkStartedAt, ')
          ..write('checkAlarmAt: $checkAlarmAt, ')
          ..write('checkFollowupAt: $checkFollowupAt, ')
          ..write('workStartedAt: $workStartedAt, ')
          ..write('workDeadlineAt: $workDeadlineAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('pickupDeadlineAt: $pickupDeadlineAt, ')
          ..write('pickedUpAt: $pickedUpAt, ')
          ..write('cancelledAt: $cancelledAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ServiceLogsTable extends ServiceLogs
    with TableInfo<$ServiceLogsTable, ServiceLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServiceLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _syncUuidMeta =
      const VerificationMeta('syncUuid');
  @override
  late final GeneratedColumn<String> syncUuid = GeneratedColumn<String>(
      'sync_uuid', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 4, maxTextLength: 80),
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _serviceOrderUuidMeta =
      const VerificationMeta('serviceOrderUuid');
  @override
  late final GeneratedColumn<String> serviceOrderUuid = GeneratedColumn<String>(
      'service_order_uuid', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 4, maxTextLength: 80),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _serviceCodeMeta =
      const VerificationMeta('serviceCode');
  @override
  late final GeneratedColumn<String> serviceCode = GeneratedColumn<String>(
      'service_code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _fromStatusMeta =
      const VerificationMeta('fromStatus');
  @override
  late final GeneratedColumn<String> fromStatus = GeneratedColumn<String>(
      'from_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _toStatusMeta =
      const VerificationMeta('toStatus');
  @override
  late final GeneratedColumn<String> toStatus = GeneratedColumn<String>(
      'to_status', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _actorNameMeta =
      const VerificationMeta('actorName');
  @override
  late final GeneratedColumn<String> actorName = GeneratedColumn<String>(
      'actor_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _actorRoleMeta =
      const VerificationMeta('actorRole');
  @override
  late final GeneratedColumn<String> actorRole = GeneratedColumn<String>(
      'actor_role', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        syncUuid,
        serviceOrderUuid,
        serviceCode,
        fromStatus,
        toStatus,
        actorName,
        actorRole,
        note,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'service_logs';
  @override
  VerificationContext validateIntegrity(Insertable<ServiceLog> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sync_uuid')) {
      context.handle(_syncUuidMeta,
          syncUuid.isAcceptableOrUnknown(data['sync_uuid']!, _syncUuidMeta));
    } else if (isInserting) {
      context.missing(_syncUuidMeta);
    }
    if (data.containsKey('service_order_uuid')) {
      context.handle(
          _serviceOrderUuidMeta,
          serviceOrderUuid.isAcceptableOrUnknown(
              data['service_order_uuid']!, _serviceOrderUuidMeta));
    } else if (isInserting) {
      context.missing(_serviceOrderUuidMeta);
    }
    if (data.containsKey('service_code')) {
      context.handle(
          _serviceCodeMeta,
          serviceCode.isAcceptableOrUnknown(
              data['service_code']!, _serviceCodeMeta));
    }
    if (data.containsKey('from_status')) {
      context.handle(
          _fromStatusMeta,
          fromStatus.isAcceptableOrUnknown(
              data['from_status']!, _fromStatusMeta));
    }
    if (data.containsKey('to_status')) {
      context.handle(_toStatusMeta,
          toStatus.isAcceptableOrUnknown(data['to_status']!, _toStatusMeta));
    } else if (isInserting) {
      context.missing(_toStatusMeta);
    }
    if (data.containsKey('actor_name')) {
      context.handle(_actorNameMeta,
          actorName.isAcceptableOrUnknown(data['actor_name']!, _actorNameMeta));
    }
    if (data.containsKey('actor_role')) {
      context.handle(_actorRoleMeta,
          actorRole.isAcceptableOrUnknown(data['actor_role']!, _actorRoleMeta));
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ServiceLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServiceLog(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      syncUuid: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_uuid'])!,
      serviceOrderUuid: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}service_order_uuid'])!,
      serviceCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}service_code'])!,
      fromStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}from_status'])!,
      toStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}to_status'])!,
      actorName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}actor_name'])!,
      actorRole: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}actor_role'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $ServiceLogsTable createAlias(String alias) {
    return $ServiceLogsTable(attachedDatabase, alias);
  }
}

class ServiceLog extends DataClass implements Insertable<ServiceLog> {
  final int id;
  final String syncUuid;
  final String serviceOrderUuid;
  final String serviceCode;
  final String fromStatus;
  final String toStatus;
  final String actorName;
  final String actorRole;
  final String note;
  final DateTime createdAt;
  const ServiceLog(
      {required this.id,
      required this.syncUuid,
      required this.serviceOrderUuid,
      required this.serviceCode,
      required this.fromStatus,
      required this.toStatus,
      required this.actorName,
      required this.actorRole,
      required this.note,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sync_uuid'] = Variable<String>(syncUuid);
    map['service_order_uuid'] = Variable<String>(serviceOrderUuid);
    map['service_code'] = Variable<String>(serviceCode);
    map['from_status'] = Variable<String>(fromStatus);
    map['to_status'] = Variable<String>(toStatus);
    map['actor_name'] = Variable<String>(actorName);
    map['actor_role'] = Variable<String>(actorRole);
    map['note'] = Variable<String>(note);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ServiceLogsCompanion toCompanion(bool nullToAbsent) {
    return ServiceLogsCompanion(
      id: Value(id),
      syncUuid: Value(syncUuid),
      serviceOrderUuid: Value(serviceOrderUuid),
      serviceCode: Value(serviceCode),
      fromStatus: Value(fromStatus),
      toStatus: Value(toStatus),
      actorName: Value(actorName),
      actorRole: Value(actorRole),
      note: Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory ServiceLog.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServiceLog(
      id: serializer.fromJson<int>(json['id']),
      syncUuid: serializer.fromJson<String>(json['syncUuid']),
      serviceOrderUuid: serializer.fromJson<String>(json['serviceOrderUuid']),
      serviceCode: serializer.fromJson<String>(json['serviceCode']),
      fromStatus: serializer.fromJson<String>(json['fromStatus']),
      toStatus: serializer.fromJson<String>(json['toStatus']),
      actorName: serializer.fromJson<String>(json['actorName']),
      actorRole: serializer.fromJson<String>(json['actorRole']),
      note: serializer.fromJson<String>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'syncUuid': serializer.toJson<String>(syncUuid),
      'serviceOrderUuid': serializer.toJson<String>(serviceOrderUuid),
      'serviceCode': serializer.toJson<String>(serviceCode),
      'fromStatus': serializer.toJson<String>(fromStatus),
      'toStatus': serializer.toJson<String>(toStatus),
      'actorName': serializer.toJson<String>(actorName),
      'actorRole': serializer.toJson<String>(actorRole),
      'note': serializer.toJson<String>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ServiceLog copyWith(
          {int? id,
          String? syncUuid,
          String? serviceOrderUuid,
          String? serviceCode,
          String? fromStatus,
          String? toStatus,
          String? actorName,
          String? actorRole,
          String? note,
          DateTime? createdAt}) =>
      ServiceLog(
        id: id ?? this.id,
        syncUuid: syncUuid ?? this.syncUuid,
        serviceOrderUuid: serviceOrderUuid ?? this.serviceOrderUuid,
        serviceCode: serviceCode ?? this.serviceCode,
        fromStatus: fromStatus ?? this.fromStatus,
        toStatus: toStatus ?? this.toStatus,
        actorName: actorName ?? this.actorName,
        actorRole: actorRole ?? this.actorRole,
        note: note ?? this.note,
        createdAt: createdAt ?? this.createdAt,
      );
  ServiceLog copyWithCompanion(ServiceLogsCompanion data) {
    return ServiceLog(
      id: data.id.present ? data.id.value : this.id,
      syncUuid: data.syncUuid.present ? data.syncUuid.value : this.syncUuid,
      serviceOrderUuid: data.serviceOrderUuid.present
          ? data.serviceOrderUuid.value
          : this.serviceOrderUuid,
      serviceCode:
          data.serviceCode.present ? data.serviceCode.value : this.serviceCode,
      fromStatus:
          data.fromStatus.present ? data.fromStatus.value : this.fromStatus,
      toStatus: data.toStatus.present ? data.toStatus.value : this.toStatus,
      actorName: data.actorName.present ? data.actorName.value : this.actorName,
      actorRole: data.actorRole.present ? data.actorRole.value : this.actorRole,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ServiceLog(')
          ..write('id: $id, ')
          ..write('syncUuid: $syncUuid, ')
          ..write('serviceOrderUuid: $serviceOrderUuid, ')
          ..write('serviceCode: $serviceCode, ')
          ..write('fromStatus: $fromStatus, ')
          ..write('toStatus: $toStatus, ')
          ..write('actorName: $actorName, ')
          ..write('actorRole: $actorRole, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, syncUuid, serviceOrderUuid, serviceCode,
      fromStatus, toStatus, actorName, actorRole, note, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServiceLog &&
          other.id == this.id &&
          other.syncUuid == this.syncUuid &&
          other.serviceOrderUuid == this.serviceOrderUuid &&
          other.serviceCode == this.serviceCode &&
          other.fromStatus == this.fromStatus &&
          other.toStatus == this.toStatus &&
          other.actorName == this.actorName &&
          other.actorRole == this.actorRole &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class ServiceLogsCompanion extends UpdateCompanion<ServiceLog> {
  final Value<int> id;
  final Value<String> syncUuid;
  final Value<String> serviceOrderUuid;
  final Value<String> serviceCode;
  final Value<String> fromStatus;
  final Value<String> toStatus;
  final Value<String> actorName;
  final Value<String> actorRole;
  final Value<String> note;
  final Value<DateTime> createdAt;
  const ServiceLogsCompanion({
    this.id = const Value.absent(),
    this.syncUuid = const Value.absent(),
    this.serviceOrderUuid = const Value.absent(),
    this.serviceCode = const Value.absent(),
    this.fromStatus = const Value.absent(),
    this.toStatus = const Value.absent(),
    this.actorName = const Value.absent(),
    this.actorRole = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ServiceLogsCompanion.insert({
    this.id = const Value.absent(),
    required String syncUuid,
    required String serviceOrderUuid,
    this.serviceCode = const Value.absent(),
    this.fromStatus = const Value.absent(),
    required String toStatus,
    this.actorName = const Value.absent(),
    this.actorRole = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : syncUuid = Value(syncUuid),
        serviceOrderUuid = Value(serviceOrderUuid),
        toStatus = Value(toStatus);
  static Insertable<ServiceLog> custom({
    Expression<int>? id,
    Expression<String>? syncUuid,
    Expression<String>? serviceOrderUuid,
    Expression<String>? serviceCode,
    Expression<String>? fromStatus,
    Expression<String>? toStatus,
    Expression<String>? actorName,
    Expression<String>? actorRole,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (syncUuid != null) 'sync_uuid': syncUuid,
      if (serviceOrderUuid != null) 'service_order_uuid': serviceOrderUuid,
      if (serviceCode != null) 'service_code': serviceCode,
      if (fromStatus != null) 'from_status': fromStatus,
      if (toStatus != null) 'to_status': toStatus,
      if (actorName != null) 'actor_name': actorName,
      if (actorRole != null) 'actor_role': actorRole,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ServiceLogsCompanion copyWith(
      {Value<int>? id,
      Value<String>? syncUuid,
      Value<String>? serviceOrderUuid,
      Value<String>? serviceCode,
      Value<String>? fromStatus,
      Value<String>? toStatus,
      Value<String>? actorName,
      Value<String>? actorRole,
      Value<String>? note,
      Value<DateTime>? createdAt}) {
    return ServiceLogsCompanion(
      id: id ?? this.id,
      syncUuid: syncUuid ?? this.syncUuid,
      serviceOrderUuid: serviceOrderUuid ?? this.serviceOrderUuid,
      serviceCode: serviceCode ?? this.serviceCode,
      fromStatus: fromStatus ?? this.fromStatus,
      toStatus: toStatus ?? this.toStatus,
      actorName: actorName ?? this.actorName,
      actorRole: actorRole ?? this.actorRole,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (syncUuid.present) {
      map['sync_uuid'] = Variable<String>(syncUuid.value);
    }
    if (serviceOrderUuid.present) {
      map['service_order_uuid'] = Variable<String>(serviceOrderUuid.value);
    }
    if (serviceCode.present) {
      map['service_code'] = Variable<String>(serviceCode.value);
    }
    if (fromStatus.present) {
      map['from_status'] = Variable<String>(fromStatus.value);
    }
    if (toStatus.present) {
      map['to_status'] = Variable<String>(toStatus.value);
    }
    if (actorName.present) {
      map['actor_name'] = Variable<String>(actorName.value);
    }
    if (actorRole.present) {
      map['actor_role'] = Variable<String>(actorRole.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServiceLogsCompanion(')
          ..write('id: $id, ')
          ..write('syncUuid: $syncUuid, ')
          ..write('serviceOrderUuid: $serviceOrderUuid, ')
          ..write('serviceCode: $serviceCode, ')
          ..write('fromStatus: $fromStatus, ')
          ..write('toStatus: $toStatus, ')
          ..write('actorName: $actorName, ')
          ..write('actorRole: $actorRole, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ArchiveCustomersTable extends ArchiveCustomers
    with TableInfo<$ArchiveCustomersTable, ArchiveCustomer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArchiveCustomersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
      'code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _addressMeta =
      const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
      'address', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
      'phone', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _areaMeta = const VerificationMeta('area');
  @override
  late final GeneratedColumn<String> area = GeneratedColumn<String>(
      'area', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _salesMeta = const VerificationMeta('sales');
  @override
  late final GeneratedColumn<String> sales = GeneratedColumn<String>(
      'sales', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _importedAtMeta =
      const VerificationMeta('importedAt');
  @override
  late final GeneratedColumn<DateTime> importedAt = GeneratedColumn<DateTime>(
      'imported_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, code, name, address, phone, area, sales, importedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'archive_customers';
  @override
  VerificationContext validateIntegrity(Insertable<ArchiveCustomer> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('code')) {
      context.handle(
          _codeMeta, code.isAcceptableOrUnknown(data['code']!, _codeMeta));
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta,
          address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('phone')) {
      context.handle(
          _phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    }
    if (data.containsKey('area')) {
      context.handle(
          _areaMeta, area.isAcceptableOrUnknown(data['area']!, _areaMeta));
    }
    if (data.containsKey('sales')) {
      context.handle(
          _salesMeta, sales.isAcceptableOrUnknown(data['sales']!, _salesMeta));
    }
    if (data.containsKey('imported_at')) {
      context.handle(
          _importedAtMeta,
          importedAt.isAcceptableOrUnknown(
              data['imported_at']!, _importedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ArchiveCustomer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ArchiveCustomer(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      code: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}code'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      address: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}address'])!,
      phone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}phone'])!,
      area: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}area'])!,
      sales: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sales'])!,
      importedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}imported_at'])!,
    );
  }

  @override
  $ArchiveCustomersTable createAlias(String alias) {
    return $ArchiveCustomersTable(attachedDatabase, alias);
  }
}

class ArchiveCustomer extends DataClass implements Insertable<ArchiveCustomer> {
  final int id;
  final String code;
  final String name;
  final String address;
  final String phone;
  final String area;
  final String sales;
  final DateTime importedAt;
  const ArchiveCustomer(
      {required this.id,
      required this.code,
      required this.name,
      required this.address,
      required this.phone,
      required this.area,
      required this.sales,
      required this.importedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['address'] = Variable<String>(address);
    map['phone'] = Variable<String>(phone);
    map['area'] = Variable<String>(area);
    map['sales'] = Variable<String>(sales);
    map['imported_at'] = Variable<DateTime>(importedAt);
    return map;
  }

  ArchiveCustomersCompanion toCompanion(bool nullToAbsent) {
    return ArchiveCustomersCompanion(
      id: Value(id),
      code: Value(code),
      name: Value(name),
      address: Value(address),
      phone: Value(phone),
      area: Value(area),
      sales: Value(sales),
      importedAt: Value(importedAt),
    );
  }

  factory ArchiveCustomer.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ArchiveCustomer(
      id: serializer.fromJson<int>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      address: serializer.fromJson<String>(json['address']),
      phone: serializer.fromJson<String>(json['phone']),
      area: serializer.fromJson<String>(json['area']),
      sales: serializer.fromJson<String>(json['sales']),
      importedAt: serializer.fromJson<DateTime>(json['importedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'address': serializer.toJson<String>(address),
      'phone': serializer.toJson<String>(phone),
      'area': serializer.toJson<String>(area),
      'sales': serializer.toJson<String>(sales),
      'importedAt': serializer.toJson<DateTime>(importedAt),
    };
  }

  ArchiveCustomer copyWith(
          {int? id,
          String? code,
          String? name,
          String? address,
          String? phone,
          String? area,
          String? sales,
          DateTime? importedAt}) =>
      ArchiveCustomer(
        id: id ?? this.id,
        code: code ?? this.code,
        name: name ?? this.name,
        address: address ?? this.address,
        phone: phone ?? this.phone,
        area: area ?? this.area,
        sales: sales ?? this.sales,
        importedAt: importedAt ?? this.importedAt,
      );
  ArchiveCustomer copyWithCompanion(ArchiveCustomersCompanion data) {
    return ArchiveCustomer(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      address: data.address.present ? data.address.value : this.address,
      phone: data.phone.present ? data.phone.value : this.phone,
      area: data.area.present ? data.area.value : this.area,
      sales: data.sales.present ? data.sales.value : this.sales,
      importedAt:
          data.importedAt.present ? data.importedAt.value : this.importedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveCustomer(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('phone: $phone, ')
          ..write('area: $area, ')
          ..write('sales: $sales, ')
          ..write('importedAt: $importedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, code, name, address, phone, area, sales, importedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ArchiveCustomer &&
          other.id == this.id &&
          other.code == this.code &&
          other.name == this.name &&
          other.address == this.address &&
          other.phone == this.phone &&
          other.area == this.area &&
          other.sales == this.sales &&
          other.importedAt == this.importedAt);
}

class ArchiveCustomersCompanion extends UpdateCompanion<ArchiveCustomer> {
  final Value<int> id;
  final Value<String> code;
  final Value<String> name;
  final Value<String> address;
  final Value<String> phone;
  final Value<String> area;
  final Value<String> sales;
  final Value<DateTime> importedAt;
  const ArchiveCustomersCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.phone = const Value.absent(),
    this.area = const Value.absent(),
    this.sales = const Value.absent(),
    this.importedAt = const Value.absent(),
  });
  ArchiveCustomersCompanion.insert({
    this.id = const Value.absent(),
    required String code,
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.phone = const Value.absent(),
    this.area = const Value.absent(),
    this.sales = const Value.absent(),
    this.importedAt = const Value.absent(),
  }) : code = Value(code);
  static Insertable<ArchiveCustomer> custom({
    Expression<int>? id,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? address,
    Expression<String>? phone,
    Expression<String>? area,
    Expression<String>? sales,
    Expression<DateTime>? importedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (phone != null) 'phone': phone,
      if (area != null) 'area': area,
      if (sales != null) 'sales': sales,
      if (importedAt != null) 'imported_at': importedAt,
    });
  }

  ArchiveCustomersCompanion copyWith(
      {Value<int>? id,
      Value<String>? code,
      Value<String>? name,
      Value<String>? address,
      Value<String>? phone,
      Value<String>? area,
      Value<String>? sales,
      Value<DateTime>? importedAt}) {
    return ArchiveCustomersCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      area: area ?? this.area,
      sales: sales ?? this.sales,
      importedAt: importedAt ?? this.importedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (area.present) {
      map['area'] = Variable<String>(area.value);
    }
    if (sales.present) {
      map['sales'] = Variable<String>(sales.value);
    }
    if (importedAt.present) {
      map['imported_at'] = Variable<DateTime>(importedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveCustomersCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('phone: $phone, ')
          ..write('area: $area, ')
          ..write('sales: $sales, ')
          ..write('importedAt: $importedAt')
          ..write(')'))
        .toString();
  }
}

class $ArchiveServicesTable extends ArchiveServices
    with TableInfo<$ArchiveServicesTable, ArchiveService> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArchiveServicesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _serviceCodeMeta =
      const VerificationMeta('serviceCode');
  @override
  late final GeneratedColumn<String> serviceCode = GeneratedColumn<String>(
      'service_code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _serviceDateMeta =
      const VerificationMeta('serviceDate');
  @override
  late final GeneratedColumn<DateTime> serviceDate = GeneratedColumn<DateTime>(
      'service_date', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _customerCodeMeta =
      const VerificationMeta('customerCode');
  @override
  late final GeneratedColumn<String> customerCode = GeneratedColumn<String>(
      'customer_code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _customerNameMeta =
      const VerificationMeta('customerName');
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
      'customer_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _customerAddressMeta =
      const VerificationMeta('customerAddress');
  @override
  late final GeneratedColumn<String> customerAddress = GeneratedColumn<String>(
      'customer_address', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _customerPhoneMeta =
      const VerificationMeta('customerPhone');
  @override
  late final GeneratedColumn<String> customerPhone = GeneratedColumn<String>(
      'customer_phone', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
      'brand', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _modelTypeMeta =
      const VerificationMeta('modelType');
  @override
  late final GeneratedColumn<String> modelType = GeneratedColumn<String>(
      'model_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _serialOrImeiMeta =
      const VerificationMeta('serialOrImei');
  @override
  late final GeneratedColumn<String> serialOrImei = GeneratedColumn<String>(
      'serial_or_imei', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _complaintsMeta =
      const VerificationMeta('complaints');
  @override
  late final GeneratedColumn<String> complaints = GeneratedColumn<String>(
      'complaints', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _accessoriesMeta =
      const VerificationMeta('accessories');
  @override
  late final GeneratedColumn<String> accessories = GeneratedColumn<String>(
      'accessories', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _serviceFeeMeta =
      const VerificationMeta('serviceFee');
  @override
  late final GeneratedColumn<int> serviceFee = GeneratedColumn<int>(
      'service_fee', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _sparePartFeeMeta =
      const VerificationMeta('sparePartFee');
  @override
  late final GeneratedColumn<int> sparePartFee = GeneratedColumn<int>(
      'spare_part_fee', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _discountMeta =
      const VerificationMeta('discount');
  @override
  late final GeneratedColumn<int> discount = GeneratedColumn<int>(
      'discount', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _totalAmountMeta =
      const VerificationMeta('totalAmount');
  @override
  late final GeneratedColumn<int> totalAmount = GeneratedColumn<int>(
      'total_amount', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _totalHppMeta =
      const VerificationMeta('totalHpp');
  @override
  late final GeneratedColumn<int> totalHpp = GeneratedColumn<int>(
      'total_hpp', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _totalProfitMeta =
      const VerificationMeta('totalProfit');
  @override
  late final GeneratedColumn<int> totalProfit = GeneratedColumn<int>(
      'total_profit', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _paidDateMeta =
      const VerificationMeta('paidDate');
  @override
  late final GeneratedColumn<DateTime> paidDate = GeneratedColumn<DateTime>(
      'paid_date', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _returnDateMeta =
      const VerificationMeta('returnDate');
  @override
  late final GeneratedColumn<DateTime> returnDate = GeneratedColumn<DateTime>(
      'return_date', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _operatorNameMeta =
      const VerificationMeta('operatorName');
  @override
  late final GeneratedColumn<String> operatorName = GeneratedColumn<String>(
      'operator_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _technicianNameMeta =
      const VerificationMeta('technicianName');
  @override
  late final GeneratedColumn<String> technicianName = GeneratedColumn<String>(
      'technician_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _paymentMethodMeta =
      const VerificationMeta('paymentMethod');
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
      'payment_method', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _statusCodeMeta =
      const VerificationMeta('statusCode');
  @override
  late final GeneratedColumn<String> statusCode = GeneratedColumn<String>(
      'status_code', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _rawStatusMeta =
      const VerificationMeta('rawStatus');
  @override
  late final GeneratedColumn<String> rawStatus = GeneratedColumn<String>(
      'raw_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _importedAtMeta =
      const VerificationMeta('importedAt');
  @override
  late final GeneratedColumn<DateTime> importedAt = GeneratedColumn<DateTime>(
      'imported_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        serviceCode,
        serviceDate,
        customerCode,
        customerName,
        customerAddress,
        customerPhone,
        brand,
        modelType,
        serialOrImei,
        complaints,
        accessories,
        serviceFee,
        sparePartFee,
        discount,
        totalAmount,
        totalHpp,
        totalProfit,
        paidDate,
        returnDate,
        operatorName,
        technicianName,
        paymentMethod,
        statusCode,
        rawStatus,
        importedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'archive_services';
  @override
  VerificationContext validateIntegrity(Insertable<ArchiveService> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('service_code')) {
      context.handle(
          _serviceCodeMeta,
          serviceCode.isAcceptableOrUnknown(
              data['service_code']!, _serviceCodeMeta));
    } else if (isInserting) {
      context.missing(_serviceCodeMeta);
    }
    if (data.containsKey('service_date')) {
      context.handle(
          _serviceDateMeta,
          serviceDate.isAcceptableOrUnknown(
              data['service_date']!, _serviceDateMeta));
    }
    if (data.containsKey('customer_code')) {
      context.handle(
          _customerCodeMeta,
          customerCode.isAcceptableOrUnknown(
              data['customer_code']!, _customerCodeMeta));
    }
    if (data.containsKey('customer_name')) {
      context.handle(
          _customerNameMeta,
          customerName.isAcceptableOrUnknown(
              data['customer_name']!, _customerNameMeta));
    }
    if (data.containsKey('customer_address')) {
      context.handle(
          _customerAddressMeta,
          customerAddress.isAcceptableOrUnknown(
              data['customer_address']!, _customerAddressMeta));
    }
    if (data.containsKey('customer_phone')) {
      context.handle(
          _customerPhoneMeta,
          customerPhone.isAcceptableOrUnknown(
              data['customer_phone']!, _customerPhoneMeta));
    }
    if (data.containsKey('brand')) {
      context.handle(
          _brandMeta, brand.isAcceptableOrUnknown(data['brand']!, _brandMeta));
    }
    if (data.containsKey('model_type')) {
      context.handle(_modelTypeMeta,
          modelType.isAcceptableOrUnknown(data['model_type']!, _modelTypeMeta));
    }
    if (data.containsKey('serial_or_imei')) {
      context.handle(
          _serialOrImeiMeta,
          serialOrImei.isAcceptableOrUnknown(
              data['serial_or_imei']!, _serialOrImeiMeta));
    }
    if (data.containsKey('complaints')) {
      context.handle(
          _complaintsMeta,
          complaints.isAcceptableOrUnknown(
              data['complaints']!, _complaintsMeta));
    }
    if (data.containsKey('accessories')) {
      context.handle(
          _accessoriesMeta,
          accessories.isAcceptableOrUnknown(
              data['accessories']!, _accessoriesMeta));
    }
    if (data.containsKey('service_fee')) {
      context.handle(
          _serviceFeeMeta,
          serviceFee.isAcceptableOrUnknown(
              data['service_fee']!, _serviceFeeMeta));
    }
    if (data.containsKey('spare_part_fee')) {
      context.handle(
          _sparePartFeeMeta,
          sparePartFee.isAcceptableOrUnknown(
              data['spare_part_fee']!, _sparePartFeeMeta));
    }
    if (data.containsKey('discount')) {
      context.handle(_discountMeta,
          discount.isAcceptableOrUnknown(data['discount']!, _discountMeta));
    }
    if (data.containsKey('total_amount')) {
      context.handle(
          _totalAmountMeta,
          totalAmount.isAcceptableOrUnknown(
              data['total_amount']!, _totalAmountMeta));
    }
    if (data.containsKey('total_hpp')) {
      context.handle(_totalHppMeta,
          totalHpp.isAcceptableOrUnknown(data['total_hpp']!, _totalHppMeta));
    }
    if (data.containsKey('total_profit')) {
      context.handle(
          _totalProfitMeta,
          totalProfit.isAcceptableOrUnknown(
              data['total_profit']!, _totalProfitMeta));
    }
    if (data.containsKey('paid_date')) {
      context.handle(_paidDateMeta,
          paidDate.isAcceptableOrUnknown(data['paid_date']!, _paidDateMeta));
    }
    if (data.containsKey('return_date')) {
      context.handle(
          _returnDateMeta,
          returnDate.isAcceptableOrUnknown(
              data['return_date']!, _returnDateMeta));
    }
    if (data.containsKey('operator_name')) {
      context.handle(
          _operatorNameMeta,
          operatorName.isAcceptableOrUnknown(
              data['operator_name']!, _operatorNameMeta));
    }
    if (data.containsKey('technician_name')) {
      context.handle(
          _technicianNameMeta,
          technicianName.isAcceptableOrUnknown(
              data['technician_name']!, _technicianNameMeta));
    }
    if (data.containsKey('payment_method')) {
      context.handle(
          _paymentMethodMeta,
          paymentMethod.isAcceptableOrUnknown(
              data['payment_method']!, _paymentMethodMeta));
    }
    if (data.containsKey('status_code')) {
      context.handle(
          _statusCodeMeta,
          statusCode.isAcceptableOrUnknown(
              data['status_code']!, _statusCodeMeta));
    } else if (isInserting) {
      context.missing(_statusCodeMeta);
    }
    if (data.containsKey('raw_status')) {
      context.handle(_rawStatusMeta,
          rawStatus.isAcceptableOrUnknown(data['raw_status']!, _rawStatusMeta));
    }
    if (data.containsKey('imported_at')) {
      context.handle(
          _importedAtMeta,
          importedAt.isAcceptableOrUnknown(
              data['imported_at']!, _importedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ArchiveService map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ArchiveService(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      serviceCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}service_code'])!,
      serviceDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}service_date']),
      customerCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}customer_code'])!,
      customerName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}customer_name'])!,
      customerAddress: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}customer_address'])!,
      customerPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}customer_phone'])!,
      brand: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}brand'])!,
      modelType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}model_type'])!,
      serialOrImei: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}serial_or_imei'])!,
      complaints: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}complaints'])!,
      accessories: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}accessories'])!,
      serviceFee: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}service_fee'])!,
      sparePartFee: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}spare_part_fee'])!,
      discount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}discount'])!,
      totalAmount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_amount'])!,
      totalHpp: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_hpp'])!,
      totalProfit: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_profit'])!,
      paidDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}paid_date']),
      returnDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}return_date']),
      operatorName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}operator_name'])!,
      technicianName: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}technician_name'])!,
      paymentMethod: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payment_method'])!,
      statusCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status_code'])!,
      rawStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}raw_status'])!,
      importedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}imported_at'])!,
    );
  }

  @override
  $ArchiveServicesTable createAlias(String alias) {
    return $ArchiveServicesTable(attachedDatabase, alias);
  }
}

class ArchiveService extends DataClass implements Insertable<ArchiveService> {
  final int id;
  final String serviceCode;
  final DateTime? serviceDate;
  final String customerCode;
  final String customerName;
  final String customerAddress;
  final String customerPhone;
  final String brand;
  final String modelType;
  final String serialOrImei;
  final String complaints;
  final String accessories;
  final int serviceFee;
  final int sparePartFee;
  final int discount;
  final int totalAmount;
  final int totalHpp;
  final int totalProfit;
  final DateTime? paidDate;
  final DateTime? returnDate;
  final String operatorName;
  final String technicianName;
  final String paymentMethod;
  final String statusCode;
  final String rawStatus;
  final DateTime importedAt;
  const ArchiveService(
      {required this.id,
      required this.serviceCode,
      this.serviceDate,
      required this.customerCode,
      required this.customerName,
      required this.customerAddress,
      required this.customerPhone,
      required this.brand,
      required this.modelType,
      required this.serialOrImei,
      required this.complaints,
      required this.accessories,
      required this.serviceFee,
      required this.sparePartFee,
      required this.discount,
      required this.totalAmount,
      required this.totalHpp,
      required this.totalProfit,
      this.paidDate,
      this.returnDate,
      required this.operatorName,
      required this.technicianName,
      required this.paymentMethod,
      required this.statusCode,
      required this.rawStatus,
      required this.importedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['service_code'] = Variable<String>(serviceCode);
    if (!nullToAbsent || serviceDate != null) {
      map['service_date'] = Variable<DateTime>(serviceDate);
    }
    map['customer_code'] = Variable<String>(customerCode);
    map['customer_name'] = Variable<String>(customerName);
    map['customer_address'] = Variable<String>(customerAddress);
    map['customer_phone'] = Variable<String>(customerPhone);
    map['brand'] = Variable<String>(brand);
    map['model_type'] = Variable<String>(modelType);
    map['serial_or_imei'] = Variable<String>(serialOrImei);
    map['complaints'] = Variable<String>(complaints);
    map['accessories'] = Variable<String>(accessories);
    map['service_fee'] = Variable<int>(serviceFee);
    map['spare_part_fee'] = Variable<int>(sparePartFee);
    map['discount'] = Variable<int>(discount);
    map['total_amount'] = Variable<int>(totalAmount);
    map['total_hpp'] = Variable<int>(totalHpp);
    map['total_profit'] = Variable<int>(totalProfit);
    if (!nullToAbsent || paidDate != null) {
      map['paid_date'] = Variable<DateTime>(paidDate);
    }
    if (!nullToAbsent || returnDate != null) {
      map['return_date'] = Variable<DateTime>(returnDate);
    }
    map['operator_name'] = Variable<String>(operatorName);
    map['technician_name'] = Variable<String>(technicianName);
    map['payment_method'] = Variable<String>(paymentMethod);
    map['status_code'] = Variable<String>(statusCode);
    map['raw_status'] = Variable<String>(rawStatus);
    map['imported_at'] = Variable<DateTime>(importedAt);
    return map;
  }

  ArchiveServicesCompanion toCompanion(bool nullToAbsent) {
    return ArchiveServicesCompanion(
      id: Value(id),
      serviceCode: Value(serviceCode),
      serviceDate: serviceDate == null && nullToAbsent
          ? const Value.absent()
          : Value(serviceDate),
      customerCode: Value(customerCode),
      customerName: Value(customerName),
      customerAddress: Value(customerAddress),
      customerPhone: Value(customerPhone),
      brand: Value(brand),
      modelType: Value(modelType),
      serialOrImei: Value(serialOrImei),
      complaints: Value(complaints),
      accessories: Value(accessories),
      serviceFee: Value(serviceFee),
      sparePartFee: Value(sparePartFee),
      discount: Value(discount),
      totalAmount: Value(totalAmount),
      totalHpp: Value(totalHpp),
      totalProfit: Value(totalProfit),
      paidDate: paidDate == null && nullToAbsent
          ? const Value.absent()
          : Value(paidDate),
      returnDate: returnDate == null && nullToAbsent
          ? const Value.absent()
          : Value(returnDate),
      operatorName: Value(operatorName),
      technicianName: Value(technicianName),
      paymentMethod: Value(paymentMethod),
      statusCode: Value(statusCode),
      rawStatus: Value(rawStatus),
      importedAt: Value(importedAt),
    );
  }

  factory ArchiveService.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ArchiveService(
      id: serializer.fromJson<int>(json['id']),
      serviceCode: serializer.fromJson<String>(json['serviceCode']),
      serviceDate: serializer.fromJson<DateTime?>(json['serviceDate']),
      customerCode: serializer.fromJson<String>(json['customerCode']),
      customerName: serializer.fromJson<String>(json['customerName']),
      customerAddress: serializer.fromJson<String>(json['customerAddress']),
      customerPhone: serializer.fromJson<String>(json['customerPhone']),
      brand: serializer.fromJson<String>(json['brand']),
      modelType: serializer.fromJson<String>(json['modelType']),
      serialOrImei: serializer.fromJson<String>(json['serialOrImei']),
      complaints: serializer.fromJson<String>(json['complaints']),
      accessories: serializer.fromJson<String>(json['accessories']),
      serviceFee: serializer.fromJson<int>(json['serviceFee']),
      sparePartFee: serializer.fromJson<int>(json['sparePartFee']),
      discount: serializer.fromJson<int>(json['discount']),
      totalAmount: serializer.fromJson<int>(json['totalAmount']),
      totalHpp: serializer.fromJson<int>(json['totalHpp']),
      totalProfit: serializer.fromJson<int>(json['totalProfit']),
      paidDate: serializer.fromJson<DateTime?>(json['paidDate']),
      returnDate: serializer.fromJson<DateTime?>(json['returnDate']),
      operatorName: serializer.fromJson<String>(json['operatorName']),
      technicianName: serializer.fromJson<String>(json['technicianName']),
      paymentMethod: serializer.fromJson<String>(json['paymentMethod']),
      statusCode: serializer.fromJson<String>(json['statusCode']),
      rawStatus: serializer.fromJson<String>(json['rawStatus']),
      importedAt: serializer.fromJson<DateTime>(json['importedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'serviceCode': serializer.toJson<String>(serviceCode),
      'serviceDate': serializer.toJson<DateTime?>(serviceDate),
      'customerCode': serializer.toJson<String>(customerCode),
      'customerName': serializer.toJson<String>(customerName),
      'customerAddress': serializer.toJson<String>(customerAddress),
      'customerPhone': serializer.toJson<String>(customerPhone),
      'brand': serializer.toJson<String>(brand),
      'modelType': serializer.toJson<String>(modelType),
      'serialOrImei': serializer.toJson<String>(serialOrImei),
      'complaints': serializer.toJson<String>(complaints),
      'accessories': serializer.toJson<String>(accessories),
      'serviceFee': serializer.toJson<int>(serviceFee),
      'sparePartFee': serializer.toJson<int>(sparePartFee),
      'discount': serializer.toJson<int>(discount),
      'totalAmount': serializer.toJson<int>(totalAmount),
      'totalHpp': serializer.toJson<int>(totalHpp),
      'totalProfit': serializer.toJson<int>(totalProfit),
      'paidDate': serializer.toJson<DateTime?>(paidDate),
      'returnDate': serializer.toJson<DateTime?>(returnDate),
      'operatorName': serializer.toJson<String>(operatorName),
      'technicianName': serializer.toJson<String>(technicianName),
      'paymentMethod': serializer.toJson<String>(paymentMethod),
      'statusCode': serializer.toJson<String>(statusCode),
      'rawStatus': serializer.toJson<String>(rawStatus),
      'importedAt': serializer.toJson<DateTime>(importedAt),
    };
  }

  ArchiveService copyWith(
          {int? id,
          String? serviceCode,
          Value<DateTime?> serviceDate = const Value.absent(),
          String? customerCode,
          String? customerName,
          String? customerAddress,
          String? customerPhone,
          String? brand,
          String? modelType,
          String? serialOrImei,
          String? complaints,
          String? accessories,
          int? serviceFee,
          int? sparePartFee,
          int? discount,
          int? totalAmount,
          int? totalHpp,
          int? totalProfit,
          Value<DateTime?> paidDate = const Value.absent(),
          Value<DateTime?> returnDate = const Value.absent(),
          String? operatorName,
          String? technicianName,
          String? paymentMethod,
          String? statusCode,
          String? rawStatus,
          DateTime? importedAt}) =>
      ArchiveService(
        id: id ?? this.id,
        serviceCode: serviceCode ?? this.serviceCode,
        serviceDate: serviceDate.present ? serviceDate.value : this.serviceDate,
        customerCode: customerCode ?? this.customerCode,
        customerName: customerName ?? this.customerName,
        customerAddress: customerAddress ?? this.customerAddress,
        customerPhone: customerPhone ?? this.customerPhone,
        brand: brand ?? this.brand,
        modelType: modelType ?? this.modelType,
        serialOrImei: serialOrImei ?? this.serialOrImei,
        complaints: complaints ?? this.complaints,
        accessories: accessories ?? this.accessories,
        serviceFee: serviceFee ?? this.serviceFee,
        sparePartFee: sparePartFee ?? this.sparePartFee,
        discount: discount ?? this.discount,
        totalAmount: totalAmount ?? this.totalAmount,
        totalHpp: totalHpp ?? this.totalHpp,
        totalProfit: totalProfit ?? this.totalProfit,
        paidDate: paidDate.present ? paidDate.value : this.paidDate,
        returnDate: returnDate.present ? returnDate.value : this.returnDate,
        operatorName: operatorName ?? this.operatorName,
        technicianName: technicianName ?? this.technicianName,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        statusCode: statusCode ?? this.statusCode,
        rawStatus: rawStatus ?? this.rawStatus,
        importedAt: importedAt ?? this.importedAt,
      );
  ArchiveService copyWithCompanion(ArchiveServicesCompanion data) {
    return ArchiveService(
      id: data.id.present ? data.id.value : this.id,
      serviceCode:
          data.serviceCode.present ? data.serviceCode.value : this.serviceCode,
      serviceDate:
          data.serviceDate.present ? data.serviceDate.value : this.serviceDate,
      customerCode: data.customerCode.present
          ? data.customerCode.value
          : this.customerCode,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      customerAddress: data.customerAddress.present
          ? data.customerAddress.value
          : this.customerAddress,
      customerPhone: data.customerPhone.present
          ? data.customerPhone.value
          : this.customerPhone,
      brand: data.brand.present ? data.brand.value : this.brand,
      modelType: data.modelType.present ? data.modelType.value : this.modelType,
      serialOrImei: data.serialOrImei.present
          ? data.serialOrImei.value
          : this.serialOrImei,
      complaints:
          data.complaints.present ? data.complaints.value : this.complaints,
      accessories:
          data.accessories.present ? data.accessories.value : this.accessories,
      serviceFee:
          data.serviceFee.present ? data.serviceFee.value : this.serviceFee,
      sparePartFee: data.sparePartFee.present
          ? data.sparePartFee.value
          : this.sparePartFee,
      discount: data.discount.present ? data.discount.value : this.discount,
      totalAmount:
          data.totalAmount.present ? data.totalAmount.value : this.totalAmount,
      totalHpp: data.totalHpp.present ? data.totalHpp.value : this.totalHpp,
      totalProfit:
          data.totalProfit.present ? data.totalProfit.value : this.totalProfit,
      paidDate: data.paidDate.present ? data.paidDate.value : this.paidDate,
      returnDate:
          data.returnDate.present ? data.returnDate.value : this.returnDate,
      operatorName: data.operatorName.present
          ? data.operatorName.value
          : this.operatorName,
      technicianName: data.technicianName.present
          ? data.technicianName.value
          : this.technicianName,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      statusCode:
          data.statusCode.present ? data.statusCode.value : this.statusCode,
      rawStatus: data.rawStatus.present ? data.rawStatus.value : this.rawStatus,
      importedAt:
          data.importedAt.present ? data.importedAt.value : this.importedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveService(')
          ..write('id: $id, ')
          ..write('serviceCode: $serviceCode, ')
          ..write('serviceDate: $serviceDate, ')
          ..write('customerCode: $customerCode, ')
          ..write('customerName: $customerName, ')
          ..write('customerAddress: $customerAddress, ')
          ..write('customerPhone: $customerPhone, ')
          ..write('brand: $brand, ')
          ..write('modelType: $modelType, ')
          ..write('serialOrImei: $serialOrImei, ')
          ..write('complaints: $complaints, ')
          ..write('accessories: $accessories, ')
          ..write('serviceFee: $serviceFee, ')
          ..write('sparePartFee: $sparePartFee, ')
          ..write('discount: $discount, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('totalHpp: $totalHpp, ')
          ..write('totalProfit: $totalProfit, ')
          ..write('paidDate: $paidDate, ')
          ..write('returnDate: $returnDate, ')
          ..write('operatorName: $operatorName, ')
          ..write('technicianName: $technicianName, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('statusCode: $statusCode, ')
          ..write('rawStatus: $rawStatus, ')
          ..write('importedAt: $importedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        serviceCode,
        serviceDate,
        customerCode,
        customerName,
        customerAddress,
        customerPhone,
        brand,
        modelType,
        serialOrImei,
        complaints,
        accessories,
        serviceFee,
        sparePartFee,
        discount,
        totalAmount,
        totalHpp,
        totalProfit,
        paidDate,
        returnDate,
        operatorName,
        technicianName,
        paymentMethod,
        statusCode,
        rawStatus,
        importedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ArchiveService &&
          other.id == this.id &&
          other.serviceCode == this.serviceCode &&
          other.serviceDate == this.serviceDate &&
          other.customerCode == this.customerCode &&
          other.customerName == this.customerName &&
          other.customerAddress == this.customerAddress &&
          other.customerPhone == this.customerPhone &&
          other.brand == this.brand &&
          other.modelType == this.modelType &&
          other.serialOrImei == this.serialOrImei &&
          other.complaints == this.complaints &&
          other.accessories == this.accessories &&
          other.serviceFee == this.serviceFee &&
          other.sparePartFee == this.sparePartFee &&
          other.discount == this.discount &&
          other.totalAmount == this.totalAmount &&
          other.totalHpp == this.totalHpp &&
          other.totalProfit == this.totalProfit &&
          other.paidDate == this.paidDate &&
          other.returnDate == this.returnDate &&
          other.operatorName == this.operatorName &&
          other.technicianName == this.technicianName &&
          other.paymentMethod == this.paymentMethod &&
          other.statusCode == this.statusCode &&
          other.rawStatus == this.rawStatus &&
          other.importedAt == this.importedAt);
}

class ArchiveServicesCompanion extends UpdateCompanion<ArchiveService> {
  final Value<int> id;
  final Value<String> serviceCode;
  final Value<DateTime?> serviceDate;
  final Value<String> customerCode;
  final Value<String> customerName;
  final Value<String> customerAddress;
  final Value<String> customerPhone;
  final Value<String> brand;
  final Value<String> modelType;
  final Value<String> serialOrImei;
  final Value<String> complaints;
  final Value<String> accessories;
  final Value<int> serviceFee;
  final Value<int> sparePartFee;
  final Value<int> discount;
  final Value<int> totalAmount;
  final Value<int> totalHpp;
  final Value<int> totalProfit;
  final Value<DateTime?> paidDate;
  final Value<DateTime?> returnDate;
  final Value<String> operatorName;
  final Value<String> technicianName;
  final Value<String> paymentMethod;
  final Value<String> statusCode;
  final Value<String> rawStatus;
  final Value<DateTime> importedAt;
  const ArchiveServicesCompanion({
    this.id = const Value.absent(),
    this.serviceCode = const Value.absent(),
    this.serviceDate = const Value.absent(),
    this.customerCode = const Value.absent(),
    this.customerName = const Value.absent(),
    this.customerAddress = const Value.absent(),
    this.customerPhone = const Value.absent(),
    this.brand = const Value.absent(),
    this.modelType = const Value.absent(),
    this.serialOrImei = const Value.absent(),
    this.complaints = const Value.absent(),
    this.accessories = const Value.absent(),
    this.serviceFee = const Value.absent(),
    this.sparePartFee = const Value.absent(),
    this.discount = const Value.absent(),
    this.totalAmount = const Value.absent(),
    this.totalHpp = const Value.absent(),
    this.totalProfit = const Value.absent(),
    this.paidDate = const Value.absent(),
    this.returnDate = const Value.absent(),
    this.operatorName = const Value.absent(),
    this.technicianName = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.statusCode = const Value.absent(),
    this.rawStatus = const Value.absent(),
    this.importedAt = const Value.absent(),
  });
  ArchiveServicesCompanion.insert({
    this.id = const Value.absent(),
    required String serviceCode,
    this.serviceDate = const Value.absent(),
    this.customerCode = const Value.absent(),
    this.customerName = const Value.absent(),
    this.customerAddress = const Value.absent(),
    this.customerPhone = const Value.absent(),
    this.brand = const Value.absent(),
    this.modelType = const Value.absent(),
    this.serialOrImei = const Value.absent(),
    this.complaints = const Value.absent(),
    this.accessories = const Value.absent(),
    this.serviceFee = const Value.absent(),
    this.sparePartFee = const Value.absent(),
    this.discount = const Value.absent(),
    this.totalAmount = const Value.absent(),
    this.totalHpp = const Value.absent(),
    this.totalProfit = const Value.absent(),
    this.paidDate = const Value.absent(),
    this.returnDate = const Value.absent(),
    this.operatorName = const Value.absent(),
    this.technicianName = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    required String statusCode,
    this.rawStatus = const Value.absent(),
    this.importedAt = const Value.absent(),
  })  : serviceCode = Value(serviceCode),
        statusCode = Value(statusCode);
  static Insertable<ArchiveService> custom({
    Expression<int>? id,
    Expression<String>? serviceCode,
    Expression<DateTime>? serviceDate,
    Expression<String>? customerCode,
    Expression<String>? customerName,
    Expression<String>? customerAddress,
    Expression<String>? customerPhone,
    Expression<String>? brand,
    Expression<String>? modelType,
    Expression<String>? serialOrImei,
    Expression<String>? complaints,
    Expression<String>? accessories,
    Expression<int>? serviceFee,
    Expression<int>? sparePartFee,
    Expression<int>? discount,
    Expression<int>? totalAmount,
    Expression<int>? totalHpp,
    Expression<int>? totalProfit,
    Expression<DateTime>? paidDate,
    Expression<DateTime>? returnDate,
    Expression<String>? operatorName,
    Expression<String>? technicianName,
    Expression<String>? paymentMethod,
    Expression<String>? statusCode,
    Expression<String>? rawStatus,
    Expression<DateTime>? importedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (serviceCode != null) 'service_code': serviceCode,
      if (serviceDate != null) 'service_date': serviceDate,
      if (customerCode != null) 'customer_code': customerCode,
      if (customerName != null) 'customer_name': customerName,
      if (customerAddress != null) 'customer_address': customerAddress,
      if (customerPhone != null) 'customer_phone': customerPhone,
      if (brand != null) 'brand': brand,
      if (modelType != null) 'model_type': modelType,
      if (serialOrImei != null) 'serial_or_imei': serialOrImei,
      if (complaints != null) 'complaints': complaints,
      if (accessories != null) 'accessories': accessories,
      if (serviceFee != null) 'service_fee': serviceFee,
      if (sparePartFee != null) 'spare_part_fee': sparePartFee,
      if (discount != null) 'discount': discount,
      if (totalAmount != null) 'total_amount': totalAmount,
      if (totalHpp != null) 'total_hpp': totalHpp,
      if (totalProfit != null) 'total_profit': totalProfit,
      if (paidDate != null) 'paid_date': paidDate,
      if (returnDate != null) 'return_date': returnDate,
      if (operatorName != null) 'operator_name': operatorName,
      if (technicianName != null) 'technician_name': technicianName,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (statusCode != null) 'status_code': statusCode,
      if (rawStatus != null) 'raw_status': rawStatus,
      if (importedAt != null) 'imported_at': importedAt,
    });
  }

  ArchiveServicesCompanion copyWith(
      {Value<int>? id,
      Value<String>? serviceCode,
      Value<DateTime?>? serviceDate,
      Value<String>? customerCode,
      Value<String>? customerName,
      Value<String>? customerAddress,
      Value<String>? customerPhone,
      Value<String>? brand,
      Value<String>? modelType,
      Value<String>? serialOrImei,
      Value<String>? complaints,
      Value<String>? accessories,
      Value<int>? serviceFee,
      Value<int>? sparePartFee,
      Value<int>? discount,
      Value<int>? totalAmount,
      Value<int>? totalHpp,
      Value<int>? totalProfit,
      Value<DateTime?>? paidDate,
      Value<DateTime?>? returnDate,
      Value<String>? operatorName,
      Value<String>? technicianName,
      Value<String>? paymentMethod,
      Value<String>? statusCode,
      Value<String>? rawStatus,
      Value<DateTime>? importedAt}) {
    return ArchiveServicesCompanion(
      id: id ?? this.id,
      serviceCode: serviceCode ?? this.serviceCode,
      serviceDate: serviceDate ?? this.serviceDate,
      customerCode: customerCode ?? this.customerCode,
      customerName: customerName ?? this.customerName,
      customerAddress: customerAddress ?? this.customerAddress,
      customerPhone: customerPhone ?? this.customerPhone,
      brand: brand ?? this.brand,
      modelType: modelType ?? this.modelType,
      serialOrImei: serialOrImei ?? this.serialOrImei,
      complaints: complaints ?? this.complaints,
      accessories: accessories ?? this.accessories,
      serviceFee: serviceFee ?? this.serviceFee,
      sparePartFee: sparePartFee ?? this.sparePartFee,
      discount: discount ?? this.discount,
      totalAmount: totalAmount ?? this.totalAmount,
      totalHpp: totalHpp ?? this.totalHpp,
      totalProfit: totalProfit ?? this.totalProfit,
      paidDate: paidDate ?? this.paidDate,
      returnDate: returnDate ?? this.returnDate,
      operatorName: operatorName ?? this.operatorName,
      technicianName: technicianName ?? this.technicianName,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      statusCode: statusCode ?? this.statusCode,
      rawStatus: rawStatus ?? this.rawStatus,
      importedAt: importedAt ?? this.importedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (serviceCode.present) {
      map['service_code'] = Variable<String>(serviceCode.value);
    }
    if (serviceDate.present) {
      map['service_date'] = Variable<DateTime>(serviceDate.value);
    }
    if (customerCode.present) {
      map['customer_code'] = Variable<String>(customerCode.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (customerAddress.present) {
      map['customer_address'] = Variable<String>(customerAddress.value);
    }
    if (customerPhone.present) {
      map['customer_phone'] = Variable<String>(customerPhone.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (modelType.present) {
      map['model_type'] = Variable<String>(modelType.value);
    }
    if (serialOrImei.present) {
      map['serial_or_imei'] = Variable<String>(serialOrImei.value);
    }
    if (complaints.present) {
      map['complaints'] = Variable<String>(complaints.value);
    }
    if (accessories.present) {
      map['accessories'] = Variable<String>(accessories.value);
    }
    if (serviceFee.present) {
      map['service_fee'] = Variable<int>(serviceFee.value);
    }
    if (sparePartFee.present) {
      map['spare_part_fee'] = Variable<int>(sparePartFee.value);
    }
    if (discount.present) {
      map['discount'] = Variable<int>(discount.value);
    }
    if (totalAmount.present) {
      map['total_amount'] = Variable<int>(totalAmount.value);
    }
    if (totalHpp.present) {
      map['total_hpp'] = Variable<int>(totalHpp.value);
    }
    if (totalProfit.present) {
      map['total_profit'] = Variable<int>(totalProfit.value);
    }
    if (paidDate.present) {
      map['paid_date'] = Variable<DateTime>(paidDate.value);
    }
    if (returnDate.present) {
      map['return_date'] = Variable<DateTime>(returnDate.value);
    }
    if (operatorName.present) {
      map['operator_name'] = Variable<String>(operatorName.value);
    }
    if (technicianName.present) {
      map['technician_name'] = Variable<String>(technicianName.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (statusCode.present) {
      map['status_code'] = Variable<String>(statusCode.value);
    }
    if (rawStatus.present) {
      map['raw_status'] = Variable<String>(rawStatus.value);
    }
    if (importedAt.present) {
      map['imported_at'] = Variable<DateTime>(importedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveServicesCompanion(')
          ..write('id: $id, ')
          ..write('serviceCode: $serviceCode, ')
          ..write('serviceDate: $serviceDate, ')
          ..write('customerCode: $customerCode, ')
          ..write('customerName: $customerName, ')
          ..write('customerAddress: $customerAddress, ')
          ..write('customerPhone: $customerPhone, ')
          ..write('brand: $brand, ')
          ..write('modelType: $modelType, ')
          ..write('serialOrImei: $serialOrImei, ')
          ..write('complaints: $complaints, ')
          ..write('accessories: $accessories, ')
          ..write('serviceFee: $serviceFee, ')
          ..write('sparePartFee: $sparePartFee, ')
          ..write('discount: $discount, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('totalHpp: $totalHpp, ')
          ..write('totalProfit: $totalProfit, ')
          ..write('paidDate: $paidDate, ')
          ..write('returnDate: $returnDate, ')
          ..write('operatorName: $operatorName, ')
          ..write('technicianName: $technicianName, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('statusCode: $statusCode, ')
          ..write('rawStatus: $rawStatus, ')
          ..write('importedAt: $importedAt')
          ..write(')'))
        .toString();
  }
}

class $ArchiveServiceItemsTable extends ArchiveServiceItems
    with TableInfo<$ArchiveServiceItemsTable, ArchiveServiceItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArchiveServiceItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _serviceCodeMeta =
      const VerificationMeta('serviceCode');
  @override
  late final GeneratedColumn<String> serviceCode = GeneratedColumn<String>(
      'service_code', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _itemCodeMeta =
      const VerificationMeta('itemCode');
  @override
  late final GeneratedColumn<String> itemCode = GeneratedColumn<String>(
      'item_code', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _itemNameMeta =
      const VerificationMeta('itemName');
  @override
  late final GeneratedColumn<String> itemName = GeneratedColumn<String>(
      'item_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _qtyMeta = const VerificationMeta('qty');
  @override
  late final GeneratedColumn<double> qty = GeneratedColumn<double>(
      'qty', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _unitPriceMeta =
      const VerificationMeta('unitPrice');
  @override
  late final GeneratedColumn<int> unitPrice = GeneratedColumn<int>(
      'unit_price', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
      'amount', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _hppMeta = const VerificationMeta('hpp');
  @override
  late final GeneratedColumn<int> hpp = GeneratedColumn<int>(
      'hpp', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _profitMeta = const VerificationMeta('profit');
  @override
  late final GeneratedColumn<int> profit = GeneratedColumn<int>(
      'profit', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('BARANG'));
  static const VerificationMeta _locationMeta =
      const VerificationMeta('location');
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
      'location', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('TOKO'));
  static const VerificationMeta _importedAtMeta =
      const VerificationMeta('importedAt');
  @override
  late final GeneratedColumn<DateTime> importedAt = GeneratedColumn<DateTime>(
      'imported_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        serviceCode,
        itemCode,
        itemName,
        qty,
        unitPrice,
        amount,
        hpp,
        profit,
        kind,
        location,
        importedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'archive_service_items';
  @override
  VerificationContext validateIntegrity(Insertable<ArchiveServiceItem> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('service_code')) {
      context.handle(
          _serviceCodeMeta,
          serviceCode.isAcceptableOrUnknown(
              data['service_code']!, _serviceCodeMeta));
    } else if (isInserting) {
      context.missing(_serviceCodeMeta);
    }
    if (data.containsKey('item_code')) {
      context.handle(_itemCodeMeta,
          itemCode.isAcceptableOrUnknown(data['item_code']!, _itemCodeMeta));
    }
    if (data.containsKey('item_name')) {
      context.handle(_itemNameMeta,
          itemName.isAcceptableOrUnknown(data['item_name']!, _itemNameMeta));
    }
    if (data.containsKey('qty')) {
      context.handle(
          _qtyMeta, qty.isAcceptableOrUnknown(data['qty']!, _qtyMeta));
    }
    if (data.containsKey('unit_price')) {
      context.handle(_unitPriceMeta,
          unitPrice.isAcceptableOrUnknown(data['unit_price']!, _unitPriceMeta));
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    }
    if (data.containsKey('hpp')) {
      context.handle(
          _hppMeta, hpp.isAcceptableOrUnknown(data['hpp']!, _hppMeta));
    }
    if (data.containsKey('profit')) {
      context.handle(_profitMeta,
          profit.isAcceptableOrUnknown(data['profit']!, _profitMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    }
    if (data.containsKey('location')) {
      context.handle(_locationMeta,
          location.isAcceptableOrUnknown(data['location']!, _locationMeta));
    }
    if (data.containsKey('imported_at')) {
      context.handle(
          _importedAtMeta,
          importedAt.isAcceptableOrUnknown(
              data['imported_at']!, _importedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ArchiveServiceItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ArchiveServiceItem(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      serviceCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}service_code'])!,
      itemCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_code'])!,
      itemName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_name'])!,
      qty: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}qty'])!,
      unitPrice: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}unit_price'])!,
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount'])!,
      hpp: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}hpp'])!,
      profit: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}profit'])!,
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      location: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}location'])!,
      importedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}imported_at'])!,
    );
  }

  @override
  $ArchiveServiceItemsTable createAlias(String alias) {
    return $ArchiveServiceItemsTable(attachedDatabase, alias);
  }
}

class ArchiveServiceItem extends DataClass
    implements Insertable<ArchiveServiceItem> {
  final int id;
  final String serviceCode;
  final String itemCode;
  final String itemName;
  final double qty;
  final int unitPrice;
  final int amount;
  final int hpp;
  final int profit;
  final String kind;
  final String location;
  final DateTime importedAt;
  const ArchiveServiceItem(
      {required this.id,
      required this.serviceCode,
      required this.itemCode,
      required this.itemName,
      required this.qty,
      required this.unitPrice,
      required this.amount,
      required this.hpp,
      required this.profit,
      required this.kind,
      required this.location,
      required this.importedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['service_code'] = Variable<String>(serviceCode);
    map['item_code'] = Variable<String>(itemCode);
    map['item_name'] = Variable<String>(itemName);
    map['qty'] = Variable<double>(qty);
    map['unit_price'] = Variable<int>(unitPrice);
    map['amount'] = Variable<int>(amount);
    map['hpp'] = Variable<int>(hpp);
    map['profit'] = Variable<int>(profit);
    map['kind'] = Variable<String>(kind);
    map['location'] = Variable<String>(location);
    map['imported_at'] = Variable<DateTime>(importedAt);
    return map;
  }

  ArchiveServiceItemsCompanion toCompanion(bool nullToAbsent) {
    return ArchiveServiceItemsCompanion(
      id: Value(id),
      serviceCode: Value(serviceCode),
      itemCode: Value(itemCode),
      itemName: Value(itemName),
      qty: Value(qty),
      unitPrice: Value(unitPrice),
      amount: Value(amount),
      hpp: Value(hpp),
      profit: Value(profit),
      kind: Value(kind),
      location: Value(location),
      importedAt: Value(importedAt),
    );
  }

  factory ArchiveServiceItem.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ArchiveServiceItem(
      id: serializer.fromJson<int>(json['id']),
      serviceCode: serializer.fromJson<String>(json['serviceCode']),
      itemCode: serializer.fromJson<String>(json['itemCode']),
      itemName: serializer.fromJson<String>(json['itemName']),
      qty: serializer.fromJson<double>(json['qty']),
      unitPrice: serializer.fromJson<int>(json['unitPrice']),
      amount: serializer.fromJson<int>(json['amount']),
      hpp: serializer.fromJson<int>(json['hpp']),
      profit: serializer.fromJson<int>(json['profit']),
      kind: serializer.fromJson<String>(json['kind']),
      location: serializer.fromJson<String>(json['location']),
      importedAt: serializer.fromJson<DateTime>(json['importedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'serviceCode': serializer.toJson<String>(serviceCode),
      'itemCode': serializer.toJson<String>(itemCode),
      'itemName': serializer.toJson<String>(itemName),
      'qty': serializer.toJson<double>(qty),
      'unitPrice': serializer.toJson<int>(unitPrice),
      'amount': serializer.toJson<int>(amount),
      'hpp': serializer.toJson<int>(hpp),
      'profit': serializer.toJson<int>(profit),
      'kind': serializer.toJson<String>(kind),
      'location': serializer.toJson<String>(location),
      'importedAt': serializer.toJson<DateTime>(importedAt),
    };
  }

  ArchiveServiceItem copyWith(
          {int? id,
          String? serviceCode,
          String? itemCode,
          String? itemName,
          double? qty,
          int? unitPrice,
          int? amount,
          int? hpp,
          int? profit,
          String? kind,
          String? location,
          DateTime? importedAt}) =>
      ArchiveServiceItem(
        id: id ?? this.id,
        serviceCode: serviceCode ?? this.serviceCode,
        itemCode: itemCode ?? this.itemCode,
        itemName: itemName ?? this.itemName,
        qty: qty ?? this.qty,
        unitPrice: unitPrice ?? this.unitPrice,
        amount: amount ?? this.amount,
        hpp: hpp ?? this.hpp,
        profit: profit ?? this.profit,
        kind: kind ?? this.kind,
        location: location ?? this.location,
        importedAt: importedAt ?? this.importedAt,
      );
  ArchiveServiceItem copyWithCompanion(ArchiveServiceItemsCompanion data) {
    return ArchiveServiceItem(
      id: data.id.present ? data.id.value : this.id,
      serviceCode:
          data.serviceCode.present ? data.serviceCode.value : this.serviceCode,
      itemCode: data.itemCode.present ? data.itemCode.value : this.itemCode,
      itemName: data.itemName.present ? data.itemName.value : this.itemName,
      qty: data.qty.present ? data.qty.value : this.qty,
      unitPrice: data.unitPrice.present ? data.unitPrice.value : this.unitPrice,
      amount: data.amount.present ? data.amount.value : this.amount,
      hpp: data.hpp.present ? data.hpp.value : this.hpp,
      profit: data.profit.present ? data.profit.value : this.profit,
      kind: data.kind.present ? data.kind.value : this.kind,
      location: data.location.present ? data.location.value : this.location,
      importedAt:
          data.importedAt.present ? data.importedAt.value : this.importedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveServiceItem(')
          ..write('id: $id, ')
          ..write('serviceCode: $serviceCode, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('qty: $qty, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('amount: $amount, ')
          ..write('hpp: $hpp, ')
          ..write('profit: $profit, ')
          ..write('kind: $kind, ')
          ..write('location: $location, ')
          ..write('importedAt: $importedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, serviceCode, itemCode, itemName, qty,
      unitPrice, amount, hpp, profit, kind, location, importedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ArchiveServiceItem &&
          other.id == this.id &&
          other.serviceCode == this.serviceCode &&
          other.itemCode == this.itemCode &&
          other.itemName == this.itemName &&
          other.qty == this.qty &&
          other.unitPrice == this.unitPrice &&
          other.amount == this.amount &&
          other.hpp == this.hpp &&
          other.profit == this.profit &&
          other.kind == this.kind &&
          other.location == this.location &&
          other.importedAt == this.importedAt);
}

class ArchiveServiceItemsCompanion extends UpdateCompanion<ArchiveServiceItem> {
  final Value<int> id;
  final Value<String> serviceCode;
  final Value<String> itemCode;
  final Value<String> itemName;
  final Value<double> qty;
  final Value<int> unitPrice;
  final Value<int> amount;
  final Value<int> hpp;
  final Value<int> profit;
  final Value<String> kind;
  final Value<String> location;
  final Value<DateTime> importedAt;
  const ArchiveServiceItemsCompanion({
    this.id = const Value.absent(),
    this.serviceCode = const Value.absent(),
    this.itemCode = const Value.absent(),
    this.itemName = const Value.absent(),
    this.qty = const Value.absent(),
    this.unitPrice = const Value.absent(),
    this.amount = const Value.absent(),
    this.hpp = const Value.absent(),
    this.profit = const Value.absent(),
    this.kind = const Value.absent(),
    this.location = const Value.absent(),
    this.importedAt = const Value.absent(),
  });
  ArchiveServiceItemsCompanion.insert({
    this.id = const Value.absent(),
    required String serviceCode,
    this.itemCode = const Value.absent(),
    this.itemName = const Value.absent(),
    this.qty = const Value.absent(),
    this.unitPrice = const Value.absent(),
    this.amount = const Value.absent(),
    this.hpp = const Value.absent(),
    this.profit = const Value.absent(),
    this.kind = const Value.absent(),
    this.location = const Value.absent(),
    this.importedAt = const Value.absent(),
  }) : serviceCode = Value(serviceCode);
  static Insertable<ArchiveServiceItem> custom({
    Expression<int>? id,
    Expression<String>? serviceCode,
    Expression<String>? itemCode,
    Expression<String>? itemName,
    Expression<double>? qty,
    Expression<int>? unitPrice,
    Expression<int>? amount,
    Expression<int>? hpp,
    Expression<int>? profit,
    Expression<String>? kind,
    Expression<String>? location,
    Expression<DateTime>? importedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (serviceCode != null) 'service_code': serviceCode,
      if (itemCode != null) 'item_code': itemCode,
      if (itemName != null) 'item_name': itemName,
      if (qty != null) 'qty': qty,
      if (unitPrice != null) 'unit_price': unitPrice,
      if (amount != null) 'amount': amount,
      if (hpp != null) 'hpp': hpp,
      if (profit != null) 'profit': profit,
      if (kind != null) 'kind': kind,
      if (location != null) 'location': location,
      if (importedAt != null) 'imported_at': importedAt,
    });
  }

  ArchiveServiceItemsCompanion copyWith(
      {Value<int>? id,
      Value<String>? serviceCode,
      Value<String>? itemCode,
      Value<String>? itemName,
      Value<double>? qty,
      Value<int>? unitPrice,
      Value<int>? amount,
      Value<int>? hpp,
      Value<int>? profit,
      Value<String>? kind,
      Value<String>? location,
      Value<DateTime>? importedAt}) {
    return ArchiveServiceItemsCompanion(
      id: id ?? this.id,
      serviceCode: serviceCode ?? this.serviceCode,
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      qty: qty ?? this.qty,
      unitPrice: unitPrice ?? this.unitPrice,
      amount: amount ?? this.amount,
      hpp: hpp ?? this.hpp,
      profit: profit ?? this.profit,
      kind: kind ?? this.kind,
      location: location ?? this.location,
      importedAt: importedAt ?? this.importedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (serviceCode.present) {
      map['service_code'] = Variable<String>(serviceCode.value);
    }
    if (itemCode.present) {
      map['item_code'] = Variable<String>(itemCode.value);
    }
    if (itemName.present) {
      map['item_name'] = Variable<String>(itemName.value);
    }
    if (qty.present) {
      map['qty'] = Variable<double>(qty.value);
    }
    if (unitPrice.present) {
      map['unit_price'] = Variable<int>(unitPrice.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (hpp.present) {
      map['hpp'] = Variable<int>(hpp.value);
    }
    if (profit.present) {
      map['profit'] = Variable<int>(profit.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (importedAt.present) {
      map['imported_at'] = Variable<DateTime>(importedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveServiceItemsCompanion(')
          ..write('id: $id, ')
          ..write('serviceCode: $serviceCode, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('qty: $qty, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('amount: $amount, ')
          ..write('hpp: $hpp, ')
          ..write('profit: $profit, ')
          ..write('kind: $kind, ')
          ..write('location: $location, ')
          ..write('importedAt: $importedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $UsersTable users = $UsersTable(this);
  late final $ServiceOrdersTable serviceOrders = $ServiceOrdersTable(this);
  late final $ServiceLogsTable serviceLogs = $ServiceLogsTable(this);
  late final $ArchiveCustomersTable archiveCustomers =
      $ArchiveCustomersTable(this);
  late final $ArchiveServicesTable archiveServices =
      $ArchiveServicesTable(this);
  late final $ArchiveServiceItemsTable archiveServiceItems =
      $ArchiveServiceItemsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        users,
        serviceOrders,
        serviceLogs,
        archiveCustomers,
        archiveServices,
        archiveServiceItems
      ];
}

typedef $$UsersTableCreateCompanionBuilder = UsersCompanion Function({
  Value<int> id,
  required String name,
  required String role,
  required String pinHash,
  Value<bool> isActive,
  Value<DateTime> createdAt,
});
typedef $$UsersTableUpdateCompanionBuilder = UsersCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> role,
  Value<String> pinHash,
  Value<bool> isActive,
  Value<DateTime> createdAt,
});

class $$UsersTableFilterComposer extends Composer<_$AppDatabase, $UsersTable> {
  $$UsersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get role => $composableBuilder(
      column: $table.role, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pinHash => $composableBuilder(
      column: $table.pinHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$UsersTableOrderingComposer
    extends Composer<_$AppDatabase, $UsersTable> {
  $$UsersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get role => $composableBuilder(
      column: $table.role, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pinHash => $composableBuilder(
      column: $table.pinHash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$UsersTableAnnotationComposer
    extends Composer<_$AppDatabase, $UsersTable> {
  $$UsersTableAnnotationComposer({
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

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get pinHash =>
      $composableBuilder(column: $table.pinHash, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$UsersTableTableManager extends RootTableManager<
    _$AppDatabase,
    $UsersTable,
    User,
    $$UsersTableFilterComposer,
    $$UsersTableOrderingComposer,
    $$UsersTableAnnotationComposer,
    $$UsersTableCreateCompanionBuilder,
    $$UsersTableUpdateCompanionBuilder,
    (User, BaseReferences<_$AppDatabase, $UsersTable, User>),
    User,
    PrefetchHooks Function()> {
  $$UsersTableTableManager(_$AppDatabase db, $UsersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UsersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UsersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UsersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> role = const Value.absent(),
            Value<String> pinHash = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              UsersCompanion(
            id: id,
            name: name,
            role: role,
            pinHash: pinHash,
            isActive: isActive,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            required String role,
            required String pinHash,
            Value<bool> isActive = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              UsersCompanion.insert(
            id: id,
            name: name,
            role: role,
            pinHash: pinHash,
            isActive: isActive,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$UsersTable, User>(table),
                    BaseReferences<_$AppDatabase, $UsersTable, User>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$UsersTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $UsersTable,
    User,
    $$UsersTableFilterComposer,
    $$UsersTableOrderingComposer,
    $$UsersTableAnnotationComposer,
    $$UsersTableCreateCompanionBuilder,
    $$UsersTableUpdateCompanionBuilder,
    (User, BaseReferences<_$AppDatabase, $UsersTable, User>),
    User,
    PrefetchHooks Function()>;
typedef $$ServiceOrdersTableCreateCompanionBuilder = ServiceOrdersCompanion
    Function({
  Value<int> id,
  required String syncUuid,
  required String serviceCode,
  required String customerName,
  Value<String> customerPhone,
  required String deviceType,
  required String brandModel,
  Value<String> serialNumber,
  Value<String> accessories,
  Value<String> physicalCondition,
  required String complaint,
  Value<String> diagnosis,
  Value<String> repairAction,
  Value<String> status,
  Value<String> cancelReason,
  Value<String> cancelNote,
  Value<int> estimatedCost,
  Value<int> finalCost,
  Value<int> internalCost,
  Value<String> paymentMethod,
  Value<String> technicianName,
  Value<String> receivedByName,
  Value<String> pickedUpBy,
  Value<String> notes,
  required DateTime receivedAt,
  Value<DateTime?> checkStartedAt,
  Value<DateTime?> checkAlarmAt,
  Value<DateTime?> checkFollowupAt,
  Value<DateTime?> workStartedAt,
  Value<DateTime?> workDeadlineAt,
  Value<DateTime?> completedAt,
  Value<DateTime?> pickupDeadlineAt,
  Value<DateTime?> pickedUpAt,
  Value<DateTime?> cancelledAt,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});
typedef $$ServiceOrdersTableUpdateCompanionBuilder = ServiceOrdersCompanion
    Function({
  Value<int> id,
  Value<String> syncUuid,
  Value<String> serviceCode,
  Value<String> customerName,
  Value<String> customerPhone,
  Value<String> deviceType,
  Value<String> brandModel,
  Value<String> serialNumber,
  Value<String> accessories,
  Value<String> physicalCondition,
  Value<String> complaint,
  Value<String> diagnosis,
  Value<String> repairAction,
  Value<String> status,
  Value<String> cancelReason,
  Value<String> cancelNote,
  Value<int> estimatedCost,
  Value<int> finalCost,
  Value<int> internalCost,
  Value<String> paymentMethod,
  Value<String> technicianName,
  Value<String> receivedByName,
  Value<String> pickedUpBy,
  Value<String> notes,
  Value<DateTime> receivedAt,
  Value<DateTime?> checkStartedAt,
  Value<DateTime?> checkAlarmAt,
  Value<DateTime?> checkFollowupAt,
  Value<DateTime?> workStartedAt,
  Value<DateTime?> workDeadlineAt,
  Value<DateTime?> completedAt,
  Value<DateTime?> pickupDeadlineAt,
  Value<DateTime?> pickedUpAt,
  Value<DateTime?> cancelledAt,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

class $$ServiceOrdersTableFilterComposer
    extends Composer<_$AppDatabase, $ServiceOrdersTable> {
  $$ServiceOrdersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncUuid => $composableBuilder(
      column: $table.syncUuid, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerName => $composableBuilder(
      column: $table.customerName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerPhone => $composableBuilder(
      column: $table.customerPhone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceType => $composableBuilder(
      column: $table.deviceType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get brandModel => $composableBuilder(
      column: $table.brandModel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serialNumber => $composableBuilder(
      column: $table.serialNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accessories => $composableBuilder(
      column: $table.accessories, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get physicalCondition => $composableBuilder(
      column: $table.physicalCondition,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get complaint => $composableBuilder(
      column: $table.complaint, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get diagnosis => $composableBuilder(
      column: $table.diagnosis, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get repairAction => $composableBuilder(
      column: $table.repairAction, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cancelReason => $composableBuilder(
      column: $table.cancelReason, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cancelNote => $composableBuilder(
      column: $table.cancelNote, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get estimatedCost => $composableBuilder(
      column: $table.estimatedCost, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get finalCost => $composableBuilder(
      column: $table.finalCost, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get internalCost => $composableBuilder(
      column: $table.internalCost, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get technicianName => $composableBuilder(
      column: $table.technicianName,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get receivedByName => $composableBuilder(
      column: $table.receivedByName,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pickedUpBy => $composableBuilder(
      column: $table.pickedUpBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get receivedAt => $composableBuilder(
      column: $table.receivedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get checkStartedAt => $composableBuilder(
      column: $table.checkStartedAt,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get checkAlarmAt => $composableBuilder(
      column: $table.checkAlarmAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get checkFollowupAt => $composableBuilder(
      column: $table.checkFollowupAt,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get workStartedAt => $composableBuilder(
      column: $table.workStartedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get workDeadlineAt => $composableBuilder(
      column: $table.workDeadlineAt,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get pickupDeadlineAt => $composableBuilder(
      column: $table.pickupDeadlineAt,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get pickedUpAt => $composableBuilder(
      column: $table.pickedUpAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get cancelledAt => $composableBuilder(
      column: $table.cancelledAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ServiceOrdersTableOrderingComposer
    extends Composer<_$AppDatabase, $ServiceOrdersTable> {
  $$ServiceOrdersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncUuid => $composableBuilder(
      column: $table.syncUuid, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerName => $composableBuilder(
      column: $table.customerName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerPhone => $composableBuilder(
      column: $table.customerPhone,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceType => $composableBuilder(
      column: $table.deviceType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get brandModel => $composableBuilder(
      column: $table.brandModel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serialNumber => $composableBuilder(
      column: $table.serialNumber,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accessories => $composableBuilder(
      column: $table.accessories, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get physicalCondition => $composableBuilder(
      column: $table.physicalCondition,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get complaint => $composableBuilder(
      column: $table.complaint, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get diagnosis => $composableBuilder(
      column: $table.diagnosis, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get repairAction => $composableBuilder(
      column: $table.repairAction,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cancelReason => $composableBuilder(
      column: $table.cancelReason,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cancelNote => $composableBuilder(
      column: $table.cancelNote, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get estimatedCost => $composableBuilder(
      column: $table.estimatedCost,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get finalCost => $composableBuilder(
      column: $table.finalCost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get internalCost => $composableBuilder(
      column: $table.internalCost,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get technicianName => $composableBuilder(
      column: $table.technicianName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get receivedByName => $composableBuilder(
      column: $table.receivedByName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pickedUpBy => $composableBuilder(
      column: $table.pickedUpBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get receivedAt => $composableBuilder(
      column: $table.receivedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get checkStartedAt => $composableBuilder(
      column: $table.checkStartedAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get checkAlarmAt => $composableBuilder(
      column: $table.checkAlarmAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get checkFollowupAt => $composableBuilder(
      column: $table.checkFollowupAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get workStartedAt => $composableBuilder(
      column: $table.workStartedAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get workDeadlineAt => $composableBuilder(
      column: $table.workDeadlineAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get pickupDeadlineAt => $composableBuilder(
      column: $table.pickupDeadlineAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get pickedUpAt => $composableBuilder(
      column: $table.pickedUpAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get cancelledAt => $composableBuilder(
      column: $table.cancelledAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ServiceOrdersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ServiceOrdersTable> {
  $$ServiceOrdersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get syncUuid =>
      $composableBuilder(column: $table.syncUuid, builder: (column) => column);

  GeneratedColumn<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
      column: $table.customerName, builder: (column) => column);

  GeneratedColumn<String> get customerPhone => $composableBuilder(
      column: $table.customerPhone, builder: (column) => column);

  GeneratedColumn<String> get deviceType => $composableBuilder(
      column: $table.deviceType, builder: (column) => column);

  GeneratedColumn<String> get brandModel => $composableBuilder(
      column: $table.brandModel, builder: (column) => column);

  GeneratedColumn<String> get serialNumber => $composableBuilder(
      column: $table.serialNumber, builder: (column) => column);

  GeneratedColumn<String> get accessories => $composableBuilder(
      column: $table.accessories, builder: (column) => column);

  GeneratedColumn<String> get physicalCondition => $composableBuilder(
      column: $table.physicalCondition, builder: (column) => column);

  GeneratedColumn<String> get complaint =>
      $composableBuilder(column: $table.complaint, builder: (column) => column);

  GeneratedColumn<String> get diagnosis =>
      $composableBuilder(column: $table.diagnosis, builder: (column) => column);

  GeneratedColumn<String> get repairAction => $composableBuilder(
      column: $table.repairAction, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get cancelReason => $composableBuilder(
      column: $table.cancelReason, builder: (column) => column);

  GeneratedColumn<String> get cancelNote => $composableBuilder(
      column: $table.cancelNote, builder: (column) => column);

  GeneratedColumn<int> get estimatedCost => $composableBuilder(
      column: $table.estimatedCost, builder: (column) => column);

  GeneratedColumn<int> get finalCost =>
      $composableBuilder(column: $table.finalCost, builder: (column) => column);

  GeneratedColumn<int> get internalCost => $composableBuilder(
      column: $table.internalCost, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod, builder: (column) => column);

  GeneratedColumn<String> get technicianName => $composableBuilder(
      column: $table.technicianName, builder: (column) => column);

  GeneratedColumn<String> get receivedByName => $composableBuilder(
      column: $table.receivedByName, builder: (column) => column);

  GeneratedColumn<String> get pickedUpBy => $composableBuilder(
      column: $table.pickedUpBy, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get receivedAt => $composableBuilder(
      column: $table.receivedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get checkStartedAt => $composableBuilder(
      column: $table.checkStartedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get checkAlarmAt => $composableBuilder(
      column: $table.checkAlarmAt, builder: (column) => column);

  GeneratedColumn<DateTime> get checkFollowupAt => $composableBuilder(
      column: $table.checkFollowupAt, builder: (column) => column);

  GeneratedColumn<DateTime> get workStartedAt => $composableBuilder(
      column: $table.workStartedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get workDeadlineAt => $composableBuilder(
      column: $table.workDeadlineAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get pickupDeadlineAt => $composableBuilder(
      column: $table.pickupDeadlineAt, builder: (column) => column);

  GeneratedColumn<DateTime> get pickedUpAt => $composableBuilder(
      column: $table.pickedUpAt, builder: (column) => column);

  GeneratedColumn<DateTime> get cancelledAt => $composableBuilder(
      column: $table.cancelledAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ServiceOrdersTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ServiceOrdersTable,
    ServiceOrder,
    $$ServiceOrdersTableFilterComposer,
    $$ServiceOrdersTableOrderingComposer,
    $$ServiceOrdersTableAnnotationComposer,
    $$ServiceOrdersTableCreateCompanionBuilder,
    $$ServiceOrdersTableUpdateCompanionBuilder,
    (
      ServiceOrder,
      BaseReferences<_$AppDatabase, $ServiceOrdersTable, ServiceOrder>
    ),
    ServiceOrder,
    PrefetchHooks Function()> {
  $$ServiceOrdersTableTableManager(_$AppDatabase db, $ServiceOrdersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServiceOrdersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServiceOrdersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServiceOrdersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> syncUuid = const Value.absent(),
            Value<String> serviceCode = const Value.absent(),
            Value<String> customerName = const Value.absent(),
            Value<String> customerPhone = const Value.absent(),
            Value<String> deviceType = const Value.absent(),
            Value<String> brandModel = const Value.absent(),
            Value<String> serialNumber = const Value.absent(),
            Value<String> accessories = const Value.absent(),
            Value<String> physicalCondition = const Value.absent(),
            Value<String> complaint = const Value.absent(),
            Value<String> diagnosis = const Value.absent(),
            Value<String> repairAction = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String> cancelReason = const Value.absent(),
            Value<String> cancelNote = const Value.absent(),
            Value<int> estimatedCost = const Value.absent(),
            Value<int> finalCost = const Value.absent(),
            Value<int> internalCost = const Value.absent(),
            Value<String> paymentMethod = const Value.absent(),
            Value<String> technicianName = const Value.absent(),
            Value<String> receivedByName = const Value.absent(),
            Value<String> pickedUpBy = const Value.absent(),
            Value<String> notes = const Value.absent(),
            Value<DateTime> receivedAt = const Value.absent(),
            Value<DateTime?> checkStartedAt = const Value.absent(),
            Value<DateTime?> checkAlarmAt = const Value.absent(),
            Value<DateTime?> checkFollowupAt = const Value.absent(),
            Value<DateTime?> workStartedAt = const Value.absent(),
            Value<DateTime?> workDeadlineAt = const Value.absent(),
            Value<DateTime?> completedAt = const Value.absent(),
            Value<DateTime?> pickupDeadlineAt = const Value.absent(),
            Value<DateTime?> pickedUpAt = const Value.absent(),
            Value<DateTime?> cancelledAt = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              ServiceOrdersCompanion(
            id: id,
            syncUuid: syncUuid,
            serviceCode: serviceCode,
            customerName: customerName,
            customerPhone: customerPhone,
            deviceType: deviceType,
            brandModel: brandModel,
            serialNumber: serialNumber,
            accessories: accessories,
            physicalCondition: physicalCondition,
            complaint: complaint,
            diagnosis: diagnosis,
            repairAction: repairAction,
            status: status,
            cancelReason: cancelReason,
            cancelNote: cancelNote,
            estimatedCost: estimatedCost,
            finalCost: finalCost,
            internalCost: internalCost,
            paymentMethod: paymentMethod,
            technicianName: technicianName,
            receivedByName: receivedByName,
            pickedUpBy: pickedUpBy,
            notes: notes,
            receivedAt: receivedAt,
            checkStartedAt: checkStartedAt,
            checkAlarmAt: checkAlarmAt,
            checkFollowupAt: checkFollowupAt,
            workStartedAt: workStartedAt,
            workDeadlineAt: workDeadlineAt,
            completedAt: completedAt,
            pickupDeadlineAt: pickupDeadlineAt,
            pickedUpAt: pickedUpAt,
            cancelledAt: cancelledAt,
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String syncUuid,
            required String serviceCode,
            required String customerName,
            Value<String> customerPhone = const Value.absent(),
            required String deviceType,
            required String brandModel,
            Value<String> serialNumber = const Value.absent(),
            Value<String> accessories = const Value.absent(),
            Value<String> physicalCondition = const Value.absent(),
            required String complaint,
            Value<String> diagnosis = const Value.absent(),
            Value<String> repairAction = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String> cancelReason = const Value.absent(),
            Value<String> cancelNote = const Value.absent(),
            Value<int> estimatedCost = const Value.absent(),
            Value<int> finalCost = const Value.absent(),
            Value<int> internalCost = const Value.absent(),
            Value<String> paymentMethod = const Value.absent(),
            Value<String> technicianName = const Value.absent(),
            Value<String> receivedByName = const Value.absent(),
            Value<String> pickedUpBy = const Value.absent(),
            Value<String> notes = const Value.absent(),
            required DateTime receivedAt,
            Value<DateTime?> checkStartedAt = const Value.absent(),
            Value<DateTime?> checkAlarmAt = const Value.absent(),
            Value<DateTime?> checkFollowupAt = const Value.absent(),
            Value<DateTime?> workStartedAt = const Value.absent(),
            Value<DateTime?> workDeadlineAt = const Value.absent(),
            Value<DateTime?> completedAt = const Value.absent(),
            Value<DateTime?> pickupDeadlineAt = const Value.absent(),
            Value<DateTime?> pickedUpAt = const Value.absent(),
            Value<DateTime?> cancelledAt = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              ServiceOrdersCompanion.insert(
            id: id,
            syncUuid: syncUuid,
            serviceCode: serviceCode,
            customerName: customerName,
            customerPhone: customerPhone,
            deviceType: deviceType,
            brandModel: brandModel,
            serialNumber: serialNumber,
            accessories: accessories,
            physicalCondition: physicalCondition,
            complaint: complaint,
            diagnosis: diagnosis,
            repairAction: repairAction,
            status: status,
            cancelReason: cancelReason,
            cancelNote: cancelNote,
            estimatedCost: estimatedCost,
            finalCost: finalCost,
            internalCost: internalCost,
            paymentMethod: paymentMethod,
            technicianName: technicianName,
            receivedByName: receivedByName,
            pickedUpBy: pickedUpBy,
            notes: notes,
            receivedAt: receivedAt,
            checkStartedAt: checkStartedAt,
            checkAlarmAt: checkAlarmAt,
            checkFollowupAt: checkFollowupAt,
            workStartedAt: workStartedAt,
            workDeadlineAt: workDeadlineAt,
            completedAt: completedAt,
            pickupDeadlineAt: pickupDeadlineAt,
            pickedUpAt: pickedUpAt,
            cancelledAt: cancelledAt,
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ServiceOrdersTable, ServiceOrder>(table),
                    BaseReferences<_$AppDatabase, $ServiceOrdersTable,
                        ServiceOrder>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ServiceOrdersTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ServiceOrdersTable,
    ServiceOrder,
    $$ServiceOrdersTableFilterComposer,
    $$ServiceOrdersTableOrderingComposer,
    $$ServiceOrdersTableAnnotationComposer,
    $$ServiceOrdersTableCreateCompanionBuilder,
    $$ServiceOrdersTableUpdateCompanionBuilder,
    (
      ServiceOrder,
      BaseReferences<_$AppDatabase, $ServiceOrdersTable, ServiceOrder>
    ),
    ServiceOrder,
    PrefetchHooks Function()>;
typedef $$ServiceLogsTableCreateCompanionBuilder = ServiceLogsCompanion
    Function({
  Value<int> id,
  required String syncUuid,
  required String serviceOrderUuid,
  Value<String> serviceCode,
  Value<String> fromStatus,
  required String toStatus,
  Value<String> actorName,
  Value<String> actorRole,
  Value<String> note,
  Value<DateTime> createdAt,
});
typedef $$ServiceLogsTableUpdateCompanionBuilder = ServiceLogsCompanion
    Function({
  Value<int> id,
  Value<String> syncUuid,
  Value<String> serviceOrderUuid,
  Value<String> serviceCode,
  Value<String> fromStatus,
  Value<String> toStatus,
  Value<String> actorName,
  Value<String> actorRole,
  Value<String> note,
  Value<DateTime> createdAt,
});

class $$ServiceLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ServiceLogsTable> {
  $$ServiceLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncUuid => $composableBuilder(
      column: $table.syncUuid, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serviceOrderUuid => $composableBuilder(
      column: $table.serviceOrderUuid,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fromStatus => $composableBuilder(
      column: $table.fromStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get toStatus => $composableBuilder(
      column: $table.toStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get actorName => $composableBuilder(
      column: $table.actorName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get actorRole => $composableBuilder(
      column: $table.actorRole, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$ServiceLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ServiceLogsTable> {
  $$ServiceLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncUuid => $composableBuilder(
      column: $table.syncUuid, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serviceOrderUuid => $composableBuilder(
      column: $table.serviceOrderUuid,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fromStatus => $composableBuilder(
      column: $table.fromStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get toStatus => $composableBuilder(
      column: $table.toStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get actorName => $composableBuilder(
      column: $table.actorName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get actorRole => $composableBuilder(
      column: $table.actorRole, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$ServiceLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ServiceLogsTable> {
  $$ServiceLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get syncUuid =>
      $composableBuilder(column: $table.syncUuid, builder: (column) => column);

  GeneratedColumn<String> get serviceOrderUuid => $composableBuilder(
      column: $table.serviceOrderUuid, builder: (column) => column);

  GeneratedColumn<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => column);

  GeneratedColumn<String> get fromStatus => $composableBuilder(
      column: $table.fromStatus, builder: (column) => column);

  GeneratedColumn<String> get toStatus =>
      $composableBuilder(column: $table.toStatus, builder: (column) => column);

  GeneratedColumn<String> get actorName =>
      $composableBuilder(column: $table.actorName, builder: (column) => column);

  GeneratedColumn<String> get actorRole =>
      $composableBuilder(column: $table.actorRole, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ServiceLogsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ServiceLogsTable,
    ServiceLog,
    $$ServiceLogsTableFilterComposer,
    $$ServiceLogsTableOrderingComposer,
    $$ServiceLogsTableAnnotationComposer,
    $$ServiceLogsTableCreateCompanionBuilder,
    $$ServiceLogsTableUpdateCompanionBuilder,
    (ServiceLog, BaseReferences<_$AppDatabase, $ServiceLogsTable, ServiceLog>),
    ServiceLog,
    PrefetchHooks Function()> {
  $$ServiceLogsTableTableManager(_$AppDatabase db, $ServiceLogsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServiceLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServiceLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServiceLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> syncUuid = const Value.absent(),
            Value<String> serviceOrderUuid = const Value.absent(),
            Value<String> serviceCode = const Value.absent(),
            Value<String> fromStatus = const Value.absent(),
            Value<String> toStatus = const Value.absent(),
            Value<String> actorName = const Value.absent(),
            Value<String> actorRole = const Value.absent(),
            Value<String> note = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              ServiceLogsCompanion(
            id: id,
            syncUuid: syncUuid,
            serviceOrderUuid: serviceOrderUuid,
            serviceCode: serviceCode,
            fromStatus: fromStatus,
            toStatus: toStatus,
            actorName: actorName,
            actorRole: actorRole,
            note: note,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String syncUuid,
            required String serviceOrderUuid,
            Value<String> serviceCode = const Value.absent(),
            Value<String> fromStatus = const Value.absent(),
            required String toStatus,
            Value<String> actorName = const Value.absent(),
            Value<String> actorRole = const Value.absent(),
            Value<String> note = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              ServiceLogsCompanion.insert(
            id: id,
            syncUuid: syncUuid,
            serviceOrderUuid: serviceOrderUuid,
            serviceCode: serviceCode,
            fromStatus: fromStatus,
            toStatus: toStatus,
            actorName: actorName,
            actorRole: actorRole,
            note: note,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ServiceLogsTable, ServiceLog>(table),
                    BaseReferences<_$AppDatabase, $ServiceLogsTable,
                        ServiceLog>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ServiceLogsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ServiceLogsTable,
    ServiceLog,
    $$ServiceLogsTableFilterComposer,
    $$ServiceLogsTableOrderingComposer,
    $$ServiceLogsTableAnnotationComposer,
    $$ServiceLogsTableCreateCompanionBuilder,
    $$ServiceLogsTableUpdateCompanionBuilder,
    (ServiceLog, BaseReferences<_$AppDatabase, $ServiceLogsTable, ServiceLog>),
    ServiceLog,
    PrefetchHooks Function()>;
typedef $$ArchiveCustomersTableCreateCompanionBuilder
    = ArchiveCustomersCompanion Function({
  Value<int> id,
  required String code,
  Value<String> name,
  Value<String> address,
  Value<String> phone,
  Value<String> area,
  Value<String> sales,
  Value<DateTime> importedAt,
});
typedef $$ArchiveCustomersTableUpdateCompanionBuilder
    = ArchiveCustomersCompanion Function({
  Value<int> id,
  Value<String> code,
  Value<String> name,
  Value<String> address,
  Value<String> phone,
  Value<String> area,
  Value<String> sales,
  Value<DateTime> importedAt,
});

class $$ArchiveCustomersTableFilterComposer
    extends Composer<_$AppDatabase, $ArchiveCustomersTable> {
  $$ArchiveCustomersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phone => $composableBuilder(
      column: $table.phone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get area => $composableBuilder(
      column: $table.area, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sales => $composableBuilder(
      column: $table.sales, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get importedAt => $composableBuilder(
      column: $table.importedAt, builder: (column) => ColumnFilters(column));
}

class $$ArchiveCustomersTableOrderingComposer
    extends Composer<_$AppDatabase, $ArchiveCustomersTable> {
  $$ArchiveCustomersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phone => $composableBuilder(
      column: $table.phone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get area => $composableBuilder(
      column: $table.area, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sales => $composableBuilder(
      column: $table.sales, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get importedAt => $composableBuilder(
      column: $table.importedAt, builder: (column) => ColumnOrderings(column));
}

class $$ArchiveCustomersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ArchiveCustomersTable> {
  $$ArchiveCustomersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get area =>
      $composableBuilder(column: $table.area, builder: (column) => column);

  GeneratedColumn<String> get sales =>
      $composableBuilder(column: $table.sales, builder: (column) => column);

  GeneratedColumn<DateTime> get importedAt => $composableBuilder(
      column: $table.importedAt, builder: (column) => column);
}

class $$ArchiveCustomersTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ArchiveCustomersTable,
    ArchiveCustomer,
    $$ArchiveCustomersTableFilterComposer,
    $$ArchiveCustomersTableOrderingComposer,
    $$ArchiveCustomersTableAnnotationComposer,
    $$ArchiveCustomersTableCreateCompanionBuilder,
    $$ArchiveCustomersTableUpdateCompanionBuilder,
    (
      ArchiveCustomer,
      BaseReferences<_$AppDatabase, $ArchiveCustomersTable, ArchiveCustomer>
    ),
    ArchiveCustomer,
    PrefetchHooks Function()> {
  $$ArchiveCustomersTableTableManager(
      _$AppDatabase db, $ArchiveCustomersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ArchiveCustomersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ArchiveCustomersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ArchiveCustomersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> code = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> address = const Value.absent(),
            Value<String> phone = const Value.absent(),
            Value<String> area = const Value.absent(),
            Value<String> sales = const Value.absent(),
            Value<DateTime> importedAt = const Value.absent(),
          }) =>
              ArchiveCustomersCompanion(
            id: id,
            code: code,
            name: name,
            address: address,
            phone: phone,
            area: area,
            sales: sales,
            importedAt: importedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String code,
            Value<String> name = const Value.absent(),
            Value<String> address = const Value.absent(),
            Value<String> phone = const Value.absent(),
            Value<String> area = const Value.absent(),
            Value<String> sales = const Value.absent(),
            Value<DateTime> importedAt = const Value.absent(),
          }) =>
              ArchiveCustomersCompanion.insert(
            id: id,
            code: code,
            name: name,
            address: address,
            phone: phone,
            area: area,
            sales: sales,
            importedAt: importedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ArchiveCustomersTable, ArchiveCustomer>(table),
                    BaseReferences<_$AppDatabase, $ArchiveCustomersTable,
                        ArchiveCustomer>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ArchiveCustomersTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ArchiveCustomersTable,
    ArchiveCustomer,
    $$ArchiveCustomersTableFilterComposer,
    $$ArchiveCustomersTableOrderingComposer,
    $$ArchiveCustomersTableAnnotationComposer,
    $$ArchiveCustomersTableCreateCompanionBuilder,
    $$ArchiveCustomersTableUpdateCompanionBuilder,
    (
      ArchiveCustomer,
      BaseReferences<_$AppDatabase, $ArchiveCustomersTable, ArchiveCustomer>
    ),
    ArchiveCustomer,
    PrefetchHooks Function()>;
typedef $$ArchiveServicesTableCreateCompanionBuilder = ArchiveServicesCompanion
    Function({
  Value<int> id,
  required String serviceCode,
  Value<DateTime?> serviceDate,
  Value<String> customerCode,
  Value<String> customerName,
  Value<String> customerAddress,
  Value<String> customerPhone,
  Value<String> brand,
  Value<String> modelType,
  Value<String> serialOrImei,
  Value<String> complaints,
  Value<String> accessories,
  Value<int> serviceFee,
  Value<int> sparePartFee,
  Value<int> discount,
  Value<int> totalAmount,
  Value<int> totalHpp,
  Value<int> totalProfit,
  Value<DateTime?> paidDate,
  Value<DateTime?> returnDate,
  Value<String> operatorName,
  Value<String> technicianName,
  Value<String> paymentMethod,
  required String statusCode,
  Value<String> rawStatus,
  Value<DateTime> importedAt,
});
typedef $$ArchiveServicesTableUpdateCompanionBuilder = ArchiveServicesCompanion
    Function({
  Value<int> id,
  Value<String> serviceCode,
  Value<DateTime?> serviceDate,
  Value<String> customerCode,
  Value<String> customerName,
  Value<String> customerAddress,
  Value<String> customerPhone,
  Value<String> brand,
  Value<String> modelType,
  Value<String> serialOrImei,
  Value<String> complaints,
  Value<String> accessories,
  Value<int> serviceFee,
  Value<int> sparePartFee,
  Value<int> discount,
  Value<int> totalAmount,
  Value<int> totalHpp,
  Value<int> totalProfit,
  Value<DateTime?> paidDate,
  Value<DateTime?> returnDate,
  Value<String> operatorName,
  Value<String> technicianName,
  Value<String> paymentMethod,
  Value<String> statusCode,
  Value<String> rawStatus,
  Value<DateTime> importedAt,
});

class $$ArchiveServicesTableFilterComposer
    extends Composer<_$AppDatabase, $ArchiveServicesTable> {
  $$ArchiveServicesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get serviceDate => $composableBuilder(
      column: $table.serviceDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerCode => $composableBuilder(
      column: $table.customerCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerName => $composableBuilder(
      column: $table.customerName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerAddress => $composableBuilder(
      column: $table.customerAddress,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerPhone => $composableBuilder(
      column: $table.customerPhone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get brand => $composableBuilder(
      column: $table.brand, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get modelType => $composableBuilder(
      column: $table.modelType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serialOrImei => $composableBuilder(
      column: $table.serialOrImei, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get complaints => $composableBuilder(
      column: $table.complaints, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accessories => $composableBuilder(
      column: $table.accessories, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serviceFee => $composableBuilder(
      column: $table.serviceFee, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sparePartFee => $composableBuilder(
      column: $table.sparePartFee, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get discount => $composableBuilder(
      column: $table.discount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalAmount => $composableBuilder(
      column: $table.totalAmount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalHpp => $composableBuilder(
      column: $table.totalHpp, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalProfit => $composableBuilder(
      column: $table.totalProfit, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get paidDate => $composableBuilder(
      column: $table.paidDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get returnDate => $composableBuilder(
      column: $table.returnDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get operatorName => $composableBuilder(
      column: $table.operatorName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get technicianName => $composableBuilder(
      column: $table.technicianName,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get statusCode => $composableBuilder(
      column: $table.statusCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rawStatus => $composableBuilder(
      column: $table.rawStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get importedAt => $composableBuilder(
      column: $table.importedAt, builder: (column) => ColumnFilters(column));
}

class $$ArchiveServicesTableOrderingComposer
    extends Composer<_$AppDatabase, $ArchiveServicesTable> {
  $$ArchiveServicesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get serviceDate => $composableBuilder(
      column: $table.serviceDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerCode => $composableBuilder(
      column: $table.customerCode,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerName => $composableBuilder(
      column: $table.customerName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerAddress => $composableBuilder(
      column: $table.customerAddress,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerPhone => $composableBuilder(
      column: $table.customerPhone,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get brand => $composableBuilder(
      column: $table.brand, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get modelType => $composableBuilder(
      column: $table.modelType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serialOrImei => $composableBuilder(
      column: $table.serialOrImei,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get complaints => $composableBuilder(
      column: $table.complaints, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accessories => $composableBuilder(
      column: $table.accessories, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serviceFee => $composableBuilder(
      column: $table.serviceFee, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sparePartFee => $composableBuilder(
      column: $table.sparePartFee,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get discount => $composableBuilder(
      column: $table.discount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalAmount => $composableBuilder(
      column: $table.totalAmount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalHpp => $composableBuilder(
      column: $table.totalHpp, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalProfit => $composableBuilder(
      column: $table.totalProfit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get paidDate => $composableBuilder(
      column: $table.paidDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get returnDate => $composableBuilder(
      column: $table.returnDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get operatorName => $composableBuilder(
      column: $table.operatorName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get technicianName => $composableBuilder(
      column: $table.technicianName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get statusCode => $composableBuilder(
      column: $table.statusCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rawStatus => $composableBuilder(
      column: $table.rawStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get importedAt => $composableBuilder(
      column: $table.importedAt, builder: (column) => ColumnOrderings(column));
}

class $$ArchiveServicesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ArchiveServicesTable> {
  $$ArchiveServicesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => column);

  GeneratedColumn<DateTime> get serviceDate => $composableBuilder(
      column: $table.serviceDate, builder: (column) => column);

  GeneratedColumn<String> get customerCode => $composableBuilder(
      column: $table.customerCode, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
      column: $table.customerName, builder: (column) => column);

  GeneratedColumn<String> get customerAddress => $composableBuilder(
      column: $table.customerAddress, builder: (column) => column);

  GeneratedColumn<String> get customerPhone => $composableBuilder(
      column: $table.customerPhone, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get modelType =>
      $composableBuilder(column: $table.modelType, builder: (column) => column);

  GeneratedColumn<String> get serialOrImei => $composableBuilder(
      column: $table.serialOrImei, builder: (column) => column);

  GeneratedColumn<String> get complaints => $composableBuilder(
      column: $table.complaints, builder: (column) => column);

  GeneratedColumn<String> get accessories => $composableBuilder(
      column: $table.accessories, builder: (column) => column);

  GeneratedColumn<int> get serviceFee => $composableBuilder(
      column: $table.serviceFee, builder: (column) => column);

  GeneratedColumn<int> get sparePartFee => $composableBuilder(
      column: $table.sparePartFee, builder: (column) => column);

  GeneratedColumn<int> get discount =>
      $composableBuilder(column: $table.discount, builder: (column) => column);

  GeneratedColumn<int> get totalAmount => $composableBuilder(
      column: $table.totalAmount, builder: (column) => column);

  GeneratedColumn<int> get totalHpp =>
      $composableBuilder(column: $table.totalHpp, builder: (column) => column);

  GeneratedColumn<int> get totalProfit => $composableBuilder(
      column: $table.totalProfit, builder: (column) => column);

  GeneratedColumn<DateTime> get paidDate =>
      $composableBuilder(column: $table.paidDate, builder: (column) => column);

  GeneratedColumn<DateTime> get returnDate => $composableBuilder(
      column: $table.returnDate, builder: (column) => column);

  GeneratedColumn<String> get operatorName => $composableBuilder(
      column: $table.operatorName, builder: (column) => column);

  GeneratedColumn<String> get technicianName => $composableBuilder(
      column: $table.technicianName, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod, builder: (column) => column);

  GeneratedColumn<String> get statusCode => $composableBuilder(
      column: $table.statusCode, builder: (column) => column);

  GeneratedColumn<String> get rawStatus =>
      $composableBuilder(column: $table.rawStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get importedAt => $composableBuilder(
      column: $table.importedAt, builder: (column) => column);
}

class $$ArchiveServicesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ArchiveServicesTable,
    ArchiveService,
    $$ArchiveServicesTableFilterComposer,
    $$ArchiveServicesTableOrderingComposer,
    $$ArchiveServicesTableAnnotationComposer,
    $$ArchiveServicesTableCreateCompanionBuilder,
    $$ArchiveServicesTableUpdateCompanionBuilder,
    (
      ArchiveService,
      BaseReferences<_$AppDatabase, $ArchiveServicesTable, ArchiveService>
    ),
    ArchiveService,
    PrefetchHooks Function()> {
  $$ArchiveServicesTableTableManager(
      _$AppDatabase db, $ArchiveServicesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ArchiveServicesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ArchiveServicesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ArchiveServicesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> serviceCode = const Value.absent(),
            Value<DateTime?> serviceDate = const Value.absent(),
            Value<String> customerCode = const Value.absent(),
            Value<String> customerName = const Value.absent(),
            Value<String> customerAddress = const Value.absent(),
            Value<String> customerPhone = const Value.absent(),
            Value<String> brand = const Value.absent(),
            Value<String> modelType = const Value.absent(),
            Value<String> serialOrImei = const Value.absent(),
            Value<String> complaints = const Value.absent(),
            Value<String> accessories = const Value.absent(),
            Value<int> serviceFee = const Value.absent(),
            Value<int> sparePartFee = const Value.absent(),
            Value<int> discount = const Value.absent(),
            Value<int> totalAmount = const Value.absent(),
            Value<int> totalHpp = const Value.absent(),
            Value<int> totalProfit = const Value.absent(),
            Value<DateTime?> paidDate = const Value.absent(),
            Value<DateTime?> returnDate = const Value.absent(),
            Value<String> operatorName = const Value.absent(),
            Value<String> technicianName = const Value.absent(),
            Value<String> paymentMethod = const Value.absent(),
            Value<String> statusCode = const Value.absent(),
            Value<String> rawStatus = const Value.absent(),
            Value<DateTime> importedAt = const Value.absent(),
          }) =>
              ArchiveServicesCompanion(
            id: id,
            serviceCode: serviceCode,
            serviceDate: serviceDate,
            customerCode: customerCode,
            customerName: customerName,
            customerAddress: customerAddress,
            customerPhone: customerPhone,
            brand: brand,
            modelType: modelType,
            serialOrImei: serialOrImei,
            complaints: complaints,
            accessories: accessories,
            serviceFee: serviceFee,
            sparePartFee: sparePartFee,
            discount: discount,
            totalAmount: totalAmount,
            totalHpp: totalHpp,
            totalProfit: totalProfit,
            paidDate: paidDate,
            returnDate: returnDate,
            operatorName: operatorName,
            technicianName: technicianName,
            paymentMethod: paymentMethod,
            statusCode: statusCode,
            rawStatus: rawStatus,
            importedAt: importedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String serviceCode,
            Value<DateTime?> serviceDate = const Value.absent(),
            Value<String> customerCode = const Value.absent(),
            Value<String> customerName = const Value.absent(),
            Value<String> customerAddress = const Value.absent(),
            Value<String> customerPhone = const Value.absent(),
            Value<String> brand = const Value.absent(),
            Value<String> modelType = const Value.absent(),
            Value<String> serialOrImei = const Value.absent(),
            Value<String> complaints = const Value.absent(),
            Value<String> accessories = const Value.absent(),
            Value<int> serviceFee = const Value.absent(),
            Value<int> sparePartFee = const Value.absent(),
            Value<int> discount = const Value.absent(),
            Value<int> totalAmount = const Value.absent(),
            Value<int> totalHpp = const Value.absent(),
            Value<int> totalProfit = const Value.absent(),
            Value<DateTime?> paidDate = const Value.absent(),
            Value<DateTime?> returnDate = const Value.absent(),
            Value<String> operatorName = const Value.absent(),
            Value<String> technicianName = const Value.absent(),
            Value<String> paymentMethod = const Value.absent(),
            required String statusCode,
            Value<String> rawStatus = const Value.absent(),
            Value<DateTime> importedAt = const Value.absent(),
          }) =>
              ArchiveServicesCompanion.insert(
            id: id,
            serviceCode: serviceCode,
            serviceDate: serviceDate,
            customerCode: customerCode,
            customerName: customerName,
            customerAddress: customerAddress,
            customerPhone: customerPhone,
            brand: brand,
            modelType: modelType,
            serialOrImei: serialOrImei,
            complaints: complaints,
            accessories: accessories,
            serviceFee: serviceFee,
            sparePartFee: sparePartFee,
            discount: discount,
            totalAmount: totalAmount,
            totalHpp: totalHpp,
            totalProfit: totalProfit,
            paidDate: paidDate,
            returnDate: returnDate,
            operatorName: operatorName,
            technicianName: technicianName,
            paymentMethod: paymentMethod,
            statusCode: statusCode,
            rawStatus: rawStatus,
            importedAt: importedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ArchiveServicesTable, ArchiveService>(table),
                    BaseReferences<_$AppDatabase, $ArchiveServicesTable,
                        ArchiveService>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ArchiveServicesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ArchiveServicesTable,
    ArchiveService,
    $$ArchiveServicesTableFilterComposer,
    $$ArchiveServicesTableOrderingComposer,
    $$ArchiveServicesTableAnnotationComposer,
    $$ArchiveServicesTableCreateCompanionBuilder,
    $$ArchiveServicesTableUpdateCompanionBuilder,
    (
      ArchiveService,
      BaseReferences<_$AppDatabase, $ArchiveServicesTable, ArchiveService>
    ),
    ArchiveService,
    PrefetchHooks Function()>;
typedef $$ArchiveServiceItemsTableCreateCompanionBuilder
    = ArchiveServiceItemsCompanion Function({
  Value<int> id,
  required String serviceCode,
  Value<String> itemCode,
  Value<String> itemName,
  Value<double> qty,
  Value<int> unitPrice,
  Value<int> amount,
  Value<int> hpp,
  Value<int> profit,
  Value<String> kind,
  Value<String> location,
  Value<DateTime> importedAt,
});
typedef $$ArchiveServiceItemsTableUpdateCompanionBuilder
    = ArchiveServiceItemsCompanion Function({
  Value<int> id,
  Value<String> serviceCode,
  Value<String> itemCode,
  Value<String> itemName,
  Value<double> qty,
  Value<int> unitPrice,
  Value<int> amount,
  Value<int> hpp,
  Value<int> profit,
  Value<String> kind,
  Value<String> location,
  Value<DateTime> importedAt,
});

class $$ArchiveServiceItemsTableFilterComposer
    extends Composer<_$AppDatabase, $ArchiveServiceItemsTable> {
  $$ArchiveServiceItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get itemCode => $composableBuilder(
      column: $table.itemCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get itemName => $composableBuilder(
      column: $table.itemName, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get qty => $composableBuilder(
      column: $table.qty, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unitPrice => $composableBuilder(
      column: $table.unitPrice, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get hpp => $composableBuilder(
      column: $table.hpp, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get profit => $composableBuilder(
      column: $table.profit, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get location => $composableBuilder(
      column: $table.location, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get importedAt => $composableBuilder(
      column: $table.importedAt, builder: (column) => ColumnFilters(column));
}

class $$ArchiveServiceItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $ArchiveServiceItemsTable> {
  $$ArchiveServiceItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemCode => $composableBuilder(
      column: $table.itemCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemName => $composableBuilder(
      column: $table.itemName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get qty => $composableBuilder(
      column: $table.qty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unitPrice => $composableBuilder(
      column: $table.unitPrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get hpp => $composableBuilder(
      column: $table.hpp, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get profit => $composableBuilder(
      column: $table.profit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get location => $composableBuilder(
      column: $table.location, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get importedAt => $composableBuilder(
      column: $table.importedAt, builder: (column) => ColumnOrderings(column));
}

class $$ArchiveServiceItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ArchiveServiceItemsTable> {
  $$ArchiveServiceItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get serviceCode => $composableBuilder(
      column: $table.serviceCode, builder: (column) => column);

  GeneratedColumn<String> get itemCode =>
      $composableBuilder(column: $table.itemCode, builder: (column) => column);

  GeneratedColumn<String> get itemName =>
      $composableBuilder(column: $table.itemName, builder: (column) => column);

  GeneratedColumn<double> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumn<int> get unitPrice =>
      $composableBuilder(column: $table.unitPrice, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get hpp =>
      $composableBuilder(column: $table.hpp, builder: (column) => column);

  GeneratedColumn<int> get profit =>
      $composableBuilder(column: $table.profit, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<DateTime> get importedAt => $composableBuilder(
      column: $table.importedAt, builder: (column) => column);
}

class $$ArchiveServiceItemsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ArchiveServiceItemsTable,
    ArchiveServiceItem,
    $$ArchiveServiceItemsTableFilterComposer,
    $$ArchiveServiceItemsTableOrderingComposer,
    $$ArchiveServiceItemsTableAnnotationComposer,
    $$ArchiveServiceItemsTableCreateCompanionBuilder,
    $$ArchiveServiceItemsTableUpdateCompanionBuilder,
    (
      ArchiveServiceItem,
      BaseReferences<_$AppDatabase, $ArchiveServiceItemsTable,
          ArchiveServiceItem>
    ),
    ArchiveServiceItem,
    PrefetchHooks Function()> {
  $$ArchiveServiceItemsTableTableManager(
      _$AppDatabase db, $ArchiveServiceItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ArchiveServiceItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ArchiveServiceItemsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ArchiveServiceItemsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> serviceCode = const Value.absent(),
            Value<String> itemCode = const Value.absent(),
            Value<String> itemName = const Value.absent(),
            Value<double> qty = const Value.absent(),
            Value<int> unitPrice = const Value.absent(),
            Value<int> amount = const Value.absent(),
            Value<int> hpp = const Value.absent(),
            Value<int> profit = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<String> location = const Value.absent(),
            Value<DateTime> importedAt = const Value.absent(),
          }) =>
              ArchiveServiceItemsCompanion(
            id: id,
            serviceCode: serviceCode,
            itemCode: itemCode,
            itemName: itemName,
            qty: qty,
            unitPrice: unitPrice,
            amount: amount,
            hpp: hpp,
            profit: profit,
            kind: kind,
            location: location,
            importedAt: importedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String serviceCode,
            Value<String> itemCode = const Value.absent(),
            Value<String> itemName = const Value.absent(),
            Value<double> qty = const Value.absent(),
            Value<int> unitPrice = const Value.absent(),
            Value<int> amount = const Value.absent(),
            Value<int> hpp = const Value.absent(),
            Value<int> profit = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<String> location = const Value.absent(),
            Value<DateTime> importedAt = const Value.absent(),
          }) =>
              ArchiveServiceItemsCompanion.insert(
            id: id,
            serviceCode: serviceCode,
            itemCode: itemCode,
            itemName: itemName,
            qty: qty,
            unitPrice: unitPrice,
            amount: amount,
            hpp: hpp,
            profit: profit,
            kind: kind,
            location: location,
            importedAt: importedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ArchiveServiceItemsTable, ArchiveServiceItem>(
                        table),
                    BaseReferences<_$AppDatabase, $ArchiveServiceItemsTable,
                        ArchiveServiceItem>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ArchiveServiceItemsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ArchiveServiceItemsTable,
    ArchiveServiceItem,
    $$ArchiveServiceItemsTableFilterComposer,
    $$ArchiveServiceItemsTableOrderingComposer,
    $$ArchiveServiceItemsTableAnnotationComposer,
    $$ArchiveServiceItemsTableCreateCompanionBuilder,
    $$ArchiveServiceItemsTableUpdateCompanionBuilder,
    (
      ArchiveServiceItem,
      BaseReferences<_$AppDatabase, $ArchiveServiceItemsTable,
          ArchiveServiceItem>
    ),
    ArchiveServiceItem,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db, _db.users);
  $$ServiceOrdersTableTableManager get serviceOrders =>
      $$ServiceOrdersTableTableManager(_db, _db.serviceOrders);
  $$ServiceLogsTableTableManager get serviceLogs =>
      $$ServiceLogsTableTableManager(_db, _db.serviceLogs);
  $$ArchiveCustomersTableTableManager get archiveCustomers =>
      $$ArchiveCustomersTableTableManager(_db, _db.archiveCustomers);
  $$ArchiveServicesTableTableManager get archiveServices =>
      $$ArchiveServicesTableTableManager(_db, _db.archiveServices);
  $$ArchiveServiceItemsTableTableManager get archiveServiceItems =>
      $$ArchiveServiceItemsTableTableManager(_db, _db.archiveServiceItems);
}
