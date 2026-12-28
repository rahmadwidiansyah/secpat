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
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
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
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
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
  static const VerificationMeta _passwordHashMeta = const VerificationMeta(
    'passwordHash',
  );
  @override
  late final GeneratedColumn<String> passwordHash = GeneratedColumn<String>(
    'password_hash',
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    username,
    email,
    phone,
    role,
    status,
    passwordHash,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'users';
  @override
  VerificationContext validateIntegrity(
    Insertable<User> instance, {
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
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('password_hash')) {
      context.handle(
        _passwordHashMeta,
        passwordHash.isAcceptableOrUnknown(
          data['password_hash']!,
          _passwordHashMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  User map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return User(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      passwordHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}password_hash'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $UsersTable createAlias(String alias) {
    return $UsersTable(attachedDatabase, alias);
  }
}

class User extends DataClass implements Insertable<User> {
  final String id;
  final String name;
  final String username;
  final String? email;
  final String? phone;
  final String role;
  final String status;
  final String? passwordHash;
  final DateTime createdAt;
  const User({
    required this.id,
    required this.name,
    required this.username,
    this.email,
    this.phone,
    required this.role,
    required this.status,
    this.passwordHash,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['username'] = Variable<String>(username);
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    map['role'] = Variable<String>(role);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || passwordHash != null) {
      map['password_hash'] = Variable<String>(passwordHash);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  UsersCompanion toCompanion(bool nullToAbsent) {
    return UsersCompanion(
      id: Value(id),
      name: Value(name),
      username: Value(username),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
      role: Value(role),
      status: Value(status),
      passwordHash: passwordHash == null && nullToAbsent
          ? const Value.absent()
          : Value(passwordHash),
      createdAt: Value(createdAt),
    );
  }

  factory User.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return User(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      username: serializer.fromJson<String>(json['username']),
      email: serializer.fromJson<String?>(json['email']),
      phone: serializer.fromJson<String?>(json['phone']),
      role: serializer.fromJson<String>(json['role']),
      status: serializer.fromJson<String>(json['status']),
      passwordHash: serializer.fromJson<String?>(json['passwordHash']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'username': serializer.toJson<String>(username),
      'email': serializer.toJson<String?>(email),
      'phone': serializer.toJson<String?>(phone),
      'role': serializer.toJson<String>(role),
      'status': serializer.toJson<String>(status),
      'passwordHash': serializer.toJson<String?>(passwordHash),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  User copyWith({
    String? id,
    String? name,
    String? username,
    Value<String?> email = const Value.absent(),
    Value<String?> phone = const Value.absent(),
    String? role,
    String? status,
    Value<String?> passwordHash = const Value.absent(),
    DateTime? createdAt,
  }) => User(
    id: id ?? this.id,
    name: name ?? this.name,
    username: username ?? this.username,
    email: email.present ? email.value : this.email,
    phone: phone.present ? phone.value : this.phone,
    role: role ?? this.role,
    status: status ?? this.status,
    passwordHash: passwordHash.present ? passwordHash.value : this.passwordHash,
    createdAt: createdAt ?? this.createdAt,
  );
  User copyWithCompanion(UsersCompanion data) {
    return User(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      username: data.username.present ? data.username.value : this.username,
      email: data.email.present ? data.email.value : this.email,
      phone: data.phone.present ? data.phone.value : this.phone,
      role: data.role.present ? data.role.value : this.role,
      status: data.status.present ? data.status.value : this.status,
      passwordHash: data.passwordHash.present
          ? data.passwordHash.value
          : this.passwordHash,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('User(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('username: $username, ')
          ..write('email: $email, ')
          ..write('phone: $phone, ')
          ..write('role: $role, ')
          ..write('status: $status, ')
          ..write('passwordHash: $passwordHash, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    username,
    email,
    phone,
    role,
    status,
    passwordHash,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is User &&
          other.id == this.id &&
          other.name == this.name &&
          other.username == this.username &&
          other.email == this.email &&
          other.phone == this.phone &&
          other.role == this.role &&
          other.status == this.status &&
          other.passwordHash == this.passwordHash &&
          other.createdAt == this.createdAt);
}

class UsersCompanion extends UpdateCompanion<User> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> username;
  final Value<String?> email;
  final Value<String?> phone;
  final Value<String> role;
  final Value<String> status;
  final Value<String?> passwordHash;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const UsersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.username = const Value.absent(),
    this.email = const Value.absent(),
    this.phone = const Value.absent(),
    this.role = const Value.absent(),
    this.status = const Value.absent(),
    this.passwordHash = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsersCompanion.insert({
    required String id,
    required String name,
    required String username,
    this.email = const Value.absent(),
    this.phone = const Value.absent(),
    required String role,
    required String status,
    this.passwordHash = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       username = Value(username),
       role = Value(role),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<User> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? username,
    Expression<String>? email,
    Expression<String>? phone,
    Expression<String>? role,
    Expression<String>? status,
    Expression<String>? passwordHash,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (username != null) 'username': username,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (role != null) 'role': role,
      if (status != null) 'status': status,
      if (passwordHash != null) 'password_hash': passwordHash,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? username,
    Value<String?>? email,
    Value<String?>? phone,
    Value<String>? role,
    Value<String>? status,
    Value<String?>? passwordHash,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return UsersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      username: username ?? this.username,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      status: status ?? this.status,
      passwordHash: passwordHash ?? this.passwordHash,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (passwordHash.present) {
      map['password_hash'] = Variable<String>(passwordHash.value);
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
    return (StringBuffer('UsersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('username: $username, ')
          ..write('email: $email, ')
          ..write('phone: $phone, ')
          ..write('role: $role, ')
          ..write('status: $status, ')
          ..write('passwordHash: $passwordHash, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DevicesTable extends Devices with TableInfo<$DevicesTable, Device> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DevicesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _deviceUuidMeta = const VerificationMeta(
    'deviceUuid',
  );
  @override
  late final GeneratedColumn<String> deviceUuid = GeneratedColumn<String>(
    'device_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceNameMeta = const VerificationMeta(
    'deviceName',
  );
  @override
  late final GeneratedColumn<String> deviceName = GeneratedColumn<String>(
    'device_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _platformMeta = const VerificationMeta(
    'platform',
  );
  @override
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
    'platform',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fcmTokenMeta = const VerificationMeta(
    'fcmToken',
  );
  @override
  late final GeneratedColumn<String> fcmToken = GeneratedColumn<String>(
    'fcm_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publicKeyMeta = const VerificationMeta(
    'publicKey',
  );
  @override
  late final GeneratedColumn<String> publicKey = GeneratedColumn<String>(
    'public_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
  static const VerificationMeta _registeredAtMeta = const VerificationMeta(
    'registeredAt',
  );
  @override
  late final GeneratedColumn<DateTime> registeredAt = GeneratedColumn<DateTime>(
    'registered_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSeenAtMeta = const VerificationMeta(
    'lastSeenAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSeenAt = GeneratedColumn<DateTime>(
    'last_seen_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revokedAtMeta = const VerificationMeta(
    'revokedAt',
  );
  @override
  late final GeneratedColumn<DateTime> revokedAt = GeneratedColumn<DateTime>(
    'revoked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    deviceUuid,
    deviceName,
    platform,
    fcmToken,
    publicKey,
    status,
    registeredAt,
    lastSeenAt,
    revokedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'devices';
  @override
  VerificationContext validateIntegrity(
    Insertable<Device> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('device_uuid')) {
      context.handle(
        _deviceUuidMeta,
        deviceUuid.isAcceptableOrUnknown(data['device_uuid']!, _deviceUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceUuidMeta);
    }
    if (data.containsKey('device_name')) {
      context.handle(
        _deviceNameMeta,
        deviceName.isAcceptableOrUnknown(data['device_name']!, _deviceNameMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceNameMeta);
    }
    if (data.containsKey('platform')) {
      context.handle(
        _platformMeta,
        platform.isAcceptableOrUnknown(data['platform']!, _platformMeta),
      );
    } else if (isInserting) {
      context.missing(_platformMeta);
    }
    if (data.containsKey('fcm_token')) {
      context.handle(
        _fcmTokenMeta,
        fcmToken.isAcceptableOrUnknown(data['fcm_token']!, _fcmTokenMeta),
      );
    }
    if (data.containsKey('public_key')) {
      context.handle(
        _publicKeyMeta,
        publicKey.isAcceptableOrUnknown(data['public_key']!, _publicKeyMeta),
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
    if (data.containsKey('registered_at')) {
      context.handle(
        _registeredAtMeta,
        registeredAt.isAcceptableOrUnknown(
          data['registered_at']!,
          _registeredAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_registeredAtMeta);
    }
    if (data.containsKey('last_seen_at')) {
      context.handle(
        _lastSeenAtMeta,
        lastSeenAt.isAcceptableOrUnknown(
          data['last_seen_at']!,
          _lastSeenAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastSeenAtMeta);
    }
    if (data.containsKey('revoked_at')) {
      context.handle(
        _revokedAtMeta,
        revokedAt.isAcceptableOrUnknown(data['revoked_at']!, _revokedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Device map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Device(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      deviceUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_uuid'],
      )!,
      deviceName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_name'],
      )!,
      platform: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}platform'],
      )!,
      fcmToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fcm_token'],
      ),
      publicKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}public_key'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      registeredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}registered_at'],
      )!,
      lastSeenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_seen_at'],
      )!,
      revokedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}revoked_at'],
      ),
    );
  }

  @override
  $DevicesTable createAlias(String alias) {
    return $DevicesTable(attachedDatabase, alias);
  }
}

class Device extends DataClass implements Insertable<Device> {
  final String id;
  final String userId;
  final String deviceUuid;
  final String deviceName;
  final String platform;
  final String? fcmToken;
  final String? publicKey;
  final String status;
  final DateTime registeredAt;
  final DateTime lastSeenAt;
  final DateTime? revokedAt;
  const Device({
    required this.id,
    required this.userId,
    required this.deviceUuid,
    required this.deviceName,
    required this.platform,
    this.fcmToken,
    this.publicKey,
    required this.status,
    required this.registeredAt,
    required this.lastSeenAt,
    this.revokedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['device_uuid'] = Variable<String>(deviceUuid);
    map['device_name'] = Variable<String>(deviceName);
    map['platform'] = Variable<String>(platform);
    if (!nullToAbsent || fcmToken != null) {
      map['fcm_token'] = Variable<String>(fcmToken);
    }
    if (!nullToAbsent || publicKey != null) {
      map['public_key'] = Variable<String>(publicKey);
    }
    map['status'] = Variable<String>(status);
    map['registered_at'] = Variable<DateTime>(registeredAt);
    map['last_seen_at'] = Variable<DateTime>(lastSeenAt);
    if (!nullToAbsent || revokedAt != null) {
      map['revoked_at'] = Variable<DateTime>(revokedAt);
    }
    return map;
  }

  DevicesCompanion toCompanion(bool nullToAbsent) {
    return DevicesCompanion(
      id: Value(id),
      userId: Value(userId),
      deviceUuid: Value(deviceUuid),
      deviceName: Value(deviceName),
      platform: Value(platform),
      fcmToken: fcmToken == null && nullToAbsent
          ? const Value.absent()
          : Value(fcmToken),
      publicKey: publicKey == null && nullToAbsent
          ? const Value.absent()
          : Value(publicKey),
      status: Value(status),
      registeredAt: Value(registeredAt),
      lastSeenAt: Value(lastSeenAt),
      revokedAt: revokedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(revokedAt),
    );
  }

  factory Device.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Device(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      deviceUuid: serializer.fromJson<String>(json['deviceUuid']),
      deviceName: serializer.fromJson<String>(json['deviceName']),
      platform: serializer.fromJson<String>(json['platform']),
      fcmToken: serializer.fromJson<String?>(json['fcmToken']),
      publicKey: serializer.fromJson<String?>(json['publicKey']),
      status: serializer.fromJson<String>(json['status']),
      registeredAt: serializer.fromJson<DateTime>(json['registeredAt']),
      lastSeenAt: serializer.fromJson<DateTime>(json['lastSeenAt']),
      revokedAt: serializer.fromJson<DateTime?>(json['revokedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'deviceUuid': serializer.toJson<String>(deviceUuid),
      'deviceName': serializer.toJson<String>(deviceName),
      'platform': serializer.toJson<String>(platform),
      'fcmToken': serializer.toJson<String?>(fcmToken),
      'publicKey': serializer.toJson<String?>(publicKey),
      'status': serializer.toJson<String>(status),
      'registeredAt': serializer.toJson<DateTime>(registeredAt),
      'lastSeenAt': serializer.toJson<DateTime>(lastSeenAt),
      'revokedAt': serializer.toJson<DateTime?>(revokedAt),
    };
  }

  Device copyWith({
    String? id,
    String? userId,
    String? deviceUuid,
    String? deviceName,
    String? platform,
    Value<String?> fcmToken = const Value.absent(),
    Value<String?> publicKey = const Value.absent(),
    String? status,
    DateTime? registeredAt,
    DateTime? lastSeenAt,
    Value<DateTime?> revokedAt = const Value.absent(),
  }) => Device(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    deviceUuid: deviceUuid ?? this.deviceUuid,
    deviceName: deviceName ?? this.deviceName,
    platform: platform ?? this.platform,
    fcmToken: fcmToken.present ? fcmToken.value : this.fcmToken,
    publicKey: publicKey.present ? publicKey.value : this.publicKey,
    status: status ?? this.status,
    registeredAt: registeredAt ?? this.registeredAt,
    lastSeenAt: lastSeenAt ?? this.lastSeenAt,
    revokedAt: revokedAt.present ? revokedAt.value : this.revokedAt,
  );
  Device copyWithCompanion(DevicesCompanion data) {
    return Device(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      deviceUuid: data.deviceUuid.present
          ? data.deviceUuid.value
          : this.deviceUuid,
      deviceName: data.deviceName.present
          ? data.deviceName.value
          : this.deviceName,
      platform: data.platform.present ? data.platform.value : this.platform,
      fcmToken: data.fcmToken.present ? data.fcmToken.value : this.fcmToken,
      publicKey: data.publicKey.present ? data.publicKey.value : this.publicKey,
      status: data.status.present ? data.status.value : this.status,
      registeredAt: data.registeredAt.present
          ? data.registeredAt.value
          : this.registeredAt,
      lastSeenAt: data.lastSeenAt.present
          ? data.lastSeenAt.value
          : this.lastSeenAt,
      revokedAt: data.revokedAt.present ? data.revokedAt.value : this.revokedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Device(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('deviceUuid: $deviceUuid, ')
          ..write('deviceName: $deviceName, ')
          ..write('platform: $platform, ')
          ..write('fcmToken: $fcmToken, ')
          ..write('publicKey: $publicKey, ')
          ..write('status: $status, ')
          ..write('registeredAt: $registeredAt, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('revokedAt: $revokedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    deviceUuid,
    deviceName,
    platform,
    fcmToken,
    publicKey,
    status,
    registeredAt,
    lastSeenAt,
    revokedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Device &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.deviceUuid == this.deviceUuid &&
          other.deviceName == this.deviceName &&
          other.platform == this.platform &&
          other.fcmToken == this.fcmToken &&
          other.publicKey == this.publicKey &&
          other.status == this.status &&
          other.registeredAt == this.registeredAt &&
          other.lastSeenAt == this.lastSeenAt &&
          other.revokedAt == this.revokedAt);
}

class DevicesCompanion extends UpdateCompanion<Device> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> deviceUuid;
  final Value<String> deviceName;
  final Value<String> platform;
  final Value<String?> fcmToken;
  final Value<String?> publicKey;
  final Value<String> status;
  final Value<DateTime> registeredAt;
  final Value<DateTime> lastSeenAt;
  final Value<DateTime?> revokedAt;
  final Value<int> rowid;
  const DevicesCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.deviceUuid = const Value.absent(),
    this.deviceName = const Value.absent(),
    this.platform = const Value.absent(),
    this.fcmToken = const Value.absent(),
    this.publicKey = const Value.absent(),
    this.status = const Value.absent(),
    this.registeredAt = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    this.revokedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DevicesCompanion.insert({
    required String id,
    required String userId,
    required String deviceUuid,
    required String deviceName,
    required String platform,
    this.fcmToken = const Value.absent(),
    this.publicKey = const Value.absent(),
    required String status,
    required DateTime registeredAt,
    required DateTime lastSeenAt,
    this.revokedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId),
       deviceUuid = Value(deviceUuid),
       deviceName = Value(deviceName),
       platform = Value(platform),
       status = Value(status),
       registeredAt = Value(registeredAt),
       lastSeenAt = Value(lastSeenAt);
  static Insertable<Device> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? deviceUuid,
    Expression<String>? deviceName,
    Expression<String>? platform,
    Expression<String>? fcmToken,
    Expression<String>? publicKey,
    Expression<String>? status,
    Expression<DateTime>? registeredAt,
    Expression<DateTime>? lastSeenAt,
    Expression<DateTime>? revokedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (deviceUuid != null) 'device_uuid': deviceUuid,
      if (deviceName != null) 'device_name': deviceName,
      if (platform != null) 'platform': platform,
      if (fcmToken != null) 'fcm_token': fcmToken,
      if (publicKey != null) 'public_key': publicKey,
      if (status != null) 'status': status,
      if (registeredAt != null) 'registered_at': registeredAt,
      if (lastSeenAt != null) 'last_seen_at': lastSeenAt,
      if (revokedAt != null) 'revoked_at': revokedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DevicesCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? deviceUuid,
    Value<String>? deviceName,
    Value<String>? platform,
    Value<String?>? fcmToken,
    Value<String?>? publicKey,
    Value<String>? status,
    Value<DateTime>? registeredAt,
    Value<DateTime>? lastSeenAt,
    Value<DateTime?>? revokedAt,
    Value<int>? rowid,
  }) {
    return DevicesCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      deviceUuid: deviceUuid ?? this.deviceUuid,
      deviceName: deviceName ?? this.deviceName,
      platform: platform ?? this.platform,
      fcmToken: fcmToken ?? this.fcmToken,
      publicKey: publicKey ?? this.publicKey,
      status: status ?? this.status,
      registeredAt: registeredAt ?? this.registeredAt,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      revokedAt: revokedAt ?? this.revokedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (deviceUuid.present) {
      map['device_uuid'] = Variable<String>(deviceUuid.value);
    }
    if (deviceName.present) {
      map['device_name'] = Variable<String>(deviceName.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (fcmToken.present) {
      map['fcm_token'] = Variable<String>(fcmToken.value);
    }
    if (publicKey.present) {
      map['public_key'] = Variable<String>(publicKey.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (registeredAt.present) {
      map['registered_at'] = Variable<DateTime>(registeredAt.value);
    }
    if (lastSeenAt.present) {
      map['last_seen_at'] = Variable<DateTime>(lastSeenAt.value);
    }
    if (revokedAt.present) {
      map['revoked_at'] = Variable<DateTime>(revokedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DevicesCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('deviceUuid: $deviceUuid, ')
          ..write('deviceName: $deviceName, ')
          ..write('platform: $platform, ')
          ..write('fcmToken: $fcmToken, ')
          ..write('publicKey: $publicKey, ')
          ..write('status: $status, ')
          ..write('registeredAt: $registeredAt, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('revokedAt: $revokedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DutySessionsTable extends DutySessions
    with TableInfo<$DutySessionsTable, DutySession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DutySessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assignmentIdMeta = const VerificationMeta(
    'assignmentId',
  );
  @override
  late final GeneratedColumn<String> assignmentId = GeneratedColumn<String>(
    'assignment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _guardUserIdMeta = const VerificationMeta(
    'guardUserId',
  );
  @override
  late final GeneratedColumn<String> guardUserId = GeneratedColumn<String>(
    'guard_user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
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
  static const VerificationMeta _checkInServerAtMeta = const VerificationMeta(
    'checkInServerAt',
  );
  @override
  late final GeneratedColumn<DateTime> checkInServerAt =
      GeneratedColumn<DateTime>(
        'check_in_server_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _checkOutServerAtMeta = const VerificationMeta(
    'checkOutServerAt',
  );
  @override
  late final GeneratedColumn<DateTime> checkOutServerAt =
      GeneratedColumn<DateTime>(
        'check_out_server_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _checkInDeviceAtMeta = const VerificationMeta(
    'checkInDeviceAt',
  );
  @override
  late final GeneratedColumn<DateTime> checkInDeviceAt =
      GeneratedColumn<DateTime>(
        'check_in_device_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _checkOutDeviceAtMeta = const VerificationMeta(
    'checkOutDeviceAt',
  );
  @override
  late final GeneratedColumn<DateTime> checkOutDeviceAt =
      GeneratedColumn<DateTime>(
        'check_out_device_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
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
    id,
    assignmentId,
    guardUserId,
    deviceId,
    status,
    checkInServerAt,
    checkOutServerAt,
    checkInDeviceAt,
    checkOutDeviceAt,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'duty_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<DutySession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('assignment_id')) {
      context.handle(
        _assignmentIdMeta,
        assignmentId.isAcceptableOrUnknown(
          data['assignment_id']!,
          _assignmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_assignmentIdMeta);
    }
    if (data.containsKey('guard_user_id')) {
      context.handle(
        _guardUserIdMeta,
        guardUserId.isAcceptableOrUnknown(
          data['guard_user_id']!,
          _guardUserIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_guardUserIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('check_in_server_at')) {
      context.handle(
        _checkInServerAtMeta,
        checkInServerAt.isAcceptableOrUnknown(
          data['check_in_server_at']!,
          _checkInServerAtMeta,
        ),
      );
    }
    if (data.containsKey('check_out_server_at')) {
      context.handle(
        _checkOutServerAtMeta,
        checkOutServerAt.isAcceptableOrUnknown(
          data['check_out_server_at']!,
          _checkOutServerAtMeta,
        ),
      );
    }
    if (data.containsKey('check_in_device_at')) {
      context.handle(
        _checkInDeviceAtMeta,
        checkInDeviceAt.isAcceptableOrUnknown(
          data['check_in_device_at']!,
          _checkInDeviceAtMeta,
        ),
      );
    }
    if (data.containsKey('check_out_device_at')) {
      context.handle(
        _checkOutDeviceAtMeta,
        checkOutDeviceAt.isAcceptableOrUnknown(
          data['check_out_device_at']!,
          _checkOutDeviceAtMeta,
        ),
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DutySession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DutySession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      assignmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assignment_id'],
      )!,
      guardUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}guard_user_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      checkInServerAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}check_in_server_at'],
      ),
      checkOutServerAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}check_out_server_at'],
      ),
      checkInDeviceAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}check_in_device_at'],
      ),
      checkOutDeviceAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}check_out_device_at'],
      ),
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $DutySessionsTable createAlias(String alias) {
    return $DutySessionsTable(attachedDatabase, alias);
  }
}

class DutySession extends DataClass implements Insertable<DutySession> {
  final String id;
  final String assignmentId;
  final String guardUserId;
  final String deviceId;
  final String status;
  final DateTime? checkInServerAt;
  final DateTime? checkOutServerAt;
  final DateTime? checkInDeviceAt;
  final DateTime? checkOutDeviceAt;
  final DateTime? syncedAt;
  const DutySession({
    required this.id,
    required this.assignmentId,
    required this.guardUserId,
    required this.deviceId,
    required this.status,
    this.checkInServerAt,
    this.checkOutServerAt,
    this.checkInDeviceAt,
    this.checkOutDeviceAt,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['assignment_id'] = Variable<String>(assignmentId);
    map['guard_user_id'] = Variable<String>(guardUserId);
    map['device_id'] = Variable<String>(deviceId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || checkInServerAt != null) {
      map['check_in_server_at'] = Variable<DateTime>(checkInServerAt);
    }
    if (!nullToAbsent || checkOutServerAt != null) {
      map['check_out_server_at'] = Variable<DateTime>(checkOutServerAt);
    }
    if (!nullToAbsent || checkInDeviceAt != null) {
      map['check_in_device_at'] = Variable<DateTime>(checkInDeviceAt);
    }
    if (!nullToAbsent || checkOutDeviceAt != null) {
      map['check_out_device_at'] = Variable<DateTime>(checkOutDeviceAt);
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  DutySessionsCompanion toCompanion(bool nullToAbsent) {
    return DutySessionsCompanion(
      id: Value(id),
      assignmentId: Value(assignmentId),
      guardUserId: Value(guardUserId),
      deviceId: Value(deviceId),
      status: Value(status),
      checkInServerAt: checkInServerAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkInServerAt),
      checkOutServerAt: checkOutServerAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkOutServerAt),
      checkInDeviceAt: checkInDeviceAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkInDeviceAt),
      checkOutDeviceAt: checkOutDeviceAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkOutDeviceAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory DutySession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DutySession(
      id: serializer.fromJson<String>(json['id']),
      assignmentId: serializer.fromJson<String>(json['assignmentId']),
      guardUserId: serializer.fromJson<String>(json['guardUserId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      status: serializer.fromJson<String>(json['status']),
      checkInServerAt: serializer.fromJson<DateTime?>(json['checkInServerAt']),
      checkOutServerAt: serializer.fromJson<DateTime?>(
        json['checkOutServerAt'],
      ),
      checkInDeviceAt: serializer.fromJson<DateTime?>(json['checkInDeviceAt']),
      checkOutDeviceAt: serializer.fromJson<DateTime?>(
        json['checkOutDeviceAt'],
      ),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'assignmentId': serializer.toJson<String>(assignmentId),
      'guardUserId': serializer.toJson<String>(guardUserId),
      'deviceId': serializer.toJson<String>(deviceId),
      'status': serializer.toJson<String>(status),
      'checkInServerAt': serializer.toJson<DateTime?>(checkInServerAt),
      'checkOutServerAt': serializer.toJson<DateTime?>(checkOutServerAt),
      'checkInDeviceAt': serializer.toJson<DateTime?>(checkInDeviceAt),
      'checkOutDeviceAt': serializer.toJson<DateTime?>(checkOutDeviceAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  DutySession copyWith({
    String? id,
    String? assignmentId,
    String? guardUserId,
    String? deviceId,
    String? status,
    Value<DateTime?> checkInServerAt = const Value.absent(),
    Value<DateTime?> checkOutServerAt = const Value.absent(),
    Value<DateTime?> checkInDeviceAt = const Value.absent(),
    Value<DateTime?> checkOutDeviceAt = const Value.absent(),
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => DutySession(
    id: id ?? this.id,
    assignmentId: assignmentId ?? this.assignmentId,
    guardUserId: guardUserId ?? this.guardUserId,
    deviceId: deviceId ?? this.deviceId,
    status: status ?? this.status,
    checkInServerAt: checkInServerAt.present
        ? checkInServerAt.value
        : this.checkInServerAt,
    checkOutServerAt: checkOutServerAt.present
        ? checkOutServerAt.value
        : this.checkOutServerAt,
    checkInDeviceAt: checkInDeviceAt.present
        ? checkInDeviceAt.value
        : this.checkInDeviceAt,
    checkOutDeviceAt: checkOutDeviceAt.present
        ? checkOutDeviceAt.value
        : this.checkOutDeviceAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  DutySession copyWithCompanion(DutySessionsCompanion data) {
    return DutySession(
      id: data.id.present ? data.id.value : this.id,
      assignmentId: data.assignmentId.present
          ? data.assignmentId.value
          : this.assignmentId,
      guardUserId: data.guardUserId.present
          ? data.guardUserId.value
          : this.guardUserId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      status: data.status.present ? data.status.value : this.status,
      checkInServerAt: data.checkInServerAt.present
          ? data.checkInServerAt.value
          : this.checkInServerAt,
      checkOutServerAt: data.checkOutServerAt.present
          ? data.checkOutServerAt.value
          : this.checkOutServerAt,
      checkInDeviceAt: data.checkInDeviceAt.present
          ? data.checkInDeviceAt.value
          : this.checkInDeviceAt,
      checkOutDeviceAt: data.checkOutDeviceAt.present
          ? data.checkOutDeviceAt.value
          : this.checkOutDeviceAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DutySession(')
          ..write('id: $id, ')
          ..write('assignmentId: $assignmentId, ')
          ..write('guardUserId: $guardUserId, ')
          ..write('deviceId: $deviceId, ')
          ..write('status: $status, ')
          ..write('checkInServerAt: $checkInServerAt, ')
          ..write('checkOutServerAt: $checkOutServerAt, ')
          ..write('checkInDeviceAt: $checkInDeviceAt, ')
          ..write('checkOutDeviceAt: $checkOutDeviceAt, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    assignmentId,
    guardUserId,
    deviceId,
    status,
    checkInServerAt,
    checkOutServerAt,
    checkInDeviceAt,
    checkOutDeviceAt,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DutySession &&
          other.id == this.id &&
          other.assignmentId == this.assignmentId &&
          other.guardUserId == this.guardUserId &&
          other.deviceId == this.deviceId &&
          other.status == this.status &&
          other.checkInServerAt == this.checkInServerAt &&
          other.checkOutServerAt == this.checkOutServerAt &&
          other.checkInDeviceAt == this.checkInDeviceAt &&
          other.checkOutDeviceAt == this.checkOutDeviceAt &&
          other.syncedAt == this.syncedAt);
}

class DutySessionsCompanion extends UpdateCompanion<DutySession> {
  final Value<String> id;
  final Value<String> assignmentId;
  final Value<String> guardUserId;
  final Value<String> deviceId;
  final Value<String> status;
  final Value<DateTime?> checkInServerAt;
  final Value<DateTime?> checkOutServerAt;
  final Value<DateTime?> checkInDeviceAt;
  final Value<DateTime?> checkOutDeviceAt;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const DutySessionsCompanion({
    this.id = const Value.absent(),
    this.assignmentId = const Value.absent(),
    this.guardUserId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.status = const Value.absent(),
    this.checkInServerAt = const Value.absent(),
    this.checkOutServerAt = const Value.absent(),
    this.checkInDeviceAt = const Value.absent(),
    this.checkOutDeviceAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DutySessionsCompanion.insert({
    required String id,
    required String assignmentId,
    required String guardUserId,
    required String deviceId,
    required String status,
    this.checkInServerAt = const Value.absent(),
    this.checkOutServerAt = const Value.absent(),
    this.checkInDeviceAt = const Value.absent(),
    this.checkOutDeviceAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       assignmentId = Value(assignmentId),
       guardUserId = Value(guardUserId),
       deviceId = Value(deviceId),
       status = Value(status);
  static Insertable<DutySession> custom({
    Expression<String>? id,
    Expression<String>? assignmentId,
    Expression<String>? guardUserId,
    Expression<String>? deviceId,
    Expression<String>? status,
    Expression<DateTime>? checkInServerAt,
    Expression<DateTime>? checkOutServerAt,
    Expression<DateTime>? checkInDeviceAt,
    Expression<DateTime>? checkOutDeviceAt,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (assignmentId != null) 'assignment_id': assignmentId,
      if (guardUserId != null) 'guard_user_id': guardUserId,
      if (deviceId != null) 'device_id': deviceId,
      if (status != null) 'status': status,
      if (checkInServerAt != null) 'check_in_server_at': checkInServerAt,
      if (checkOutServerAt != null) 'check_out_server_at': checkOutServerAt,
      if (checkInDeviceAt != null) 'check_in_device_at': checkInDeviceAt,
      if (checkOutDeviceAt != null) 'check_out_device_at': checkOutDeviceAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DutySessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? assignmentId,
    Value<String>? guardUserId,
    Value<String>? deviceId,
    Value<String>? status,
    Value<DateTime?>? checkInServerAt,
    Value<DateTime?>? checkOutServerAt,
    Value<DateTime?>? checkInDeviceAt,
    Value<DateTime?>? checkOutDeviceAt,
    Value<DateTime?>? syncedAt,
    Value<int>? rowid,
  }) {
    return DutySessionsCompanion(
      id: id ?? this.id,
      assignmentId: assignmentId ?? this.assignmentId,
      guardUserId: guardUserId ?? this.guardUserId,
      deviceId: deviceId ?? this.deviceId,
      status: status ?? this.status,
      checkInServerAt: checkInServerAt ?? this.checkInServerAt,
      checkOutServerAt: checkOutServerAt ?? this.checkOutServerAt,
      checkInDeviceAt: checkInDeviceAt ?? this.checkInDeviceAt,
      checkOutDeviceAt: checkOutDeviceAt ?? this.checkOutDeviceAt,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (assignmentId.present) {
      map['assignment_id'] = Variable<String>(assignmentId.value);
    }
    if (guardUserId.present) {
      map['guard_user_id'] = Variable<String>(guardUserId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (checkInServerAt.present) {
      map['check_in_server_at'] = Variable<DateTime>(checkInServerAt.value);
    }
    if (checkOutServerAt.present) {
      map['check_out_server_at'] = Variable<DateTime>(checkOutServerAt.value);
    }
    if (checkInDeviceAt.present) {
      map['check_in_device_at'] = Variable<DateTime>(checkInDeviceAt.value);
    }
    if (checkOutDeviceAt.present) {
      map['check_out_device_at'] = Variable<DateTime>(checkOutDeviceAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DutySessionsCompanion(')
          ..write('id: $id, ')
          ..write('assignmentId: $assignmentId, ')
          ..write('guardUserId: $guardUserId, ')
          ..write('deviceId: $deviceId, ')
          ..write('status: $status, ')
          ..write('checkInServerAt: $checkInServerAt, ')
          ..write('checkOutServerAt: $checkOutServerAt, ')
          ..write('checkInDeviceAt: $checkInDeviceAt, ')
          ..write('checkOutDeviceAt: $checkOutDeviceAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PatrolSessionsTable extends PatrolSessions
    with TableInfo<$PatrolSessionsTable, PatrolSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PatrolSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dutySessionIdMeta = const VerificationMeta(
    'dutySessionId',
  );
  @override
  late final GeneratedColumn<String> dutySessionId = GeneratedColumn<String>(
    'duty_session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _guardUserIdMeta = const VerificationMeta(
    'guardUserId',
  );
  @override
  late final GeneratedColumn<String> guardUserId = GeneratedColumn<String>(
    'guard_user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assignmentIdMeta = const VerificationMeta(
    'assignmentId',
  );
  @override
  late final GeneratedColumn<String> assignmentId = GeneratedColumn<String>(
    'assignment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeIdMeta = const VerificationMeta(
    'routeId',
  );
  @override
  late final GeneratedColumn<String> routeId = GeneratedColumn<String>(
    'route_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeVersionSnapshotMeta =
      const VerificationMeta('routeVersionSnapshot');
  @override
  late final GeneratedColumn<int> routeVersionSnapshot = GeneratedColumn<int>(
    'route_version_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _runNumberMeta = const VerificationMeta(
    'runNumber',
  );
  @override
  late final GeneratedColumn<int> runNumber = GeneratedColumn<int>(
    'run_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sequenceModeSnapshotMeta =
      const VerificationMeta('sequenceModeSnapshot');
  @override
  late final GeneratedColumn<String> sequenceModeSnapshot =
      GeneratedColumn<String>(
        'sequence_mode_snapshot',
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
  static const VerificationMeta _startedAtServerMeta = const VerificationMeta(
    'startedAtServer',
  );
  @override
  late final GeneratedColumn<DateTime> startedAtServer =
      GeneratedColumn<DateTime>(
        'started_at_server',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _completedAtServerMeta = const VerificationMeta(
    'completedAtServer',
  );
  @override
  late final GeneratedColumn<DateTime> completedAtServer =
      GeneratedColumn<DateTime>(
        'completed_at_server',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _startedAtDeviceMeta = const VerificationMeta(
    'startedAtDevice',
  );
  @override
  late final GeneratedColumn<DateTime> startedAtDevice =
      GeneratedColumn<DateTime>(
        'started_at_device',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _completedAtDeviceMeta = const VerificationMeta(
    'completedAtDevice',
  );
  @override
  late final GeneratedColumn<DateTime> completedAtDevice =
      GeneratedColumn<DateTime>(
        'completed_at_device',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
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
    id,
    dutySessionId,
    guardUserId,
    assignmentId,
    routeId,
    routeVersionSnapshot,
    runNumber,
    sequenceModeSnapshot,
    status,
    startedAtServer,
    completedAtServer,
    startedAtDevice,
    completedAtDevice,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'patrol_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<PatrolSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('duty_session_id')) {
      context.handle(
        _dutySessionIdMeta,
        dutySessionId.isAcceptableOrUnknown(
          data['duty_session_id']!,
          _dutySessionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dutySessionIdMeta);
    }
    if (data.containsKey('guard_user_id')) {
      context.handle(
        _guardUserIdMeta,
        guardUserId.isAcceptableOrUnknown(
          data['guard_user_id']!,
          _guardUserIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_guardUserIdMeta);
    }
    if (data.containsKey('assignment_id')) {
      context.handle(
        _assignmentIdMeta,
        assignmentId.isAcceptableOrUnknown(
          data['assignment_id']!,
          _assignmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_assignmentIdMeta);
    }
    if (data.containsKey('route_id')) {
      context.handle(
        _routeIdMeta,
        routeId.isAcceptableOrUnknown(data['route_id']!, _routeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routeIdMeta);
    }
    if (data.containsKey('route_version_snapshot')) {
      context.handle(
        _routeVersionSnapshotMeta,
        routeVersionSnapshot.isAcceptableOrUnknown(
          data['route_version_snapshot']!,
          _routeVersionSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_routeVersionSnapshotMeta);
    }
    if (data.containsKey('run_number')) {
      context.handle(
        _runNumberMeta,
        runNumber.isAcceptableOrUnknown(data['run_number']!, _runNumberMeta),
      );
    }
    if (data.containsKey('sequence_mode_snapshot')) {
      context.handle(
        _sequenceModeSnapshotMeta,
        sequenceModeSnapshot.isAcceptableOrUnknown(
          data['sequence_mode_snapshot']!,
          _sequenceModeSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sequenceModeSnapshotMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('started_at_server')) {
      context.handle(
        _startedAtServerMeta,
        startedAtServer.isAcceptableOrUnknown(
          data['started_at_server']!,
          _startedAtServerMeta,
        ),
      );
    }
    if (data.containsKey('completed_at_server')) {
      context.handle(
        _completedAtServerMeta,
        completedAtServer.isAcceptableOrUnknown(
          data['completed_at_server']!,
          _completedAtServerMeta,
        ),
      );
    }
    if (data.containsKey('started_at_device')) {
      context.handle(
        _startedAtDeviceMeta,
        startedAtDevice.isAcceptableOrUnknown(
          data['started_at_device']!,
          _startedAtDeviceMeta,
        ),
      );
    }
    if (data.containsKey('completed_at_device')) {
      context.handle(
        _completedAtDeviceMeta,
        completedAtDevice.isAcceptableOrUnknown(
          data['completed_at_device']!,
          _completedAtDeviceMeta,
        ),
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PatrolSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PatrolSession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      dutySessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}duty_session_id'],
      )!,
      guardUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}guard_user_id'],
      )!,
      assignmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assignment_id'],
      )!,
      routeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route_id'],
      )!,
      routeVersionSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}route_version_snapshot'],
      )!,
      runNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}run_number'],
      )!,
      sequenceModeSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sequence_mode_snapshot'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      startedAtServer: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at_server'],
      ),
      completedAtServer: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at_server'],
      ),
      startedAtDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at_device'],
      ),
      completedAtDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at_device'],
      ),
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $PatrolSessionsTable createAlias(String alias) {
    return $PatrolSessionsTable(attachedDatabase, alias);
  }
}

class PatrolSession extends DataClass implements Insertable<PatrolSession> {
  final String id;
  final String dutySessionId;
  final String guardUserId;
  final String assignmentId;
  final String routeId;
  final int routeVersionSnapshot;
  final int runNumber;
  final String sequenceModeSnapshot;
  final String status;
  final DateTime? startedAtServer;
  final DateTime? completedAtServer;
  final DateTime? startedAtDevice;
  final DateTime? completedAtDevice;
  final DateTime? syncedAt;
  const PatrolSession({
    required this.id,
    required this.dutySessionId,
    required this.guardUserId,
    required this.assignmentId,
    required this.routeId,
    required this.routeVersionSnapshot,
    required this.runNumber,
    required this.sequenceModeSnapshot,
    required this.status,
    this.startedAtServer,
    this.completedAtServer,
    this.startedAtDevice,
    this.completedAtDevice,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['duty_session_id'] = Variable<String>(dutySessionId);
    map['guard_user_id'] = Variable<String>(guardUserId);
    map['assignment_id'] = Variable<String>(assignmentId);
    map['route_id'] = Variable<String>(routeId);
    map['route_version_snapshot'] = Variable<int>(routeVersionSnapshot);
    map['run_number'] = Variable<int>(runNumber);
    map['sequence_mode_snapshot'] = Variable<String>(sequenceModeSnapshot);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || startedAtServer != null) {
      map['started_at_server'] = Variable<DateTime>(startedAtServer);
    }
    if (!nullToAbsent || completedAtServer != null) {
      map['completed_at_server'] = Variable<DateTime>(completedAtServer);
    }
    if (!nullToAbsent || startedAtDevice != null) {
      map['started_at_device'] = Variable<DateTime>(startedAtDevice);
    }
    if (!nullToAbsent || completedAtDevice != null) {
      map['completed_at_device'] = Variable<DateTime>(completedAtDevice);
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  PatrolSessionsCompanion toCompanion(bool nullToAbsent) {
    return PatrolSessionsCompanion(
      id: Value(id),
      dutySessionId: Value(dutySessionId),
      guardUserId: Value(guardUserId),
      assignmentId: Value(assignmentId),
      routeId: Value(routeId),
      routeVersionSnapshot: Value(routeVersionSnapshot),
      runNumber: Value(runNumber),
      sequenceModeSnapshot: Value(sequenceModeSnapshot),
      status: Value(status),
      startedAtServer: startedAtServer == null && nullToAbsent
          ? const Value.absent()
          : Value(startedAtServer),
      completedAtServer: completedAtServer == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAtServer),
      startedAtDevice: startedAtDevice == null && nullToAbsent
          ? const Value.absent()
          : Value(startedAtDevice),
      completedAtDevice: completedAtDevice == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAtDevice),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory PatrolSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PatrolSession(
      id: serializer.fromJson<String>(json['id']),
      dutySessionId: serializer.fromJson<String>(json['dutySessionId']),
      guardUserId: serializer.fromJson<String>(json['guardUserId']),
      assignmentId: serializer.fromJson<String>(json['assignmentId']),
      routeId: serializer.fromJson<String>(json['routeId']),
      routeVersionSnapshot: serializer.fromJson<int>(
        json['routeVersionSnapshot'],
      ),
      runNumber: serializer.fromJson<int>(json['runNumber']),
      sequenceModeSnapshot: serializer.fromJson<String>(
        json['sequenceModeSnapshot'],
      ),
      status: serializer.fromJson<String>(json['status']),
      startedAtServer: serializer.fromJson<DateTime?>(json['startedAtServer']),
      completedAtServer: serializer.fromJson<DateTime?>(
        json['completedAtServer'],
      ),
      startedAtDevice: serializer.fromJson<DateTime?>(json['startedAtDevice']),
      completedAtDevice: serializer.fromJson<DateTime?>(
        json['completedAtDevice'],
      ),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'dutySessionId': serializer.toJson<String>(dutySessionId),
      'guardUserId': serializer.toJson<String>(guardUserId),
      'assignmentId': serializer.toJson<String>(assignmentId),
      'routeId': serializer.toJson<String>(routeId),
      'routeVersionSnapshot': serializer.toJson<int>(routeVersionSnapshot),
      'runNumber': serializer.toJson<int>(runNumber),
      'sequenceModeSnapshot': serializer.toJson<String>(sequenceModeSnapshot),
      'status': serializer.toJson<String>(status),
      'startedAtServer': serializer.toJson<DateTime?>(startedAtServer),
      'completedAtServer': serializer.toJson<DateTime?>(completedAtServer),
      'startedAtDevice': serializer.toJson<DateTime?>(startedAtDevice),
      'completedAtDevice': serializer.toJson<DateTime?>(completedAtDevice),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  PatrolSession copyWith({
    String? id,
    String? dutySessionId,
    String? guardUserId,
    String? assignmentId,
    String? routeId,
    int? routeVersionSnapshot,
    int? runNumber,
    String? sequenceModeSnapshot,
    String? status,
    Value<DateTime?> startedAtServer = const Value.absent(),
    Value<DateTime?> completedAtServer = const Value.absent(),
    Value<DateTime?> startedAtDevice = const Value.absent(),
    Value<DateTime?> completedAtDevice = const Value.absent(),
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => PatrolSession(
    id: id ?? this.id,
    dutySessionId: dutySessionId ?? this.dutySessionId,
    guardUserId: guardUserId ?? this.guardUserId,
    assignmentId: assignmentId ?? this.assignmentId,
    routeId: routeId ?? this.routeId,
    routeVersionSnapshot: routeVersionSnapshot ?? this.routeVersionSnapshot,
    runNumber: runNumber ?? this.runNumber,
    sequenceModeSnapshot: sequenceModeSnapshot ?? this.sequenceModeSnapshot,
    status: status ?? this.status,
    startedAtServer: startedAtServer.present
        ? startedAtServer.value
        : this.startedAtServer,
    completedAtServer: completedAtServer.present
        ? completedAtServer.value
        : this.completedAtServer,
    startedAtDevice: startedAtDevice.present
        ? startedAtDevice.value
        : this.startedAtDevice,
    completedAtDevice: completedAtDevice.present
        ? completedAtDevice.value
        : this.completedAtDevice,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  PatrolSession copyWithCompanion(PatrolSessionsCompanion data) {
    return PatrolSession(
      id: data.id.present ? data.id.value : this.id,
      dutySessionId: data.dutySessionId.present
          ? data.dutySessionId.value
          : this.dutySessionId,
      guardUserId: data.guardUserId.present
          ? data.guardUserId.value
          : this.guardUserId,
      assignmentId: data.assignmentId.present
          ? data.assignmentId.value
          : this.assignmentId,
      routeId: data.routeId.present ? data.routeId.value : this.routeId,
      routeVersionSnapshot: data.routeVersionSnapshot.present
          ? data.routeVersionSnapshot.value
          : this.routeVersionSnapshot,
      runNumber: data.runNumber.present ? data.runNumber.value : this.runNumber,
      sequenceModeSnapshot: data.sequenceModeSnapshot.present
          ? data.sequenceModeSnapshot.value
          : this.sequenceModeSnapshot,
      status: data.status.present ? data.status.value : this.status,
      startedAtServer: data.startedAtServer.present
          ? data.startedAtServer.value
          : this.startedAtServer,
      completedAtServer: data.completedAtServer.present
          ? data.completedAtServer.value
          : this.completedAtServer,
      startedAtDevice: data.startedAtDevice.present
          ? data.startedAtDevice.value
          : this.startedAtDevice,
      completedAtDevice: data.completedAtDevice.present
          ? data.completedAtDevice.value
          : this.completedAtDevice,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PatrolSession(')
          ..write('id: $id, ')
          ..write('dutySessionId: $dutySessionId, ')
          ..write('guardUserId: $guardUserId, ')
          ..write('assignmentId: $assignmentId, ')
          ..write('routeId: $routeId, ')
          ..write('routeVersionSnapshot: $routeVersionSnapshot, ')
          ..write('runNumber: $runNumber, ')
          ..write('sequenceModeSnapshot: $sequenceModeSnapshot, ')
          ..write('status: $status, ')
          ..write('startedAtServer: $startedAtServer, ')
          ..write('completedAtServer: $completedAtServer, ')
          ..write('startedAtDevice: $startedAtDevice, ')
          ..write('completedAtDevice: $completedAtDevice, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    dutySessionId,
    guardUserId,
    assignmentId,
    routeId,
    routeVersionSnapshot,
    runNumber,
    sequenceModeSnapshot,
    status,
    startedAtServer,
    completedAtServer,
    startedAtDevice,
    completedAtDevice,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PatrolSession &&
          other.id == this.id &&
          other.dutySessionId == this.dutySessionId &&
          other.guardUserId == this.guardUserId &&
          other.assignmentId == this.assignmentId &&
          other.routeId == this.routeId &&
          other.routeVersionSnapshot == this.routeVersionSnapshot &&
          other.runNumber == this.runNumber &&
          other.sequenceModeSnapshot == this.sequenceModeSnapshot &&
          other.status == this.status &&
          other.startedAtServer == this.startedAtServer &&
          other.completedAtServer == this.completedAtServer &&
          other.startedAtDevice == this.startedAtDevice &&
          other.completedAtDevice == this.completedAtDevice &&
          other.syncedAt == this.syncedAt);
}

class PatrolSessionsCompanion extends UpdateCompanion<PatrolSession> {
  final Value<String> id;
  final Value<String> dutySessionId;
  final Value<String> guardUserId;
  final Value<String> assignmentId;
  final Value<String> routeId;
  final Value<int> routeVersionSnapshot;
  final Value<int> runNumber;
  final Value<String> sequenceModeSnapshot;
  final Value<String> status;
  final Value<DateTime?> startedAtServer;
  final Value<DateTime?> completedAtServer;
  final Value<DateTime?> startedAtDevice;
  final Value<DateTime?> completedAtDevice;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const PatrolSessionsCompanion({
    this.id = const Value.absent(),
    this.dutySessionId = const Value.absent(),
    this.guardUserId = const Value.absent(),
    this.assignmentId = const Value.absent(),
    this.routeId = const Value.absent(),
    this.routeVersionSnapshot = const Value.absent(),
    this.runNumber = const Value.absent(),
    this.sequenceModeSnapshot = const Value.absent(),
    this.status = const Value.absent(),
    this.startedAtServer = const Value.absent(),
    this.completedAtServer = const Value.absent(),
    this.startedAtDevice = const Value.absent(),
    this.completedAtDevice = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PatrolSessionsCompanion.insert({
    required String id,
    required String dutySessionId,
    required String guardUserId,
    required String assignmentId,
    required String routeId,
    required int routeVersionSnapshot,
    this.runNumber = const Value.absent(),
    required String sequenceModeSnapshot,
    required String status,
    this.startedAtServer = const Value.absent(),
    this.completedAtServer = const Value.absent(),
    this.startedAtDevice = const Value.absent(),
    this.completedAtDevice = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       dutySessionId = Value(dutySessionId),
       guardUserId = Value(guardUserId),
       assignmentId = Value(assignmentId),
       routeId = Value(routeId),
       routeVersionSnapshot = Value(routeVersionSnapshot),
       sequenceModeSnapshot = Value(sequenceModeSnapshot),
       status = Value(status);
  static Insertable<PatrolSession> custom({
    Expression<String>? id,
    Expression<String>? dutySessionId,
    Expression<String>? guardUserId,
    Expression<String>? assignmentId,
    Expression<String>? routeId,
    Expression<int>? routeVersionSnapshot,
    Expression<int>? runNumber,
    Expression<String>? sequenceModeSnapshot,
    Expression<String>? status,
    Expression<DateTime>? startedAtServer,
    Expression<DateTime>? completedAtServer,
    Expression<DateTime>? startedAtDevice,
    Expression<DateTime>? completedAtDevice,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dutySessionId != null) 'duty_session_id': dutySessionId,
      if (guardUserId != null) 'guard_user_id': guardUserId,
      if (assignmentId != null) 'assignment_id': assignmentId,
      if (routeId != null) 'route_id': routeId,
      if (routeVersionSnapshot != null)
        'route_version_snapshot': routeVersionSnapshot,
      if (runNumber != null) 'run_number': runNumber,
      if (sequenceModeSnapshot != null)
        'sequence_mode_snapshot': sequenceModeSnapshot,
      if (status != null) 'status': status,
      if (startedAtServer != null) 'started_at_server': startedAtServer,
      if (completedAtServer != null) 'completed_at_server': completedAtServer,
      if (startedAtDevice != null) 'started_at_device': startedAtDevice,
      if (completedAtDevice != null) 'completed_at_device': completedAtDevice,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PatrolSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? dutySessionId,
    Value<String>? guardUserId,
    Value<String>? assignmentId,
    Value<String>? routeId,
    Value<int>? routeVersionSnapshot,
    Value<int>? runNumber,
    Value<String>? sequenceModeSnapshot,
    Value<String>? status,
    Value<DateTime?>? startedAtServer,
    Value<DateTime?>? completedAtServer,
    Value<DateTime?>? startedAtDevice,
    Value<DateTime?>? completedAtDevice,
    Value<DateTime?>? syncedAt,
    Value<int>? rowid,
  }) {
    return PatrolSessionsCompanion(
      id: id ?? this.id,
      dutySessionId: dutySessionId ?? this.dutySessionId,
      guardUserId: guardUserId ?? this.guardUserId,
      assignmentId: assignmentId ?? this.assignmentId,
      routeId: routeId ?? this.routeId,
      routeVersionSnapshot: routeVersionSnapshot ?? this.routeVersionSnapshot,
      runNumber: runNumber ?? this.runNumber,
      sequenceModeSnapshot: sequenceModeSnapshot ?? this.sequenceModeSnapshot,
      status: status ?? this.status,
      startedAtServer: startedAtServer ?? this.startedAtServer,
      completedAtServer: completedAtServer ?? this.completedAtServer,
      startedAtDevice: startedAtDevice ?? this.startedAtDevice,
      completedAtDevice: completedAtDevice ?? this.completedAtDevice,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (dutySessionId.present) {
      map['duty_session_id'] = Variable<String>(dutySessionId.value);
    }
    if (guardUserId.present) {
      map['guard_user_id'] = Variable<String>(guardUserId.value);
    }
    if (assignmentId.present) {
      map['assignment_id'] = Variable<String>(assignmentId.value);
    }
    if (routeId.present) {
      map['route_id'] = Variable<String>(routeId.value);
    }
    if (routeVersionSnapshot.present) {
      map['route_version_snapshot'] = Variable<int>(routeVersionSnapshot.value);
    }
    if (runNumber.present) {
      map['run_number'] = Variable<int>(runNumber.value);
    }
    if (sequenceModeSnapshot.present) {
      map['sequence_mode_snapshot'] = Variable<String>(
        sequenceModeSnapshot.value,
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (startedAtServer.present) {
      map['started_at_server'] = Variable<DateTime>(startedAtServer.value);
    }
    if (completedAtServer.present) {
      map['completed_at_server'] = Variable<DateTime>(completedAtServer.value);
    }
    if (startedAtDevice.present) {
      map['started_at_device'] = Variable<DateTime>(startedAtDevice.value);
    }
    if (completedAtDevice.present) {
      map['completed_at_device'] = Variable<DateTime>(completedAtDevice.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PatrolSessionsCompanion(')
          ..write('id: $id, ')
          ..write('dutySessionId: $dutySessionId, ')
          ..write('guardUserId: $guardUserId, ')
          ..write('assignmentId: $assignmentId, ')
          ..write('routeId: $routeId, ')
          ..write('routeVersionSnapshot: $routeVersionSnapshot, ')
          ..write('runNumber: $runNumber, ')
          ..write('sequenceModeSnapshot: $sequenceModeSnapshot, ')
          ..write('status: $status, ')
          ..write('startedAtServer: $startedAtServer, ')
          ..write('completedAtServer: $completedAtServer, ')
          ..write('startedAtDevice: $startedAtDevice, ')
          ..write('completedAtDevice: $completedAtDevice, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PatrolEventsTable extends PatrolEvents
    with TableInfo<$PatrolEventsTable, PatrolEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PatrolEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patrolSessionIdMeta = const VerificationMeta(
    'patrolSessionId',
  );
  @override
  late final GeneratedColumn<String> patrolSessionId = GeneratedColumn<String>(
    'patrol_session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checkpointIdMeta = const VerificationMeta(
    'checkpointId',
  );
  @override
  late final GeneratedColumn<String> checkpointId = GeneratedColumn<String>(
    'checkpoint_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventTypeMeta = const VerificationMeta(
    'eventType',
  );
  @override
  late final GeneratedColumn<String> eventType = GeneratedColumn<String>(
    'event_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sequenceOrderMeta = const VerificationMeta(
    'sequenceOrder',
  );
  @override
  late final GeneratedColumn<int> sequenceOrder = GeneratedColumn<int>(
    'sequence_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gpsAccuracyMMeta = const VerificationMeta(
    'gpsAccuracyM',
  );
  @override
  late final GeneratedColumn<double> gpsAccuracyM = GeneratedColumn<double>(
    'gps_accuracy_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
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
  static const VerificationMeta _photoSha256Meta = const VerificationMeta(
    'photoSha256',
  );
  @override
  late final GeneratedColumn<String> photoSha256 = GeneratedColumn<String>(
    'photo_sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _selfiePathMeta = const VerificationMeta(
    'selfiePath',
  );
  @override
  late final GeneratedColumn<String> selfiePath = GeneratedColumn<String>(
    'selfie_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _selfieSha256Meta = const VerificationMeta(
    'selfieSha256',
  );
  @override
  late final GeneratedColumn<String> selfieSha256 = GeneratedColumn<String>(
    'selfie_sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _faceResultMeta = const VerificationMeta(
    'faceResult',
  );
  @override
  late final GeneratedColumn<String> faceResult = GeneratedColumn<String>(
    'face_result',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _faceLivenessMeta = const VerificationMeta(
    'faceLiveness',
  );
  @override
  late final GeneratedColumn<String> faceLiveness = GeneratedColumn<String>(
    'face_liveness',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _faceModelVersionMeta = const VerificationMeta(
    'faceModelVersion',
  );
  @override
  late final GeneratedColumn<String> faceModelVersion = GeneratedColumn<String>(
    'face_model_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurredAtDeviceMeta = const VerificationMeta(
    'occurredAtDevice',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAtDevice =
      GeneratedColumn<DateTime>(
        'occurred_at_device',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _occurredAtServerMeta = const VerificationMeta(
    'occurredAtServer',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAtServer =
      GeneratedColumn<DateTime>(
        'occurred_at_server',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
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
  );
  static const VerificationMeta _localSequenceMeta = const VerificationMeta(
    'localSequence',
  );
  @override
  late final GeneratedColumn<int> localSequence = GeneratedColumn<int>(
    'local_sequence',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadHashMeta = const VerificationMeta(
    'payloadHash',
  );
  @override
  late final GeneratedColumn<String> payloadHash = GeneratedColumn<String>(
    'payload_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recordedAtDeviceMeta = const VerificationMeta(
    'recordedAtDevice',
  );
  @override
  late final GeneratedColumn<DateTime> recordedAtDevice =
      GeneratedColumn<DateTime>(
        'recorded_at_device',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _deviceTimezoneMeta = const VerificationMeta(
    'deviceTimezone',
  );
  @override
  late final GeneratedColumn<String> deviceTimezone = GeneratedColumn<String>(
    'device_timezone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    patrolSessionId,
    checkpointId,
    eventType,
    sequenceOrder,
    latitude,
    longitude,
    gpsAccuracyM,
    photoPath,
    photoSha256,
    selfiePath,
    selfieSha256,
    faceResult,
    faceLiveness,
    faceModelVersion,
    occurredAtDevice,
    occurredAtServer,
    syncedAt,
    idempotencyKey,
    localSequence,
    payloadHash,
    recordedAtDevice,
    deviceTimezone,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'patrol_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<PatrolEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patrol_session_id')) {
      context.handle(
        _patrolSessionIdMeta,
        patrolSessionId.isAcceptableOrUnknown(
          data['patrol_session_id']!,
          _patrolSessionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_patrolSessionIdMeta);
    }
    if (data.containsKey('checkpoint_id')) {
      context.handle(
        _checkpointIdMeta,
        checkpointId.isAcceptableOrUnknown(
          data['checkpoint_id']!,
          _checkpointIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_checkpointIdMeta);
    }
    if (data.containsKey('event_type')) {
      context.handle(
        _eventTypeMeta,
        eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_eventTypeMeta);
    }
    if (data.containsKey('sequence_order')) {
      context.handle(
        _sequenceOrderMeta,
        sequenceOrder.isAcceptableOrUnknown(
          data['sequence_order']!,
          _sequenceOrderMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sequenceOrderMeta);
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('gps_accuracy_m')) {
      context.handle(
        _gpsAccuracyMMeta,
        gpsAccuracyM.isAcceptableOrUnknown(
          data['gps_accuracy_m']!,
          _gpsAccuracyMMeta,
        ),
      );
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('photo_sha256')) {
      context.handle(
        _photoSha256Meta,
        photoSha256.isAcceptableOrUnknown(
          data['photo_sha256']!,
          _photoSha256Meta,
        ),
      );
    }
    if (data.containsKey('selfie_path')) {
      context.handle(
        _selfiePathMeta,
        selfiePath.isAcceptableOrUnknown(data['selfie_path']!, _selfiePathMeta),
      );
    }
    if (data.containsKey('selfie_sha256')) {
      context.handle(
        _selfieSha256Meta,
        selfieSha256.isAcceptableOrUnknown(
          data['selfie_sha256']!,
          _selfieSha256Meta,
        ),
      );
    }
    if (data.containsKey('face_result')) {
      context.handle(
        _faceResultMeta,
        faceResult.isAcceptableOrUnknown(data['face_result']!, _faceResultMeta),
      );
    }
    if (data.containsKey('face_liveness')) {
      context.handle(
        _faceLivenessMeta,
        faceLiveness.isAcceptableOrUnknown(
          data['face_liveness']!,
          _faceLivenessMeta,
        ),
      );
    }
    if (data.containsKey('face_model_version')) {
      context.handle(
        _faceModelVersionMeta,
        faceModelVersion.isAcceptableOrUnknown(
          data['face_model_version']!,
          _faceModelVersionMeta,
        ),
      );
    }
    if (data.containsKey('occurred_at_device')) {
      context.handle(
        _occurredAtDeviceMeta,
        occurredAtDevice.isAcceptableOrUnknown(
          data['occurred_at_device']!,
          _occurredAtDeviceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurredAtDeviceMeta);
    }
    if (data.containsKey('occurred_at_server')) {
      context.handle(
        _occurredAtServerMeta,
        occurredAtServer.isAcceptableOrUnknown(
          data['occurred_at_server']!,
          _occurredAtServerMeta,
        ),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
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
    if (data.containsKey('local_sequence')) {
      context.handle(
        _localSequenceMeta,
        localSequence.isAcceptableOrUnknown(
          data['local_sequence']!,
          _localSequenceMeta,
        ),
      );
    }
    if (data.containsKey('payload_hash')) {
      context.handle(
        _payloadHashMeta,
        payloadHash.isAcceptableOrUnknown(
          data['payload_hash']!,
          _payloadHashMeta,
        ),
      );
    }
    if (data.containsKey('recorded_at_device')) {
      context.handle(
        _recordedAtDeviceMeta,
        recordedAtDevice.isAcceptableOrUnknown(
          data['recorded_at_device']!,
          _recordedAtDeviceMeta,
        ),
      );
    }
    if (data.containsKey('device_timezone')) {
      context.handle(
        _deviceTimezoneMeta,
        deviceTimezone.isAcceptableOrUnknown(
          data['device_timezone']!,
          _deviceTimezoneMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PatrolEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PatrolEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      patrolSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patrol_session_id'],
      )!,
      checkpointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checkpoint_id'],
      )!,
      eventType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_type'],
      )!,
      sequenceOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence_order'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      gpsAccuracyM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}gps_accuracy_m'],
      ),
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      photoSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_sha256'],
      ),
      selfiePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selfie_path'],
      ),
      selfieSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selfie_sha256'],
      ),
      faceResult: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}face_result'],
      ),
      faceLiveness: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}face_liveness'],
      ),
      faceModelVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}face_model_version'],
      ),
      occurredAtDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at_device'],
      )!,
      occurredAtServer: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at_server'],
      ),
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      localSequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_sequence'],
      ),
      payloadHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_hash'],
      ),
      recordedAtDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at_device'],
      ),
      deviceTimezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_timezone'],
      ),
    );
  }

  @override
  $PatrolEventsTable createAlias(String alias) {
    return $PatrolEventsTable(attachedDatabase, alias);
  }
}

class PatrolEvent extends DataClass implements Insertable<PatrolEvent> {
  final String id;
  final String patrolSessionId;
  final String checkpointId;
  final String eventType;
  final int sequenceOrder;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracyM;
  final String? photoPath;
  final String? photoSha256;
  final String? selfiePath;
  final String? selfieSha256;
  final String? faceResult;
  final String? faceLiveness;
  final String? faceModelVersion;
  final DateTime occurredAtDevice;
  final DateTime? occurredAtServer;
  final DateTime? syncedAt;
  final String idempotencyKey;
  final int? localSequence;
  final String? payloadHash;
  final DateTime? recordedAtDevice;
  final String? deviceTimezone;
  const PatrolEvent({
    required this.id,
    required this.patrolSessionId,
    required this.checkpointId,
    required this.eventType,
    required this.sequenceOrder,
    this.latitude,
    this.longitude,
    this.gpsAccuracyM,
    this.photoPath,
    this.photoSha256,
    this.selfiePath,
    this.selfieSha256,
    this.faceResult,
    this.faceLiveness,
    this.faceModelVersion,
    required this.occurredAtDevice,
    this.occurredAtServer,
    this.syncedAt,
    required this.idempotencyKey,
    this.localSequence,
    this.payloadHash,
    this.recordedAtDevice,
    this.deviceTimezone,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patrol_session_id'] = Variable<String>(patrolSessionId);
    map['checkpoint_id'] = Variable<String>(checkpointId);
    map['event_type'] = Variable<String>(eventType);
    map['sequence_order'] = Variable<int>(sequenceOrder);
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || gpsAccuracyM != null) {
      map['gps_accuracy_m'] = Variable<double>(gpsAccuracyM);
    }
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || photoSha256 != null) {
      map['photo_sha256'] = Variable<String>(photoSha256);
    }
    if (!nullToAbsent || selfiePath != null) {
      map['selfie_path'] = Variable<String>(selfiePath);
    }
    if (!nullToAbsent || selfieSha256 != null) {
      map['selfie_sha256'] = Variable<String>(selfieSha256);
    }
    if (!nullToAbsent || faceResult != null) {
      map['face_result'] = Variable<String>(faceResult);
    }
    if (!nullToAbsent || faceLiveness != null) {
      map['face_liveness'] = Variable<String>(faceLiveness);
    }
    if (!nullToAbsent || faceModelVersion != null) {
      map['face_model_version'] = Variable<String>(faceModelVersion);
    }
    map['occurred_at_device'] = Variable<DateTime>(occurredAtDevice);
    if (!nullToAbsent || occurredAtServer != null) {
      map['occurred_at_server'] = Variable<DateTime>(occurredAtServer);
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    if (!nullToAbsent || localSequence != null) {
      map['local_sequence'] = Variable<int>(localSequence);
    }
    if (!nullToAbsent || payloadHash != null) {
      map['payload_hash'] = Variable<String>(payloadHash);
    }
    if (!nullToAbsent || recordedAtDevice != null) {
      map['recorded_at_device'] = Variable<DateTime>(recordedAtDevice);
    }
    if (!nullToAbsent || deviceTimezone != null) {
      map['device_timezone'] = Variable<String>(deviceTimezone);
    }
    return map;
  }

  PatrolEventsCompanion toCompanion(bool nullToAbsent) {
    return PatrolEventsCompanion(
      id: Value(id),
      patrolSessionId: Value(patrolSessionId),
      checkpointId: Value(checkpointId),
      eventType: Value(eventType),
      sequenceOrder: Value(sequenceOrder),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      gpsAccuracyM: gpsAccuracyM == null && nullToAbsent
          ? const Value.absent()
          : Value(gpsAccuracyM),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      photoSha256: photoSha256 == null && nullToAbsent
          ? const Value.absent()
          : Value(photoSha256),
      selfiePath: selfiePath == null && nullToAbsent
          ? const Value.absent()
          : Value(selfiePath),
      selfieSha256: selfieSha256 == null && nullToAbsent
          ? const Value.absent()
          : Value(selfieSha256),
      faceResult: faceResult == null && nullToAbsent
          ? const Value.absent()
          : Value(faceResult),
      faceLiveness: faceLiveness == null && nullToAbsent
          ? const Value.absent()
          : Value(faceLiveness),
      faceModelVersion: faceModelVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(faceModelVersion),
      occurredAtDevice: Value(occurredAtDevice),
      occurredAtServer: occurredAtServer == null && nullToAbsent
          ? const Value.absent()
          : Value(occurredAtServer),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      idempotencyKey: Value(idempotencyKey),
      localSequence: localSequence == null && nullToAbsent
          ? const Value.absent()
          : Value(localSequence),
      payloadHash: payloadHash == null && nullToAbsent
          ? const Value.absent()
          : Value(payloadHash),
      recordedAtDevice: recordedAtDevice == null && nullToAbsent
          ? const Value.absent()
          : Value(recordedAtDevice),
      deviceTimezone: deviceTimezone == null && nullToAbsent
          ? const Value.absent()
          : Value(deviceTimezone),
    );
  }

  factory PatrolEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PatrolEvent(
      id: serializer.fromJson<String>(json['id']),
      patrolSessionId: serializer.fromJson<String>(json['patrolSessionId']),
      checkpointId: serializer.fromJson<String>(json['checkpointId']),
      eventType: serializer.fromJson<String>(json['eventType']),
      sequenceOrder: serializer.fromJson<int>(json['sequenceOrder']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      gpsAccuracyM: serializer.fromJson<double?>(json['gpsAccuracyM']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      photoSha256: serializer.fromJson<String?>(json['photoSha256']),
      selfiePath: serializer.fromJson<String?>(json['selfiePath']),
      selfieSha256: serializer.fromJson<String?>(json['selfieSha256']),
      faceResult: serializer.fromJson<String?>(json['faceResult']),
      faceLiveness: serializer.fromJson<String?>(json['faceLiveness']),
      faceModelVersion: serializer.fromJson<String?>(json['faceModelVersion']),
      occurredAtDevice: serializer.fromJson<DateTime>(json['occurredAtDevice']),
      occurredAtServer: serializer.fromJson<DateTime?>(
        json['occurredAtServer'],
      ),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      localSequence: serializer.fromJson<int?>(json['localSequence']),
      payloadHash: serializer.fromJson<String?>(json['payloadHash']),
      recordedAtDevice: serializer.fromJson<DateTime?>(
        json['recordedAtDevice'],
      ),
      deviceTimezone: serializer.fromJson<String?>(json['deviceTimezone']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patrolSessionId': serializer.toJson<String>(patrolSessionId),
      'checkpointId': serializer.toJson<String>(checkpointId),
      'eventType': serializer.toJson<String>(eventType),
      'sequenceOrder': serializer.toJson<int>(sequenceOrder),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'gpsAccuracyM': serializer.toJson<double?>(gpsAccuracyM),
      'photoPath': serializer.toJson<String?>(photoPath),
      'photoSha256': serializer.toJson<String?>(photoSha256),
      'selfiePath': serializer.toJson<String?>(selfiePath),
      'selfieSha256': serializer.toJson<String?>(selfieSha256),
      'faceResult': serializer.toJson<String?>(faceResult),
      'faceLiveness': serializer.toJson<String?>(faceLiveness),
      'faceModelVersion': serializer.toJson<String?>(faceModelVersion),
      'occurredAtDevice': serializer.toJson<DateTime>(occurredAtDevice),
      'occurredAtServer': serializer.toJson<DateTime?>(occurredAtServer),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'localSequence': serializer.toJson<int?>(localSequence),
      'payloadHash': serializer.toJson<String?>(payloadHash),
      'recordedAtDevice': serializer.toJson<DateTime?>(recordedAtDevice),
      'deviceTimezone': serializer.toJson<String?>(deviceTimezone),
    };
  }

  PatrolEvent copyWith({
    String? id,
    String? patrolSessionId,
    String? checkpointId,
    String? eventType,
    int? sequenceOrder,
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<double?> gpsAccuracyM = const Value.absent(),
    Value<String?> photoPath = const Value.absent(),
    Value<String?> photoSha256 = const Value.absent(),
    Value<String?> selfiePath = const Value.absent(),
    Value<String?> selfieSha256 = const Value.absent(),
    Value<String?> faceResult = const Value.absent(),
    Value<String?> faceLiveness = const Value.absent(),
    Value<String?> faceModelVersion = const Value.absent(),
    DateTime? occurredAtDevice,
    Value<DateTime?> occurredAtServer = const Value.absent(),
    Value<DateTime?> syncedAt = const Value.absent(),
    String? idempotencyKey,
    Value<int?> localSequence = const Value.absent(),
    Value<String?> payloadHash = const Value.absent(),
    Value<DateTime?> recordedAtDevice = const Value.absent(),
    Value<String?> deviceTimezone = const Value.absent(),
  }) => PatrolEvent(
    id: id ?? this.id,
    patrolSessionId: patrolSessionId ?? this.patrolSessionId,
    checkpointId: checkpointId ?? this.checkpointId,
    eventType: eventType ?? this.eventType,
    sequenceOrder: sequenceOrder ?? this.sequenceOrder,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    gpsAccuracyM: gpsAccuracyM.present ? gpsAccuracyM.value : this.gpsAccuracyM,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    photoSha256: photoSha256.present ? photoSha256.value : this.photoSha256,
    selfiePath: selfiePath.present ? selfiePath.value : this.selfiePath,
    selfieSha256: selfieSha256.present ? selfieSha256.value : this.selfieSha256,
    faceResult: faceResult.present ? faceResult.value : this.faceResult,
    faceLiveness: faceLiveness.present ? faceLiveness.value : this.faceLiveness,
    faceModelVersion: faceModelVersion.present
        ? faceModelVersion.value
        : this.faceModelVersion,
    occurredAtDevice: occurredAtDevice ?? this.occurredAtDevice,
    occurredAtServer: occurredAtServer.present
        ? occurredAtServer.value
        : this.occurredAtServer,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    localSequence: localSequence.present
        ? localSequence.value
        : this.localSequence,
    payloadHash: payloadHash.present ? payloadHash.value : this.payloadHash,
    recordedAtDevice: recordedAtDevice.present
        ? recordedAtDevice.value
        : this.recordedAtDevice,
    deviceTimezone: deviceTimezone.present
        ? deviceTimezone.value
        : this.deviceTimezone,
  );
  PatrolEvent copyWithCompanion(PatrolEventsCompanion data) {
    return PatrolEvent(
      id: data.id.present ? data.id.value : this.id,
      patrolSessionId: data.patrolSessionId.present
          ? data.patrolSessionId.value
          : this.patrolSessionId,
      checkpointId: data.checkpointId.present
          ? data.checkpointId.value
          : this.checkpointId,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      sequenceOrder: data.sequenceOrder.present
          ? data.sequenceOrder.value
          : this.sequenceOrder,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      gpsAccuracyM: data.gpsAccuracyM.present
          ? data.gpsAccuracyM.value
          : this.gpsAccuracyM,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      photoSha256: data.photoSha256.present
          ? data.photoSha256.value
          : this.photoSha256,
      selfiePath: data.selfiePath.present
          ? data.selfiePath.value
          : this.selfiePath,
      selfieSha256: data.selfieSha256.present
          ? data.selfieSha256.value
          : this.selfieSha256,
      faceResult: data.faceResult.present
          ? data.faceResult.value
          : this.faceResult,
      faceLiveness: data.faceLiveness.present
          ? data.faceLiveness.value
          : this.faceLiveness,
      faceModelVersion: data.faceModelVersion.present
          ? data.faceModelVersion.value
          : this.faceModelVersion,
      occurredAtDevice: data.occurredAtDevice.present
          ? data.occurredAtDevice.value
          : this.occurredAtDevice,
      occurredAtServer: data.occurredAtServer.present
          ? data.occurredAtServer.value
          : this.occurredAtServer,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      localSequence: data.localSequence.present
          ? data.localSequence.value
          : this.localSequence,
      payloadHash: data.payloadHash.present
          ? data.payloadHash.value
          : this.payloadHash,
      recordedAtDevice: data.recordedAtDevice.present
          ? data.recordedAtDevice.value
          : this.recordedAtDevice,
      deviceTimezone: data.deviceTimezone.present
          ? data.deviceTimezone.value
          : this.deviceTimezone,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PatrolEvent(')
          ..write('id: $id, ')
          ..write('patrolSessionId: $patrolSessionId, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('eventType: $eventType, ')
          ..write('sequenceOrder: $sequenceOrder, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('gpsAccuracyM: $gpsAccuracyM, ')
          ..write('photoPath: $photoPath, ')
          ..write('photoSha256: $photoSha256, ')
          ..write('selfiePath: $selfiePath, ')
          ..write('selfieSha256: $selfieSha256, ')
          ..write('faceResult: $faceResult, ')
          ..write('faceLiveness: $faceLiveness, ')
          ..write('faceModelVersion: $faceModelVersion, ')
          ..write('occurredAtDevice: $occurredAtDevice, ')
          ..write('occurredAtServer: $occurredAtServer, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('localSequence: $localSequence, ')
          ..write('payloadHash: $payloadHash, ')
          ..write('recordedAtDevice: $recordedAtDevice, ')
          ..write('deviceTimezone: $deviceTimezone')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    patrolSessionId,
    checkpointId,
    eventType,
    sequenceOrder,
    latitude,
    longitude,
    gpsAccuracyM,
    photoPath,
    photoSha256,
    selfiePath,
    selfieSha256,
    faceResult,
    faceLiveness,
    faceModelVersion,
    occurredAtDevice,
    occurredAtServer,
    syncedAt,
    idempotencyKey,
    localSequence,
    payloadHash,
    recordedAtDevice,
    deviceTimezone,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PatrolEvent &&
          other.id == this.id &&
          other.patrolSessionId == this.patrolSessionId &&
          other.checkpointId == this.checkpointId &&
          other.eventType == this.eventType &&
          other.sequenceOrder == this.sequenceOrder &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.gpsAccuracyM == this.gpsAccuracyM &&
          other.photoPath == this.photoPath &&
          other.photoSha256 == this.photoSha256 &&
          other.selfiePath == this.selfiePath &&
          other.selfieSha256 == this.selfieSha256 &&
          other.faceResult == this.faceResult &&
          other.faceLiveness == this.faceLiveness &&
          other.faceModelVersion == this.faceModelVersion &&
          other.occurredAtDevice == this.occurredAtDevice &&
          other.occurredAtServer == this.occurredAtServer &&
          other.syncedAt == this.syncedAt &&
          other.idempotencyKey == this.idempotencyKey &&
          other.localSequence == this.localSequence &&
          other.payloadHash == this.payloadHash &&
          other.recordedAtDevice == this.recordedAtDevice &&
          other.deviceTimezone == this.deviceTimezone);
}

class PatrolEventsCompanion extends UpdateCompanion<PatrolEvent> {
  final Value<String> id;
  final Value<String> patrolSessionId;
  final Value<String> checkpointId;
  final Value<String> eventType;
  final Value<int> sequenceOrder;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<double?> gpsAccuracyM;
  final Value<String?> photoPath;
  final Value<String?> photoSha256;
  final Value<String?> selfiePath;
  final Value<String?> selfieSha256;
  final Value<String?> faceResult;
  final Value<String?> faceLiveness;
  final Value<String?> faceModelVersion;
  final Value<DateTime> occurredAtDevice;
  final Value<DateTime?> occurredAtServer;
  final Value<DateTime?> syncedAt;
  final Value<String> idempotencyKey;
  final Value<int?> localSequence;
  final Value<String?> payloadHash;
  final Value<DateTime?> recordedAtDevice;
  final Value<String?> deviceTimezone;
  final Value<int> rowid;
  const PatrolEventsCompanion({
    this.id = const Value.absent(),
    this.patrolSessionId = const Value.absent(),
    this.checkpointId = const Value.absent(),
    this.eventType = const Value.absent(),
    this.sequenceOrder = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.gpsAccuracyM = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.photoSha256 = const Value.absent(),
    this.selfiePath = const Value.absent(),
    this.selfieSha256 = const Value.absent(),
    this.faceResult = const Value.absent(),
    this.faceLiveness = const Value.absent(),
    this.faceModelVersion = const Value.absent(),
    this.occurredAtDevice = const Value.absent(),
    this.occurredAtServer = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.localSequence = const Value.absent(),
    this.payloadHash = const Value.absent(),
    this.recordedAtDevice = const Value.absent(),
    this.deviceTimezone = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PatrolEventsCompanion.insert({
    required String id,
    required String patrolSessionId,
    required String checkpointId,
    required String eventType,
    required int sequenceOrder,
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.gpsAccuracyM = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.photoSha256 = const Value.absent(),
    this.selfiePath = const Value.absent(),
    this.selfieSha256 = const Value.absent(),
    this.faceResult = const Value.absent(),
    this.faceLiveness = const Value.absent(),
    this.faceModelVersion = const Value.absent(),
    required DateTime occurredAtDevice,
    this.occurredAtServer = const Value.absent(),
    this.syncedAt = const Value.absent(),
    required String idempotencyKey,
    this.localSequence = const Value.absent(),
    this.payloadHash = const Value.absent(),
    this.recordedAtDevice = const Value.absent(),
    this.deviceTimezone = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       patrolSessionId = Value(patrolSessionId),
       checkpointId = Value(checkpointId),
       eventType = Value(eventType),
       sequenceOrder = Value(sequenceOrder),
       occurredAtDevice = Value(occurredAtDevice),
       idempotencyKey = Value(idempotencyKey);
  static Insertable<PatrolEvent> custom({
    Expression<String>? id,
    Expression<String>? patrolSessionId,
    Expression<String>? checkpointId,
    Expression<String>? eventType,
    Expression<int>? sequenceOrder,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<double>? gpsAccuracyM,
    Expression<String>? photoPath,
    Expression<String>? photoSha256,
    Expression<String>? selfiePath,
    Expression<String>? selfieSha256,
    Expression<String>? faceResult,
    Expression<String>? faceLiveness,
    Expression<String>? faceModelVersion,
    Expression<DateTime>? occurredAtDevice,
    Expression<DateTime>? occurredAtServer,
    Expression<DateTime>? syncedAt,
    Expression<String>? idempotencyKey,
    Expression<int>? localSequence,
    Expression<String>? payloadHash,
    Expression<DateTime>? recordedAtDevice,
    Expression<String>? deviceTimezone,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patrolSessionId != null) 'patrol_session_id': patrolSessionId,
      if (checkpointId != null) 'checkpoint_id': checkpointId,
      if (eventType != null) 'event_type': eventType,
      if (sequenceOrder != null) 'sequence_order': sequenceOrder,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (gpsAccuracyM != null) 'gps_accuracy_m': gpsAccuracyM,
      if (photoPath != null) 'photo_path': photoPath,
      if (photoSha256 != null) 'photo_sha256': photoSha256,
      if (selfiePath != null) 'selfie_path': selfiePath,
      if (selfieSha256 != null) 'selfie_sha256': selfieSha256,
      if (faceResult != null) 'face_result': faceResult,
      if (faceLiveness != null) 'face_liveness': faceLiveness,
      if (faceModelVersion != null) 'face_model_version': faceModelVersion,
      if (occurredAtDevice != null) 'occurred_at_device': occurredAtDevice,
      if (occurredAtServer != null) 'occurred_at_server': occurredAtServer,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (localSequence != null) 'local_sequence': localSequence,
      if (payloadHash != null) 'payload_hash': payloadHash,
      if (recordedAtDevice != null) 'recorded_at_device': recordedAtDevice,
      if (deviceTimezone != null) 'device_timezone': deviceTimezone,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PatrolEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? patrolSessionId,
    Value<String>? checkpointId,
    Value<String>? eventType,
    Value<int>? sequenceOrder,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<double?>? gpsAccuracyM,
    Value<String?>? photoPath,
    Value<String?>? photoSha256,
    Value<String?>? selfiePath,
    Value<String?>? selfieSha256,
    Value<String?>? faceResult,
    Value<String?>? faceLiveness,
    Value<String?>? faceModelVersion,
    Value<DateTime>? occurredAtDevice,
    Value<DateTime?>? occurredAtServer,
    Value<DateTime?>? syncedAt,
    Value<String>? idempotencyKey,
    Value<int?>? localSequence,
    Value<String?>? payloadHash,
    Value<DateTime?>? recordedAtDevice,
    Value<String?>? deviceTimezone,
    Value<int>? rowid,
  }) {
    return PatrolEventsCompanion(
      id: id ?? this.id,
      patrolSessionId: patrolSessionId ?? this.patrolSessionId,
      checkpointId: checkpointId ?? this.checkpointId,
      eventType: eventType ?? this.eventType,
      sequenceOrder: sequenceOrder ?? this.sequenceOrder,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      gpsAccuracyM: gpsAccuracyM ?? this.gpsAccuracyM,
      photoPath: photoPath ?? this.photoPath,
      photoSha256: photoSha256 ?? this.photoSha256,
      selfiePath: selfiePath ?? this.selfiePath,
      selfieSha256: selfieSha256 ?? this.selfieSha256,
      faceResult: faceResult ?? this.faceResult,
      faceLiveness: faceLiveness ?? this.faceLiveness,
      faceModelVersion: faceModelVersion ?? this.faceModelVersion,
      occurredAtDevice: occurredAtDevice ?? this.occurredAtDevice,
      occurredAtServer: occurredAtServer ?? this.occurredAtServer,
      syncedAt: syncedAt ?? this.syncedAt,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      localSequence: localSequence ?? this.localSequence,
      payloadHash: payloadHash ?? this.payloadHash,
      recordedAtDevice: recordedAtDevice ?? this.recordedAtDevice,
      deviceTimezone: deviceTimezone ?? this.deviceTimezone,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patrolSessionId.present) {
      map['patrol_session_id'] = Variable<String>(patrolSessionId.value);
    }
    if (checkpointId.present) {
      map['checkpoint_id'] = Variable<String>(checkpointId.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (sequenceOrder.present) {
      map['sequence_order'] = Variable<int>(sequenceOrder.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (gpsAccuracyM.present) {
      map['gps_accuracy_m'] = Variable<double>(gpsAccuracyM.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (photoSha256.present) {
      map['photo_sha256'] = Variable<String>(photoSha256.value);
    }
    if (selfiePath.present) {
      map['selfie_path'] = Variable<String>(selfiePath.value);
    }
    if (selfieSha256.present) {
      map['selfie_sha256'] = Variable<String>(selfieSha256.value);
    }
    if (faceResult.present) {
      map['face_result'] = Variable<String>(faceResult.value);
    }
    if (faceLiveness.present) {
      map['face_liveness'] = Variable<String>(faceLiveness.value);
    }
    if (faceModelVersion.present) {
      map['face_model_version'] = Variable<String>(faceModelVersion.value);
    }
    if (occurredAtDevice.present) {
      map['occurred_at_device'] = Variable<DateTime>(occurredAtDevice.value);
    }
    if (occurredAtServer.present) {
      map['occurred_at_server'] = Variable<DateTime>(occurredAtServer.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (localSequence.present) {
      map['local_sequence'] = Variable<int>(localSequence.value);
    }
    if (payloadHash.present) {
      map['payload_hash'] = Variable<String>(payloadHash.value);
    }
    if (recordedAtDevice.present) {
      map['recorded_at_device'] = Variable<DateTime>(recordedAtDevice.value);
    }
    if (deviceTimezone.present) {
      map['device_timezone'] = Variable<String>(deviceTimezone.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PatrolEventsCompanion(')
          ..write('id: $id, ')
          ..write('patrolSessionId: $patrolSessionId, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('eventType: $eventType, ')
          ..write('sequenceOrder: $sequenceOrder, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('gpsAccuracyM: $gpsAccuracyM, ')
          ..write('photoPath: $photoPath, ')
          ..write('photoSha256: $photoSha256, ')
          ..write('selfiePath: $selfiePath, ')
          ..write('selfieSha256: $selfieSha256, ')
          ..write('faceResult: $faceResult, ')
          ..write('faceLiveness: $faceLiveness, ')
          ..write('faceModelVersion: $faceModelVersion, ')
          ..write('occurredAtDevice: $occurredAtDevice, ')
          ..write('occurredAtServer: $occurredAtServer, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('localSequence: $localSequence, ')
          ..write('payloadHash: $payloadHash, ')
          ..write('recordedAtDevice: $recordedAtDevice, ')
          ..write('deviceTimezone: $deviceTimezone, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CheckpointsTable extends Checkpoints
    with TableInfo<$CheckpointsTable, Checkpoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckpointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zoneIdMeta = const VerificationMeta('zoneId');
  @override
  late final GeneratedColumn<String> zoneId = GeneratedColumn<String>(
    'zone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roomIdMeta = const VerificationMeta('roomId');
  @override
  late final GeneratedColumn<String> roomId = GeneratedColumn<String>(
    'room_id',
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
  static const VerificationMeta _requiresPhotoMeta = const VerificationMeta(
    'requiresPhoto',
  );
  @override
  late final GeneratedColumn<bool> requiresPhoto = GeneratedColumn<bool>(
    'requires_photo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("requires_photo" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gpsRadiusMMeta = const VerificationMeta(
    'gpsRadiusM',
  );
  @override
  late final GeneratedColumn<double> gpsRadiusM = GeneratedColumn<double>(
    'gps_radius_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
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
  static const VerificationMeta _qrPublicKeyMeta = const VerificationMeta(
    'qrPublicKey',
  );
  @override
  late final GeneratedColumn<String> qrPublicKey = GeneratedColumn<String>(
    'qr_public_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _qrKeyVersionMeta = const VerificationMeta(
    'qrKeyVersion',
  );
  @override
  late final GeneratedColumn<int> qrKeyVersion = GeneratedColumn<int>(
    'qr_key_version',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _qrValidityDaysMeta = const VerificationMeta(
    'qrValidityDays',
  );
  @override
  late final GeneratedColumn<int> qrValidityDays = GeneratedColumn<int>(
    'qr_validity_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _qrGraceDaysMeta = const VerificationMeta(
    'qrGraceDays',
  );
  @override
  late final GeneratedColumn<int> qrGraceDays = GeneratedColumn<int>(
    'qr_grace_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    zoneId,
    roomId,
    code,
    name,
    requiresPhoto,
    latitude,
    longitude,
    gpsRadiusM,
    isActive,
    qrPublicKey,
    qrKeyVersion,
    qrValidityDays,
    qrGraceDays,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checkpoints';
  @override
  VerificationContext validateIntegrity(
    Insertable<Checkpoint> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('zone_id')) {
      context.handle(
        _zoneIdMeta,
        zoneId.isAcceptableOrUnknown(data['zone_id']!, _zoneIdMeta),
      );
    } else if (isInserting) {
      context.missing(_zoneIdMeta);
    }
    if (data.containsKey('room_id')) {
      context.handle(
        _roomIdMeta,
        roomId.isAcceptableOrUnknown(data['room_id']!, _roomIdMeta),
      );
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('requires_photo')) {
      context.handle(
        _requiresPhotoMeta,
        requiresPhoto.isAcceptableOrUnknown(
          data['requires_photo']!,
          _requiresPhotoMeta,
        ),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('gps_radius_m')) {
      context.handle(
        _gpsRadiusMMeta,
        gpsRadiusM.isAcceptableOrUnknown(
          data['gps_radius_m']!,
          _gpsRadiusMMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('qr_public_key')) {
      context.handle(
        _qrPublicKeyMeta,
        qrPublicKey.isAcceptableOrUnknown(
          data['qr_public_key']!,
          _qrPublicKeyMeta,
        ),
      );
    }
    if (data.containsKey('qr_key_version')) {
      context.handle(
        _qrKeyVersionMeta,
        qrKeyVersion.isAcceptableOrUnknown(
          data['qr_key_version']!,
          _qrKeyVersionMeta,
        ),
      );
    }
    if (data.containsKey('qr_validity_days')) {
      context.handle(
        _qrValidityDaysMeta,
        qrValidityDays.isAcceptableOrUnknown(
          data['qr_validity_days']!,
          _qrValidityDaysMeta,
        ),
      );
    }
    if (data.containsKey('qr_grace_days')) {
      context.handle(
        _qrGraceDaysMeta,
        qrGraceDays.isAcceptableOrUnknown(
          data['qr_grace_days']!,
          _qrGraceDaysMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Checkpoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Checkpoint(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      zoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zone_id'],
      )!,
      roomId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}room_id'],
      ),
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      requiresPhoto: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}requires_photo'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      gpsRadiusM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}gps_radius_m'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      qrPublicKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}qr_public_key'],
      ),
      qrKeyVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qr_key_version'],
      ),
      qrValidityDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qr_validity_days'],
      ),
      qrGraceDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qr_grace_days'],
      ),
    );
  }

  @override
  $CheckpointsTable createAlias(String alias) {
    return $CheckpointsTable(attachedDatabase, alias);
  }
}

class Checkpoint extends DataClass implements Insertable<Checkpoint> {
  final String id;
  final String zoneId;
  final String? roomId;
  final String code;
  final String name;
  final bool requiresPhoto;
  final double? latitude;
  final double? longitude;
  final double? gpsRadiusM;
  final bool isActive;
  final String? qrPublicKey;
  final int? qrKeyVersion;
  final int? qrValidityDays;
  final int? qrGraceDays;
  const Checkpoint({
    required this.id,
    required this.zoneId,
    this.roomId,
    required this.code,
    required this.name,
    required this.requiresPhoto,
    this.latitude,
    this.longitude,
    this.gpsRadiusM,
    required this.isActive,
    this.qrPublicKey,
    this.qrKeyVersion,
    this.qrValidityDays,
    this.qrGraceDays,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['zone_id'] = Variable<String>(zoneId);
    if (!nullToAbsent || roomId != null) {
      map['room_id'] = Variable<String>(roomId);
    }
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['requires_photo'] = Variable<bool>(requiresPhoto);
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || gpsRadiusM != null) {
      map['gps_radius_m'] = Variable<double>(gpsRadiusM);
    }
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || qrPublicKey != null) {
      map['qr_public_key'] = Variable<String>(qrPublicKey);
    }
    if (!nullToAbsent || qrKeyVersion != null) {
      map['qr_key_version'] = Variable<int>(qrKeyVersion);
    }
    if (!nullToAbsent || qrValidityDays != null) {
      map['qr_validity_days'] = Variable<int>(qrValidityDays);
    }
    if (!nullToAbsent || qrGraceDays != null) {
      map['qr_grace_days'] = Variable<int>(qrGraceDays);
    }
    return map;
  }

  CheckpointsCompanion toCompanion(bool nullToAbsent) {
    return CheckpointsCompanion(
      id: Value(id),
      zoneId: Value(zoneId),
      roomId: roomId == null && nullToAbsent
          ? const Value.absent()
          : Value(roomId),
      code: Value(code),
      name: Value(name),
      requiresPhoto: Value(requiresPhoto),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      gpsRadiusM: gpsRadiusM == null && nullToAbsent
          ? const Value.absent()
          : Value(gpsRadiusM),
      isActive: Value(isActive),
      qrPublicKey: qrPublicKey == null && nullToAbsent
          ? const Value.absent()
          : Value(qrPublicKey),
      qrKeyVersion: qrKeyVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(qrKeyVersion),
      qrValidityDays: qrValidityDays == null && nullToAbsent
          ? const Value.absent()
          : Value(qrValidityDays),
      qrGraceDays: qrGraceDays == null && nullToAbsent
          ? const Value.absent()
          : Value(qrGraceDays),
    );
  }

  factory Checkpoint.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Checkpoint(
      id: serializer.fromJson<String>(json['id']),
      zoneId: serializer.fromJson<String>(json['zoneId']),
      roomId: serializer.fromJson<String?>(json['roomId']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      requiresPhoto: serializer.fromJson<bool>(json['requiresPhoto']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      gpsRadiusM: serializer.fromJson<double?>(json['gpsRadiusM']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      qrPublicKey: serializer.fromJson<String?>(json['qrPublicKey']),
      qrKeyVersion: serializer.fromJson<int?>(json['qrKeyVersion']),
      qrValidityDays: serializer.fromJson<int?>(json['qrValidityDays']),
      qrGraceDays: serializer.fromJson<int?>(json['qrGraceDays']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'zoneId': serializer.toJson<String>(zoneId),
      'roomId': serializer.toJson<String?>(roomId),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'requiresPhoto': serializer.toJson<bool>(requiresPhoto),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'gpsRadiusM': serializer.toJson<double?>(gpsRadiusM),
      'isActive': serializer.toJson<bool>(isActive),
      'qrPublicKey': serializer.toJson<String?>(qrPublicKey),
      'qrKeyVersion': serializer.toJson<int?>(qrKeyVersion),
      'qrValidityDays': serializer.toJson<int?>(qrValidityDays),
      'qrGraceDays': serializer.toJson<int?>(qrGraceDays),
    };
  }

  Checkpoint copyWith({
    String? id,
    String? zoneId,
    Value<String?> roomId = const Value.absent(),
    String? code,
    String? name,
    bool? requiresPhoto,
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<double?> gpsRadiusM = const Value.absent(),
    bool? isActive,
    Value<String?> qrPublicKey = const Value.absent(),
    Value<int?> qrKeyVersion = const Value.absent(),
    Value<int?> qrValidityDays = const Value.absent(),
    Value<int?> qrGraceDays = const Value.absent(),
  }) => Checkpoint(
    id: id ?? this.id,
    zoneId: zoneId ?? this.zoneId,
    roomId: roomId.present ? roomId.value : this.roomId,
    code: code ?? this.code,
    name: name ?? this.name,
    requiresPhoto: requiresPhoto ?? this.requiresPhoto,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    gpsRadiusM: gpsRadiusM.present ? gpsRadiusM.value : this.gpsRadiusM,
    isActive: isActive ?? this.isActive,
    qrPublicKey: qrPublicKey.present ? qrPublicKey.value : this.qrPublicKey,
    qrKeyVersion: qrKeyVersion.present ? qrKeyVersion.value : this.qrKeyVersion,
    qrValidityDays: qrValidityDays.present
        ? qrValidityDays.value
        : this.qrValidityDays,
    qrGraceDays: qrGraceDays.present ? qrGraceDays.value : this.qrGraceDays,
  );
  Checkpoint copyWithCompanion(CheckpointsCompanion data) {
    return Checkpoint(
      id: data.id.present ? data.id.value : this.id,
      zoneId: data.zoneId.present ? data.zoneId.value : this.zoneId,
      roomId: data.roomId.present ? data.roomId.value : this.roomId,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      requiresPhoto: data.requiresPhoto.present
          ? data.requiresPhoto.value
          : this.requiresPhoto,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      gpsRadiusM: data.gpsRadiusM.present
          ? data.gpsRadiusM.value
          : this.gpsRadiusM,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      qrPublicKey: data.qrPublicKey.present
          ? data.qrPublicKey.value
          : this.qrPublicKey,
      qrKeyVersion: data.qrKeyVersion.present
          ? data.qrKeyVersion.value
          : this.qrKeyVersion,
      qrValidityDays: data.qrValidityDays.present
          ? data.qrValidityDays.value
          : this.qrValidityDays,
      qrGraceDays: data.qrGraceDays.present
          ? data.qrGraceDays.value
          : this.qrGraceDays,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Checkpoint(')
          ..write('id: $id, ')
          ..write('zoneId: $zoneId, ')
          ..write('roomId: $roomId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('requiresPhoto: $requiresPhoto, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('gpsRadiusM: $gpsRadiusM, ')
          ..write('isActive: $isActive, ')
          ..write('qrPublicKey: $qrPublicKey, ')
          ..write('qrKeyVersion: $qrKeyVersion, ')
          ..write('qrValidityDays: $qrValidityDays, ')
          ..write('qrGraceDays: $qrGraceDays')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    zoneId,
    roomId,
    code,
    name,
    requiresPhoto,
    latitude,
    longitude,
    gpsRadiusM,
    isActive,
    qrPublicKey,
    qrKeyVersion,
    qrValidityDays,
    qrGraceDays,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Checkpoint &&
          other.id == this.id &&
          other.zoneId == this.zoneId &&
          other.roomId == this.roomId &&
          other.code == this.code &&
          other.name == this.name &&
          other.requiresPhoto == this.requiresPhoto &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.gpsRadiusM == this.gpsRadiusM &&
          other.isActive == this.isActive &&
          other.qrPublicKey == this.qrPublicKey &&
          other.qrKeyVersion == this.qrKeyVersion &&
          other.qrValidityDays == this.qrValidityDays &&
          other.qrGraceDays == this.qrGraceDays);
}

class CheckpointsCompanion extends UpdateCompanion<Checkpoint> {
  final Value<String> id;
  final Value<String> zoneId;
  final Value<String?> roomId;
  final Value<String> code;
  final Value<String> name;
  final Value<bool> requiresPhoto;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<double?> gpsRadiusM;
  final Value<bool> isActive;
  final Value<String?> qrPublicKey;
  final Value<int?> qrKeyVersion;
  final Value<int?> qrValidityDays;
  final Value<int?> qrGraceDays;
  final Value<int> rowid;
  const CheckpointsCompanion({
    this.id = const Value.absent(),
    this.zoneId = const Value.absent(),
    this.roomId = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.requiresPhoto = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.gpsRadiusM = const Value.absent(),
    this.isActive = const Value.absent(),
    this.qrPublicKey = const Value.absent(),
    this.qrKeyVersion = const Value.absent(),
    this.qrValidityDays = const Value.absent(),
    this.qrGraceDays = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CheckpointsCompanion.insert({
    required String id,
    required String zoneId,
    this.roomId = const Value.absent(),
    required String code,
    required String name,
    this.requiresPhoto = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.gpsRadiusM = const Value.absent(),
    this.isActive = const Value.absent(),
    this.qrPublicKey = const Value.absent(),
    this.qrKeyVersion = const Value.absent(),
    this.qrValidityDays = const Value.absent(),
    this.qrGraceDays = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       zoneId = Value(zoneId),
       code = Value(code),
       name = Value(name);
  static Insertable<Checkpoint> custom({
    Expression<String>? id,
    Expression<String>? zoneId,
    Expression<String>? roomId,
    Expression<String>? code,
    Expression<String>? name,
    Expression<bool>? requiresPhoto,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<double>? gpsRadiusM,
    Expression<bool>? isActive,
    Expression<String>? qrPublicKey,
    Expression<int>? qrKeyVersion,
    Expression<int>? qrValidityDays,
    Expression<int>? qrGraceDays,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (zoneId != null) 'zone_id': zoneId,
      if (roomId != null) 'room_id': roomId,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (requiresPhoto != null) 'requires_photo': requiresPhoto,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (gpsRadiusM != null) 'gps_radius_m': gpsRadiusM,
      if (isActive != null) 'is_active': isActive,
      if (qrPublicKey != null) 'qr_public_key': qrPublicKey,
      if (qrKeyVersion != null) 'qr_key_version': qrKeyVersion,
      if (qrValidityDays != null) 'qr_validity_days': qrValidityDays,
      if (qrGraceDays != null) 'qr_grace_days': qrGraceDays,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CheckpointsCompanion copyWith({
    Value<String>? id,
    Value<String>? zoneId,
    Value<String?>? roomId,
    Value<String>? code,
    Value<String>? name,
    Value<bool>? requiresPhoto,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<double?>? gpsRadiusM,
    Value<bool>? isActive,
    Value<String?>? qrPublicKey,
    Value<int?>? qrKeyVersion,
    Value<int?>? qrValidityDays,
    Value<int?>? qrGraceDays,
    Value<int>? rowid,
  }) {
    return CheckpointsCompanion(
      id: id ?? this.id,
      zoneId: zoneId ?? this.zoneId,
      roomId: roomId ?? this.roomId,
      code: code ?? this.code,
      name: name ?? this.name,
      requiresPhoto: requiresPhoto ?? this.requiresPhoto,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      gpsRadiusM: gpsRadiusM ?? this.gpsRadiusM,
      isActive: isActive ?? this.isActive,
      qrPublicKey: qrPublicKey ?? this.qrPublicKey,
      qrKeyVersion: qrKeyVersion ?? this.qrKeyVersion,
      qrValidityDays: qrValidityDays ?? this.qrValidityDays,
      qrGraceDays: qrGraceDays ?? this.qrGraceDays,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (zoneId.present) {
      map['zone_id'] = Variable<String>(zoneId.value);
    }
    if (roomId.present) {
      map['room_id'] = Variable<String>(roomId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (requiresPhoto.present) {
      map['requires_photo'] = Variable<bool>(requiresPhoto.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (gpsRadiusM.present) {
      map['gps_radius_m'] = Variable<double>(gpsRadiusM.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (qrPublicKey.present) {
      map['qr_public_key'] = Variable<String>(qrPublicKey.value);
    }
    if (qrKeyVersion.present) {
      map['qr_key_version'] = Variable<int>(qrKeyVersion.value);
    }
    if (qrValidityDays.present) {
      map['qr_validity_days'] = Variable<int>(qrValidityDays.value);
    }
    if (qrGraceDays.present) {
      map['qr_grace_days'] = Variable<int>(qrGraceDays.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheckpointsCompanion(')
          ..write('id: $id, ')
          ..write('zoneId: $zoneId, ')
          ..write('roomId: $roomId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('requiresPhoto: $requiresPhoto, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('gpsRadiusM: $gpsRadiusM, ')
          ..write('isActive: $isActive, ')
          ..write('qrPublicKey: $qrPublicKey, ')
          ..write('qrKeyVersion: $qrKeyVersion, ')
          ..write('qrValidityDays: $qrValidityDays, ')
          ..write('qrGraceDays: $qrGraceDays, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ZonesTable extends Zones with TableInfo<$ZonesTable, Zone> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ZonesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _buildingIdMeta = const VerificationMeta(
    'buildingId',
  );
  @override
  late final GeneratedColumn<String> buildingId = GeneratedColumn<String>(
    'building_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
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
  @override
  List<GeneratedColumn> get $columns => [id, buildingId, code, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'zones';
  @override
  VerificationContext validateIntegrity(
    Insertable<Zone> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('building_id')) {
      context.handle(
        _buildingIdMeta,
        buildingId.isAcceptableOrUnknown(data['building_id']!, _buildingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_buildingIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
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
  Zone map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Zone(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      buildingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}building_id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $ZonesTable createAlias(String alias) {
    return $ZonesTable(attachedDatabase, alias);
  }
}

class Zone extends DataClass implements Insertable<Zone> {
  final String id;
  final String buildingId;
  final String code;
  final String name;
  const Zone({
    required this.id,
    required this.buildingId,
    required this.code,
    required this.name,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['building_id'] = Variable<String>(buildingId);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    return map;
  }

  ZonesCompanion toCompanion(bool nullToAbsent) {
    return ZonesCompanion(
      id: Value(id),
      buildingId: Value(buildingId),
      code: Value(code),
      name: Value(name),
    );
  }

  factory Zone.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Zone(
      id: serializer.fromJson<String>(json['id']),
      buildingId: serializer.fromJson<String>(json['buildingId']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'buildingId': serializer.toJson<String>(buildingId),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
    };
  }

  Zone copyWith({String? id, String? buildingId, String? code, String? name}) =>
      Zone(
        id: id ?? this.id,
        buildingId: buildingId ?? this.buildingId,
        code: code ?? this.code,
        name: name ?? this.name,
      );
  Zone copyWithCompanion(ZonesCompanion data) {
    return Zone(
      id: data.id.present ? data.id.value : this.id,
      buildingId: data.buildingId.present
          ? data.buildingId.value
          : this.buildingId,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Zone(')
          ..write('id: $id, ')
          ..write('buildingId: $buildingId, ')
          ..write('code: $code, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, buildingId, code, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Zone &&
          other.id == this.id &&
          other.buildingId == this.buildingId &&
          other.code == this.code &&
          other.name == this.name);
}

class ZonesCompanion extends UpdateCompanion<Zone> {
  final Value<String> id;
  final Value<String> buildingId;
  final Value<String> code;
  final Value<String> name;
  final Value<int> rowid;
  const ZonesCompanion({
    this.id = const Value.absent(),
    this.buildingId = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ZonesCompanion.insert({
    required String id,
    required String buildingId,
    required String code,
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       buildingId = Value(buildingId),
       code = Value(code),
       name = Value(name);
  static Insertable<Zone> custom({
    Expression<String>? id,
    Expression<String>? buildingId,
    Expression<String>? code,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (buildingId != null) 'building_id': buildingId,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ZonesCompanion copyWith({
    Value<String>? id,
    Value<String>? buildingId,
    Value<String>? code,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return ZonesCompanion(
      id: id ?? this.id,
      buildingId: buildingId ?? this.buildingId,
      code: code ?? this.code,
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
    if (buildingId.present) {
      map['building_id'] = Variable<String>(buildingId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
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
    return (StringBuffer('ZonesCompanion(')
          ..write('id: $id, ')
          ..write('buildingId: $buildingId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BuildingsTable extends Buildings
    with TableInfo<$BuildingsTable, Building> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BuildingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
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
  @override
  List<GeneratedColumn> get $columns => [id, code, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'buildings';
  @override
  VerificationContext validateIntegrity(
    Insertable<Building> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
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
  Building map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Building(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $BuildingsTable createAlias(String alias) {
    return $BuildingsTable(attachedDatabase, alias);
  }
}

class Building extends DataClass implements Insertable<Building> {
  final String id;
  final String code;
  final String name;
  const Building({required this.id, required this.code, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    return map;
  }

  BuildingsCompanion toCompanion(bool nullToAbsent) {
    return BuildingsCompanion(
      id: Value(id),
      code: Value(code),
      name: Value(name),
    );
  }

  factory Building.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Building(
      id: serializer.fromJson<String>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
    };
  }

  Building copyWith({String? id, String? code, String? name}) => Building(
    id: id ?? this.id,
    code: code ?? this.code,
    name: name ?? this.name,
  );
  Building copyWithCompanion(BuildingsCompanion data) {
    return Building(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Building(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, code, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Building &&
          other.id == this.id &&
          other.code == this.code &&
          other.name == this.name);
}

class BuildingsCompanion extends UpdateCompanion<Building> {
  final Value<String> id;
  final Value<String> code;
  final Value<String> name;
  final Value<int> rowid;
  const BuildingsCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BuildingsCompanion.insert({
    required String id,
    required String code,
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       code = Value(code),
       name = Value(name);
  static Insertable<Building> custom({
    Expression<String>? id,
    Expression<String>? code,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BuildingsCompanion copyWith({
    Value<String>? id,
    Value<String>? code,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return BuildingsCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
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
    if (code.present) {
      map['code'] = Variable<String>(code.value);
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
    return (StringBuffer('BuildingsCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BuildingFloorsTable extends BuildingFloors
    with TableInfo<$BuildingFloorsTable, BuildingFloor> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BuildingFloorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _buildingIdMeta = const VerificationMeta(
    'buildingId',
  );
  @override
  late final GeneratedColumn<String> buildingId = GeneratedColumn<String>(
    'building_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _floorCodeMeta = const VerificationMeta(
    'floorCode',
  );
  @override
  late final GeneratedColumn<String> floorCode = GeneratedColumn<String>(
    'floor_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _floorNumberMeta = const VerificationMeta(
    'floorNumber',
  );
  @override
  late final GeneratedColumn<int> floorNumber = GeneratedColumn<int>(
    'floor_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  static const VerificationMeta _elevationMMeta = const VerificationMeta(
    'elevationM',
  );
  @override
  late final GeneratedColumn<double> elevationM = GeneratedColumn<double>(
    'elevation_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _floorHeightMMeta = const VerificationMeta(
    'floorHeightM',
  );
  @override
  late final GeneratedColumn<double> floorHeightM = GeneratedColumn<double>(
    'floor_height_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _verificationStatusMeta =
      const VerificationMeta('verificationStatus');
  @override
  late final GeneratedColumn<String> verificationStatus =
      GeneratedColumn<String>(
        'verification_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('draft'),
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
    buildingId,
    floorCode,
    floorNumber,
    name,
    elevationM,
    floorHeightM,
    verificationStatus,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'building_floors';
  @override
  VerificationContext validateIntegrity(
    Insertable<BuildingFloor> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('building_id')) {
      context.handle(
        _buildingIdMeta,
        buildingId.isAcceptableOrUnknown(data['building_id']!, _buildingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_buildingIdMeta);
    }
    if (data.containsKey('floor_code')) {
      context.handle(
        _floorCodeMeta,
        floorCode.isAcceptableOrUnknown(data['floor_code']!, _floorCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_floorCodeMeta);
    }
    if (data.containsKey('floor_number')) {
      context.handle(
        _floorNumberMeta,
        floorNumber.isAcceptableOrUnknown(
          data['floor_number']!,
          _floorNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_floorNumberMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('elevation_m')) {
      context.handle(
        _elevationMMeta,
        elevationM.isAcceptableOrUnknown(data['elevation_m']!, _elevationMMeta),
      );
    }
    if (data.containsKey('floor_height_m')) {
      context.handle(
        _floorHeightMMeta,
        floorHeightM.isAcceptableOrUnknown(
          data['floor_height_m']!,
          _floorHeightMMeta,
        ),
      );
    }
    if (data.containsKey('verification_status')) {
      context.handle(
        _verificationStatusMeta,
        verificationStatus.isAcceptableOrUnknown(
          data['verification_status']!,
          _verificationStatusMeta,
        ),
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
  BuildingFloor map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BuildingFloor(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      buildingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}building_id'],
      )!,
      floorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}floor_code'],
      )!,
      floorNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}floor_number'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      elevationM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}elevation_m'],
      ),
      floorHeightM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}floor_height_m'],
      ),
      verificationStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verification_status'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $BuildingFloorsTable createAlias(String alias) {
    return $BuildingFloorsTable(attachedDatabase, alias);
  }
}

class BuildingFloor extends DataClass implements Insertable<BuildingFloor> {
  final String id;
  final String buildingId;
  final String floorCode;
  final int floorNumber;
  final String name;
  final double? elevationM;
  final double? floorHeightM;
  final String verificationStatus;
  final bool isActive;
  const BuildingFloor({
    required this.id,
    required this.buildingId,
    required this.floorCode,
    required this.floorNumber,
    required this.name,
    this.elevationM,
    this.floorHeightM,
    required this.verificationStatus,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['building_id'] = Variable<String>(buildingId);
    map['floor_code'] = Variable<String>(floorCode);
    map['floor_number'] = Variable<int>(floorNumber);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || elevationM != null) {
      map['elevation_m'] = Variable<double>(elevationM);
    }
    if (!nullToAbsent || floorHeightM != null) {
      map['floor_height_m'] = Variable<double>(floorHeightM);
    }
    map['verification_status'] = Variable<String>(verificationStatus);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  BuildingFloorsCompanion toCompanion(bool nullToAbsent) {
    return BuildingFloorsCompanion(
      id: Value(id),
      buildingId: Value(buildingId),
      floorCode: Value(floorCode),
      floorNumber: Value(floorNumber),
      name: Value(name),
      elevationM: elevationM == null && nullToAbsent
          ? const Value.absent()
          : Value(elevationM),
      floorHeightM: floorHeightM == null && nullToAbsent
          ? const Value.absent()
          : Value(floorHeightM),
      verificationStatus: Value(verificationStatus),
      isActive: Value(isActive),
    );
  }

  factory BuildingFloor.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BuildingFloor(
      id: serializer.fromJson<String>(json['id']),
      buildingId: serializer.fromJson<String>(json['buildingId']),
      floorCode: serializer.fromJson<String>(json['floorCode']),
      floorNumber: serializer.fromJson<int>(json['floorNumber']),
      name: serializer.fromJson<String>(json['name']),
      elevationM: serializer.fromJson<double?>(json['elevationM']),
      floorHeightM: serializer.fromJson<double?>(json['floorHeightM']),
      verificationStatus: serializer.fromJson<String>(
        json['verificationStatus'],
      ),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'buildingId': serializer.toJson<String>(buildingId),
      'floorCode': serializer.toJson<String>(floorCode),
      'floorNumber': serializer.toJson<int>(floorNumber),
      'name': serializer.toJson<String>(name),
      'elevationM': serializer.toJson<double?>(elevationM),
      'floorHeightM': serializer.toJson<double?>(floorHeightM),
      'verificationStatus': serializer.toJson<String>(verificationStatus),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  BuildingFloor copyWith({
    String? id,
    String? buildingId,
    String? floorCode,
    int? floorNumber,
    String? name,
    Value<double?> elevationM = const Value.absent(),
    Value<double?> floorHeightM = const Value.absent(),
    String? verificationStatus,
    bool? isActive,
  }) => BuildingFloor(
    id: id ?? this.id,
    buildingId: buildingId ?? this.buildingId,
    floorCode: floorCode ?? this.floorCode,
    floorNumber: floorNumber ?? this.floorNumber,
    name: name ?? this.name,
    elevationM: elevationM.present ? elevationM.value : this.elevationM,
    floorHeightM: floorHeightM.present ? floorHeightM.value : this.floorHeightM,
    verificationStatus: verificationStatus ?? this.verificationStatus,
    isActive: isActive ?? this.isActive,
  );
  BuildingFloor copyWithCompanion(BuildingFloorsCompanion data) {
    return BuildingFloor(
      id: data.id.present ? data.id.value : this.id,
      buildingId: data.buildingId.present
          ? data.buildingId.value
          : this.buildingId,
      floorCode: data.floorCode.present ? data.floorCode.value : this.floorCode,
      floorNumber: data.floorNumber.present
          ? data.floorNumber.value
          : this.floorNumber,
      name: data.name.present ? data.name.value : this.name,
      elevationM: data.elevationM.present
          ? data.elevationM.value
          : this.elevationM,
      floorHeightM: data.floorHeightM.present
          ? data.floorHeightM.value
          : this.floorHeightM,
      verificationStatus: data.verificationStatus.present
          ? data.verificationStatus.value
          : this.verificationStatus,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BuildingFloor(')
          ..write('id: $id, ')
          ..write('buildingId: $buildingId, ')
          ..write('floorCode: $floorCode, ')
          ..write('floorNumber: $floorNumber, ')
          ..write('name: $name, ')
          ..write('elevationM: $elevationM, ')
          ..write('floorHeightM: $floorHeightM, ')
          ..write('verificationStatus: $verificationStatus, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    buildingId,
    floorCode,
    floorNumber,
    name,
    elevationM,
    floorHeightM,
    verificationStatus,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuildingFloor &&
          other.id == this.id &&
          other.buildingId == this.buildingId &&
          other.floorCode == this.floorCode &&
          other.floorNumber == this.floorNumber &&
          other.name == this.name &&
          other.elevationM == this.elevationM &&
          other.floorHeightM == this.floorHeightM &&
          other.verificationStatus == this.verificationStatus &&
          other.isActive == this.isActive);
}

class BuildingFloorsCompanion extends UpdateCompanion<BuildingFloor> {
  final Value<String> id;
  final Value<String> buildingId;
  final Value<String> floorCode;
  final Value<int> floorNumber;
  final Value<String> name;
  final Value<double?> elevationM;
  final Value<double?> floorHeightM;
  final Value<String> verificationStatus;
  final Value<bool> isActive;
  final Value<int> rowid;
  const BuildingFloorsCompanion({
    this.id = const Value.absent(),
    this.buildingId = const Value.absent(),
    this.floorCode = const Value.absent(),
    this.floorNumber = const Value.absent(),
    this.name = const Value.absent(),
    this.elevationM = const Value.absent(),
    this.floorHeightM = const Value.absent(),
    this.verificationStatus = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BuildingFloorsCompanion.insert({
    required String id,
    required String buildingId,
    required String floorCode,
    required int floorNumber,
    required String name,
    this.elevationM = const Value.absent(),
    this.floorHeightM = const Value.absent(),
    this.verificationStatus = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       buildingId = Value(buildingId),
       floorCode = Value(floorCode),
       floorNumber = Value(floorNumber),
       name = Value(name);
  static Insertable<BuildingFloor> custom({
    Expression<String>? id,
    Expression<String>? buildingId,
    Expression<String>? floorCode,
    Expression<int>? floorNumber,
    Expression<String>? name,
    Expression<double>? elevationM,
    Expression<double>? floorHeightM,
    Expression<String>? verificationStatus,
    Expression<bool>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (buildingId != null) 'building_id': buildingId,
      if (floorCode != null) 'floor_code': floorCode,
      if (floorNumber != null) 'floor_number': floorNumber,
      if (name != null) 'name': name,
      if (elevationM != null) 'elevation_m': elevationM,
      if (floorHeightM != null) 'floor_height_m': floorHeightM,
      if (verificationStatus != null) 'verification_status': verificationStatus,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BuildingFloorsCompanion copyWith({
    Value<String>? id,
    Value<String>? buildingId,
    Value<String>? floorCode,
    Value<int>? floorNumber,
    Value<String>? name,
    Value<double?>? elevationM,
    Value<double?>? floorHeightM,
    Value<String>? verificationStatus,
    Value<bool>? isActive,
    Value<int>? rowid,
  }) {
    return BuildingFloorsCompanion(
      id: id ?? this.id,
      buildingId: buildingId ?? this.buildingId,
      floorCode: floorCode ?? this.floorCode,
      floorNumber: floorNumber ?? this.floorNumber,
      name: name ?? this.name,
      elevationM: elevationM ?? this.elevationM,
      floorHeightM: floorHeightM ?? this.floorHeightM,
      verificationStatus: verificationStatus ?? this.verificationStatus,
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
    if (buildingId.present) {
      map['building_id'] = Variable<String>(buildingId.value);
    }
    if (floorCode.present) {
      map['floor_code'] = Variable<String>(floorCode.value);
    }
    if (floorNumber.present) {
      map['floor_number'] = Variable<int>(floorNumber.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (elevationM.present) {
      map['elevation_m'] = Variable<double>(elevationM.value);
    }
    if (floorHeightM.present) {
      map['floor_height_m'] = Variable<double>(floorHeightM.value);
    }
    if (verificationStatus.present) {
      map['verification_status'] = Variable<String>(verificationStatus.value);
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
    return (StringBuffer('BuildingFloorsCompanion(')
          ..write('id: $id, ')
          ..write('buildingId: $buildingId, ')
          ..write('floorCode: $floorCode, ')
          ..write('floorNumber: $floorNumber, ')
          ..write('name: $name, ')
          ..write('elevationM: $elevationM, ')
          ..write('floorHeightM: $floorHeightM, ')
          ..write('verificationStatus: $verificationStatus, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BuildingRoomsTable extends BuildingRooms
    with TableInfo<$BuildingRoomsTable, BuildingRoom> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BuildingRoomsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _floorIdMeta = const VerificationMeta(
    'floorId',
  );
  @override
  late final GeneratedColumn<String> floorId = GeneratedColumn<String>(
    'floor_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roomCodeMeta = const VerificationMeta(
    'roomCode',
  );
  @override
  late final GeneratedColumn<String> roomCode = GeneratedColumn<String>(
    'room_code',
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
  static const VerificationMeta _aliasesMeta = const VerificationMeta(
    'aliases',
  );
  @override
  late final GeneratedColumn<String> aliases = GeneratedColumn<String>(
    'aliases',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _roomTypeMeta = const VerificationMeta(
    'roomType',
  );
  @override
  late final GeneratedColumn<String> roomType = GeneratedColumn<String>(
    'room_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _areaM2Meta = const VerificationMeta('areaM2');
  @override
  late final GeneratedColumn<double> areaM2 = GeneratedColumn<double>(
    'area_m2',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isRestrictedMeta = const VerificationMeta(
    'isRestricted',
  );
  @override
  late final GeneratedColumn<bool> isRestricted = GeneratedColumn<bool>(
    'is_restricted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_restricted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _verificationStatusMeta =
      const VerificationMeta('verificationStatus');
  @override
  late final GeneratedColumn<String> verificationStatus =
      GeneratedColumn<String>(
        'verification_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('draft'),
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
    floorId,
    roomCode,
    name,
    aliases,
    roomType,
    areaM2,
    isRestricted,
    verificationStatus,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'building_rooms';
  @override
  VerificationContext validateIntegrity(
    Insertable<BuildingRoom> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('floor_id')) {
      context.handle(
        _floorIdMeta,
        floorId.isAcceptableOrUnknown(data['floor_id']!, _floorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_floorIdMeta);
    }
    if (data.containsKey('room_code')) {
      context.handle(
        _roomCodeMeta,
        roomCode.isAcceptableOrUnknown(data['room_code']!, _roomCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_roomCodeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('aliases')) {
      context.handle(
        _aliasesMeta,
        aliases.isAcceptableOrUnknown(data['aliases']!, _aliasesMeta),
      );
    }
    if (data.containsKey('room_type')) {
      context.handle(
        _roomTypeMeta,
        roomType.isAcceptableOrUnknown(data['room_type']!, _roomTypeMeta),
      );
    }
    if (data.containsKey('area_m2')) {
      context.handle(
        _areaM2Meta,
        areaM2.isAcceptableOrUnknown(data['area_m2']!, _areaM2Meta),
      );
    }
    if (data.containsKey('is_restricted')) {
      context.handle(
        _isRestrictedMeta,
        isRestricted.isAcceptableOrUnknown(
          data['is_restricted']!,
          _isRestrictedMeta,
        ),
      );
    }
    if (data.containsKey('verification_status')) {
      context.handle(
        _verificationStatusMeta,
        verificationStatus.isAcceptableOrUnknown(
          data['verification_status']!,
          _verificationStatusMeta,
        ),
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
  BuildingRoom map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BuildingRoom(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      floorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}floor_id'],
      )!,
      roomCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}room_code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      aliases: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aliases'],
      )!,
      roomType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}room_type'],
      ),
      areaM2: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}area_m2'],
      ),
      isRestricted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_restricted'],
      )!,
      verificationStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verification_status'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $BuildingRoomsTable createAlias(String alias) {
    return $BuildingRoomsTable(attachedDatabase, alias);
  }
}

class BuildingRoom extends DataClass implements Insertable<BuildingRoom> {
  final String id;
  final String floorId;
  final String roomCode;
  final String name;
  final String aliases;
  final String? roomType;
  final double? areaM2;
  final bool isRestricted;
  final String verificationStatus;
  final bool isActive;
  const BuildingRoom({
    required this.id,
    required this.floorId,
    required this.roomCode,
    required this.name,
    required this.aliases,
    this.roomType,
    this.areaM2,
    required this.isRestricted,
    required this.verificationStatus,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['floor_id'] = Variable<String>(floorId);
    map['room_code'] = Variable<String>(roomCode);
    map['name'] = Variable<String>(name);
    map['aliases'] = Variable<String>(aliases);
    if (!nullToAbsent || roomType != null) {
      map['room_type'] = Variable<String>(roomType);
    }
    if (!nullToAbsent || areaM2 != null) {
      map['area_m2'] = Variable<double>(areaM2);
    }
    map['is_restricted'] = Variable<bool>(isRestricted);
    map['verification_status'] = Variable<String>(verificationStatus);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  BuildingRoomsCompanion toCompanion(bool nullToAbsent) {
    return BuildingRoomsCompanion(
      id: Value(id),
      floorId: Value(floorId),
      roomCode: Value(roomCode),
      name: Value(name),
      aliases: Value(aliases),
      roomType: roomType == null && nullToAbsent
          ? const Value.absent()
          : Value(roomType),
      areaM2: areaM2 == null && nullToAbsent
          ? const Value.absent()
          : Value(areaM2),
      isRestricted: Value(isRestricted),
      verificationStatus: Value(verificationStatus),
      isActive: Value(isActive),
    );
  }

  factory BuildingRoom.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BuildingRoom(
      id: serializer.fromJson<String>(json['id']),
      floorId: serializer.fromJson<String>(json['floorId']),
      roomCode: serializer.fromJson<String>(json['roomCode']),
      name: serializer.fromJson<String>(json['name']),
      aliases: serializer.fromJson<String>(json['aliases']),
      roomType: serializer.fromJson<String?>(json['roomType']),
      areaM2: serializer.fromJson<double?>(json['areaM2']),
      isRestricted: serializer.fromJson<bool>(json['isRestricted']),
      verificationStatus: serializer.fromJson<String>(
        json['verificationStatus'],
      ),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'floorId': serializer.toJson<String>(floorId),
      'roomCode': serializer.toJson<String>(roomCode),
      'name': serializer.toJson<String>(name),
      'aliases': serializer.toJson<String>(aliases),
      'roomType': serializer.toJson<String?>(roomType),
      'areaM2': serializer.toJson<double?>(areaM2),
      'isRestricted': serializer.toJson<bool>(isRestricted),
      'verificationStatus': serializer.toJson<String>(verificationStatus),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  BuildingRoom copyWith({
    String? id,
    String? floorId,
    String? roomCode,
    String? name,
    String? aliases,
    Value<String?> roomType = const Value.absent(),
    Value<double?> areaM2 = const Value.absent(),
    bool? isRestricted,
    String? verificationStatus,
    bool? isActive,
  }) => BuildingRoom(
    id: id ?? this.id,
    floorId: floorId ?? this.floorId,
    roomCode: roomCode ?? this.roomCode,
    name: name ?? this.name,
    aliases: aliases ?? this.aliases,
    roomType: roomType.present ? roomType.value : this.roomType,
    areaM2: areaM2.present ? areaM2.value : this.areaM2,
    isRestricted: isRestricted ?? this.isRestricted,
    verificationStatus: verificationStatus ?? this.verificationStatus,
    isActive: isActive ?? this.isActive,
  );
  BuildingRoom copyWithCompanion(BuildingRoomsCompanion data) {
    return BuildingRoom(
      id: data.id.present ? data.id.value : this.id,
      floorId: data.floorId.present ? data.floorId.value : this.floorId,
      roomCode: data.roomCode.present ? data.roomCode.value : this.roomCode,
      name: data.name.present ? data.name.value : this.name,
      aliases: data.aliases.present ? data.aliases.value : this.aliases,
      roomType: data.roomType.present ? data.roomType.value : this.roomType,
      areaM2: data.areaM2.present ? data.areaM2.value : this.areaM2,
      isRestricted: data.isRestricted.present
          ? data.isRestricted.value
          : this.isRestricted,
      verificationStatus: data.verificationStatus.present
          ? data.verificationStatus.value
          : this.verificationStatus,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BuildingRoom(')
          ..write('id: $id, ')
          ..write('floorId: $floorId, ')
          ..write('roomCode: $roomCode, ')
          ..write('name: $name, ')
          ..write('aliases: $aliases, ')
          ..write('roomType: $roomType, ')
          ..write('areaM2: $areaM2, ')
          ..write('isRestricted: $isRestricted, ')
          ..write('verificationStatus: $verificationStatus, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    floorId,
    roomCode,
    name,
    aliases,
    roomType,
    areaM2,
    isRestricted,
    verificationStatus,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuildingRoom &&
          other.id == this.id &&
          other.floorId == this.floorId &&
          other.roomCode == this.roomCode &&
          other.name == this.name &&
          other.aliases == this.aliases &&
          other.roomType == this.roomType &&
          other.areaM2 == this.areaM2 &&
          other.isRestricted == this.isRestricted &&
          other.verificationStatus == this.verificationStatus &&
          other.isActive == this.isActive);
}

class BuildingRoomsCompanion extends UpdateCompanion<BuildingRoom> {
  final Value<String> id;
  final Value<String> floorId;
  final Value<String> roomCode;
  final Value<String> name;
  final Value<String> aliases;
  final Value<String?> roomType;
  final Value<double?> areaM2;
  final Value<bool> isRestricted;
  final Value<String> verificationStatus;
  final Value<bool> isActive;
  final Value<int> rowid;
  const BuildingRoomsCompanion({
    this.id = const Value.absent(),
    this.floorId = const Value.absent(),
    this.roomCode = const Value.absent(),
    this.name = const Value.absent(),
    this.aliases = const Value.absent(),
    this.roomType = const Value.absent(),
    this.areaM2 = const Value.absent(),
    this.isRestricted = const Value.absent(),
    this.verificationStatus = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BuildingRoomsCompanion.insert({
    required String id,
    required String floorId,
    required String roomCode,
    required String name,
    this.aliases = const Value.absent(),
    this.roomType = const Value.absent(),
    this.areaM2 = const Value.absent(),
    this.isRestricted = const Value.absent(),
    this.verificationStatus = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       floorId = Value(floorId),
       roomCode = Value(roomCode),
       name = Value(name);
  static Insertable<BuildingRoom> custom({
    Expression<String>? id,
    Expression<String>? floorId,
    Expression<String>? roomCode,
    Expression<String>? name,
    Expression<String>? aliases,
    Expression<String>? roomType,
    Expression<double>? areaM2,
    Expression<bool>? isRestricted,
    Expression<String>? verificationStatus,
    Expression<bool>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (floorId != null) 'floor_id': floorId,
      if (roomCode != null) 'room_code': roomCode,
      if (name != null) 'name': name,
      if (aliases != null) 'aliases': aliases,
      if (roomType != null) 'room_type': roomType,
      if (areaM2 != null) 'area_m2': areaM2,
      if (isRestricted != null) 'is_restricted': isRestricted,
      if (verificationStatus != null) 'verification_status': verificationStatus,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BuildingRoomsCompanion copyWith({
    Value<String>? id,
    Value<String>? floorId,
    Value<String>? roomCode,
    Value<String>? name,
    Value<String>? aliases,
    Value<String?>? roomType,
    Value<double?>? areaM2,
    Value<bool>? isRestricted,
    Value<String>? verificationStatus,
    Value<bool>? isActive,
    Value<int>? rowid,
  }) {
    return BuildingRoomsCompanion(
      id: id ?? this.id,
      floorId: floorId ?? this.floorId,
      roomCode: roomCode ?? this.roomCode,
      name: name ?? this.name,
      aliases: aliases ?? this.aliases,
      roomType: roomType ?? this.roomType,
      areaM2: areaM2 ?? this.areaM2,
      isRestricted: isRestricted ?? this.isRestricted,
      verificationStatus: verificationStatus ?? this.verificationStatus,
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
    if (floorId.present) {
      map['floor_id'] = Variable<String>(floorId.value);
    }
    if (roomCode.present) {
      map['room_code'] = Variable<String>(roomCode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (aliases.present) {
      map['aliases'] = Variable<String>(aliases.value);
    }
    if (roomType.present) {
      map['room_type'] = Variable<String>(roomType.value);
    }
    if (areaM2.present) {
      map['area_m2'] = Variable<double>(areaM2.value);
    }
    if (isRestricted.present) {
      map['is_restricted'] = Variable<bool>(isRestricted.value);
    }
    if (verificationStatus.present) {
      map['verification_status'] = Variable<String>(verificationStatus.value);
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
    return (StringBuffer('BuildingRoomsCompanion(')
          ..write('id: $id, ')
          ..write('floorId: $floorId, ')
          ..write('roomCode: $roomCode, ')
          ..write('name: $name, ')
          ..write('aliases: $aliases, ')
          ..write('roomType: $roomType, ')
          ..write('areaM2: $areaM2, ')
          ..write('isRestricted: $isRestricted, ')
          ..write('verificationStatus: $verificationStatus, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RoutesTable extends Routes with TableInfo<$RoutesTable, Route> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoutesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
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
  static const VerificationMeta _sequenceModeMeta = const VerificationMeta(
    'sequenceMode',
  );
  @override
  late final GeneratedColumn<String> sequenceMode = GeneratedColumn<String>(
    'sequence_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _selfieMinMeta = const VerificationMeta(
    'selfieMin',
  );
  @override
  late final GeneratedColumn<int> selfieMin = GeneratedColumn<int>(
    'selfie_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _selfieMaxMeta = const VerificationMeta(
    'selfieMax',
  );
  @override
  late final GeneratedColumn<int> selfieMax = GeneratedColumn<int>(
    'selfie_max',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _selfieChallengesMeta = const VerificationMeta(
    'selfieChallenges',
  );
  @override
  late final GeneratedColumn<String> selfieChallenges = GeneratedColumn<String>(
    'selfie_challenges',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _createdByUserIdMeta = const VerificationMeta(
    'createdByUserId',
  );
  @override
  late final GeneratedColumn<String> createdByUserId = GeneratedColumn<String>(
    'created_by_user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    code,
    name,
    sequenceMode,
    selfieMin,
    selfieMax,
    selfieChallenges,
    version,
    createdByUserId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Route> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('sequence_mode')) {
      context.handle(
        _sequenceModeMeta,
        sequenceMode.isAcceptableOrUnknown(
          data['sequence_mode']!,
          _sequenceModeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sequenceModeMeta);
    }
    if (data.containsKey('selfie_min')) {
      context.handle(
        _selfieMinMeta,
        selfieMin.isAcceptableOrUnknown(data['selfie_min']!, _selfieMinMeta),
      );
    }
    if (data.containsKey('selfie_max')) {
      context.handle(
        _selfieMaxMeta,
        selfieMax.isAcceptableOrUnknown(data['selfie_max']!, _selfieMaxMeta),
      );
    }
    if (data.containsKey('selfie_challenges')) {
      context.handle(
        _selfieChallengesMeta,
        selfieChallenges.isAcceptableOrUnknown(
          data['selfie_challenges']!,
          _selfieChallengesMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('created_by_user_id')) {
      context.handle(
        _createdByUserIdMeta,
        createdByUserId.isAcceptableOrUnknown(
          data['created_by_user_id']!,
          _createdByUserIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdByUserIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Route map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Route(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      sequenceMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sequence_mode'],
      )!,
      selfieMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}selfie_min'],
      )!,
      selfieMax: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}selfie_max'],
      )!,
      selfieChallenges: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selfie_challenges'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      createdByUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by_user_id'],
      )!,
    );
  }

  @override
  $RoutesTable createAlias(String alias) {
    return $RoutesTable(attachedDatabase, alias);
  }
}

class Route extends DataClass implements Insertable<Route> {
  final String id;
  final String code;
  final String name;
  final String sequenceMode;
  final int selfieMin;
  final int selfieMax;
  final String selfieChallenges;
  final int version;
  final String createdByUserId;
  const Route({
    required this.id,
    required this.code,
    required this.name,
    required this.sequenceMode,
    required this.selfieMin,
    required this.selfieMax,
    required this.selfieChallenges,
    required this.version,
    required this.createdByUserId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['sequence_mode'] = Variable<String>(sequenceMode);
    map['selfie_min'] = Variable<int>(selfieMin);
    map['selfie_max'] = Variable<int>(selfieMax);
    map['selfie_challenges'] = Variable<String>(selfieChallenges);
    map['version'] = Variable<int>(version);
    map['created_by_user_id'] = Variable<String>(createdByUserId);
    return map;
  }

  RoutesCompanion toCompanion(bool nullToAbsent) {
    return RoutesCompanion(
      id: Value(id),
      code: Value(code),
      name: Value(name),
      sequenceMode: Value(sequenceMode),
      selfieMin: Value(selfieMin),
      selfieMax: Value(selfieMax),
      selfieChallenges: Value(selfieChallenges),
      version: Value(version),
      createdByUserId: Value(createdByUserId),
    );
  }

  factory Route.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Route(
      id: serializer.fromJson<String>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      sequenceMode: serializer.fromJson<String>(json['sequenceMode']),
      selfieMin: serializer.fromJson<int>(json['selfieMin']),
      selfieMax: serializer.fromJson<int>(json['selfieMax']),
      selfieChallenges: serializer.fromJson<String>(json['selfieChallenges']),
      version: serializer.fromJson<int>(json['version']),
      createdByUserId: serializer.fromJson<String>(json['createdByUserId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'sequenceMode': serializer.toJson<String>(sequenceMode),
      'selfieMin': serializer.toJson<int>(selfieMin),
      'selfieMax': serializer.toJson<int>(selfieMax),
      'selfieChallenges': serializer.toJson<String>(selfieChallenges),
      'version': serializer.toJson<int>(version),
      'createdByUserId': serializer.toJson<String>(createdByUserId),
    };
  }

  Route copyWith({
    String? id,
    String? code,
    String? name,
    String? sequenceMode,
    int? selfieMin,
    int? selfieMax,
    String? selfieChallenges,
    int? version,
    String? createdByUserId,
  }) => Route(
    id: id ?? this.id,
    code: code ?? this.code,
    name: name ?? this.name,
    sequenceMode: sequenceMode ?? this.sequenceMode,
    selfieMin: selfieMin ?? this.selfieMin,
    selfieMax: selfieMax ?? this.selfieMax,
    selfieChallenges: selfieChallenges ?? this.selfieChallenges,
    version: version ?? this.version,
    createdByUserId: createdByUserId ?? this.createdByUserId,
  );
  Route copyWithCompanion(RoutesCompanion data) {
    return Route(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      sequenceMode: data.sequenceMode.present
          ? data.sequenceMode.value
          : this.sequenceMode,
      selfieMin: data.selfieMin.present ? data.selfieMin.value : this.selfieMin,
      selfieMax: data.selfieMax.present ? data.selfieMax.value : this.selfieMax,
      selfieChallenges: data.selfieChallenges.present
          ? data.selfieChallenges.value
          : this.selfieChallenges,
      version: data.version.present ? data.version.value : this.version,
      createdByUserId: data.createdByUserId.present
          ? data.createdByUserId.value
          : this.createdByUserId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Route(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('sequenceMode: $sequenceMode, ')
          ..write('selfieMin: $selfieMin, ')
          ..write('selfieMax: $selfieMax, ')
          ..write('selfieChallenges: $selfieChallenges, ')
          ..write('version: $version, ')
          ..write('createdByUserId: $createdByUserId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    code,
    name,
    sequenceMode,
    selfieMin,
    selfieMax,
    selfieChallenges,
    version,
    createdByUserId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Route &&
          other.id == this.id &&
          other.code == this.code &&
          other.name == this.name &&
          other.sequenceMode == this.sequenceMode &&
          other.selfieMin == this.selfieMin &&
          other.selfieMax == this.selfieMax &&
          other.selfieChallenges == this.selfieChallenges &&
          other.version == this.version &&
          other.createdByUserId == this.createdByUserId);
}

class RoutesCompanion extends UpdateCompanion<Route> {
  final Value<String> id;
  final Value<String> code;
  final Value<String> name;
  final Value<String> sequenceMode;
  final Value<int> selfieMin;
  final Value<int> selfieMax;
  final Value<String> selfieChallenges;
  final Value<int> version;
  final Value<String> createdByUserId;
  final Value<int> rowid;
  const RoutesCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.sequenceMode = const Value.absent(),
    this.selfieMin = const Value.absent(),
    this.selfieMax = const Value.absent(),
    this.selfieChallenges = const Value.absent(),
    this.version = const Value.absent(),
    this.createdByUserId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoutesCompanion.insert({
    required String id,
    required String code,
    required String name,
    required String sequenceMode,
    this.selfieMin = const Value.absent(),
    this.selfieMax = const Value.absent(),
    this.selfieChallenges = const Value.absent(),
    this.version = const Value.absent(),
    required String createdByUserId,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       code = Value(code),
       name = Value(name),
       sequenceMode = Value(sequenceMode),
       createdByUserId = Value(createdByUserId);
  static Insertable<Route> custom({
    Expression<String>? id,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? sequenceMode,
    Expression<int>? selfieMin,
    Expression<int>? selfieMax,
    Expression<String>? selfieChallenges,
    Expression<int>? version,
    Expression<String>? createdByUserId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (sequenceMode != null) 'sequence_mode': sequenceMode,
      if (selfieMin != null) 'selfie_min': selfieMin,
      if (selfieMax != null) 'selfie_max': selfieMax,
      if (selfieChallenges != null) 'selfie_challenges': selfieChallenges,
      if (version != null) 'version': version,
      if (createdByUserId != null) 'created_by_user_id': createdByUserId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoutesCompanion copyWith({
    Value<String>? id,
    Value<String>? code,
    Value<String>? name,
    Value<String>? sequenceMode,
    Value<int>? selfieMin,
    Value<int>? selfieMax,
    Value<String>? selfieChallenges,
    Value<int>? version,
    Value<String>? createdByUserId,
    Value<int>? rowid,
  }) {
    return RoutesCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      sequenceMode: sequenceMode ?? this.sequenceMode,
      selfieMin: selfieMin ?? this.selfieMin,
      selfieMax: selfieMax ?? this.selfieMax,
      selfieChallenges: selfieChallenges ?? this.selfieChallenges,
      version: version ?? this.version,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sequenceMode.present) {
      map['sequence_mode'] = Variable<String>(sequenceMode.value);
    }
    if (selfieMin.present) {
      map['selfie_min'] = Variable<int>(selfieMin.value);
    }
    if (selfieMax.present) {
      map['selfie_max'] = Variable<int>(selfieMax.value);
    }
    if (selfieChallenges.present) {
      map['selfie_challenges'] = Variable<String>(selfieChallenges.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (createdByUserId.present) {
      map['created_by_user_id'] = Variable<String>(createdByUserId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutesCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('sequenceMode: $sequenceMode, ')
          ..write('selfieMin: $selfieMin, ')
          ..write('selfieMax: $selfieMax, ')
          ..write('selfieChallenges: $selfieChallenges, ')
          ..write('version: $version, ')
          ..write('createdByUserId: $createdByUserId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RouteCheckpointsTable extends RouteCheckpoints
    with TableInfo<$RouteCheckpointsTable, RouteCheckpoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RouteCheckpointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeIdMeta = const VerificationMeta(
    'routeId',
  );
  @override
  late final GeneratedColumn<String> routeId = GeneratedColumn<String>(
    'route_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checkpointIdMeta = const VerificationMeta(
    'checkpointId',
  );
  @override
  late final GeneratedColumn<String> checkpointId = GeneratedColumn<String>(
    'checkpoint_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sequenceOrderMeta = const VerificationMeta(
    'sequenceOrder',
  );
  @override
  late final GeneratedColumn<int> sequenceOrder = GeneratedColumn<int>(
    'sequence_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isRequiredMeta = const VerificationMeta(
    'isRequired',
  );
  @override
  late final GeneratedColumn<bool> isRequired = GeneratedColumn<bool>(
    'is_required',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_required" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _photoRequiredMeta = const VerificationMeta(
    'photoRequired',
  );
  @override
  late final GeneratedColumn<bool> photoRequired = GeneratedColumn<bool>(
    'photo_required',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("photo_required" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    routeId,
    checkpointId,
    sequenceOrder,
    isRequired,
    photoRequired,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'route_checkpoints';
  @override
  VerificationContext validateIntegrity(
    Insertable<RouteCheckpoint> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('route_id')) {
      context.handle(
        _routeIdMeta,
        routeId.isAcceptableOrUnknown(data['route_id']!, _routeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routeIdMeta);
    }
    if (data.containsKey('checkpoint_id')) {
      context.handle(
        _checkpointIdMeta,
        checkpointId.isAcceptableOrUnknown(
          data['checkpoint_id']!,
          _checkpointIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_checkpointIdMeta);
    }
    if (data.containsKey('sequence_order')) {
      context.handle(
        _sequenceOrderMeta,
        sequenceOrder.isAcceptableOrUnknown(
          data['sequence_order']!,
          _sequenceOrderMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sequenceOrderMeta);
    }
    if (data.containsKey('is_required')) {
      context.handle(
        _isRequiredMeta,
        isRequired.isAcceptableOrUnknown(data['is_required']!, _isRequiredMeta),
      );
    }
    if (data.containsKey('photo_required')) {
      context.handle(
        _photoRequiredMeta,
        photoRequired.isAcceptableOrUnknown(
          data['photo_required']!,
          _photoRequiredMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RouteCheckpoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RouteCheckpoint(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      routeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route_id'],
      )!,
      checkpointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checkpoint_id'],
      )!,
      sequenceOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence_order'],
      )!,
      isRequired: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_required'],
      )!,
      photoRequired: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}photo_required'],
      )!,
    );
  }

  @override
  $RouteCheckpointsTable createAlias(String alias) {
    return $RouteCheckpointsTable(attachedDatabase, alias);
  }
}

class RouteCheckpoint extends DataClass implements Insertable<RouteCheckpoint> {
  final String id;
  final String routeId;
  final String checkpointId;
  final int sequenceOrder;
  final bool isRequired;
  final bool photoRequired;
  const RouteCheckpoint({
    required this.id,
    required this.routeId,
    required this.checkpointId,
    required this.sequenceOrder,
    required this.isRequired,
    required this.photoRequired,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['route_id'] = Variable<String>(routeId);
    map['checkpoint_id'] = Variable<String>(checkpointId);
    map['sequence_order'] = Variable<int>(sequenceOrder);
    map['is_required'] = Variable<bool>(isRequired);
    map['photo_required'] = Variable<bool>(photoRequired);
    return map;
  }

  RouteCheckpointsCompanion toCompanion(bool nullToAbsent) {
    return RouteCheckpointsCompanion(
      id: Value(id),
      routeId: Value(routeId),
      checkpointId: Value(checkpointId),
      sequenceOrder: Value(sequenceOrder),
      isRequired: Value(isRequired),
      photoRequired: Value(photoRequired),
    );
  }

  factory RouteCheckpoint.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RouteCheckpoint(
      id: serializer.fromJson<String>(json['id']),
      routeId: serializer.fromJson<String>(json['routeId']),
      checkpointId: serializer.fromJson<String>(json['checkpointId']),
      sequenceOrder: serializer.fromJson<int>(json['sequenceOrder']),
      isRequired: serializer.fromJson<bool>(json['isRequired']),
      photoRequired: serializer.fromJson<bool>(json['photoRequired']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'routeId': serializer.toJson<String>(routeId),
      'checkpointId': serializer.toJson<String>(checkpointId),
      'sequenceOrder': serializer.toJson<int>(sequenceOrder),
      'isRequired': serializer.toJson<bool>(isRequired),
      'photoRequired': serializer.toJson<bool>(photoRequired),
    };
  }

  RouteCheckpoint copyWith({
    String? id,
    String? routeId,
    String? checkpointId,
    int? sequenceOrder,
    bool? isRequired,
    bool? photoRequired,
  }) => RouteCheckpoint(
    id: id ?? this.id,
    routeId: routeId ?? this.routeId,
    checkpointId: checkpointId ?? this.checkpointId,
    sequenceOrder: sequenceOrder ?? this.sequenceOrder,
    isRequired: isRequired ?? this.isRequired,
    photoRequired: photoRequired ?? this.photoRequired,
  );
  RouteCheckpoint copyWithCompanion(RouteCheckpointsCompanion data) {
    return RouteCheckpoint(
      id: data.id.present ? data.id.value : this.id,
      routeId: data.routeId.present ? data.routeId.value : this.routeId,
      checkpointId: data.checkpointId.present
          ? data.checkpointId.value
          : this.checkpointId,
      sequenceOrder: data.sequenceOrder.present
          ? data.sequenceOrder.value
          : this.sequenceOrder,
      isRequired: data.isRequired.present
          ? data.isRequired.value
          : this.isRequired,
      photoRequired: data.photoRequired.present
          ? data.photoRequired.value
          : this.photoRequired,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RouteCheckpoint(')
          ..write('id: $id, ')
          ..write('routeId: $routeId, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('sequenceOrder: $sequenceOrder, ')
          ..write('isRequired: $isRequired, ')
          ..write('photoRequired: $photoRequired')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    routeId,
    checkpointId,
    sequenceOrder,
    isRequired,
    photoRequired,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RouteCheckpoint &&
          other.id == this.id &&
          other.routeId == this.routeId &&
          other.checkpointId == this.checkpointId &&
          other.sequenceOrder == this.sequenceOrder &&
          other.isRequired == this.isRequired &&
          other.photoRequired == this.photoRequired);
}

class RouteCheckpointsCompanion extends UpdateCompanion<RouteCheckpoint> {
  final Value<String> id;
  final Value<String> routeId;
  final Value<String> checkpointId;
  final Value<int> sequenceOrder;
  final Value<bool> isRequired;
  final Value<bool> photoRequired;
  final Value<int> rowid;
  const RouteCheckpointsCompanion({
    this.id = const Value.absent(),
    this.routeId = const Value.absent(),
    this.checkpointId = const Value.absent(),
    this.sequenceOrder = const Value.absent(),
    this.isRequired = const Value.absent(),
    this.photoRequired = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RouteCheckpointsCompanion.insert({
    required String id,
    required String routeId,
    required String checkpointId,
    required int sequenceOrder,
    this.isRequired = const Value.absent(),
    this.photoRequired = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       routeId = Value(routeId),
       checkpointId = Value(checkpointId),
       sequenceOrder = Value(sequenceOrder);
  static Insertable<RouteCheckpoint> custom({
    Expression<String>? id,
    Expression<String>? routeId,
    Expression<String>? checkpointId,
    Expression<int>? sequenceOrder,
    Expression<bool>? isRequired,
    Expression<bool>? photoRequired,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (routeId != null) 'route_id': routeId,
      if (checkpointId != null) 'checkpoint_id': checkpointId,
      if (sequenceOrder != null) 'sequence_order': sequenceOrder,
      if (isRequired != null) 'is_required': isRequired,
      if (photoRequired != null) 'photo_required': photoRequired,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RouteCheckpointsCompanion copyWith({
    Value<String>? id,
    Value<String>? routeId,
    Value<String>? checkpointId,
    Value<int>? sequenceOrder,
    Value<bool>? isRequired,
    Value<bool>? photoRequired,
    Value<int>? rowid,
  }) {
    return RouteCheckpointsCompanion(
      id: id ?? this.id,
      routeId: routeId ?? this.routeId,
      checkpointId: checkpointId ?? this.checkpointId,
      sequenceOrder: sequenceOrder ?? this.sequenceOrder,
      isRequired: isRequired ?? this.isRequired,
      photoRequired: photoRequired ?? this.photoRequired,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (routeId.present) {
      map['route_id'] = Variable<String>(routeId.value);
    }
    if (checkpointId.present) {
      map['checkpoint_id'] = Variable<String>(checkpointId.value);
    }
    if (sequenceOrder.present) {
      map['sequence_order'] = Variable<int>(sequenceOrder.value);
    }
    if (isRequired.present) {
      map['is_required'] = Variable<bool>(isRequired.value);
    }
    if (photoRequired.present) {
      map['photo_required'] = Variable<bool>(photoRequired.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RouteCheckpointsCompanion(')
          ..write('id: $id, ')
          ..write('routeId: $routeId, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('sequenceOrder: $sequenceOrder, ')
          ..write('isRequired: $isRequired, ')
          ..write('photoRequired: $photoRequired, ')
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
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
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
  static const VerificationMeta _startsAtMeta = const VerificationMeta(
    'startsAt',
  );
  @override
  late final GeneratedColumn<String> startsAt = GeneratedColumn<String>(
    'starts_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endsAtMeta = const VerificationMeta('endsAt');
  @override
  late final GeneratedColumn<String> endsAt = GeneratedColumn<String>(
    'ends_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, code, name, startsAt, endsAt];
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
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('starts_at')) {
      context.handle(
        _startsAtMeta,
        startsAt.isAcceptableOrUnknown(data['starts_at']!, _startsAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startsAtMeta);
    }
    if (data.containsKey('ends_at')) {
      context.handle(
        _endsAtMeta,
        endsAt.isAcceptableOrUnknown(data['ends_at']!, _endsAtMeta),
      );
    } else if (isInserting) {
      context.missing(_endsAtMeta);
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
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      startsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}starts_at'],
      )!,
      endsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ends_at'],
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
  final String code;
  final String name;
  final String startsAt;
  final String endsAt;
  const Shift({
    required this.id,
    required this.code,
    required this.name,
    required this.startsAt,
    required this.endsAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['starts_at'] = Variable<String>(startsAt);
    map['ends_at'] = Variable<String>(endsAt);
    return map;
  }

  ShiftsCompanion toCompanion(bool nullToAbsent) {
    return ShiftsCompanion(
      id: Value(id),
      code: Value(code),
      name: Value(name),
      startsAt: Value(startsAt),
      endsAt: Value(endsAt),
    );
  }

  factory Shift.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Shift(
      id: serializer.fromJson<String>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      startsAt: serializer.fromJson<String>(json['startsAt']),
      endsAt: serializer.fromJson<String>(json['endsAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'startsAt': serializer.toJson<String>(startsAt),
      'endsAt': serializer.toJson<String>(endsAt),
    };
  }

  Shift copyWith({
    String? id,
    String? code,
    String? name,
    String? startsAt,
    String? endsAt,
  }) => Shift(
    id: id ?? this.id,
    code: code ?? this.code,
    name: name ?? this.name,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
  );
  Shift copyWithCompanion(ShiftsCompanion data) {
    return Shift(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      startsAt: data.startsAt.present ? data.startsAt.value : this.startsAt,
      endsAt: data.endsAt.present ? data.endsAt.value : this.endsAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Shift(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, code, name, startsAt, endsAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Shift &&
          other.id == this.id &&
          other.code == this.code &&
          other.name == this.name &&
          other.startsAt == this.startsAt &&
          other.endsAt == this.endsAt);
}

class ShiftsCompanion extends UpdateCompanion<Shift> {
  final Value<String> id;
  final Value<String> code;
  final Value<String> name;
  final Value<String> startsAt;
  final Value<String> endsAt;
  final Value<int> rowid;
  const ShiftsCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.startsAt = const Value.absent(),
    this.endsAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShiftsCompanion.insert({
    required String id,
    required String code,
    required String name,
    required String startsAt,
    required String endsAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       code = Value(code),
       name = Value(name),
       startsAt = Value(startsAt),
       endsAt = Value(endsAt);
  static Insertable<Shift> custom({
    Expression<String>? id,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? startsAt,
    Expression<String>? endsAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (startsAt != null) 'starts_at': startsAt,
      if (endsAt != null) 'ends_at': endsAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShiftsCompanion copyWith({
    Value<String>? id,
    Value<String>? code,
    Value<String>? name,
    Value<String>? startsAt,
    Value<String>? endsAt,
    Value<int>? rowid,
  }) {
    return ShiftsCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (startsAt.present) {
      map['starts_at'] = Variable<String>(startsAt.value);
    }
    if (endsAt.present) {
      map['ends_at'] = Variable<String>(endsAt.value);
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
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SchedulesTable extends Schedules
    with TableInfo<$SchedulesTable, Schedule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SchedulesTable(this.attachedDatabase, [this._alias]);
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
  );
  static const VerificationMeta _dutyDateMeta = const VerificationMeta(
    'dutyDate',
  );
  @override
  late final GeneratedColumn<DateTime> dutyDate = GeneratedColumn<DateTime>(
    'duty_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startsAtMeta = const VerificationMeta(
    'startsAt',
  );
  @override
  late final GeneratedColumn<DateTime> startsAt = GeneratedColumn<DateTime>(
    'starts_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endsAtMeta = const VerificationMeta('endsAt');
  @override
  late final GeneratedColumn<DateTime> endsAt = GeneratedColumn<DateTime>(
    'ends_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _earlyStartMinutesMeta = const VerificationMeta(
    'earlyStartMinutes',
  );
  @override
  late final GeneratedColumn<int> earlyStartMinutes = GeneratedColumn<int>(
    'early_start_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(30),
  );
  static const VerificationMeta _lateGraceMinutesMeta = const VerificationMeta(
    'lateGraceMinutes',
  );
  @override
  late final GeneratedColumn<int> lateGraceMinutes = GeneratedColumn<int>(
    'late_grace_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(30),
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
  static const VerificationMeta _createdByUserIdMeta = const VerificationMeta(
    'createdByUserId',
  );
  @override
  late final GeneratedColumn<String> createdByUserId = GeneratedColumn<String>(
    'created_by_user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shiftId,
    dutyDate,
    startsAt,
    endsAt,
    earlyStartMinutes,
    lateGraceMinutes,
    status,
    createdByUserId,
    version,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedules';
  @override
  VerificationContext validateIntegrity(
    Insertable<Schedule> instance, {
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
    if (data.containsKey('duty_date')) {
      context.handle(
        _dutyDateMeta,
        dutyDate.isAcceptableOrUnknown(data['duty_date']!, _dutyDateMeta),
      );
    } else if (isInserting) {
      context.missing(_dutyDateMeta);
    }
    if (data.containsKey('starts_at')) {
      context.handle(
        _startsAtMeta,
        startsAt.isAcceptableOrUnknown(data['starts_at']!, _startsAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startsAtMeta);
    }
    if (data.containsKey('ends_at')) {
      context.handle(
        _endsAtMeta,
        endsAt.isAcceptableOrUnknown(data['ends_at']!, _endsAtMeta),
      );
    } else if (isInserting) {
      context.missing(_endsAtMeta);
    }
    if (data.containsKey('early_start_minutes')) {
      context.handle(
        _earlyStartMinutesMeta,
        earlyStartMinutes.isAcceptableOrUnknown(
          data['early_start_minutes']!,
          _earlyStartMinutesMeta,
        ),
      );
    }
    if (data.containsKey('late_grace_minutes')) {
      context.handle(
        _lateGraceMinutesMeta,
        lateGraceMinutes.isAcceptableOrUnknown(
          data['late_grace_minutes']!,
          _lateGraceMinutesMeta,
        ),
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
    if (data.containsKey('created_by_user_id')) {
      context.handle(
        _createdByUserIdMeta,
        createdByUserId.isAcceptableOrUnknown(
          data['created_by_user_id']!,
          _createdByUserIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdByUserIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Schedule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Schedule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      shiftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shift_id'],
      )!,
      dutyDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}duty_date'],
      )!,
      startsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}starts_at'],
      )!,
      endsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ends_at'],
      )!,
      earlyStartMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}early_start_minutes'],
      )!,
      lateGraceMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}late_grace_minutes'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdByUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by_user_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $SchedulesTable createAlias(String alias) {
    return $SchedulesTable(attachedDatabase, alias);
  }
}

class Schedule extends DataClass implements Insertable<Schedule> {
  final String id;
  final String shiftId;
  final DateTime dutyDate;
  final DateTime startsAt;
  final DateTime endsAt;
  final int earlyStartMinutes;
  final int lateGraceMinutes;
  final String status;
  final String createdByUserId;
  final int version;
  const Schedule({
    required this.id,
    required this.shiftId,
    required this.dutyDate,
    required this.startsAt,
    required this.endsAt,
    required this.earlyStartMinutes,
    required this.lateGraceMinutes,
    required this.status,
    required this.createdByUserId,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shift_id'] = Variable<String>(shiftId);
    map['duty_date'] = Variable<DateTime>(dutyDate);
    map['starts_at'] = Variable<DateTime>(startsAt);
    map['ends_at'] = Variable<DateTime>(endsAt);
    map['early_start_minutes'] = Variable<int>(earlyStartMinutes);
    map['late_grace_minutes'] = Variable<int>(lateGraceMinutes);
    map['status'] = Variable<String>(status);
    map['created_by_user_id'] = Variable<String>(createdByUserId);
    map['version'] = Variable<int>(version);
    return map;
  }

  SchedulesCompanion toCompanion(bool nullToAbsent) {
    return SchedulesCompanion(
      id: Value(id),
      shiftId: Value(shiftId),
      dutyDate: Value(dutyDate),
      startsAt: Value(startsAt),
      endsAt: Value(endsAt),
      earlyStartMinutes: Value(earlyStartMinutes),
      lateGraceMinutes: Value(lateGraceMinutes),
      status: Value(status),
      createdByUserId: Value(createdByUserId),
      version: Value(version),
    );
  }

  factory Schedule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Schedule(
      id: serializer.fromJson<String>(json['id']),
      shiftId: serializer.fromJson<String>(json['shiftId']),
      dutyDate: serializer.fromJson<DateTime>(json['dutyDate']),
      startsAt: serializer.fromJson<DateTime>(json['startsAt']),
      endsAt: serializer.fromJson<DateTime>(json['endsAt']),
      earlyStartMinutes: serializer.fromJson<int>(json['earlyStartMinutes']),
      lateGraceMinutes: serializer.fromJson<int>(json['lateGraceMinutes']),
      status: serializer.fromJson<String>(json['status']),
      createdByUserId: serializer.fromJson<String>(json['createdByUserId']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shiftId': serializer.toJson<String>(shiftId),
      'dutyDate': serializer.toJson<DateTime>(dutyDate),
      'startsAt': serializer.toJson<DateTime>(startsAt),
      'endsAt': serializer.toJson<DateTime>(endsAt),
      'earlyStartMinutes': serializer.toJson<int>(earlyStartMinutes),
      'lateGraceMinutes': serializer.toJson<int>(lateGraceMinutes),
      'status': serializer.toJson<String>(status),
      'createdByUserId': serializer.toJson<String>(createdByUserId),
      'version': serializer.toJson<int>(version),
    };
  }

  Schedule copyWith({
    String? id,
    String? shiftId,
    DateTime? dutyDate,
    DateTime? startsAt,
    DateTime? endsAt,
    int? earlyStartMinutes,
    int? lateGraceMinutes,
    String? status,
    String? createdByUserId,
    int? version,
  }) => Schedule(
    id: id ?? this.id,
    shiftId: shiftId ?? this.shiftId,
    dutyDate: dutyDate ?? this.dutyDate,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
    earlyStartMinutes: earlyStartMinutes ?? this.earlyStartMinutes,
    lateGraceMinutes: lateGraceMinutes ?? this.lateGraceMinutes,
    status: status ?? this.status,
    createdByUserId: createdByUserId ?? this.createdByUserId,
    version: version ?? this.version,
  );
  Schedule copyWithCompanion(SchedulesCompanion data) {
    return Schedule(
      id: data.id.present ? data.id.value : this.id,
      shiftId: data.shiftId.present ? data.shiftId.value : this.shiftId,
      dutyDate: data.dutyDate.present ? data.dutyDate.value : this.dutyDate,
      startsAt: data.startsAt.present ? data.startsAt.value : this.startsAt,
      endsAt: data.endsAt.present ? data.endsAt.value : this.endsAt,
      earlyStartMinutes: data.earlyStartMinutes.present
          ? data.earlyStartMinutes.value
          : this.earlyStartMinutes,
      lateGraceMinutes: data.lateGraceMinutes.present
          ? data.lateGraceMinutes.value
          : this.lateGraceMinutes,
      status: data.status.present ? data.status.value : this.status,
      createdByUserId: data.createdByUserId.present
          ? data.createdByUserId.value
          : this.createdByUserId,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Schedule(')
          ..write('id: $id, ')
          ..write('shiftId: $shiftId, ')
          ..write('dutyDate: $dutyDate, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt, ')
          ..write('earlyStartMinutes: $earlyStartMinutes, ')
          ..write('lateGraceMinutes: $lateGraceMinutes, ')
          ..write('status: $status, ')
          ..write('createdByUserId: $createdByUserId, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    shiftId,
    dutyDate,
    startsAt,
    endsAt,
    earlyStartMinutes,
    lateGraceMinutes,
    status,
    createdByUserId,
    version,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Schedule &&
          other.id == this.id &&
          other.shiftId == this.shiftId &&
          other.dutyDate == this.dutyDate &&
          other.startsAt == this.startsAt &&
          other.endsAt == this.endsAt &&
          other.earlyStartMinutes == this.earlyStartMinutes &&
          other.lateGraceMinutes == this.lateGraceMinutes &&
          other.status == this.status &&
          other.createdByUserId == this.createdByUserId &&
          other.version == this.version);
}

class SchedulesCompanion extends UpdateCompanion<Schedule> {
  final Value<String> id;
  final Value<String> shiftId;
  final Value<DateTime> dutyDate;
  final Value<DateTime> startsAt;
  final Value<DateTime> endsAt;
  final Value<int> earlyStartMinutes;
  final Value<int> lateGraceMinutes;
  final Value<String> status;
  final Value<String> createdByUserId;
  final Value<int> version;
  final Value<int> rowid;
  const SchedulesCompanion({
    this.id = const Value.absent(),
    this.shiftId = const Value.absent(),
    this.dutyDate = const Value.absent(),
    this.startsAt = const Value.absent(),
    this.endsAt = const Value.absent(),
    this.earlyStartMinutes = const Value.absent(),
    this.lateGraceMinutes = const Value.absent(),
    this.status = const Value.absent(),
    this.createdByUserId = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SchedulesCompanion.insert({
    required String id,
    required String shiftId,
    required DateTime dutyDate,
    required DateTime startsAt,
    required DateTime endsAt,
    this.earlyStartMinutes = const Value.absent(),
    this.lateGraceMinutes = const Value.absent(),
    required String status,
    required String createdByUserId,
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       shiftId = Value(shiftId),
       dutyDate = Value(dutyDate),
       startsAt = Value(startsAt),
       endsAt = Value(endsAt),
       status = Value(status),
       createdByUserId = Value(createdByUserId);
  static Insertable<Schedule> custom({
    Expression<String>? id,
    Expression<String>? shiftId,
    Expression<DateTime>? dutyDate,
    Expression<DateTime>? startsAt,
    Expression<DateTime>? endsAt,
    Expression<int>? earlyStartMinutes,
    Expression<int>? lateGraceMinutes,
    Expression<String>? status,
    Expression<String>? createdByUserId,
    Expression<int>? version,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shiftId != null) 'shift_id': shiftId,
      if (dutyDate != null) 'duty_date': dutyDate,
      if (startsAt != null) 'starts_at': startsAt,
      if (endsAt != null) 'ends_at': endsAt,
      if (earlyStartMinutes != null) 'early_start_minutes': earlyStartMinutes,
      if (lateGraceMinutes != null) 'late_grace_minutes': lateGraceMinutes,
      if (status != null) 'status': status,
      if (createdByUserId != null) 'created_by_user_id': createdByUserId,
      if (version != null) 'version': version,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SchedulesCompanion copyWith({
    Value<String>? id,
    Value<String>? shiftId,
    Value<DateTime>? dutyDate,
    Value<DateTime>? startsAt,
    Value<DateTime>? endsAt,
    Value<int>? earlyStartMinutes,
    Value<int>? lateGraceMinutes,
    Value<String>? status,
    Value<String>? createdByUserId,
    Value<int>? version,
    Value<int>? rowid,
  }) {
    return SchedulesCompanion(
      id: id ?? this.id,
      shiftId: shiftId ?? this.shiftId,
      dutyDate: dutyDate ?? this.dutyDate,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      earlyStartMinutes: earlyStartMinutes ?? this.earlyStartMinutes,
      lateGraceMinutes: lateGraceMinutes ?? this.lateGraceMinutes,
      status: status ?? this.status,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      version: version ?? this.version,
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
    if (dutyDate.present) {
      map['duty_date'] = Variable<DateTime>(dutyDate.value);
    }
    if (startsAt.present) {
      map['starts_at'] = Variable<DateTime>(startsAt.value);
    }
    if (endsAt.present) {
      map['ends_at'] = Variable<DateTime>(endsAt.value);
    }
    if (earlyStartMinutes.present) {
      map['early_start_minutes'] = Variable<int>(earlyStartMinutes.value);
    }
    if (lateGraceMinutes.present) {
      map['late_grace_minutes'] = Variable<int>(lateGraceMinutes.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdByUserId.present) {
      map['created_by_user_id'] = Variable<String>(createdByUserId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SchedulesCompanion(')
          ..write('id: $id, ')
          ..write('shiftId: $shiftId, ')
          ..write('dutyDate: $dutyDate, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt, ')
          ..write('earlyStartMinutes: $earlyStartMinutes, ')
          ..write('lateGraceMinutes: $lateGraceMinutes, ')
          ..write('status: $status, ')
          ..write('createdByUserId: $createdByUserId, ')
          ..write('version: $version, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AssignmentsTable extends Assignments
    with TableInfo<$AssignmentsTable, Assignment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AssignmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduleIdMeta = const VerificationMeta(
    'scheduleId',
  );
  @override
  late final GeneratedColumn<String> scheduleId = GeneratedColumn<String>(
    'schedule_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _guardUserIdMeta = const VerificationMeta(
    'guardUserId',
  );
  @override
  late final GeneratedColumn<String> guardUserId = GeneratedColumn<String>(
    'guard_user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeIdMeta = const VerificationMeta(
    'routeId',
  );
  @override
  late final GeneratedColumn<String> routeId = GeneratedColumn<String>(
    'route_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _windowStartAtMeta = const VerificationMeta(
    'windowStartAt',
  );
  @override
  late final GeneratedColumn<DateTime> windowStartAt =
      GeneratedColumn<DateTime>(
        'window_start_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _windowEndAtMeta = const VerificationMeta(
    'windowEndAt',
  );
  @override
  late final GeneratedColumn<DateTime> windowEndAt = GeneratedColumn<DateTime>(
    'window_end_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedPatrolCountMeta =
      const VerificationMeta('expectedPatrolCount');
  @override
  late final GeneratedColumn<int> expectedPatrolCount = GeneratedColumn<int>(
    'expected_patrol_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    scheduleId,
    guardUserId,
    routeId,
    windowStartAt,
    windowEndAt,
    expectedPatrolCount,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'assignments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Assignment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('schedule_id')) {
      context.handle(
        _scheduleIdMeta,
        scheduleId.isAcceptableOrUnknown(data['schedule_id']!, _scheduleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scheduleIdMeta);
    }
    if (data.containsKey('guard_user_id')) {
      context.handle(
        _guardUserIdMeta,
        guardUserId.isAcceptableOrUnknown(
          data['guard_user_id']!,
          _guardUserIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_guardUserIdMeta);
    }
    if (data.containsKey('route_id')) {
      context.handle(
        _routeIdMeta,
        routeId.isAcceptableOrUnknown(data['route_id']!, _routeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routeIdMeta);
    }
    if (data.containsKey('window_start_at')) {
      context.handle(
        _windowStartAtMeta,
        windowStartAt.isAcceptableOrUnknown(
          data['window_start_at']!,
          _windowStartAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_windowStartAtMeta);
    }
    if (data.containsKey('window_end_at')) {
      context.handle(
        _windowEndAtMeta,
        windowEndAt.isAcceptableOrUnknown(
          data['window_end_at']!,
          _windowEndAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_windowEndAtMeta);
    }
    if (data.containsKey('expected_patrol_count')) {
      context.handle(
        _expectedPatrolCountMeta,
        expectedPatrolCount.isAcceptableOrUnknown(
          data['expected_patrol_count']!,
          _expectedPatrolCountMeta,
        ),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Assignment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Assignment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      scheduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_id'],
      )!,
      guardUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}guard_user_id'],
      )!,
      routeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route_id'],
      )!,
      windowStartAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}window_start_at'],
      )!,
      windowEndAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}window_end_at'],
      )!,
      expectedPatrolCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_patrol_count'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  $AssignmentsTable createAlias(String alias) {
    return $AssignmentsTable(attachedDatabase, alias);
  }
}

class Assignment extends DataClass implements Insertable<Assignment> {
  final String id;
  final String scheduleId;
  final String guardUserId;
  final String routeId;
  final DateTime windowStartAt;
  final DateTime windowEndAt;
  final int expectedPatrolCount;
  final String status;
  const Assignment({
    required this.id,
    required this.scheduleId,
    required this.guardUserId,
    required this.routeId,
    required this.windowStartAt,
    required this.windowEndAt,
    required this.expectedPatrolCount,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['schedule_id'] = Variable<String>(scheduleId);
    map['guard_user_id'] = Variable<String>(guardUserId);
    map['route_id'] = Variable<String>(routeId);
    map['window_start_at'] = Variable<DateTime>(windowStartAt);
    map['window_end_at'] = Variable<DateTime>(windowEndAt);
    map['expected_patrol_count'] = Variable<int>(expectedPatrolCount);
    map['status'] = Variable<String>(status);
    return map;
  }

  AssignmentsCompanion toCompanion(bool nullToAbsent) {
    return AssignmentsCompanion(
      id: Value(id),
      scheduleId: Value(scheduleId),
      guardUserId: Value(guardUserId),
      routeId: Value(routeId),
      windowStartAt: Value(windowStartAt),
      windowEndAt: Value(windowEndAt),
      expectedPatrolCount: Value(expectedPatrolCount),
      status: Value(status),
    );
  }

  factory Assignment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Assignment(
      id: serializer.fromJson<String>(json['id']),
      scheduleId: serializer.fromJson<String>(json['scheduleId']),
      guardUserId: serializer.fromJson<String>(json['guardUserId']),
      routeId: serializer.fromJson<String>(json['routeId']),
      windowStartAt: serializer.fromJson<DateTime>(json['windowStartAt']),
      windowEndAt: serializer.fromJson<DateTime>(json['windowEndAt']),
      expectedPatrolCount: serializer.fromJson<int>(
        json['expectedPatrolCount'],
      ),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scheduleId': serializer.toJson<String>(scheduleId),
      'guardUserId': serializer.toJson<String>(guardUserId),
      'routeId': serializer.toJson<String>(routeId),
      'windowStartAt': serializer.toJson<DateTime>(windowStartAt),
      'windowEndAt': serializer.toJson<DateTime>(windowEndAt),
      'expectedPatrolCount': serializer.toJson<int>(expectedPatrolCount),
      'status': serializer.toJson<String>(status),
    };
  }

  Assignment copyWith({
    String? id,
    String? scheduleId,
    String? guardUserId,
    String? routeId,
    DateTime? windowStartAt,
    DateTime? windowEndAt,
    int? expectedPatrolCount,
    String? status,
  }) => Assignment(
    id: id ?? this.id,
    scheduleId: scheduleId ?? this.scheduleId,
    guardUserId: guardUserId ?? this.guardUserId,
    routeId: routeId ?? this.routeId,
    windowStartAt: windowStartAt ?? this.windowStartAt,
    windowEndAt: windowEndAt ?? this.windowEndAt,
    expectedPatrolCount: expectedPatrolCount ?? this.expectedPatrolCount,
    status: status ?? this.status,
  );
  Assignment copyWithCompanion(AssignmentsCompanion data) {
    return Assignment(
      id: data.id.present ? data.id.value : this.id,
      scheduleId: data.scheduleId.present
          ? data.scheduleId.value
          : this.scheduleId,
      guardUserId: data.guardUserId.present
          ? data.guardUserId.value
          : this.guardUserId,
      routeId: data.routeId.present ? data.routeId.value : this.routeId,
      windowStartAt: data.windowStartAt.present
          ? data.windowStartAt.value
          : this.windowStartAt,
      windowEndAt: data.windowEndAt.present
          ? data.windowEndAt.value
          : this.windowEndAt,
      expectedPatrolCount: data.expectedPatrolCount.present
          ? data.expectedPatrolCount.value
          : this.expectedPatrolCount,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Assignment(')
          ..write('id: $id, ')
          ..write('scheduleId: $scheduleId, ')
          ..write('guardUserId: $guardUserId, ')
          ..write('routeId: $routeId, ')
          ..write('windowStartAt: $windowStartAt, ')
          ..write('windowEndAt: $windowEndAt, ')
          ..write('expectedPatrolCount: $expectedPatrolCount, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    scheduleId,
    guardUserId,
    routeId,
    windowStartAt,
    windowEndAt,
    expectedPatrolCount,
    status,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Assignment &&
          other.id == this.id &&
          other.scheduleId == this.scheduleId &&
          other.guardUserId == this.guardUserId &&
          other.routeId == this.routeId &&
          other.windowStartAt == this.windowStartAt &&
          other.windowEndAt == this.windowEndAt &&
          other.expectedPatrolCount == this.expectedPatrolCount &&
          other.status == this.status);
}

class AssignmentsCompanion extends UpdateCompanion<Assignment> {
  final Value<String> id;
  final Value<String> scheduleId;
  final Value<String> guardUserId;
  final Value<String> routeId;
  final Value<DateTime> windowStartAt;
  final Value<DateTime> windowEndAt;
  final Value<int> expectedPatrolCount;
  final Value<String> status;
  final Value<int> rowid;
  const AssignmentsCompanion({
    this.id = const Value.absent(),
    this.scheduleId = const Value.absent(),
    this.guardUserId = const Value.absent(),
    this.routeId = const Value.absent(),
    this.windowStartAt = const Value.absent(),
    this.windowEndAt = const Value.absent(),
    this.expectedPatrolCount = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssignmentsCompanion.insert({
    required String id,
    required String scheduleId,
    required String guardUserId,
    required String routeId,
    required DateTime windowStartAt,
    required DateTime windowEndAt,
    this.expectedPatrolCount = const Value.absent(),
    required String status,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       scheduleId = Value(scheduleId),
       guardUserId = Value(guardUserId),
       routeId = Value(routeId),
       windowStartAt = Value(windowStartAt),
       windowEndAt = Value(windowEndAt),
       status = Value(status);
  static Insertable<Assignment> custom({
    Expression<String>? id,
    Expression<String>? scheduleId,
    Expression<String>? guardUserId,
    Expression<String>? routeId,
    Expression<DateTime>? windowStartAt,
    Expression<DateTime>? windowEndAt,
    Expression<int>? expectedPatrolCount,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (guardUserId != null) 'guard_user_id': guardUserId,
      if (routeId != null) 'route_id': routeId,
      if (windowStartAt != null) 'window_start_at': windowStartAt,
      if (windowEndAt != null) 'window_end_at': windowEndAt,
      if (expectedPatrolCount != null)
        'expected_patrol_count': expectedPatrolCount,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssignmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? scheduleId,
    Value<String>? guardUserId,
    Value<String>? routeId,
    Value<DateTime>? windowStartAt,
    Value<DateTime>? windowEndAt,
    Value<int>? expectedPatrolCount,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return AssignmentsCompanion(
      id: id ?? this.id,
      scheduleId: scheduleId ?? this.scheduleId,
      guardUserId: guardUserId ?? this.guardUserId,
      routeId: routeId ?? this.routeId,
      windowStartAt: windowStartAt ?? this.windowStartAt,
      windowEndAt: windowEndAt ?? this.windowEndAt,
      expectedPatrolCount: expectedPatrolCount ?? this.expectedPatrolCount,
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
    if (scheduleId.present) {
      map['schedule_id'] = Variable<String>(scheduleId.value);
    }
    if (guardUserId.present) {
      map['guard_user_id'] = Variable<String>(guardUserId.value);
    }
    if (routeId.present) {
      map['route_id'] = Variable<String>(routeId.value);
    }
    if (windowStartAt.present) {
      map['window_start_at'] = Variable<DateTime>(windowStartAt.value);
    }
    if (windowEndAt.present) {
      map['window_end_at'] = Variable<DateTime>(windowEndAt.value);
    }
    if (expectedPatrolCount.present) {
      map['expected_patrol_count'] = Variable<int>(expectedPatrolCount.value);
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
    return (StringBuffer('AssignmentsCompanion(')
          ..write('id: $id, ')
          ..write('scheduleId: $scheduleId, ')
          ..write('guardUserId: $guardUserId, ')
          ..write('routeId: $routeId, ')
          ..write('windowStartAt: $windowStartAt, ')
          ..write('windowEndAt: $windowEndAt, ')
          ..write('expectedPatrolCount: $expectedPatrolCount, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AssignmentRoutesTable extends AssignmentRoutes
    with TableInfo<$AssignmentRoutesTable, AssignmentRoute> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AssignmentRoutesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _assignmentIdMeta = const VerificationMeta(
    'assignmentId',
  );
  @override
  late final GeneratedColumn<String> assignmentId = GeneratedColumn<String>(
    'assignment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeIdMeta = const VerificationMeta(
    'routeId',
  );
  @override
  late final GeneratedColumn<String> routeId = GeneratedColumn<String>(
    'route_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeNameMeta = const VerificationMeta(
    'routeName',
  );
  @override
  late final GeneratedColumn<String> routeName = GeneratedColumn<String>(
    'route_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedPatrolCountMeta =
      const VerificationMeta('expectedPatrolCount');
  @override
  late final GeneratedColumn<int> expectedPatrolCount = GeneratedColumn<int>(
    'expected_patrol_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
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
  List<GeneratedColumn> get $columns => [
    assignmentId,
    routeId,
    routeName,
    expectedPatrolCount,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'assignment_routes';
  @override
  VerificationContext validateIntegrity(
    Insertable<AssignmentRoute> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('assignment_id')) {
      context.handle(
        _assignmentIdMeta,
        assignmentId.isAcceptableOrUnknown(
          data['assignment_id']!,
          _assignmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_assignmentIdMeta);
    }
    if (data.containsKey('route_id')) {
      context.handle(
        _routeIdMeta,
        routeId.isAcceptableOrUnknown(data['route_id']!, _routeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routeIdMeta);
    }
    if (data.containsKey('route_name')) {
      context.handle(
        _routeNameMeta,
        routeName.isAcceptableOrUnknown(data['route_name']!, _routeNameMeta),
      );
    } else if (isInserting) {
      context.missing(_routeNameMeta);
    }
    if (data.containsKey('expected_patrol_count')) {
      context.handle(
        _expectedPatrolCountMeta,
        expectedPatrolCount.isAcceptableOrUnknown(
          data['expected_patrol_count']!,
          _expectedPatrolCountMeta,
        ),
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
  Set<GeneratedColumn> get $primaryKey => {assignmentId, routeId};
  @override
  AssignmentRoute map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AssignmentRoute(
      assignmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assignment_id'],
      )!,
      routeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route_id'],
      )!,
      routeName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route_name'],
      )!,
      expectedPatrolCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_patrol_count'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $AssignmentRoutesTable createAlias(String alias) {
    return $AssignmentRoutesTable(attachedDatabase, alias);
  }
}

class AssignmentRoute extends DataClass implements Insertable<AssignmentRoute> {
  final String assignmentId;
  final String routeId;
  final String routeName;
  final int expectedPatrolCount;
  final int sortOrder;
  const AssignmentRoute({
    required this.assignmentId,
    required this.routeId,
    required this.routeName,
    required this.expectedPatrolCount,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['assignment_id'] = Variable<String>(assignmentId);
    map['route_id'] = Variable<String>(routeId);
    map['route_name'] = Variable<String>(routeName);
    map['expected_patrol_count'] = Variable<int>(expectedPatrolCount);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  AssignmentRoutesCompanion toCompanion(bool nullToAbsent) {
    return AssignmentRoutesCompanion(
      assignmentId: Value(assignmentId),
      routeId: Value(routeId),
      routeName: Value(routeName),
      expectedPatrolCount: Value(expectedPatrolCount),
      sortOrder: Value(sortOrder),
    );
  }

  factory AssignmentRoute.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AssignmentRoute(
      assignmentId: serializer.fromJson<String>(json['assignmentId']),
      routeId: serializer.fromJson<String>(json['routeId']),
      routeName: serializer.fromJson<String>(json['routeName']),
      expectedPatrolCount: serializer.fromJson<int>(
        json['expectedPatrolCount'],
      ),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'assignmentId': serializer.toJson<String>(assignmentId),
      'routeId': serializer.toJson<String>(routeId),
      'routeName': serializer.toJson<String>(routeName),
      'expectedPatrolCount': serializer.toJson<int>(expectedPatrolCount),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  AssignmentRoute copyWith({
    String? assignmentId,
    String? routeId,
    String? routeName,
    int? expectedPatrolCount,
    int? sortOrder,
  }) => AssignmentRoute(
    assignmentId: assignmentId ?? this.assignmentId,
    routeId: routeId ?? this.routeId,
    routeName: routeName ?? this.routeName,
    expectedPatrolCount: expectedPatrolCount ?? this.expectedPatrolCount,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  AssignmentRoute copyWithCompanion(AssignmentRoutesCompanion data) {
    return AssignmentRoute(
      assignmentId: data.assignmentId.present
          ? data.assignmentId.value
          : this.assignmentId,
      routeId: data.routeId.present ? data.routeId.value : this.routeId,
      routeName: data.routeName.present ? data.routeName.value : this.routeName,
      expectedPatrolCount: data.expectedPatrolCount.present
          ? data.expectedPatrolCount.value
          : this.expectedPatrolCount,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AssignmentRoute(')
          ..write('assignmentId: $assignmentId, ')
          ..write('routeId: $routeId, ')
          ..write('routeName: $routeName, ')
          ..write('expectedPatrolCount: $expectedPatrolCount, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    assignmentId,
    routeId,
    routeName,
    expectedPatrolCount,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AssignmentRoute &&
          other.assignmentId == this.assignmentId &&
          other.routeId == this.routeId &&
          other.routeName == this.routeName &&
          other.expectedPatrolCount == this.expectedPatrolCount &&
          other.sortOrder == this.sortOrder);
}

class AssignmentRoutesCompanion extends UpdateCompanion<AssignmentRoute> {
  final Value<String> assignmentId;
  final Value<String> routeId;
  final Value<String> routeName;
  final Value<int> expectedPatrolCount;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const AssignmentRoutesCompanion({
    this.assignmentId = const Value.absent(),
    this.routeId = const Value.absent(),
    this.routeName = const Value.absent(),
    this.expectedPatrolCount = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssignmentRoutesCompanion.insert({
    required String assignmentId,
    required String routeId,
    required String routeName,
    this.expectedPatrolCount = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : assignmentId = Value(assignmentId),
       routeId = Value(routeId),
       routeName = Value(routeName);
  static Insertable<AssignmentRoute> custom({
    Expression<String>? assignmentId,
    Expression<String>? routeId,
    Expression<String>? routeName,
    Expression<int>? expectedPatrolCount,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (assignmentId != null) 'assignment_id': assignmentId,
      if (routeId != null) 'route_id': routeId,
      if (routeName != null) 'route_name': routeName,
      if (expectedPatrolCount != null)
        'expected_patrol_count': expectedPatrolCount,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssignmentRoutesCompanion copyWith({
    Value<String>? assignmentId,
    Value<String>? routeId,
    Value<String>? routeName,
    Value<int>? expectedPatrolCount,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return AssignmentRoutesCompanion(
      assignmentId: assignmentId ?? this.assignmentId,
      routeId: routeId ?? this.routeId,
      routeName: routeName ?? this.routeName,
      expectedPatrolCount: expectedPatrolCount ?? this.expectedPatrolCount,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (assignmentId.present) {
      map['assignment_id'] = Variable<String>(assignmentId.value);
    }
    if (routeId.present) {
      map['route_id'] = Variable<String>(routeId.value);
    }
    if (routeName.present) {
      map['route_name'] = Variable<String>(routeName.value);
    }
    if (expectedPatrolCount.present) {
      map['expected_patrol_count'] = Variable<int>(expectedPatrolCount.value);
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
    return (StringBuffer('AssignmentRoutesCompanion(')
          ..write('assignmentId: $assignmentId, ')
          ..write('routeId: $routeId, ')
          ..write('routeName: $routeName, ')
          ..write('expectedPatrolCount: $expectedPatrolCount, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IncidentsTable extends Incidents
    with TableInfo<$IncidentsTable, Incident> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IncidentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reportNumberMeta = const VerificationMeta(
    'reportNumber',
  );
  @override
  late final GeneratedColumn<String> reportNumber = GeneratedColumn<String>(
    'report_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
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
  static const VerificationMeta _priorityIdMeta = const VerificationMeta(
    'priorityId',
  );
  @override
  late final GeneratedColumn<String> priorityId = GeneratedColumn<String>(
    'priority_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _reporterUserIdMeta = const VerificationMeta(
    'reporterUserId',
  );
  @override
  late final GeneratedColumn<String> reporterUserId = GeneratedColumn<String>(
    'reporter_user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reporterNameMeta = const VerificationMeta(
    'reporterName',
  );
  @override
  late final GeneratedColumn<String> reporterName = GeneratedColumn<String>(
    'reporter_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dutySessionIdMeta = const VerificationMeta(
    'dutySessionId',
  );
  @override
  late final GeneratedColumn<String> dutySessionId = GeneratedColumn<String>(
    'duty_session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _patrolSessionIdMeta = const VerificationMeta(
    'patrolSessionId',
  );
  @override
  late final GeneratedColumn<String> patrolSessionId = GeneratedColumn<String>(
    'patrol_session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checkpointIdMeta = const VerificationMeta(
    'checkpointId',
  );
  @override
  late final GeneratedColumn<String> checkpointId = GeneratedColumn<String>(
    'checkpoint_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _buildingIdMeta = const VerificationMeta(
    'buildingId',
  );
  @override
  late final GeneratedColumn<String> buildingId = GeneratedColumn<String>(
    'building_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _zoneIdMeta = const VerificationMeta('zoneId');
  @override
  late final GeneratedColumn<String> zoneId = GeneratedColumn<String>(
    'zone_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _roomIdMeta = const VerificationMeta('roomId');
  @override
  late final GeneratedColumn<String> roomId = GeneratedColumn<String>(
    'room_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurredAtDeviceMeta = const VerificationMeta(
    'occurredAtDevice',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAtDevice =
      GeneratedColumn<DateTime>(
        'occurred_at_device',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _reportedAtDeviceMeta = const VerificationMeta(
    'reportedAtDevice',
  );
  @override
  late final GeneratedColumn<DateTime> reportedAtDevice =
      GeneratedColumn<DateTime>(
        'reported_at_device',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _receivedAtServerMeta = const VerificationMeta(
    'receivedAtServer',
  );
  @override
  late final GeneratedColumn<DateTime> receivedAtServer =
      GeneratedColumn<DateTime>(
        'received_at_server',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gpsAccuracyMMeta = const VerificationMeta(
    'gpsAccuracyM',
  );
  @override
  late final GeneratedColumn<double> gpsAccuracyM = GeneratedColumn<double>(
    'gps_accuracy_m',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resolvedAtMeta = const VerificationMeta(
    'resolvedAt',
  );
  @override
  late final GeneratedColumn<DateTime> resolvedAt = GeneratedColumn<DateTime>(
    'resolved_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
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
  static const VerificationMeta _acknowledgementStateMeta =
      const VerificationMeta('acknowledgementState');
  @override
  late final GeneratedColumn<String> acknowledgementState =
      GeneratedColumn<String>(
        'acknowledgement_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('none'),
      );
  static const VerificationMeta _canAcknowledgeMeta = const VerificationMeta(
    'canAcknowledge',
  );
  @override
  late final GeneratedColumn<bool> canAcknowledge = GeneratedColumn<bool>(
    'can_acknowledge',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("can_acknowledge" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _acknowledgedAtDeviceMeta =
      const VerificationMeta('acknowledgedAtDevice');
  @override
  late final GeneratedColumn<DateTime> acknowledgedAtDevice =
      GeneratedColumn<DateTime>(
        'acknowledged_at_device',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _acknowledgementErrorMeta =
      const VerificationMeta('acknowledgementError');
  @override
  late final GeneratedColumn<String> acknowledgementError =
      GeneratedColumn<String>(
        'acknowledgement_error',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reportNumber,
    title,
    description,
    status,
    priorityId,
    categoryId,
    reporterUserId,
    reporterName,
    dutySessionId,
    patrolSessionId,
    checkpointId,
    buildingId,
    zoneId,
    roomId,
    occurredAtDevice,
    reportedAtDevice,
    receivedAtServer,
    latitude,
    longitude,
    gpsAccuracyM,
    resolvedAt,
    closedAt,
    acknowledgementState,
    canAcknowledge,
    acknowledgedAtDevice,
    acknowledgementError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'incidents';
  @override
  VerificationContext validateIntegrity(
    Insertable<Incident> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('report_number')) {
      context.handle(
        _reportNumberMeta,
        reportNumber.isAcceptableOrUnknown(
          data['report_number']!,
          _reportNumberMeta,
        ),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('priority_id')) {
      context.handle(
        _priorityIdMeta,
        priorityId.isAcceptableOrUnknown(data['priority_id']!, _priorityIdMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('reporter_user_id')) {
      context.handle(
        _reporterUserIdMeta,
        reporterUserId.isAcceptableOrUnknown(
          data['reporter_user_id']!,
          _reporterUserIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reporterUserIdMeta);
    }
    if (data.containsKey('reporter_name')) {
      context.handle(
        _reporterNameMeta,
        reporterName.isAcceptableOrUnknown(
          data['reporter_name']!,
          _reporterNameMeta,
        ),
      );
    }
    if (data.containsKey('duty_session_id')) {
      context.handle(
        _dutySessionIdMeta,
        dutySessionId.isAcceptableOrUnknown(
          data['duty_session_id']!,
          _dutySessionIdMeta,
        ),
      );
    }
    if (data.containsKey('patrol_session_id')) {
      context.handle(
        _patrolSessionIdMeta,
        patrolSessionId.isAcceptableOrUnknown(
          data['patrol_session_id']!,
          _patrolSessionIdMeta,
        ),
      );
    }
    if (data.containsKey('checkpoint_id')) {
      context.handle(
        _checkpointIdMeta,
        checkpointId.isAcceptableOrUnknown(
          data['checkpoint_id']!,
          _checkpointIdMeta,
        ),
      );
    }
    if (data.containsKey('building_id')) {
      context.handle(
        _buildingIdMeta,
        buildingId.isAcceptableOrUnknown(data['building_id']!, _buildingIdMeta),
      );
    }
    if (data.containsKey('zone_id')) {
      context.handle(
        _zoneIdMeta,
        zoneId.isAcceptableOrUnknown(data['zone_id']!, _zoneIdMeta),
      );
    }
    if (data.containsKey('room_id')) {
      context.handle(
        _roomIdMeta,
        roomId.isAcceptableOrUnknown(data['room_id']!, _roomIdMeta),
      );
    }
    if (data.containsKey('occurred_at_device')) {
      context.handle(
        _occurredAtDeviceMeta,
        occurredAtDevice.isAcceptableOrUnknown(
          data['occurred_at_device']!,
          _occurredAtDeviceMeta,
        ),
      );
    }
    if (data.containsKey('reported_at_device')) {
      context.handle(
        _reportedAtDeviceMeta,
        reportedAtDevice.isAcceptableOrUnknown(
          data['reported_at_device']!,
          _reportedAtDeviceMeta,
        ),
      );
    }
    if (data.containsKey('received_at_server')) {
      context.handle(
        _receivedAtServerMeta,
        receivedAtServer.isAcceptableOrUnknown(
          data['received_at_server']!,
          _receivedAtServerMeta,
        ),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('gps_accuracy_m')) {
      context.handle(
        _gpsAccuracyMMeta,
        gpsAccuracyM.isAcceptableOrUnknown(
          data['gps_accuracy_m']!,
          _gpsAccuracyMMeta,
        ),
      );
    }
    if (data.containsKey('resolved_at')) {
      context.handle(
        _resolvedAtMeta,
        resolvedAt.isAcceptableOrUnknown(data['resolved_at']!, _resolvedAtMeta),
      );
    }
    if (data.containsKey('closed_at')) {
      context.handle(
        _closedAtMeta,
        closedAt.isAcceptableOrUnknown(data['closed_at']!, _closedAtMeta),
      );
    }
    if (data.containsKey('acknowledgement_state')) {
      context.handle(
        _acknowledgementStateMeta,
        acknowledgementState.isAcceptableOrUnknown(
          data['acknowledgement_state']!,
          _acknowledgementStateMeta,
        ),
      );
    }
    if (data.containsKey('can_acknowledge')) {
      context.handle(
        _canAcknowledgeMeta,
        canAcknowledge.isAcceptableOrUnknown(
          data['can_acknowledge']!,
          _canAcknowledgeMeta,
        ),
      );
    }
    if (data.containsKey('acknowledged_at_device')) {
      context.handle(
        _acknowledgedAtDeviceMeta,
        acknowledgedAtDevice.isAcceptableOrUnknown(
          data['acknowledged_at_device']!,
          _acknowledgedAtDeviceMeta,
        ),
      );
    }
    if (data.containsKey('acknowledgement_error')) {
      context.handle(
        _acknowledgementErrorMeta,
        acknowledgementError.isAcceptableOrUnknown(
          data['acknowledgement_error']!,
          _acknowledgementErrorMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Incident map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Incident(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      reportNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}report_number'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      priorityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priority_id'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      reporterUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reporter_user_id'],
      )!,
      reporterName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reporter_name'],
      ),
      dutySessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}duty_session_id'],
      ),
      patrolSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patrol_session_id'],
      ),
      checkpointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checkpoint_id'],
      ),
      buildingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}building_id'],
      ),
      zoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zone_id'],
      ),
      roomId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}room_id'],
      ),
      occurredAtDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at_device'],
      ),
      reportedAtDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reported_at_device'],
      ),
      receivedAtServer: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}received_at_server'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      gpsAccuracyM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}gps_accuracy_m'],
      ),
      resolvedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}resolved_at'],
      ),
      closedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}closed_at'],
      ),
      acknowledgementState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acknowledgement_state'],
      )!,
      canAcknowledge: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}can_acknowledge'],
      )!,
      acknowledgedAtDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}acknowledged_at_device'],
      ),
      acknowledgementError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acknowledgement_error'],
      ),
    );
  }

  @override
  $IncidentsTable createAlias(String alias) {
    return $IncidentsTable(attachedDatabase, alias);
  }
}

class Incident extends DataClass implements Insertable<Incident> {
  final String id;
  final String? reportNumber;
  final String title;
  final String description;
  final String status;
  final String? priorityId;
  final String? categoryId;
  final String reporterUserId;
  final String? reporterName;
  final String? dutySessionId;
  final String? patrolSessionId;
  final String? checkpointId;
  final String? buildingId;
  final String? zoneId;
  final String? roomId;
  final DateTime? occurredAtDevice;
  final DateTime? reportedAtDevice;
  final DateTime? receivedAtServer;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracyM;
  final DateTime? resolvedAt;
  final DateTime? closedAt;
  final String acknowledgementState;
  final bool canAcknowledge;
  final DateTime? acknowledgedAtDevice;
  final String? acknowledgementError;
  const Incident({
    required this.id,
    this.reportNumber,
    required this.title,
    required this.description,
    required this.status,
    this.priorityId,
    this.categoryId,
    required this.reporterUserId,
    this.reporterName,
    this.dutySessionId,
    this.patrolSessionId,
    this.checkpointId,
    this.buildingId,
    this.zoneId,
    this.roomId,
    this.occurredAtDevice,
    this.reportedAtDevice,
    this.receivedAtServer,
    this.latitude,
    this.longitude,
    this.gpsAccuracyM,
    this.resolvedAt,
    this.closedAt,
    required this.acknowledgementState,
    required this.canAcknowledge,
    this.acknowledgedAtDevice,
    this.acknowledgementError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || reportNumber != null) {
      map['report_number'] = Variable<String>(reportNumber);
    }
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || priorityId != null) {
      map['priority_id'] = Variable<String>(priorityId);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['reporter_user_id'] = Variable<String>(reporterUserId);
    if (!nullToAbsent || reporterName != null) {
      map['reporter_name'] = Variable<String>(reporterName);
    }
    if (!nullToAbsent || dutySessionId != null) {
      map['duty_session_id'] = Variable<String>(dutySessionId);
    }
    if (!nullToAbsent || patrolSessionId != null) {
      map['patrol_session_id'] = Variable<String>(patrolSessionId);
    }
    if (!nullToAbsent || checkpointId != null) {
      map['checkpoint_id'] = Variable<String>(checkpointId);
    }
    if (!nullToAbsent || buildingId != null) {
      map['building_id'] = Variable<String>(buildingId);
    }
    if (!nullToAbsent || zoneId != null) {
      map['zone_id'] = Variable<String>(zoneId);
    }
    if (!nullToAbsent || roomId != null) {
      map['room_id'] = Variable<String>(roomId);
    }
    if (!nullToAbsent || occurredAtDevice != null) {
      map['occurred_at_device'] = Variable<DateTime>(occurredAtDevice);
    }
    if (!nullToAbsent || reportedAtDevice != null) {
      map['reported_at_device'] = Variable<DateTime>(reportedAtDevice);
    }
    if (!nullToAbsent || receivedAtServer != null) {
      map['received_at_server'] = Variable<DateTime>(receivedAtServer);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || gpsAccuracyM != null) {
      map['gps_accuracy_m'] = Variable<double>(gpsAccuracyM);
    }
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt);
    }
    if (!nullToAbsent || closedAt != null) {
      map['closed_at'] = Variable<DateTime>(closedAt);
    }
    map['acknowledgement_state'] = Variable<String>(acknowledgementState);
    map['can_acknowledge'] = Variable<bool>(canAcknowledge);
    if (!nullToAbsent || acknowledgedAtDevice != null) {
      map['acknowledged_at_device'] = Variable<DateTime>(acknowledgedAtDevice);
    }
    if (!nullToAbsent || acknowledgementError != null) {
      map['acknowledgement_error'] = Variable<String>(acknowledgementError);
    }
    return map;
  }

  IncidentsCompanion toCompanion(bool nullToAbsent) {
    return IncidentsCompanion(
      id: Value(id),
      reportNumber: reportNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(reportNumber),
      title: Value(title),
      description: Value(description),
      status: Value(status),
      priorityId: priorityId == null && nullToAbsent
          ? const Value.absent()
          : Value(priorityId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      reporterUserId: Value(reporterUserId),
      reporterName: reporterName == null && nullToAbsent
          ? const Value.absent()
          : Value(reporterName),
      dutySessionId: dutySessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(dutySessionId),
      patrolSessionId: patrolSessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(patrolSessionId),
      checkpointId: checkpointId == null && nullToAbsent
          ? const Value.absent()
          : Value(checkpointId),
      buildingId: buildingId == null && nullToAbsent
          ? const Value.absent()
          : Value(buildingId),
      zoneId: zoneId == null && nullToAbsent
          ? const Value.absent()
          : Value(zoneId),
      roomId: roomId == null && nullToAbsent
          ? const Value.absent()
          : Value(roomId),
      occurredAtDevice: occurredAtDevice == null && nullToAbsent
          ? const Value.absent()
          : Value(occurredAtDevice),
      reportedAtDevice: reportedAtDevice == null && nullToAbsent
          ? const Value.absent()
          : Value(reportedAtDevice),
      receivedAtServer: receivedAtServer == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedAtServer),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      gpsAccuracyM: gpsAccuracyM == null && nullToAbsent
          ? const Value.absent()
          : Value(gpsAccuracyM),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
      closedAt: closedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(closedAt),
      acknowledgementState: Value(acknowledgementState),
      canAcknowledge: Value(canAcknowledge),
      acknowledgedAtDevice: acknowledgedAtDevice == null && nullToAbsent
          ? const Value.absent()
          : Value(acknowledgedAtDevice),
      acknowledgementError: acknowledgementError == null && nullToAbsent
          ? const Value.absent()
          : Value(acknowledgementError),
    );
  }

  factory Incident.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Incident(
      id: serializer.fromJson<String>(json['id']),
      reportNumber: serializer.fromJson<String?>(json['reportNumber']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      status: serializer.fromJson<String>(json['status']),
      priorityId: serializer.fromJson<String?>(json['priorityId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      reporterUserId: serializer.fromJson<String>(json['reporterUserId']),
      reporterName: serializer.fromJson<String?>(json['reporterName']),
      dutySessionId: serializer.fromJson<String?>(json['dutySessionId']),
      patrolSessionId: serializer.fromJson<String?>(json['patrolSessionId']),
      checkpointId: serializer.fromJson<String?>(json['checkpointId']),
      buildingId: serializer.fromJson<String?>(json['buildingId']),
      zoneId: serializer.fromJson<String?>(json['zoneId']),
      roomId: serializer.fromJson<String?>(json['roomId']),
      occurredAtDevice: serializer.fromJson<DateTime?>(
        json['occurredAtDevice'],
      ),
      reportedAtDevice: serializer.fromJson<DateTime?>(
        json['reportedAtDevice'],
      ),
      receivedAtServer: serializer.fromJson<DateTime?>(
        json['receivedAtServer'],
      ),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      gpsAccuracyM: serializer.fromJson<double?>(json['gpsAccuracyM']),
      resolvedAt: serializer.fromJson<DateTime?>(json['resolvedAt']),
      closedAt: serializer.fromJson<DateTime?>(json['closedAt']),
      acknowledgementState: serializer.fromJson<String>(
        json['acknowledgementState'],
      ),
      canAcknowledge: serializer.fromJson<bool>(json['canAcknowledge']),
      acknowledgedAtDevice: serializer.fromJson<DateTime?>(
        json['acknowledgedAtDevice'],
      ),
      acknowledgementError: serializer.fromJson<String?>(
        json['acknowledgementError'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'reportNumber': serializer.toJson<String?>(reportNumber),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'status': serializer.toJson<String>(status),
      'priorityId': serializer.toJson<String?>(priorityId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'reporterUserId': serializer.toJson<String>(reporterUserId),
      'reporterName': serializer.toJson<String?>(reporterName),
      'dutySessionId': serializer.toJson<String?>(dutySessionId),
      'patrolSessionId': serializer.toJson<String?>(patrolSessionId),
      'checkpointId': serializer.toJson<String?>(checkpointId),
      'buildingId': serializer.toJson<String?>(buildingId),
      'zoneId': serializer.toJson<String?>(zoneId),
      'roomId': serializer.toJson<String?>(roomId),
      'occurredAtDevice': serializer.toJson<DateTime?>(occurredAtDevice),
      'reportedAtDevice': serializer.toJson<DateTime?>(reportedAtDevice),
      'receivedAtServer': serializer.toJson<DateTime?>(receivedAtServer),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'gpsAccuracyM': serializer.toJson<double?>(gpsAccuracyM),
      'resolvedAt': serializer.toJson<DateTime?>(resolvedAt),
      'closedAt': serializer.toJson<DateTime?>(closedAt),
      'acknowledgementState': serializer.toJson<String>(acknowledgementState),
      'canAcknowledge': serializer.toJson<bool>(canAcknowledge),
      'acknowledgedAtDevice': serializer.toJson<DateTime?>(
        acknowledgedAtDevice,
      ),
      'acknowledgementError': serializer.toJson<String?>(acknowledgementError),
    };
  }

  Incident copyWith({
    String? id,
    Value<String?> reportNumber = const Value.absent(),
    String? title,
    String? description,
    String? status,
    Value<String?> priorityId = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    String? reporterUserId,
    Value<String?> reporterName = const Value.absent(),
    Value<String?> dutySessionId = const Value.absent(),
    Value<String?> patrolSessionId = const Value.absent(),
    Value<String?> checkpointId = const Value.absent(),
    Value<String?> buildingId = const Value.absent(),
    Value<String?> zoneId = const Value.absent(),
    Value<String?> roomId = const Value.absent(),
    Value<DateTime?> occurredAtDevice = const Value.absent(),
    Value<DateTime?> reportedAtDevice = const Value.absent(),
    Value<DateTime?> receivedAtServer = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<double?> gpsAccuracyM = const Value.absent(),
    Value<DateTime?> resolvedAt = const Value.absent(),
    Value<DateTime?> closedAt = const Value.absent(),
    String? acknowledgementState,
    bool? canAcknowledge,
    Value<DateTime?> acknowledgedAtDevice = const Value.absent(),
    Value<String?> acknowledgementError = const Value.absent(),
  }) => Incident(
    id: id ?? this.id,
    reportNumber: reportNumber.present ? reportNumber.value : this.reportNumber,
    title: title ?? this.title,
    description: description ?? this.description,
    status: status ?? this.status,
    priorityId: priorityId.present ? priorityId.value : this.priorityId,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    reporterUserId: reporterUserId ?? this.reporterUserId,
    reporterName: reporterName.present ? reporterName.value : this.reporterName,
    dutySessionId: dutySessionId.present
        ? dutySessionId.value
        : this.dutySessionId,
    patrolSessionId: patrolSessionId.present
        ? patrolSessionId.value
        : this.patrolSessionId,
    checkpointId: checkpointId.present ? checkpointId.value : this.checkpointId,
    buildingId: buildingId.present ? buildingId.value : this.buildingId,
    zoneId: zoneId.present ? zoneId.value : this.zoneId,
    roomId: roomId.present ? roomId.value : this.roomId,
    occurredAtDevice: occurredAtDevice.present
        ? occurredAtDevice.value
        : this.occurredAtDevice,
    reportedAtDevice: reportedAtDevice.present
        ? reportedAtDevice.value
        : this.reportedAtDevice,
    receivedAtServer: receivedAtServer.present
        ? receivedAtServer.value
        : this.receivedAtServer,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    gpsAccuracyM: gpsAccuracyM.present ? gpsAccuracyM.value : this.gpsAccuracyM,
    resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
    closedAt: closedAt.present ? closedAt.value : this.closedAt,
    acknowledgementState: acknowledgementState ?? this.acknowledgementState,
    canAcknowledge: canAcknowledge ?? this.canAcknowledge,
    acknowledgedAtDevice: acknowledgedAtDevice.present
        ? acknowledgedAtDevice.value
        : this.acknowledgedAtDevice,
    acknowledgementError: acknowledgementError.present
        ? acknowledgementError.value
        : this.acknowledgementError,
  );
  Incident copyWithCompanion(IncidentsCompanion data) {
    return Incident(
      id: data.id.present ? data.id.value : this.id,
      reportNumber: data.reportNumber.present
          ? data.reportNumber.value
          : this.reportNumber,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      status: data.status.present ? data.status.value : this.status,
      priorityId: data.priorityId.present
          ? data.priorityId.value
          : this.priorityId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      reporterUserId: data.reporterUserId.present
          ? data.reporterUserId.value
          : this.reporterUserId,
      reporterName: data.reporterName.present
          ? data.reporterName.value
          : this.reporterName,
      dutySessionId: data.dutySessionId.present
          ? data.dutySessionId.value
          : this.dutySessionId,
      patrolSessionId: data.patrolSessionId.present
          ? data.patrolSessionId.value
          : this.patrolSessionId,
      checkpointId: data.checkpointId.present
          ? data.checkpointId.value
          : this.checkpointId,
      buildingId: data.buildingId.present
          ? data.buildingId.value
          : this.buildingId,
      zoneId: data.zoneId.present ? data.zoneId.value : this.zoneId,
      roomId: data.roomId.present ? data.roomId.value : this.roomId,
      occurredAtDevice: data.occurredAtDevice.present
          ? data.occurredAtDevice.value
          : this.occurredAtDevice,
      reportedAtDevice: data.reportedAtDevice.present
          ? data.reportedAtDevice.value
          : this.reportedAtDevice,
      receivedAtServer: data.receivedAtServer.present
          ? data.receivedAtServer.value
          : this.receivedAtServer,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      gpsAccuracyM: data.gpsAccuracyM.present
          ? data.gpsAccuracyM.value
          : this.gpsAccuracyM,
      resolvedAt: data.resolvedAt.present
          ? data.resolvedAt.value
          : this.resolvedAt,
      closedAt: data.closedAt.present ? data.closedAt.value : this.closedAt,
      acknowledgementState: data.acknowledgementState.present
          ? data.acknowledgementState.value
          : this.acknowledgementState,
      canAcknowledge: data.canAcknowledge.present
          ? data.canAcknowledge.value
          : this.canAcknowledge,
      acknowledgedAtDevice: data.acknowledgedAtDevice.present
          ? data.acknowledgedAtDevice.value
          : this.acknowledgedAtDevice,
      acknowledgementError: data.acknowledgementError.present
          ? data.acknowledgementError.value
          : this.acknowledgementError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Incident(')
          ..write('id: $id, ')
          ..write('reportNumber: $reportNumber, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('priorityId: $priorityId, ')
          ..write('categoryId: $categoryId, ')
          ..write('reporterUserId: $reporterUserId, ')
          ..write('reporterName: $reporterName, ')
          ..write('dutySessionId: $dutySessionId, ')
          ..write('patrolSessionId: $patrolSessionId, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('buildingId: $buildingId, ')
          ..write('zoneId: $zoneId, ')
          ..write('roomId: $roomId, ')
          ..write('occurredAtDevice: $occurredAtDevice, ')
          ..write('reportedAtDevice: $reportedAtDevice, ')
          ..write('receivedAtServer: $receivedAtServer, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('gpsAccuracyM: $gpsAccuracyM, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('closedAt: $closedAt, ')
          ..write('acknowledgementState: $acknowledgementState, ')
          ..write('canAcknowledge: $canAcknowledge, ')
          ..write('acknowledgedAtDevice: $acknowledgedAtDevice, ')
          ..write('acknowledgementError: $acknowledgementError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    reportNumber,
    title,
    description,
    status,
    priorityId,
    categoryId,
    reporterUserId,
    reporterName,
    dutySessionId,
    patrolSessionId,
    checkpointId,
    buildingId,
    zoneId,
    roomId,
    occurredAtDevice,
    reportedAtDevice,
    receivedAtServer,
    latitude,
    longitude,
    gpsAccuracyM,
    resolvedAt,
    closedAt,
    acknowledgementState,
    canAcknowledge,
    acknowledgedAtDevice,
    acknowledgementError,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Incident &&
          other.id == this.id &&
          other.reportNumber == this.reportNumber &&
          other.title == this.title &&
          other.description == this.description &&
          other.status == this.status &&
          other.priorityId == this.priorityId &&
          other.categoryId == this.categoryId &&
          other.reporterUserId == this.reporterUserId &&
          other.reporterName == this.reporterName &&
          other.dutySessionId == this.dutySessionId &&
          other.patrolSessionId == this.patrolSessionId &&
          other.checkpointId == this.checkpointId &&
          other.buildingId == this.buildingId &&
          other.zoneId == this.zoneId &&
          other.roomId == this.roomId &&
          other.occurredAtDevice == this.occurredAtDevice &&
          other.reportedAtDevice == this.reportedAtDevice &&
          other.receivedAtServer == this.receivedAtServer &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.gpsAccuracyM == this.gpsAccuracyM &&
          other.resolvedAt == this.resolvedAt &&
          other.closedAt == this.closedAt &&
          other.acknowledgementState == this.acknowledgementState &&
          other.canAcknowledge == this.canAcknowledge &&
          other.acknowledgedAtDevice == this.acknowledgedAtDevice &&
          other.acknowledgementError == this.acknowledgementError);
}

class IncidentsCompanion extends UpdateCompanion<Incident> {
  final Value<String> id;
  final Value<String?> reportNumber;
  final Value<String> title;
  final Value<String> description;
  final Value<String> status;
  final Value<String?> priorityId;
  final Value<String?> categoryId;
  final Value<String> reporterUserId;
  final Value<String?> reporterName;
  final Value<String?> dutySessionId;
  final Value<String?> patrolSessionId;
  final Value<String?> checkpointId;
  final Value<String?> buildingId;
  final Value<String?> zoneId;
  final Value<String?> roomId;
  final Value<DateTime?> occurredAtDevice;
  final Value<DateTime?> reportedAtDevice;
  final Value<DateTime?> receivedAtServer;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<double?> gpsAccuracyM;
  final Value<DateTime?> resolvedAt;
  final Value<DateTime?> closedAt;
  final Value<String> acknowledgementState;
  final Value<bool> canAcknowledge;
  final Value<DateTime?> acknowledgedAtDevice;
  final Value<String?> acknowledgementError;
  final Value<int> rowid;
  const IncidentsCompanion({
    this.id = const Value.absent(),
    this.reportNumber = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.priorityId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.reporterUserId = const Value.absent(),
    this.reporterName = const Value.absent(),
    this.dutySessionId = const Value.absent(),
    this.patrolSessionId = const Value.absent(),
    this.checkpointId = const Value.absent(),
    this.buildingId = const Value.absent(),
    this.zoneId = const Value.absent(),
    this.roomId = const Value.absent(),
    this.occurredAtDevice = const Value.absent(),
    this.reportedAtDevice = const Value.absent(),
    this.receivedAtServer = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.gpsAccuracyM = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.acknowledgementState = const Value.absent(),
    this.canAcknowledge = const Value.absent(),
    this.acknowledgedAtDevice = const Value.absent(),
    this.acknowledgementError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IncidentsCompanion.insert({
    required String id,
    this.reportNumber = const Value.absent(),
    required String title,
    required String description,
    required String status,
    this.priorityId = const Value.absent(),
    this.categoryId = const Value.absent(),
    required String reporterUserId,
    this.reporterName = const Value.absent(),
    this.dutySessionId = const Value.absent(),
    this.patrolSessionId = const Value.absent(),
    this.checkpointId = const Value.absent(),
    this.buildingId = const Value.absent(),
    this.zoneId = const Value.absent(),
    this.roomId = const Value.absent(),
    this.occurredAtDevice = const Value.absent(),
    this.reportedAtDevice = const Value.absent(),
    this.receivedAtServer = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.gpsAccuracyM = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.acknowledgementState = const Value.absent(),
    this.canAcknowledge = const Value.absent(),
    this.acknowledgedAtDevice = const Value.absent(),
    this.acknowledgementError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       description = Value(description),
       status = Value(status),
       reporterUserId = Value(reporterUserId);
  static Insertable<Incident> custom({
    Expression<String>? id,
    Expression<String>? reportNumber,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? status,
    Expression<String>? priorityId,
    Expression<String>? categoryId,
    Expression<String>? reporterUserId,
    Expression<String>? reporterName,
    Expression<String>? dutySessionId,
    Expression<String>? patrolSessionId,
    Expression<String>? checkpointId,
    Expression<String>? buildingId,
    Expression<String>? zoneId,
    Expression<String>? roomId,
    Expression<DateTime>? occurredAtDevice,
    Expression<DateTime>? reportedAtDevice,
    Expression<DateTime>? receivedAtServer,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<double>? gpsAccuracyM,
    Expression<DateTime>? resolvedAt,
    Expression<DateTime>? closedAt,
    Expression<String>? acknowledgementState,
    Expression<bool>? canAcknowledge,
    Expression<DateTime>? acknowledgedAtDevice,
    Expression<String>? acknowledgementError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reportNumber != null) 'report_number': reportNumber,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (status != null) 'status': status,
      if (priorityId != null) 'priority_id': priorityId,
      if (categoryId != null) 'category_id': categoryId,
      if (reporterUserId != null) 'reporter_user_id': reporterUserId,
      if (reporterName != null) 'reporter_name': reporterName,
      if (dutySessionId != null) 'duty_session_id': dutySessionId,
      if (patrolSessionId != null) 'patrol_session_id': patrolSessionId,
      if (checkpointId != null) 'checkpoint_id': checkpointId,
      if (buildingId != null) 'building_id': buildingId,
      if (zoneId != null) 'zone_id': zoneId,
      if (roomId != null) 'room_id': roomId,
      if (occurredAtDevice != null) 'occurred_at_device': occurredAtDevice,
      if (reportedAtDevice != null) 'reported_at_device': reportedAtDevice,
      if (receivedAtServer != null) 'received_at_server': receivedAtServer,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (gpsAccuracyM != null) 'gps_accuracy_m': gpsAccuracyM,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
      if (closedAt != null) 'closed_at': closedAt,
      if (acknowledgementState != null)
        'acknowledgement_state': acknowledgementState,
      if (canAcknowledge != null) 'can_acknowledge': canAcknowledge,
      if (acknowledgedAtDevice != null)
        'acknowledged_at_device': acknowledgedAtDevice,
      if (acknowledgementError != null)
        'acknowledgement_error': acknowledgementError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IncidentsCompanion copyWith({
    Value<String>? id,
    Value<String?>? reportNumber,
    Value<String>? title,
    Value<String>? description,
    Value<String>? status,
    Value<String?>? priorityId,
    Value<String?>? categoryId,
    Value<String>? reporterUserId,
    Value<String?>? reporterName,
    Value<String?>? dutySessionId,
    Value<String?>? patrolSessionId,
    Value<String?>? checkpointId,
    Value<String?>? buildingId,
    Value<String?>? zoneId,
    Value<String?>? roomId,
    Value<DateTime?>? occurredAtDevice,
    Value<DateTime?>? reportedAtDevice,
    Value<DateTime?>? receivedAtServer,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<double?>? gpsAccuracyM,
    Value<DateTime?>? resolvedAt,
    Value<DateTime?>? closedAt,
    Value<String>? acknowledgementState,
    Value<bool>? canAcknowledge,
    Value<DateTime?>? acknowledgedAtDevice,
    Value<String?>? acknowledgementError,
    Value<int>? rowid,
  }) {
    return IncidentsCompanion(
      id: id ?? this.id,
      reportNumber: reportNumber ?? this.reportNumber,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priorityId: priorityId ?? this.priorityId,
      categoryId: categoryId ?? this.categoryId,
      reporterUserId: reporterUserId ?? this.reporterUserId,
      reporterName: reporterName ?? this.reporterName,
      dutySessionId: dutySessionId ?? this.dutySessionId,
      patrolSessionId: patrolSessionId ?? this.patrolSessionId,
      checkpointId: checkpointId ?? this.checkpointId,
      buildingId: buildingId ?? this.buildingId,
      zoneId: zoneId ?? this.zoneId,
      roomId: roomId ?? this.roomId,
      occurredAtDevice: occurredAtDevice ?? this.occurredAtDevice,
      reportedAtDevice: reportedAtDevice ?? this.reportedAtDevice,
      receivedAtServer: receivedAtServer ?? this.receivedAtServer,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      gpsAccuracyM: gpsAccuracyM ?? this.gpsAccuracyM,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      closedAt: closedAt ?? this.closedAt,
      acknowledgementState: acknowledgementState ?? this.acknowledgementState,
      canAcknowledge: canAcknowledge ?? this.canAcknowledge,
      acknowledgedAtDevice: acknowledgedAtDevice ?? this.acknowledgedAtDevice,
      acknowledgementError: acknowledgementError ?? this.acknowledgementError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (reportNumber.present) {
      map['report_number'] = Variable<String>(reportNumber.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (priorityId.present) {
      map['priority_id'] = Variable<String>(priorityId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (reporterUserId.present) {
      map['reporter_user_id'] = Variable<String>(reporterUserId.value);
    }
    if (reporterName.present) {
      map['reporter_name'] = Variable<String>(reporterName.value);
    }
    if (dutySessionId.present) {
      map['duty_session_id'] = Variable<String>(dutySessionId.value);
    }
    if (patrolSessionId.present) {
      map['patrol_session_id'] = Variable<String>(patrolSessionId.value);
    }
    if (checkpointId.present) {
      map['checkpoint_id'] = Variable<String>(checkpointId.value);
    }
    if (buildingId.present) {
      map['building_id'] = Variable<String>(buildingId.value);
    }
    if (zoneId.present) {
      map['zone_id'] = Variable<String>(zoneId.value);
    }
    if (roomId.present) {
      map['room_id'] = Variable<String>(roomId.value);
    }
    if (occurredAtDevice.present) {
      map['occurred_at_device'] = Variable<DateTime>(occurredAtDevice.value);
    }
    if (reportedAtDevice.present) {
      map['reported_at_device'] = Variable<DateTime>(reportedAtDevice.value);
    }
    if (receivedAtServer.present) {
      map['received_at_server'] = Variable<DateTime>(receivedAtServer.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (gpsAccuracyM.present) {
      map['gps_accuracy_m'] = Variable<double>(gpsAccuracyM.value);
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt.value);
    }
    if (closedAt.present) {
      map['closed_at'] = Variable<DateTime>(closedAt.value);
    }
    if (acknowledgementState.present) {
      map['acknowledgement_state'] = Variable<String>(
        acknowledgementState.value,
      );
    }
    if (canAcknowledge.present) {
      map['can_acknowledge'] = Variable<bool>(canAcknowledge.value);
    }
    if (acknowledgedAtDevice.present) {
      map['acknowledged_at_device'] = Variable<DateTime>(
        acknowledgedAtDevice.value,
      );
    }
    if (acknowledgementError.present) {
      map['acknowledgement_error'] = Variable<String>(
        acknowledgementError.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IncidentsCompanion(')
          ..write('id: $id, ')
          ..write('reportNumber: $reportNumber, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('priorityId: $priorityId, ')
          ..write('categoryId: $categoryId, ')
          ..write('reporterUserId: $reporterUserId, ')
          ..write('reporterName: $reporterName, ')
          ..write('dutySessionId: $dutySessionId, ')
          ..write('patrolSessionId: $patrolSessionId, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('buildingId: $buildingId, ')
          ..write('zoneId: $zoneId, ')
          ..write('roomId: $roomId, ')
          ..write('occurredAtDevice: $occurredAtDevice, ')
          ..write('reportedAtDevice: $reportedAtDevice, ')
          ..write('receivedAtServer: $receivedAtServer, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('gpsAccuracyM: $gpsAccuracyM, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('closedAt: $closedAt, ')
          ..write('acknowledgementState: $acknowledgementState, ')
          ..write('canAcknowledge: $canAcknowledge, ')
          ..write('acknowledgedAtDevice: $acknowledgedAtDevice, ')
          ..write('acknowledgementError: $acknowledgementError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IncidentPrioritiesTable extends IncidentPriorities
    with TableInfo<$IncidentPrioritiesTable, IncidentPriority> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IncidentPrioritiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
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
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    code,
    name,
    color,
    sortOrder,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'incident_priorities';
  @override
  VerificationContext validateIntegrity(
    Insertable<IncidentPriority> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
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
  IncidentPriority map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IncidentPriority(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      ),
    );
  }

  @override
  $IncidentPrioritiesTable createAlias(String alias) {
    return $IncidentPrioritiesTable(attachedDatabase, alias);
  }
}

class IncidentPriority extends DataClass
    implements Insertable<IncidentPriority> {
  final String id;
  final String code;
  final String name;
  final String? color;
  final int sortOrder;
  final DateTime? createdAt;
  const IncidentPriority({
    required this.id,
    required this.code,
    required this.name,
    this.color,
    required this.sortOrder,
    this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    return map;
  }

  IncidentPrioritiesCompanion toCompanion(bool nullToAbsent) {
    return IncidentPrioritiesCompanion(
      id: Value(id),
      code: Value(code),
      name: Value(name),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      sortOrder: Value(sortOrder),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
    );
  }

  factory IncidentPriority.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IncidentPriority(
      id: serializer.fromJson<String>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String?>(json['color']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String?>(color),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
    };
  }

  IncidentPriority copyWith({
    String? id,
    String? code,
    String? name,
    Value<String?> color = const Value.absent(),
    int? sortOrder,
    Value<DateTime?> createdAt = const Value.absent(),
  }) => IncidentPriority(
    id: id ?? this.id,
    code: code ?? this.code,
    name: name ?? this.name,
    color: color.present ? color.value : this.color,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt.present ? createdAt.value : this.createdAt,
  );
  IncidentPriority copyWithCompanion(IncidentPrioritiesCompanion data) {
    return IncidentPriority(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IncidentPriority(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, code, name, color, sortOrder, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IncidentPriority &&
          other.id == this.id &&
          other.code == this.code &&
          other.name == this.name &&
          other.color == this.color &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt);
}

class IncidentPrioritiesCompanion extends UpdateCompanion<IncidentPriority> {
  final Value<String> id;
  final Value<String> code;
  final Value<String> name;
  final Value<String?> color;
  final Value<int> sortOrder;
  final Value<DateTime?> createdAt;
  final Value<int> rowid;
  const IncidentPrioritiesCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IncidentPrioritiesCompanion.insert({
    required String id,
    required String code,
    required String name,
    this.color = const Value.absent(),
    required int sortOrder,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       code = Value(code),
       name = Value(name),
       sortOrder = Value(sortOrder);
  static Insertable<IncidentPriority> custom({
    Expression<String>? id,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? color,
    Expression<int>? sortOrder,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IncidentPrioritiesCompanion copyWith({
    Value<String>? id,
    Value<String>? code,
    Value<String>? name,
    Value<String?>? color,
    Value<int>? sortOrder,
    Value<DateTime?>? createdAt,
    Value<int>? rowid,
  }) {
    return IncidentPrioritiesCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      color: color ?? this.color,
      sortOrder: sortOrder ?? this.sortOrder,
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
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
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
    return (StringBuffer('IncidentPrioritiesCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventTypeMeta = const VerificationMeta(
    'eventType',
  );
  @override
  late final GeneratedColumn<String> eventType = GeneratedColumn<String>(
    'event_type',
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
  static const VerificationMeta _errorCodeMeta = const VerificationMeta(
    'errorCode',
  );
  @override
  late final GeneratedColumn<String> errorCode = GeneratedColumn<String>(
    'error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archivedAtMeta = const VerificationMeta(
    'archivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> archivedAt = GeneratedColumn<DateTime>(
    'archived_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archiveReasonMeta = const VerificationMeta(
    'archiveReason',
  );
  @override
  late final GeneratedColumn<String> archiveReason = GeneratedColumn<String>(
    'archive_reason',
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sentAtMeta = const VerificationMeta('sentAt');
  @override
  late final GeneratedColumn<DateTime> sentAt = GeneratedColumn<DateTime>(
    'sent_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localSequenceMeta = const VerificationMeta(
    'localSequence',
  );
  @override
  late final GeneratedColumn<int> localSequence = GeneratedColumn<int>(
    'local_sequence',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadHashMeta = const VerificationMeta(
    'payloadHash',
  );
  @override
  late final GeneratedColumn<String> payloadHash = GeneratedColumn<String>(
    'payload_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recordedAtDeviceMeta = const VerificationMeta(
    'recordedAtDevice',
  );
  @override
  late final GeneratedColumn<DateTime> recordedAtDevice =
      GeneratedColumn<DateTime>(
        'recorded_at_device',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _deviceTimezoneMeta = const VerificationMeta(
    'deviceTimezone',
  );
  @override
  late final GeneratedColumn<String> deviceTimezone = GeneratedColumn<String>(
    'device_timezone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta(
    'schemaVersion',
  );
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _syncBatchIdMeta = const VerificationMeta(
    'syncBatchId',
  );
  @override
  late final GeneratedColumn<String> syncBatchId = GeneratedColumn<String>(
    'sync_batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    eventType,
    payloadJson,
    idempotencyKey,
    status,
    attempts,
    lastError,
    errorCode,
    archivedAt,
    archiveReason,
    createdAt,
    sentAt,
    localSequence,
    payloadHash,
    recordedAtDevice,
    deviceTimezone,
    schemaVersion,
    syncBatchId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('event_type')) {
      context.handle(
        _eventTypeMeta,
        eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_eventTypeMeta);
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
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('error_code')) {
      context.handle(
        _errorCodeMeta,
        errorCode.isAcceptableOrUnknown(data['error_code']!, _errorCodeMeta),
      );
    }
    if (data.containsKey('archived_at')) {
      context.handle(
        _archivedAtMeta,
        archivedAt.isAcceptableOrUnknown(data['archived_at']!, _archivedAtMeta),
      );
    }
    if (data.containsKey('archive_reason')) {
      context.handle(
        _archiveReasonMeta,
        archiveReason.isAcceptableOrUnknown(
          data['archive_reason']!,
          _archiveReasonMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('sent_at')) {
      context.handle(
        _sentAtMeta,
        sentAt.isAcceptableOrUnknown(data['sent_at']!, _sentAtMeta),
      );
    }
    if (data.containsKey('local_sequence')) {
      context.handle(
        _localSequenceMeta,
        localSequence.isAcceptableOrUnknown(
          data['local_sequence']!,
          _localSequenceMeta,
        ),
      );
    }
    if (data.containsKey('payload_hash')) {
      context.handle(
        _payloadHashMeta,
        payloadHash.isAcceptableOrUnknown(
          data['payload_hash']!,
          _payloadHashMeta,
        ),
      );
    }
    if (data.containsKey('recorded_at_device')) {
      context.handle(
        _recordedAtDeviceMeta,
        recordedAtDevice.isAcceptableOrUnknown(
          data['recorded_at_device']!,
          _recordedAtDeviceMeta,
        ),
      );
    }
    if (data.containsKey('device_timezone')) {
      context.handle(
        _deviceTimezoneMeta,
        deviceTimezone.isAcceptableOrUnknown(
          data['device_timezone']!,
          _deviceTimezoneMeta,
        ),
      );
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(
          data['schema_version']!,
          _schemaVersionMeta,
        ),
      );
    }
    if (data.containsKey('sync_batch_id')) {
      context.handle(
        _syncBatchIdMeta,
        syncBatchId.isAcceptableOrUnknown(
          data['sync_batch_id']!,
          _syncBatchIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      eventType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_type'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      errorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_code'],
      ),
      archivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}archived_at'],
      ),
      archiveReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}archive_reason'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      sentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}sent_at'],
      ),
      localSequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_sequence'],
      ),
      payloadHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_hash'],
      ),
      recordedAtDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at_device'],
      ),
      deviceTimezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_timezone'],
      ),
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
      syncBatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_batch_id'],
      ),
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxData extends DataClass implements Insertable<OutboxData> {
  final String id;
  final String eventType;
  final String payloadJson;
  final String idempotencyKey;
  final String status;
  final int attempts;
  final String? lastError;
  final String? errorCode;
  final DateTime? archivedAt;
  final String? archiveReason;
  final DateTime createdAt;
  final DateTime? sentAt;
  final int? localSequence;
  final String? payloadHash;
  final DateTime? recordedAtDevice;
  final String? deviceTimezone;
  final int schemaVersion;
  final String? syncBatchId;
  const OutboxData({
    required this.id,
    required this.eventType,
    required this.payloadJson,
    required this.idempotencyKey,
    required this.status,
    required this.attempts,
    this.lastError,
    this.errorCode,
    this.archivedAt,
    this.archiveReason,
    required this.createdAt,
    this.sentAt,
    this.localSequence,
    this.payloadHash,
    this.recordedAtDevice,
    this.deviceTimezone,
    required this.schemaVersion,
    this.syncBatchId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['event_type'] = Variable<String>(eventType);
    map['payload_json'] = Variable<String>(payloadJson);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['status'] = Variable<String>(status);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || errorCode != null) {
      map['error_code'] = Variable<String>(errorCode);
    }
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<DateTime>(archivedAt);
    }
    if (!nullToAbsent || archiveReason != null) {
      map['archive_reason'] = Variable<String>(archiveReason);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || sentAt != null) {
      map['sent_at'] = Variable<DateTime>(sentAt);
    }
    if (!nullToAbsent || localSequence != null) {
      map['local_sequence'] = Variable<int>(localSequence);
    }
    if (!nullToAbsent || payloadHash != null) {
      map['payload_hash'] = Variable<String>(payloadHash);
    }
    if (!nullToAbsent || recordedAtDevice != null) {
      map['recorded_at_device'] = Variable<DateTime>(recordedAtDevice);
    }
    if (!nullToAbsent || deviceTimezone != null) {
      map['device_timezone'] = Variable<String>(deviceTimezone);
    }
    map['schema_version'] = Variable<int>(schemaVersion);
    if (!nullToAbsent || syncBatchId != null) {
      map['sync_batch_id'] = Variable<String>(syncBatchId);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      id: Value(id),
      eventType: Value(eventType),
      payloadJson: Value(payloadJson),
      idempotencyKey: Value(idempotencyKey),
      status: Value(status),
      attempts: Value(attempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      errorCode: errorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(errorCode),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
      archiveReason: archiveReason == null && nullToAbsent
          ? const Value.absent()
          : Value(archiveReason),
      createdAt: Value(createdAt),
      sentAt: sentAt == null && nullToAbsent
          ? const Value.absent()
          : Value(sentAt),
      localSequence: localSequence == null && nullToAbsent
          ? const Value.absent()
          : Value(localSequence),
      payloadHash: payloadHash == null && nullToAbsent
          ? const Value.absent()
          : Value(payloadHash),
      recordedAtDevice: recordedAtDevice == null && nullToAbsent
          ? const Value.absent()
          : Value(recordedAtDevice),
      deviceTimezone: deviceTimezone == null && nullToAbsent
          ? const Value.absent()
          : Value(deviceTimezone),
      schemaVersion: Value(schemaVersion),
      syncBatchId: syncBatchId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncBatchId),
    );
  }

  factory OutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxData(
      id: serializer.fromJson<String>(json['id']),
      eventType: serializer.fromJson<String>(json['eventType']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      status: serializer.fromJson<String>(json['status']),
      attempts: serializer.fromJson<int>(json['attempts']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      errorCode: serializer.fromJson<String?>(json['errorCode']),
      archivedAt: serializer.fromJson<DateTime?>(json['archivedAt']),
      archiveReason: serializer.fromJson<String?>(json['archiveReason']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      sentAt: serializer.fromJson<DateTime?>(json['sentAt']),
      localSequence: serializer.fromJson<int?>(json['localSequence']),
      payloadHash: serializer.fromJson<String?>(json['payloadHash']),
      recordedAtDevice: serializer.fromJson<DateTime?>(
        json['recordedAtDevice'],
      ),
      deviceTimezone: serializer.fromJson<String?>(json['deviceTimezone']),
      schemaVersion: serializer.fromJson<int>(json['schemaVersion']),
      syncBatchId: serializer.fromJson<String?>(json['syncBatchId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'eventType': serializer.toJson<String>(eventType),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'status': serializer.toJson<String>(status),
      'attempts': serializer.toJson<int>(attempts),
      'lastError': serializer.toJson<String?>(lastError),
      'errorCode': serializer.toJson<String?>(errorCode),
      'archivedAt': serializer.toJson<DateTime?>(archivedAt),
      'archiveReason': serializer.toJson<String?>(archiveReason),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'sentAt': serializer.toJson<DateTime?>(sentAt),
      'localSequence': serializer.toJson<int?>(localSequence),
      'payloadHash': serializer.toJson<String?>(payloadHash),
      'recordedAtDevice': serializer.toJson<DateTime?>(recordedAtDevice),
      'deviceTimezone': serializer.toJson<String?>(deviceTimezone),
      'schemaVersion': serializer.toJson<int>(schemaVersion),
      'syncBatchId': serializer.toJson<String?>(syncBatchId),
    };
  }

  OutboxData copyWith({
    String? id,
    String? eventType,
    String? payloadJson,
    String? idempotencyKey,
    String? status,
    int? attempts,
    Value<String?> lastError = const Value.absent(),
    Value<String?> errorCode = const Value.absent(),
    Value<DateTime?> archivedAt = const Value.absent(),
    Value<String?> archiveReason = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> sentAt = const Value.absent(),
    Value<int?> localSequence = const Value.absent(),
    Value<String?> payloadHash = const Value.absent(),
    Value<DateTime?> recordedAtDevice = const Value.absent(),
    Value<String?> deviceTimezone = const Value.absent(),
    int? schemaVersion,
    Value<String?> syncBatchId = const Value.absent(),
  }) => OutboxData(
    id: id ?? this.id,
    eventType: eventType ?? this.eventType,
    payloadJson: payloadJson ?? this.payloadJson,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    lastError: lastError.present ? lastError.value : this.lastError,
    errorCode: errorCode.present ? errorCode.value : this.errorCode,
    archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
    archiveReason: archiveReason.present
        ? archiveReason.value
        : this.archiveReason,
    createdAt: createdAt ?? this.createdAt,
    sentAt: sentAt.present ? sentAt.value : this.sentAt,
    localSequence: localSequence.present
        ? localSequence.value
        : this.localSequence,
    payloadHash: payloadHash.present ? payloadHash.value : this.payloadHash,
    recordedAtDevice: recordedAtDevice.present
        ? recordedAtDevice.value
        : this.recordedAtDevice,
    deviceTimezone: deviceTimezone.present
        ? deviceTimezone.value
        : this.deviceTimezone,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    syncBatchId: syncBatchId.present ? syncBatchId.value : this.syncBatchId,
  );
  OutboxData copyWithCompanion(OutboxCompanion data) {
    return OutboxData(
      id: data.id.present ? data.id.value : this.id,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      status: data.status.present ? data.status.value : this.status,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      errorCode: data.errorCode.present ? data.errorCode.value : this.errorCode,
      archivedAt: data.archivedAt.present
          ? data.archivedAt.value
          : this.archivedAt,
      archiveReason: data.archiveReason.present
          ? data.archiveReason.value
          : this.archiveReason,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      sentAt: data.sentAt.present ? data.sentAt.value : this.sentAt,
      localSequence: data.localSequence.present
          ? data.localSequence.value
          : this.localSequence,
      payloadHash: data.payloadHash.present
          ? data.payloadHash.value
          : this.payloadHash,
      recordedAtDevice: data.recordedAtDevice.present
          ? data.recordedAtDevice.value
          : this.recordedAtDevice,
      deviceTimezone: data.deviceTimezone.present
          ? data.deviceTimezone.value
          : this.deviceTimezone,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
      syncBatchId: data.syncBatchId.present
          ? data.syncBatchId.value
          : this.syncBatchId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxData(')
          ..write('id: $id, ')
          ..write('eventType: $eventType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('errorCode: $errorCode, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('archiveReason: $archiveReason, ')
          ..write('createdAt: $createdAt, ')
          ..write('sentAt: $sentAt, ')
          ..write('localSequence: $localSequence, ')
          ..write('payloadHash: $payloadHash, ')
          ..write('recordedAtDevice: $recordedAtDevice, ')
          ..write('deviceTimezone: $deviceTimezone, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('syncBatchId: $syncBatchId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    eventType,
    payloadJson,
    idempotencyKey,
    status,
    attempts,
    lastError,
    errorCode,
    archivedAt,
    archiveReason,
    createdAt,
    sentAt,
    localSequence,
    payloadHash,
    recordedAtDevice,
    deviceTimezone,
    schemaVersion,
    syncBatchId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxData &&
          other.id == this.id &&
          other.eventType == this.eventType &&
          other.payloadJson == this.payloadJson &&
          other.idempotencyKey == this.idempotencyKey &&
          other.status == this.status &&
          other.attempts == this.attempts &&
          other.lastError == this.lastError &&
          other.errorCode == this.errorCode &&
          other.archivedAt == this.archivedAt &&
          other.archiveReason == this.archiveReason &&
          other.createdAt == this.createdAt &&
          other.sentAt == this.sentAt &&
          other.localSequence == this.localSequence &&
          other.payloadHash == this.payloadHash &&
          other.recordedAtDevice == this.recordedAtDevice &&
          other.deviceTimezone == this.deviceTimezone &&
          other.schemaVersion == this.schemaVersion &&
          other.syncBatchId == this.syncBatchId);
}

class OutboxCompanion extends UpdateCompanion<OutboxData> {
  final Value<String> id;
  final Value<String> eventType;
  final Value<String> payloadJson;
  final Value<String> idempotencyKey;
  final Value<String> status;
  final Value<int> attempts;
  final Value<String?> lastError;
  final Value<String?> errorCode;
  final Value<DateTime?> archivedAt;
  final Value<String?> archiveReason;
  final Value<DateTime> createdAt;
  final Value<DateTime?> sentAt;
  final Value<int?> localSequence;
  final Value<String?> payloadHash;
  final Value<DateTime?> recordedAtDevice;
  final Value<String?> deviceTimezone;
  final Value<int> schemaVersion;
  final Value<String?> syncBatchId;
  final Value<int> rowid;
  const OutboxCompanion({
    this.id = const Value.absent(),
    this.eventType = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.archiveReason = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.sentAt = const Value.absent(),
    this.localSequence = const Value.absent(),
    this.payloadHash = const Value.absent(),
    this.recordedAtDevice = const Value.absent(),
    this.deviceTimezone = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.syncBatchId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxCompanion.insert({
    required String id,
    required String eventType,
    required String payloadJson,
    required String idempotencyKey,
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.archiveReason = const Value.absent(),
    required DateTime createdAt,
    this.sentAt = const Value.absent(),
    this.localSequence = const Value.absent(),
    this.payloadHash = const Value.absent(),
    this.recordedAtDevice = const Value.absent(),
    this.deviceTimezone = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.syncBatchId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       eventType = Value(eventType),
       payloadJson = Value(payloadJson),
       idempotencyKey = Value(idempotencyKey),
       createdAt = Value(createdAt);
  static Insertable<OutboxData> custom({
    Expression<String>? id,
    Expression<String>? eventType,
    Expression<String>? payloadJson,
    Expression<String>? idempotencyKey,
    Expression<String>? status,
    Expression<int>? attempts,
    Expression<String>? lastError,
    Expression<String>? errorCode,
    Expression<DateTime>? archivedAt,
    Expression<String>? archiveReason,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? sentAt,
    Expression<int>? localSequence,
    Expression<String>? payloadHash,
    Expression<DateTime>? recordedAtDevice,
    Expression<String>? deviceTimezone,
    Expression<int>? schemaVersion,
    Expression<String>? syncBatchId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eventType != null) 'event_type': eventType,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (status != null) 'status': status,
      if (attempts != null) 'attempts': attempts,
      if (lastError != null) 'last_error': lastError,
      if (errorCode != null) 'error_code': errorCode,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (archiveReason != null) 'archive_reason': archiveReason,
      if (createdAt != null) 'created_at': createdAt,
      if (sentAt != null) 'sent_at': sentAt,
      if (localSequence != null) 'local_sequence': localSequence,
      if (payloadHash != null) 'payload_hash': payloadHash,
      if (recordedAtDevice != null) 'recorded_at_device': recordedAtDevice,
      if (deviceTimezone != null) 'device_timezone': deviceTimezone,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (syncBatchId != null) 'sync_batch_id': syncBatchId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxCompanion copyWith({
    Value<String>? id,
    Value<String>? eventType,
    Value<String>? payloadJson,
    Value<String>? idempotencyKey,
    Value<String>? status,
    Value<int>? attempts,
    Value<String?>? lastError,
    Value<String?>? errorCode,
    Value<DateTime?>? archivedAt,
    Value<String?>? archiveReason,
    Value<DateTime>? createdAt,
    Value<DateTime?>? sentAt,
    Value<int?>? localSequence,
    Value<String?>? payloadHash,
    Value<DateTime?>? recordedAtDevice,
    Value<String?>? deviceTimezone,
    Value<int>? schemaVersion,
    Value<String?>? syncBatchId,
    Value<int>? rowid,
  }) {
    return OutboxCompanion(
      id: id ?? this.id,
      eventType: eventType ?? this.eventType,
      payloadJson: payloadJson ?? this.payloadJson,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      errorCode: errorCode ?? this.errorCode,
      archivedAt: archivedAt ?? this.archivedAt,
      archiveReason: archiveReason ?? this.archiveReason,
      createdAt: createdAt ?? this.createdAt,
      sentAt: sentAt ?? this.sentAt,
      localSequence: localSequence ?? this.localSequence,
      payloadHash: payloadHash ?? this.payloadHash,
      recordedAtDevice: recordedAtDevice ?? this.recordedAtDevice,
      deviceTimezone: deviceTimezone ?? this.deviceTimezone,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      syncBatchId: syncBatchId ?? this.syncBatchId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (errorCode.present) {
      map['error_code'] = Variable<String>(errorCode.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<DateTime>(archivedAt.value);
    }
    if (archiveReason.present) {
      map['archive_reason'] = Variable<String>(archiveReason.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (sentAt.present) {
      map['sent_at'] = Variable<DateTime>(sentAt.value);
    }
    if (localSequence.present) {
      map['local_sequence'] = Variable<int>(localSequence.value);
    }
    if (payloadHash.present) {
      map['payload_hash'] = Variable<String>(payloadHash.value);
    }
    if (recordedAtDevice.present) {
      map['recorded_at_device'] = Variable<DateTime>(recordedAtDevice.value);
    }
    if (deviceTimezone.present) {
      map['device_timezone'] = Variable<String>(deviceTimezone.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (syncBatchId.present) {
      map['sync_batch_id'] = Variable<String>(syncBatchId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('id: $id, ')
          ..write('eventType: $eventType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('errorCode: $errorCode, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('archiveReason: $archiveReason, ')
          ..write('createdAt: $createdAt, ')
          ..write('sentAt: $sentAt, ')
          ..write('localSequence: $localSequence, ')
          ..write('payloadHash: $payloadHash, ')
          ..write('recordedAtDevice: $recordedAtDevice, ')
          ..write('deviceTimezone: $deviceTimezone, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('syncBatchId: $syncBatchId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaAssetsTable extends MediaAssets
    with TableInfo<$MediaAssetsTable, MediaAsset> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaAssetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patrolEventIdMeta = const VerificationMeta(
    'patrolEventId',
  );
  @override
  late final GeneratedColumn<String> patrolEventId = GeneratedColumn<String>(
    'patrol_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _incidentIdMeta = const VerificationMeta(
    'incidentId',
  );
  @override
  late final GeneratedColumn<String> incidentId = GeneratedColumn<String>(
    'incident_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _patrolFindingIdMeta = const VerificationMeta(
    'patrolFindingId',
  );
  @override
  late final GeneratedColumn<String> patrolFindingId = GeneratedColumn<String>(
    'patrol_finding_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attachmentTypeMeta = const VerificationMeta(
    'attachmentType',
  );
  @override
  late final GeneratedColumn<String> attachmentType = GeneratedColumn<String>(
    'attachment_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileSizeMeta = const VerificationMeta(
    'fileSize',
  );
  @override
  late final GeneratedColumn<int> fileSize = GeneratedColumn<int>(
    'file_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _captionMeta = const VerificationMeta(
    'caption',
  );
  @override
  late final GeneratedColumn<String> caption = GeneratedColumn<String>(
    'caption',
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverMediaIdMeta = const VerificationMeta(
    'serverMediaId',
  );
  @override
  late final GeneratedColumn<String> serverMediaId = GeneratedColumn<String>(
    'server_media_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    patrolEventId,
    incidentId,
    patrolFindingId,
    attachmentType,
    filePath,
    sha256,
    fileSize,
    caption,
    createdAt,
    serverMediaId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_assets';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaAsset> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patrol_event_id')) {
      context.handle(
        _patrolEventIdMeta,
        patrolEventId.isAcceptableOrUnknown(
          data['patrol_event_id']!,
          _patrolEventIdMeta,
        ),
      );
    }
    if (data.containsKey('incident_id')) {
      context.handle(
        _incidentIdMeta,
        incidentId.isAcceptableOrUnknown(data['incident_id']!, _incidentIdMeta),
      );
    }
    if (data.containsKey('patrol_finding_id')) {
      context.handle(
        _patrolFindingIdMeta,
        patrolFindingId.isAcceptableOrUnknown(
          data['patrol_finding_id']!,
          _patrolFindingIdMeta,
        ),
      );
    }
    if (data.containsKey('attachment_type')) {
      context.handle(
        _attachmentTypeMeta,
        attachmentType.isAcceptableOrUnknown(
          data['attachment_type']!,
          _attachmentTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_attachmentTypeMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(
        _sha256Meta,
        sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta),
      );
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('file_size')) {
      context.handle(
        _fileSizeMeta,
        fileSize.isAcceptableOrUnknown(data['file_size']!, _fileSizeMeta),
      );
    } else if (isInserting) {
      context.missing(_fileSizeMeta);
    }
    if (data.containsKey('caption')) {
      context.handle(
        _captionMeta,
        caption.isAcceptableOrUnknown(data['caption']!, _captionMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('server_media_id')) {
      context.handle(
        _serverMediaIdMeta,
        serverMediaId.isAcceptableOrUnknown(
          data['server_media_id']!,
          _serverMediaIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MediaAsset map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaAsset(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      patrolEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patrol_event_id'],
      ),
      incidentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}incident_id'],
      ),
      patrolFindingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patrol_finding_id'],
      ),
      attachmentType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachment_type'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      )!,
      fileSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_size'],
      )!,
      caption: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}caption'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      serverMediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_media_id'],
      ),
    );
  }

  @override
  $MediaAssetsTable createAlias(String alias) {
    return $MediaAssetsTable(attachedDatabase, alias);
  }
}

class MediaAsset extends DataClass implements Insertable<MediaAsset> {
  final String id;
  final String? patrolEventId;
  final String? incidentId;
  final String? patrolFindingId;
  final String attachmentType;
  final String filePath;
  final String sha256;
  final int fileSize;
  final String? caption;
  final DateTime createdAt;
  final String? serverMediaId;
  const MediaAsset({
    required this.id,
    this.patrolEventId,
    this.incidentId,
    this.patrolFindingId,
    required this.attachmentType,
    required this.filePath,
    required this.sha256,
    required this.fileSize,
    this.caption,
    required this.createdAt,
    this.serverMediaId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || patrolEventId != null) {
      map['patrol_event_id'] = Variable<String>(patrolEventId);
    }
    if (!nullToAbsent || incidentId != null) {
      map['incident_id'] = Variable<String>(incidentId);
    }
    if (!nullToAbsent || patrolFindingId != null) {
      map['patrol_finding_id'] = Variable<String>(patrolFindingId);
    }
    map['attachment_type'] = Variable<String>(attachmentType);
    map['file_path'] = Variable<String>(filePath);
    map['sha256'] = Variable<String>(sha256);
    map['file_size'] = Variable<int>(fileSize);
    if (!nullToAbsent || caption != null) {
      map['caption'] = Variable<String>(caption);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || serverMediaId != null) {
      map['server_media_id'] = Variable<String>(serverMediaId);
    }
    return map;
  }

  MediaAssetsCompanion toCompanion(bool nullToAbsent) {
    return MediaAssetsCompanion(
      id: Value(id),
      patrolEventId: patrolEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(patrolEventId),
      incidentId: incidentId == null && nullToAbsent
          ? const Value.absent()
          : Value(incidentId),
      patrolFindingId: patrolFindingId == null && nullToAbsent
          ? const Value.absent()
          : Value(patrolFindingId),
      attachmentType: Value(attachmentType),
      filePath: Value(filePath),
      sha256: Value(sha256),
      fileSize: Value(fileSize),
      caption: caption == null && nullToAbsent
          ? const Value.absent()
          : Value(caption),
      createdAt: Value(createdAt),
      serverMediaId: serverMediaId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverMediaId),
    );
  }

  factory MediaAsset.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaAsset(
      id: serializer.fromJson<String>(json['id']),
      patrolEventId: serializer.fromJson<String?>(json['patrolEventId']),
      incidentId: serializer.fromJson<String?>(json['incidentId']),
      patrolFindingId: serializer.fromJson<String?>(json['patrolFindingId']),
      attachmentType: serializer.fromJson<String>(json['attachmentType']),
      filePath: serializer.fromJson<String>(json['filePath']),
      sha256: serializer.fromJson<String>(json['sha256']),
      fileSize: serializer.fromJson<int>(json['fileSize']),
      caption: serializer.fromJson<String?>(json['caption']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      serverMediaId: serializer.fromJson<String?>(json['serverMediaId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patrolEventId': serializer.toJson<String?>(patrolEventId),
      'incidentId': serializer.toJson<String?>(incidentId),
      'patrolFindingId': serializer.toJson<String?>(patrolFindingId),
      'attachmentType': serializer.toJson<String>(attachmentType),
      'filePath': serializer.toJson<String>(filePath),
      'sha256': serializer.toJson<String>(sha256),
      'fileSize': serializer.toJson<int>(fileSize),
      'caption': serializer.toJson<String?>(caption),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'serverMediaId': serializer.toJson<String?>(serverMediaId),
    };
  }

  MediaAsset copyWith({
    String? id,
    Value<String?> patrolEventId = const Value.absent(),
    Value<String?> incidentId = const Value.absent(),
    Value<String?> patrolFindingId = const Value.absent(),
    String? attachmentType,
    String? filePath,
    String? sha256,
    int? fileSize,
    Value<String?> caption = const Value.absent(),
    DateTime? createdAt,
    Value<String?> serverMediaId = const Value.absent(),
  }) => MediaAsset(
    id: id ?? this.id,
    patrolEventId: patrolEventId.present
        ? patrolEventId.value
        : this.patrolEventId,
    incidentId: incidentId.present ? incidentId.value : this.incidentId,
    patrolFindingId: patrolFindingId.present
        ? patrolFindingId.value
        : this.patrolFindingId,
    attachmentType: attachmentType ?? this.attachmentType,
    filePath: filePath ?? this.filePath,
    sha256: sha256 ?? this.sha256,
    fileSize: fileSize ?? this.fileSize,
    caption: caption.present ? caption.value : this.caption,
    createdAt: createdAt ?? this.createdAt,
    serverMediaId: serverMediaId.present
        ? serverMediaId.value
        : this.serverMediaId,
  );
  MediaAsset copyWithCompanion(MediaAssetsCompanion data) {
    return MediaAsset(
      id: data.id.present ? data.id.value : this.id,
      patrolEventId: data.patrolEventId.present
          ? data.patrolEventId.value
          : this.patrolEventId,
      incidentId: data.incidentId.present
          ? data.incidentId.value
          : this.incidentId,
      patrolFindingId: data.patrolFindingId.present
          ? data.patrolFindingId.value
          : this.patrolFindingId,
      attachmentType: data.attachmentType.present
          ? data.attachmentType.value
          : this.attachmentType,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      fileSize: data.fileSize.present ? data.fileSize.value : this.fileSize,
      caption: data.caption.present ? data.caption.value : this.caption,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      serverMediaId: data.serverMediaId.present
          ? data.serverMediaId.value
          : this.serverMediaId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaAsset(')
          ..write('id: $id, ')
          ..write('patrolEventId: $patrolEventId, ')
          ..write('incidentId: $incidentId, ')
          ..write('patrolFindingId: $patrolFindingId, ')
          ..write('attachmentType: $attachmentType, ')
          ..write('filePath: $filePath, ')
          ..write('sha256: $sha256, ')
          ..write('fileSize: $fileSize, ')
          ..write('caption: $caption, ')
          ..write('createdAt: $createdAt, ')
          ..write('serverMediaId: $serverMediaId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    patrolEventId,
    incidentId,
    patrolFindingId,
    attachmentType,
    filePath,
    sha256,
    fileSize,
    caption,
    createdAt,
    serverMediaId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaAsset &&
          other.id == this.id &&
          other.patrolEventId == this.patrolEventId &&
          other.incidentId == this.incidentId &&
          other.patrolFindingId == this.patrolFindingId &&
          other.attachmentType == this.attachmentType &&
          other.filePath == this.filePath &&
          other.sha256 == this.sha256 &&
          other.fileSize == this.fileSize &&
          other.caption == this.caption &&
          other.createdAt == this.createdAt &&
          other.serverMediaId == this.serverMediaId);
}

class MediaAssetsCompanion extends UpdateCompanion<MediaAsset> {
  final Value<String> id;
  final Value<String?> patrolEventId;
  final Value<String?> incidentId;
  final Value<String?> patrolFindingId;
  final Value<String> attachmentType;
  final Value<String> filePath;
  final Value<String> sha256;
  final Value<int> fileSize;
  final Value<String?> caption;
  final Value<DateTime> createdAt;
  final Value<String?> serverMediaId;
  final Value<int> rowid;
  const MediaAssetsCompanion({
    this.id = const Value.absent(),
    this.patrolEventId = const Value.absent(),
    this.incidentId = const Value.absent(),
    this.patrolFindingId = const Value.absent(),
    this.attachmentType = const Value.absent(),
    this.filePath = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.fileSize = const Value.absent(),
    this.caption = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.serverMediaId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaAssetsCompanion.insert({
    required String id,
    this.patrolEventId = const Value.absent(),
    this.incidentId = const Value.absent(),
    this.patrolFindingId = const Value.absent(),
    required String attachmentType,
    required String filePath,
    required String sha256,
    required int fileSize,
    this.caption = const Value.absent(),
    required DateTime createdAt,
    this.serverMediaId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       attachmentType = Value(attachmentType),
       filePath = Value(filePath),
       sha256 = Value(sha256),
       fileSize = Value(fileSize),
       createdAt = Value(createdAt);
  static Insertable<MediaAsset> custom({
    Expression<String>? id,
    Expression<String>? patrolEventId,
    Expression<String>? incidentId,
    Expression<String>? patrolFindingId,
    Expression<String>? attachmentType,
    Expression<String>? filePath,
    Expression<String>? sha256,
    Expression<int>? fileSize,
    Expression<String>? caption,
    Expression<DateTime>? createdAt,
    Expression<String>? serverMediaId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patrolEventId != null) 'patrol_event_id': patrolEventId,
      if (incidentId != null) 'incident_id': incidentId,
      if (patrolFindingId != null) 'patrol_finding_id': patrolFindingId,
      if (attachmentType != null) 'attachment_type': attachmentType,
      if (filePath != null) 'file_path': filePath,
      if (sha256 != null) 'sha256': sha256,
      if (fileSize != null) 'file_size': fileSize,
      if (caption != null) 'caption': caption,
      if (createdAt != null) 'created_at': createdAt,
      if (serverMediaId != null) 'server_media_id': serverMediaId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaAssetsCompanion copyWith({
    Value<String>? id,
    Value<String?>? patrolEventId,
    Value<String?>? incidentId,
    Value<String?>? patrolFindingId,
    Value<String>? attachmentType,
    Value<String>? filePath,
    Value<String>? sha256,
    Value<int>? fileSize,
    Value<String?>? caption,
    Value<DateTime>? createdAt,
    Value<String?>? serverMediaId,
    Value<int>? rowid,
  }) {
    return MediaAssetsCompanion(
      id: id ?? this.id,
      patrolEventId: patrolEventId ?? this.patrolEventId,
      incidentId: incidentId ?? this.incidentId,
      patrolFindingId: patrolFindingId ?? this.patrolFindingId,
      attachmentType: attachmentType ?? this.attachmentType,
      filePath: filePath ?? this.filePath,
      sha256: sha256 ?? this.sha256,
      fileSize: fileSize ?? this.fileSize,
      caption: caption ?? this.caption,
      createdAt: createdAt ?? this.createdAt,
      serverMediaId: serverMediaId ?? this.serverMediaId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patrolEventId.present) {
      map['patrol_event_id'] = Variable<String>(patrolEventId.value);
    }
    if (incidentId.present) {
      map['incident_id'] = Variable<String>(incidentId.value);
    }
    if (patrolFindingId.present) {
      map['patrol_finding_id'] = Variable<String>(patrolFindingId.value);
    }
    if (attachmentType.present) {
      map['attachment_type'] = Variable<String>(attachmentType.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (fileSize.present) {
      map['file_size'] = Variable<int>(fileSize.value);
    }
    if (caption.present) {
      map['caption'] = Variable<String>(caption.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (serverMediaId.present) {
      map['server_media_id'] = Variable<String>(serverMediaId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaAssetsCompanion(')
          ..write('id: $id, ')
          ..write('patrolEventId: $patrolEventId, ')
          ..write('incidentId: $incidentId, ')
          ..write('patrolFindingId: $patrolFindingId, ')
          ..write('attachmentType: $attachmentType, ')
          ..write('filePath: $filePath, ')
          ..write('sha256: $sha256, ')
          ..write('fileSize: $fileSize, ')
          ..write('caption: $caption, ')
          ..write('createdAt: $createdAt, ')
          ..write('serverMediaId: $serverMediaId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTable extends SyncState
    with TableInfo<$SyncStateTable, SyncStateData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueJsonMeta = const VerificationMeta(
    'valueJson',
  );
  @override
  late final GeneratedColumn<String> valueJson = GeneratedColumn<String>(
    'value_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, valueJson, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateData> instance, {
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
    if (data.containsKey('value_json')) {
      context.handle(
        _valueJsonMeta,
        valueJson.isAcceptableOrUnknown(data['value_json']!, _valueJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_valueJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncStateData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      valueJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SyncStateTable createAlias(String alias) {
    return $SyncStateTable(attachedDatabase, alias);
  }
}

class SyncStateData extends DataClass implements Insertable<SyncStateData> {
  final String key;
  final String valueJson;
  final DateTime updatedAt;
  const SyncStateData({
    required this.key,
    required this.valueJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value_json'] = Variable<String>(valueJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SyncStateCompanion toCompanion(bool nullToAbsent) {
    return SyncStateCompanion(
      key: Value(key),
      valueJson: Value(valueJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory SyncStateData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateData(
      key: serializer.fromJson<String>(json['key']),
      valueJson: serializer.fromJson<String>(json['valueJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'valueJson': serializer.toJson<String>(valueJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SyncStateData copyWith({
    String? key,
    String? valueJson,
    DateTime? updatedAt,
  }) => SyncStateData(
    key: key ?? this.key,
    valueJson: valueJson ?? this.valueJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SyncStateData copyWithCompanion(SyncStateCompanion data) {
    return SyncStateData(
      key: data.key.present ? data.key.value : this.key,
      valueJson: data.valueJson.present ? data.valueJson.value : this.valueJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateData(')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, valueJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateData &&
          other.key == this.key &&
          other.valueJson == this.valueJson &&
          other.updatedAt == this.updatedAt);
}

class SyncStateCompanion extends UpdateCompanion<SyncStateData> {
  final Value<String> key;
  final Value<String> valueJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SyncStateCompanion({
    this.key = const Value.absent(),
    this.valueJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateCompanion.insert({
    required String key,
    required String valueJson,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       valueJson = Value(valueJson),
       updatedAt = Value(updatedAt);
  static Insertable<SyncStateData> custom({
    Expression<String>? key,
    Expression<String>? valueJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (valueJson != null) 'value_json': valueJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateCompanion copyWith({
    Value<String>? key,
    Value<String>? valueJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SyncStateCompanion(
      key: key ?? this.key,
      valueJson: valueJson ?? this.valueJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (valueJson.present) {
      map['value_json'] = Variable<String>(valueJson.value);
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
    return (StringBuffer('SyncStateCompanion(')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxUploadsTable extends OutboxUploads
    with TableInfo<$OutboxUploadsTable, OutboxUpload> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxUploadsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outboxIdMeta = const VerificationMeta(
    'outboxId',
  );
  @override
  late final GeneratedColumn<String> outboxId = GeneratedColumn<String>(
    'outbox_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mediaAssetIdMeta = const VerificationMeta(
    'mediaAssetId',
  );
  @override
  late final GeneratedColumn<String> mediaAssetId = GeneratedColumn<String>(
    'media_asset_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uploadSessionIdMeta = const VerificationMeta(
    'uploadSessionId',
  );
  @override
  late final GeneratedColumn<String> uploadSessionId = GeneratedColumn<String>(
    'upload_session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _serverMediaIdMeta = const VerificationMeta(
    'serverMediaId',
  );
  @override
  late final GeneratedColumn<String> serverMediaId = GeneratedColumn<String>(
    'server_media_id',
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uploadedAtMeta = const VerificationMeta(
    'uploadedAt',
  );
  @override
  late final GeneratedColumn<DateTime> uploadedAt = GeneratedColumn<DateTime>(
    'uploaded_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextAttemptAt =
      GeneratedColumn<DateTime>(
        'next_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    outboxId,
    mediaAssetId,
    uploadSessionId,
    status,
    attempts,
    lastError,
    serverMediaId,
    createdAt,
    uploadedAt,
    nextAttemptAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_uploads';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxUpload> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('outbox_id')) {
      context.handle(
        _outboxIdMeta,
        outboxId.isAcceptableOrUnknown(data['outbox_id']!, _outboxIdMeta),
      );
    } else if (isInserting) {
      context.missing(_outboxIdMeta);
    }
    if (data.containsKey('media_asset_id')) {
      context.handle(
        _mediaAssetIdMeta,
        mediaAssetId.isAcceptableOrUnknown(
          data['media_asset_id']!,
          _mediaAssetIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mediaAssetIdMeta);
    }
    if (data.containsKey('upload_session_id')) {
      context.handle(
        _uploadSessionIdMeta,
        uploadSessionId.isAcceptableOrUnknown(
          data['upload_session_id']!,
          _uploadSessionIdMeta,
        ),
      );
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
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('server_media_id')) {
      context.handle(
        _serverMediaIdMeta,
        serverMediaId.isAcceptableOrUnknown(
          data['server_media_id']!,
          _serverMediaIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('uploaded_at')) {
      context.handle(
        _uploadedAtMeta,
        uploadedAt.isAcceptableOrUnknown(data['uploaded_at']!, _uploadedAtMeta),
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
  OutboxUpload map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxUpload(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      outboxId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outbox_id'],
      )!,
      mediaAssetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_asset_id'],
      )!,
      uploadSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}upload_session_id'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      serverMediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_media_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      uploadedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}uploaded_at'],
      ),
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_attempt_at'],
      ),
    );
  }

  @override
  $OutboxUploadsTable createAlias(String alias) {
    return $OutboxUploadsTable(attachedDatabase, alias);
  }
}

class OutboxUpload extends DataClass implements Insertable<OutboxUpload> {
  final String id;
  final String outboxId;
  final String mediaAssetId;
  final String? uploadSessionId;
  final String status;
  final int attempts;
  final String? lastError;
  final String? serverMediaId;
  final DateTime createdAt;
  final DateTime? uploadedAt;
  final DateTime? nextAttemptAt;
  const OutboxUpload({
    required this.id,
    required this.outboxId,
    required this.mediaAssetId,
    this.uploadSessionId,
    required this.status,
    required this.attempts,
    this.lastError,
    this.serverMediaId,
    required this.createdAt,
    this.uploadedAt,
    this.nextAttemptAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['outbox_id'] = Variable<String>(outboxId);
    map['media_asset_id'] = Variable<String>(mediaAssetId);
    if (!nullToAbsent || uploadSessionId != null) {
      map['upload_session_id'] = Variable<String>(uploadSessionId);
    }
    map['status'] = Variable<String>(status);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || serverMediaId != null) {
      map['server_media_id'] = Variable<String>(serverMediaId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || uploadedAt != null) {
      map['uploaded_at'] = Variable<DateTime>(uploadedAt);
    }
    if (!nullToAbsent || nextAttemptAt != null) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt);
    }
    return map;
  }

  OutboxUploadsCompanion toCompanion(bool nullToAbsent) {
    return OutboxUploadsCompanion(
      id: Value(id),
      outboxId: Value(outboxId),
      mediaAssetId: Value(mediaAssetId),
      uploadSessionId: uploadSessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadSessionId),
      status: Value(status),
      attempts: Value(attempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      serverMediaId: serverMediaId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverMediaId),
      createdAt: Value(createdAt),
      uploadedAt: uploadedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadedAt),
      nextAttemptAt: nextAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextAttemptAt),
    );
  }

  factory OutboxUpload.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxUpload(
      id: serializer.fromJson<String>(json['id']),
      outboxId: serializer.fromJson<String>(json['outboxId']),
      mediaAssetId: serializer.fromJson<String>(json['mediaAssetId']),
      uploadSessionId: serializer.fromJson<String?>(json['uploadSessionId']),
      status: serializer.fromJson<String>(json['status']),
      attempts: serializer.fromJson<int>(json['attempts']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      serverMediaId: serializer.fromJson<String?>(json['serverMediaId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      uploadedAt: serializer.fromJson<DateTime?>(json['uploadedAt']),
      nextAttemptAt: serializer.fromJson<DateTime?>(json['nextAttemptAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'outboxId': serializer.toJson<String>(outboxId),
      'mediaAssetId': serializer.toJson<String>(mediaAssetId),
      'uploadSessionId': serializer.toJson<String?>(uploadSessionId),
      'status': serializer.toJson<String>(status),
      'attempts': serializer.toJson<int>(attempts),
      'lastError': serializer.toJson<String?>(lastError),
      'serverMediaId': serializer.toJson<String?>(serverMediaId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'uploadedAt': serializer.toJson<DateTime?>(uploadedAt),
      'nextAttemptAt': serializer.toJson<DateTime?>(nextAttemptAt),
    };
  }

  OutboxUpload copyWith({
    String? id,
    String? outboxId,
    String? mediaAssetId,
    Value<String?> uploadSessionId = const Value.absent(),
    String? status,
    int? attempts,
    Value<String?> lastError = const Value.absent(),
    Value<String?> serverMediaId = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> uploadedAt = const Value.absent(),
    Value<DateTime?> nextAttemptAt = const Value.absent(),
  }) => OutboxUpload(
    id: id ?? this.id,
    outboxId: outboxId ?? this.outboxId,
    mediaAssetId: mediaAssetId ?? this.mediaAssetId,
    uploadSessionId: uploadSessionId.present
        ? uploadSessionId.value
        : this.uploadSessionId,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    lastError: lastError.present ? lastError.value : this.lastError,
    serverMediaId: serverMediaId.present
        ? serverMediaId.value
        : this.serverMediaId,
    createdAt: createdAt ?? this.createdAt,
    uploadedAt: uploadedAt.present ? uploadedAt.value : this.uploadedAt,
    nextAttemptAt: nextAttemptAt.present
        ? nextAttemptAt.value
        : this.nextAttemptAt,
  );
  OutboxUpload copyWithCompanion(OutboxUploadsCompanion data) {
    return OutboxUpload(
      id: data.id.present ? data.id.value : this.id,
      outboxId: data.outboxId.present ? data.outboxId.value : this.outboxId,
      mediaAssetId: data.mediaAssetId.present
          ? data.mediaAssetId.value
          : this.mediaAssetId,
      uploadSessionId: data.uploadSessionId.present
          ? data.uploadSessionId.value
          : this.uploadSessionId,
      status: data.status.present ? data.status.value : this.status,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      serverMediaId: data.serverMediaId.present
          ? data.serverMediaId.value
          : this.serverMediaId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      uploadedAt: data.uploadedAt.present
          ? data.uploadedAt.value
          : this.uploadedAt,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxUpload(')
          ..write('id: $id, ')
          ..write('outboxId: $outboxId, ')
          ..write('mediaAssetId: $mediaAssetId, ')
          ..write('uploadSessionId: $uploadSessionId, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('serverMediaId: $serverMediaId, ')
          ..write('createdAt: $createdAt, ')
          ..write('uploadedAt: $uploadedAt, ')
          ..write('nextAttemptAt: $nextAttemptAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    outboxId,
    mediaAssetId,
    uploadSessionId,
    status,
    attempts,
    lastError,
    serverMediaId,
    createdAt,
    uploadedAt,
    nextAttemptAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxUpload &&
          other.id == this.id &&
          other.outboxId == this.outboxId &&
          other.mediaAssetId == this.mediaAssetId &&
          other.uploadSessionId == this.uploadSessionId &&
          other.status == this.status &&
          other.attempts == this.attempts &&
          other.lastError == this.lastError &&
          other.serverMediaId == this.serverMediaId &&
          other.createdAt == this.createdAt &&
          other.uploadedAt == this.uploadedAt &&
          other.nextAttemptAt == this.nextAttemptAt);
}

class OutboxUploadsCompanion extends UpdateCompanion<OutboxUpload> {
  final Value<String> id;
  final Value<String> outboxId;
  final Value<String> mediaAssetId;
  final Value<String?> uploadSessionId;
  final Value<String> status;
  final Value<int> attempts;
  final Value<String?> lastError;
  final Value<String?> serverMediaId;
  final Value<DateTime> createdAt;
  final Value<DateTime?> uploadedAt;
  final Value<DateTime?> nextAttemptAt;
  final Value<int> rowid;
  const OutboxUploadsCompanion({
    this.id = const Value.absent(),
    this.outboxId = const Value.absent(),
    this.mediaAssetId = const Value.absent(),
    this.uploadSessionId = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.serverMediaId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.uploadedAt = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxUploadsCompanion.insert({
    required String id,
    required String outboxId,
    required String mediaAssetId,
    this.uploadSessionId = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.serverMediaId = const Value.absent(),
    required DateTime createdAt,
    this.uploadedAt = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       outboxId = Value(outboxId),
       mediaAssetId = Value(mediaAssetId),
       createdAt = Value(createdAt);
  static Insertable<OutboxUpload> custom({
    Expression<String>? id,
    Expression<String>? outboxId,
    Expression<String>? mediaAssetId,
    Expression<String>? uploadSessionId,
    Expression<String>? status,
    Expression<int>? attempts,
    Expression<String>? lastError,
    Expression<String>? serverMediaId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? uploadedAt,
    Expression<DateTime>? nextAttemptAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (outboxId != null) 'outbox_id': outboxId,
      if (mediaAssetId != null) 'media_asset_id': mediaAssetId,
      if (uploadSessionId != null) 'upload_session_id': uploadSessionId,
      if (status != null) 'status': status,
      if (attempts != null) 'attempts': attempts,
      if (lastError != null) 'last_error': lastError,
      if (serverMediaId != null) 'server_media_id': serverMediaId,
      if (createdAt != null) 'created_at': createdAt,
      if (uploadedAt != null) 'uploaded_at': uploadedAt,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxUploadsCompanion copyWith({
    Value<String>? id,
    Value<String>? outboxId,
    Value<String>? mediaAssetId,
    Value<String?>? uploadSessionId,
    Value<String>? status,
    Value<int>? attempts,
    Value<String?>? lastError,
    Value<String?>? serverMediaId,
    Value<DateTime>? createdAt,
    Value<DateTime?>? uploadedAt,
    Value<DateTime?>? nextAttemptAt,
    Value<int>? rowid,
  }) {
    return OutboxUploadsCompanion(
      id: id ?? this.id,
      outboxId: outboxId ?? this.outboxId,
      mediaAssetId: mediaAssetId ?? this.mediaAssetId,
      uploadSessionId: uploadSessionId ?? this.uploadSessionId,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      serverMediaId: serverMediaId ?? this.serverMediaId,
      createdAt: createdAt ?? this.createdAt,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (outboxId.present) {
      map['outbox_id'] = Variable<String>(outboxId.value);
    }
    if (mediaAssetId.present) {
      map['media_asset_id'] = Variable<String>(mediaAssetId.value);
    }
    if (uploadSessionId.present) {
      map['upload_session_id'] = Variable<String>(uploadSessionId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (serverMediaId.present) {
      map['server_media_id'] = Variable<String>(serverMediaId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (uploadedAt.present) {
      map['uploaded_at'] = Variable<DateTime>(uploadedAt.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxUploadsCompanion(')
          ..write('id: $id, ')
          ..write('outboxId: $outboxId, ')
          ..write('mediaAssetId: $mediaAssetId, ')
          ..write('uploadSessionId: $uploadSessionId, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('serverMediaId: $serverMediaId, ')
          ..write('createdAt: $createdAt, ')
          ..write('uploadedAt: $uploadedAt, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QrSigningKeysTable extends QrSigningKeys
    with TableInfo<$QrSigningKeysTable, QrSigningKey> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QrSigningKeysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _publicKeyPemMeta = const VerificationMeta(
    'publicKeyPem',
  );
  @override
  late final GeneratedColumn<String> publicKeyPem = GeneratedColumn<String>(
    'public_key_pem',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _publicKeyRawMeta = const VerificationMeta(
    'publicKeyRaw',
  );
  @override
  late final GeneratedColumn<String> publicKeyRaw = GeneratedColumn<String>(
    'public_key_raw',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _algorithmMeta = const VerificationMeta(
    'algorithm',
  );
  @override
  late final GeneratedColumn<String> algorithm = GeneratedColumn<String>(
    'algorithm',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Ed25519'),
  );
  static const VerificationMeta _notAfterMeta = const VerificationMeta(
    'notAfter',
  );
  @override
  late final GeneratedColumn<DateTime> notAfter = GeneratedColumn<DateTime>(
    'not_after',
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
    requiredDuringInsert: true,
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
    publicKeyPem,
    publicKeyRaw,
    algorithm,
    notAfter,
    createdAt,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'qr_signing_keys';
  @override
  VerificationContext validateIntegrity(
    Insertable<QrSigningKey> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('public_key_pem')) {
      context.handle(
        _publicKeyPemMeta,
        publicKeyPem.isAcceptableOrUnknown(
          data['public_key_pem']!,
          _publicKeyPemMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_publicKeyPemMeta);
    }
    if (data.containsKey('public_key_raw')) {
      context.handle(
        _publicKeyRawMeta,
        publicKeyRaw.isAcceptableOrUnknown(
          data['public_key_raw']!,
          _publicKeyRawMeta,
        ),
      );
    }
    if (data.containsKey('algorithm')) {
      context.handle(
        _algorithmMeta,
        algorithm.isAcceptableOrUnknown(data['algorithm']!, _algorithmMeta),
      );
    }
    if (data.containsKey('not_after')) {
      context.handle(
        _notAfterMeta,
        notAfter.isAcceptableOrUnknown(data['not_after']!, _notAfterMeta),
      );
    } else if (isInserting) {
      context.missing(_notAfterMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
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
  QrSigningKey map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QrSigningKey(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      publicKeyPem: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}public_key_pem'],
      )!,
      publicKeyRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}public_key_raw'],
      ),
      algorithm: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}algorithm'],
      )!,
      notAfter: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}not_after'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $QrSigningKeysTable createAlias(String alias) {
    return $QrSigningKeysTable(attachedDatabase, alias);
  }
}

class QrSigningKey extends DataClass implements Insertable<QrSigningKey> {
  final String id;
  final String publicKeyPem;
  final String? publicKeyRaw;
  final String algorithm;
  final DateTime notAfter;
  final DateTime createdAt;
  final bool isActive;
  const QrSigningKey({
    required this.id,
    required this.publicKeyPem,
    this.publicKeyRaw,
    required this.algorithm,
    required this.notAfter,
    required this.createdAt,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['public_key_pem'] = Variable<String>(publicKeyPem);
    if (!nullToAbsent || publicKeyRaw != null) {
      map['public_key_raw'] = Variable<String>(publicKeyRaw);
    }
    map['algorithm'] = Variable<String>(algorithm);
    map['not_after'] = Variable<DateTime>(notAfter);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  QrSigningKeysCompanion toCompanion(bool nullToAbsent) {
    return QrSigningKeysCompanion(
      id: Value(id),
      publicKeyPem: Value(publicKeyPem),
      publicKeyRaw: publicKeyRaw == null && nullToAbsent
          ? const Value.absent()
          : Value(publicKeyRaw),
      algorithm: Value(algorithm),
      notAfter: Value(notAfter),
      createdAt: Value(createdAt),
      isActive: Value(isActive),
    );
  }

  factory QrSigningKey.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QrSigningKey(
      id: serializer.fromJson<String>(json['id']),
      publicKeyPem: serializer.fromJson<String>(json['publicKeyPem']),
      publicKeyRaw: serializer.fromJson<String?>(json['publicKeyRaw']),
      algorithm: serializer.fromJson<String>(json['algorithm']),
      notAfter: serializer.fromJson<DateTime>(json['notAfter']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'publicKeyPem': serializer.toJson<String>(publicKeyPem),
      'publicKeyRaw': serializer.toJson<String?>(publicKeyRaw),
      'algorithm': serializer.toJson<String>(algorithm),
      'notAfter': serializer.toJson<DateTime>(notAfter),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  QrSigningKey copyWith({
    String? id,
    String? publicKeyPem,
    Value<String?> publicKeyRaw = const Value.absent(),
    String? algorithm,
    DateTime? notAfter,
    DateTime? createdAt,
    bool? isActive,
  }) => QrSigningKey(
    id: id ?? this.id,
    publicKeyPem: publicKeyPem ?? this.publicKeyPem,
    publicKeyRaw: publicKeyRaw.present ? publicKeyRaw.value : this.publicKeyRaw,
    algorithm: algorithm ?? this.algorithm,
    notAfter: notAfter ?? this.notAfter,
    createdAt: createdAt ?? this.createdAt,
    isActive: isActive ?? this.isActive,
  );
  QrSigningKey copyWithCompanion(QrSigningKeysCompanion data) {
    return QrSigningKey(
      id: data.id.present ? data.id.value : this.id,
      publicKeyPem: data.publicKeyPem.present
          ? data.publicKeyPem.value
          : this.publicKeyPem,
      publicKeyRaw: data.publicKeyRaw.present
          ? data.publicKeyRaw.value
          : this.publicKeyRaw,
      algorithm: data.algorithm.present ? data.algorithm.value : this.algorithm,
      notAfter: data.notAfter.present ? data.notAfter.value : this.notAfter,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QrSigningKey(')
          ..write('id: $id, ')
          ..write('publicKeyPem: $publicKeyPem, ')
          ..write('publicKeyRaw: $publicKeyRaw, ')
          ..write('algorithm: $algorithm, ')
          ..write('notAfter: $notAfter, ')
          ..write('createdAt: $createdAt, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    publicKeyPem,
    publicKeyRaw,
    algorithm,
    notAfter,
    createdAt,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QrSigningKey &&
          other.id == this.id &&
          other.publicKeyPem == this.publicKeyPem &&
          other.publicKeyRaw == this.publicKeyRaw &&
          other.algorithm == this.algorithm &&
          other.notAfter == this.notAfter &&
          other.createdAt == this.createdAt &&
          other.isActive == this.isActive);
}

class QrSigningKeysCompanion extends UpdateCompanion<QrSigningKey> {
  final Value<String> id;
  final Value<String> publicKeyPem;
  final Value<String?> publicKeyRaw;
  final Value<String> algorithm;
  final Value<DateTime> notAfter;
  final Value<DateTime> createdAt;
  final Value<bool> isActive;
  final Value<int> rowid;
  const QrSigningKeysCompanion({
    this.id = const Value.absent(),
    this.publicKeyPem = const Value.absent(),
    this.publicKeyRaw = const Value.absent(),
    this.algorithm = const Value.absent(),
    this.notAfter = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QrSigningKeysCompanion.insert({
    required String id,
    required String publicKeyPem,
    this.publicKeyRaw = const Value.absent(),
    this.algorithm = const Value.absent(),
    required DateTime notAfter,
    required DateTime createdAt,
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       publicKeyPem = Value(publicKeyPem),
       notAfter = Value(notAfter),
       createdAt = Value(createdAt);
  static Insertable<QrSigningKey> custom({
    Expression<String>? id,
    Expression<String>? publicKeyPem,
    Expression<String>? publicKeyRaw,
    Expression<String>? algorithm,
    Expression<DateTime>? notAfter,
    Expression<DateTime>? createdAt,
    Expression<bool>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (publicKeyPem != null) 'public_key_pem': publicKeyPem,
      if (publicKeyRaw != null) 'public_key_raw': publicKeyRaw,
      if (algorithm != null) 'algorithm': algorithm,
      if (notAfter != null) 'not_after': notAfter,
      if (createdAt != null) 'created_at': createdAt,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QrSigningKeysCompanion copyWith({
    Value<String>? id,
    Value<String>? publicKeyPem,
    Value<String?>? publicKeyRaw,
    Value<String>? algorithm,
    Value<DateTime>? notAfter,
    Value<DateTime>? createdAt,
    Value<bool>? isActive,
    Value<int>? rowid,
  }) {
    return QrSigningKeysCompanion(
      id: id ?? this.id,
      publicKeyPem: publicKeyPem ?? this.publicKeyPem,
      publicKeyRaw: publicKeyRaw ?? this.publicKeyRaw,
      algorithm: algorithm ?? this.algorithm,
      notAfter: notAfter ?? this.notAfter,
      createdAt: createdAt ?? this.createdAt,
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
    if (publicKeyPem.present) {
      map['public_key_pem'] = Variable<String>(publicKeyPem.value);
    }
    if (publicKeyRaw.present) {
      map['public_key_raw'] = Variable<String>(publicKeyRaw.value);
    }
    if (algorithm.present) {
      map['algorithm'] = Variable<String>(algorithm.value);
    }
    if (notAfter.present) {
      map['not_after'] = Variable<DateTime>(notAfter.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('QrSigningKeysCompanion(')
          ..write('id: $id, ')
          ..write('publicKeyPem: $publicKeyPem, ')
          ..write('publicKeyRaw: $publicKeyRaw, ')
          ..write('algorithm: $algorithm, ')
          ..write('notAfter: $notAfter, ')
          ..write('createdAt: $createdAt, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CheckpointQrCodesTable extends CheckpointQrCodes
    with TableInfo<$CheckpointQrCodesTable, CheckpointQrCode> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckpointQrCodesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checkpointIdMeta = const VerificationMeta(
    'checkpointId',
  );
  @override
  late final GeneratedColumn<String> checkpointId = GeneratedColumn<String>(
    'checkpoint_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyIdMeta = const VerificationMeta('keyId');
  @override
  late final GeneratedColumn<String> keyId = GeneratedColumn<String>(
    'key_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _signatureMeta = const VerificationMeta(
    'signature',
  );
  @override
  late final GeneratedColumn<String> signature = GeneratedColumn<String>(
    'signature',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notAfterMeta = const VerificationMeta(
    'notAfter',
  );
  @override
  late final GeneratedColumn<DateTime> notAfter = GeneratedColumn<DateTime>(
    'not_after',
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    checkpointId,
    keyId,
    payload,
    signature,
    version,
    notAfter,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checkpoint_qr_codes';
  @override
  VerificationContext validateIntegrity(
    Insertable<CheckpointQrCode> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('checkpoint_id')) {
      context.handle(
        _checkpointIdMeta,
        checkpointId.isAcceptableOrUnknown(
          data['checkpoint_id']!,
          _checkpointIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_checkpointIdMeta);
    }
    if (data.containsKey('key_id')) {
      context.handle(
        _keyIdMeta,
        keyId.isAcceptableOrUnknown(data['key_id']!, _keyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_keyIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('signature')) {
      context.handle(
        _signatureMeta,
        signature.isAcceptableOrUnknown(data['signature']!, _signatureMeta),
      );
    } else if (isInserting) {
      context.missing(_signatureMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('not_after')) {
      context.handle(
        _notAfterMeta,
        notAfter.isAcceptableOrUnknown(data['not_after']!, _notAfterMeta),
      );
    } else if (isInserting) {
      context.missing(_notAfterMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CheckpointQrCode map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CheckpointQrCode(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      checkpointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checkpoint_id'],
      )!,
      keyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      signature: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}signature'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      notAfter: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}not_after'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CheckpointQrCodesTable createAlias(String alias) {
    return $CheckpointQrCodesTable(attachedDatabase, alias);
  }
}

class CheckpointQrCode extends DataClass
    implements Insertable<CheckpointQrCode> {
  final String id;
  final String checkpointId;
  final String keyId;
  final String payload;
  final String signature;
  final int version;
  final DateTime notAfter;
  final DateTime createdAt;
  const CheckpointQrCode({
    required this.id,
    required this.checkpointId,
    required this.keyId,
    required this.payload,
    required this.signature,
    required this.version,
    required this.notAfter,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['checkpoint_id'] = Variable<String>(checkpointId);
    map['key_id'] = Variable<String>(keyId);
    map['payload'] = Variable<String>(payload);
    map['signature'] = Variable<String>(signature);
    map['version'] = Variable<int>(version);
    map['not_after'] = Variable<DateTime>(notAfter);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CheckpointQrCodesCompanion toCompanion(bool nullToAbsent) {
    return CheckpointQrCodesCompanion(
      id: Value(id),
      checkpointId: Value(checkpointId),
      keyId: Value(keyId),
      payload: Value(payload),
      signature: Value(signature),
      version: Value(version),
      notAfter: Value(notAfter),
      createdAt: Value(createdAt),
    );
  }

  factory CheckpointQrCode.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CheckpointQrCode(
      id: serializer.fromJson<String>(json['id']),
      checkpointId: serializer.fromJson<String>(json['checkpointId']),
      keyId: serializer.fromJson<String>(json['keyId']),
      payload: serializer.fromJson<String>(json['payload']),
      signature: serializer.fromJson<String>(json['signature']),
      version: serializer.fromJson<int>(json['version']),
      notAfter: serializer.fromJson<DateTime>(json['notAfter']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'checkpointId': serializer.toJson<String>(checkpointId),
      'keyId': serializer.toJson<String>(keyId),
      'payload': serializer.toJson<String>(payload),
      'signature': serializer.toJson<String>(signature),
      'version': serializer.toJson<int>(version),
      'notAfter': serializer.toJson<DateTime>(notAfter),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CheckpointQrCode copyWith({
    String? id,
    String? checkpointId,
    String? keyId,
    String? payload,
    String? signature,
    int? version,
    DateTime? notAfter,
    DateTime? createdAt,
  }) => CheckpointQrCode(
    id: id ?? this.id,
    checkpointId: checkpointId ?? this.checkpointId,
    keyId: keyId ?? this.keyId,
    payload: payload ?? this.payload,
    signature: signature ?? this.signature,
    version: version ?? this.version,
    notAfter: notAfter ?? this.notAfter,
    createdAt: createdAt ?? this.createdAt,
  );
  CheckpointQrCode copyWithCompanion(CheckpointQrCodesCompanion data) {
    return CheckpointQrCode(
      id: data.id.present ? data.id.value : this.id,
      checkpointId: data.checkpointId.present
          ? data.checkpointId.value
          : this.checkpointId,
      keyId: data.keyId.present ? data.keyId.value : this.keyId,
      payload: data.payload.present ? data.payload.value : this.payload,
      signature: data.signature.present ? data.signature.value : this.signature,
      version: data.version.present ? data.version.value : this.version,
      notAfter: data.notAfter.present ? data.notAfter.value : this.notAfter,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CheckpointQrCode(')
          ..write('id: $id, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('keyId: $keyId, ')
          ..write('payload: $payload, ')
          ..write('signature: $signature, ')
          ..write('version: $version, ')
          ..write('notAfter: $notAfter, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    checkpointId,
    keyId,
    payload,
    signature,
    version,
    notAfter,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CheckpointQrCode &&
          other.id == this.id &&
          other.checkpointId == this.checkpointId &&
          other.keyId == this.keyId &&
          other.payload == this.payload &&
          other.signature == this.signature &&
          other.version == this.version &&
          other.notAfter == this.notAfter &&
          other.createdAt == this.createdAt);
}

class CheckpointQrCodesCompanion extends UpdateCompanion<CheckpointQrCode> {
  final Value<String> id;
  final Value<String> checkpointId;
  final Value<String> keyId;
  final Value<String> payload;
  final Value<String> signature;
  final Value<int> version;
  final Value<DateTime> notAfter;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const CheckpointQrCodesCompanion({
    this.id = const Value.absent(),
    this.checkpointId = const Value.absent(),
    this.keyId = const Value.absent(),
    this.payload = const Value.absent(),
    this.signature = const Value.absent(),
    this.version = const Value.absent(),
    this.notAfter = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CheckpointQrCodesCompanion.insert({
    required String id,
    required String checkpointId,
    required String keyId,
    required String payload,
    required String signature,
    required int version,
    required DateTime notAfter,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       checkpointId = Value(checkpointId),
       keyId = Value(keyId),
       payload = Value(payload),
       signature = Value(signature),
       version = Value(version),
       notAfter = Value(notAfter),
       createdAt = Value(createdAt);
  static Insertable<CheckpointQrCode> custom({
    Expression<String>? id,
    Expression<String>? checkpointId,
    Expression<String>? keyId,
    Expression<String>? payload,
    Expression<String>? signature,
    Expression<int>? version,
    Expression<DateTime>? notAfter,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (checkpointId != null) 'checkpoint_id': checkpointId,
      if (keyId != null) 'key_id': keyId,
      if (payload != null) 'payload': payload,
      if (signature != null) 'signature': signature,
      if (version != null) 'version': version,
      if (notAfter != null) 'not_after': notAfter,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CheckpointQrCodesCompanion copyWith({
    Value<String>? id,
    Value<String>? checkpointId,
    Value<String>? keyId,
    Value<String>? payload,
    Value<String>? signature,
    Value<int>? version,
    Value<DateTime>? notAfter,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return CheckpointQrCodesCompanion(
      id: id ?? this.id,
      checkpointId: checkpointId ?? this.checkpointId,
      keyId: keyId ?? this.keyId,
      payload: payload ?? this.payload,
      signature: signature ?? this.signature,
      version: version ?? this.version,
      notAfter: notAfter ?? this.notAfter,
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
    if (checkpointId.present) {
      map['checkpoint_id'] = Variable<String>(checkpointId.value);
    }
    if (keyId.present) {
      map['key_id'] = Variable<String>(keyId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (signature.present) {
      map['signature'] = Variable<String>(signature.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (notAfter.present) {
      map['not_after'] = Variable<DateTime>(notAfter.value);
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
    return (StringBuffer('CheckpointQrCodesCompanion(')
          ..write('id: $id, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('keyId: $keyId, ')
          ..write('payload: $payload, ')
          ..write('signature: $signature, ')
          ..write('version: $version, ')
          ..write('notAfter: $notAfter, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CheckpointChecklistItemsTable extends CheckpointChecklistItems
    with TableInfo<$CheckpointChecklistItemsTable, CheckpointChecklistItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckpointChecklistItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checkpointIdMeta = const VerificationMeta(
    'checkpointId',
  );
  @override
  late final GeneratedColumn<String> checkpointId = GeneratedColumn<String>(
    'checkpoint_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemKeyMeta = const VerificationMeta(
    'itemKey',
  );
  @override
  late final GeneratedColumn<String> itemKey = GeneratedColumn<String>(
    'item_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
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
  static const VerificationMeta _isRequiredMeta = const VerificationMeta(
    'isRequired',
  );
  @override
  late final GeneratedColumn<bool> isRequired = GeneratedColumn<bool>(
    'is_required',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_required" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
    checkpointId,
    itemKey,
    label,
    description,
    isRequired,
    sortOrder,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checkpoint_checklist_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<CheckpointChecklistItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('checkpoint_id')) {
      context.handle(
        _checkpointIdMeta,
        checkpointId.isAcceptableOrUnknown(
          data['checkpoint_id']!,
          _checkpointIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_checkpointIdMeta);
    }
    if (data.containsKey('item_key')) {
      context.handle(
        _itemKeyMeta,
        itemKey.isAcceptableOrUnknown(data['item_key']!, _itemKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_itemKeyMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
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
    if (data.containsKey('is_required')) {
      context.handle(
        _isRequiredMeta,
        isRequired.isAcceptableOrUnknown(data['is_required']!, _isRequiredMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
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
  CheckpointChecklistItem map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CheckpointChecklistItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      checkpointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checkpoint_id'],
      )!,
      itemKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_key'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      isRequired: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_required'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $CheckpointChecklistItemsTable createAlias(String alias) {
    return $CheckpointChecklistItemsTable(attachedDatabase, alias);
  }
}

class CheckpointChecklistItem extends DataClass
    implements Insertable<CheckpointChecklistItem> {
  final String id;
  final String checkpointId;
  final String itemKey;
  final String label;
  final String? description;
  final bool isRequired;
  final int sortOrder;
  final bool isActive;
  const CheckpointChecklistItem({
    required this.id,
    required this.checkpointId,
    required this.itemKey,
    required this.label,
    this.description,
    required this.isRequired,
    required this.sortOrder,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['checkpoint_id'] = Variable<String>(checkpointId);
    map['item_key'] = Variable<String>(itemKey);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['is_required'] = Variable<bool>(isRequired);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  CheckpointChecklistItemsCompanion toCompanion(bool nullToAbsent) {
    return CheckpointChecklistItemsCompanion(
      id: Value(id),
      checkpointId: Value(checkpointId),
      itemKey: Value(itemKey),
      label: Value(label),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      isRequired: Value(isRequired),
      sortOrder: Value(sortOrder),
      isActive: Value(isActive),
    );
  }

  factory CheckpointChecklistItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CheckpointChecklistItem(
      id: serializer.fromJson<String>(json['id']),
      checkpointId: serializer.fromJson<String>(json['checkpointId']),
      itemKey: serializer.fromJson<String>(json['itemKey']),
      label: serializer.fromJson<String>(json['label']),
      description: serializer.fromJson<String?>(json['description']),
      isRequired: serializer.fromJson<bool>(json['isRequired']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'checkpointId': serializer.toJson<String>(checkpointId),
      'itemKey': serializer.toJson<String>(itemKey),
      'label': serializer.toJson<String>(label),
      'description': serializer.toJson<String?>(description),
      'isRequired': serializer.toJson<bool>(isRequired),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  CheckpointChecklistItem copyWith({
    String? id,
    String? checkpointId,
    String? itemKey,
    String? label,
    Value<String?> description = const Value.absent(),
    bool? isRequired,
    int? sortOrder,
    bool? isActive,
  }) => CheckpointChecklistItem(
    id: id ?? this.id,
    checkpointId: checkpointId ?? this.checkpointId,
    itemKey: itemKey ?? this.itemKey,
    label: label ?? this.label,
    description: description.present ? description.value : this.description,
    isRequired: isRequired ?? this.isRequired,
    sortOrder: sortOrder ?? this.sortOrder,
    isActive: isActive ?? this.isActive,
  );
  CheckpointChecklistItem copyWithCompanion(
    CheckpointChecklistItemsCompanion data,
  ) {
    return CheckpointChecklistItem(
      id: data.id.present ? data.id.value : this.id,
      checkpointId: data.checkpointId.present
          ? data.checkpointId.value
          : this.checkpointId,
      itemKey: data.itemKey.present ? data.itemKey.value : this.itemKey,
      label: data.label.present ? data.label.value : this.label,
      description: data.description.present
          ? data.description.value
          : this.description,
      isRequired: data.isRequired.present
          ? data.isRequired.value
          : this.isRequired,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CheckpointChecklistItem(')
          ..write('id: $id, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('itemKey: $itemKey, ')
          ..write('label: $label, ')
          ..write('description: $description, ')
          ..write('isRequired: $isRequired, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    checkpointId,
    itemKey,
    label,
    description,
    isRequired,
    sortOrder,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CheckpointChecklistItem &&
          other.id == this.id &&
          other.checkpointId == this.checkpointId &&
          other.itemKey == this.itemKey &&
          other.label == this.label &&
          other.description == this.description &&
          other.isRequired == this.isRequired &&
          other.sortOrder == this.sortOrder &&
          other.isActive == this.isActive);
}

class CheckpointChecklistItemsCompanion
    extends UpdateCompanion<CheckpointChecklistItem> {
  final Value<String> id;
  final Value<String> checkpointId;
  final Value<String> itemKey;
  final Value<String> label;
  final Value<String?> description;
  final Value<bool> isRequired;
  final Value<int> sortOrder;
  final Value<bool> isActive;
  final Value<int> rowid;
  const CheckpointChecklistItemsCompanion({
    this.id = const Value.absent(),
    this.checkpointId = const Value.absent(),
    this.itemKey = const Value.absent(),
    this.label = const Value.absent(),
    this.description = const Value.absent(),
    this.isRequired = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CheckpointChecklistItemsCompanion.insert({
    required String id,
    required String checkpointId,
    required String itemKey,
    required String label,
    this.description = const Value.absent(),
    this.isRequired = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       checkpointId = Value(checkpointId),
       itemKey = Value(itemKey),
       label = Value(label);
  static Insertable<CheckpointChecklistItem> custom({
    Expression<String>? id,
    Expression<String>? checkpointId,
    Expression<String>? itemKey,
    Expression<String>? label,
    Expression<String>? description,
    Expression<bool>? isRequired,
    Expression<int>? sortOrder,
    Expression<bool>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (checkpointId != null) 'checkpoint_id': checkpointId,
      if (itemKey != null) 'item_key': itemKey,
      if (label != null) 'label': label,
      if (description != null) 'description': description,
      if (isRequired != null) 'is_required': isRequired,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CheckpointChecklistItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? checkpointId,
    Value<String>? itemKey,
    Value<String>? label,
    Value<String?>? description,
    Value<bool>? isRequired,
    Value<int>? sortOrder,
    Value<bool>? isActive,
    Value<int>? rowid,
  }) {
    return CheckpointChecklistItemsCompanion(
      id: id ?? this.id,
      checkpointId: checkpointId ?? this.checkpointId,
      itemKey: itemKey ?? this.itemKey,
      label: label ?? this.label,
      description: description ?? this.description,
      isRequired: isRequired ?? this.isRequired,
      sortOrder: sortOrder ?? this.sortOrder,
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
    if (checkpointId.present) {
      map['checkpoint_id'] = Variable<String>(checkpointId.value);
    }
    if (itemKey.present) {
      map['item_key'] = Variable<String>(itemKey.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (isRequired.present) {
      map['is_required'] = Variable<bool>(isRequired.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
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
    return (StringBuffer('CheckpointChecklistItemsCompanion(')
          ..write('id: $id, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('itemKey: $itemKey, ')
          ..write('label: $label, ')
          ..write('description: $description, ')
          ..write('isRequired: $isRequired, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PatrolFindingsTable extends PatrolFindings
    with TableInfo<$PatrolFindingsTable, PatrolFinding> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PatrolFindingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patrolSessionIdMeta = const VerificationMeta(
    'patrolSessionId',
  );
  @override
  late final GeneratedColumn<String> patrolSessionId = GeneratedColumn<String>(
    'patrol_session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checkpointIdMeta = const VerificationMeta(
    'checkpointId',
  );
  @override
  late final GeneratedColumn<String> checkpointId = GeneratedColumn<String>(
    'checkpoint_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urgencyMeta = const VerificationMeta(
    'urgency',
  );
  @override
  late final GeneratedColumn<String> urgency = GeneratedColumn<String>(
    'urgency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _handlingStatusMeta = const VerificationMeta(
    'handlingStatus',
  );
  @override
  late final GeneratedColumn<String> handlingStatus = GeneratedColumn<String>(
    'handling_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resolutionNoteMeta = const VerificationMeta(
    'resolutionNote',
  );
  @override
  late final GeneratedColumn<String> resolutionNote = GeneratedColumn<String>(
    'resolution_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resolvedAtMeta = const VerificationMeta(
    'resolvedAt',
  );
  @override
  late final GeneratedColumn<DateTime> resolvedAt = GeneratedColumn<DateTime>(
    'resolved_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverFindingIdMeta = const VerificationMeta(
    'serverFindingId',
  );
  @override
  late final GeneratedColumn<String> serverFindingId = GeneratedColumn<String>(
    'server_finding_id',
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
  static const VerificationMeta _syncErrorMeta = const VerificationMeta(
    'syncError',
  );
  @override
  late final GeneratedColumn<String> syncError = GeneratedColumn<String>(
    'sync_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurredAtDeviceMeta = const VerificationMeta(
    'occurredAtDevice',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAtDevice =
      GeneratedColumn<DateTime>(
        'occurred_at_device',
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    patrolSessionId,
    checkpointId,
    source,
    note,
    urgency,
    handlingStatus,
    resolutionNote,
    resolvedAt,
    serverFindingId,
    syncStatus,
    syncError,
    occurredAtDevice,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'patrol_findings';
  @override
  VerificationContext validateIntegrity(
    Insertable<PatrolFinding> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patrol_session_id')) {
      context.handle(
        _patrolSessionIdMeta,
        patrolSessionId.isAcceptableOrUnknown(
          data['patrol_session_id']!,
          _patrolSessionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_patrolSessionIdMeta);
    }
    if (data.containsKey('checkpoint_id')) {
      context.handle(
        _checkpointIdMeta,
        checkpointId.isAcceptableOrUnknown(
          data['checkpoint_id']!,
          _checkpointIdMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    } else if (isInserting) {
      context.missing(_noteMeta);
    }
    if (data.containsKey('urgency')) {
      context.handle(
        _urgencyMeta,
        urgency.isAcceptableOrUnknown(data['urgency']!, _urgencyMeta),
      );
    } else if (isInserting) {
      context.missing(_urgencyMeta);
    }
    if (data.containsKey('handling_status')) {
      context.handle(
        _handlingStatusMeta,
        handlingStatus.isAcceptableOrUnknown(
          data['handling_status']!,
          _handlingStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_handlingStatusMeta);
    }
    if (data.containsKey('resolution_note')) {
      context.handle(
        _resolutionNoteMeta,
        resolutionNote.isAcceptableOrUnknown(
          data['resolution_note']!,
          _resolutionNoteMeta,
        ),
      );
    }
    if (data.containsKey('resolved_at')) {
      context.handle(
        _resolvedAtMeta,
        resolvedAt.isAcceptableOrUnknown(data['resolved_at']!, _resolvedAtMeta),
      );
    }
    if (data.containsKey('server_finding_id')) {
      context.handle(
        _serverFindingIdMeta,
        serverFindingId.isAcceptableOrUnknown(
          data['server_finding_id']!,
          _serverFindingIdMeta,
        ),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('sync_error')) {
      context.handle(
        _syncErrorMeta,
        syncError.isAcceptableOrUnknown(data['sync_error']!, _syncErrorMeta),
      );
    }
    if (data.containsKey('occurred_at_device')) {
      context.handle(
        _occurredAtDeviceMeta,
        occurredAtDevice.isAcceptableOrUnknown(
          data['occurred_at_device']!,
          _occurredAtDeviceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurredAtDeviceMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PatrolFinding map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PatrolFinding(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      patrolSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patrol_session_id'],
      )!,
      checkpointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checkpoint_id'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      urgency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}urgency'],
      )!,
      handlingStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}handling_status'],
      )!,
      resolutionNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolution_note'],
      ),
      resolvedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}resolved_at'],
      ),
      serverFindingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_finding_id'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      syncError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_error'],
      ),
      occurredAtDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at_device'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PatrolFindingsTable createAlias(String alias) {
    return $PatrolFindingsTable(attachedDatabase, alias);
  }
}

class PatrolFinding extends DataClass implements Insertable<PatrolFinding> {
  /// Client generated finding UUID, also used as the finding idempotency key.
  final String id;
  final String patrolSessionId;
  final String? checkpointId;
  final String source;
  final String note;
  final String urgency;
  final String handlingStatus;
  final String? resolutionNote;
  final DateTime? resolvedAt;
  final String? serverFindingId;
  final String syncStatus;
  final String? syncError;
  final DateTime occurredAtDevice;
  final DateTime createdAt;
  const PatrolFinding({
    required this.id,
    required this.patrolSessionId,
    this.checkpointId,
    required this.source,
    required this.note,
    required this.urgency,
    required this.handlingStatus,
    this.resolutionNote,
    this.resolvedAt,
    this.serverFindingId,
    required this.syncStatus,
    this.syncError,
    required this.occurredAtDevice,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patrol_session_id'] = Variable<String>(patrolSessionId);
    if (!nullToAbsent || checkpointId != null) {
      map['checkpoint_id'] = Variable<String>(checkpointId);
    }
    map['source'] = Variable<String>(source);
    map['note'] = Variable<String>(note);
    map['urgency'] = Variable<String>(urgency);
    map['handling_status'] = Variable<String>(handlingStatus);
    if (!nullToAbsent || resolutionNote != null) {
      map['resolution_note'] = Variable<String>(resolutionNote);
    }
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt);
    }
    if (!nullToAbsent || serverFindingId != null) {
      map['server_finding_id'] = Variable<String>(serverFindingId);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || syncError != null) {
      map['sync_error'] = Variable<String>(syncError);
    }
    map['occurred_at_device'] = Variable<DateTime>(occurredAtDevice);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PatrolFindingsCompanion toCompanion(bool nullToAbsent) {
    return PatrolFindingsCompanion(
      id: Value(id),
      patrolSessionId: Value(patrolSessionId),
      checkpointId: checkpointId == null && nullToAbsent
          ? const Value.absent()
          : Value(checkpointId),
      source: Value(source),
      note: Value(note),
      urgency: Value(urgency),
      handlingStatus: Value(handlingStatus),
      resolutionNote: resolutionNote == null && nullToAbsent
          ? const Value.absent()
          : Value(resolutionNote),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
      serverFindingId: serverFindingId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverFindingId),
      syncStatus: Value(syncStatus),
      syncError: syncError == null && nullToAbsent
          ? const Value.absent()
          : Value(syncError),
      occurredAtDevice: Value(occurredAtDevice),
      createdAt: Value(createdAt),
    );
  }

  factory PatrolFinding.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PatrolFinding(
      id: serializer.fromJson<String>(json['id']),
      patrolSessionId: serializer.fromJson<String>(json['patrolSessionId']),
      checkpointId: serializer.fromJson<String?>(json['checkpointId']),
      source: serializer.fromJson<String>(json['source']),
      note: serializer.fromJson<String>(json['note']),
      urgency: serializer.fromJson<String>(json['urgency']),
      handlingStatus: serializer.fromJson<String>(json['handlingStatus']),
      resolutionNote: serializer.fromJson<String?>(json['resolutionNote']),
      resolvedAt: serializer.fromJson<DateTime?>(json['resolvedAt']),
      serverFindingId: serializer.fromJson<String?>(json['serverFindingId']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      syncError: serializer.fromJson<String?>(json['syncError']),
      occurredAtDevice: serializer.fromJson<DateTime>(json['occurredAtDevice']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patrolSessionId': serializer.toJson<String>(patrolSessionId),
      'checkpointId': serializer.toJson<String?>(checkpointId),
      'source': serializer.toJson<String>(source),
      'note': serializer.toJson<String>(note),
      'urgency': serializer.toJson<String>(urgency),
      'handlingStatus': serializer.toJson<String>(handlingStatus),
      'resolutionNote': serializer.toJson<String?>(resolutionNote),
      'resolvedAt': serializer.toJson<DateTime?>(resolvedAt),
      'serverFindingId': serializer.toJson<String?>(serverFindingId),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'syncError': serializer.toJson<String?>(syncError),
      'occurredAtDevice': serializer.toJson<DateTime>(occurredAtDevice),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PatrolFinding copyWith({
    String? id,
    String? patrolSessionId,
    Value<String?> checkpointId = const Value.absent(),
    String? source,
    String? note,
    String? urgency,
    String? handlingStatus,
    Value<String?> resolutionNote = const Value.absent(),
    Value<DateTime?> resolvedAt = const Value.absent(),
    Value<String?> serverFindingId = const Value.absent(),
    String? syncStatus,
    Value<String?> syncError = const Value.absent(),
    DateTime? occurredAtDevice,
    DateTime? createdAt,
  }) => PatrolFinding(
    id: id ?? this.id,
    patrolSessionId: patrolSessionId ?? this.patrolSessionId,
    checkpointId: checkpointId.present ? checkpointId.value : this.checkpointId,
    source: source ?? this.source,
    note: note ?? this.note,
    urgency: urgency ?? this.urgency,
    handlingStatus: handlingStatus ?? this.handlingStatus,
    resolutionNote: resolutionNote.present
        ? resolutionNote.value
        : this.resolutionNote,
    resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
    serverFindingId: serverFindingId.present
        ? serverFindingId.value
        : this.serverFindingId,
    syncStatus: syncStatus ?? this.syncStatus,
    syncError: syncError.present ? syncError.value : this.syncError,
    occurredAtDevice: occurredAtDevice ?? this.occurredAtDevice,
    createdAt: createdAt ?? this.createdAt,
  );
  PatrolFinding copyWithCompanion(PatrolFindingsCompanion data) {
    return PatrolFinding(
      id: data.id.present ? data.id.value : this.id,
      patrolSessionId: data.patrolSessionId.present
          ? data.patrolSessionId.value
          : this.patrolSessionId,
      checkpointId: data.checkpointId.present
          ? data.checkpointId.value
          : this.checkpointId,
      source: data.source.present ? data.source.value : this.source,
      note: data.note.present ? data.note.value : this.note,
      urgency: data.urgency.present ? data.urgency.value : this.urgency,
      handlingStatus: data.handlingStatus.present
          ? data.handlingStatus.value
          : this.handlingStatus,
      resolutionNote: data.resolutionNote.present
          ? data.resolutionNote.value
          : this.resolutionNote,
      resolvedAt: data.resolvedAt.present
          ? data.resolvedAt.value
          : this.resolvedAt,
      serverFindingId: data.serverFindingId.present
          ? data.serverFindingId.value
          : this.serverFindingId,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      syncError: data.syncError.present ? data.syncError.value : this.syncError,
      occurredAtDevice: data.occurredAtDevice.present
          ? data.occurredAtDevice.value
          : this.occurredAtDevice,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PatrolFinding(')
          ..write('id: $id, ')
          ..write('patrolSessionId: $patrolSessionId, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('urgency: $urgency, ')
          ..write('handlingStatus: $handlingStatus, ')
          ..write('resolutionNote: $resolutionNote, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('serverFindingId: $serverFindingId, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('syncError: $syncError, ')
          ..write('occurredAtDevice: $occurredAtDevice, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    patrolSessionId,
    checkpointId,
    source,
    note,
    urgency,
    handlingStatus,
    resolutionNote,
    resolvedAt,
    serverFindingId,
    syncStatus,
    syncError,
    occurredAtDevice,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PatrolFinding &&
          other.id == this.id &&
          other.patrolSessionId == this.patrolSessionId &&
          other.checkpointId == this.checkpointId &&
          other.source == this.source &&
          other.note == this.note &&
          other.urgency == this.urgency &&
          other.handlingStatus == this.handlingStatus &&
          other.resolutionNote == this.resolutionNote &&
          other.resolvedAt == this.resolvedAt &&
          other.serverFindingId == this.serverFindingId &&
          other.syncStatus == this.syncStatus &&
          other.syncError == this.syncError &&
          other.occurredAtDevice == this.occurredAtDevice &&
          other.createdAt == this.createdAt);
}

class PatrolFindingsCompanion extends UpdateCompanion<PatrolFinding> {
  final Value<String> id;
  final Value<String> patrolSessionId;
  final Value<String?> checkpointId;
  final Value<String> source;
  final Value<String> note;
  final Value<String> urgency;
  final Value<String> handlingStatus;
  final Value<String?> resolutionNote;
  final Value<DateTime?> resolvedAt;
  final Value<String?> serverFindingId;
  final Value<String> syncStatus;
  final Value<String?> syncError;
  final Value<DateTime> occurredAtDevice;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PatrolFindingsCompanion({
    this.id = const Value.absent(),
    this.patrolSessionId = const Value.absent(),
    this.checkpointId = const Value.absent(),
    this.source = const Value.absent(),
    this.note = const Value.absent(),
    this.urgency = const Value.absent(),
    this.handlingStatus = const Value.absent(),
    this.resolutionNote = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.serverFindingId = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.syncError = const Value.absent(),
    this.occurredAtDevice = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PatrolFindingsCompanion.insert({
    required String id,
    required String patrolSessionId,
    this.checkpointId = const Value.absent(),
    required String source,
    required String note,
    required String urgency,
    required String handlingStatus,
    this.resolutionNote = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.serverFindingId = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.syncError = const Value.absent(),
    required DateTime occurredAtDevice,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       patrolSessionId = Value(patrolSessionId),
       source = Value(source),
       note = Value(note),
       urgency = Value(urgency),
       handlingStatus = Value(handlingStatus),
       occurredAtDevice = Value(occurredAtDevice),
       createdAt = Value(createdAt);
  static Insertable<PatrolFinding> custom({
    Expression<String>? id,
    Expression<String>? patrolSessionId,
    Expression<String>? checkpointId,
    Expression<String>? source,
    Expression<String>? note,
    Expression<String>? urgency,
    Expression<String>? handlingStatus,
    Expression<String>? resolutionNote,
    Expression<DateTime>? resolvedAt,
    Expression<String>? serverFindingId,
    Expression<String>? syncStatus,
    Expression<String>? syncError,
    Expression<DateTime>? occurredAtDevice,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patrolSessionId != null) 'patrol_session_id': patrolSessionId,
      if (checkpointId != null) 'checkpoint_id': checkpointId,
      if (source != null) 'source': source,
      if (note != null) 'note': note,
      if (urgency != null) 'urgency': urgency,
      if (handlingStatus != null) 'handling_status': handlingStatus,
      if (resolutionNote != null) 'resolution_note': resolutionNote,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
      if (serverFindingId != null) 'server_finding_id': serverFindingId,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (syncError != null) 'sync_error': syncError,
      if (occurredAtDevice != null) 'occurred_at_device': occurredAtDevice,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PatrolFindingsCompanion copyWith({
    Value<String>? id,
    Value<String>? patrolSessionId,
    Value<String?>? checkpointId,
    Value<String>? source,
    Value<String>? note,
    Value<String>? urgency,
    Value<String>? handlingStatus,
    Value<String?>? resolutionNote,
    Value<DateTime?>? resolvedAt,
    Value<String?>? serverFindingId,
    Value<String>? syncStatus,
    Value<String?>? syncError,
    Value<DateTime>? occurredAtDevice,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return PatrolFindingsCompanion(
      id: id ?? this.id,
      patrolSessionId: patrolSessionId ?? this.patrolSessionId,
      checkpointId: checkpointId ?? this.checkpointId,
      source: source ?? this.source,
      note: note ?? this.note,
      urgency: urgency ?? this.urgency,
      handlingStatus: handlingStatus ?? this.handlingStatus,
      resolutionNote: resolutionNote ?? this.resolutionNote,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      serverFindingId: serverFindingId ?? this.serverFindingId,
      syncStatus: syncStatus ?? this.syncStatus,
      syncError: syncError ?? this.syncError,
      occurredAtDevice: occurredAtDevice ?? this.occurredAtDevice,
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
    if (patrolSessionId.present) {
      map['patrol_session_id'] = Variable<String>(patrolSessionId.value);
    }
    if (checkpointId.present) {
      map['checkpoint_id'] = Variable<String>(checkpointId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (urgency.present) {
      map['urgency'] = Variable<String>(urgency.value);
    }
    if (handlingStatus.present) {
      map['handling_status'] = Variable<String>(handlingStatus.value);
    }
    if (resolutionNote.present) {
      map['resolution_note'] = Variable<String>(resolutionNote.value);
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt.value);
    }
    if (serverFindingId.present) {
      map['server_finding_id'] = Variable<String>(serverFindingId.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (syncError.present) {
      map['sync_error'] = Variable<String>(syncError.value);
    }
    if (occurredAtDevice.present) {
      map['occurred_at_device'] = Variable<DateTime>(occurredAtDevice.value);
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
    return (StringBuffer('PatrolFindingsCompanion(')
          ..write('id: $id, ')
          ..write('patrolSessionId: $patrolSessionId, ')
          ..write('checkpointId: $checkpointId, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('urgency: $urgency, ')
          ..write('handlingStatus: $handlingStatus, ')
          ..write('resolutionNote: $resolutionNote, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('serverFindingId: $serverFindingId, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('syncError: $syncError, ')
          ..write('occurredAtDevice: $occurredAtDevice, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $UsersTable users = $UsersTable(this);
  late final $DevicesTable devices = $DevicesTable(this);
  late final $DutySessionsTable dutySessions = $DutySessionsTable(this);
  late final $PatrolSessionsTable patrolSessions = $PatrolSessionsTable(this);
  late final $PatrolEventsTable patrolEvents = $PatrolEventsTable(this);
  late final $CheckpointsTable checkpoints = $CheckpointsTable(this);
  late final $ZonesTable zones = $ZonesTable(this);
  late final $BuildingsTable buildings = $BuildingsTable(this);
  late final $BuildingFloorsTable buildingFloors = $BuildingFloorsTable(this);
  late final $BuildingRoomsTable buildingRooms = $BuildingRoomsTable(this);
  late final $RoutesTable routes = $RoutesTable(this);
  late final $RouteCheckpointsTable routeCheckpoints = $RouteCheckpointsTable(
    this,
  );
  late final $ShiftsTable shifts = $ShiftsTable(this);
  late final $SchedulesTable schedules = $SchedulesTable(this);
  late final $AssignmentsTable assignments = $AssignmentsTable(this);
  late final $AssignmentRoutesTable assignmentRoutes = $AssignmentRoutesTable(
    this,
  );
  late final $IncidentsTable incidents = $IncidentsTable(this);
  late final $IncidentPrioritiesTable incidentPriorities =
      $IncidentPrioritiesTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $MediaAssetsTable mediaAssets = $MediaAssetsTable(this);
  late final $SyncStateTable syncState = $SyncStateTable(this);
  late final $OutboxUploadsTable outboxUploads = $OutboxUploadsTable(this);
  late final $QrSigningKeysTable qrSigningKeys = $QrSigningKeysTable(this);
  late final $CheckpointQrCodesTable checkpointQrCodes =
      $CheckpointQrCodesTable(this);
  late final $CheckpointChecklistItemsTable checkpointChecklistItems =
      $CheckpointChecklistItemsTable(this);
  late final $PatrolFindingsTable patrolFindings = $PatrolFindingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    users,
    devices,
    dutySessions,
    patrolSessions,
    patrolEvents,
    checkpoints,
    zones,
    buildings,
    buildingFloors,
    buildingRooms,
    routes,
    routeCheckpoints,
    shifts,
    schedules,
    assignments,
    assignmentRoutes,
    incidents,
    incidentPriorities,
    outbox,
    mediaAssets,
    syncState,
    outboxUploads,
    qrSigningKeys,
    checkpointQrCodes,
    checkpointChecklistItems,
    patrolFindings,
  ];
}

typedef $$UsersTableCreateCompanionBuilder =
    UsersCompanion Function({
      required String id,
      required String name,
      required String username,
      Value<String?> email,
      Value<String?> phone,
      required String role,
      required String status,
      Value<String?> passwordHash,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$UsersTableUpdateCompanionBuilder =
    UsersCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> username,
      Value<String?> email,
      Value<String?> phone,
      Value<String> role,
      Value<String> status,
      Value<String?> passwordHash,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$UsersTableFilterComposer extends Composer<_$AppDatabase, $UsersTable> {
  $$UsersTableFilterComposer({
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

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get passwordHash => $composableBuilder(
    column: $table.passwordHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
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
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get passwordHash => $composableBuilder(
    column: $table.passwordHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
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
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get passwordHash => $composableBuilder(
    column: $table.passwordHash,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$UsersTableTableManager
    extends
        RootTableManager<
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
          PrefetchHooks Function()
        > {
  $$UsersTableTableManager(_$AppDatabase db, $UsersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UsersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UsersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UsersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> passwordHash = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsersCompanion(
                id: id,
                name: name,
                username: username,
                email: email,
                phone: phone,
                role: role,
                status: status,
                passwordHash: passwordHash,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String username,
                Value<String?> email = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                required String role,
                required String status,
                Value<String?> passwordHash = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => UsersCompanion.insert(
                id: id,
                name: name,
                username: username,
                email: email,
                phone: phone,
                role: role,
                status: status,
                passwordHash: passwordHash,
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

typedef $$UsersTableProcessedTableManager =
    ProcessedTableManager<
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
      PrefetchHooks Function()
    >;
typedef $$DevicesTableCreateCompanionBuilder =
    DevicesCompanion Function({
      required String id,
      required String userId,
      required String deviceUuid,
      required String deviceName,
      required String platform,
      Value<String?> fcmToken,
      Value<String?> publicKey,
      required String status,
      required DateTime registeredAt,
      required DateTime lastSeenAt,
      Value<DateTime?> revokedAt,
      Value<int> rowid,
    });
typedef $$DevicesTableUpdateCompanionBuilder =
    DevicesCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> deviceUuid,
      Value<String> deviceName,
      Value<String> platform,
      Value<String?> fcmToken,
      Value<String?> publicKey,
      Value<String> status,
      Value<DateTime> registeredAt,
      Value<DateTime> lastSeenAt,
      Value<DateTime?> revokedAt,
      Value<int> rowid,
    });

class $$DevicesTableFilterComposer
    extends Composer<_$AppDatabase, $DevicesTable> {
  $$DevicesTableFilterComposer({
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

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceUuid => $composableBuilder(
    column: $table.deviceUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceName => $composableBuilder(
    column: $table.deviceName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fcmToken => $composableBuilder(
    column: $table.fcmToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publicKey => $composableBuilder(
    column: $table.publicKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get registeredAt => $composableBuilder(
    column: $table.registeredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get revokedAt => $composableBuilder(
    column: $table.revokedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DevicesTableOrderingComposer
    extends Composer<_$AppDatabase, $DevicesTable> {
  $$DevicesTableOrderingComposer({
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

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceUuid => $composableBuilder(
    column: $table.deviceUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceName => $composableBuilder(
    column: $table.deviceName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fcmToken => $composableBuilder(
    column: $table.fcmToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publicKey => $composableBuilder(
    column: $table.publicKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get registeredAt => $composableBuilder(
    column: $table.registeredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get revokedAt => $composableBuilder(
    column: $table.revokedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DevicesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DevicesTable> {
  $$DevicesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get deviceUuid => $composableBuilder(
    column: $table.deviceUuid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceName => $composableBuilder(
    column: $table.deviceName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => column);

  GeneratedColumn<String> get fcmToken =>
      $composableBuilder(column: $table.fcmToken, builder: (column) => column);

  GeneratedColumn<String> get publicKey =>
      $composableBuilder(column: $table.publicKey, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get registeredAt => $composableBuilder(
    column: $table.registeredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get revokedAt =>
      $composableBuilder(column: $table.revokedAt, builder: (column) => column);
}

class $$DevicesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DevicesTable,
          Device,
          $$DevicesTableFilterComposer,
          $$DevicesTableOrderingComposer,
          $$DevicesTableAnnotationComposer,
          $$DevicesTableCreateCompanionBuilder,
          $$DevicesTableUpdateCompanionBuilder,
          (Device, BaseReferences<_$AppDatabase, $DevicesTable, Device>),
          Device,
          PrefetchHooks Function()
        > {
  $$DevicesTableTableManager(_$AppDatabase db, $DevicesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DevicesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DevicesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DevicesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> deviceUuid = const Value.absent(),
                Value<String> deviceName = const Value.absent(),
                Value<String> platform = const Value.absent(),
                Value<String?> fcmToken = const Value.absent(),
                Value<String?> publicKey = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> registeredAt = const Value.absent(),
                Value<DateTime> lastSeenAt = const Value.absent(),
                Value<DateTime?> revokedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DevicesCompanion(
                id: id,
                userId: userId,
                deviceUuid: deviceUuid,
                deviceName: deviceName,
                platform: platform,
                fcmToken: fcmToken,
                publicKey: publicKey,
                status: status,
                registeredAt: registeredAt,
                lastSeenAt: lastSeenAt,
                revokedAt: revokedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                required String deviceUuid,
                required String deviceName,
                required String platform,
                Value<String?> fcmToken = const Value.absent(),
                Value<String?> publicKey = const Value.absent(),
                required String status,
                required DateTime registeredAt,
                required DateTime lastSeenAt,
                Value<DateTime?> revokedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DevicesCompanion.insert(
                id: id,
                userId: userId,
                deviceUuid: deviceUuid,
                deviceName: deviceName,
                platform: platform,
                fcmToken: fcmToken,
                publicKey: publicKey,
                status: status,
                registeredAt: registeredAt,
                lastSeenAt: lastSeenAt,
                revokedAt: revokedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DevicesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DevicesTable,
      Device,
      $$DevicesTableFilterComposer,
      $$DevicesTableOrderingComposer,
      $$DevicesTableAnnotationComposer,
      $$DevicesTableCreateCompanionBuilder,
      $$DevicesTableUpdateCompanionBuilder,
      (Device, BaseReferences<_$AppDatabase, $DevicesTable, Device>),
      Device,
      PrefetchHooks Function()
    >;
typedef $$DutySessionsTableCreateCompanionBuilder =
    DutySessionsCompanion Function({
      required String id,
      required String assignmentId,
      required String guardUserId,
      required String deviceId,
      required String status,
      Value<DateTime?> checkInServerAt,
      Value<DateTime?> checkOutServerAt,
      Value<DateTime?> checkInDeviceAt,
      Value<DateTime?> checkOutDeviceAt,
      Value<DateTime?> syncedAt,
      Value<int> rowid,
    });
typedef $$DutySessionsTableUpdateCompanionBuilder =
    DutySessionsCompanion Function({
      Value<String> id,
      Value<String> assignmentId,
      Value<String> guardUserId,
      Value<String> deviceId,
      Value<String> status,
      Value<DateTime?> checkInServerAt,
      Value<DateTime?> checkOutServerAt,
      Value<DateTime?> checkInDeviceAt,
      Value<DateTime?> checkOutDeviceAt,
      Value<DateTime?> syncedAt,
      Value<int> rowid,
    });

class $$DutySessionsTableFilterComposer
    extends Composer<_$AppDatabase, $DutySessionsTable> {
  $$DutySessionsTableFilterComposer({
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

  ColumnFilters<String> get assignmentId => $composableBuilder(
    column: $table.assignmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get guardUserId => $composableBuilder(
    column: $table.guardUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get checkInServerAt => $composableBuilder(
    column: $table.checkInServerAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get checkOutServerAt => $composableBuilder(
    column: $table.checkOutServerAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get checkInDeviceAt => $composableBuilder(
    column: $table.checkInDeviceAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get checkOutDeviceAt => $composableBuilder(
    column: $table.checkOutDeviceAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DutySessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $DutySessionsTable> {
  $$DutySessionsTableOrderingComposer({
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

  ColumnOrderings<String> get assignmentId => $composableBuilder(
    column: $table.assignmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get guardUserId => $composableBuilder(
    column: $table.guardUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get checkInServerAt => $composableBuilder(
    column: $table.checkInServerAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get checkOutServerAt => $composableBuilder(
    column: $table.checkOutServerAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get checkInDeviceAt => $composableBuilder(
    column: $table.checkInDeviceAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get checkOutDeviceAt => $composableBuilder(
    column: $table.checkOutDeviceAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DutySessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DutySessionsTable> {
  $$DutySessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get assignmentId => $composableBuilder(
    column: $table.assignmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get guardUserId => $composableBuilder(
    column: $table.guardUserId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get checkInServerAt => $composableBuilder(
    column: $table.checkInServerAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get checkOutServerAt => $composableBuilder(
    column: $table.checkOutServerAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get checkInDeviceAt => $composableBuilder(
    column: $table.checkInDeviceAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get checkOutDeviceAt => $composableBuilder(
    column: $table.checkOutDeviceAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$DutySessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DutySessionsTable,
          DutySession,
          $$DutySessionsTableFilterComposer,
          $$DutySessionsTableOrderingComposer,
          $$DutySessionsTableAnnotationComposer,
          $$DutySessionsTableCreateCompanionBuilder,
          $$DutySessionsTableUpdateCompanionBuilder,
          (
            DutySession,
            BaseReferences<_$AppDatabase, $DutySessionsTable, DutySession>,
          ),
          DutySession,
          PrefetchHooks Function()
        > {
  $$DutySessionsTableTableManager(_$AppDatabase db, $DutySessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DutySessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DutySessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DutySessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> assignmentId = const Value.absent(),
                Value<String> guardUserId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> checkInServerAt = const Value.absent(),
                Value<DateTime?> checkOutServerAt = const Value.absent(),
                Value<DateTime?> checkInDeviceAt = const Value.absent(),
                Value<DateTime?> checkOutDeviceAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DutySessionsCompanion(
                id: id,
                assignmentId: assignmentId,
                guardUserId: guardUserId,
                deviceId: deviceId,
                status: status,
                checkInServerAt: checkInServerAt,
                checkOutServerAt: checkOutServerAt,
                checkInDeviceAt: checkInDeviceAt,
                checkOutDeviceAt: checkOutDeviceAt,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String assignmentId,
                required String guardUserId,
                required String deviceId,
                required String status,
                Value<DateTime?> checkInServerAt = const Value.absent(),
                Value<DateTime?> checkOutServerAt = const Value.absent(),
                Value<DateTime?> checkInDeviceAt = const Value.absent(),
                Value<DateTime?> checkOutDeviceAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DutySessionsCompanion.insert(
                id: id,
                assignmentId: assignmentId,
                guardUserId: guardUserId,
                deviceId: deviceId,
                status: status,
                checkInServerAt: checkInServerAt,
                checkOutServerAt: checkOutServerAt,
                checkInDeviceAt: checkInDeviceAt,
                checkOutDeviceAt: checkOutDeviceAt,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DutySessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DutySessionsTable,
      DutySession,
      $$DutySessionsTableFilterComposer,
      $$DutySessionsTableOrderingComposer,
      $$DutySessionsTableAnnotationComposer,
      $$DutySessionsTableCreateCompanionBuilder,
      $$DutySessionsTableUpdateCompanionBuilder,
      (
        DutySession,
        BaseReferences<_$AppDatabase, $DutySessionsTable, DutySession>,
      ),
      DutySession,
      PrefetchHooks Function()
    >;
typedef $$PatrolSessionsTableCreateCompanionBuilder =
    PatrolSessionsCompanion Function({
      required String id,
      required String dutySessionId,
      required String guardUserId,
      required String assignmentId,
      required String routeId,
      required int routeVersionSnapshot,
      Value<int> runNumber,
      required String sequenceModeSnapshot,
      required String status,
      Value<DateTime?> startedAtServer,
      Value<DateTime?> completedAtServer,
      Value<DateTime?> startedAtDevice,
      Value<DateTime?> completedAtDevice,
      Value<DateTime?> syncedAt,
      Value<int> rowid,
    });
typedef $$PatrolSessionsTableUpdateCompanionBuilder =
    PatrolSessionsCompanion Function({
      Value<String> id,
      Value<String> dutySessionId,
      Value<String> guardUserId,
      Value<String> assignmentId,
      Value<String> routeId,
      Value<int> routeVersionSnapshot,
      Value<int> runNumber,
      Value<String> sequenceModeSnapshot,
      Value<String> status,
      Value<DateTime?> startedAtServer,
      Value<DateTime?> completedAtServer,
      Value<DateTime?> startedAtDevice,
      Value<DateTime?> completedAtDevice,
      Value<DateTime?> syncedAt,
      Value<int> rowid,
    });

class $$PatrolSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $PatrolSessionsTable> {
  $$PatrolSessionsTableFilterComposer({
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

  ColumnFilters<String> get dutySessionId => $composableBuilder(
    column: $table.dutySessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get guardUserId => $composableBuilder(
    column: $table.guardUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assignmentId => $composableBuilder(
    column: $table.assignmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get routeVersionSnapshot => $composableBuilder(
    column: $table.routeVersionSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get runNumber => $composableBuilder(
    column: $table.runNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sequenceModeSnapshot => $composableBuilder(
    column: $table.sequenceModeSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAtServer => $composableBuilder(
    column: $table.startedAtServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAtServer => $composableBuilder(
    column: $table.completedAtServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAtDevice => $composableBuilder(
    column: $table.startedAtDevice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAtDevice => $composableBuilder(
    column: $table.completedAtDevice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PatrolSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $PatrolSessionsTable> {
  $$PatrolSessionsTableOrderingComposer({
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

  ColumnOrderings<String> get dutySessionId => $composableBuilder(
    column: $table.dutySessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get guardUserId => $composableBuilder(
    column: $table.guardUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assignmentId => $composableBuilder(
    column: $table.assignmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get routeVersionSnapshot => $composableBuilder(
    column: $table.routeVersionSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get runNumber => $composableBuilder(
    column: $table.runNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sequenceModeSnapshot => $composableBuilder(
    column: $table.sequenceModeSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAtServer => $composableBuilder(
    column: $table.startedAtServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAtServer => $composableBuilder(
    column: $table.completedAtServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAtDevice => $composableBuilder(
    column: $table.startedAtDevice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAtDevice => $composableBuilder(
    column: $table.completedAtDevice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PatrolSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PatrolSessionsTable> {
  $$PatrolSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get dutySessionId => $composableBuilder(
    column: $table.dutySessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get guardUserId => $composableBuilder(
    column: $table.guardUserId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get assignmentId => $composableBuilder(
    column: $table.assignmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get routeId =>
      $composableBuilder(column: $table.routeId, builder: (column) => column);

  GeneratedColumn<int> get routeVersionSnapshot => $composableBuilder(
    column: $table.routeVersionSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<int> get runNumber =>
      $composableBuilder(column: $table.runNumber, builder: (column) => column);

  GeneratedColumn<String> get sequenceModeSnapshot => $composableBuilder(
    column: $table.sequenceModeSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAtServer => $composableBuilder(
    column: $table.startedAtServer,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get completedAtServer => $composableBuilder(
    column: $table.completedAtServer,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startedAtDevice => $composableBuilder(
    column: $table.startedAtDevice,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get completedAtDevice => $composableBuilder(
    column: $table.completedAtDevice,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$PatrolSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PatrolSessionsTable,
          PatrolSession,
          $$PatrolSessionsTableFilterComposer,
          $$PatrolSessionsTableOrderingComposer,
          $$PatrolSessionsTableAnnotationComposer,
          $$PatrolSessionsTableCreateCompanionBuilder,
          $$PatrolSessionsTableUpdateCompanionBuilder,
          (
            PatrolSession,
            BaseReferences<_$AppDatabase, $PatrolSessionsTable, PatrolSession>,
          ),
          PatrolSession,
          PrefetchHooks Function()
        > {
  $$PatrolSessionsTableTableManager(
    _$AppDatabase db,
    $PatrolSessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PatrolSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PatrolSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PatrolSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> dutySessionId = const Value.absent(),
                Value<String> guardUserId = const Value.absent(),
                Value<String> assignmentId = const Value.absent(),
                Value<String> routeId = const Value.absent(),
                Value<int> routeVersionSnapshot = const Value.absent(),
                Value<int> runNumber = const Value.absent(),
                Value<String> sequenceModeSnapshot = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> startedAtServer = const Value.absent(),
                Value<DateTime?> completedAtServer = const Value.absent(),
                Value<DateTime?> startedAtDevice = const Value.absent(),
                Value<DateTime?> completedAtDevice = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatrolSessionsCompanion(
                id: id,
                dutySessionId: dutySessionId,
                guardUserId: guardUserId,
                assignmentId: assignmentId,
                routeId: routeId,
                routeVersionSnapshot: routeVersionSnapshot,
                runNumber: runNumber,
                sequenceModeSnapshot: sequenceModeSnapshot,
                status: status,
                startedAtServer: startedAtServer,
                completedAtServer: completedAtServer,
                startedAtDevice: startedAtDevice,
                completedAtDevice: completedAtDevice,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String dutySessionId,
                required String guardUserId,
                required String assignmentId,
                required String routeId,
                required int routeVersionSnapshot,
                Value<int> runNumber = const Value.absent(),
                required String sequenceModeSnapshot,
                required String status,
                Value<DateTime?> startedAtServer = const Value.absent(),
                Value<DateTime?> completedAtServer = const Value.absent(),
                Value<DateTime?> startedAtDevice = const Value.absent(),
                Value<DateTime?> completedAtDevice = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatrolSessionsCompanion.insert(
                id: id,
                dutySessionId: dutySessionId,
                guardUserId: guardUserId,
                assignmentId: assignmentId,
                routeId: routeId,
                routeVersionSnapshot: routeVersionSnapshot,
                runNumber: runNumber,
                sequenceModeSnapshot: sequenceModeSnapshot,
                status: status,
                startedAtServer: startedAtServer,
                completedAtServer: completedAtServer,
                startedAtDevice: startedAtDevice,
                completedAtDevice: completedAtDevice,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PatrolSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PatrolSessionsTable,
      PatrolSession,
      $$PatrolSessionsTableFilterComposer,
      $$PatrolSessionsTableOrderingComposer,
      $$PatrolSessionsTableAnnotationComposer,
      $$PatrolSessionsTableCreateCompanionBuilder,
      $$PatrolSessionsTableUpdateCompanionBuilder,
      (
        PatrolSession,
        BaseReferences<_$AppDatabase, $PatrolSessionsTable, PatrolSession>,
      ),
      PatrolSession,
      PrefetchHooks Function()
    >;
typedef $$PatrolEventsTableCreateCompanionBuilder =
    PatrolEventsCompanion Function({
      required String id,
      required String patrolSessionId,
      required String checkpointId,
      required String eventType,
      required int sequenceOrder,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<double?> gpsAccuracyM,
      Value<String?> photoPath,
      Value<String?> photoSha256,
      Value<String?> selfiePath,
      Value<String?> selfieSha256,
      Value<String?> faceResult,
      Value<String?> faceLiveness,
      Value<String?> faceModelVersion,
      required DateTime occurredAtDevice,
      Value<DateTime?> occurredAtServer,
      Value<DateTime?> syncedAt,
      required String idempotencyKey,
      Value<int?> localSequence,
      Value<String?> payloadHash,
      Value<DateTime?> recordedAtDevice,
      Value<String?> deviceTimezone,
      Value<int> rowid,
    });
typedef $$PatrolEventsTableUpdateCompanionBuilder =
    PatrolEventsCompanion Function({
      Value<String> id,
      Value<String> patrolSessionId,
      Value<String> checkpointId,
      Value<String> eventType,
      Value<int> sequenceOrder,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<double?> gpsAccuracyM,
      Value<String?> photoPath,
      Value<String?> photoSha256,
      Value<String?> selfiePath,
      Value<String?> selfieSha256,
      Value<String?> faceResult,
      Value<String?> faceLiveness,
      Value<String?> faceModelVersion,
      Value<DateTime> occurredAtDevice,
      Value<DateTime?> occurredAtServer,
      Value<DateTime?> syncedAt,
      Value<String> idempotencyKey,
      Value<int?> localSequence,
      Value<String?> payloadHash,
      Value<DateTime?> recordedAtDevice,
      Value<String?> deviceTimezone,
      Value<int> rowid,
    });

class $$PatrolEventsTableFilterComposer
    extends Composer<_$AppDatabase, $PatrolEventsTable> {
  $$PatrolEventsTableFilterComposer({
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

  ColumnFilters<String> get patrolSessionId => $composableBuilder(
    column: $table.patrolSessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sequenceOrder => $composableBuilder(
    column: $table.sequenceOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get gpsAccuracyM => $composableBuilder(
    column: $table.gpsAccuracyM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoSha256 => $composableBuilder(
    column: $table.photoSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selfiePath => $composableBuilder(
    column: $table.selfiePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selfieSha256 => $composableBuilder(
    column: $table.selfieSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get faceResult => $composableBuilder(
    column: $table.faceResult,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get faceLiveness => $composableBuilder(
    column: $table.faceLiveness,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get faceModelVersion => $composableBuilder(
    column: $table.faceModelVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAtDevice => $composableBuilder(
    column: $table.occurredAtDevice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAtServer => $composableBuilder(
    column: $table.occurredAtServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadHash => $composableBuilder(
    column: $table.payloadHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recordedAtDevice => $composableBuilder(
    column: $table.recordedAtDevice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceTimezone => $composableBuilder(
    column: $table.deviceTimezone,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PatrolEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $PatrolEventsTable> {
  $$PatrolEventsTableOrderingComposer({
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

  ColumnOrderings<String> get patrolSessionId => $composableBuilder(
    column: $table.patrolSessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sequenceOrder => $composableBuilder(
    column: $table.sequenceOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get gpsAccuracyM => $composableBuilder(
    column: $table.gpsAccuracyM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoSha256 => $composableBuilder(
    column: $table.photoSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selfiePath => $composableBuilder(
    column: $table.selfiePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selfieSha256 => $composableBuilder(
    column: $table.selfieSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get faceResult => $composableBuilder(
    column: $table.faceResult,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get faceLiveness => $composableBuilder(
    column: $table.faceLiveness,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get faceModelVersion => $composableBuilder(
    column: $table.faceModelVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAtDevice => $composableBuilder(
    column: $table.occurredAtDevice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAtServer => $composableBuilder(
    column: $table.occurredAtServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadHash => $composableBuilder(
    column: $table.payloadHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recordedAtDevice => $composableBuilder(
    column: $table.recordedAtDevice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceTimezone => $composableBuilder(
    column: $table.deviceTimezone,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PatrolEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PatrolEventsTable> {
  $$PatrolEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get patrolSessionId => $composableBuilder(
    column: $table.patrolSessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<int> get sequenceOrder => $composableBuilder(
    column: $table.sequenceOrder,
    builder: (column) => column,
  );

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<double> get gpsAccuracyM => $composableBuilder(
    column: $table.gpsAccuracyM,
    builder: (column) => column,
  );

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<String> get photoSha256 => $composableBuilder(
    column: $table.photoSha256,
    builder: (column) => column,
  );

  GeneratedColumn<String> get selfiePath => $composableBuilder(
    column: $table.selfiePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get selfieSha256 => $composableBuilder(
    column: $table.selfieSha256,
    builder: (column) => column,
  );

  GeneratedColumn<String> get faceResult => $composableBuilder(
    column: $table.faceResult,
    builder: (column) => column,
  );

  GeneratedColumn<String> get faceLiveness => $composableBuilder(
    column: $table.faceLiveness,
    builder: (column) => column,
  );

  GeneratedColumn<String> get faceModelVersion => $composableBuilder(
    column: $table.faceModelVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get occurredAtDevice => $composableBuilder(
    column: $table.occurredAtDevice,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get occurredAtServer => $composableBuilder(
    column: $table.occurredAtServer,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadHash => $composableBuilder(
    column: $table.payloadHash,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get recordedAtDevice => $composableBuilder(
    column: $table.recordedAtDevice,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceTimezone => $composableBuilder(
    column: $table.deviceTimezone,
    builder: (column) => column,
  );
}

class $$PatrolEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PatrolEventsTable,
          PatrolEvent,
          $$PatrolEventsTableFilterComposer,
          $$PatrolEventsTableOrderingComposer,
          $$PatrolEventsTableAnnotationComposer,
          $$PatrolEventsTableCreateCompanionBuilder,
          $$PatrolEventsTableUpdateCompanionBuilder,
          (
            PatrolEvent,
            BaseReferences<_$AppDatabase, $PatrolEventsTable, PatrolEvent>,
          ),
          PatrolEvent,
          PrefetchHooks Function()
        > {
  $$PatrolEventsTableTableManager(_$AppDatabase db, $PatrolEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PatrolEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PatrolEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PatrolEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> patrolSessionId = const Value.absent(),
                Value<String> checkpointId = const Value.absent(),
                Value<String> eventType = const Value.absent(),
                Value<int> sequenceOrder = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<double?> gpsAccuracyM = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String?> photoSha256 = const Value.absent(),
                Value<String?> selfiePath = const Value.absent(),
                Value<String?> selfieSha256 = const Value.absent(),
                Value<String?> faceResult = const Value.absent(),
                Value<String?> faceLiveness = const Value.absent(),
                Value<String?> faceModelVersion = const Value.absent(),
                Value<DateTime> occurredAtDevice = const Value.absent(),
                Value<DateTime?> occurredAtServer = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<int?> localSequence = const Value.absent(),
                Value<String?> payloadHash = const Value.absent(),
                Value<DateTime?> recordedAtDevice = const Value.absent(),
                Value<String?> deviceTimezone = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatrolEventsCompanion(
                id: id,
                patrolSessionId: patrolSessionId,
                checkpointId: checkpointId,
                eventType: eventType,
                sequenceOrder: sequenceOrder,
                latitude: latitude,
                longitude: longitude,
                gpsAccuracyM: gpsAccuracyM,
                photoPath: photoPath,
                photoSha256: photoSha256,
                selfiePath: selfiePath,
                selfieSha256: selfieSha256,
                faceResult: faceResult,
                faceLiveness: faceLiveness,
                faceModelVersion: faceModelVersion,
                occurredAtDevice: occurredAtDevice,
                occurredAtServer: occurredAtServer,
                syncedAt: syncedAt,
                idempotencyKey: idempotencyKey,
                localSequence: localSequence,
                payloadHash: payloadHash,
                recordedAtDevice: recordedAtDevice,
                deviceTimezone: deviceTimezone,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String patrolSessionId,
                required String checkpointId,
                required String eventType,
                required int sequenceOrder,
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<double?> gpsAccuracyM = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String?> photoSha256 = const Value.absent(),
                Value<String?> selfiePath = const Value.absent(),
                Value<String?> selfieSha256 = const Value.absent(),
                Value<String?> faceResult = const Value.absent(),
                Value<String?> faceLiveness = const Value.absent(),
                Value<String?> faceModelVersion = const Value.absent(),
                required DateTime occurredAtDevice,
                Value<DateTime?> occurredAtServer = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                required String idempotencyKey,
                Value<int?> localSequence = const Value.absent(),
                Value<String?> payloadHash = const Value.absent(),
                Value<DateTime?> recordedAtDevice = const Value.absent(),
                Value<String?> deviceTimezone = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatrolEventsCompanion.insert(
                id: id,
                patrolSessionId: patrolSessionId,
                checkpointId: checkpointId,
                eventType: eventType,
                sequenceOrder: sequenceOrder,
                latitude: latitude,
                longitude: longitude,
                gpsAccuracyM: gpsAccuracyM,
                photoPath: photoPath,
                photoSha256: photoSha256,
                selfiePath: selfiePath,
                selfieSha256: selfieSha256,
                faceResult: faceResult,
                faceLiveness: faceLiveness,
                faceModelVersion: faceModelVersion,
                occurredAtDevice: occurredAtDevice,
                occurredAtServer: occurredAtServer,
                syncedAt: syncedAt,
                idempotencyKey: idempotencyKey,
                localSequence: localSequence,
                payloadHash: payloadHash,
                recordedAtDevice: recordedAtDevice,
                deviceTimezone: deviceTimezone,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PatrolEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PatrolEventsTable,
      PatrolEvent,
      $$PatrolEventsTableFilterComposer,
      $$PatrolEventsTableOrderingComposer,
      $$PatrolEventsTableAnnotationComposer,
      $$PatrolEventsTableCreateCompanionBuilder,
      $$PatrolEventsTableUpdateCompanionBuilder,
      (
        PatrolEvent,
        BaseReferences<_$AppDatabase, $PatrolEventsTable, PatrolEvent>,
      ),
      PatrolEvent,
      PrefetchHooks Function()
    >;
typedef $$CheckpointsTableCreateCompanionBuilder =
    CheckpointsCompanion Function({
      required String id,
      required String zoneId,
      Value<String?> roomId,
      required String code,
      required String name,
      Value<bool> requiresPhoto,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<double?> gpsRadiusM,
      Value<bool> isActive,
      Value<String?> qrPublicKey,
      Value<int?> qrKeyVersion,
      Value<int?> qrValidityDays,
      Value<int?> qrGraceDays,
      Value<int> rowid,
    });
typedef $$CheckpointsTableUpdateCompanionBuilder =
    CheckpointsCompanion Function({
      Value<String> id,
      Value<String> zoneId,
      Value<String?> roomId,
      Value<String> code,
      Value<String> name,
      Value<bool> requiresPhoto,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<double?> gpsRadiusM,
      Value<bool> isActive,
      Value<String?> qrPublicKey,
      Value<int?> qrKeyVersion,
      Value<int?> qrValidityDays,
      Value<int?> qrGraceDays,
      Value<int> rowid,
    });

class $$CheckpointsTableFilterComposer
    extends Composer<_$AppDatabase, $CheckpointsTable> {
  $$CheckpointsTableFilterComposer({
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

  ColumnFilters<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get roomId => $composableBuilder(
    column: $table.roomId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get requiresPhoto => $composableBuilder(
    column: $table.requiresPhoto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get gpsRadiusM => $composableBuilder(
    column: $table.gpsRadiusM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get qrPublicKey => $composableBuilder(
    column: $table.qrPublicKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qrKeyVersion => $composableBuilder(
    column: $table.qrKeyVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qrValidityDays => $composableBuilder(
    column: $table.qrValidityDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qrGraceDays => $composableBuilder(
    column: $table.qrGraceDays,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckpointsTableOrderingComposer
    extends Composer<_$AppDatabase, $CheckpointsTable> {
  $$CheckpointsTableOrderingComposer({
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

  ColumnOrderings<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get roomId => $composableBuilder(
    column: $table.roomId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get requiresPhoto => $composableBuilder(
    column: $table.requiresPhoto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get gpsRadiusM => $composableBuilder(
    column: $table.gpsRadiusM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get qrPublicKey => $composableBuilder(
    column: $table.qrPublicKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qrKeyVersion => $composableBuilder(
    column: $table.qrKeyVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qrValidityDays => $composableBuilder(
    column: $table.qrValidityDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qrGraceDays => $composableBuilder(
    column: $table.qrGraceDays,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckpointsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CheckpointsTable> {
  $$CheckpointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get zoneId =>
      $composableBuilder(column: $table.zoneId, builder: (column) => column);

  GeneratedColumn<String> get roomId =>
      $composableBuilder(column: $table.roomId, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get requiresPhoto => $composableBuilder(
    column: $table.requiresPhoto,
    builder: (column) => column,
  );

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<double> get gpsRadiusM => $composableBuilder(
    column: $table.gpsRadiusM,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get qrPublicKey => $composableBuilder(
    column: $table.qrPublicKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get qrKeyVersion => $composableBuilder(
    column: $table.qrKeyVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get qrValidityDays => $composableBuilder(
    column: $table.qrValidityDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get qrGraceDays => $composableBuilder(
    column: $table.qrGraceDays,
    builder: (column) => column,
  );
}

class $$CheckpointsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CheckpointsTable,
          Checkpoint,
          $$CheckpointsTableFilterComposer,
          $$CheckpointsTableOrderingComposer,
          $$CheckpointsTableAnnotationComposer,
          $$CheckpointsTableCreateCompanionBuilder,
          $$CheckpointsTableUpdateCompanionBuilder,
          (
            Checkpoint,
            BaseReferences<_$AppDatabase, $CheckpointsTable, Checkpoint>,
          ),
          Checkpoint,
          PrefetchHooks Function()
        > {
  $$CheckpointsTableTableManager(_$AppDatabase db, $CheckpointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckpointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheckpointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheckpointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> zoneId = const Value.absent(),
                Value<String?> roomId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> requiresPhoto = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<double?> gpsRadiusM = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String?> qrPublicKey = const Value.absent(),
                Value<int?> qrKeyVersion = const Value.absent(),
                Value<int?> qrValidityDays = const Value.absent(),
                Value<int?> qrGraceDays = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CheckpointsCompanion(
                id: id,
                zoneId: zoneId,
                roomId: roomId,
                code: code,
                name: name,
                requiresPhoto: requiresPhoto,
                latitude: latitude,
                longitude: longitude,
                gpsRadiusM: gpsRadiusM,
                isActive: isActive,
                qrPublicKey: qrPublicKey,
                qrKeyVersion: qrKeyVersion,
                qrValidityDays: qrValidityDays,
                qrGraceDays: qrGraceDays,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String zoneId,
                Value<String?> roomId = const Value.absent(),
                required String code,
                required String name,
                Value<bool> requiresPhoto = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<double?> gpsRadiusM = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String?> qrPublicKey = const Value.absent(),
                Value<int?> qrKeyVersion = const Value.absent(),
                Value<int?> qrValidityDays = const Value.absent(),
                Value<int?> qrGraceDays = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CheckpointsCompanion.insert(
                id: id,
                zoneId: zoneId,
                roomId: roomId,
                code: code,
                name: name,
                requiresPhoto: requiresPhoto,
                latitude: latitude,
                longitude: longitude,
                gpsRadiusM: gpsRadiusM,
                isActive: isActive,
                qrPublicKey: qrPublicKey,
                qrKeyVersion: qrKeyVersion,
                qrValidityDays: qrValidityDays,
                qrGraceDays: qrGraceDays,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CheckpointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CheckpointsTable,
      Checkpoint,
      $$CheckpointsTableFilterComposer,
      $$CheckpointsTableOrderingComposer,
      $$CheckpointsTableAnnotationComposer,
      $$CheckpointsTableCreateCompanionBuilder,
      $$CheckpointsTableUpdateCompanionBuilder,
      (
        Checkpoint,
        BaseReferences<_$AppDatabase, $CheckpointsTable, Checkpoint>,
      ),
      Checkpoint,
      PrefetchHooks Function()
    >;
typedef $$ZonesTableCreateCompanionBuilder =
    ZonesCompanion Function({
      required String id,
      required String buildingId,
      required String code,
      required String name,
      Value<int> rowid,
    });
typedef $$ZonesTableUpdateCompanionBuilder =
    ZonesCompanion Function({
      Value<String> id,
      Value<String> buildingId,
      Value<String> code,
      Value<String> name,
      Value<int> rowid,
    });

class $$ZonesTableFilterComposer extends Composer<_$AppDatabase, $ZonesTable> {
  $$ZonesTableFilterComposer({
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

  ColumnFilters<String> get buildingId => $composableBuilder(
    column: $table.buildingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ZonesTableOrderingComposer
    extends Composer<_$AppDatabase, $ZonesTable> {
  $$ZonesTableOrderingComposer({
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

  ColumnOrderings<String> get buildingId => $composableBuilder(
    column: $table.buildingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ZonesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ZonesTable> {
  $$ZonesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get buildingId => $composableBuilder(
    column: $table.buildingId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);
}

class $$ZonesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ZonesTable,
          Zone,
          $$ZonesTableFilterComposer,
          $$ZonesTableOrderingComposer,
          $$ZonesTableAnnotationComposer,
          $$ZonesTableCreateCompanionBuilder,
          $$ZonesTableUpdateCompanionBuilder,
          (Zone, BaseReferences<_$AppDatabase, $ZonesTable, Zone>),
          Zone,
          PrefetchHooks Function()
        > {
  $$ZonesTableTableManager(_$AppDatabase db, $ZonesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ZonesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ZonesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ZonesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> buildingId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ZonesCompanion(
                id: id,
                buildingId: buildingId,
                code: code,
                name: name,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String buildingId,
                required String code,
                required String name,
                Value<int> rowid = const Value.absent(),
              }) => ZonesCompanion.insert(
                id: id,
                buildingId: buildingId,
                code: code,
                name: name,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ZonesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ZonesTable,
      Zone,
      $$ZonesTableFilterComposer,
      $$ZonesTableOrderingComposer,
      $$ZonesTableAnnotationComposer,
      $$ZonesTableCreateCompanionBuilder,
      $$ZonesTableUpdateCompanionBuilder,
      (Zone, BaseReferences<_$AppDatabase, $ZonesTable, Zone>),
      Zone,
      PrefetchHooks Function()
    >;
typedef $$BuildingsTableCreateCompanionBuilder =
    BuildingsCompanion Function({
      required String id,
      required String code,
      required String name,
      Value<int> rowid,
    });
typedef $$BuildingsTableUpdateCompanionBuilder =
    BuildingsCompanion Function({
      Value<String> id,
      Value<String> code,
      Value<String> name,
      Value<int> rowid,
    });

class $$BuildingsTableFilterComposer
    extends Composer<_$AppDatabase, $BuildingsTable> {
  $$BuildingsTableFilterComposer({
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

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BuildingsTableOrderingComposer
    extends Composer<_$AppDatabase, $BuildingsTable> {
  $$BuildingsTableOrderingComposer({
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

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BuildingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BuildingsTable> {
  $$BuildingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);
}

class $$BuildingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BuildingsTable,
          Building,
          $$BuildingsTableFilterComposer,
          $$BuildingsTableOrderingComposer,
          $$BuildingsTableAnnotationComposer,
          $$BuildingsTableCreateCompanionBuilder,
          $$BuildingsTableUpdateCompanionBuilder,
          (Building, BaseReferences<_$AppDatabase, $BuildingsTable, Building>),
          Building,
          PrefetchHooks Function()
        > {
  $$BuildingsTableTableManager(_$AppDatabase db, $BuildingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BuildingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BuildingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BuildingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BuildingsCompanion(
                id: id,
                code: code,
                name: name,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String code,
                required String name,
                Value<int> rowid = const Value.absent(),
              }) => BuildingsCompanion.insert(
                id: id,
                code: code,
                name: name,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BuildingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BuildingsTable,
      Building,
      $$BuildingsTableFilterComposer,
      $$BuildingsTableOrderingComposer,
      $$BuildingsTableAnnotationComposer,
      $$BuildingsTableCreateCompanionBuilder,
      $$BuildingsTableUpdateCompanionBuilder,
      (Building, BaseReferences<_$AppDatabase, $BuildingsTable, Building>),
      Building,
      PrefetchHooks Function()
    >;
typedef $$BuildingFloorsTableCreateCompanionBuilder =
    BuildingFloorsCompanion Function({
      required String id,
      required String buildingId,
      required String floorCode,
      required int floorNumber,
      required String name,
      Value<double?> elevationM,
      Value<double?> floorHeightM,
      Value<String> verificationStatus,
      Value<bool> isActive,
      Value<int> rowid,
    });
typedef $$BuildingFloorsTableUpdateCompanionBuilder =
    BuildingFloorsCompanion Function({
      Value<String> id,
      Value<String> buildingId,
      Value<String> floorCode,
      Value<int> floorNumber,
      Value<String> name,
      Value<double?> elevationM,
      Value<double?> floorHeightM,
      Value<String> verificationStatus,
      Value<bool> isActive,
      Value<int> rowid,
    });

class $$BuildingFloorsTableFilterComposer
    extends Composer<_$AppDatabase, $BuildingFloorsTable> {
  $$BuildingFloorsTableFilterComposer({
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

  ColumnFilters<String> get buildingId => $composableBuilder(
    column: $table.buildingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get floorCode => $composableBuilder(
    column: $table.floorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get floorNumber => $composableBuilder(
    column: $table.floorNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get elevationM => $composableBuilder(
    column: $table.elevationM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get floorHeightM => $composableBuilder(
    column: $table.floorHeightM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verificationStatus => $composableBuilder(
    column: $table.verificationStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BuildingFloorsTableOrderingComposer
    extends Composer<_$AppDatabase, $BuildingFloorsTable> {
  $$BuildingFloorsTableOrderingComposer({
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

  ColumnOrderings<String> get buildingId => $composableBuilder(
    column: $table.buildingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get floorCode => $composableBuilder(
    column: $table.floorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get floorNumber => $composableBuilder(
    column: $table.floorNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get elevationM => $composableBuilder(
    column: $table.elevationM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get floorHeightM => $composableBuilder(
    column: $table.floorHeightM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verificationStatus => $composableBuilder(
    column: $table.verificationStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BuildingFloorsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BuildingFloorsTable> {
  $$BuildingFloorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get buildingId => $composableBuilder(
    column: $table.buildingId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get floorCode =>
      $composableBuilder(column: $table.floorCode, builder: (column) => column);

  GeneratedColumn<int> get floorNumber => $composableBuilder(
    column: $table.floorNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get elevationM => $composableBuilder(
    column: $table.elevationM,
    builder: (column) => column,
  );

  GeneratedColumn<double> get floorHeightM => $composableBuilder(
    column: $table.floorHeightM,
    builder: (column) => column,
  );

  GeneratedColumn<String> get verificationStatus => $composableBuilder(
    column: $table.verificationStatus,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);
}

class $$BuildingFloorsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BuildingFloorsTable,
          BuildingFloor,
          $$BuildingFloorsTableFilterComposer,
          $$BuildingFloorsTableOrderingComposer,
          $$BuildingFloorsTableAnnotationComposer,
          $$BuildingFloorsTableCreateCompanionBuilder,
          $$BuildingFloorsTableUpdateCompanionBuilder,
          (
            BuildingFloor,
            BaseReferences<_$AppDatabase, $BuildingFloorsTable, BuildingFloor>,
          ),
          BuildingFloor,
          PrefetchHooks Function()
        > {
  $$BuildingFloorsTableTableManager(
    _$AppDatabase db,
    $BuildingFloorsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BuildingFloorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BuildingFloorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BuildingFloorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> buildingId = const Value.absent(),
                Value<String> floorCode = const Value.absent(),
                Value<int> floorNumber = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double?> elevationM = const Value.absent(),
                Value<double?> floorHeightM = const Value.absent(),
                Value<String> verificationStatus = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BuildingFloorsCompanion(
                id: id,
                buildingId: buildingId,
                floorCode: floorCode,
                floorNumber: floorNumber,
                name: name,
                elevationM: elevationM,
                floorHeightM: floorHeightM,
                verificationStatus: verificationStatus,
                isActive: isActive,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String buildingId,
                required String floorCode,
                required int floorNumber,
                required String name,
                Value<double?> elevationM = const Value.absent(),
                Value<double?> floorHeightM = const Value.absent(),
                Value<String> verificationStatus = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BuildingFloorsCompanion.insert(
                id: id,
                buildingId: buildingId,
                floorCode: floorCode,
                floorNumber: floorNumber,
                name: name,
                elevationM: elevationM,
                floorHeightM: floorHeightM,
                verificationStatus: verificationStatus,
                isActive: isActive,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BuildingFloorsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BuildingFloorsTable,
      BuildingFloor,
      $$BuildingFloorsTableFilterComposer,
      $$BuildingFloorsTableOrderingComposer,
      $$BuildingFloorsTableAnnotationComposer,
      $$BuildingFloorsTableCreateCompanionBuilder,
      $$BuildingFloorsTableUpdateCompanionBuilder,
      (
        BuildingFloor,
        BaseReferences<_$AppDatabase, $BuildingFloorsTable, BuildingFloor>,
      ),
      BuildingFloor,
      PrefetchHooks Function()
    >;
typedef $$BuildingRoomsTableCreateCompanionBuilder =
    BuildingRoomsCompanion Function({
      required String id,
      required String floorId,
      required String roomCode,
      required String name,
      Value<String> aliases,
      Value<String?> roomType,
      Value<double?> areaM2,
      Value<bool> isRestricted,
      Value<String> verificationStatus,
      Value<bool> isActive,
      Value<int> rowid,
    });
typedef $$BuildingRoomsTableUpdateCompanionBuilder =
    BuildingRoomsCompanion Function({
      Value<String> id,
      Value<String> floorId,
      Value<String> roomCode,
      Value<String> name,
      Value<String> aliases,
      Value<String?> roomType,
      Value<double?> areaM2,
      Value<bool> isRestricted,
      Value<String> verificationStatus,
      Value<bool> isActive,
      Value<int> rowid,
    });

class $$BuildingRoomsTableFilterComposer
    extends Composer<_$AppDatabase, $BuildingRoomsTable> {
  $$BuildingRoomsTableFilterComposer({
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

  ColumnFilters<String> get floorId => $composableBuilder(
    column: $table.floorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get roomCode => $composableBuilder(
    column: $table.roomCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aliases => $composableBuilder(
    column: $table.aliases,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get roomType => $composableBuilder(
    column: $table.roomType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get areaM2 => $composableBuilder(
    column: $table.areaM2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRestricted => $composableBuilder(
    column: $table.isRestricted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verificationStatus => $composableBuilder(
    column: $table.verificationStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BuildingRoomsTableOrderingComposer
    extends Composer<_$AppDatabase, $BuildingRoomsTable> {
  $$BuildingRoomsTableOrderingComposer({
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

  ColumnOrderings<String> get floorId => $composableBuilder(
    column: $table.floorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get roomCode => $composableBuilder(
    column: $table.roomCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aliases => $composableBuilder(
    column: $table.aliases,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get roomType => $composableBuilder(
    column: $table.roomType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get areaM2 => $composableBuilder(
    column: $table.areaM2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRestricted => $composableBuilder(
    column: $table.isRestricted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verificationStatus => $composableBuilder(
    column: $table.verificationStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BuildingRoomsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BuildingRoomsTable> {
  $$BuildingRoomsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get floorId =>
      $composableBuilder(column: $table.floorId, builder: (column) => column);

  GeneratedColumn<String> get roomCode =>
      $composableBuilder(column: $table.roomCode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get aliases =>
      $composableBuilder(column: $table.aliases, builder: (column) => column);

  GeneratedColumn<String> get roomType =>
      $composableBuilder(column: $table.roomType, builder: (column) => column);

  GeneratedColumn<double> get areaM2 =>
      $composableBuilder(column: $table.areaM2, builder: (column) => column);

  GeneratedColumn<bool> get isRestricted => $composableBuilder(
    column: $table.isRestricted,
    builder: (column) => column,
  );

  GeneratedColumn<String> get verificationStatus => $composableBuilder(
    column: $table.verificationStatus,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);
}

class $$BuildingRoomsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BuildingRoomsTable,
          BuildingRoom,
          $$BuildingRoomsTableFilterComposer,
          $$BuildingRoomsTableOrderingComposer,
          $$BuildingRoomsTableAnnotationComposer,
          $$BuildingRoomsTableCreateCompanionBuilder,
          $$BuildingRoomsTableUpdateCompanionBuilder,
          (
            BuildingRoom,
            BaseReferences<_$AppDatabase, $BuildingRoomsTable, BuildingRoom>,
          ),
          BuildingRoom,
          PrefetchHooks Function()
        > {
  $$BuildingRoomsTableTableManager(_$AppDatabase db, $BuildingRoomsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BuildingRoomsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BuildingRoomsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BuildingRoomsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> floorId = const Value.absent(),
                Value<String> roomCode = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> aliases = const Value.absent(),
                Value<String?> roomType = const Value.absent(),
                Value<double?> areaM2 = const Value.absent(),
                Value<bool> isRestricted = const Value.absent(),
                Value<String> verificationStatus = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BuildingRoomsCompanion(
                id: id,
                floorId: floorId,
                roomCode: roomCode,
                name: name,
                aliases: aliases,
                roomType: roomType,
                areaM2: areaM2,
                isRestricted: isRestricted,
                verificationStatus: verificationStatus,
                isActive: isActive,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String floorId,
                required String roomCode,
                required String name,
                Value<String> aliases = const Value.absent(),
                Value<String?> roomType = const Value.absent(),
                Value<double?> areaM2 = const Value.absent(),
                Value<bool> isRestricted = const Value.absent(),
                Value<String> verificationStatus = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BuildingRoomsCompanion.insert(
                id: id,
                floorId: floorId,
                roomCode: roomCode,
                name: name,
                aliases: aliases,
                roomType: roomType,
                areaM2: areaM2,
                isRestricted: isRestricted,
                verificationStatus: verificationStatus,
                isActive: isActive,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BuildingRoomsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BuildingRoomsTable,
      BuildingRoom,
      $$BuildingRoomsTableFilterComposer,
      $$BuildingRoomsTableOrderingComposer,
      $$BuildingRoomsTableAnnotationComposer,
      $$BuildingRoomsTableCreateCompanionBuilder,
      $$BuildingRoomsTableUpdateCompanionBuilder,
      (
        BuildingRoom,
        BaseReferences<_$AppDatabase, $BuildingRoomsTable, BuildingRoom>,
      ),
      BuildingRoom,
      PrefetchHooks Function()
    >;
typedef $$RoutesTableCreateCompanionBuilder =
    RoutesCompanion Function({
      required String id,
      required String code,
      required String name,
      required String sequenceMode,
      Value<int> selfieMin,
      Value<int> selfieMax,
      Value<String> selfieChallenges,
      Value<int> version,
      required String createdByUserId,
      Value<int> rowid,
    });
typedef $$RoutesTableUpdateCompanionBuilder =
    RoutesCompanion Function({
      Value<String> id,
      Value<String> code,
      Value<String> name,
      Value<String> sequenceMode,
      Value<int> selfieMin,
      Value<int> selfieMax,
      Value<String> selfieChallenges,
      Value<int> version,
      Value<String> createdByUserId,
      Value<int> rowid,
    });

class $$RoutesTableFilterComposer
    extends Composer<_$AppDatabase, $RoutesTable> {
  $$RoutesTableFilterComposer({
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

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sequenceMode => $composableBuilder(
    column: $table.sequenceMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get selfieMin => $composableBuilder(
    column: $table.selfieMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get selfieMax => $composableBuilder(
    column: $table.selfieMax,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selfieChallenges => $composableBuilder(
    column: $table.selfieChallenges,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdByUserId => $composableBuilder(
    column: $table.createdByUserId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RoutesTableOrderingComposer
    extends Composer<_$AppDatabase, $RoutesTable> {
  $$RoutesTableOrderingComposer({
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

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sequenceMode => $composableBuilder(
    column: $table.sequenceMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get selfieMin => $composableBuilder(
    column: $table.selfieMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get selfieMax => $composableBuilder(
    column: $table.selfieMax,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selfieChallenges => $composableBuilder(
    column: $table.selfieChallenges,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdByUserId => $composableBuilder(
    column: $table.createdByUserId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RoutesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RoutesTable> {
  $$RoutesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get sequenceMode => $composableBuilder(
    column: $table.sequenceMode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get selfieMin =>
      $composableBuilder(column: $table.selfieMin, builder: (column) => column);

  GeneratedColumn<int> get selfieMax =>
      $composableBuilder(column: $table.selfieMax, builder: (column) => column);

  GeneratedColumn<String> get selfieChallenges => $composableBuilder(
    column: $table.selfieChallenges,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get createdByUserId => $composableBuilder(
    column: $table.createdByUserId,
    builder: (column) => column,
  );
}

class $$RoutesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RoutesTable,
          Route,
          $$RoutesTableFilterComposer,
          $$RoutesTableOrderingComposer,
          $$RoutesTableAnnotationComposer,
          $$RoutesTableCreateCompanionBuilder,
          $$RoutesTableUpdateCompanionBuilder,
          (Route, BaseReferences<_$AppDatabase, $RoutesTable, Route>),
          Route,
          PrefetchHooks Function()
        > {
  $$RoutesTableTableManager(_$AppDatabase db, $RoutesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RoutesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RoutesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RoutesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> sequenceMode = const Value.absent(),
                Value<int> selfieMin = const Value.absent(),
                Value<int> selfieMax = const Value.absent(),
                Value<String> selfieChallenges = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> createdByUserId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutesCompanion(
                id: id,
                code: code,
                name: name,
                sequenceMode: sequenceMode,
                selfieMin: selfieMin,
                selfieMax: selfieMax,
                selfieChallenges: selfieChallenges,
                version: version,
                createdByUserId: createdByUserId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String code,
                required String name,
                required String sequenceMode,
                Value<int> selfieMin = const Value.absent(),
                Value<int> selfieMax = const Value.absent(),
                Value<String> selfieChallenges = const Value.absent(),
                Value<int> version = const Value.absent(),
                required String createdByUserId,
                Value<int> rowid = const Value.absent(),
              }) => RoutesCompanion.insert(
                id: id,
                code: code,
                name: name,
                sequenceMode: sequenceMode,
                selfieMin: selfieMin,
                selfieMax: selfieMax,
                selfieChallenges: selfieChallenges,
                version: version,
                createdByUserId: createdByUserId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RoutesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RoutesTable,
      Route,
      $$RoutesTableFilterComposer,
      $$RoutesTableOrderingComposer,
      $$RoutesTableAnnotationComposer,
      $$RoutesTableCreateCompanionBuilder,
      $$RoutesTableUpdateCompanionBuilder,
      (Route, BaseReferences<_$AppDatabase, $RoutesTable, Route>),
      Route,
      PrefetchHooks Function()
    >;
typedef $$RouteCheckpointsTableCreateCompanionBuilder =
    RouteCheckpointsCompanion Function({
      required String id,
      required String routeId,
      required String checkpointId,
      required int sequenceOrder,
      Value<bool> isRequired,
      Value<bool> photoRequired,
      Value<int> rowid,
    });
typedef $$RouteCheckpointsTableUpdateCompanionBuilder =
    RouteCheckpointsCompanion Function({
      Value<String> id,
      Value<String> routeId,
      Value<String> checkpointId,
      Value<int> sequenceOrder,
      Value<bool> isRequired,
      Value<bool> photoRequired,
      Value<int> rowid,
    });

class $$RouteCheckpointsTableFilterComposer
    extends Composer<_$AppDatabase, $RouteCheckpointsTable> {
  $$RouteCheckpointsTableFilterComposer({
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

  ColumnFilters<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sequenceOrder => $composableBuilder(
    column: $table.sequenceOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRequired => $composableBuilder(
    column: $table.isRequired,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get photoRequired => $composableBuilder(
    column: $table.photoRequired,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RouteCheckpointsTableOrderingComposer
    extends Composer<_$AppDatabase, $RouteCheckpointsTable> {
  $$RouteCheckpointsTableOrderingComposer({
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

  ColumnOrderings<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sequenceOrder => $composableBuilder(
    column: $table.sequenceOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRequired => $composableBuilder(
    column: $table.isRequired,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get photoRequired => $composableBuilder(
    column: $table.photoRequired,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RouteCheckpointsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RouteCheckpointsTable> {
  $$RouteCheckpointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get routeId =>
      $composableBuilder(column: $table.routeId, builder: (column) => column);

  GeneratedColumn<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sequenceOrder => $composableBuilder(
    column: $table.sequenceOrder,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isRequired => $composableBuilder(
    column: $table.isRequired,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get photoRequired => $composableBuilder(
    column: $table.photoRequired,
    builder: (column) => column,
  );
}

class $$RouteCheckpointsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RouteCheckpointsTable,
          RouteCheckpoint,
          $$RouteCheckpointsTableFilterComposer,
          $$RouteCheckpointsTableOrderingComposer,
          $$RouteCheckpointsTableAnnotationComposer,
          $$RouteCheckpointsTableCreateCompanionBuilder,
          $$RouteCheckpointsTableUpdateCompanionBuilder,
          (
            RouteCheckpoint,
            BaseReferences<
              _$AppDatabase,
              $RouteCheckpointsTable,
              RouteCheckpoint
            >,
          ),
          RouteCheckpoint,
          PrefetchHooks Function()
        > {
  $$RouteCheckpointsTableTableManager(
    _$AppDatabase db,
    $RouteCheckpointsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RouteCheckpointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RouteCheckpointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RouteCheckpointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> routeId = const Value.absent(),
                Value<String> checkpointId = const Value.absent(),
                Value<int> sequenceOrder = const Value.absent(),
                Value<bool> isRequired = const Value.absent(),
                Value<bool> photoRequired = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RouteCheckpointsCompanion(
                id: id,
                routeId: routeId,
                checkpointId: checkpointId,
                sequenceOrder: sequenceOrder,
                isRequired: isRequired,
                photoRequired: photoRequired,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String routeId,
                required String checkpointId,
                required int sequenceOrder,
                Value<bool> isRequired = const Value.absent(),
                Value<bool> photoRequired = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RouteCheckpointsCompanion.insert(
                id: id,
                routeId: routeId,
                checkpointId: checkpointId,
                sequenceOrder: sequenceOrder,
                isRequired: isRequired,
                photoRequired: photoRequired,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RouteCheckpointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RouteCheckpointsTable,
      RouteCheckpoint,
      $$RouteCheckpointsTableFilterComposer,
      $$RouteCheckpointsTableOrderingComposer,
      $$RouteCheckpointsTableAnnotationComposer,
      $$RouteCheckpointsTableCreateCompanionBuilder,
      $$RouteCheckpointsTableUpdateCompanionBuilder,
      (
        RouteCheckpoint,
        BaseReferences<_$AppDatabase, $RouteCheckpointsTable, RouteCheckpoint>,
      ),
      RouteCheckpoint,
      PrefetchHooks Function()
    >;
typedef $$ShiftsTableCreateCompanionBuilder =
    ShiftsCompanion Function({
      required String id,
      required String code,
      required String name,
      required String startsAt,
      required String endsAt,
      Value<int> rowid,
    });
typedef $$ShiftsTableUpdateCompanionBuilder =
    ShiftsCompanion Function({
      Value<String> id,
      Value<String> code,
      Value<String> name,
      Value<String> startsAt,
      Value<String> endsAt,
      Value<int> rowid,
    });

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

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnFilters(column),
  );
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

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endsAt => $composableBuilder(
    column: $table.endsAt,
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

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get startsAt =>
      $composableBuilder(column: $table.startsAt, builder: (column) => column);

  GeneratedColumn<String> get endsAt =>
      $composableBuilder(column: $table.endsAt, builder: (column) => column);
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
          (Shift, BaseReferences<_$AppDatabase, $ShiftsTable, Shift>),
          Shift,
          PrefetchHooks Function()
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
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> startsAt = const Value.absent(),
                Value<String> endsAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShiftsCompanion(
                id: id,
                code: code,
                name: name,
                startsAt: startsAt,
                endsAt: endsAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String code,
                required String name,
                required String startsAt,
                required String endsAt,
                Value<int> rowid = const Value.absent(),
              }) => ShiftsCompanion.insert(
                id: id,
                code: code,
                name: name,
                startsAt: startsAt,
                endsAt: endsAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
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
      (Shift, BaseReferences<_$AppDatabase, $ShiftsTable, Shift>),
      Shift,
      PrefetchHooks Function()
    >;
typedef $$SchedulesTableCreateCompanionBuilder =
    SchedulesCompanion Function({
      required String id,
      required String shiftId,
      required DateTime dutyDate,
      required DateTime startsAt,
      required DateTime endsAt,
      Value<int> earlyStartMinutes,
      Value<int> lateGraceMinutes,
      required String status,
      required String createdByUserId,
      Value<int> version,
      Value<int> rowid,
    });
typedef $$SchedulesTableUpdateCompanionBuilder =
    SchedulesCompanion Function({
      Value<String> id,
      Value<String> shiftId,
      Value<DateTime> dutyDate,
      Value<DateTime> startsAt,
      Value<DateTime> endsAt,
      Value<int> earlyStartMinutes,
      Value<int> lateGraceMinutes,
      Value<String> status,
      Value<String> createdByUserId,
      Value<int> version,
      Value<int> rowid,
    });

class $$SchedulesTableFilterComposer
    extends Composer<_$AppDatabase, $SchedulesTable> {
  $$SchedulesTableFilterComposer({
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

  ColumnFilters<String> get shiftId => $composableBuilder(
    column: $table.shiftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dutyDate => $composableBuilder(
    column: $table.dutyDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get earlyStartMinutes => $composableBuilder(
    column: $table.earlyStartMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lateGraceMinutes => $composableBuilder(
    column: $table.lateGraceMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdByUserId => $composableBuilder(
    column: $table.createdByUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SchedulesTableOrderingComposer
    extends Composer<_$AppDatabase, $SchedulesTable> {
  $$SchedulesTableOrderingComposer({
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

  ColumnOrderings<String> get shiftId => $composableBuilder(
    column: $table.shiftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dutyDate => $composableBuilder(
    column: $table.dutyDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get earlyStartMinutes => $composableBuilder(
    column: $table.earlyStartMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lateGraceMinutes => $composableBuilder(
    column: $table.lateGraceMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdByUserId => $composableBuilder(
    column: $table.createdByUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SchedulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SchedulesTable> {
  $$SchedulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get shiftId =>
      $composableBuilder(column: $table.shiftId, builder: (column) => column);

  GeneratedColumn<DateTime> get dutyDate =>
      $composableBuilder(column: $table.dutyDate, builder: (column) => column);

  GeneratedColumn<DateTime> get startsAt =>
      $composableBuilder(column: $table.startsAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endsAt =>
      $composableBuilder(column: $table.endsAt, builder: (column) => column);

  GeneratedColumn<int> get earlyStartMinutes => $composableBuilder(
    column: $table.earlyStartMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lateGraceMinutes => $composableBuilder(
    column: $table.lateGraceMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get createdByUserId => $composableBuilder(
    column: $table.createdByUserId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);
}

class $$SchedulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SchedulesTable,
          Schedule,
          $$SchedulesTableFilterComposer,
          $$SchedulesTableOrderingComposer,
          $$SchedulesTableAnnotationComposer,
          $$SchedulesTableCreateCompanionBuilder,
          $$SchedulesTableUpdateCompanionBuilder,
          (Schedule, BaseReferences<_$AppDatabase, $SchedulesTable, Schedule>),
          Schedule,
          PrefetchHooks Function()
        > {
  $$SchedulesTableTableManager(_$AppDatabase db, $SchedulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SchedulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SchedulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SchedulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> shiftId = const Value.absent(),
                Value<DateTime> dutyDate = const Value.absent(),
                Value<DateTime> startsAt = const Value.absent(),
                Value<DateTime> endsAt = const Value.absent(),
                Value<int> earlyStartMinutes = const Value.absent(),
                Value<int> lateGraceMinutes = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> createdByUserId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SchedulesCompanion(
                id: id,
                shiftId: shiftId,
                dutyDate: dutyDate,
                startsAt: startsAt,
                endsAt: endsAt,
                earlyStartMinutes: earlyStartMinutes,
                lateGraceMinutes: lateGraceMinutes,
                status: status,
                createdByUserId: createdByUserId,
                version: version,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String shiftId,
                required DateTime dutyDate,
                required DateTime startsAt,
                required DateTime endsAt,
                Value<int> earlyStartMinutes = const Value.absent(),
                Value<int> lateGraceMinutes = const Value.absent(),
                required String status,
                required String createdByUserId,
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SchedulesCompanion.insert(
                id: id,
                shiftId: shiftId,
                dutyDate: dutyDate,
                startsAt: startsAt,
                endsAt: endsAt,
                earlyStartMinutes: earlyStartMinutes,
                lateGraceMinutes: lateGraceMinutes,
                status: status,
                createdByUserId: createdByUserId,
                version: version,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SchedulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SchedulesTable,
      Schedule,
      $$SchedulesTableFilterComposer,
      $$SchedulesTableOrderingComposer,
      $$SchedulesTableAnnotationComposer,
      $$SchedulesTableCreateCompanionBuilder,
      $$SchedulesTableUpdateCompanionBuilder,
      (Schedule, BaseReferences<_$AppDatabase, $SchedulesTable, Schedule>),
      Schedule,
      PrefetchHooks Function()
    >;
typedef $$AssignmentsTableCreateCompanionBuilder =
    AssignmentsCompanion Function({
      required String id,
      required String scheduleId,
      required String guardUserId,
      required String routeId,
      required DateTime windowStartAt,
      required DateTime windowEndAt,
      Value<int> expectedPatrolCount,
      required String status,
      Value<int> rowid,
    });
typedef $$AssignmentsTableUpdateCompanionBuilder =
    AssignmentsCompanion Function({
      Value<String> id,
      Value<String> scheduleId,
      Value<String> guardUserId,
      Value<String> routeId,
      Value<DateTime> windowStartAt,
      Value<DateTime> windowEndAt,
      Value<int> expectedPatrolCount,
      Value<String> status,
      Value<int> rowid,
    });

class $$AssignmentsTableFilterComposer
    extends Composer<_$AppDatabase, $AssignmentsTable> {
  $$AssignmentsTableFilterComposer({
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

  ColumnFilters<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get guardUserId => $composableBuilder(
    column: $table.guardUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get windowStartAt => $composableBuilder(
    column: $table.windowStartAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get windowEndAt => $composableBuilder(
    column: $table.windowEndAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedPatrolCount => $composableBuilder(
    column: $table.expectedPatrolCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AssignmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $AssignmentsTable> {
  $$AssignmentsTableOrderingComposer({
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

  ColumnOrderings<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get guardUserId => $composableBuilder(
    column: $table.guardUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get windowStartAt => $composableBuilder(
    column: $table.windowStartAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get windowEndAt => $composableBuilder(
    column: $table.windowEndAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedPatrolCount => $composableBuilder(
    column: $table.expectedPatrolCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AssignmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AssignmentsTable> {
  $$AssignmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get guardUserId => $composableBuilder(
    column: $table.guardUserId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get routeId =>
      $composableBuilder(column: $table.routeId, builder: (column) => column);

  GeneratedColumn<DateTime> get windowStartAt => $composableBuilder(
    column: $table.windowStartAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get windowEndAt => $composableBuilder(
    column: $table.windowEndAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expectedPatrolCount => $composableBuilder(
    column: $table.expectedPatrolCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$AssignmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AssignmentsTable,
          Assignment,
          $$AssignmentsTableFilterComposer,
          $$AssignmentsTableOrderingComposer,
          $$AssignmentsTableAnnotationComposer,
          $$AssignmentsTableCreateCompanionBuilder,
          $$AssignmentsTableUpdateCompanionBuilder,
          (
            Assignment,
            BaseReferences<_$AppDatabase, $AssignmentsTable, Assignment>,
          ),
          Assignment,
          PrefetchHooks Function()
        > {
  $$AssignmentsTableTableManager(_$AppDatabase db, $AssignmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AssignmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AssignmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AssignmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> scheduleId = const Value.absent(),
                Value<String> guardUserId = const Value.absent(),
                Value<String> routeId = const Value.absent(),
                Value<DateTime> windowStartAt = const Value.absent(),
                Value<DateTime> windowEndAt = const Value.absent(),
                Value<int> expectedPatrolCount = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AssignmentsCompanion(
                id: id,
                scheduleId: scheduleId,
                guardUserId: guardUserId,
                routeId: routeId,
                windowStartAt: windowStartAt,
                windowEndAt: windowEndAt,
                expectedPatrolCount: expectedPatrolCount,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String scheduleId,
                required String guardUserId,
                required String routeId,
                required DateTime windowStartAt,
                required DateTime windowEndAt,
                Value<int> expectedPatrolCount = const Value.absent(),
                required String status,
                Value<int> rowid = const Value.absent(),
              }) => AssignmentsCompanion.insert(
                id: id,
                scheduleId: scheduleId,
                guardUserId: guardUserId,
                routeId: routeId,
                windowStartAt: windowStartAt,
                windowEndAt: windowEndAt,
                expectedPatrolCount: expectedPatrolCount,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AssignmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AssignmentsTable,
      Assignment,
      $$AssignmentsTableFilterComposer,
      $$AssignmentsTableOrderingComposer,
      $$AssignmentsTableAnnotationComposer,
      $$AssignmentsTableCreateCompanionBuilder,
      $$AssignmentsTableUpdateCompanionBuilder,
      (
        Assignment,
        BaseReferences<_$AppDatabase, $AssignmentsTable, Assignment>,
      ),
      Assignment,
      PrefetchHooks Function()
    >;
typedef $$AssignmentRoutesTableCreateCompanionBuilder =
    AssignmentRoutesCompanion Function({
      required String assignmentId,
      required String routeId,
      required String routeName,
      Value<int> expectedPatrolCount,
      Value<int> sortOrder,
      Value<int> rowid,
    });
typedef $$AssignmentRoutesTableUpdateCompanionBuilder =
    AssignmentRoutesCompanion Function({
      Value<String> assignmentId,
      Value<String> routeId,
      Value<String> routeName,
      Value<int> expectedPatrolCount,
      Value<int> sortOrder,
      Value<int> rowid,
    });

class $$AssignmentRoutesTableFilterComposer
    extends Composer<_$AppDatabase, $AssignmentRoutesTable> {
  $$AssignmentRoutesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get assignmentId => $composableBuilder(
    column: $table.assignmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routeName => $composableBuilder(
    column: $table.routeName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedPatrolCount => $composableBuilder(
    column: $table.expectedPatrolCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AssignmentRoutesTableOrderingComposer
    extends Composer<_$AppDatabase, $AssignmentRoutesTable> {
  $$AssignmentRoutesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get assignmentId => $composableBuilder(
    column: $table.assignmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routeName => $composableBuilder(
    column: $table.routeName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedPatrolCount => $composableBuilder(
    column: $table.expectedPatrolCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AssignmentRoutesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AssignmentRoutesTable> {
  $$AssignmentRoutesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get assignmentId => $composableBuilder(
    column: $table.assignmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get routeId =>
      $composableBuilder(column: $table.routeId, builder: (column) => column);

  GeneratedColumn<String> get routeName =>
      $composableBuilder(column: $table.routeName, builder: (column) => column);

  GeneratedColumn<int> get expectedPatrolCount => $composableBuilder(
    column: $table.expectedPatrolCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);
}

class $$AssignmentRoutesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AssignmentRoutesTable,
          AssignmentRoute,
          $$AssignmentRoutesTableFilterComposer,
          $$AssignmentRoutesTableOrderingComposer,
          $$AssignmentRoutesTableAnnotationComposer,
          $$AssignmentRoutesTableCreateCompanionBuilder,
          $$AssignmentRoutesTableUpdateCompanionBuilder,
          (
            AssignmentRoute,
            BaseReferences<
              _$AppDatabase,
              $AssignmentRoutesTable,
              AssignmentRoute
            >,
          ),
          AssignmentRoute,
          PrefetchHooks Function()
        > {
  $$AssignmentRoutesTableTableManager(
    _$AppDatabase db,
    $AssignmentRoutesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AssignmentRoutesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AssignmentRoutesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AssignmentRoutesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> assignmentId = const Value.absent(),
                Value<String> routeId = const Value.absent(),
                Value<String> routeName = const Value.absent(),
                Value<int> expectedPatrolCount = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AssignmentRoutesCompanion(
                assignmentId: assignmentId,
                routeId: routeId,
                routeName: routeName,
                expectedPatrolCount: expectedPatrolCount,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String assignmentId,
                required String routeId,
                required String routeName,
                Value<int> expectedPatrolCount = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AssignmentRoutesCompanion.insert(
                assignmentId: assignmentId,
                routeId: routeId,
                routeName: routeName,
                expectedPatrolCount: expectedPatrolCount,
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

typedef $$AssignmentRoutesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AssignmentRoutesTable,
      AssignmentRoute,
      $$AssignmentRoutesTableFilterComposer,
      $$AssignmentRoutesTableOrderingComposer,
      $$AssignmentRoutesTableAnnotationComposer,
      $$AssignmentRoutesTableCreateCompanionBuilder,
      $$AssignmentRoutesTableUpdateCompanionBuilder,
      (
        AssignmentRoute,
        BaseReferences<_$AppDatabase, $AssignmentRoutesTable, AssignmentRoute>,
      ),
      AssignmentRoute,
      PrefetchHooks Function()
    >;
typedef $$IncidentsTableCreateCompanionBuilder =
    IncidentsCompanion Function({
      required String id,
      Value<String?> reportNumber,
      required String title,
      required String description,
      required String status,
      Value<String?> priorityId,
      Value<String?> categoryId,
      required String reporterUserId,
      Value<String?> reporterName,
      Value<String?> dutySessionId,
      Value<String?> patrolSessionId,
      Value<String?> checkpointId,
      Value<String?> buildingId,
      Value<String?> zoneId,
      Value<String?> roomId,
      Value<DateTime?> occurredAtDevice,
      Value<DateTime?> reportedAtDevice,
      Value<DateTime?> receivedAtServer,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<double?> gpsAccuracyM,
      Value<DateTime?> resolvedAt,
      Value<DateTime?> closedAt,
      Value<String> acknowledgementState,
      Value<bool> canAcknowledge,
      Value<DateTime?> acknowledgedAtDevice,
      Value<String?> acknowledgementError,
      Value<int> rowid,
    });
typedef $$IncidentsTableUpdateCompanionBuilder =
    IncidentsCompanion Function({
      Value<String> id,
      Value<String?> reportNumber,
      Value<String> title,
      Value<String> description,
      Value<String> status,
      Value<String?> priorityId,
      Value<String?> categoryId,
      Value<String> reporterUserId,
      Value<String?> reporterName,
      Value<String?> dutySessionId,
      Value<String?> patrolSessionId,
      Value<String?> checkpointId,
      Value<String?> buildingId,
      Value<String?> zoneId,
      Value<String?> roomId,
      Value<DateTime?> occurredAtDevice,
      Value<DateTime?> reportedAtDevice,
      Value<DateTime?> receivedAtServer,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<double?> gpsAccuracyM,
      Value<DateTime?> resolvedAt,
      Value<DateTime?> closedAt,
      Value<String> acknowledgementState,
      Value<bool> canAcknowledge,
      Value<DateTime?> acknowledgedAtDevice,
      Value<String?> acknowledgementError,
      Value<int> rowid,
    });

class $$IncidentsTableFilterComposer
    extends Composer<_$AppDatabase, $IncidentsTable> {
  $$IncidentsTableFilterComposer({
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

  ColumnFilters<String> get reportNumber => $composableBuilder(
    column: $table.reportNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priorityId => $composableBuilder(
    column: $table.priorityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reporterUserId => $composableBuilder(
    column: $table.reporterUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reporterName => $composableBuilder(
    column: $table.reporterName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dutySessionId => $composableBuilder(
    column: $table.dutySessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patrolSessionId => $composableBuilder(
    column: $table.patrolSessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get buildingId => $composableBuilder(
    column: $table.buildingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get roomId => $composableBuilder(
    column: $table.roomId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAtDevice => $composableBuilder(
    column: $table.occurredAtDevice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reportedAtDevice => $composableBuilder(
    column: $table.reportedAtDevice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get receivedAtServer => $composableBuilder(
    column: $table.receivedAtServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get gpsAccuracyM => $composableBuilder(
    column: $table.gpsAccuracyM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acknowledgementState => $composableBuilder(
    column: $table.acknowledgementState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get canAcknowledge => $composableBuilder(
    column: $table.canAcknowledge,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get acknowledgedAtDevice => $composableBuilder(
    column: $table.acknowledgedAtDevice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acknowledgementError => $composableBuilder(
    column: $table.acknowledgementError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IncidentsTableOrderingComposer
    extends Composer<_$AppDatabase, $IncidentsTable> {
  $$IncidentsTableOrderingComposer({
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

  ColumnOrderings<String> get reportNumber => $composableBuilder(
    column: $table.reportNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priorityId => $composableBuilder(
    column: $table.priorityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reporterUserId => $composableBuilder(
    column: $table.reporterUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reporterName => $composableBuilder(
    column: $table.reporterName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dutySessionId => $composableBuilder(
    column: $table.dutySessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patrolSessionId => $composableBuilder(
    column: $table.patrolSessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get buildingId => $composableBuilder(
    column: $table.buildingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get roomId => $composableBuilder(
    column: $table.roomId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAtDevice => $composableBuilder(
    column: $table.occurredAtDevice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reportedAtDevice => $composableBuilder(
    column: $table.reportedAtDevice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get receivedAtServer => $composableBuilder(
    column: $table.receivedAtServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get gpsAccuracyM => $composableBuilder(
    column: $table.gpsAccuracyM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acknowledgementState => $composableBuilder(
    column: $table.acknowledgementState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get canAcknowledge => $composableBuilder(
    column: $table.canAcknowledge,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get acknowledgedAtDevice => $composableBuilder(
    column: $table.acknowledgedAtDevice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acknowledgementError => $composableBuilder(
    column: $table.acknowledgementError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IncidentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $IncidentsTable> {
  $$IncidentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get reportNumber => $composableBuilder(
    column: $table.reportNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get priorityId => $composableBuilder(
    column: $table.priorityId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reporterUserId => $composableBuilder(
    column: $table.reporterUserId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reporterName => $composableBuilder(
    column: $table.reporterName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dutySessionId => $composableBuilder(
    column: $table.dutySessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get patrolSessionId => $composableBuilder(
    column: $table.patrolSessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get buildingId => $composableBuilder(
    column: $table.buildingId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get zoneId =>
      $composableBuilder(column: $table.zoneId, builder: (column) => column);

  GeneratedColumn<String> get roomId =>
      $composableBuilder(column: $table.roomId, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAtDevice => $composableBuilder(
    column: $table.occurredAtDevice,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get reportedAtDevice => $composableBuilder(
    column: $table.reportedAtDevice,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get receivedAtServer => $composableBuilder(
    column: $table.receivedAtServer,
    builder: (column) => column,
  );

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<double> get gpsAccuracyM => $composableBuilder(
    column: $table.gpsAccuracyM,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => column);

  GeneratedColumn<String> get acknowledgementState => $composableBuilder(
    column: $table.acknowledgementState,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get canAcknowledge => $composableBuilder(
    column: $table.canAcknowledge,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get acknowledgedAtDevice => $composableBuilder(
    column: $table.acknowledgedAtDevice,
    builder: (column) => column,
  );

  GeneratedColumn<String> get acknowledgementError => $composableBuilder(
    column: $table.acknowledgementError,
    builder: (column) => column,
  );
}

class $$IncidentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IncidentsTable,
          Incident,
          $$IncidentsTableFilterComposer,
          $$IncidentsTableOrderingComposer,
          $$IncidentsTableAnnotationComposer,
          $$IncidentsTableCreateCompanionBuilder,
          $$IncidentsTableUpdateCompanionBuilder,
          (Incident, BaseReferences<_$AppDatabase, $IncidentsTable, Incident>),
          Incident,
          PrefetchHooks Function()
        > {
  $$IncidentsTableTableManager(_$AppDatabase db, $IncidentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IncidentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IncidentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IncidentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> reportNumber = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> priorityId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String> reporterUserId = const Value.absent(),
                Value<String?> reporterName = const Value.absent(),
                Value<String?> dutySessionId = const Value.absent(),
                Value<String?> patrolSessionId = const Value.absent(),
                Value<String?> checkpointId = const Value.absent(),
                Value<String?> buildingId = const Value.absent(),
                Value<String?> zoneId = const Value.absent(),
                Value<String?> roomId = const Value.absent(),
                Value<DateTime?> occurredAtDevice = const Value.absent(),
                Value<DateTime?> reportedAtDevice = const Value.absent(),
                Value<DateTime?> receivedAtServer = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<double?> gpsAccuracyM = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<String> acknowledgementState = const Value.absent(),
                Value<bool> canAcknowledge = const Value.absent(),
                Value<DateTime?> acknowledgedAtDevice = const Value.absent(),
                Value<String?> acknowledgementError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IncidentsCompanion(
                id: id,
                reportNumber: reportNumber,
                title: title,
                description: description,
                status: status,
                priorityId: priorityId,
                categoryId: categoryId,
                reporterUserId: reporterUserId,
                reporterName: reporterName,
                dutySessionId: dutySessionId,
                patrolSessionId: patrolSessionId,
                checkpointId: checkpointId,
                buildingId: buildingId,
                zoneId: zoneId,
                roomId: roomId,
                occurredAtDevice: occurredAtDevice,
                reportedAtDevice: reportedAtDevice,
                receivedAtServer: receivedAtServer,
                latitude: latitude,
                longitude: longitude,
                gpsAccuracyM: gpsAccuracyM,
                resolvedAt: resolvedAt,
                closedAt: closedAt,
                acknowledgementState: acknowledgementState,
                canAcknowledge: canAcknowledge,
                acknowledgedAtDevice: acknowledgedAtDevice,
                acknowledgementError: acknowledgementError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> reportNumber = const Value.absent(),
                required String title,
                required String description,
                required String status,
                Value<String?> priorityId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                required String reporterUserId,
                Value<String?> reporterName = const Value.absent(),
                Value<String?> dutySessionId = const Value.absent(),
                Value<String?> patrolSessionId = const Value.absent(),
                Value<String?> checkpointId = const Value.absent(),
                Value<String?> buildingId = const Value.absent(),
                Value<String?> zoneId = const Value.absent(),
                Value<String?> roomId = const Value.absent(),
                Value<DateTime?> occurredAtDevice = const Value.absent(),
                Value<DateTime?> reportedAtDevice = const Value.absent(),
                Value<DateTime?> receivedAtServer = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<double?> gpsAccuracyM = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<String> acknowledgementState = const Value.absent(),
                Value<bool> canAcknowledge = const Value.absent(),
                Value<DateTime?> acknowledgedAtDevice = const Value.absent(),
                Value<String?> acknowledgementError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IncidentsCompanion.insert(
                id: id,
                reportNumber: reportNumber,
                title: title,
                description: description,
                status: status,
                priorityId: priorityId,
                categoryId: categoryId,
                reporterUserId: reporterUserId,
                reporterName: reporterName,
                dutySessionId: dutySessionId,
                patrolSessionId: patrolSessionId,
                checkpointId: checkpointId,
                buildingId: buildingId,
                zoneId: zoneId,
                roomId: roomId,
                occurredAtDevice: occurredAtDevice,
                reportedAtDevice: reportedAtDevice,
                receivedAtServer: receivedAtServer,
                latitude: latitude,
                longitude: longitude,
                gpsAccuracyM: gpsAccuracyM,
                resolvedAt: resolvedAt,
                closedAt: closedAt,
                acknowledgementState: acknowledgementState,
                canAcknowledge: canAcknowledge,
                acknowledgedAtDevice: acknowledgedAtDevice,
                acknowledgementError: acknowledgementError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IncidentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IncidentsTable,
      Incident,
      $$IncidentsTableFilterComposer,
      $$IncidentsTableOrderingComposer,
      $$IncidentsTableAnnotationComposer,
      $$IncidentsTableCreateCompanionBuilder,
      $$IncidentsTableUpdateCompanionBuilder,
      (Incident, BaseReferences<_$AppDatabase, $IncidentsTable, Incident>),
      Incident,
      PrefetchHooks Function()
    >;
typedef $$IncidentPrioritiesTableCreateCompanionBuilder =
    IncidentPrioritiesCompanion Function({
      required String id,
      required String code,
      required String name,
      Value<String?> color,
      required int sortOrder,
      Value<DateTime?> createdAt,
      Value<int> rowid,
    });
typedef $$IncidentPrioritiesTableUpdateCompanionBuilder =
    IncidentPrioritiesCompanion Function({
      Value<String> id,
      Value<String> code,
      Value<String> name,
      Value<String?> color,
      Value<int> sortOrder,
      Value<DateTime?> createdAt,
      Value<int> rowid,
    });

class $$IncidentPrioritiesTableFilterComposer
    extends Composer<_$AppDatabase, $IncidentPrioritiesTable> {
  $$IncidentPrioritiesTableFilterComposer({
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

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IncidentPrioritiesTableOrderingComposer
    extends Composer<_$AppDatabase, $IncidentPrioritiesTable> {
  $$IncidentPrioritiesTableOrderingComposer({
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

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IncidentPrioritiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $IncidentPrioritiesTable> {
  $$IncidentPrioritiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$IncidentPrioritiesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IncidentPrioritiesTable,
          IncidentPriority,
          $$IncidentPrioritiesTableFilterComposer,
          $$IncidentPrioritiesTableOrderingComposer,
          $$IncidentPrioritiesTableAnnotationComposer,
          $$IncidentPrioritiesTableCreateCompanionBuilder,
          $$IncidentPrioritiesTableUpdateCompanionBuilder,
          (
            IncidentPriority,
            BaseReferences<
              _$AppDatabase,
              $IncidentPrioritiesTable,
              IncidentPriority
            >,
          ),
          IncidentPriority,
          PrefetchHooks Function()
        > {
  $$IncidentPrioritiesTableTableManager(
    _$AppDatabase db,
    $IncidentPrioritiesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IncidentPrioritiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IncidentPrioritiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IncidentPrioritiesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IncidentPrioritiesCompanion(
                id: id,
                code: code,
                name: name,
                color: color,
                sortOrder: sortOrder,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String code,
                required String name,
                Value<String?> color = const Value.absent(),
                required int sortOrder,
                Value<DateTime?> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IncidentPrioritiesCompanion.insert(
                id: id,
                code: code,
                name: name,
                color: color,
                sortOrder: sortOrder,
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

typedef $$IncidentPrioritiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IncidentPrioritiesTable,
      IncidentPriority,
      $$IncidentPrioritiesTableFilterComposer,
      $$IncidentPrioritiesTableOrderingComposer,
      $$IncidentPrioritiesTableAnnotationComposer,
      $$IncidentPrioritiesTableCreateCompanionBuilder,
      $$IncidentPrioritiesTableUpdateCompanionBuilder,
      (
        IncidentPriority,
        BaseReferences<
          _$AppDatabase,
          $IncidentPrioritiesTable,
          IncidentPriority
        >,
      ),
      IncidentPriority,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder =
    OutboxCompanion Function({
      required String id,
      required String eventType,
      required String payloadJson,
      required String idempotencyKey,
      Value<String> status,
      Value<int> attempts,
      Value<String?> lastError,
      Value<String?> errorCode,
      Value<DateTime?> archivedAt,
      Value<String?> archiveReason,
      required DateTime createdAt,
      Value<DateTime?> sentAt,
      Value<int?> localSequence,
      Value<String?> payloadHash,
      Value<DateTime?> recordedAtDevice,
      Value<String?> deviceTimezone,
      Value<int> schemaVersion,
      Value<String?> syncBatchId,
      Value<int> rowid,
    });
typedef $$OutboxTableUpdateCompanionBuilder =
    OutboxCompanion Function({
      Value<String> id,
      Value<String> eventType,
      Value<String> payloadJson,
      Value<String> idempotencyKey,
      Value<String> status,
      Value<int> attempts,
      Value<String?> lastError,
      Value<String?> errorCode,
      Value<DateTime?> archivedAt,
      Value<String?> archiveReason,
      Value<DateTime> createdAt,
      Value<DateTime?> sentAt,
      Value<int?> localSequence,
      Value<String?> payloadHash,
      Value<DateTime?> recordedAtDevice,
      Value<String?> deviceTimezone,
      Value<int> schemaVersion,
      Value<String?> syncBatchId,
      Value<int> rowid,
    });

class $$OutboxTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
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

  ColumnFilters<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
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

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get archiveReason => $composableBuilder(
    column: $table.archiveReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get sentAt => $composableBuilder(
    column: $table.sentAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadHash => $composableBuilder(
    column: $table.payloadHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recordedAtDevice => $composableBuilder(
    column: $table.recordedAtDevice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceTimezone => $composableBuilder(
    column: $table.deviceTimezone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncBatchId => $composableBuilder(
    column: $table.syncBatchId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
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

  ColumnOrderings<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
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

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get archiveReason => $composableBuilder(
    column: $table.archiveReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get sentAt => $composableBuilder(
    column: $table.sentAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadHash => $composableBuilder(
    column: $table.payloadHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recordedAtDevice => $composableBuilder(
    column: $table.recordedAtDevice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceTimezone => $composableBuilder(
    column: $table.deviceTimezone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncBatchId => $composableBuilder(
    column: $table.syncBatchId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get errorCode =>
      $composableBuilder(column: $table.errorCode, builder: (column) => column);

  GeneratedColumn<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get archiveReason => $composableBuilder(
    column: $table.archiveReason,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get sentAt =>
      $composableBuilder(column: $table.sentAt, builder: (column) => column);

  GeneratedColumn<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadHash => $composableBuilder(
    column: $table.payloadHash,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get recordedAtDevice => $composableBuilder(
    column: $table.recordedAtDevice,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceTimezone => $composableBuilder(
    column: $table.deviceTimezone,
    builder: (column) => column,
  );

  GeneratedColumn<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncBatchId => $composableBuilder(
    column: $table.syncBatchId,
    builder: (column) => column,
  );
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxTable,
          OutboxData,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxData, BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>),
          OutboxData,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$AppDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> eventType = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<DateTime?> archivedAt = const Value.absent(),
                Value<String?> archiveReason = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> sentAt = const Value.absent(),
                Value<int?> localSequence = const Value.absent(),
                Value<String?> payloadHash = const Value.absent(),
                Value<DateTime?> recordedAtDevice = const Value.absent(),
                Value<String?> deviceTimezone = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<String?> syncBatchId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion(
                id: id,
                eventType: eventType,
                payloadJson: payloadJson,
                idempotencyKey: idempotencyKey,
                status: status,
                attempts: attempts,
                lastError: lastError,
                errorCode: errorCode,
                archivedAt: archivedAt,
                archiveReason: archiveReason,
                createdAt: createdAt,
                sentAt: sentAt,
                localSequence: localSequence,
                payloadHash: payloadHash,
                recordedAtDevice: recordedAtDevice,
                deviceTimezone: deviceTimezone,
                schemaVersion: schemaVersion,
                syncBatchId: syncBatchId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String eventType,
                required String payloadJson,
                required String idempotencyKey,
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<DateTime?> archivedAt = const Value.absent(),
                Value<String?> archiveReason = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> sentAt = const Value.absent(),
                Value<int?> localSequence = const Value.absent(),
                Value<String?> payloadHash = const Value.absent(),
                Value<DateTime?> recordedAtDevice = const Value.absent(),
                Value<String?> deviceTimezone = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<String?> syncBatchId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion.insert(
                id: id,
                eventType: eventType,
                payloadJson: payloadJson,
                idempotencyKey: idempotencyKey,
                status: status,
                attempts: attempts,
                lastError: lastError,
                errorCode: errorCode,
                archivedAt: archivedAt,
                archiveReason: archiveReason,
                createdAt: createdAt,
                sentAt: sentAt,
                localSequence: localSequence,
                payloadHash: payloadHash,
                recordedAtDevice: recordedAtDevice,
                deviceTimezone: deviceTimezone,
                schemaVersion: schemaVersion,
                syncBatchId: syncBatchId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxTable,
      OutboxData,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxData, BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>),
      OutboxData,
      PrefetchHooks Function()
    >;
typedef $$MediaAssetsTableCreateCompanionBuilder =
    MediaAssetsCompanion Function({
      required String id,
      Value<String?> patrolEventId,
      Value<String?> incidentId,
      Value<String?> patrolFindingId,
      required String attachmentType,
      required String filePath,
      required String sha256,
      required int fileSize,
      Value<String?> caption,
      required DateTime createdAt,
      Value<String?> serverMediaId,
      Value<int> rowid,
    });
typedef $$MediaAssetsTableUpdateCompanionBuilder =
    MediaAssetsCompanion Function({
      Value<String> id,
      Value<String?> patrolEventId,
      Value<String?> incidentId,
      Value<String?> patrolFindingId,
      Value<String> attachmentType,
      Value<String> filePath,
      Value<String> sha256,
      Value<int> fileSize,
      Value<String?> caption,
      Value<DateTime> createdAt,
      Value<String?> serverMediaId,
      Value<int> rowid,
    });

class $$MediaAssetsTableFilterComposer
    extends Composer<_$AppDatabase, $MediaAssetsTable> {
  $$MediaAssetsTableFilterComposer({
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

  ColumnFilters<String> get patrolEventId => $composableBuilder(
    column: $table.patrolEventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get incidentId => $composableBuilder(
    column: $table.incidentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patrolFindingId => $composableBuilder(
    column: $table.patrolFindingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attachmentType => $composableBuilder(
    column: $table.attachmentType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get caption => $composableBuilder(
    column: $table.caption,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverMediaId => $composableBuilder(
    column: $table.serverMediaId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MediaAssetsTableOrderingComposer
    extends Composer<_$AppDatabase, $MediaAssetsTable> {
  $$MediaAssetsTableOrderingComposer({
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

  ColumnOrderings<String> get patrolEventId => $composableBuilder(
    column: $table.patrolEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get incidentId => $composableBuilder(
    column: $table.incidentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patrolFindingId => $composableBuilder(
    column: $table.patrolFindingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attachmentType => $composableBuilder(
    column: $table.attachmentType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get caption => $composableBuilder(
    column: $table.caption,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverMediaId => $composableBuilder(
    column: $table.serverMediaId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaAssetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MediaAssetsTable> {
  $$MediaAssetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get patrolEventId => $composableBuilder(
    column: $table.patrolEventId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get incidentId => $composableBuilder(
    column: $table.incidentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get patrolFindingId => $composableBuilder(
    column: $table.patrolFindingId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get attachmentType => $composableBuilder(
    column: $table.attachmentType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get fileSize =>
      $composableBuilder(column: $table.fileSize, builder: (column) => column);

  GeneratedColumn<String> get caption =>
      $composableBuilder(column: $table.caption, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get serverMediaId => $composableBuilder(
    column: $table.serverMediaId,
    builder: (column) => column,
  );
}

class $$MediaAssetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MediaAssetsTable,
          MediaAsset,
          $$MediaAssetsTableFilterComposer,
          $$MediaAssetsTableOrderingComposer,
          $$MediaAssetsTableAnnotationComposer,
          $$MediaAssetsTableCreateCompanionBuilder,
          $$MediaAssetsTableUpdateCompanionBuilder,
          (
            MediaAsset,
            BaseReferences<_$AppDatabase, $MediaAssetsTable, MediaAsset>,
          ),
          MediaAsset,
          PrefetchHooks Function()
        > {
  $$MediaAssetsTableTableManager(_$AppDatabase db, $MediaAssetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaAssetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaAssetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaAssetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> patrolEventId = const Value.absent(),
                Value<String?> incidentId = const Value.absent(),
                Value<String?> patrolFindingId = const Value.absent(),
                Value<String> attachmentType = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> sha256 = const Value.absent(),
                Value<int> fileSize = const Value.absent(),
                Value<String?> caption = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> serverMediaId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaAssetsCompanion(
                id: id,
                patrolEventId: patrolEventId,
                incidentId: incidentId,
                patrolFindingId: patrolFindingId,
                attachmentType: attachmentType,
                filePath: filePath,
                sha256: sha256,
                fileSize: fileSize,
                caption: caption,
                createdAt: createdAt,
                serverMediaId: serverMediaId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> patrolEventId = const Value.absent(),
                Value<String?> incidentId = const Value.absent(),
                Value<String?> patrolFindingId = const Value.absent(),
                required String attachmentType,
                required String filePath,
                required String sha256,
                required int fileSize,
                Value<String?> caption = const Value.absent(),
                required DateTime createdAt,
                Value<String?> serverMediaId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaAssetsCompanion.insert(
                id: id,
                patrolEventId: patrolEventId,
                incidentId: incidentId,
                patrolFindingId: patrolFindingId,
                attachmentType: attachmentType,
                filePath: filePath,
                sha256: sha256,
                fileSize: fileSize,
                caption: caption,
                createdAt: createdAt,
                serverMediaId: serverMediaId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaAssetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MediaAssetsTable,
      MediaAsset,
      $$MediaAssetsTableFilterComposer,
      $$MediaAssetsTableOrderingComposer,
      $$MediaAssetsTableAnnotationComposer,
      $$MediaAssetsTableCreateCompanionBuilder,
      $$MediaAssetsTableUpdateCompanionBuilder,
      (
        MediaAsset,
        BaseReferences<_$AppDatabase, $MediaAssetsTable, MediaAsset>,
      ),
      MediaAsset,
      PrefetchHooks Function()
    >;
typedef $$SyncStateTableCreateCompanionBuilder =
    SyncStateCompanion Function({
      required String key,
      required String valueJson,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SyncStateTableUpdateCompanionBuilder =
    SyncStateCompanion Function({
      Value<String> key,
      Value<String> valueJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$SyncStateTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableFilterComposer({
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

  ColumnFilters<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStateTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableOrderingComposer({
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

  ColumnOrderings<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStateTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get valueJson =>
      $composableBuilder(column: $table.valueJson, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SyncStateTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStateTable,
          SyncStateData,
          $$SyncStateTableFilterComposer,
          $$SyncStateTableOrderingComposer,
          $$SyncStateTableAnnotationComposer,
          $$SyncStateTableCreateCompanionBuilder,
          $$SyncStateTableUpdateCompanionBuilder,
          (
            SyncStateData,
            BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateData>,
          ),
          SyncStateData,
          PrefetchHooks Function()
        > {
  $$SyncStateTableTableManager(_$AppDatabase db, $SyncStateTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> valueJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStateCompanion(
                key: key,
                valueJson: valueJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String valueJson,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncStateCompanion.insert(
                key: key,
                valueJson: valueJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStateTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStateTable,
      SyncStateData,
      $$SyncStateTableFilterComposer,
      $$SyncStateTableOrderingComposer,
      $$SyncStateTableAnnotationComposer,
      $$SyncStateTableCreateCompanionBuilder,
      $$SyncStateTableUpdateCompanionBuilder,
      (
        SyncStateData,
        BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateData>,
      ),
      SyncStateData,
      PrefetchHooks Function()
    >;
typedef $$OutboxUploadsTableCreateCompanionBuilder =
    OutboxUploadsCompanion Function({
      required String id,
      required String outboxId,
      required String mediaAssetId,
      Value<String?> uploadSessionId,
      Value<String> status,
      Value<int> attempts,
      Value<String?> lastError,
      Value<String?> serverMediaId,
      required DateTime createdAt,
      Value<DateTime?> uploadedAt,
      Value<DateTime?> nextAttemptAt,
      Value<int> rowid,
    });
typedef $$OutboxUploadsTableUpdateCompanionBuilder =
    OutboxUploadsCompanion Function({
      Value<String> id,
      Value<String> outboxId,
      Value<String> mediaAssetId,
      Value<String?> uploadSessionId,
      Value<String> status,
      Value<int> attempts,
      Value<String?> lastError,
      Value<String?> serverMediaId,
      Value<DateTime> createdAt,
      Value<DateTime?> uploadedAt,
      Value<DateTime?> nextAttemptAt,
      Value<int> rowid,
    });

class $$OutboxUploadsTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxUploadsTable> {
  $$OutboxUploadsTableFilterComposer({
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

  ColumnFilters<String> get outboxId => $composableBuilder(
    column: $table.outboxId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaAssetId => $composableBuilder(
    column: $table.mediaAssetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uploadSessionId => $composableBuilder(
    column: $table.uploadSessionId,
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

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverMediaId => $composableBuilder(
    column: $table.serverMediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get uploadedAt => $composableBuilder(
    column: $table.uploadedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxUploadsTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxUploadsTable> {
  $$OutboxUploadsTableOrderingComposer({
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

  ColumnOrderings<String> get outboxId => $composableBuilder(
    column: $table.outboxId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaAssetId => $composableBuilder(
    column: $table.mediaAssetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uploadSessionId => $composableBuilder(
    column: $table.uploadSessionId,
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

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverMediaId => $composableBuilder(
    column: $table.serverMediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get uploadedAt => $composableBuilder(
    column: $table.uploadedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxUploadsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxUploadsTable> {
  $$OutboxUploadsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get outboxId =>
      $composableBuilder(column: $table.outboxId, builder: (column) => column);

  GeneratedColumn<String> get mediaAssetId => $composableBuilder(
    column: $table.mediaAssetId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get uploadSessionId => $composableBuilder(
    column: $table.uploadSessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get serverMediaId => $composableBuilder(
    column: $table.serverMediaId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get uploadedAt => $composableBuilder(
    column: $table.uploadedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );
}

class $$OutboxUploadsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxUploadsTable,
          OutboxUpload,
          $$OutboxUploadsTableFilterComposer,
          $$OutboxUploadsTableOrderingComposer,
          $$OutboxUploadsTableAnnotationComposer,
          $$OutboxUploadsTableCreateCompanionBuilder,
          $$OutboxUploadsTableUpdateCompanionBuilder,
          (
            OutboxUpload,
            BaseReferences<_$AppDatabase, $OutboxUploadsTable, OutboxUpload>,
          ),
          OutboxUpload,
          PrefetchHooks Function()
        > {
  $$OutboxUploadsTableTableManager(_$AppDatabase db, $OutboxUploadsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxUploadsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxUploadsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxUploadsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> outboxId = const Value.absent(),
                Value<String> mediaAssetId = const Value.absent(),
                Value<String?> uploadSessionId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> serverMediaId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> uploadedAt = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxUploadsCompanion(
                id: id,
                outboxId: outboxId,
                mediaAssetId: mediaAssetId,
                uploadSessionId: uploadSessionId,
                status: status,
                attempts: attempts,
                lastError: lastError,
                serverMediaId: serverMediaId,
                createdAt: createdAt,
                uploadedAt: uploadedAt,
                nextAttemptAt: nextAttemptAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String outboxId,
                required String mediaAssetId,
                Value<String?> uploadSessionId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> serverMediaId = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> uploadedAt = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxUploadsCompanion.insert(
                id: id,
                outboxId: outboxId,
                mediaAssetId: mediaAssetId,
                uploadSessionId: uploadSessionId,
                status: status,
                attempts: attempts,
                lastError: lastError,
                serverMediaId: serverMediaId,
                createdAt: createdAt,
                uploadedAt: uploadedAt,
                nextAttemptAt: nextAttemptAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxUploadsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxUploadsTable,
      OutboxUpload,
      $$OutboxUploadsTableFilterComposer,
      $$OutboxUploadsTableOrderingComposer,
      $$OutboxUploadsTableAnnotationComposer,
      $$OutboxUploadsTableCreateCompanionBuilder,
      $$OutboxUploadsTableUpdateCompanionBuilder,
      (
        OutboxUpload,
        BaseReferences<_$AppDatabase, $OutboxUploadsTable, OutboxUpload>,
      ),
      OutboxUpload,
      PrefetchHooks Function()
    >;
typedef $$QrSigningKeysTableCreateCompanionBuilder =
    QrSigningKeysCompanion Function({
      required String id,
      required String publicKeyPem,
      Value<String?> publicKeyRaw,
      Value<String> algorithm,
      required DateTime notAfter,
      required DateTime createdAt,
      Value<bool> isActive,
      Value<int> rowid,
    });
typedef $$QrSigningKeysTableUpdateCompanionBuilder =
    QrSigningKeysCompanion Function({
      Value<String> id,
      Value<String> publicKeyPem,
      Value<String?> publicKeyRaw,
      Value<String> algorithm,
      Value<DateTime> notAfter,
      Value<DateTime> createdAt,
      Value<bool> isActive,
      Value<int> rowid,
    });

class $$QrSigningKeysTableFilterComposer
    extends Composer<_$AppDatabase, $QrSigningKeysTable> {
  $$QrSigningKeysTableFilterComposer({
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

  ColumnFilters<String> get publicKeyPem => $composableBuilder(
    column: $table.publicKeyPem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publicKeyRaw => $composableBuilder(
    column: $table.publicKeyRaw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get algorithm => $composableBuilder(
    column: $table.algorithm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get notAfter => $composableBuilder(
    column: $table.notAfter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QrSigningKeysTableOrderingComposer
    extends Composer<_$AppDatabase, $QrSigningKeysTable> {
  $$QrSigningKeysTableOrderingComposer({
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

  ColumnOrderings<String> get publicKeyPem => $composableBuilder(
    column: $table.publicKeyPem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publicKeyRaw => $composableBuilder(
    column: $table.publicKeyRaw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get algorithm => $composableBuilder(
    column: $table.algorithm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get notAfter => $composableBuilder(
    column: $table.notAfter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QrSigningKeysTableAnnotationComposer
    extends Composer<_$AppDatabase, $QrSigningKeysTable> {
  $$QrSigningKeysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get publicKeyPem => $composableBuilder(
    column: $table.publicKeyPem,
    builder: (column) => column,
  );

  GeneratedColumn<String> get publicKeyRaw => $composableBuilder(
    column: $table.publicKeyRaw,
    builder: (column) => column,
  );

  GeneratedColumn<String> get algorithm =>
      $composableBuilder(column: $table.algorithm, builder: (column) => column);

  GeneratedColumn<DateTime> get notAfter =>
      $composableBuilder(column: $table.notAfter, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);
}

class $$QrSigningKeysTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $QrSigningKeysTable,
          QrSigningKey,
          $$QrSigningKeysTableFilterComposer,
          $$QrSigningKeysTableOrderingComposer,
          $$QrSigningKeysTableAnnotationComposer,
          $$QrSigningKeysTableCreateCompanionBuilder,
          $$QrSigningKeysTableUpdateCompanionBuilder,
          (
            QrSigningKey,
            BaseReferences<_$AppDatabase, $QrSigningKeysTable, QrSigningKey>,
          ),
          QrSigningKey,
          PrefetchHooks Function()
        > {
  $$QrSigningKeysTableTableManager(_$AppDatabase db, $QrSigningKeysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QrSigningKeysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QrSigningKeysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QrSigningKeysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> publicKeyPem = const Value.absent(),
                Value<String?> publicKeyRaw = const Value.absent(),
                Value<String> algorithm = const Value.absent(),
                Value<DateTime> notAfter = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QrSigningKeysCompanion(
                id: id,
                publicKeyPem: publicKeyPem,
                publicKeyRaw: publicKeyRaw,
                algorithm: algorithm,
                notAfter: notAfter,
                createdAt: createdAt,
                isActive: isActive,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String publicKeyPem,
                Value<String?> publicKeyRaw = const Value.absent(),
                Value<String> algorithm = const Value.absent(),
                required DateTime notAfter,
                required DateTime createdAt,
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QrSigningKeysCompanion.insert(
                id: id,
                publicKeyPem: publicKeyPem,
                publicKeyRaw: publicKeyRaw,
                algorithm: algorithm,
                notAfter: notAfter,
                createdAt: createdAt,
                isActive: isActive,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QrSigningKeysTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $QrSigningKeysTable,
      QrSigningKey,
      $$QrSigningKeysTableFilterComposer,
      $$QrSigningKeysTableOrderingComposer,
      $$QrSigningKeysTableAnnotationComposer,
      $$QrSigningKeysTableCreateCompanionBuilder,
      $$QrSigningKeysTableUpdateCompanionBuilder,
      (
        QrSigningKey,
        BaseReferences<_$AppDatabase, $QrSigningKeysTable, QrSigningKey>,
      ),
      QrSigningKey,
      PrefetchHooks Function()
    >;
typedef $$CheckpointQrCodesTableCreateCompanionBuilder =
    CheckpointQrCodesCompanion Function({
      required String id,
      required String checkpointId,
      required String keyId,
      required String payload,
      required String signature,
      required int version,
      required DateTime notAfter,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$CheckpointQrCodesTableUpdateCompanionBuilder =
    CheckpointQrCodesCompanion Function({
      Value<String> id,
      Value<String> checkpointId,
      Value<String> keyId,
      Value<String> payload,
      Value<String> signature,
      Value<int> version,
      Value<DateTime> notAfter,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$CheckpointQrCodesTableFilterComposer
    extends Composer<_$AppDatabase, $CheckpointQrCodesTable> {
  $$CheckpointQrCodesTableFilterComposer({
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

  ColumnFilters<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyId => $composableBuilder(
    column: $table.keyId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get signature => $composableBuilder(
    column: $table.signature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get notAfter => $composableBuilder(
    column: $table.notAfter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckpointQrCodesTableOrderingComposer
    extends Composer<_$AppDatabase, $CheckpointQrCodesTable> {
  $$CheckpointQrCodesTableOrderingComposer({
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

  ColumnOrderings<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyId => $composableBuilder(
    column: $table.keyId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get signature => $composableBuilder(
    column: $table.signature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get notAfter => $composableBuilder(
    column: $table.notAfter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckpointQrCodesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CheckpointQrCodesTable> {
  $$CheckpointQrCodesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get keyId =>
      $composableBuilder(column: $table.keyId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get signature =>
      $composableBuilder(column: $table.signature, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get notAfter =>
      $composableBuilder(column: $table.notAfter, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CheckpointQrCodesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CheckpointQrCodesTable,
          CheckpointQrCode,
          $$CheckpointQrCodesTableFilterComposer,
          $$CheckpointQrCodesTableOrderingComposer,
          $$CheckpointQrCodesTableAnnotationComposer,
          $$CheckpointQrCodesTableCreateCompanionBuilder,
          $$CheckpointQrCodesTableUpdateCompanionBuilder,
          (
            CheckpointQrCode,
            BaseReferences<
              _$AppDatabase,
              $CheckpointQrCodesTable,
              CheckpointQrCode
            >,
          ),
          CheckpointQrCode,
          PrefetchHooks Function()
        > {
  $$CheckpointQrCodesTableTableManager(
    _$AppDatabase db,
    $CheckpointQrCodesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckpointQrCodesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheckpointQrCodesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheckpointQrCodesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> checkpointId = const Value.absent(),
                Value<String> keyId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> signature = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime> notAfter = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CheckpointQrCodesCompanion(
                id: id,
                checkpointId: checkpointId,
                keyId: keyId,
                payload: payload,
                signature: signature,
                version: version,
                notAfter: notAfter,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String checkpointId,
                required String keyId,
                required String payload,
                required String signature,
                required int version,
                required DateTime notAfter,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => CheckpointQrCodesCompanion.insert(
                id: id,
                checkpointId: checkpointId,
                keyId: keyId,
                payload: payload,
                signature: signature,
                version: version,
                notAfter: notAfter,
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

typedef $$CheckpointQrCodesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CheckpointQrCodesTable,
      CheckpointQrCode,
      $$CheckpointQrCodesTableFilterComposer,
      $$CheckpointQrCodesTableOrderingComposer,
      $$CheckpointQrCodesTableAnnotationComposer,
      $$CheckpointQrCodesTableCreateCompanionBuilder,
      $$CheckpointQrCodesTableUpdateCompanionBuilder,
      (
        CheckpointQrCode,
        BaseReferences<
          _$AppDatabase,
          $CheckpointQrCodesTable,
          CheckpointQrCode
        >,
      ),
      CheckpointQrCode,
      PrefetchHooks Function()
    >;
typedef $$CheckpointChecklistItemsTableCreateCompanionBuilder =
    CheckpointChecklistItemsCompanion Function({
      required String id,
      required String checkpointId,
      required String itemKey,
      required String label,
      Value<String?> description,
      Value<bool> isRequired,
      Value<int> sortOrder,
      Value<bool> isActive,
      Value<int> rowid,
    });
typedef $$CheckpointChecklistItemsTableUpdateCompanionBuilder =
    CheckpointChecklistItemsCompanion Function({
      Value<String> id,
      Value<String> checkpointId,
      Value<String> itemKey,
      Value<String> label,
      Value<String?> description,
      Value<bool> isRequired,
      Value<int> sortOrder,
      Value<bool> isActive,
      Value<int> rowid,
    });

class $$CheckpointChecklistItemsTableFilterComposer
    extends Composer<_$AppDatabase, $CheckpointChecklistItemsTable> {
  $$CheckpointChecklistItemsTableFilterComposer({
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

  ColumnFilters<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemKey => $composableBuilder(
    column: $table.itemKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRequired => $composableBuilder(
    column: $table.isRequired,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckpointChecklistItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $CheckpointChecklistItemsTable> {
  $$CheckpointChecklistItemsTableOrderingComposer({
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

  ColumnOrderings<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemKey => $composableBuilder(
    column: $table.itemKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRequired => $composableBuilder(
    column: $table.isRequired,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckpointChecklistItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CheckpointChecklistItemsTable> {
  $$CheckpointChecklistItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get itemKey =>
      $composableBuilder(column: $table.itemKey, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isRequired => $composableBuilder(
    column: $table.isRequired,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);
}

class $$CheckpointChecklistItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CheckpointChecklistItemsTable,
          CheckpointChecklistItem,
          $$CheckpointChecklistItemsTableFilterComposer,
          $$CheckpointChecklistItemsTableOrderingComposer,
          $$CheckpointChecklistItemsTableAnnotationComposer,
          $$CheckpointChecklistItemsTableCreateCompanionBuilder,
          $$CheckpointChecklistItemsTableUpdateCompanionBuilder,
          (
            CheckpointChecklistItem,
            BaseReferences<
              _$AppDatabase,
              $CheckpointChecklistItemsTable,
              CheckpointChecklistItem
            >,
          ),
          CheckpointChecklistItem,
          PrefetchHooks Function()
        > {
  $$CheckpointChecklistItemsTableTableManager(
    _$AppDatabase db,
    $CheckpointChecklistItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckpointChecklistItemsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CheckpointChecklistItemsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CheckpointChecklistItemsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> checkpointId = const Value.absent(),
                Value<String> itemKey = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<bool> isRequired = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CheckpointChecklistItemsCompanion(
                id: id,
                checkpointId: checkpointId,
                itemKey: itemKey,
                label: label,
                description: description,
                isRequired: isRequired,
                sortOrder: sortOrder,
                isActive: isActive,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String checkpointId,
                required String itemKey,
                required String label,
                Value<String?> description = const Value.absent(),
                Value<bool> isRequired = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CheckpointChecklistItemsCompanion.insert(
                id: id,
                checkpointId: checkpointId,
                itemKey: itemKey,
                label: label,
                description: description,
                isRequired: isRequired,
                sortOrder: sortOrder,
                isActive: isActive,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CheckpointChecklistItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CheckpointChecklistItemsTable,
      CheckpointChecklistItem,
      $$CheckpointChecklistItemsTableFilterComposer,
      $$CheckpointChecklistItemsTableOrderingComposer,
      $$CheckpointChecklistItemsTableAnnotationComposer,
      $$CheckpointChecklistItemsTableCreateCompanionBuilder,
      $$CheckpointChecklistItemsTableUpdateCompanionBuilder,
      (
        CheckpointChecklistItem,
        BaseReferences<
          _$AppDatabase,
          $CheckpointChecklistItemsTable,
          CheckpointChecklistItem
        >,
      ),
      CheckpointChecklistItem,
      PrefetchHooks Function()
    >;
typedef $$PatrolFindingsTableCreateCompanionBuilder =
    PatrolFindingsCompanion Function({
      required String id,
      required String patrolSessionId,
      Value<String?> checkpointId,
      required String source,
      required String note,
      required String urgency,
      required String handlingStatus,
      Value<String?> resolutionNote,
      Value<DateTime?> resolvedAt,
      Value<String?> serverFindingId,
      Value<String> syncStatus,
      Value<String?> syncError,
      required DateTime occurredAtDevice,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$PatrolFindingsTableUpdateCompanionBuilder =
    PatrolFindingsCompanion Function({
      Value<String> id,
      Value<String> patrolSessionId,
      Value<String?> checkpointId,
      Value<String> source,
      Value<String> note,
      Value<String> urgency,
      Value<String> handlingStatus,
      Value<String?> resolutionNote,
      Value<DateTime?> resolvedAt,
      Value<String?> serverFindingId,
      Value<String> syncStatus,
      Value<String?> syncError,
      Value<DateTime> occurredAtDevice,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$PatrolFindingsTableFilterComposer
    extends Composer<_$AppDatabase, $PatrolFindingsTable> {
  $$PatrolFindingsTableFilterComposer({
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

  ColumnFilters<String> get patrolSessionId => $composableBuilder(
    column: $table.patrolSessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get urgency => $composableBuilder(
    column: $table.urgency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get handlingStatus => $composableBuilder(
    column: $table.handlingStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resolutionNote => $composableBuilder(
    column: $table.resolutionNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverFindingId => $composableBuilder(
    column: $table.serverFindingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncError => $composableBuilder(
    column: $table.syncError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAtDevice => $composableBuilder(
    column: $table.occurredAtDevice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PatrolFindingsTableOrderingComposer
    extends Composer<_$AppDatabase, $PatrolFindingsTable> {
  $$PatrolFindingsTableOrderingComposer({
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

  ColumnOrderings<String> get patrolSessionId => $composableBuilder(
    column: $table.patrolSessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get urgency => $composableBuilder(
    column: $table.urgency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get handlingStatus => $composableBuilder(
    column: $table.handlingStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolutionNote => $composableBuilder(
    column: $table.resolutionNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverFindingId => $composableBuilder(
    column: $table.serverFindingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncError => $composableBuilder(
    column: $table.syncError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAtDevice => $composableBuilder(
    column: $table.occurredAtDevice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PatrolFindingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PatrolFindingsTable> {
  $$PatrolFindingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get patrolSessionId => $composableBuilder(
    column: $table.patrolSessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get checkpointId => $composableBuilder(
    column: $table.checkpointId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get urgency =>
      $composableBuilder(column: $table.urgency, builder: (column) => column);

  GeneratedColumn<String> get handlingStatus => $composableBuilder(
    column: $table.handlingStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resolutionNote => $composableBuilder(
    column: $table.resolutionNote,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverFindingId => $composableBuilder(
    column: $table.serverFindingId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncError =>
      $composableBuilder(column: $table.syncError, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAtDevice => $composableBuilder(
    column: $table.occurredAtDevice,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PatrolFindingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PatrolFindingsTable,
          PatrolFinding,
          $$PatrolFindingsTableFilterComposer,
          $$PatrolFindingsTableOrderingComposer,
          $$PatrolFindingsTableAnnotationComposer,
          $$PatrolFindingsTableCreateCompanionBuilder,
          $$PatrolFindingsTableUpdateCompanionBuilder,
          (
            PatrolFinding,
            BaseReferences<_$AppDatabase, $PatrolFindingsTable, PatrolFinding>,
          ),
          PatrolFinding,
          PrefetchHooks Function()
        > {
  $$PatrolFindingsTableTableManager(
    _$AppDatabase db,
    $PatrolFindingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PatrolFindingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PatrolFindingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PatrolFindingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> patrolSessionId = const Value.absent(),
                Value<String?> checkpointId = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<String> urgency = const Value.absent(),
                Value<String> handlingStatus = const Value.absent(),
                Value<String?> resolutionNote = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
                Value<String?> serverFindingId = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> syncError = const Value.absent(),
                Value<DateTime> occurredAtDevice = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatrolFindingsCompanion(
                id: id,
                patrolSessionId: patrolSessionId,
                checkpointId: checkpointId,
                source: source,
                note: note,
                urgency: urgency,
                handlingStatus: handlingStatus,
                resolutionNote: resolutionNote,
                resolvedAt: resolvedAt,
                serverFindingId: serverFindingId,
                syncStatus: syncStatus,
                syncError: syncError,
                occurredAtDevice: occurredAtDevice,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String patrolSessionId,
                Value<String?> checkpointId = const Value.absent(),
                required String source,
                required String note,
                required String urgency,
                required String handlingStatus,
                Value<String?> resolutionNote = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
                Value<String?> serverFindingId = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> syncError = const Value.absent(),
                required DateTime occurredAtDevice,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PatrolFindingsCompanion.insert(
                id: id,
                patrolSessionId: patrolSessionId,
                checkpointId: checkpointId,
                source: source,
                note: note,
                urgency: urgency,
                handlingStatus: handlingStatus,
                resolutionNote: resolutionNote,
                resolvedAt: resolvedAt,
                serverFindingId: serverFindingId,
                syncStatus: syncStatus,
                syncError: syncError,
                occurredAtDevice: occurredAtDevice,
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

typedef $$PatrolFindingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PatrolFindingsTable,
      PatrolFinding,
      $$PatrolFindingsTableFilterComposer,
      $$PatrolFindingsTableOrderingComposer,
      $$PatrolFindingsTableAnnotationComposer,
      $$PatrolFindingsTableCreateCompanionBuilder,
      $$PatrolFindingsTableUpdateCompanionBuilder,
      (
        PatrolFinding,
        BaseReferences<_$AppDatabase, $PatrolFindingsTable, PatrolFinding>,
      ),
      PatrolFinding,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db, _db.users);
  $$DevicesTableTableManager get devices =>
      $$DevicesTableTableManager(_db, _db.devices);
  $$DutySessionsTableTableManager get dutySessions =>
      $$DutySessionsTableTableManager(_db, _db.dutySessions);
  $$PatrolSessionsTableTableManager get patrolSessions =>
      $$PatrolSessionsTableTableManager(_db, _db.patrolSessions);
  $$PatrolEventsTableTableManager get patrolEvents =>
      $$PatrolEventsTableTableManager(_db, _db.patrolEvents);
  $$CheckpointsTableTableManager get checkpoints =>
      $$CheckpointsTableTableManager(_db, _db.checkpoints);
  $$ZonesTableTableManager get zones =>
      $$ZonesTableTableManager(_db, _db.zones);
  $$BuildingsTableTableManager get buildings =>
      $$BuildingsTableTableManager(_db, _db.buildings);
  $$BuildingFloorsTableTableManager get buildingFloors =>
      $$BuildingFloorsTableTableManager(_db, _db.buildingFloors);
  $$BuildingRoomsTableTableManager get buildingRooms =>
      $$BuildingRoomsTableTableManager(_db, _db.buildingRooms);
  $$RoutesTableTableManager get routes =>
      $$RoutesTableTableManager(_db, _db.routes);
  $$RouteCheckpointsTableTableManager get routeCheckpoints =>
      $$RouteCheckpointsTableTableManager(_db, _db.routeCheckpoints);
  $$ShiftsTableTableManager get shifts =>
      $$ShiftsTableTableManager(_db, _db.shifts);
  $$SchedulesTableTableManager get schedules =>
      $$SchedulesTableTableManager(_db, _db.schedules);
  $$AssignmentsTableTableManager get assignments =>
      $$AssignmentsTableTableManager(_db, _db.assignments);
  $$AssignmentRoutesTableTableManager get assignmentRoutes =>
      $$AssignmentRoutesTableTableManager(_db, _db.assignmentRoutes);
  $$IncidentsTableTableManager get incidents =>
      $$IncidentsTableTableManager(_db, _db.incidents);
  $$IncidentPrioritiesTableTableManager get incidentPriorities =>
      $$IncidentPrioritiesTableTableManager(_db, _db.incidentPriorities);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$MediaAssetsTableTableManager get mediaAssets =>
      $$MediaAssetsTableTableManager(_db, _db.mediaAssets);
  $$SyncStateTableTableManager get syncState =>
      $$SyncStateTableTableManager(_db, _db.syncState);
  $$OutboxUploadsTableTableManager get outboxUploads =>
      $$OutboxUploadsTableTableManager(_db, _db.outboxUploads);
  $$QrSigningKeysTableTableManager get qrSigningKeys =>
      $$QrSigningKeysTableTableManager(_db, _db.qrSigningKeys);
  $$CheckpointQrCodesTableTableManager get checkpointQrCodes =>
      $$CheckpointQrCodesTableTableManager(_db, _db.checkpointQrCodes);
  $$CheckpointChecklistItemsTableTableManager get checkpointChecklistItems =>
      $$CheckpointChecklistItemsTableTableManager(
        _db,
        _db.checkpointChecklistItems,
      );
  $$PatrolFindingsTableTableManager get patrolFindings =>
      $$PatrolFindingsTableTableManager(_db, _db.patrolFindings);
}
