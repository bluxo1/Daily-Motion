// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class LocalIdentity extends Table
    with TableInfo<LocalIdentity, LocalIdentityData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalIdentity(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _singletonMeta = const VerificationMeta(
    'singleton',
  );
  late final GeneratedColumn<int> singleton = GeneratedColumn<int>(
    'singleton',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (singleton = 1)',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _installationIdMeta = const VerificationMeta(
    'installationId',
  );
  late final GeneratedColumn<String> installationId = GeneratedColumn<String>(
    'installation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _lockedMeta = const VerificationMeta('locked');
  late final GeneratedColumn<int> locked = GeneratedColumn<int>(
    'locked',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (locked IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _cursorMeta = const VerificationMeta('cursor');
  late final GeneratedColumn<String> cursor = GeneratedColumn<String>(
    'cursor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    singleton,
    ownerId,
    installationId,
    locked,
    cursor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_identity';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalIdentityData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('singleton')) {
      context.handle(
        _singletonMeta,
        singleton.isAcceptableOrUnknown(data['singleton']!, _singletonMeta),
      );
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('installation_id')) {
      context.handle(
        _installationIdMeta,
        installationId.isAcceptableOrUnknown(
          data['installation_id']!,
          _installationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_installationIdMeta);
    }
    if (data.containsKey('locked')) {
      context.handle(
        _lockedMeta,
        locked.isAcceptableOrUnknown(data['locked']!, _lockedMeta),
      );
    }
    if (data.containsKey('cursor')) {
      context.handle(
        _cursorMeta,
        cursor.isAcceptableOrUnknown(data['cursor']!, _cursorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {singleton};
  @override
  LocalIdentityData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalIdentityData(
      singleton: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}singleton'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      installationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}installation_id'],
      )!,
      locked: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}locked'],
      )!,
      cursor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cursor'],
      ),
    );
  }

  @override
  LocalIdentity createAlias(String alias) {
    return LocalIdentity(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LocalIdentityData extends DataClass
    implements Insertable<LocalIdentityData> {
  final int singleton;
  final String ownerId;
  final String installationId;
  final int locked;
  final String? cursor;
  const LocalIdentityData({
    required this.singleton,
    required this.ownerId,
    required this.installationId,
    required this.locked,
    this.cursor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['singleton'] = Variable<int>(singleton);
    map['owner_id'] = Variable<String>(ownerId);
    map['installation_id'] = Variable<String>(installationId);
    map['locked'] = Variable<int>(locked);
    if (!nullToAbsent || cursor != null) {
      map['cursor'] = Variable<String>(cursor);
    }
    return map;
  }

  LocalIdentityCompanion toCompanion(bool nullToAbsent) {
    return LocalIdentityCompanion(
      singleton: Value(singleton),
      ownerId: Value(ownerId),
      installationId: Value(installationId),
      locked: Value(locked),
      cursor: cursor == null && nullToAbsent
          ? const Value.absent()
          : Value(cursor),
    );
  }

  factory LocalIdentityData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalIdentityData(
      singleton: serializer.fromJson<int>(json['singleton']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      installationId: serializer.fromJson<String>(json['installation_id']),
      locked: serializer.fromJson<int>(json['locked']),
      cursor: serializer.fromJson<String?>(json['cursor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'singleton': serializer.toJson<int>(singleton),
      'owner_id': serializer.toJson<String>(ownerId),
      'installation_id': serializer.toJson<String>(installationId),
      'locked': serializer.toJson<int>(locked),
      'cursor': serializer.toJson<String?>(cursor),
    };
  }

  LocalIdentityData copyWith({
    int? singleton,
    String? ownerId,
    String? installationId,
    int? locked,
    Value<String?> cursor = const Value.absent(),
  }) => LocalIdentityData(
    singleton: singleton ?? this.singleton,
    ownerId: ownerId ?? this.ownerId,
    installationId: installationId ?? this.installationId,
    locked: locked ?? this.locked,
    cursor: cursor.present ? cursor.value : this.cursor,
  );
  LocalIdentityData copyWithCompanion(LocalIdentityCompanion data) {
    return LocalIdentityData(
      singleton: data.singleton.present ? data.singleton.value : this.singleton,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      installationId: data.installationId.present
          ? data.installationId.value
          : this.installationId,
      locked: data.locked.present ? data.locked.value : this.locked,
      cursor: data.cursor.present ? data.cursor.value : this.cursor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalIdentityData(')
          ..write('singleton: $singleton, ')
          ..write('ownerId: $ownerId, ')
          ..write('installationId: $installationId, ')
          ..write('locked: $locked, ')
          ..write('cursor: $cursor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(singleton, ownerId, installationId, locked, cursor);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalIdentityData &&
          other.singleton == this.singleton &&
          other.ownerId == this.ownerId &&
          other.installationId == this.installationId &&
          other.locked == this.locked &&
          other.cursor == this.cursor);
}

class LocalIdentityCompanion extends UpdateCompanion<LocalIdentityData> {
  final Value<int> singleton;
  final Value<String> ownerId;
  final Value<String> installationId;
  final Value<int> locked;
  final Value<String?> cursor;
  const LocalIdentityCompanion({
    this.singleton = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.installationId = const Value.absent(),
    this.locked = const Value.absent(),
    this.cursor = const Value.absent(),
  });
  LocalIdentityCompanion.insert({
    this.singleton = const Value.absent(),
    required String ownerId,
    required String installationId,
    this.locked = const Value.absent(),
    this.cursor = const Value.absent(),
  }) : ownerId = Value(ownerId),
       installationId = Value(installationId);
  static Insertable<LocalIdentityData> custom({
    Expression<int>? singleton,
    Expression<String>? ownerId,
    Expression<String>? installationId,
    Expression<int>? locked,
    Expression<String>? cursor,
  }) {
    return RawValuesInsertable({
      if (singleton != null) 'singleton': singleton,
      if (ownerId != null) 'owner_id': ownerId,
      if (installationId != null) 'installation_id': installationId,
      if (locked != null) 'locked': locked,
      if (cursor != null) 'cursor': cursor,
    });
  }

  LocalIdentityCompanion copyWith({
    Value<int>? singleton,
    Value<String>? ownerId,
    Value<String>? installationId,
    Value<int>? locked,
    Value<String?>? cursor,
  }) {
    return LocalIdentityCompanion(
      singleton: singleton ?? this.singleton,
      ownerId: ownerId ?? this.ownerId,
      installationId: installationId ?? this.installationId,
      locked: locked ?? this.locked,
      cursor: cursor ?? this.cursor,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (singleton.present) {
      map['singleton'] = Variable<int>(singleton.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (installationId.present) {
      map['installation_id'] = Variable<String>(installationId.value);
    }
    if (locked.present) {
      map['locked'] = Variable<int>(locked.value);
    }
    if (cursor.present) {
      map['cursor'] = Variable<String>(cursor.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalIdentityCompanion(')
          ..write('singleton: $singleton, ')
          ..write('ownerId: $ownerId, ')
          ..write('installationId: $installationId, ')
          ..write('locked: $locked, ')
          ..write('cursor: $cursor')
          ..write(')'))
        .toString();
  }
}

class Sessions extends Table with TableInfo<Sessions, Session> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Sessions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _metadataMeta = const VerificationMeta(
    'metadata',
  );
  late final GeneratedColumn<String> metadata = GeneratedColumn<String>(
    'metadata',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localSeqMeta = const VerificationMeta(
    'localSeq',
  );
  late final GeneratedColumn<int> localSeq = GeneratedColumn<int>(
    'local_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _hasConflictMeta = const VerificationMeta(
    'hasConflict',
  );
  late final GeneratedColumn<int> hasConflict = GeneratedColumn<int>(
    'has_conflict',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _branchBaseMeta = const VerificationMeta(
    'branchBase',
  );
  late final GeneratedColumn<int> branchBase = GeneratedColumn<int>(
    'branch_base',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    metadata,
    localSeq,
    hasConflict,
    branchBase,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Session> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('metadata')) {
      context.handle(
        _metadataMeta,
        metadata.isAcceptableOrUnknown(data['metadata']!, _metadataMeta),
      );
    } else if (isInserting) {
      context.missing(_metadataMeta);
    }
    if (data.containsKey('local_seq')) {
      context.handle(
        _localSeqMeta,
        localSeq.isAcceptableOrUnknown(data['local_seq']!, _localSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_localSeqMeta);
    }
    if (data.containsKey('has_conflict')) {
      context.handle(
        _hasConflictMeta,
        hasConflict.isAcceptableOrUnknown(
          data['has_conflict']!,
          _hasConflictMeta,
        ),
      );
    }
    if (data.containsKey('branch_base')) {
      context.handle(
        _branchBaseMeta,
        branchBase.isAcceptableOrUnknown(data['branch_base']!, _branchBaseMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Session map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Session(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      metadata: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata'],
      )!,
      localSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_seq'],
      )!,
      hasConflict: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}has_conflict'],
      )!,
      branchBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}branch_base'],
      ),
    );
  }

  @override
  Sessions createAlias(String alias) {
    return Sessions(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Session extends DataClass implements Insertable<Session> {
  final String id;
  final String metadata;
  final int localSeq;
  final int hasConflict;
  final int? branchBase;
  const Session({
    required this.id,
    required this.metadata,
    required this.localSeq,
    required this.hasConflict,
    this.branchBase,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['metadata'] = Variable<String>(metadata);
    map['local_seq'] = Variable<int>(localSeq);
    map['has_conflict'] = Variable<int>(hasConflict);
    if (!nullToAbsent || branchBase != null) {
      map['branch_base'] = Variable<int>(branchBase);
    }
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      metadata: Value(metadata),
      localSeq: Value(localSeq),
      hasConflict: Value(hasConflict),
      branchBase: branchBase == null && nullToAbsent
          ? const Value.absent()
          : Value(branchBase),
    );
  }

  factory Session.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Session(
      id: serializer.fromJson<String>(json['id']),
      metadata: serializer.fromJson<String>(json['metadata']),
      localSeq: serializer.fromJson<int>(json['local_seq']),
      hasConflict: serializer.fromJson<int>(json['has_conflict']),
      branchBase: serializer.fromJson<int?>(json['branch_base']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'metadata': serializer.toJson<String>(metadata),
      'local_seq': serializer.toJson<int>(localSeq),
      'has_conflict': serializer.toJson<int>(hasConflict),
      'branch_base': serializer.toJson<int?>(branchBase),
    };
  }

  Session copyWith({
    String? id,
    String? metadata,
    int? localSeq,
    int? hasConflict,
    Value<int?> branchBase = const Value.absent(),
  }) => Session(
    id: id ?? this.id,
    metadata: metadata ?? this.metadata,
    localSeq: localSeq ?? this.localSeq,
    hasConflict: hasConflict ?? this.hasConflict,
    branchBase: branchBase.present ? branchBase.value : this.branchBase,
  );
  Session copyWithCompanion(SessionsCompanion data) {
    return Session(
      id: data.id.present ? data.id.value : this.id,
      metadata: data.metadata.present ? data.metadata.value : this.metadata,
      localSeq: data.localSeq.present ? data.localSeq.value : this.localSeq,
      hasConflict: data.hasConflict.present
          ? data.hasConflict.value
          : this.hasConflict,
      branchBase: data.branchBase.present
          ? data.branchBase.value
          : this.branchBase,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Session(')
          ..write('id: $id, ')
          ..write('metadata: $metadata, ')
          ..write('localSeq: $localSeq, ')
          ..write('hasConflict: $hasConflict, ')
          ..write('branchBase: $branchBase')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, metadata, localSeq, hasConflict, branchBase);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Session &&
          other.id == this.id &&
          other.metadata == this.metadata &&
          other.localSeq == this.localSeq &&
          other.hasConflict == this.hasConflict &&
          other.branchBase == this.branchBase);
}

class SessionsCompanion extends UpdateCompanion<Session> {
  final Value<String> id;
  final Value<String> metadata;
  final Value<int> localSeq;
  final Value<int> hasConflict;
  final Value<int?> branchBase;
  final Value<int> rowid;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.metadata = const Value.absent(),
    this.localSeq = const Value.absent(),
    this.hasConflict = const Value.absent(),
    this.branchBase = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionsCompanion.insert({
    required String id,
    required String metadata,
    required int localSeq,
    this.hasConflict = const Value.absent(),
    this.branchBase = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       metadata = Value(metadata),
       localSeq = Value(localSeq);
  static Insertable<Session> custom({
    Expression<String>? id,
    Expression<String>? metadata,
    Expression<int>? localSeq,
    Expression<int>? hasConflict,
    Expression<int>? branchBase,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (metadata != null) 'metadata': metadata,
      if (localSeq != null) 'local_seq': localSeq,
      if (hasConflict != null) 'has_conflict': hasConflict,
      if (branchBase != null) 'branch_base': branchBase,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? metadata,
    Value<int>? localSeq,
    Value<int>? hasConflict,
    Value<int?>? branchBase,
    Value<int>? rowid,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      metadata: metadata ?? this.metadata,
      localSeq: localSeq ?? this.localSeq,
      hasConflict: hasConflict ?? this.hasConflict,
      branchBase: branchBase ?? this.branchBase,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (metadata.present) {
      map['metadata'] = Variable<String>(metadata.value);
    }
    if (localSeq.present) {
      map['local_seq'] = Variable<int>(localSeq.value);
    }
    if (hasConflict.present) {
      map['has_conflict'] = Variable<int>(hasConflict.value);
    }
    if (branchBase.present) {
      map['branch_base'] = Variable<int>(branchBase.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('metadata: $metadata, ')
          ..write('localSeq: $localSeq, ')
          ..write('hasConflict: $hasConflict, ')
          ..write('branchBase: $branchBase, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutNotes extends Table with TableInfo<WorkoutNotes, WorkoutNote> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutNotes(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL PRIMARY KEY REFERENCES sessions(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (revision > 0)',
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints:
        'CHECK (body IS NULL OR length(body) BETWEEN 1 AND 1000)',
  );
  @override
  List<GeneratedColumn> get $columns => [sessionId, revision, body];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutNote> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  WorkoutNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutNote(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      ),
    );
  }

  @override
  WorkoutNotes createAlias(String alias) {
    return WorkoutNotes(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutNote extends DataClass implements Insertable<WorkoutNote> {
  final String sessionId;
  final int revision;
  final String? body;
  const WorkoutNote({
    required this.sessionId,
    required this.revision,
    this.body,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    return map;
  }

  WorkoutNotesCompanion toCompanion(bool nullToAbsent) {
    return WorkoutNotesCompanion(
      sessionId: Value(sessionId),
      revision: Value(revision),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
    );
  }

  factory WorkoutNote.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutNote(
      sessionId: serializer.fromJson<String>(json['session_id']),
      revision: serializer.fromJson<int>(json['revision']),
      body: serializer.fromJson<String?>(json['body']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'session_id': serializer.toJson<String>(sessionId),
      'revision': serializer.toJson<int>(revision),
      'body': serializer.toJson<String?>(body),
    };
  }

  WorkoutNote copyWith({
    String? sessionId,
    int? revision,
    Value<String?> body = const Value.absent(),
  }) => WorkoutNote(
    sessionId: sessionId ?? this.sessionId,
    revision: revision ?? this.revision,
    body: body.present ? body.value : this.body,
  );
  WorkoutNote copyWithCompanion(WorkoutNotesCompanion data) {
    return WorkoutNote(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      revision: data.revision.present ? data.revision.value : this.revision,
      body: data.body.present ? data.body.value : this.body,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutNote(')
          ..write('sessionId: $sessionId, ')
          ..write('revision: $revision, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, revision, body);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutNote &&
          other.sessionId == this.sessionId &&
          other.revision == this.revision &&
          other.body == this.body);
}

class WorkoutNotesCompanion extends UpdateCompanion<WorkoutNote> {
  final Value<String> sessionId;
  final Value<int> revision;
  final Value<String?> body;
  final Value<int> rowid;
  const WorkoutNotesCompanion({
    this.sessionId = const Value.absent(),
    this.revision = const Value.absent(),
    this.body = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutNotesCompanion.insert({
    required String sessionId,
    required int revision,
    this.body = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       revision = Value(revision);
  static Insertable<WorkoutNote> custom({
    Expression<String>? sessionId,
    Expression<int>? revision,
    Expression<String>? body,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (revision != null) 'revision': revision,
      if (body != null) 'body': body,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutNotesCompanion copyWith({
    Value<String>? sessionId,
    Value<int>? revision,
    Value<String?>? body,
    Value<int>? rowid,
  }) {
    return WorkoutNotesCompanion(
      sessionId: sessionId ?? this.sessionId,
      revision: revision ?? this.revision,
      body: body ?? this.body,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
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
    return (StringBuffer('WorkoutNotesCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('revision: $revision, ')
          ..write('body: $body, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutNoteSync extends Table
    with TableInfo<WorkoutNoteSync, WorkoutNoteSyncData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutNoteSync(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL PRIMARY KEY REFERENCES sessions(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  late final GeneratedColumn<int> enabled = GeneratedColumn<int>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (enabled IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _cloudMeta = const VerificationMeta('cloud');
  late final GeneratedColumn<String> cloud = GeneratedColumn<String>(
    'cloud',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _pendingBodyMeta = const VerificationMeta(
    'pendingBody',
  );
  late final GeneratedColumn<String> pendingBody = GeneratedColumn<String>(
    'pending_body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _pendingRevisionMeta = const VerificationMeta(
    'pendingRevision',
  );
  late final GeneratedColumn<int> pendingRevision = GeneratedColumn<int>(
    'pending_revision',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _conflictedMeta = const VerificationMeta(
    'conflicted',
  );
  late final GeneratedColumn<int> conflicted = GeneratedColumn<int>(
    'conflicted',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (conflicted IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    sessionId,
    enabled,
    cloud,
    pendingBody,
    pendingRevision,
    conflicted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_note_sync';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutNoteSyncData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('cloud')) {
      context.handle(
        _cloudMeta,
        cloud.isAcceptableOrUnknown(data['cloud']!, _cloudMeta),
      );
    }
    if (data.containsKey('pending_body')) {
      context.handle(
        _pendingBodyMeta,
        pendingBody.isAcceptableOrUnknown(
          data['pending_body']!,
          _pendingBodyMeta,
        ),
      );
    }
    if (data.containsKey('pending_revision')) {
      context.handle(
        _pendingRevisionMeta,
        pendingRevision.isAcceptableOrUnknown(
          data['pending_revision']!,
          _pendingRevisionMeta,
        ),
      );
    }
    if (data.containsKey('conflicted')) {
      context.handle(
        _conflictedMeta,
        conflicted.isAcceptableOrUnknown(data['conflicted']!, _conflictedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  WorkoutNoteSyncData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutNoteSyncData(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}enabled'],
      )!,
      cloud: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cloud'],
      ),
      pendingBody: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pending_body'],
      ),
      pendingRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pending_revision'],
      ),
      conflicted: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}conflicted'],
      )!,
    );
  }

  @override
  WorkoutNoteSync createAlias(String alias) {
    return WorkoutNoteSync(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK((pending_body IS NULL)=(pending_revision IS NULL))',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class WorkoutNoteSyncData extends DataClass
    implements Insertable<WorkoutNoteSyncData> {
  final String sessionId;
  final int enabled;
  final String? cloud;
  final String? pendingBody;
  final int? pendingRevision;
  final int conflicted;
  const WorkoutNoteSyncData({
    required this.sessionId,
    required this.enabled,
    this.cloud,
    this.pendingBody,
    this.pendingRevision,
    required this.conflicted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['enabled'] = Variable<int>(enabled);
    if (!nullToAbsent || cloud != null) {
      map['cloud'] = Variable<String>(cloud);
    }
    if (!nullToAbsent || pendingBody != null) {
      map['pending_body'] = Variable<String>(pendingBody);
    }
    if (!nullToAbsent || pendingRevision != null) {
      map['pending_revision'] = Variable<int>(pendingRevision);
    }
    map['conflicted'] = Variable<int>(conflicted);
    return map;
  }

  WorkoutNoteSyncCompanion toCompanion(bool nullToAbsent) {
    return WorkoutNoteSyncCompanion(
      sessionId: Value(sessionId),
      enabled: Value(enabled),
      cloud: cloud == null && nullToAbsent
          ? const Value.absent()
          : Value(cloud),
      pendingBody: pendingBody == null && nullToAbsent
          ? const Value.absent()
          : Value(pendingBody),
      pendingRevision: pendingRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(pendingRevision),
      conflicted: Value(conflicted),
    );
  }

  factory WorkoutNoteSyncData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutNoteSyncData(
      sessionId: serializer.fromJson<String>(json['session_id']),
      enabled: serializer.fromJson<int>(json['enabled']),
      cloud: serializer.fromJson<String?>(json['cloud']),
      pendingBody: serializer.fromJson<String?>(json['pending_body']),
      pendingRevision: serializer.fromJson<int?>(json['pending_revision']),
      conflicted: serializer.fromJson<int>(json['conflicted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'session_id': serializer.toJson<String>(sessionId),
      'enabled': serializer.toJson<int>(enabled),
      'cloud': serializer.toJson<String?>(cloud),
      'pending_body': serializer.toJson<String?>(pendingBody),
      'pending_revision': serializer.toJson<int?>(pendingRevision),
      'conflicted': serializer.toJson<int>(conflicted),
    };
  }

  WorkoutNoteSyncData copyWith({
    String? sessionId,
    int? enabled,
    Value<String?> cloud = const Value.absent(),
    Value<String?> pendingBody = const Value.absent(),
    Value<int?> pendingRevision = const Value.absent(),
    int? conflicted,
  }) => WorkoutNoteSyncData(
    sessionId: sessionId ?? this.sessionId,
    enabled: enabled ?? this.enabled,
    cloud: cloud.present ? cloud.value : this.cloud,
    pendingBody: pendingBody.present ? pendingBody.value : this.pendingBody,
    pendingRevision: pendingRevision.present
        ? pendingRevision.value
        : this.pendingRevision,
    conflicted: conflicted ?? this.conflicted,
  );
  WorkoutNoteSyncData copyWithCompanion(WorkoutNoteSyncCompanion data) {
    return WorkoutNoteSyncData(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      cloud: data.cloud.present ? data.cloud.value : this.cloud,
      pendingBody: data.pendingBody.present
          ? data.pendingBody.value
          : this.pendingBody,
      pendingRevision: data.pendingRevision.present
          ? data.pendingRevision.value
          : this.pendingRevision,
      conflicted: data.conflicted.present
          ? data.conflicted.value
          : this.conflicted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutNoteSyncData(')
          ..write('sessionId: $sessionId, ')
          ..write('enabled: $enabled, ')
          ..write('cloud: $cloud, ')
          ..write('pendingBody: $pendingBody, ')
          ..write('pendingRevision: $pendingRevision, ')
          ..write('conflicted: $conflicted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sessionId,
    enabled,
    cloud,
    pendingBody,
    pendingRevision,
    conflicted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutNoteSyncData &&
          other.sessionId == this.sessionId &&
          other.enabled == this.enabled &&
          other.cloud == this.cloud &&
          other.pendingBody == this.pendingBody &&
          other.pendingRevision == this.pendingRevision &&
          other.conflicted == this.conflicted);
}

class WorkoutNoteSyncCompanion extends UpdateCompanion<WorkoutNoteSyncData> {
  final Value<String> sessionId;
  final Value<int> enabled;
  final Value<String?> cloud;
  final Value<String?> pendingBody;
  final Value<int?> pendingRevision;
  final Value<int> conflicted;
  final Value<int> rowid;
  const WorkoutNoteSyncCompanion({
    this.sessionId = const Value.absent(),
    this.enabled = const Value.absent(),
    this.cloud = const Value.absent(),
    this.pendingBody = const Value.absent(),
    this.pendingRevision = const Value.absent(),
    this.conflicted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutNoteSyncCompanion.insert({
    required String sessionId,
    this.enabled = const Value.absent(),
    this.cloud = const Value.absent(),
    this.pendingBody = const Value.absent(),
    this.pendingRevision = const Value.absent(),
    this.conflicted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId);
  static Insertable<WorkoutNoteSyncData> custom({
    Expression<String>? sessionId,
    Expression<int>? enabled,
    Expression<String>? cloud,
    Expression<String>? pendingBody,
    Expression<int>? pendingRevision,
    Expression<int>? conflicted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (enabled != null) 'enabled': enabled,
      if (cloud != null) 'cloud': cloud,
      if (pendingBody != null) 'pending_body': pendingBody,
      if (pendingRevision != null) 'pending_revision': pendingRevision,
      if (conflicted != null) 'conflicted': conflicted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutNoteSyncCompanion copyWith({
    Value<String>? sessionId,
    Value<int>? enabled,
    Value<String?>? cloud,
    Value<String?>? pendingBody,
    Value<int?>? pendingRevision,
    Value<int>? conflicted,
    Value<int>? rowid,
  }) {
    return WorkoutNoteSyncCompanion(
      sessionId: sessionId ?? this.sessionId,
      enabled: enabled ?? this.enabled,
      cloud: cloud ?? this.cloud,
      pendingBody: pendingBody ?? this.pendingBody,
      pendingRevision: pendingRevision ?? this.pendingRevision,
      conflicted: conflicted ?? this.conflicted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<int>(enabled.value);
    }
    if (cloud.present) {
      map['cloud'] = Variable<String>(cloud.value);
    }
    if (pendingBody.present) {
      map['pending_body'] = Variable<String>(pendingBody.value);
    }
    if (pendingRevision.present) {
      map['pending_revision'] = Variable<int>(pendingRevision.value);
    }
    if (conflicted.present) {
      map['conflicted'] = Variable<int>(conflicted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutNoteSyncCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('enabled: $enabled, ')
          ..write('cloud: $cloud, ')
          ..write('pendingBody: $pendingBody, ')
          ..write('pendingRevision: $pendingRevision, ')
          ..write('conflicted: $conflicted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Exercises extends Table with TableInfo<Exercises, Exercise> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Exercises(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES sessions(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _ordinalMeta = const VerificationMeta(
    'ordinal',
  );
  late final GeneratedColumn<int> ordinal = GeneratedColumn<int>(
    'ordinal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _definitionMeta = const VerificationMeta(
    'definition',
  );
  late final GeneratedColumn<String> definition = GeneratedColumn<String>(
    'definition',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, sessionId, ordinal, definition];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'exercises';
  @override
  VerificationContext validateIntegrity(
    Insertable<Exercise> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('ordinal')) {
      context.handle(
        _ordinalMeta,
        ordinal.isAcceptableOrUnknown(data['ordinal']!, _ordinalMeta),
      );
    } else if (isInserting) {
      context.missing(_ordinalMeta);
    }
    if (data.containsKey('definition')) {
      context.handle(
        _definitionMeta,
        definition.isAcceptableOrUnknown(data['definition']!, _definitionMeta),
      );
    } else if (isInserting) {
      context.missing(_definitionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Exercise map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Exercise(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      ordinal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordinal'],
      )!,
      definition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}definition'],
      )!,
    );
  }

  @override
  Exercises createAlias(String alias) {
    return Exercises(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Exercise extends DataClass implements Insertable<Exercise> {
  final String id;
  final String sessionId;
  final int ordinal;
  final String definition;
  const Exercise({
    required this.id,
    required this.sessionId,
    required this.ordinal,
    required this.definition,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['ordinal'] = Variable<int>(ordinal);
    map['definition'] = Variable<String>(definition);
    return map;
  }

  ExercisesCompanion toCompanion(bool nullToAbsent) {
    return ExercisesCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      ordinal: Value(ordinal),
      definition: Value(definition),
    );
  }

  factory Exercise.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Exercise(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['session_id']),
      ordinal: serializer.fromJson<int>(json['ordinal']),
      definition: serializer.fromJson<String>(json['definition']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'session_id': serializer.toJson<String>(sessionId),
      'ordinal': serializer.toJson<int>(ordinal),
      'definition': serializer.toJson<String>(definition),
    };
  }

  Exercise copyWith({
    String? id,
    String? sessionId,
    int? ordinal,
    String? definition,
  }) => Exercise(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    ordinal: ordinal ?? this.ordinal,
    definition: definition ?? this.definition,
  );
  Exercise copyWithCompanion(ExercisesCompanion data) {
    return Exercise(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      ordinal: data.ordinal.present ? data.ordinal.value : this.ordinal,
      definition: data.definition.present
          ? data.definition.value
          : this.definition,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Exercise(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('ordinal: $ordinal, ')
          ..write('definition: $definition')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sessionId, ordinal, definition);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Exercise &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.ordinal == this.ordinal &&
          other.definition == this.definition);
}

class ExercisesCompanion extends UpdateCompanion<Exercise> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<int> ordinal;
  final Value<String> definition;
  final Value<int> rowid;
  const ExercisesCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.ordinal = const Value.absent(),
    this.definition = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExercisesCompanion.insert({
    required String id,
    required String sessionId,
    required int ordinal,
    required String definition,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       ordinal = Value(ordinal),
       definition = Value(definition);
  static Insertable<Exercise> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<int>? ordinal,
    Expression<String>? definition,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (ordinal != null) 'ordinal': ordinal,
      if (definition != null) 'definition': definition,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExercisesCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<int>? ordinal,
    Value<String>? definition,
    Value<int>? rowid,
  }) {
    return ExercisesCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      ordinal: ordinal ?? this.ordinal,
      definition: definition ?? this.definition,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (ordinal.present) {
      map['ordinal'] = Variable<int>(ordinal.value);
    }
    if (definition.present) {
      map['definition'] = Variable<String>(definition.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExercisesCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('ordinal: $ordinal, ')
          ..write('definition: $definition, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutSets extends Table with TableInfo<WorkoutSets, WorkoutSet> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutSets(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _exerciseIdMeta = const VerificationMeta(
    'exerciseId',
  );
  late final GeneratedColumn<String> exerciseId = GeneratedColumn<String>(
    'exercise_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES exercises(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _ordinalMeta = const VerificationMeta(
    'ordinal',
  );
  late final GeneratedColumn<int> ordinal = GeneratedColumn<int>(
    'ordinal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _prescriptionMeta = const VerificationMeta(
    'prescription',
  );
  late final GeneratedColumn<String> prescription = GeneratedColumn<String>(
    'prescription',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _observationMeta = const VerificationMeta(
    'observation',
  );
  late final GeneratedColumn<String> observation = GeneratedColumn<String>(
    'observation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    exerciseId,
    ordinal,
    prescription,
    observation,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_sets';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutSet> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('exercise_id')) {
      context.handle(
        _exerciseIdMeta,
        exerciseId.isAcceptableOrUnknown(data['exercise_id']!, _exerciseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_exerciseIdMeta);
    }
    if (data.containsKey('ordinal')) {
      context.handle(
        _ordinalMeta,
        ordinal.isAcceptableOrUnknown(data['ordinal']!, _ordinalMeta),
      );
    } else if (isInserting) {
      context.missing(_ordinalMeta);
    }
    if (data.containsKey('prescription')) {
      context.handle(
        _prescriptionMeta,
        prescription.isAcceptableOrUnknown(
          data['prescription']!,
          _prescriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_prescriptionMeta);
    }
    if (data.containsKey('observation')) {
      context.handle(
        _observationMeta,
        observation.isAcceptableOrUnknown(
          data['observation']!,
          _observationMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutSet map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutSet(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      exerciseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_id'],
      )!,
      ordinal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordinal'],
      )!,
      prescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prescription'],
      )!,
      observation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observation'],
      ),
    );
  }

  @override
  WorkoutSets createAlias(String alias) {
    return WorkoutSets(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutSet extends DataClass implements Insertable<WorkoutSet> {
  final String id;
  final String exerciseId;
  final int ordinal;
  final String prescription;
  final String? observation;
  const WorkoutSet({
    required this.id,
    required this.exerciseId,
    required this.ordinal,
    required this.prescription,
    this.observation,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['exercise_id'] = Variable<String>(exerciseId);
    map['ordinal'] = Variable<int>(ordinal);
    map['prescription'] = Variable<String>(prescription);
    if (!nullToAbsent || observation != null) {
      map['observation'] = Variable<String>(observation);
    }
    return map;
  }

  WorkoutSetsCompanion toCompanion(bool nullToAbsent) {
    return WorkoutSetsCompanion(
      id: Value(id),
      exerciseId: Value(exerciseId),
      ordinal: Value(ordinal),
      prescription: Value(prescription),
      observation: observation == null && nullToAbsent
          ? const Value.absent()
          : Value(observation),
    );
  }

  factory WorkoutSet.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutSet(
      id: serializer.fromJson<String>(json['id']),
      exerciseId: serializer.fromJson<String>(json['exercise_id']),
      ordinal: serializer.fromJson<int>(json['ordinal']),
      prescription: serializer.fromJson<String>(json['prescription']),
      observation: serializer.fromJson<String?>(json['observation']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'exercise_id': serializer.toJson<String>(exerciseId),
      'ordinal': serializer.toJson<int>(ordinal),
      'prescription': serializer.toJson<String>(prescription),
      'observation': serializer.toJson<String?>(observation),
    };
  }

  WorkoutSet copyWith({
    String? id,
    String? exerciseId,
    int? ordinal,
    String? prescription,
    Value<String?> observation = const Value.absent(),
  }) => WorkoutSet(
    id: id ?? this.id,
    exerciseId: exerciseId ?? this.exerciseId,
    ordinal: ordinal ?? this.ordinal,
    prescription: prescription ?? this.prescription,
    observation: observation.present ? observation.value : this.observation,
  );
  WorkoutSet copyWithCompanion(WorkoutSetsCompanion data) {
    return WorkoutSet(
      id: data.id.present ? data.id.value : this.id,
      exerciseId: data.exerciseId.present
          ? data.exerciseId.value
          : this.exerciseId,
      ordinal: data.ordinal.present ? data.ordinal.value : this.ordinal,
      prescription: data.prescription.present
          ? data.prescription.value
          : this.prescription,
      observation: data.observation.present
          ? data.observation.value
          : this.observation,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSet(')
          ..write('id: $id, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('ordinal: $ordinal, ')
          ..write('prescription: $prescription, ')
          ..write('observation: $observation')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, exerciseId, ordinal, prescription, observation);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutSet &&
          other.id == this.id &&
          other.exerciseId == this.exerciseId &&
          other.ordinal == this.ordinal &&
          other.prescription == this.prescription &&
          other.observation == this.observation);
}

class WorkoutSetsCompanion extends UpdateCompanion<WorkoutSet> {
  final Value<String> id;
  final Value<String> exerciseId;
  final Value<int> ordinal;
  final Value<String> prescription;
  final Value<String?> observation;
  final Value<int> rowid;
  const WorkoutSetsCompanion({
    this.id = const Value.absent(),
    this.exerciseId = const Value.absent(),
    this.ordinal = const Value.absent(),
    this.prescription = const Value.absent(),
    this.observation = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutSetsCompanion.insert({
    required String id,
    required String exerciseId,
    required int ordinal,
    required String prescription,
    this.observation = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       exerciseId = Value(exerciseId),
       ordinal = Value(ordinal),
       prescription = Value(prescription);
  static Insertable<WorkoutSet> custom({
    Expression<String>? id,
    Expression<String>? exerciseId,
    Expression<int>? ordinal,
    Expression<String>? prescription,
    Expression<String>? observation,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (ordinal != null) 'ordinal': ordinal,
      if (prescription != null) 'prescription': prescription,
      if (observation != null) 'observation': observation,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutSetsCompanion copyWith({
    Value<String>? id,
    Value<String>? exerciseId,
    Value<int>? ordinal,
    Value<String>? prescription,
    Value<String?>? observation,
    Value<int>? rowid,
  }) {
    return WorkoutSetsCompanion(
      id: id ?? this.id,
      exerciseId: exerciseId ?? this.exerciseId,
      ordinal: ordinal ?? this.ordinal,
      prescription: prescription ?? this.prescription,
      observation: observation ?? this.observation,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (exerciseId.present) {
      map['exercise_id'] = Variable<String>(exerciseId.value);
    }
    if (ordinal.present) {
      map['ordinal'] = Variable<int>(ordinal.value);
    }
    if (prescription.present) {
      map['prescription'] = Variable<String>(prescription.value);
    }
    if (observation.present) {
      map['observation'] = Variable<String>(observation.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSetsCompanion(')
          ..write('id: $id, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('ordinal: $ordinal, ')
          ..write('prescription: $prescription, ')
          ..write('observation: $observation, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalObservations extends Table
    with TableInfo<LocalObservations, LocalObservation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalObservations(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES sessions(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _localSeqMeta = const VerificationMeta(
    'localSeq',
  );
  late final GeneratedColumn<int> localSeq = GeneratedColumn<int>(
    'local_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _setIdMeta = const VerificationMeta('setId');
  late final GeneratedColumn<String> setId = GeneratedColumn<String>(
    'set_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [sessionId, localSeq, setId, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_observations';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalObservation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('local_seq')) {
      context.handle(
        _localSeqMeta,
        localSeq.isAcceptableOrUnknown(data['local_seq']!, _localSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_localSeqMeta);
    }
    if (data.containsKey('set_id')) {
      context.handle(
        _setIdMeta,
        setId.isAcceptableOrUnknown(data['set_id']!, _setIdMeta),
      );
    } else if (isInserting) {
      context.missing(_setIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId, localSeq};
  @override
  LocalObservation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalObservation(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      localSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_seq'],
      )!,
      setId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}set_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  LocalObservations createAlias(String alias) {
    return LocalObservations(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(session_id, local_seq)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class LocalObservation extends DataClass
    implements Insertable<LocalObservation> {
  final String sessionId;
  final int localSeq;
  final String setId;
  final String payload;
  const LocalObservation({
    required this.sessionId,
    required this.localSeq,
    required this.setId,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['local_seq'] = Variable<int>(localSeq);
    map['set_id'] = Variable<String>(setId);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  LocalObservationsCompanion toCompanion(bool nullToAbsent) {
    return LocalObservationsCompanion(
      sessionId: Value(sessionId),
      localSeq: Value(localSeq),
      setId: Value(setId),
      payload: Value(payload),
    );
  }

  factory LocalObservation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalObservation(
      sessionId: serializer.fromJson<String>(json['session_id']),
      localSeq: serializer.fromJson<int>(json['local_seq']),
      setId: serializer.fromJson<String>(json['set_id']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'session_id': serializer.toJson<String>(sessionId),
      'local_seq': serializer.toJson<int>(localSeq),
      'set_id': serializer.toJson<String>(setId),
      'payload': serializer.toJson<String>(payload),
    };
  }

  LocalObservation copyWith({
    String? sessionId,
    int? localSeq,
    String? setId,
    String? payload,
  }) => LocalObservation(
    sessionId: sessionId ?? this.sessionId,
    localSeq: localSeq ?? this.localSeq,
    setId: setId ?? this.setId,
    payload: payload ?? this.payload,
  );
  LocalObservation copyWithCompanion(LocalObservationsCompanion data) {
    return LocalObservation(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      localSeq: data.localSeq.present ? data.localSeq.value : this.localSeq,
      setId: data.setId.present ? data.setId.value : this.setId,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalObservation(')
          ..write('sessionId: $sessionId, ')
          ..write('localSeq: $localSeq, ')
          ..write('setId: $setId, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, localSeq, setId, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalObservation &&
          other.sessionId == this.sessionId &&
          other.localSeq == this.localSeq &&
          other.setId == this.setId &&
          other.payload == this.payload);
}

class LocalObservationsCompanion extends UpdateCompanion<LocalObservation> {
  final Value<String> sessionId;
  final Value<int> localSeq;
  final Value<String> setId;
  final Value<String> payload;
  final Value<int> rowid;
  const LocalObservationsCompanion({
    this.sessionId = const Value.absent(),
    this.localSeq = const Value.absent(),
    this.setId = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalObservationsCompanion.insert({
    required String sessionId,
    required int localSeq,
    required String setId,
    required String payload,
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       localSeq = Value(localSeq),
       setId = Value(setId),
       payload = Value(payload);
  static Insertable<LocalObservation> custom({
    Expression<String>? sessionId,
    Expression<int>? localSeq,
    Expression<String>? setId,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (localSeq != null) 'local_seq': localSeq,
      if (setId != null) 'set_id': setId,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalObservationsCompanion copyWith({
    Value<String>? sessionId,
    Value<int>? localSeq,
    Value<String>? setId,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return LocalObservationsCompanion(
      sessionId: sessionId ?? this.sessionId,
      localSeq: localSeq ?? this.localSeq,
      setId: setId ?? this.setId,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (localSeq.present) {
      map['local_seq'] = Variable<int>(localSeq.value);
    }
    if (setId.present) {
      map['set_id'] = Variable<String>(setId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalObservationsCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('localSeq: $localSeq, ')
          ..write('setId: $setId, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Outbox extends Table with TableInfo<Outbox, OutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Outbox(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mutationIdMeta = const VerificationMeta(
    'mutationId',
  );
  late final GeneratedColumn<String> mutationId = GeneratedColumn<String>(
    'mutation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localSeqMeta = const VerificationMeta(
    'localSeq',
  );
  late final GeneratedColumn<int> localSeq = GeneratedColumn<int>(
    'local_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _predecessorIdMeta = const VerificationMeta(
    'predecessorId',
  );
  late final GeneratedColumn<String> predecessorId = GeneratedColumn<String>(
    'predecessor_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _originBaseMeta = const VerificationMeta(
    'originBase',
  );
  late final GeneratedColumn<int> originBase = GeneratedColumn<int>(
    'origin_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _frozenBodyMeta = const VerificationMeta(
    'frozenBody',
  );
  late final GeneratedColumn<String> frozenBody = GeneratedColumn<String>(
    'frozen_body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _acceptedRevisionMeta = const VerificationMeta(
    'acceptedRevision',
  );
  late final GeneratedColumn<int> acceptedRevision = GeneratedColumn<int>(
    'accepted_revision',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (state IN (\'pending\', \'acknowledged\', \'conflict\', \'rejected\'))',
  );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _requestDigestMeta = const VerificationMeta(
    'requestDigest',
  );
  late final GeneratedColumn<String> requestDigest = GeneratedColumn<String>(
    'request_digest',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _wireVersionMeta = const VerificationMeta(
    'wireVersion',
  );
  late final GeneratedColumn<int> wireVersion = GeneratedColumn<int>(
    'wire_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1 CHECK (wire_version IN (1, 2))',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _originContextMeta = const VerificationMeta(
    'originContext',
  );
  late final GeneratedColumn<String> originContext = GeneratedColumn<String>(
    'origin_context',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _acceptedContextMeta = const VerificationMeta(
    'acceptedContext',
  );
  late final GeneratedColumn<String> acceptedContext = GeneratedColumn<String>(
    'accepted_context',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    mutationId,
    sessionId,
    localSeq,
    predecessorId,
    originBase,
    operation,
    frozenBody,
    acceptedRevision,
    state,
    attemptCount,
    lastError,
    requestDigest,
    wireVersion,
    originContext,
    acceptedContext,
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
    if (data.containsKey('mutation_id')) {
      context.handle(
        _mutationIdMeta,
        mutationId.isAcceptableOrUnknown(data['mutation_id']!, _mutationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mutationIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('local_seq')) {
      context.handle(
        _localSeqMeta,
        localSeq.isAcceptableOrUnknown(data['local_seq']!, _localSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_localSeqMeta);
    }
    if (data.containsKey('predecessor_id')) {
      context.handle(
        _predecessorIdMeta,
        predecessorId.isAcceptableOrUnknown(
          data['predecessor_id']!,
          _predecessorIdMeta,
        ),
      );
    }
    if (data.containsKey('origin_base')) {
      context.handle(
        _originBaseMeta,
        originBase.isAcceptableOrUnknown(data['origin_base']!, _originBaseMeta),
      );
    } else if (isInserting) {
      context.missing(_originBaseMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('frozen_body')) {
      context.handle(
        _frozenBodyMeta,
        frozenBody.isAcceptableOrUnknown(data['frozen_body']!, _frozenBodyMeta),
      );
    }
    if (data.containsKey('accepted_revision')) {
      context.handle(
        _acceptedRevisionMeta,
        acceptedRevision.isAcceptableOrUnknown(
          data['accepted_revision']!,
          _acceptedRevisionMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('request_digest')) {
      context.handle(
        _requestDigestMeta,
        requestDigest.isAcceptableOrUnknown(
          data['request_digest']!,
          _requestDigestMeta,
        ),
      );
    }
    if (data.containsKey('wire_version')) {
      context.handle(
        _wireVersionMeta,
        wireVersion.isAcceptableOrUnknown(
          data['wire_version']!,
          _wireVersionMeta,
        ),
      );
    }
    if (data.containsKey('origin_context')) {
      context.handle(
        _originContextMeta,
        originContext.isAcceptableOrUnknown(
          data['origin_context']!,
          _originContextMeta,
        ),
      );
    }
    if (data.containsKey('accepted_context')) {
      context.handle(
        _acceptedContextMeta,
        acceptedContext.isAcceptableOrUnknown(
          data['accepted_context']!,
          _acceptedContextMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mutationId};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {sessionId, localSeq},
  ];
  @override
  OutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxData(
      mutationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mutation_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      localSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_seq'],
      )!,
      predecessorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}predecessor_id'],
      ),
      originBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}origin_base'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      frozenBody: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frozen_body'],
      ),
      acceptedRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}accepted_revision'],
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      requestDigest: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_digest'],
      ),
      wireVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wire_version'],
      )!,
      originContext: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin_context'],
      ),
      acceptedContext: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}accepted_context'],
      ),
    );
  }

  @override
  Outbox createAlias(String alias) {
    return Outbox(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE(session_id, local_seq)'];
  @override
  bool get dontWriteConstraints => true;
}

class OutboxData extends DataClass implements Insertable<OutboxData> {
  final String mutationId;
  final String sessionId;
  final int localSeq;
  final String? predecessorId;
  final int originBase;
  final String operation;
  final String? frozenBody;
  final int? acceptedRevision;
  final String state;
  final int attemptCount;
  final String? lastError;
  final String? requestDigest;
  final int wireVersion;
  final String? originContext;
  final String? acceptedContext;
  const OutboxData({
    required this.mutationId,
    required this.sessionId,
    required this.localSeq,
    this.predecessorId,
    required this.originBase,
    required this.operation,
    this.frozenBody,
    this.acceptedRevision,
    required this.state,
    required this.attemptCount,
    this.lastError,
    this.requestDigest,
    required this.wireVersion,
    this.originContext,
    this.acceptedContext,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['mutation_id'] = Variable<String>(mutationId);
    map['session_id'] = Variable<String>(sessionId);
    map['local_seq'] = Variable<int>(localSeq);
    if (!nullToAbsent || predecessorId != null) {
      map['predecessor_id'] = Variable<String>(predecessorId);
    }
    map['origin_base'] = Variable<int>(originBase);
    map['operation'] = Variable<String>(operation);
    if (!nullToAbsent || frozenBody != null) {
      map['frozen_body'] = Variable<String>(frozenBody);
    }
    if (!nullToAbsent || acceptedRevision != null) {
      map['accepted_revision'] = Variable<int>(acceptedRevision);
    }
    map['state'] = Variable<String>(state);
    map['attempt_count'] = Variable<int>(attemptCount);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || requestDigest != null) {
      map['request_digest'] = Variable<String>(requestDigest);
    }
    map['wire_version'] = Variable<int>(wireVersion);
    if (!nullToAbsent || originContext != null) {
      map['origin_context'] = Variable<String>(originContext);
    }
    if (!nullToAbsent || acceptedContext != null) {
      map['accepted_context'] = Variable<String>(acceptedContext);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      mutationId: Value(mutationId),
      sessionId: Value(sessionId),
      localSeq: Value(localSeq),
      predecessorId: predecessorId == null && nullToAbsent
          ? const Value.absent()
          : Value(predecessorId),
      originBase: Value(originBase),
      operation: Value(operation),
      frozenBody: frozenBody == null && nullToAbsent
          ? const Value.absent()
          : Value(frozenBody),
      acceptedRevision: acceptedRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(acceptedRevision),
      state: Value(state),
      attemptCount: Value(attemptCount),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      requestDigest: requestDigest == null && nullToAbsent
          ? const Value.absent()
          : Value(requestDigest),
      wireVersion: Value(wireVersion),
      originContext: originContext == null && nullToAbsent
          ? const Value.absent()
          : Value(originContext),
      acceptedContext: acceptedContext == null && nullToAbsent
          ? const Value.absent()
          : Value(acceptedContext),
    );
  }

  factory OutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxData(
      mutationId: serializer.fromJson<String>(json['mutation_id']),
      sessionId: serializer.fromJson<String>(json['session_id']),
      localSeq: serializer.fromJson<int>(json['local_seq']),
      predecessorId: serializer.fromJson<String?>(json['predecessor_id']),
      originBase: serializer.fromJson<int>(json['origin_base']),
      operation: serializer.fromJson<String>(json['operation']),
      frozenBody: serializer.fromJson<String?>(json['frozen_body']),
      acceptedRevision: serializer.fromJson<int?>(json['accepted_revision']),
      state: serializer.fromJson<String>(json['state']),
      attemptCount: serializer.fromJson<int>(json['attempt_count']),
      lastError: serializer.fromJson<String?>(json['last_error']),
      requestDigest: serializer.fromJson<String?>(json['request_digest']),
      wireVersion: serializer.fromJson<int>(json['wire_version']),
      originContext: serializer.fromJson<String?>(json['origin_context']),
      acceptedContext: serializer.fromJson<String?>(json['accepted_context']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mutation_id': serializer.toJson<String>(mutationId),
      'session_id': serializer.toJson<String>(sessionId),
      'local_seq': serializer.toJson<int>(localSeq),
      'predecessor_id': serializer.toJson<String?>(predecessorId),
      'origin_base': serializer.toJson<int>(originBase),
      'operation': serializer.toJson<String>(operation),
      'frozen_body': serializer.toJson<String?>(frozenBody),
      'accepted_revision': serializer.toJson<int?>(acceptedRevision),
      'state': serializer.toJson<String>(state),
      'attempt_count': serializer.toJson<int>(attemptCount),
      'last_error': serializer.toJson<String?>(lastError),
      'request_digest': serializer.toJson<String?>(requestDigest),
      'wire_version': serializer.toJson<int>(wireVersion),
      'origin_context': serializer.toJson<String?>(originContext),
      'accepted_context': serializer.toJson<String?>(acceptedContext),
    };
  }

  OutboxData copyWith({
    String? mutationId,
    String? sessionId,
    int? localSeq,
    Value<String?> predecessorId = const Value.absent(),
    int? originBase,
    String? operation,
    Value<String?> frozenBody = const Value.absent(),
    Value<int?> acceptedRevision = const Value.absent(),
    String? state,
    int? attemptCount,
    Value<String?> lastError = const Value.absent(),
    Value<String?> requestDigest = const Value.absent(),
    int? wireVersion,
    Value<String?> originContext = const Value.absent(),
    Value<String?> acceptedContext = const Value.absent(),
  }) => OutboxData(
    mutationId: mutationId ?? this.mutationId,
    sessionId: sessionId ?? this.sessionId,
    localSeq: localSeq ?? this.localSeq,
    predecessorId: predecessorId.present
        ? predecessorId.value
        : this.predecessorId,
    originBase: originBase ?? this.originBase,
    operation: operation ?? this.operation,
    frozenBody: frozenBody.present ? frozenBody.value : this.frozenBody,
    acceptedRevision: acceptedRevision.present
        ? acceptedRevision.value
        : this.acceptedRevision,
    state: state ?? this.state,
    attemptCount: attemptCount ?? this.attemptCount,
    lastError: lastError.present ? lastError.value : this.lastError,
    requestDigest: requestDigest.present
        ? requestDigest.value
        : this.requestDigest,
    wireVersion: wireVersion ?? this.wireVersion,
    originContext: originContext.present
        ? originContext.value
        : this.originContext,
    acceptedContext: acceptedContext.present
        ? acceptedContext.value
        : this.acceptedContext,
  );
  OutboxData copyWithCompanion(OutboxCompanion data) {
    return OutboxData(
      mutationId: data.mutationId.present
          ? data.mutationId.value
          : this.mutationId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      localSeq: data.localSeq.present ? data.localSeq.value : this.localSeq,
      predecessorId: data.predecessorId.present
          ? data.predecessorId.value
          : this.predecessorId,
      originBase: data.originBase.present
          ? data.originBase.value
          : this.originBase,
      operation: data.operation.present ? data.operation.value : this.operation,
      frozenBody: data.frozenBody.present
          ? data.frozenBody.value
          : this.frozenBody,
      acceptedRevision: data.acceptedRevision.present
          ? data.acceptedRevision.value
          : this.acceptedRevision,
      state: data.state.present ? data.state.value : this.state,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      requestDigest: data.requestDigest.present
          ? data.requestDigest.value
          : this.requestDigest,
      wireVersion: data.wireVersion.present
          ? data.wireVersion.value
          : this.wireVersion,
      originContext: data.originContext.present
          ? data.originContext.value
          : this.originContext,
      acceptedContext: data.acceptedContext.present
          ? data.acceptedContext.value
          : this.acceptedContext,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxData(')
          ..write('mutationId: $mutationId, ')
          ..write('sessionId: $sessionId, ')
          ..write('localSeq: $localSeq, ')
          ..write('predecessorId: $predecessorId, ')
          ..write('originBase: $originBase, ')
          ..write('operation: $operation, ')
          ..write('frozenBody: $frozenBody, ')
          ..write('acceptedRevision: $acceptedRevision, ')
          ..write('state: $state, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastError: $lastError, ')
          ..write('requestDigest: $requestDigest, ')
          ..write('wireVersion: $wireVersion, ')
          ..write('originContext: $originContext, ')
          ..write('acceptedContext: $acceptedContext')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    mutationId,
    sessionId,
    localSeq,
    predecessorId,
    originBase,
    operation,
    frozenBody,
    acceptedRevision,
    state,
    attemptCount,
    lastError,
    requestDigest,
    wireVersion,
    originContext,
    acceptedContext,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxData &&
          other.mutationId == this.mutationId &&
          other.sessionId == this.sessionId &&
          other.localSeq == this.localSeq &&
          other.predecessorId == this.predecessorId &&
          other.originBase == this.originBase &&
          other.operation == this.operation &&
          other.frozenBody == this.frozenBody &&
          other.acceptedRevision == this.acceptedRevision &&
          other.state == this.state &&
          other.attemptCount == this.attemptCount &&
          other.lastError == this.lastError &&
          other.requestDigest == this.requestDigest &&
          other.wireVersion == this.wireVersion &&
          other.originContext == this.originContext &&
          other.acceptedContext == this.acceptedContext);
}

class OutboxCompanion extends UpdateCompanion<OutboxData> {
  final Value<String> mutationId;
  final Value<String> sessionId;
  final Value<int> localSeq;
  final Value<String?> predecessorId;
  final Value<int> originBase;
  final Value<String> operation;
  final Value<String?> frozenBody;
  final Value<int?> acceptedRevision;
  final Value<String> state;
  final Value<int> attemptCount;
  final Value<String?> lastError;
  final Value<String?> requestDigest;
  final Value<int> wireVersion;
  final Value<String?> originContext;
  final Value<String?> acceptedContext;
  final Value<int> rowid;
  const OutboxCompanion({
    this.mutationId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.localSeq = const Value.absent(),
    this.predecessorId = const Value.absent(),
    this.originBase = const Value.absent(),
    this.operation = const Value.absent(),
    this.frozenBody = const Value.absent(),
    this.acceptedRevision = const Value.absent(),
    this.state = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.requestDigest = const Value.absent(),
    this.wireVersion = const Value.absent(),
    this.originContext = const Value.absent(),
    this.acceptedContext = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxCompanion.insert({
    required String mutationId,
    required String sessionId,
    required int localSeq,
    this.predecessorId = const Value.absent(),
    required int originBase,
    required String operation,
    this.frozenBody = const Value.absent(),
    this.acceptedRevision = const Value.absent(),
    required String state,
    this.attemptCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.requestDigest = const Value.absent(),
    this.wireVersion = const Value.absent(),
    this.originContext = const Value.absent(),
    this.acceptedContext = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : mutationId = Value(mutationId),
       sessionId = Value(sessionId),
       localSeq = Value(localSeq),
       originBase = Value(originBase),
       operation = Value(operation),
       state = Value(state);
  static Insertable<OutboxData> custom({
    Expression<String>? mutationId,
    Expression<String>? sessionId,
    Expression<int>? localSeq,
    Expression<String>? predecessorId,
    Expression<int>? originBase,
    Expression<String>? operation,
    Expression<String>? frozenBody,
    Expression<int>? acceptedRevision,
    Expression<String>? state,
    Expression<int>? attemptCount,
    Expression<String>? lastError,
    Expression<String>? requestDigest,
    Expression<int>? wireVersion,
    Expression<String>? originContext,
    Expression<String>? acceptedContext,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mutationId != null) 'mutation_id': mutationId,
      if (sessionId != null) 'session_id': sessionId,
      if (localSeq != null) 'local_seq': localSeq,
      if (predecessorId != null) 'predecessor_id': predecessorId,
      if (originBase != null) 'origin_base': originBase,
      if (operation != null) 'operation': operation,
      if (frozenBody != null) 'frozen_body': frozenBody,
      if (acceptedRevision != null) 'accepted_revision': acceptedRevision,
      if (state != null) 'state': state,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (lastError != null) 'last_error': lastError,
      if (requestDigest != null) 'request_digest': requestDigest,
      if (wireVersion != null) 'wire_version': wireVersion,
      if (originContext != null) 'origin_context': originContext,
      if (acceptedContext != null) 'accepted_context': acceptedContext,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxCompanion copyWith({
    Value<String>? mutationId,
    Value<String>? sessionId,
    Value<int>? localSeq,
    Value<String?>? predecessorId,
    Value<int>? originBase,
    Value<String>? operation,
    Value<String?>? frozenBody,
    Value<int?>? acceptedRevision,
    Value<String>? state,
    Value<int>? attemptCount,
    Value<String?>? lastError,
    Value<String?>? requestDigest,
    Value<int>? wireVersion,
    Value<String?>? originContext,
    Value<String?>? acceptedContext,
    Value<int>? rowid,
  }) {
    return OutboxCompanion(
      mutationId: mutationId ?? this.mutationId,
      sessionId: sessionId ?? this.sessionId,
      localSeq: localSeq ?? this.localSeq,
      predecessorId: predecessorId ?? this.predecessorId,
      originBase: originBase ?? this.originBase,
      operation: operation ?? this.operation,
      frozenBody: frozenBody ?? this.frozenBody,
      acceptedRevision: acceptedRevision ?? this.acceptedRevision,
      state: state ?? this.state,
      attemptCount: attemptCount ?? this.attemptCount,
      lastError: lastError ?? this.lastError,
      requestDigest: requestDigest ?? this.requestDigest,
      wireVersion: wireVersion ?? this.wireVersion,
      originContext: originContext ?? this.originContext,
      acceptedContext: acceptedContext ?? this.acceptedContext,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mutationId.present) {
      map['mutation_id'] = Variable<String>(mutationId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (localSeq.present) {
      map['local_seq'] = Variable<int>(localSeq.value);
    }
    if (predecessorId.present) {
      map['predecessor_id'] = Variable<String>(predecessorId.value);
    }
    if (originBase.present) {
      map['origin_base'] = Variable<int>(originBase.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (frozenBody.present) {
      map['frozen_body'] = Variable<String>(frozenBody.value);
    }
    if (acceptedRevision.present) {
      map['accepted_revision'] = Variable<int>(acceptedRevision.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (requestDigest.present) {
      map['request_digest'] = Variable<String>(requestDigest.value);
    }
    if (wireVersion.present) {
      map['wire_version'] = Variable<int>(wireVersion.value);
    }
    if (originContext.present) {
      map['origin_context'] = Variable<String>(originContext.value);
    }
    if (acceptedContext.present) {
      map['accepted_context'] = Variable<String>(acceptedContext.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('mutationId: $mutationId, ')
          ..write('sessionId: $sessionId, ')
          ..write('localSeq: $localSeq, ')
          ..write('predecessorId: $predecessorId, ')
          ..write('originBase: $originBase, ')
          ..write('operation: $operation, ')
          ..write('frozenBody: $frozenBody, ')
          ..write('acceptedRevision: $acceptedRevision, ')
          ..write('state: $state, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastError: $lastError, ')
          ..write('requestDigest: $requestDigest, ')
          ..write('wireVersion: $wireVersion, ')
          ..write('originContext: $originContext, ')
          ..write('acceptedContext: $acceptedContext, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Shadows extends Table with TableInfo<Shadows, Shadow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Shadows(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _projectionMeta = const VerificationMeta(
    'projection',
  );
  late final GeneratedColumn<String> projection = GeneratedColumn<String>(
    'projection',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _recoveryContextMeta = const VerificationMeta(
    'recoveryContext',
  );
  late final GeneratedColumn<String> recoveryContext = GeneratedColumn<String>(
    'recovery_context',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    sessionId,
    revision,
    projection,
    recoveryContext,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shadows';
  @override
  VerificationContext validateIntegrity(
    Insertable<Shadow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('projection')) {
      context.handle(
        _projectionMeta,
        projection.isAcceptableOrUnknown(data['projection']!, _projectionMeta),
      );
    }
    if (data.containsKey('recovery_context')) {
      context.handle(
        _recoveryContextMeta,
        recoveryContext.isAcceptableOrUnknown(
          data['recovery_context']!,
          _recoveryContextMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  Shadow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Shadow(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      projection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}projection'],
      ),
      recoveryContext: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recovery_context'],
      ),
    );
  }

  @override
  Shadows createAlias(String alias) {
    return Shadows(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Shadow extends DataClass implements Insertable<Shadow> {
  final String sessionId;
  final int revision;
  final String? projection;
  final String? recoveryContext;
  const Shadow({
    required this.sessionId,
    required this.revision,
    this.projection,
    this.recoveryContext,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || projection != null) {
      map['projection'] = Variable<String>(projection);
    }
    if (!nullToAbsent || recoveryContext != null) {
      map['recovery_context'] = Variable<String>(recoveryContext);
    }
    return map;
  }

  ShadowsCompanion toCompanion(bool nullToAbsent) {
    return ShadowsCompanion(
      sessionId: Value(sessionId),
      revision: Value(revision),
      projection: projection == null && nullToAbsent
          ? const Value.absent()
          : Value(projection),
      recoveryContext: recoveryContext == null && nullToAbsent
          ? const Value.absent()
          : Value(recoveryContext),
    );
  }

  factory Shadow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Shadow(
      sessionId: serializer.fromJson<String>(json['session_id']),
      revision: serializer.fromJson<int>(json['revision']),
      projection: serializer.fromJson<String?>(json['projection']),
      recoveryContext: serializer.fromJson<String?>(json['recovery_context']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'session_id': serializer.toJson<String>(sessionId),
      'revision': serializer.toJson<int>(revision),
      'projection': serializer.toJson<String?>(projection),
      'recovery_context': serializer.toJson<String?>(recoveryContext),
    };
  }

  Shadow copyWith({
    String? sessionId,
    int? revision,
    Value<String?> projection = const Value.absent(),
    Value<String?> recoveryContext = const Value.absent(),
  }) => Shadow(
    sessionId: sessionId ?? this.sessionId,
    revision: revision ?? this.revision,
    projection: projection.present ? projection.value : this.projection,
    recoveryContext: recoveryContext.present
        ? recoveryContext.value
        : this.recoveryContext,
  );
  Shadow copyWithCompanion(ShadowsCompanion data) {
    return Shadow(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      revision: data.revision.present ? data.revision.value : this.revision,
      projection: data.projection.present
          ? data.projection.value
          : this.projection,
      recoveryContext: data.recoveryContext.present
          ? data.recoveryContext.value
          : this.recoveryContext,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Shadow(')
          ..write('sessionId: $sessionId, ')
          ..write('revision: $revision, ')
          ..write('projection: $projection, ')
          ..write('recoveryContext: $recoveryContext')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(sessionId, revision, projection, recoveryContext);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Shadow &&
          other.sessionId == this.sessionId &&
          other.revision == this.revision &&
          other.projection == this.projection &&
          other.recoveryContext == this.recoveryContext);
}

class ShadowsCompanion extends UpdateCompanion<Shadow> {
  final Value<String> sessionId;
  final Value<int> revision;
  final Value<String?> projection;
  final Value<String?> recoveryContext;
  final Value<int> rowid;
  const ShadowsCompanion({
    this.sessionId = const Value.absent(),
    this.revision = const Value.absent(),
    this.projection = const Value.absent(),
    this.recoveryContext = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShadowsCompanion.insert({
    required String sessionId,
    required int revision,
    this.projection = const Value.absent(),
    this.recoveryContext = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       revision = Value(revision);
  static Insertable<Shadow> custom({
    Expression<String>? sessionId,
    Expression<int>? revision,
    Expression<String>? projection,
    Expression<String>? recoveryContext,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (revision != null) 'revision': revision,
      if (projection != null) 'projection': projection,
      if (recoveryContext != null) 'recovery_context': recoveryContext,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShadowsCompanion copyWith({
    Value<String>? sessionId,
    Value<int>? revision,
    Value<String?>? projection,
    Value<String?>? recoveryContext,
    Value<int>? rowid,
  }) {
    return ShadowsCompanion(
      sessionId: sessionId ?? this.sessionId,
      revision: revision ?? this.revision,
      projection: projection ?? this.projection,
      recoveryContext: recoveryContext ?? this.recoveryContext,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (projection.present) {
      map['projection'] = Variable<String>(projection.value);
    }
    if (recoveryContext.present) {
      map['recovery_context'] = Variable<String>(recoveryContext.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShadowsCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('revision: $revision, ')
          ..write('projection: $projection, ')
          ..write('recoveryContext: $recoveryContext, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Drafts extends Table with TableInfo<Drafts, Draft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Drafts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _setIdMeta = const VerificationMeta('setId');
  late final GeneratedColumn<String> setId = GeneratedColumn<String>(
    'set_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL PRIMARY KEY REFERENCES workout_sets(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _valuesJsonMeta = const VerificationMeta(
    'valuesJson',
  );
  late final GeneratedColumn<String> valuesJson = GeneratedColumn<String>(
    'values_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [setId, valuesJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Draft> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('set_id')) {
      context.handle(
        _setIdMeta,
        setId.isAcceptableOrUnknown(data['set_id']!, _setIdMeta),
      );
    } else if (isInserting) {
      context.missing(_setIdMeta);
    }
    if (data.containsKey('values_json')) {
      context.handle(
        _valuesJsonMeta,
        valuesJson.isAcceptableOrUnknown(data['values_json']!, _valuesJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_valuesJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {setId};
  @override
  Draft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Draft(
      setId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}set_id'],
      )!,
      valuesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}values_json'],
      )!,
    );
  }

  @override
  Drafts createAlias(String alias) {
    return Drafts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Draft extends DataClass implements Insertable<Draft> {
  final String setId;
  final String valuesJson;
  const Draft({required this.setId, required this.valuesJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['set_id'] = Variable<String>(setId);
    map['values_json'] = Variable<String>(valuesJson);
    return map;
  }

  DraftsCompanion toCompanion(bool nullToAbsent) {
    return DraftsCompanion(setId: Value(setId), valuesJson: Value(valuesJson));
  }

  factory Draft.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Draft(
      setId: serializer.fromJson<String>(json['set_id']),
      valuesJson: serializer.fromJson<String>(json['values_json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'set_id': serializer.toJson<String>(setId),
      'values_json': serializer.toJson<String>(valuesJson),
    };
  }

  Draft copyWith({String? setId, String? valuesJson}) => Draft(
    setId: setId ?? this.setId,
    valuesJson: valuesJson ?? this.valuesJson,
  );
  Draft copyWithCompanion(DraftsCompanion data) {
    return Draft(
      setId: data.setId.present ? data.setId.value : this.setId,
      valuesJson: data.valuesJson.present
          ? data.valuesJson.value
          : this.valuesJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Draft(')
          ..write('setId: $setId, ')
          ..write('valuesJson: $valuesJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(setId, valuesJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Draft &&
          other.setId == this.setId &&
          other.valuesJson == this.valuesJson);
}

class DraftsCompanion extends UpdateCompanion<Draft> {
  final Value<String> setId;
  final Value<String> valuesJson;
  final Value<int> rowid;
  const DraftsCompanion({
    this.setId = const Value.absent(),
    this.valuesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DraftsCompanion.insert({
    required String setId,
    required String valuesJson,
    this.rowid = const Value.absent(),
  }) : setId = Value(setId),
       valuesJson = Value(valuesJson);
  static Insertable<Draft> custom({
    Expression<String>? setId,
    Expression<String>? valuesJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (setId != null) 'set_id': setId,
      if (valuesJson != null) 'values_json': valuesJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DraftsCompanion copyWith({
    Value<String>? setId,
    Value<String>? valuesJson,
    Value<int>? rowid,
  }) {
    return DraftsCompanion(
      setId: setId ?? this.setId,
      valuesJson: valuesJson ?? this.valuesJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (setId.present) {
      map['set_id'] = Variable<String>(setId.value);
    }
    if (valuesJson.present) {
      map['values_json'] = Variable<String>(valuesJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftsCompanion(')
          ..write('setId: $setId, ')
          ..write('valuesJson: $valuesJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class RestTimers extends Table with TableInfo<RestTimers, RestTimer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  RestTimers(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL PRIMARY KEY REFERENCES sessions(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _anchorMeta = const VerificationMeta('anchor');
  late final GeneratedColumn<String> anchor = GeneratedColumn<String>(
    'anchor',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _deadlineMeta = const VerificationMeta(
    'deadline',
  );
  late final GeneratedColumn<String> deadline = GeneratedColumn<String>(
    'deadline',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _monotonicUsMeta = const VerificationMeta(
    'monotonicUs',
  );
  late final GeneratedColumn<int> monotonicUs = GeneratedColumn<int>(
    'monotonic_us',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _continuityIdMeta = const VerificationMeta(
    'continuityId',
  );
  late final GeneratedColumn<String> continuityId = GeneratedColumn<String>(
    'continuity_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _uncertainMeta = const VerificationMeta(
    'uncertain',
  );
  late final GeneratedColumn<int> uncertain = GeneratedColumn<int>(
    'uncertain',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (uncertain IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    sessionId,
    anchor,
    deadline,
    monotonicUs,
    continuityId,
    uncertain,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rest_timers';
  @override
  VerificationContext validateIntegrity(
    Insertable<RestTimer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('anchor')) {
      context.handle(
        _anchorMeta,
        anchor.isAcceptableOrUnknown(data['anchor']!, _anchorMeta),
      );
    } else if (isInserting) {
      context.missing(_anchorMeta);
    }
    if (data.containsKey('deadline')) {
      context.handle(
        _deadlineMeta,
        deadline.isAcceptableOrUnknown(data['deadline']!, _deadlineMeta),
      );
    } else if (isInserting) {
      context.missing(_deadlineMeta);
    }
    if (data.containsKey('monotonic_us')) {
      context.handle(
        _monotonicUsMeta,
        monotonicUs.isAcceptableOrUnknown(
          data['monotonic_us']!,
          _monotonicUsMeta,
        ),
      );
    }
    if (data.containsKey('continuity_id')) {
      context.handle(
        _continuityIdMeta,
        continuityId.isAcceptableOrUnknown(
          data['continuity_id']!,
          _continuityIdMeta,
        ),
      );
    }
    if (data.containsKey('uncertain')) {
      context.handle(
        _uncertainMeta,
        uncertain.isAcceptableOrUnknown(data['uncertain']!, _uncertainMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  RestTimer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RestTimer(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      anchor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anchor'],
      )!,
      deadline: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deadline'],
      )!,
      monotonicUs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}monotonic_us'],
      ),
      continuityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}continuity_id'],
      ),
      uncertain: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}uncertain'],
      )!,
    );
  }

  @override
  RestTimers createAlias(String alias) {
    return RestTimers(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class RestTimer extends DataClass implements Insertable<RestTimer> {
  final String sessionId;
  final String anchor;
  final String deadline;
  final int? monotonicUs;
  final String? continuityId;
  final int uncertain;
  const RestTimer({
    required this.sessionId,
    required this.anchor,
    required this.deadline,
    this.monotonicUs,
    this.continuityId,
    required this.uncertain,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['anchor'] = Variable<String>(anchor);
    map['deadline'] = Variable<String>(deadline);
    if (!nullToAbsent || monotonicUs != null) {
      map['monotonic_us'] = Variable<int>(monotonicUs);
    }
    if (!nullToAbsent || continuityId != null) {
      map['continuity_id'] = Variable<String>(continuityId);
    }
    map['uncertain'] = Variable<int>(uncertain);
    return map;
  }

  RestTimersCompanion toCompanion(bool nullToAbsent) {
    return RestTimersCompanion(
      sessionId: Value(sessionId),
      anchor: Value(anchor),
      deadline: Value(deadline),
      monotonicUs: monotonicUs == null && nullToAbsent
          ? const Value.absent()
          : Value(monotonicUs),
      continuityId: continuityId == null && nullToAbsent
          ? const Value.absent()
          : Value(continuityId),
      uncertain: Value(uncertain),
    );
  }

  factory RestTimer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RestTimer(
      sessionId: serializer.fromJson<String>(json['session_id']),
      anchor: serializer.fromJson<String>(json['anchor']),
      deadline: serializer.fromJson<String>(json['deadline']),
      monotonicUs: serializer.fromJson<int?>(json['monotonic_us']),
      continuityId: serializer.fromJson<String?>(json['continuity_id']),
      uncertain: serializer.fromJson<int>(json['uncertain']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'session_id': serializer.toJson<String>(sessionId),
      'anchor': serializer.toJson<String>(anchor),
      'deadline': serializer.toJson<String>(deadline),
      'monotonic_us': serializer.toJson<int?>(monotonicUs),
      'continuity_id': serializer.toJson<String?>(continuityId),
      'uncertain': serializer.toJson<int>(uncertain),
    };
  }

  RestTimer copyWith({
    String? sessionId,
    String? anchor,
    String? deadline,
    Value<int?> monotonicUs = const Value.absent(),
    Value<String?> continuityId = const Value.absent(),
    int? uncertain,
  }) => RestTimer(
    sessionId: sessionId ?? this.sessionId,
    anchor: anchor ?? this.anchor,
    deadline: deadline ?? this.deadline,
    monotonicUs: monotonicUs.present ? monotonicUs.value : this.monotonicUs,
    continuityId: continuityId.present ? continuityId.value : this.continuityId,
    uncertain: uncertain ?? this.uncertain,
  );
  RestTimer copyWithCompanion(RestTimersCompanion data) {
    return RestTimer(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      anchor: data.anchor.present ? data.anchor.value : this.anchor,
      deadline: data.deadline.present ? data.deadline.value : this.deadline,
      monotonicUs: data.monotonicUs.present
          ? data.monotonicUs.value
          : this.monotonicUs,
      continuityId: data.continuityId.present
          ? data.continuityId.value
          : this.continuityId,
      uncertain: data.uncertain.present ? data.uncertain.value : this.uncertain,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RestTimer(')
          ..write('sessionId: $sessionId, ')
          ..write('anchor: $anchor, ')
          ..write('deadline: $deadline, ')
          ..write('monotonicUs: $monotonicUs, ')
          ..write('continuityId: $continuityId, ')
          ..write('uncertain: $uncertain')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sessionId,
    anchor,
    deadline,
    monotonicUs,
    continuityId,
    uncertain,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RestTimer &&
          other.sessionId == this.sessionId &&
          other.anchor == this.anchor &&
          other.deadline == this.deadline &&
          other.monotonicUs == this.monotonicUs &&
          other.continuityId == this.continuityId &&
          other.uncertain == this.uncertain);
}

class RestTimersCompanion extends UpdateCompanion<RestTimer> {
  final Value<String> sessionId;
  final Value<String> anchor;
  final Value<String> deadline;
  final Value<int?> monotonicUs;
  final Value<String?> continuityId;
  final Value<int> uncertain;
  final Value<int> rowid;
  const RestTimersCompanion({
    this.sessionId = const Value.absent(),
    this.anchor = const Value.absent(),
    this.deadline = const Value.absent(),
    this.monotonicUs = const Value.absent(),
    this.continuityId = const Value.absent(),
    this.uncertain = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RestTimersCompanion.insert({
    required String sessionId,
    required String anchor,
    required String deadline,
    this.monotonicUs = const Value.absent(),
    this.continuityId = const Value.absent(),
    this.uncertain = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       anchor = Value(anchor),
       deadline = Value(deadline);
  static Insertable<RestTimer> custom({
    Expression<String>? sessionId,
    Expression<String>? anchor,
    Expression<String>? deadline,
    Expression<int>? monotonicUs,
    Expression<String>? continuityId,
    Expression<int>? uncertain,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (anchor != null) 'anchor': anchor,
      if (deadline != null) 'deadline': deadline,
      if (monotonicUs != null) 'monotonic_us': monotonicUs,
      if (continuityId != null) 'continuity_id': continuityId,
      if (uncertain != null) 'uncertain': uncertain,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RestTimersCompanion copyWith({
    Value<String>? sessionId,
    Value<String>? anchor,
    Value<String>? deadline,
    Value<int?>? monotonicUs,
    Value<String?>? continuityId,
    Value<int>? uncertain,
    Value<int>? rowid,
  }) {
    return RestTimersCompanion(
      sessionId: sessionId ?? this.sessionId,
      anchor: anchor ?? this.anchor,
      deadline: deadline ?? this.deadline,
      monotonicUs: monotonicUs ?? this.monotonicUs,
      continuityId: continuityId ?? this.continuityId,
      uncertain: uncertain ?? this.uncertain,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (anchor.present) {
      map['anchor'] = Variable<String>(anchor.value);
    }
    if (deadline.present) {
      map['deadline'] = Variable<String>(deadline.value);
    }
    if (monotonicUs.present) {
      map['monotonic_us'] = Variable<int>(monotonicUs.value);
    }
    if (continuityId.present) {
      map['continuity_id'] = Variable<String>(continuityId.value);
    }
    if (uncertain.present) {
      map['uncertain'] = Variable<int>(uncertain.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RestTimersCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('anchor: $anchor, ')
          ..write('deadline: $deadline, ')
          ..write('monotonicUs: $monotonicUs, ')
          ..write('continuityId: $continuityId, ')
          ..write('uncertain: $uncertain, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class RetiredIds extends Table with TableInfo<RetiredIds, RetiredId> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  RetiredIds(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  @override
  List<GeneratedColumn> get $columns => [id];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'retired_ids';
  @override
  VerificationContext validateIntegrity(
    Insertable<RetiredId> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RetiredId map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RetiredId(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
    );
  }

  @override
  RetiredIds createAlias(String alias) {
    return RetiredIds(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class RetiredId extends DataClass implements Insertable<RetiredId> {
  final String id;
  const RetiredId({required this.id});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    return map;
  }

  RetiredIdsCompanion toCompanion(bool nullToAbsent) {
    return RetiredIdsCompanion(id: Value(id));
  }

  factory RetiredId.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RetiredId(id: serializer.fromJson<String>(json['id']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'id': serializer.toJson<String>(id)};
  }

  RetiredId copyWith({String? id}) => RetiredId(id: id ?? this.id);
  RetiredId copyWithCompanion(RetiredIdsCompanion data) {
    return RetiredId(id: data.id.present ? data.id.value : this.id);
  }

  @override
  String toString() {
    return (StringBuffer('RetiredId(')
          ..write('id: $id')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => id.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is RetiredId && other.id == this.id);
}

class RetiredIdsCompanion extends UpdateCompanion<RetiredId> {
  final Value<String> id;
  final Value<int> rowid;
  const RetiredIdsCompanion({
    this.id = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RetiredIdsCompanion.insert({
    required String id,
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<RetiredId> custom({
    Expression<String>? id,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RetiredIdsCompanion copyWith({Value<String>? id, Value<int>? rowid}) {
    return RetiredIdsCompanion(id: id ?? this.id, rowid: rowid ?? this.rowid);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RetiredIdsCompanion(')
          ..write('id: $id, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SyncMetadata extends Table
    with TableInfo<SyncMetadata, SyncMetadataData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SyncMetadata(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _singletonMeta = const VerificationMeta(
    'singleton',
  );
  late final GeneratedColumn<int> singleton = GeneratedColumn<int>(
    'singleton',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (singleton = 1)',
  );
  static const VerificationMeta _generationMeta = const VerificationMeta(
    'generation',
  );
  late final GeneratedColumn<String> generation = GeneratedColumn<String>(
    'generation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _erasureEpochMeta = const VerificationMeta(
    'erasureEpoch',
  );
  late final GeneratedColumn<int> erasureEpoch = GeneratedColumn<int>(
    'erasure_epoch',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _remoteDisabledMeta = const VerificationMeta(
    'remoteDisabled',
  );
  late final GeneratedColumn<int> remoteDisabled = GeneratedColumn<int>(
    'remote_disabled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _retryAttemptMeta = const VerificationMeta(
    'retryAttempt',
  );
  late final GeneratedColumn<int> retryAttempt = GeneratedColumn<int>(
    'retry_attempt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _nextAttemptMeta = const VerificationMeta(
    'nextAttempt',
  );
  late final GeneratedColumn<String> nextAttempt = GeneratedColumn<String>(
    'next_attempt',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    singleton,
    generation,
    position,
    erasureEpoch,
    remoteDisabled,
    retryAttempt,
    nextAttempt,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_metadata';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncMetadataData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('singleton')) {
      context.handle(
        _singletonMeta,
        singleton.isAcceptableOrUnknown(data['singleton']!, _singletonMeta),
      );
    }
    if (data.containsKey('generation')) {
      context.handle(
        _generationMeta,
        generation.isAcceptableOrUnknown(data['generation']!, _generationMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('erasure_epoch')) {
      context.handle(
        _erasureEpochMeta,
        erasureEpoch.isAcceptableOrUnknown(
          data['erasure_epoch']!,
          _erasureEpochMeta,
        ),
      );
    }
    if (data.containsKey('remote_disabled')) {
      context.handle(
        _remoteDisabledMeta,
        remoteDisabled.isAcceptableOrUnknown(
          data['remote_disabled']!,
          _remoteDisabledMeta,
        ),
      );
    }
    if (data.containsKey('retry_attempt')) {
      context.handle(
        _retryAttemptMeta,
        retryAttempt.isAcceptableOrUnknown(
          data['retry_attempt']!,
          _retryAttemptMeta,
        ),
      );
    }
    if (data.containsKey('next_attempt')) {
      context.handle(
        _nextAttemptMeta,
        nextAttempt.isAcceptableOrUnknown(
          data['next_attempt']!,
          _nextAttemptMeta,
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
  Set<GeneratedColumn> get $primaryKey => {singleton};
  @override
  SyncMetadataData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMetadataData(
      singleton: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}singleton'],
      )!,
      generation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}generation'],
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      erasureEpoch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}erasure_epoch'],
      )!,
      remoteDisabled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_disabled'],
      )!,
      retryAttempt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_attempt'],
      )!,
      nextAttempt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}next_attempt'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  SyncMetadata createAlias(String alias) {
    return SyncMetadata(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class SyncMetadataData extends DataClass
    implements Insertable<SyncMetadataData> {
  final int singleton;
  final String? generation;
  final int position;
  final int erasureEpoch;
  final int remoteDisabled;
  final int retryAttempt;
  final String? nextAttempt;
  final String? lastError;
  const SyncMetadataData({
    required this.singleton,
    this.generation,
    required this.position,
    required this.erasureEpoch,
    required this.remoteDisabled,
    required this.retryAttempt,
    this.nextAttempt,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['singleton'] = Variable<int>(singleton);
    if (!nullToAbsent || generation != null) {
      map['generation'] = Variable<String>(generation);
    }
    map['position'] = Variable<int>(position);
    map['erasure_epoch'] = Variable<int>(erasureEpoch);
    map['remote_disabled'] = Variable<int>(remoteDisabled);
    map['retry_attempt'] = Variable<int>(retryAttempt);
    if (!nullToAbsent || nextAttempt != null) {
      map['next_attempt'] = Variable<String>(nextAttempt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  SyncMetadataCompanion toCompanion(bool nullToAbsent) {
    return SyncMetadataCompanion(
      singleton: Value(singleton),
      generation: generation == null && nullToAbsent
          ? const Value.absent()
          : Value(generation),
      position: Value(position),
      erasureEpoch: Value(erasureEpoch),
      remoteDisabled: Value(remoteDisabled),
      retryAttempt: Value(retryAttempt),
      nextAttempt: nextAttempt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextAttempt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory SyncMetadataData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMetadataData(
      singleton: serializer.fromJson<int>(json['singleton']),
      generation: serializer.fromJson<String?>(json['generation']),
      position: serializer.fromJson<int>(json['position']),
      erasureEpoch: serializer.fromJson<int>(json['erasure_epoch']),
      remoteDisabled: serializer.fromJson<int>(json['remote_disabled']),
      retryAttempt: serializer.fromJson<int>(json['retry_attempt']),
      nextAttempt: serializer.fromJson<String?>(json['next_attempt']),
      lastError: serializer.fromJson<String?>(json['last_error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'singleton': serializer.toJson<int>(singleton),
      'generation': serializer.toJson<String?>(generation),
      'position': serializer.toJson<int>(position),
      'erasure_epoch': serializer.toJson<int>(erasureEpoch),
      'remote_disabled': serializer.toJson<int>(remoteDisabled),
      'retry_attempt': serializer.toJson<int>(retryAttempt),
      'next_attempt': serializer.toJson<String?>(nextAttempt),
      'last_error': serializer.toJson<String?>(lastError),
    };
  }

  SyncMetadataData copyWith({
    int? singleton,
    Value<String?> generation = const Value.absent(),
    int? position,
    int? erasureEpoch,
    int? remoteDisabled,
    int? retryAttempt,
    Value<String?> nextAttempt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
  }) => SyncMetadataData(
    singleton: singleton ?? this.singleton,
    generation: generation.present ? generation.value : this.generation,
    position: position ?? this.position,
    erasureEpoch: erasureEpoch ?? this.erasureEpoch,
    remoteDisabled: remoteDisabled ?? this.remoteDisabled,
    retryAttempt: retryAttempt ?? this.retryAttempt,
    nextAttempt: nextAttempt.present ? nextAttempt.value : this.nextAttempt,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  SyncMetadataData copyWithCompanion(SyncMetadataCompanion data) {
    return SyncMetadataData(
      singleton: data.singleton.present ? data.singleton.value : this.singleton,
      generation: data.generation.present
          ? data.generation.value
          : this.generation,
      position: data.position.present ? data.position.value : this.position,
      erasureEpoch: data.erasureEpoch.present
          ? data.erasureEpoch.value
          : this.erasureEpoch,
      remoteDisabled: data.remoteDisabled.present
          ? data.remoteDisabled.value
          : this.remoteDisabled,
      retryAttempt: data.retryAttempt.present
          ? data.retryAttempt.value
          : this.retryAttempt,
      nextAttempt: data.nextAttempt.present
          ? data.nextAttempt.value
          : this.nextAttempt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataData(')
          ..write('singleton: $singleton, ')
          ..write('generation: $generation, ')
          ..write('position: $position, ')
          ..write('erasureEpoch: $erasureEpoch, ')
          ..write('remoteDisabled: $remoteDisabled, ')
          ..write('retryAttempt: $retryAttempt, ')
          ..write('nextAttempt: $nextAttempt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    singleton,
    generation,
    position,
    erasureEpoch,
    remoteDisabled,
    retryAttempt,
    nextAttempt,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncMetadataData &&
          other.singleton == this.singleton &&
          other.generation == this.generation &&
          other.position == this.position &&
          other.erasureEpoch == this.erasureEpoch &&
          other.remoteDisabled == this.remoteDisabled &&
          other.retryAttempt == this.retryAttempt &&
          other.nextAttempt == this.nextAttempt &&
          other.lastError == this.lastError);
}

class SyncMetadataCompanion extends UpdateCompanion<SyncMetadataData> {
  final Value<int> singleton;
  final Value<String?> generation;
  final Value<int> position;
  final Value<int> erasureEpoch;
  final Value<int> remoteDisabled;
  final Value<int> retryAttempt;
  final Value<String?> nextAttempt;
  final Value<String?> lastError;
  const SyncMetadataCompanion({
    this.singleton = const Value.absent(),
    this.generation = const Value.absent(),
    this.position = const Value.absent(),
    this.erasureEpoch = const Value.absent(),
    this.remoteDisabled = const Value.absent(),
    this.retryAttempt = const Value.absent(),
    this.nextAttempt = const Value.absent(),
    this.lastError = const Value.absent(),
  });
  SyncMetadataCompanion.insert({
    this.singleton = const Value.absent(),
    this.generation = const Value.absent(),
    this.position = const Value.absent(),
    this.erasureEpoch = const Value.absent(),
    this.remoteDisabled = const Value.absent(),
    this.retryAttempt = const Value.absent(),
    this.nextAttempt = const Value.absent(),
    this.lastError = const Value.absent(),
  });
  static Insertable<SyncMetadataData> custom({
    Expression<int>? singleton,
    Expression<String>? generation,
    Expression<int>? position,
    Expression<int>? erasureEpoch,
    Expression<int>? remoteDisabled,
    Expression<int>? retryAttempt,
    Expression<String>? nextAttempt,
    Expression<String>? lastError,
  }) {
    return RawValuesInsertable({
      if (singleton != null) 'singleton': singleton,
      if (generation != null) 'generation': generation,
      if (position != null) 'position': position,
      if (erasureEpoch != null) 'erasure_epoch': erasureEpoch,
      if (remoteDisabled != null) 'remote_disabled': remoteDisabled,
      if (retryAttempt != null) 'retry_attempt': retryAttempt,
      if (nextAttempt != null) 'next_attempt': nextAttempt,
      if (lastError != null) 'last_error': lastError,
    });
  }

  SyncMetadataCompanion copyWith({
    Value<int>? singleton,
    Value<String?>? generation,
    Value<int>? position,
    Value<int>? erasureEpoch,
    Value<int>? remoteDisabled,
    Value<int>? retryAttempt,
    Value<String?>? nextAttempt,
    Value<String?>? lastError,
  }) {
    return SyncMetadataCompanion(
      singleton: singleton ?? this.singleton,
      generation: generation ?? this.generation,
      position: position ?? this.position,
      erasureEpoch: erasureEpoch ?? this.erasureEpoch,
      remoteDisabled: remoteDisabled ?? this.remoteDisabled,
      retryAttempt: retryAttempt ?? this.retryAttempt,
      nextAttempt: nextAttempt ?? this.nextAttempt,
      lastError: lastError ?? this.lastError,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (singleton.present) {
      map['singleton'] = Variable<int>(singleton.value);
    }
    if (generation.present) {
      map['generation'] = Variable<String>(generation.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (erasureEpoch.present) {
      map['erasure_epoch'] = Variable<int>(erasureEpoch.value);
    }
    if (remoteDisabled.present) {
      map['remote_disabled'] = Variable<int>(remoteDisabled.value);
    }
    if (retryAttempt.present) {
      map['retry_attempt'] = Variable<int>(retryAttempt.value);
    }
    if (nextAttempt.present) {
      map['next_attempt'] = Variable<String>(nextAttempt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataCompanion(')
          ..write('singleton: $singleton, ')
          ..write('generation: $generation, ')
          ..write('position: $position, ')
          ..write('erasureEpoch: $erasureEpoch, ')
          ..write('remoteDisabled: $remoteDisabled, ')
          ..write('retryAttempt: $retryAttempt, ')
          ..write('nextAttempt: $nextAttempt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }
}

class BootstrapStage extends Table
    with TableInfo<BootstrapStage, BootstrapStageData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  BootstrapStage(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _singletonMeta = const VerificationMeta(
    'singleton',
  );
  late final GeneratedColumn<int> singleton = GeneratedColumn<int>(
    'singleton',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (singleton = 1)',
  );
  static const VerificationMeta _manifestMeta = const VerificationMeta(
    'manifest',
  );
  late final GeneratedColumn<String> manifest = GeneratedColumn<String>(
    'manifest',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [singleton, manifest];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bootstrap_stage';
  @override
  VerificationContext validateIntegrity(
    Insertable<BootstrapStageData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('singleton')) {
      context.handle(
        _singletonMeta,
        singleton.isAcceptableOrUnknown(data['singleton']!, _singletonMeta),
      );
    }
    if (data.containsKey('manifest')) {
      context.handle(
        _manifestMeta,
        manifest.isAcceptableOrUnknown(data['manifest']!, _manifestMeta),
      );
    } else if (isInserting) {
      context.missing(_manifestMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {singleton};
  @override
  BootstrapStageData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BootstrapStageData(
      singleton: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}singleton'],
      )!,
      manifest: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}manifest'],
      )!,
    );
  }

  @override
  BootstrapStage createAlias(String alias) {
    return BootstrapStage(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class BootstrapStageData extends DataClass
    implements Insertable<BootstrapStageData> {
  final int singleton;
  final String manifest;
  const BootstrapStageData({required this.singleton, required this.manifest});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['singleton'] = Variable<int>(singleton);
    map['manifest'] = Variable<String>(manifest);
    return map;
  }

  BootstrapStageCompanion toCompanion(bool nullToAbsent) {
    return BootstrapStageCompanion(
      singleton: Value(singleton),
      manifest: Value(manifest),
    );
  }

  factory BootstrapStageData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BootstrapStageData(
      singleton: serializer.fromJson<int>(json['singleton']),
      manifest: serializer.fromJson<String>(json['manifest']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'singleton': serializer.toJson<int>(singleton),
      'manifest': serializer.toJson<String>(manifest),
    };
  }

  BootstrapStageData copyWith({int? singleton, String? manifest}) =>
      BootstrapStageData(
        singleton: singleton ?? this.singleton,
        manifest: manifest ?? this.manifest,
      );
  BootstrapStageData copyWithCompanion(BootstrapStageCompanion data) {
    return BootstrapStageData(
      singleton: data.singleton.present ? data.singleton.value : this.singleton,
      manifest: data.manifest.present ? data.manifest.value : this.manifest,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BootstrapStageData(')
          ..write('singleton: $singleton, ')
          ..write('manifest: $manifest')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(singleton, manifest);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BootstrapStageData &&
          other.singleton == this.singleton &&
          other.manifest == this.manifest);
}

class BootstrapStageCompanion extends UpdateCompanion<BootstrapStageData> {
  final Value<int> singleton;
  final Value<String> manifest;
  const BootstrapStageCompanion({
    this.singleton = const Value.absent(),
    this.manifest = const Value.absent(),
  });
  BootstrapStageCompanion.insert({
    this.singleton = const Value.absent(),
    required String manifest,
  }) : manifest = Value(manifest);
  static Insertable<BootstrapStageData> custom({
    Expression<int>? singleton,
    Expression<String>? manifest,
  }) {
    return RawValuesInsertable({
      if (singleton != null) 'singleton': singleton,
      if (manifest != null) 'manifest': manifest,
    });
  }

  BootstrapStageCompanion copyWith({
    Value<int>? singleton,
    Value<String>? manifest,
  }) {
    return BootstrapStageCompanion(
      singleton: singleton ?? this.singleton,
      manifest: manifest ?? this.manifest,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (singleton.present) {
      map['singleton'] = Variable<int>(singleton.value);
    }
    if (manifest.present) {
      map['manifest'] = Variable<String>(manifest.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BootstrapStageCompanion(')
          ..write('singleton: $singleton, ')
          ..write('manifest: $manifest')
          ..write(')'))
        .toString();
  }
}

class BootstrapPages extends Table
    with TableInfo<BootstrapPages, BootstrapPage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  BootstrapPages(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pageIndexMeta = const VerificationMeta(
    'pageIndex',
  );
  late final GeneratedColumn<int> pageIndex = GeneratedColumn<int>(
    'page_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [pageIndex, body];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bootstrap_pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<BootstrapPage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('page_index')) {
      context.handle(
        _pageIndexMeta,
        pageIndex.isAcceptableOrUnknown(data['page_index']!, _pageIndexMeta),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pageIndex};
  @override
  BootstrapPage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BootstrapPage(
      pageIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_index'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
    );
  }

  @override
  BootstrapPages createAlias(String alias) {
    return BootstrapPages(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class BootstrapPage extends DataClass implements Insertable<BootstrapPage> {
  final int pageIndex;
  final String body;
  const BootstrapPage({required this.pageIndex, required this.body});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['page_index'] = Variable<int>(pageIndex);
    map['body'] = Variable<String>(body);
    return map;
  }

  BootstrapPagesCompanion toCompanion(bool nullToAbsent) {
    return BootstrapPagesCompanion(
      pageIndex: Value(pageIndex),
      body: Value(body),
    );
  }

  factory BootstrapPage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BootstrapPage(
      pageIndex: serializer.fromJson<int>(json['page_index']),
      body: serializer.fromJson<String>(json['body']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'page_index': serializer.toJson<int>(pageIndex),
      'body': serializer.toJson<String>(body),
    };
  }

  BootstrapPage copyWith({int? pageIndex, String? body}) => BootstrapPage(
    pageIndex: pageIndex ?? this.pageIndex,
    body: body ?? this.body,
  );
  BootstrapPage copyWithCompanion(BootstrapPagesCompanion data) {
    return BootstrapPage(
      pageIndex: data.pageIndex.present ? data.pageIndex.value : this.pageIndex,
      body: data.body.present ? data.body.value : this.body,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BootstrapPage(')
          ..write('pageIndex: $pageIndex, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(pageIndex, body);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BootstrapPage &&
          other.pageIndex == this.pageIndex &&
          other.body == this.body);
}

class BootstrapPagesCompanion extends UpdateCompanion<BootstrapPage> {
  final Value<int> pageIndex;
  final Value<String> body;
  const BootstrapPagesCompanion({
    this.pageIndex = const Value.absent(),
    this.body = const Value.absent(),
  });
  BootstrapPagesCompanion.insert({
    this.pageIndex = const Value.absent(),
    required String body,
  }) : body = Value(body);
  static Insertable<BootstrapPage> custom({
    Expression<int>? pageIndex,
    Expression<String>? body,
  }) {
    return RawValuesInsertable({
      if (pageIndex != null) 'page_index': pageIndex,
      if (body != null) 'body': body,
    });
  }

  BootstrapPagesCompanion copyWith({
    Value<int>? pageIndex,
    Value<String>? body,
  }) {
    return BootstrapPagesCompanion(
      pageIndex: pageIndex ?? this.pageIndex,
      body: body ?? this.body,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pageIndex.present) {
      map['page_index'] = Variable<int>(pageIndex.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BootstrapPagesCompanion(')
          ..write('pageIndex: $pageIndex, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }
}

class RecoveryState extends Table
    with TableInfo<RecoveryState, RecoveryStateData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  RecoveryState(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _singletonMeta = const VerificationMeta(
    'singleton',
  );
  late final GeneratedColumn<int> singleton = GeneratedColumn<int>(
    'singleton',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (singleton = 1)',
  );
  static const VerificationMeta _requiredMeta = const VerificationMeta(
    'required',
  );
  late final GeneratedColumn<int> required = GeneratedColumn<int>(
    'required',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (required IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _currentContextMeta = const VerificationMeta(
    'currentContext',
  );
  late final GeneratedColumn<String> currentContext = GeneratedColumn<String>(
    'current_context',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _highWaterMeta = const VerificationMeta(
    'highWater',
  );
  late final GeneratedColumn<int> highWater = GeneratedColumn<int>(
    'high_water',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (high_water >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    singleton,
    required,
    currentContext,
    highWater,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recovery_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecoveryStateData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('singleton')) {
      context.handle(
        _singletonMeta,
        singleton.isAcceptableOrUnknown(data['singleton']!, _singletonMeta),
      );
    }
    if (data.containsKey('required')) {
      context.handle(
        _requiredMeta,
        required.isAcceptableOrUnknown(data['required']!, _requiredMeta),
      );
    }
    if (data.containsKey('current_context')) {
      context.handle(
        _currentContextMeta,
        currentContext.isAcceptableOrUnknown(
          data['current_context']!,
          _currentContextMeta,
        ),
      );
    }
    if (data.containsKey('high_water')) {
      context.handle(
        _highWaterMeta,
        highWater.isAcceptableOrUnknown(data['high_water']!, _highWaterMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {singleton};
  @override
  RecoveryStateData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecoveryStateData(
      singleton: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}singleton'],
      )!,
      required: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}required'],
      )!,
      currentContext: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}current_context'],
      ),
      highWater: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}high_water'],
      )!,
    );
  }

  @override
  RecoveryState createAlias(String alias) {
    return RecoveryState(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class RecoveryStateData extends DataClass
    implements Insertable<RecoveryStateData> {
  final int singleton;
  final int required;
  final String? currentContext;
  final int highWater;
  const RecoveryStateData({
    required this.singleton,
    required this.required,
    this.currentContext,
    required this.highWater,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['singleton'] = Variable<int>(singleton);
    map['required'] = Variable<int>(required);
    if (!nullToAbsent || currentContext != null) {
      map['current_context'] = Variable<String>(currentContext);
    }
    map['high_water'] = Variable<int>(highWater);
    return map;
  }

  RecoveryStateCompanion toCompanion(bool nullToAbsent) {
    return RecoveryStateCompanion(
      singleton: Value(singleton),
      required: Value(required),
      currentContext: currentContext == null && nullToAbsent
          ? const Value.absent()
          : Value(currentContext),
      highWater: Value(highWater),
    );
  }

  factory RecoveryStateData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecoveryStateData(
      singleton: serializer.fromJson<int>(json['singleton']),
      required: serializer.fromJson<int>(json['required']),
      currentContext: serializer.fromJson<String?>(json['current_context']),
      highWater: serializer.fromJson<int>(json['high_water']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'singleton': serializer.toJson<int>(singleton),
      'required': serializer.toJson<int>(required),
      'current_context': serializer.toJson<String?>(currentContext),
      'high_water': serializer.toJson<int>(highWater),
    };
  }

  RecoveryStateData copyWith({
    int? singleton,
    int? required,
    Value<String?> currentContext = const Value.absent(),
    int? highWater,
  }) => RecoveryStateData(
    singleton: singleton ?? this.singleton,
    required: required ?? this.required,
    currentContext: currentContext.present
        ? currentContext.value
        : this.currentContext,
    highWater: highWater ?? this.highWater,
  );
  RecoveryStateData copyWithCompanion(RecoveryStateCompanion data) {
    return RecoveryStateData(
      singleton: data.singleton.present ? data.singleton.value : this.singleton,
      required: data.required.present ? data.required.value : this.required,
      currentContext: data.currentContext.present
          ? data.currentContext.value
          : this.currentContext,
      highWater: data.highWater.present ? data.highWater.value : this.highWater,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecoveryStateData(')
          ..write('singleton: $singleton, ')
          ..write('required: $required, ')
          ..write('currentContext: $currentContext, ')
          ..write('highWater: $highWater')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(singleton, required, currentContext, highWater);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecoveryStateData &&
          other.singleton == this.singleton &&
          other.required == this.required &&
          other.currentContext == this.currentContext &&
          other.highWater == this.highWater);
}

class RecoveryStateCompanion extends UpdateCompanion<RecoveryStateData> {
  final Value<int> singleton;
  final Value<int> required;
  final Value<String?> currentContext;
  final Value<int> highWater;
  const RecoveryStateCompanion({
    this.singleton = const Value.absent(),
    this.required = const Value.absent(),
    this.currentContext = const Value.absent(),
    this.highWater = const Value.absent(),
  });
  RecoveryStateCompanion.insert({
    this.singleton = const Value.absent(),
    this.required = const Value.absent(),
    this.currentContext = const Value.absent(),
    this.highWater = const Value.absent(),
  });
  static Insertable<RecoveryStateData> custom({
    Expression<int>? singleton,
    Expression<int>? required,
    Expression<String>? currentContext,
    Expression<int>? highWater,
  }) {
    return RawValuesInsertable({
      if (singleton != null) 'singleton': singleton,
      if (required != null) 'required': required,
      if (currentContext != null) 'current_context': currentContext,
      if (highWater != null) 'high_water': highWater,
    });
  }

  RecoveryStateCompanion copyWith({
    Value<int>? singleton,
    Value<int>? required,
    Value<String?>? currentContext,
    Value<int>? highWater,
  }) {
    return RecoveryStateCompanion(
      singleton: singleton ?? this.singleton,
      required: required ?? this.required,
      currentContext: currentContext ?? this.currentContext,
      highWater: highWater ?? this.highWater,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (singleton.present) {
      map['singleton'] = Variable<int>(singleton.value);
    }
    if (required.present) {
      map['required'] = Variable<int>(required.value);
    }
    if (currentContext.present) {
      map['current_context'] = Variable<String>(currentContext.value);
    }
    if (highWater.present) {
      map['high_water'] = Variable<int>(highWater.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecoveryStateCompanion(')
          ..write('singleton: $singleton, ')
          ..write('required: $required, ')
          ..write('currentContext: $currentContext, ')
          ..write('highWater: $highWater')
          ..write(')'))
        .toString();
  }
}

class HistoricalReceipts extends Table
    with TableInfo<HistoricalReceipts, HistoricalReceipt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  HistoricalReceipts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mutationIdMeta = const VerificationMeta(
    'mutationId',
  );
  late final GeneratedColumn<String> mutationId = GeneratedColumn<String>(
    'mutation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _evidenceMeta = const VerificationMeta(
    'evidence',
  );
  late final GeneratedColumn<String> evidence = GeneratedColumn<String>(
    'evidence',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [mutationId, evidence];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'historical_receipts';
  @override
  VerificationContext validateIntegrity(
    Insertable<HistoricalReceipt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('mutation_id')) {
      context.handle(
        _mutationIdMeta,
        mutationId.isAcceptableOrUnknown(data['mutation_id']!, _mutationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mutationIdMeta);
    }
    if (data.containsKey('evidence')) {
      context.handle(
        _evidenceMeta,
        evidence.isAcceptableOrUnknown(data['evidence']!, _evidenceMeta),
      );
    } else if (isInserting) {
      context.missing(_evidenceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mutationId};
  @override
  HistoricalReceipt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HistoricalReceipt(
      mutationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mutation_id'],
      )!,
      evidence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence'],
      )!,
    );
  }

  @override
  HistoricalReceipts createAlias(String alias) {
    return HistoricalReceipts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class HistoricalReceipt extends DataClass
    implements Insertable<HistoricalReceipt> {
  final String mutationId;
  final String evidence;
  const HistoricalReceipt({required this.mutationId, required this.evidence});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['mutation_id'] = Variable<String>(mutationId);
    map['evidence'] = Variable<String>(evidence);
    return map;
  }

  HistoricalReceiptsCompanion toCompanion(bool nullToAbsent) {
    return HistoricalReceiptsCompanion(
      mutationId: Value(mutationId),
      evidence: Value(evidence),
    );
  }

  factory HistoricalReceipt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HistoricalReceipt(
      mutationId: serializer.fromJson<String>(json['mutation_id']),
      evidence: serializer.fromJson<String>(json['evidence']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mutation_id': serializer.toJson<String>(mutationId),
      'evidence': serializer.toJson<String>(evidence),
    };
  }

  HistoricalReceipt copyWith({String? mutationId, String? evidence}) =>
      HistoricalReceipt(
        mutationId: mutationId ?? this.mutationId,
        evidence: evidence ?? this.evidence,
      );
  HistoricalReceipt copyWithCompanion(HistoricalReceiptsCompanion data) {
    return HistoricalReceipt(
      mutationId: data.mutationId.present
          ? data.mutationId.value
          : this.mutationId,
      evidence: data.evidence.present ? data.evidence.value : this.evidence,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HistoricalReceipt(')
          ..write('mutationId: $mutationId, ')
          ..write('evidence: $evidence')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(mutationId, evidence);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HistoricalReceipt &&
          other.mutationId == this.mutationId &&
          other.evidence == this.evidence);
}

class HistoricalReceiptsCompanion extends UpdateCompanion<HistoricalReceipt> {
  final Value<String> mutationId;
  final Value<String> evidence;
  final Value<int> rowid;
  const HistoricalReceiptsCompanion({
    this.mutationId = const Value.absent(),
    this.evidence = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HistoricalReceiptsCompanion.insert({
    required String mutationId,
    required String evidence,
    this.rowid = const Value.absent(),
  }) : mutationId = Value(mutationId),
       evidence = Value(evidence);
  static Insertable<HistoricalReceipt> custom({
    Expression<String>? mutationId,
    Expression<String>? evidence,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mutationId != null) 'mutation_id': mutationId,
      if (evidence != null) 'evidence': evidence,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HistoricalReceiptsCompanion copyWith({
    Value<String>? mutationId,
    Value<String>? evidence,
    Value<int>? rowid,
  }) {
    return HistoricalReceiptsCompanion(
      mutationId: mutationId ?? this.mutationId,
      evidence: evidence ?? this.evidence,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mutationId.present) {
      map['mutation_id'] = Variable<String>(mutationId.value);
    }
    if (evidence.present) {
      map['evidence'] = Variable<String>(evidence.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HistoricalReceiptsCompanion(')
          ..write('mutationId: $mutationId, ')
          ..write('evidence: $evidence, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutTemplates extends Table
    with TableInfo<WorkoutTemplates, WorkoutTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutTemplates(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _routineIdMeta = const VerificationMeta(
    'routineId',
  );
  late final GeneratedColumn<String> routineId = GeneratedColumn<String>(
    'routine_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (local_revision > 0)',
  );
  static const VerificationMeta _prescriptionMeta = const VerificationMeta(
    'prescription',
  );
  late final GeneratedColumn<String> prescription = GeneratedColumn<String>(
    'prescription',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    routineId,
    localRevision,
    prescription,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutTemplate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('routine_id')) {
      context.handle(
        _routineIdMeta,
        routineId.isAcceptableOrUnknown(data['routine_id']!, _routineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routineIdMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localRevisionMeta);
    }
    if (data.containsKey('prescription')) {
      context.handle(
        _prescriptionMeta,
        prescription.isAcceptableOrUnknown(
          data['prescription']!,
          _prescriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_prescriptionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {ownerId, routineId, id},
    {ownerId, routineId, localRevision},
  ];
  @override
  WorkoutTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutTemplate(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      routineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}routine_id'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      prescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prescription'],
      )!,
    );
  }

  @override
  WorkoutTemplates createAlias(String alias) {
    return WorkoutTemplates(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'UNIQUE(owner_id, routine_id, id)',
    'UNIQUE(owner_id, routine_id, local_revision)',
    'FOREIGN KEY(owner_id, routine_id)REFERENCES routines(owner_id, id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class WorkoutTemplate extends DataClass implements Insertable<WorkoutTemplate> {
  final String id;
  final String ownerId;
  final String routineId;
  final int localRevision;
  final String prescription;
  const WorkoutTemplate({
    required this.id,
    required this.ownerId,
    required this.routineId,
    required this.localRevision,
    required this.prescription,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['routine_id'] = Variable<String>(routineId);
    map['local_revision'] = Variable<int>(localRevision);
    map['prescription'] = Variable<String>(prescription);
    return map;
  }

  WorkoutTemplatesCompanion toCompanion(bool nullToAbsent) {
    return WorkoutTemplatesCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      routineId: Value(routineId),
      localRevision: Value(localRevision),
      prescription: Value(prescription),
    );
  }

  factory WorkoutTemplate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutTemplate(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      routineId: serializer.fromJson<String>(json['routine_id']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      prescription: serializer.fromJson<String>(json['prescription']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'routine_id': serializer.toJson<String>(routineId),
      'local_revision': serializer.toJson<int>(localRevision),
      'prescription': serializer.toJson<String>(prescription),
    };
  }

  WorkoutTemplate copyWith({
    String? id,
    String? ownerId,
    String? routineId,
    int? localRevision,
    String? prescription,
  }) => WorkoutTemplate(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    routineId: routineId ?? this.routineId,
    localRevision: localRevision ?? this.localRevision,
    prescription: prescription ?? this.prescription,
  );
  WorkoutTemplate copyWithCompanion(WorkoutTemplatesCompanion data) {
    return WorkoutTemplate(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      routineId: data.routineId.present ? data.routineId.value : this.routineId,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      prescription: data.prescription.present
          ? data.prescription.value
          : this.prescription,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutTemplate(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('localRevision: $localRevision, ')
          ..write('prescription: $prescription')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, ownerId, routineId, localRevision, prescription);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutTemplate &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.routineId == this.routineId &&
          other.localRevision == this.localRevision &&
          other.prescription == this.prescription);
}

class WorkoutTemplatesCompanion extends UpdateCompanion<WorkoutTemplate> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> routineId;
  final Value<int> localRevision;
  final Value<String> prescription;
  final Value<int> rowid;
  const WorkoutTemplatesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.routineId = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.prescription = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutTemplatesCompanion.insert({
    required String id,
    required String ownerId,
    required String routineId,
    required int localRevision,
    required String prescription,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       routineId = Value(routineId),
       localRevision = Value(localRevision),
       prescription = Value(prescription);
  static Insertable<WorkoutTemplate> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? routineId,
    Expression<int>? localRevision,
    Expression<String>? prescription,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (routineId != null) 'routine_id': routineId,
      if (localRevision != null) 'local_revision': localRevision,
      if (prescription != null) 'prescription': prescription,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutTemplatesCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? routineId,
    Value<int>? localRevision,
    Value<String>? prescription,
    Value<int>? rowid,
  }) {
    return WorkoutTemplatesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      routineId: routineId ?? this.routineId,
      localRevision: localRevision ?? this.localRevision,
      prescription: prescription ?? this.prescription,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (routineId.present) {
      map['routine_id'] = Variable<String>(routineId.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (prescription.present) {
      map['prescription'] = Variable<String>(prescription.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('localRevision: $localRevision, ')
          ..write('prescription: $prescription, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Routines extends Table with TableInfo<Routines, Routine> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Routines(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES local_identity(owner_id)',
  );
  static const VerificationMeta _currentTemplateIdMeta = const VerificationMeta(
    'currentTemplateId',
  );
  late final GeneratedColumn<String> currentTemplateId =
      GeneratedColumn<String>(
        'current_template_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (local_revision >= 0)',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    currentTemplateId,
    localRevision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routines';
  @override
  VerificationContext validateIntegrity(
    Insertable<Routine> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('current_template_id')) {
      context.handle(
        _currentTemplateIdMeta,
        currentTemplateId.isAcceptableOrUnknown(
          data['current_template_id']!,
          _currentTemplateIdMeta,
        ),
      );
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localRevisionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {ownerId, id},
  ];
  @override
  Routine map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Routine(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      currentTemplateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}current_template_id'],
      ),
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
    );
  }

  @override
  Routines createAlias(String alias) {
    return Routines(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'UNIQUE(owner_id, id)',
    'FOREIGN KEY(owner_id, id, current_template_id)REFERENCES workout_templates(owner_id, routine_id, id)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class Routine extends DataClass implements Insertable<Routine> {
  final String id;
  final String ownerId;
  final String? currentTemplateId;
  final int localRevision;
  const Routine({
    required this.id,
    required this.ownerId,
    this.currentTemplateId,
    required this.localRevision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || currentTemplateId != null) {
      map['current_template_id'] = Variable<String>(currentTemplateId);
    }
    map['local_revision'] = Variable<int>(localRevision);
    return map;
  }

  RoutinesCompanion toCompanion(bool nullToAbsent) {
    return RoutinesCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      currentTemplateId: currentTemplateId == null && nullToAbsent
          ? const Value.absent()
          : Value(currentTemplateId),
      localRevision: Value(localRevision),
    );
  }

  factory Routine.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Routine(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      currentTemplateId: serializer.fromJson<String?>(
        json['current_template_id'],
      ),
      localRevision: serializer.fromJson<int>(json['local_revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'current_template_id': serializer.toJson<String?>(currentTemplateId),
      'local_revision': serializer.toJson<int>(localRevision),
    };
  }

  Routine copyWith({
    String? id,
    String? ownerId,
    Value<String?> currentTemplateId = const Value.absent(),
    int? localRevision,
  }) => Routine(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    currentTemplateId: currentTemplateId.present
        ? currentTemplateId.value
        : this.currentTemplateId,
    localRevision: localRevision ?? this.localRevision,
  );
  Routine copyWithCompanion(RoutinesCompanion data) {
    return Routine(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      currentTemplateId: data.currentTemplateId.present
          ? data.currentTemplateId.value
          : this.currentTemplateId,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Routine(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('currentTemplateId: $currentTemplateId, ')
          ..write('localRevision: $localRevision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, ownerId, currentTemplateId, localRevision);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Routine &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.currentTemplateId == this.currentTemplateId &&
          other.localRevision == this.localRevision);
}

class RoutinesCompanion extends UpdateCompanion<Routine> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String?> currentTemplateId;
  final Value<int> localRevision;
  final Value<int> rowid;
  const RoutinesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.currentTemplateId = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoutinesCompanion.insert({
    required String id,
    required String ownerId,
    this.currentTemplateId = const Value.absent(),
    required int localRevision,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       localRevision = Value(localRevision);
  static Insertable<Routine> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? currentTemplateId,
    Expression<int>? localRevision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (currentTemplateId != null) 'current_template_id': currentTemplateId,
      if (localRevision != null) 'local_revision': localRevision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoutinesCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String?>? currentTemplateId,
    Value<int>? localRevision,
    Value<int>? rowid,
  }) {
    return RoutinesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      currentTemplateId: currentTemplateId ?? this.currentTemplateId,
      localRevision: localRevision ?? this.localRevision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (currentTemplateId.present) {
      map['current_template_id'] = Variable<String>(currentTemplateId.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutinesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('currentTemplateId: $currentTemplateId, ')
          ..write('localRevision: $localRevision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class RoutineStarts extends Table with TableInfo<RoutineStarts, RoutineStart> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  RoutineStarts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _attemptIdMeta = const VerificationMeta(
    'attemptId',
  );
  late final GeneratedColumn<String> attemptId = GeneratedColumn<String>(
    'attempt_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _routineIdMeta = const VerificationMeta(
    'routineId',
  );
  late final GeneratedColumn<String> routineId = GeneratedColumn<String>(
    'routine_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _timezoneMeta = const VerificationMeta(
    'timezone',
  );
  late final GeneratedColumn<String> timezone = GeneratedColumn<String>(
    'timezone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  @override
  List<GeneratedColumn> get $columns => [
    attemptId,
    ownerId,
    routineId,
    templateId,
    timezone,
    sessionId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routine_starts';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoutineStart> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('attempt_id')) {
      context.handle(
        _attemptIdMeta,
        attemptId.isAcceptableOrUnknown(data['attempt_id']!, _attemptIdMeta),
      );
    } else if (isInserting) {
      context.missing(_attemptIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('routine_id')) {
      context.handle(
        _routineIdMeta,
        routineId.isAcceptableOrUnknown(data['routine_id']!, _routineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routineIdMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('timezone')) {
      context.handle(
        _timezoneMeta,
        timezone.isAcceptableOrUnknown(data['timezone']!, _timezoneMeta),
      );
    } else if (isInserting) {
      context.missing(_timezoneMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {attemptId};
  @override
  RoutineStart map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoutineStart(
      attemptId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempt_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      routineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}routine_id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      timezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
    );
  }

  @override
  RoutineStarts createAlias(String alias) {
    return RoutineStarts(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(owner_id)REFERENCES local_identity(owner_id)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class RoutineStart extends DataClass implements Insertable<RoutineStart> {
  final String attemptId;
  final String ownerId;
  final String routineId;
  final String templateId;
  final String timezone;
  final String sessionId;
  const RoutineStart({
    required this.attemptId,
    required this.ownerId,
    required this.routineId,
    required this.templateId,
    required this.timezone,
    required this.sessionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['attempt_id'] = Variable<String>(attemptId);
    map['owner_id'] = Variable<String>(ownerId);
    map['routine_id'] = Variable<String>(routineId);
    map['template_id'] = Variable<String>(templateId);
    map['timezone'] = Variable<String>(timezone);
    map['session_id'] = Variable<String>(sessionId);
    return map;
  }

  RoutineStartsCompanion toCompanion(bool nullToAbsent) {
    return RoutineStartsCompanion(
      attemptId: Value(attemptId),
      ownerId: Value(ownerId),
      routineId: Value(routineId),
      templateId: Value(templateId),
      timezone: Value(timezone),
      sessionId: Value(sessionId),
    );
  }

  factory RoutineStart.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoutineStart(
      attemptId: serializer.fromJson<String>(json['attempt_id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      routineId: serializer.fromJson<String>(json['routine_id']),
      templateId: serializer.fromJson<String>(json['template_id']),
      timezone: serializer.fromJson<String>(json['timezone']),
      sessionId: serializer.fromJson<String>(json['session_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'attempt_id': serializer.toJson<String>(attemptId),
      'owner_id': serializer.toJson<String>(ownerId),
      'routine_id': serializer.toJson<String>(routineId),
      'template_id': serializer.toJson<String>(templateId),
      'timezone': serializer.toJson<String>(timezone),
      'session_id': serializer.toJson<String>(sessionId),
    };
  }

  RoutineStart copyWith({
    String? attemptId,
    String? ownerId,
    String? routineId,
    String? templateId,
    String? timezone,
    String? sessionId,
  }) => RoutineStart(
    attemptId: attemptId ?? this.attemptId,
    ownerId: ownerId ?? this.ownerId,
    routineId: routineId ?? this.routineId,
    templateId: templateId ?? this.templateId,
    timezone: timezone ?? this.timezone,
    sessionId: sessionId ?? this.sessionId,
  );
  RoutineStart copyWithCompanion(RoutineStartsCompanion data) {
    return RoutineStart(
      attemptId: data.attemptId.present ? data.attemptId.value : this.attemptId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      routineId: data.routineId.present ? data.routineId.value : this.routineId,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      timezone: data.timezone.present ? data.timezone.value : this.timezone,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoutineStart(')
          ..write('attemptId: $attemptId, ')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('templateId: $templateId, ')
          ..write('timezone: $timezone, ')
          ..write('sessionId: $sessionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    attemptId,
    ownerId,
    routineId,
    templateId,
    timezone,
    sessionId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoutineStart &&
          other.attemptId == this.attemptId &&
          other.ownerId == this.ownerId &&
          other.routineId == this.routineId &&
          other.templateId == this.templateId &&
          other.timezone == this.timezone &&
          other.sessionId == this.sessionId);
}

class RoutineStartsCompanion extends UpdateCompanion<RoutineStart> {
  final Value<String> attemptId;
  final Value<String> ownerId;
  final Value<String> routineId;
  final Value<String> templateId;
  final Value<String> timezone;
  final Value<String> sessionId;
  final Value<int> rowid;
  const RoutineStartsCompanion({
    this.attemptId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.routineId = const Value.absent(),
    this.templateId = const Value.absent(),
    this.timezone = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoutineStartsCompanion.insert({
    required String attemptId,
    required String ownerId,
    required String routineId,
    required String templateId,
    required String timezone,
    required String sessionId,
    this.rowid = const Value.absent(),
  }) : attemptId = Value(attemptId),
       ownerId = Value(ownerId),
       routineId = Value(routineId),
       templateId = Value(templateId),
       timezone = Value(timezone),
       sessionId = Value(sessionId);
  static Insertable<RoutineStart> custom({
    Expression<String>? attemptId,
    Expression<String>? ownerId,
    Expression<String>? routineId,
    Expression<String>? templateId,
    Expression<String>? timezone,
    Expression<String>? sessionId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (attemptId != null) 'attempt_id': attemptId,
      if (ownerId != null) 'owner_id': ownerId,
      if (routineId != null) 'routine_id': routineId,
      if (templateId != null) 'template_id': templateId,
      if (timezone != null) 'timezone': timezone,
      if (sessionId != null) 'session_id': sessionId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoutineStartsCompanion copyWith({
    Value<String>? attemptId,
    Value<String>? ownerId,
    Value<String>? routineId,
    Value<String>? templateId,
    Value<String>? timezone,
    Value<String>? sessionId,
    Value<int>? rowid,
  }) {
    return RoutineStartsCompanion(
      attemptId: attemptId ?? this.attemptId,
      ownerId: ownerId ?? this.ownerId,
      routineId: routineId ?? this.routineId,
      templateId: templateId ?? this.templateId,
      timezone: timezone ?? this.timezone,
      sessionId: sessionId ?? this.sessionId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (attemptId.present) {
      map['attempt_id'] = Variable<String>(attemptId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (routineId.present) {
      map['routine_id'] = Variable<String>(routineId.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (timezone.present) {
      map['timezone'] = Variable<String>(timezone.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutineStartsCompanion(')
          ..write('attemptId: $attemptId, ')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('templateId: $templateId, ')
          ..write('timezone: $timezone, ')
          ..write('sessionId: $sessionId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class RoutineDeletions extends Table
    with TableInfo<RoutineDeletions, RoutineDeletion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  RoutineDeletions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _routineIdMeta = const VerificationMeta(
    'routineId',
  );
  late final GeneratedColumn<String> routineId = GeneratedColumn<String>(
    'routine_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _mutationIdMeta = const VerificationMeta(
    'mutationId',
  );
  late final GeneratedColumn<String> mutationId = GeneratedColumn<String>(
    'mutation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _expectedRevisionMeta = const VerificationMeta(
    'expectedRevision',
  );
  late final GeneratedColumn<int> expectedRevision = GeneratedColumn<int>(
    'expected_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (expected_revision > 0)',
  );
  static const VerificationMeta _generationMeta = const VerificationMeta(
    'generation',
  );
  late final GeneratedColumn<String> generation = GeneratedColumn<String>(
    'generation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (status IN (\'pending\', \'conflict\', \'rejected\'))',
  );
  static const VerificationMeta _minimumReviewRevisionMeta =
      const VerificationMeta('minimumReviewRevision');
  late final GeneratedColumn<int> minimumReviewRevision = GeneratedColumn<int>(
    'minimum_review_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT 0 CHECK (minimum_review_revision >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    routineId,
    ownerId,
    mutationId,
    expectedRevision,
    generation,
    body,
    status,
    minimumReviewRevision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routine_deletions';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoutineDeletion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('routine_id')) {
      context.handle(
        _routineIdMeta,
        routineId.isAcceptableOrUnknown(data['routine_id']!, _routineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routineIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('mutation_id')) {
      context.handle(
        _mutationIdMeta,
        mutationId.isAcceptableOrUnknown(data['mutation_id']!, _mutationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mutationIdMeta);
    }
    if (data.containsKey('expected_revision')) {
      context.handle(
        _expectedRevisionMeta,
        expectedRevision.isAcceptableOrUnknown(
          data['expected_revision']!,
          _expectedRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expectedRevisionMeta);
    }
    if (data.containsKey('generation')) {
      context.handle(
        _generationMeta,
        generation.isAcceptableOrUnknown(data['generation']!, _generationMeta),
      );
    } else if (isInserting) {
      context.missing(_generationMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('minimum_review_revision')) {
      context.handle(
        _minimumReviewRevisionMeta,
        minimumReviewRevision.isAcceptableOrUnknown(
          data['minimum_review_revision']!,
          _minimumReviewRevisionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {routineId};
  @override
  RoutineDeletion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoutineDeletion(
      routineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}routine_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      mutationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mutation_id'],
      )!,
      expectedRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_revision'],
      )!,
      generation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}generation'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      minimumReviewRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minimum_review_revision'],
      )!,
    );
  }

  @override
  RoutineDeletions createAlias(String alias) {
    return RoutineDeletions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(owner_id, routine_id)REFERENCES routines(owner_id, id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class RoutineDeletion extends DataClass implements Insertable<RoutineDeletion> {
  final String routineId;
  final String ownerId;
  final String mutationId;
  final int expectedRevision;
  final String generation;
  final String body;
  final String status;
  final int minimumReviewRevision;
  const RoutineDeletion({
    required this.routineId,
    required this.ownerId,
    required this.mutationId,
    required this.expectedRevision,
    required this.generation,
    required this.body,
    required this.status,
    required this.minimumReviewRevision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['routine_id'] = Variable<String>(routineId);
    map['owner_id'] = Variable<String>(ownerId);
    map['mutation_id'] = Variable<String>(mutationId);
    map['expected_revision'] = Variable<int>(expectedRevision);
    map['generation'] = Variable<String>(generation);
    map['body'] = Variable<String>(body);
    map['status'] = Variable<String>(status);
    map['minimum_review_revision'] = Variable<int>(minimumReviewRevision);
    return map;
  }

  RoutineDeletionsCompanion toCompanion(bool nullToAbsent) {
    return RoutineDeletionsCompanion(
      routineId: Value(routineId),
      ownerId: Value(ownerId),
      mutationId: Value(mutationId),
      expectedRevision: Value(expectedRevision),
      generation: Value(generation),
      body: Value(body),
      status: Value(status),
      minimumReviewRevision: Value(minimumReviewRevision),
    );
  }

  factory RoutineDeletion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoutineDeletion(
      routineId: serializer.fromJson<String>(json['routine_id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      mutationId: serializer.fromJson<String>(json['mutation_id']),
      expectedRevision: serializer.fromJson<int>(json['expected_revision']),
      generation: serializer.fromJson<String>(json['generation']),
      body: serializer.fromJson<String>(json['body']),
      status: serializer.fromJson<String>(json['status']),
      minimumReviewRevision: serializer.fromJson<int>(
        json['minimum_review_revision'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'routine_id': serializer.toJson<String>(routineId),
      'owner_id': serializer.toJson<String>(ownerId),
      'mutation_id': serializer.toJson<String>(mutationId),
      'expected_revision': serializer.toJson<int>(expectedRevision),
      'generation': serializer.toJson<String>(generation),
      'body': serializer.toJson<String>(body),
      'status': serializer.toJson<String>(status),
      'minimum_review_revision': serializer.toJson<int>(minimumReviewRevision),
    };
  }

  RoutineDeletion copyWith({
    String? routineId,
    String? ownerId,
    String? mutationId,
    int? expectedRevision,
    String? generation,
    String? body,
    String? status,
    int? minimumReviewRevision,
  }) => RoutineDeletion(
    routineId: routineId ?? this.routineId,
    ownerId: ownerId ?? this.ownerId,
    mutationId: mutationId ?? this.mutationId,
    expectedRevision: expectedRevision ?? this.expectedRevision,
    generation: generation ?? this.generation,
    body: body ?? this.body,
    status: status ?? this.status,
    minimumReviewRevision: minimumReviewRevision ?? this.minimumReviewRevision,
  );
  RoutineDeletion copyWithCompanion(RoutineDeletionsCompanion data) {
    return RoutineDeletion(
      routineId: data.routineId.present ? data.routineId.value : this.routineId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      mutationId: data.mutationId.present
          ? data.mutationId.value
          : this.mutationId,
      expectedRevision: data.expectedRevision.present
          ? data.expectedRevision.value
          : this.expectedRevision,
      generation: data.generation.present
          ? data.generation.value
          : this.generation,
      body: data.body.present ? data.body.value : this.body,
      status: data.status.present ? data.status.value : this.status,
      minimumReviewRevision: data.minimumReviewRevision.present
          ? data.minimumReviewRevision.value
          : this.minimumReviewRevision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoutineDeletion(')
          ..write('routineId: $routineId, ')
          ..write('ownerId: $ownerId, ')
          ..write('mutationId: $mutationId, ')
          ..write('expectedRevision: $expectedRevision, ')
          ..write('generation: $generation, ')
          ..write('body: $body, ')
          ..write('status: $status, ')
          ..write('minimumReviewRevision: $minimumReviewRevision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    routineId,
    ownerId,
    mutationId,
    expectedRevision,
    generation,
    body,
    status,
    minimumReviewRevision,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoutineDeletion &&
          other.routineId == this.routineId &&
          other.ownerId == this.ownerId &&
          other.mutationId == this.mutationId &&
          other.expectedRevision == this.expectedRevision &&
          other.generation == this.generation &&
          other.body == this.body &&
          other.status == this.status &&
          other.minimumReviewRevision == this.minimumReviewRevision);
}

class RoutineDeletionsCompanion extends UpdateCompanion<RoutineDeletion> {
  final Value<String> routineId;
  final Value<String> ownerId;
  final Value<String> mutationId;
  final Value<int> expectedRevision;
  final Value<String> generation;
  final Value<String> body;
  final Value<String> status;
  final Value<int> minimumReviewRevision;
  final Value<int> rowid;
  const RoutineDeletionsCompanion({
    this.routineId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.mutationId = const Value.absent(),
    this.expectedRevision = const Value.absent(),
    this.generation = const Value.absent(),
    this.body = const Value.absent(),
    this.status = const Value.absent(),
    this.minimumReviewRevision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoutineDeletionsCompanion.insert({
    required String routineId,
    required String ownerId,
    required String mutationId,
    required int expectedRevision,
    required String generation,
    required String body,
    required String status,
    this.minimumReviewRevision = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : routineId = Value(routineId),
       ownerId = Value(ownerId),
       mutationId = Value(mutationId),
       expectedRevision = Value(expectedRevision),
       generation = Value(generation),
       body = Value(body),
       status = Value(status);
  static Insertable<RoutineDeletion> custom({
    Expression<String>? routineId,
    Expression<String>? ownerId,
    Expression<String>? mutationId,
    Expression<int>? expectedRevision,
    Expression<String>? generation,
    Expression<String>? body,
    Expression<String>? status,
    Expression<int>? minimumReviewRevision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (routineId != null) 'routine_id': routineId,
      if (ownerId != null) 'owner_id': ownerId,
      if (mutationId != null) 'mutation_id': mutationId,
      if (expectedRevision != null) 'expected_revision': expectedRevision,
      if (generation != null) 'generation': generation,
      if (body != null) 'body': body,
      if (status != null) 'status': status,
      if (minimumReviewRevision != null)
        'minimum_review_revision': minimumReviewRevision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoutineDeletionsCompanion copyWith({
    Value<String>? routineId,
    Value<String>? ownerId,
    Value<String>? mutationId,
    Value<int>? expectedRevision,
    Value<String>? generation,
    Value<String>? body,
    Value<String>? status,
    Value<int>? minimumReviewRevision,
    Value<int>? rowid,
  }) {
    return RoutineDeletionsCompanion(
      routineId: routineId ?? this.routineId,
      ownerId: ownerId ?? this.ownerId,
      mutationId: mutationId ?? this.mutationId,
      expectedRevision: expectedRevision ?? this.expectedRevision,
      generation: generation ?? this.generation,
      body: body ?? this.body,
      status: status ?? this.status,
      minimumReviewRevision:
          minimumReviewRevision ?? this.minimumReviewRevision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (routineId.present) {
      map['routine_id'] = Variable<String>(routineId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (mutationId.present) {
      map['mutation_id'] = Variable<String>(mutationId.value);
    }
    if (expectedRevision.present) {
      map['expected_revision'] = Variable<int>(expectedRevision.value);
    }
    if (generation.present) {
      map['generation'] = Variable<String>(generation.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (minimumReviewRevision.present) {
      map['minimum_review_revision'] = Variable<int>(
        minimumReviewRevision.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutineDeletionsCompanion(')
          ..write('routineId: $routineId, ')
          ..write('ownerId: $ownerId, ')
          ..write('mutationId: $mutationId, ')
          ..write('expectedRevision: $expectedRevision, ')
          ..write('generation: $generation, ')
          ..write('body: $body, ')
          ..write('status: $status, ')
          ..write('minimumReviewRevision: $minimumReviewRevision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CustomExerciseDefinitions extends Table
    with TableInfo<CustomExerciseDefinitions, CustomExerciseDefinition> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CustomExerciseDefinitions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES local_identity(owner_id)',
  );
  static const VerificationMeta _variantIdMeta = const VerificationMeta(
    'variantId',
  );
  late final GeneratedColumn<String> variantId = GeneratedColumn<String>(
    'variant_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _definitionRevisionMeta =
      const VerificationMeta('definitionRevision');
  late final GeneratedColumn<int> definitionRevision = GeneratedColumn<int>(
    'definition_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (definition_revision > 0)',
  );
  static const VerificationMeta _definitionMeta = const VerificationMeta(
    'definition',
  );
  late final GeneratedColumn<String> definition = GeneratedColumn<String>(
    'definition',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    variantId,
    definitionRevision,
    definition,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_exercise_definitions';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomExerciseDefinition> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('variant_id')) {
      context.handle(
        _variantIdMeta,
        variantId.isAcceptableOrUnknown(data['variant_id']!, _variantIdMeta),
      );
    } else if (isInserting) {
      context.missing(_variantIdMeta);
    }
    if (data.containsKey('definition_revision')) {
      context.handle(
        _definitionRevisionMeta,
        definitionRevision.isAcceptableOrUnknown(
          data['definition_revision']!,
          _definitionRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_definitionRevisionMeta);
    }
    if (data.containsKey('definition')) {
      context.handle(
        _definitionMeta,
        definition.isAcceptableOrUnknown(data['definition']!, _definitionMeta),
      );
    } else if (isInserting) {
      context.missing(_definitionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    ownerId,
    variantId,
    definitionRevision,
  };
  @override
  CustomExerciseDefinition map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomExerciseDefinition(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      variantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant_id'],
      )!,
      definitionRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}definition_revision'],
      )!,
      definition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}definition'],
      )!,
    );
  }

  @override
  CustomExerciseDefinitions createAlias(String alias) {
    return CustomExerciseDefinitions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(owner_id, variant_id, definition_revision)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class CustomExerciseDefinition extends DataClass
    implements Insertable<CustomExerciseDefinition> {
  final String ownerId;
  final String variantId;
  final int definitionRevision;
  final String definition;
  const CustomExerciseDefinition({
    required this.ownerId,
    required this.variantId,
    required this.definitionRevision,
    required this.definition,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['variant_id'] = Variable<String>(variantId);
    map['definition_revision'] = Variable<int>(definitionRevision);
    map['definition'] = Variable<String>(definition);
    return map;
  }

  CustomExerciseDefinitionsCompanion toCompanion(bool nullToAbsent) {
    return CustomExerciseDefinitionsCompanion(
      ownerId: Value(ownerId),
      variantId: Value(variantId),
      definitionRevision: Value(definitionRevision),
      definition: Value(definition),
    );
  }

  factory CustomExerciseDefinition.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomExerciseDefinition(
      ownerId: serializer.fromJson<String>(json['owner_id']),
      variantId: serializer.fromJson<String>(json['variant_id']),
      definitionRevision: serializer.fromJson<int>(json['definition_revision']),
      definition: serializer.fromJson<String>(json['definition']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'owner_id': serializer.toJson<String>(ownerId),
      'variant_id': serializer.toJson<String>(variantId),
      'definition_revision': serializer.toJson<int>(definitionRevision),
      'definition': serializer.toJson<String>(definition),
    };
  }

  CustomExerciseDefinition copyWith({
    String? ownerId,
    String? variantId,
    int? definitionRevision,
    String? definition,
  }) => CustomExerciseDefinition(
    ownerId: ownerId ?? this.ownerId,
    variantId: variantId ?? this.variantId,
    definitionRevision: definitionRevision ?? this.definitionRevision,
    definition: definition ?? this.definition,
  );
  CustomExerciseDefinition copyWithCompanion(
    CustomExerciseDefinitionsCompanion data,
  ) {
    return CustomExerciseDefinition(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      variantId: data.variantId.present ? data.variantId.value : this.variantId,
      definitionRevision: data.definitionRevision.present
          ? data.definitionRevision.value
          : this.definitionRevision,
      definition: data.definition.present
          ? data.definition.value
          : this.definition,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomExerciseDefinition(')
          ..write('ownerId: $ownerId, ')
          ..write('variantId: $variantId, ')
          ..write('definitionRevision: $definitionRevision, ')
          ..write('definition: $definition')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(ownerId, variantId, definitionRevision, definition);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomExerciseDefinition &&
          other.ownerId == this.ownerId &&
          other.variantId == this.variantId &&
          other.definitionRevision == this.definitionRevision &&
          other.definition == this.definition);
}

class CustomExerciseDefinitionsCompanion
    extends UpdateCompanion<CustomExerciseDefinition> {
  final Value<String> ownerId;
  final Value<String> variantId;
  final Value<int> definitionRevision;
  final Value<String> definition;
  final Value<int> rowid;
  const CustomExerciseDefinitionsCompanion({
    this.ownerId = const Value.absent(),
    this.variantId = const Value.absent(),
    this.definitionRevision = const Value.absent(),
    this.definition = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomExerciseDefinitionsCompanion.insert({
    required String ownerId,
    required String variantId,
    required int definitionRevision,
    required String definition,
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       variantId = Value(variantId),
       definitionRevision = Value(definitionRevision),
       definition = Value(definition);
  static Insertable<CustomExerciseDefinition> custom({
    Expression<String>? ownerId,
    Expression<String>? variantId,
    Expression<int>? definitionRevision,
    Expression<String>? definition,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (variantId != null) 'variant_id': variantId,
      if (definitionRevision != null) 'definition_revision': definitionRevision,
      if (definition != null) 'definition': definition,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomExerciseDefinitionsCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? variantId,
    Value<int>? definitionRevision,
    Value<String>? definition,
    Value<int>? rowid,
  }) {
    return CustomExerciseDefinitionsCompanion(
      ownerId: ownerId ?? this.ownerId,
      variantId: variantId ?? this.variantId,
      definitionRevision: definitionRevision ?? this.definitionRevision,
      definition: definition ?? this.definition,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (variantId.present) {
      map['variant_id'] = Variable<String>(variantId.value);
    }
    if (definitionRevision.present) {
      map['definition_revision'] = Variable<int>(definitionRevision.value);
    }
    if (definition.present) {
      map['definition'] = Variable<String>(definition.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomExerciseDefinitionsCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('variantId: $variantId, ')
          ..write('definitionRevision: $definitionRevision, ')
          ..write('definition: $definition, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class RoutineSyncState extends Table
    with TableInfo<RoutineSyncState, RoutineSyncStateData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  RoutineSyncState(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _routineIdMeta = const VerificationMeta(
    'routineId',
  );
  late final GeneratedColumn<String> routineId = GeneratedColumn<String>(
    'routine_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _serverRevisionMeta = const VerificationMeta(
    'serverRevision',
  );
  late final GeneratedColumn<int> serverRevision = GeneratedColumn<int>(
    'server_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (server_revision >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _localSequenceMeta = const VerificationMeta(
    'localSequence',
  );
  late final GeneratedColumn<int> localSequence = GeneratedColumn<int>(
    'local_sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (local_sequence >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _serverShadowMeta = const VerificationMeta(
    'serverShadow',
  );
  late final GeneratedColumn<String> serverShadow = GeneratedColumn<String>(
    'server_shadow',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _hasConflictMeta = const VerificationMeta(
    'hasConflict',
  );
  late final GeneratedColumn<int> hasConflict = GeneratedColumn<int>(
    'has_conflict',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (has_conflict IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    routineId,
    serverRevision,
    localSequence,
    serverShadow,
    hasConflict,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routine_sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoutineSyncStateData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('routine_id')) {
      context.handle(
        _routineIdMeta,
        routineId.isAcceptableOrUnknown(data['routine_id']!, _routineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routineIdMeta);
    }
    if (data.containsKey('server_revision')) {
      context.handle(
        _serverRevisionMeta,
        serverRevision.isAcceptableOrUnknown(
          data['server_revision']!,
          _serverRevisionMeta,
        ),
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
    if (data.containsKey('server_shadow')) {
      context.handle(
        _serverShadowMeta,
        serverShadow.isAcceptableOrUnknown(
          data['server_shadow']!,
          _serverShadowMeta,
        ),
      );
    }
    if (data.containsKey('has_conflict')) {
      context.handle(
        _hasConflictMeta,
        hasConflict.isAcceptableOrUnknown(
          data['has_conflict']!,
          _hasConflictMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId, routineId};
  @override
  RoutineSyncStateData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoutineSyncStateData(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      routineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}routine_id'],
      )!,
      serverRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_revision'],
      )!,
      localSequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_sequence'],
      )!,
      serverShadow: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_shadow'],
      ),
      hasConflict: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}has_conflict'],
      )!,
    );
  }

  @override
  RoutineSyncState createAlias(String alias) {
    return RoutineSyncState(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(owner_id, routine_id)',
    'FOREIGN KEY(owner_id, routine_id)REFERENCES routines(owner_id, id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class RoutineSyncStateData extends DataClass
    implements Insertable<RoutineSyncStateData> {
  final String ownerId;
  final String routineId;
  final int serverRevision;
  final int localSequence;
  final String? serverShadow;
  final int hasConflict;
  const RoutineSyncStateData({
    required this.ownerId,
    required this.routineId,
    required this.serverRevision,
    required this.localSequence,
    this.serverShadow,
    required this.hasConflict,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['routine_id'] = Variable<String>(routineId);
    map['server_revision'] = Variable<int>(serverRevision);
    map['local_sequence'] = Variable<int>(localSequence);
    if (!nullToAbsent || serverShadow != null) {
      map['server_shadow'] = Variable<String>(serverShadow);
    }
    map['has_conflict'] = Variable<int>(hasConflict);
    return map;
  }

  RoutineSyncStateCompanion toCompanion(bool nullToAbsent) {
    return RoutineSyncStateCompanion(
      ownerId: Value(ownerId),
      routineId: Value(routineId),
      serverRevision: Value(serverRevision),
      localSequence: Value(localSequence),
      serverShadow: serverShadow == null && nullToAbsent
          ? const Value.absent()
          : Value(serverShadow),
      hasConflict: Value(hasConflict),
    );
  }

  factory RoutineSyncStateData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoutineSyncStateData(
      ownerId: serializer.fromJson<String>(json['owner_id']),
      routineId: serializer.fromJson<String>(json['routine_id']),
      serverRevision: serializer.fromJson<int>(json['server_revision']),
      localSequence: serializer.fromJson<int>(json['local_sequence']),
      serverShadow: serializer.fromJson<String?>(json['server_shadow']),
      hasConflict: serializer.fromJson<int>(json['has_conflict']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'owner_id': serializer.toJson<String>(ownerId),
      'routine_id': serializer.toJson<String>(routineId),
      'server_revision': serializer.toJson<int>(serverRevision),
      'local_sequence': serializer.toJson<int>(localSequence),
      'server_shadow': serializer.toJson<String?>(serverShadow),
      'has_conflict': serializer.toJson<int>(hasConflict),
    };
  }

  RoutineSyncStateData copyWith({
    String? ownerId,
    String? routineId,
    int? serverRevision,
    int? localSequence,
    Value<String?> serverShadow = const Value.absent(),
    int? hasConflict,
  }) => RoutineSyncStateData(
    ownerId: ownerId ?? this.ownerId,
    routineId: routineId ?? this.routineId,
    serverRevision: serverRevision ?? this.serverRevision,
    localSequence: localSequence ?? this.localSequence,
    serverShadow: serverShadow.present ? serverShadow.value : this.serverShadow,
    hasConflict: hasConflict ?? this.hasConflict,
  );
  RoutineSyncStateData copyWithCompanion(RoutineSyncStateCompanion data) {
    return RoutineSyncStateData(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      routineId: data.routineId.present ? data.routineId.value : this.routineId,
      serverRevision: data.serverRevision.present
          ? data.serverRevision.value
          : this.serverRevision,
      localSequence: data.localSequence.present
          ? data.localSequence.value
          : this.localSequence,
      serverShadow: data.serverShadow.present
          ? data.serverShadow.value
          : this.serverShadow,
      hasConflict: data.hasConflict.present
          ? data.hasConflict.value
          : this.hasConflict,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoutineSyncStateData(')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('serverRevision: $serverRevision, ')
          ..write('localSequence: $localSequence, ')
          ..write('serverShadow: $serverShadow, ')
          ..write('hasConflict: $hasConflict')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerId,
    routineId,
    serverRevision,
    localSequence,
    serverShadow,
    hasConflict,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoutineSyncStateData &&
          other.ownerId == this.ownerId &&
          other.routineId == this.routineId &&
          other.serverRevision == this.serverRevision &&
          other.localSequence == this.localSequence &&
          other.serverShadow == this.serverShadow &&
          other.hasConflict == this.hasConflict);
}

class RoutineSyncStateCompanion extends UpdateCompanion<RoutineSyncStateData> {
  final Value<String> ownerId;
  final Value<String> routineId;
  final Value<int> serverRevision;
  final Value<int> localSequence;
  final Value<String?> serverShadow;
  final Value<int> hasConflict;
  final Value<int> rowid;
  const RoutineSyncStateCompanion({
    this.ownerId = const Value.absent(),
    this.routineId = const Value.absent(),
    this.serverRevision = const Value.absent(),
    this.localSequence = const Value.absent(),
    this.serverShadow = const Value.absent(),
    this.hasConflict = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoutineSyncStateCompanion.insert({
    required String ownerId,
    required String routineId,
    this.serverRevision = const Value.absent(),
    this.localSequence = const Value.absent(),
    this.serverShadow = const Value.absent(),
    this.hasConflict = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       routineId = Value(routineId);
  static Insertable<RoutineSyncStateData> custom({
    Expression<String>? ownerId,
    Expression<String>? routineId,
    Expression<int>? serverRevision,
    Expression<int>? localSequence,
    Expression<String>? serverShadow,
    Expression<int>? hasConflict,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (routineId != null) 'routine_id': routineId,
      if (serverRevision != null) 'server_revision': serverRevision,
      if (localSequence != null) 'local_sequence': localSequence,
      if (serverShadow != null) 'server_shadow': serverShadow,
      if (hasConflict != null) 'has_conflict': hasConflict,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoutineSyncStateCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? routineId,
    Value<int>? serverRevision,
    Value<int>? localSequence,
    Value<String?>? serverShadow,
    Value<int>? hasConflict,
    Value<int>? rowid,
  }) {
    return RoutineSyncStateCompanion(
      ownerId: ownerId ?? this.ownerId,
      routineId: routineId ?? this.routineId,
      serverRevision: serverRevision ?? this.serverRevision,
      localSequence: localSequence ?? this.localSequence,
      serverShadow: serverShadow ?? this.serverShadow,
      hasConflict: hasConflict ?? this.hasConflict,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (routineId.present) {
      map['routine_id'] = Variable<String>(routineId.value);
    }
    if (serverRevision.present) {
      map['server_revision'] = Variable<int>(serverRevision.value);
    }
    if (localSequence.present) {
      map['local_sequence'] = Variable<int>(localSequence.value);
    }
    if (serverShadow.present) {
      map['server_shadow'] = Variable<String>(serverShadow.value);
    }
    if (hasConflict.present) {
      map['has_conflict'] = Variable<int>(hasConflict.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutineSyncStateCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('serverRevision: $serverRevision, ')
          ..write('localSequence: $localSequence, ')
          ..write('serverShadow: $serverShadow, ')
          ..write('hasConflict: $hasConflict, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class RoutineMutations extends Table
    with TableInfo<RoutineMutations, RoutineMutation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  RoutineMutations(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mutationIdMeta = const VerificationMeta(
    'mutationId',
  );
  late final GeneratedColumn<String> mutationId = GeneratedColumn<String>(
    'mutation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _routineIdMeta = const VerificationMeta(
    'routineId',
  );
  late final GeneratedColumn<String> routineId = GeneratedColumn<String>(
    'routine_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localSequenceMeta = const VerificationMeta(
    'localSequence',
  );
  late final GeneratedColumn<int> localSequence = GeneratedColumn<int>(
    'local_sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (local_sequence > 0)',
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _predecessorIdMeta = const VerificationMeta(
    'predecessorId',
  );
  late final GeneratedColumn<String> predecessorId = GeneratedColumn<String>(
    'predecessor_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _originBaseMeta = const VerificationMeta(
    'originBase',
  );
  late final GeneratedColumn<int> originBase = GeneratedColumn<int>(
    'origin_base',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (origin_base >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _baseTemplateIdMeta = const VerificationMeta(
    'baseTemplateId',
  );
  late final GeneratedColumn<String> baseTemplateId = GeneratedColumn<String>(
    'base_template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _enqueuedAtMeta = const VerificationMeta(
    'enqueuedAt',
  );
  late final GeneratedColumn<String> enqueuedAt = GeneratedColumn<String>(
    'enqueued_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT (strftime(\'%Y-%m-%dT%H:%M:%fZ\', \'now\'))',
    defaultValue: const CustomExpression(
      'strftime(\'%Y-%m-%dT%H:%M:%fZ\', \'now\')',
    ),
  );
  static const VerificationMeta _frozenBodyMeta = const VerificationMeta(
    'frozenBody',
  );
  late final GeneratedColumn<String> frozenBody = GeneratedColumn<String>(
    'frozen_body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _requestDigestMeta = const VerificationMeta(
    'requestDigest',
  );
  late final GeneratedColumn<String> requestDigest = GeneratedColumn<String>(
    'request_digest',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _acceptedRevisionMeta = const VerificationMeta(
    'acceptedRevision',
  );
  late final GeneratedColumn<int> acceptedRevision = GeneratedColumn<int>(
    'accepted_revision',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (accepted_revision > 0)',
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'pending\' CHECK (state IN (\'pending\', \'acknowledged\', \'conflict\', \'rejected\'))',
    defaultValue: const CustomExpression('\'pending\''),
  );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (attempt_count >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    mutationId,
    ownerId,
    routineId,
    localSequence,
    templateId,
    predecessorId,
    originBase,
    baseTemplateId,
    enqueuedAt,
    frozenBody,
    requestDigest,
    acceptedRevision,
    state,
    attemptCount,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routine_mutations';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoutineMutation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('mutation_id')) {
      context.handle(
        _mutationIdMeta,
        mutationId.isAcceptableOrUnknown(data['mutation_id']!, _mutationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mutationIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('routine_id')) {
      context.handle(
        _routineIdMeta,
        routineId.isAcceptableOrUnknown(data['routine_id']!, _routineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routineIdMeta);
    }
    if (data.containsKey('local_sequence')) {
      context.handle(
        _localSequenceMeta,
        localSequence.isAcceptableOrUnknown(
          data['local_sequence']!,
          _localSequenceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localSequenceMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('predecessor_id')) {
      context.handle(
        _predecessorIdMeta,
        predecessorId.isAcceptableOrUnknown(
          data['predecessor_id']!,
          _predecessorIdMeta,
        ),
      );
    }
    if (data.containsKey('origin_base')) {
      context.handle(
        _originBaseMeta,
        originBase.isAcceptableOrUnknown(data['origin_base']!, _originBaseMeta),
      );
    }
    if (data.containsKey('base_template_id')) {
      context.handle(
        _baseTemplateIdMeta,
        baseTemplateId.isAcceptableOrUnknown(
          data['base_template_id']!,
          _baseTemplateIdMeta,
        ),
      );
    }
    if (data.containsKey('enqueued_at')) {
      context.handle(
        _enqueuedAtMeta,
        enqueuedAt.isAcceptableOrUnknown(data['enqueued_at']!, _enqueuedAtMeta),
      );
    }
    if (data.containsKey('frozen_body')) {
      context.handle(
        _frozenBodyMeta,
        frozenBody.isAcceptableOrUnknown(data['frozen_body']!, _frozenBodyMeta),
      );
    }
    if (data.containsKey('request_digest')) {
      context.handle(
        _requestDigestMeta,
        requestDigest.isAcceptableOrUnknown(
          data['request_digest']!,
          _requestDigestMeta,
        ),
      );
    }
    if (data.containsKey('accepted_revision')) {
      context.handle(
        _acceptedRevisionMeta,
        acceptedRevision.isAcceptableOrUnknown(
          data['accepted_revision']!,
          _acceptedRevisionMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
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
  Set<GeneratedColumn> get $primaryKey => {mutationId};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {ownerId, routineId, localSequence},
    {ownerId, routineId, mutationId},
    {ownerId, routineId, templateId},
  ];
  @override
  RoutineMutation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoutineMutation(
      mutationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mutation_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      routineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}routine_id'],
      )!,
      localSequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_sequence'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      predecessorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}predecessor_id'],
      ),
      originBase: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}origin_base'],
      )!,
      baseTemplateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_template_id'],
      ),
      enqueuedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}enqueued_at'],
      )!,
      frozenBody: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frozen_body'],
      ),
      requestDigest: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_digest'],
      ),
      acceptedRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}accepted_revision'],
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  RoutineMutations createAlias(String alias) {
    return RoutineMutations(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'UNIQUE(owner_id, routine_id, local_sequence)',
    'UNIQUE(owner_id, routine_id, mutation_id)',
    'UNIQUE(owner_id, routine_id, template_id)',
    'FOREIGN KEY(owner_id, routine_id)REFERENCES routine_sync_state(owner_id, routine_id)ON DELETE CASCADE',
    'FOREIGN KEY(owner_id, routine_id, template_id)REFERENCES workout_templates(owner_id, routine_id, id)',
    'FOREIGN KEY(owner_id, routine_id, predecessor_id)REFERENCES routine_mutations(owner_id, routine_id, mutation_id)',
    'CHECK((frozen_body IS NULL)=(request_digest IS NULL))',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class RoutineMutation extends DataClass implements Insertable<RoutineMutation> {
  final String mutationId;
  final String ownerId;
  final String routineId;
  final int localSequence;
  final String templateId;
  final String? predecessorId;
  final int originBase;
  final String? baseTemplateId;
  final String enqueuedAt;
  final String? frozenBody;
  final String? requestDigest;
  final int? acceptedRevision;
  final String state;
  final int attemptCount;
  final String? lastError;
  const RoutineMutation({
    required this.mutationId,
    required this.ownerId,
    required this.routineId,
    required this.localSequence,
    required this.templateId,
    this.predecessorId,
    required this.originBase,
    this.baseTemplateId,
    required this.enqueuedAt,
    this.frozenBody,
    this.requestDigest,
    this.acceptedRevision,
    required this.state,
    required this.attemptCount,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['mutation_id'] = Variable<String>(mutationId);
    map['owner_id'] = Variable<String>(ownerId);
    map['routine_id'] = Variable<String>(routineId);
    map['local_sequence'] = Variable<int>(localSequence);
    map['template_id'] = Variable<String>(templateId);
    if (!nullToAbsent || predecessorId != null) {
      map['predecessor_id'] = Variable<String>(predecessorId);
    }
    map['origin_base'] = Variable<int>(originBase);
    if (!nullToAbsent || baseTemplateId != null) {
      map['base_template_id'] = Variable<String>(baseTemplateId);
    }
    map['enqueued_at'] = Variable<String>(enqueuedAt);
    if (!nullToAbsent || frozenBody != null) {
      map['frozen_body'] = Variable<String>(frozenBody);
    }
    if (!nullToAbsent || requestDigest != null) {
      map['request_digest'] = Variable<String>(requestDigest);
    }
    if (!nullToAbsent || acceptedRevision != null) {
      map['accepted_revision'] = Variable<int>(acceptedRevision);
    }
    map['state'] = Variable<String>(state);
    map['attempt_count'] = Variable<int>(attemptCount);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  RoutineMutationsCompanion toCompanion(bool nullToAbsent) {
    return RoutineMutationsCompanion(
      mutationId: Value(mutationId),
      ownerId: Value(ownerId),
      routineId: Value(routineId),
      localSequence: Value(localSequence),
      templateId: Value(templateId),
      predecessorId: predecessorId == null && nullToAbsent
          ? const Value.absent()
          : Value(predecessorId),
      originBase: Value(originBase),
      baseTemplateId: baseTemplateId == null && nullToAbsent
          ? const Value.absent()
          : Value(baseTemplateId),
      enqueuedAt: Value(enqueuedAt),
      frozenBody: frozenBody == null && nullToAbsent
          ? const Value.absent()
          : Value(frozenBody),
      requestDigest: requestDigest == null && nullToAbsent
          ? const Value.absent()
          : Value(requestDigest),
      acceptedRevision: acceptedRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(acceptedRevision),
      state: Value(state),
      attemptCount: Value(attemptCount),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory RoutineMutation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoutineMutation(
      mutationId: serializer.fromJson<String>(json['mutation_id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      routineId: serializer.fromJson<String>(json['routine_id']),
      localSequence: serializer.fromJson<int>(json['local_sequence']),
      templateId: serializer.fromJson<String>(json['template_id']),
      predecessorId: serializer.fromJson<String?>(json['predecessor_id']),
      originBase: serializer.fromJson<int>(json['origin_base']),
      baseTemplateId: serializer.fromJson<String?>(json['base_template_id']),
      enqueuedAt: serializer.fromJson<String>(json['enqueued_at']),
      frozenBody: serializer.fromJson<String?>(json['frozen_body']),
      requestDigest: serializer.fromJson<String?>(json['request_digest']),
      acceptedRevision: serializer.fromJson<int?>(json['accepted_revision']),
      state: serializer.fromJson<String>(json['state']),
      attemptCount: serializer.fromJson<int>(json['attempt_count']),
      lastError: serializer.fromJson<String?>(json['last_error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mutation_id': serializer.toJson<String>(mutationId),
      'owner_id': serializer.toJson<String>(ownerId),
      'routine_id': serializer.toJson<String>(routineId),
      'local_sequence': serializer.toJson<int>(localSequence),
      'template_id': serializer.toJson<String>(templateId),
      'predecessor_id': serializer.toJson<String?>(predecessorId),
      'origin_base': serializer.toJson<int>(originBase),
      'base_template_id': serializer.toJson<String?>(baseTemplateId),
      'enqueued_at': serializer.toJson<String>(enqueuedAt),
      'frozen_body': serializer.toJson<String?>(frozenBody),
      'request_digest': serializer.toJson<String?>(requestDigest),
      'accepted_revision': serializer.toJson<int?>(acceptedRevision),
      'state': serializer.toJson<String>(state),
      'attempt_count': serializer.toJson<int>(attemptCount),
      'last_error': serializer.toJson<String?>(lastError),
    };
  }

  RoutineMutation copyWith({
    String? mutationId,
    String? ownerId,
    String? routineId,
    int? localSequence,
    String? templateId,
    Value<String?> predecessorId = const Value.absent(),
    int? originBase,
    Value<String?> baseTemplateId = const Value.absent(),
    String? enqueuedAt,
    Value<String?> frozenBody = const Value.absent(),
    Value<String?> requestDigest = const Value.absent(),
    Value<int?> acceptedRevision = const Value.absent(),
    String? state,
    int? attemptCount,
    Value<String?> lastError = const Value.absent(),
  }) => RoutineMutation(
    mutationId: mutationId ?? this.mutationId,
    ownerId: ownerId ?? this.ownerId,
    routineId: routineId ?? this.routineId,
    localSequence: localSequence ?? this.localSequence,
    templateId: templateId ?? this.templateId,
    predecessorId: predecessorId.present
        ? predecessorId.value
        : this.predecessorId,
    originBase: originBase ?? this.originBase,
    baseTemplateId: baseTemplateId.present
        ? baseTemplateId.value
        : this.baseTemplateId,
    enqueuedAt: enqueuedAt ?? this.enqueuedAt,
    frozenBody: frozenBody.present ? frozenBody.value : this.frozenBody,
    requestDigest: requestDigest.present
        ? requestDigest.value
        : this.requestDigest,
    acceptedRevision: acceptedRevision.present
        ? acceptedRevision.value
        : this.acceptedRevision,
    state: state ?? this.state,
    attemptCount: attemptCount ?? this.attemptCount,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  RoutineMutation copyWithCompanion(RoutineMutationsCompanion data) {
    return RoutineMutation(
      mutationId: data.mutationId.present
          ? data.mutationId.value
          : this.mutationId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      routineId: data.routineId.present ? data.routineId.value : this.routineId,
      localSequence: data.localSequence.present
          ? data.localSequence.value
          : this.localSequence,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      predecessorId: data.predecessorId.present
          ? data.predecessorId.value
          : this.predecessorId,
      originBase: data.originBase.present
          ? data.originBase.value
          : this.originBase,
      baseTemplateId: data.baseTemplateId.present
          ? data.baseTemplateId.value
          : this.baseTemplateId,
      enqueuedAt: data.enqueuedAt.present
          ? data.enqueuedAt.value
          : this.enqueuedAt,
      frozenBody: data.frozenBody.present
          ? data.frozenBody.value
          : this.frozenBody,
      requestDigest: data.requestDigest.present
          ? data.requestDigest.value
          : this.requestDigest,
      acceptedRevision: data.acceptedRevision.present
          ? data.acceptedRevision.value
          : this.acceptedRevision,
      state: data.state.present ? data.state.value : this.state,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoutineMutation(')
          ..write('mutationId: $mutationId, ')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('localSequence: $localSequence, ')
          ..write('templateId: $templateId, ')
          ..write('predecessorId: $predecessorId, ')
          ..write('originBase: $originBase, ')
          ..write('baseTemplateId: $baseTemplateId, ')
          ..write('enqueuedAt: $enqueuedAt, ')
          ..write('frozenBody: $frozenBody, ')
          ..write('requestDigest: $requestDigest, ')
          ..write('acceptedRevision: $acceptedRevision, ')
          ..write('state: $state, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    mutationId,
    ownerId,
    routineId,
    localSequence,
    templateId,
    predecessorId,
    originBase,
    baseTemplateId,
    enqueuedAt,
    frozenBody,
    requestDigest,
    acceptedRevision,
    state,
    attemptCount,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoutineMutation &&
          other.mutationId == this.mutationId &&
          other.ownerId == this.ownerId &&
          other.routineId == this.routineId &&
          other.localSequence == this.localSequence &&
          other.templateId == this.templateId &&
          other.predecessorId == this.predecessorId &&
          other.originBase == this.originBase &&
          other.baseTemplateId == this.baseTemplateId &&
          other.enqueuedAt == this.enqueuedAt &&
          other.frozenBody == this.frozenBody &&
          other.requestDigest == this.requestDigest &&
          other.acceptedRevision == this.acceptedRevision &&
          other.state == this.state &&
          other.attemptCount == this.attemptCount &&
          other.lastError == this.lastError);
}

class RoutineMutationsCompanion extends UpdateCompanion<RoutineMutation> {
  final Value<String> mutationId;
  final Value<String> ownerId;
  final Value<String> routineId;
  final Value<int> localSequence;
  final Value<String> templateId;
  final Value<String?> predecessorId;
  final Value<int> originBase;
  final Value<String?> baseTemplateId;
  final Value<String> enqueuedAt;
  final Value<String?> frozenBody;
  final Value<String?> requestDigest;
  final Value<int?> acceptedRevision;
  final Value<String> state;
  final Value<int> attemptCount;
  final Value<String?> lastError;
  final Value<int> rowid;
  const RoutineMutationsCompanion({
    this.mutationId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.routineId = const Value.absent(),
    this.localSequence = const Value.absent(),
    this.templateId = const Value.absent(),
    this.predecessorId = const Value.absent(),
    this.originBase = const Value.absent(),
    this.baseTemplateId = const Value.absent(),
    this.enqueuedAt = const Value.absent(),
    this.frozenBody = const Value.absent(),
    this.requestDigest = const Value.absent(),
    this.acceptedRevision = const Value.absent(),
    this.state = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoutineMutationsCompanion.insert({
    required String mutationId,
    required String ownerId,
    required String routineId,
    required int localSequence,
    required String templateId,
    this.predecessorId = const Value.absent(),
    this.originBase = const Value.absent(),
    this.baseTemplateId = const Value.absent(),
    this.enqueuedAt = const Value.absent(),
    this.frozenBody = const Value.absent(),
    this.requestDigest = const Value.absent(),
    this.acceptedRevision = const Value.absent(),
    this.state = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : mutationId = Value(mutationId),
       ownerId = Value(ownerId),
       routineId = Value(routineId),
       localSequence = Value(localSequence),
       templateId = Value(templateId);
  static Insertable<RoutineMutation> custom({
    Expression<String>? mutationId,
    Expression<String>? ownerId,
    Expression<String>? routineId,
    Expression<int>? localSequence,
    Expression<String>? templateId,
    Expression<String>? predecessorId,
    Expression<int>? originBase,
    Expression<String>? baseTemplateId,
    Expression<String>? enqueuedAt,
    Expression<String>? frozenBody,
    Expression<String>? requestDigest,
    Expression<int>? acceptedRevision,
    Expression<String>? state,
    Expression<int>? attemptCount,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mutationId != null) 'mutation_id': mutationId,
      if (ownerId != null) 'owner_id': ownerId,
      if (routineId != null) 'routine_id': routineId,
      if (localSequence != null) 'local_sequence': localSequence,
      if (templateId != null) 'template_id': templateId,
      if (predecessorId != null) 'predecessor_id': predecessorId,
      if (originBase != null) 'origin_base': originBase,
      if (baseTemplateId != null) 'base_template_id': baseTemplateId,
      if (enqueuedAt != null) 'enqueued_at': enqueuedAt,
      if (frozenBody != null) 'frozen_body': frozenBody,
      if (requestDigest != null) 'request_digest': requestDigest,
      if (acceptedRevision != null) 'accepted_revision': acceptedRevision,
      if (state != null) 'state': state,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoutineMutationsCompanion copyWith({
    Value<String>? mutationId,
    Value<String>? ownerId,
    Value<String>? routineId,
    Value<int>? localSequence,
    Value<String>? templateId,
    Value<String?>? predecessorId,
    Value<int>? originBase,
    Value<String?>? baseTemplateId,
    Value<String>? enqueuedAt,
    Value<String?>? frozenBody,
    Value<String?>? requestDigest,
    Value<int?>? acceptedRevision,
    Value<String>? state,
    Value<int>? attemptCount,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return RoutineMutationsCompanion(
      mutationId: mutationId ?? this.mutationId,
      ownerId: ownerId ?? this.ownerId,
      routineId: routineId ?? this.routineId,
      localSequence: localSequence ?? this.localSequence,
      templateId: templateId ?? this.templateId,
      predecessorId: predecessorId ?? this.predecessorId,
      originBase: originBase ?? this.originBase,
      baseTemplateId: baseTemplateId ?? this.baseTemplateId,
      enqueuedAt: enqueuedAt ?? this.enqueuedAt,
      frozenBody: frozenBody ?? this.frozenBody,
      requestDigest: requestDigest ?? this.requestDigest,
      acceptedRevision: acceptedRevision ?? this.acceptedRevision,
      state: state ?? this.state,
      attemptCount: attemptCount ?? this.attemptCount,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mutationId.present) {
      map['mutation_id'] = Variable<String>(mutationId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (routineId.present) {
      map['routine_id'] = Variable<String>(routineId.value);
    }
    if (localSequence.present) {
      map['local_sequence'] = Variable<int>(localSequence.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (predecessorId.present) {
      map['predecessor_id'] = Variable<String>(predecessorId.value);
    }
    if (originBase.present) {
      map['origin_base'] = Variable<int>(originBase.value);
    }
    if (baseTemplateId.present) {
      map['base_template_id'] = Variable<String>(baseTemplateId.value);
    }
    if (enqueuedAt.present) {
      map['enqueued_at'] = Variable<String>(enqueuedAt.value);
    }
    if (frozenBody.present) {
      map['frozen_body'] = Variable<String>(frozenBody.value);
    }
    if (requestDigest.present) {
      map['request_digest'] = Variable<String>(requestDigest.value);
    }
    if (acceptedRevision.present) {
      map['accepted_revision'] = Variable<int>(acceptedRevision.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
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
    return (StringBuffer('RoutineMutationsCompanion(')
          ..write('mutationId: $mutationId, ')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('localSequence: $localSequence, ')
          ..write('templateId: $templateId, ')
          ..write('predecessorId: $predecessorId, ')
          ..write('originBase: $originBase, ')
          ..write('baseTemplateId: $baseTemplateId, ')
          ..write('enqueuedAt: $enqueuedAt, ')
          ..write('frozenBody: $frozenBody, ')
          ..write('requestDigest: $requestDigest, ')
          ..write('acceptedRevision: $acceptedRevision, ')
          ..write('state: $state, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class RoutineCloudTemplates extends Table
    with TableInfo<RoutineCloudTemplates, RoutineCloudTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  RoutineCloudTemplates(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _routineIdMeta = const VerificationMeta(
    'routineId',
  );
  late final GeneratedColumn<String> routineId = GeneratedColumn<String>(
    'routine_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _templateJsonMeta = const VerificationMeta(
    'templateJson',
  );
  late final GeneratedColumn<String> templateJson = GeneratedColumn<String>(
    'template_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    routineId,
    templateId,
    templateJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routine_cloud_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoutineCloudTemplate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('routine_id')) {
      context.handle(
        _routineIdMeta,
        routineId.isAcceptableOrUnknown(data['routine_id']!, _routineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routineIdMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('template_json')) {
      context.handle(
        _templateJsonMeta,
        templateJson.isAcceptableOrUnknown(
          data['template_json']!,
          _templateJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_templateJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId, routineId, templateId};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {ownerId, templateId},
  ];
  @override
  RoutineCloudTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoutineCloudTemplate(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      routineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}routine_id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      templateJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_json'],
      )!,
    );
  }

  @override
  RoutineCloudTemplates createAlias(String alias) {
    return RoutineCloudTemplates(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(owner_id, routine_id, template_id)',
    'UNIQUE(owner_id, template_id)',
    'FOREIGN KEY(owner_id, routine_id)REFERENCES routines(owner_id, id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class RoutineCloudTemplate extends DataClass
    implements Insertable<RoutineCloudTemplate> {
  final String ownerId;
  final String routineId;
  final String templateId;
  final String templateJson;
  const RoutineCloudTemplate({
    required this.ownerId,
    required this.routineId,
    required this.templateId,
    required this.templateJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['routine_id'] = Variable<String>(routineId);
    map['template_id'] = Variable<String>(templateId);
    map['template_json'] = Variable<String>(templateJson);
    return map;
  }

  RoutineCloudTemplatesCompanion toCompanion(bool nullToAbsent) {
    return RoutineCloudTemplatesCompanion(
      ownerId: Value(ownerId),
      routineId: Value(routineId),
      templateId: Value(templateId),
      templateJson: Value(templateJson),
    );
  }

  factory RoutineCloudTemplate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoutineCloudTemplate(
      ownerId: serializer.fromJson<String>(json['owner_id']),
      routineId: serializer.fromJson<String>(json['routine_id']),
      templateId: serializer.fromJson<String>(json['template_id']),
      templateJson: serializer.fromJson<String>(json['template_json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'owner_id': serializer.toJson<String>(ownerId),
      'routine_id': serializer.toJson<String>(routineId),
      'template_id': serializer.toJson<String>(templateId),
      'template_json': serializer.toJson<String>(templateJson),
    };
  }

  RoutineCloudTemplate copyWith({
    String? ownerId,
    String? routineId,
    String? templateId,
    String? templateJson,
  }) => RoutineCloudTemplate(
    ownerId: ownerId ?? this.ownerId,
    routineId: routineId ?? this.routineId,
    templateId: templateId ?? this.templateId,
    templateJson: templateJson ?? this.templateJson,
  );
  RoutineCloudTemplate copyWithCompanion(RoutineCloudTemplatesCompanion data) {
    return RoutineCloudTemplate(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      routineId: data.routineId.present ? data.routineId.value : this.routineId,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      templateJson: data.templateJson.present
          ? data.templateJson.value
          : this.templateJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoutineCloudTemplate(')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('templateId: $templateId, ')
          ..write('templateJson: $templateJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(ownerId, routineId, templateId, templateJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoutineCloudTemplate &&
          other.ownerId == this.ownerId &&
          other.routineId == this.routineId &&
          other.templateId == this.templateId &&
          other.templateJson == this.templateJson);
}

class RoutineCloudTemplatesCompanion
    extends UpdateCompanion<RoutineCloudTemplate> {
  final Value<String> ownerId;
  final Value<String> routineId;
  final Value<String> templateId;
  final Value<String> templateJson;
  final Value<int> rowid;
  const RoutineCloudTemplatesCompanion({
    this.ownerId = const Value.absent(),
    this.routineId = const Value.absent(),
    this.templateId = const Value.absent(),
    this.templateJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoutineCloudTemplatesCompanion.insert({
    required String ownerId,
    required String routineId,
    required String templateId,
    required String templateJson,
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       routineId = Value(routineId),
       templateId = Value(templateId),
       templateJson = Value(templateJson);
  static Insertable<RoutineCloudTemplate> custom({
    Expression<String>? ownerId,
    Expression<String>? routineId,
    Expression<String>? templateId,
    Expression<String>? templateJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (routineId != null) 'routine_id': routineId,
      if (templateId != null) 'template_id': templateId,
      if (templateJson != null) 'template_json': templateJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoutineCloudTemplatesCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? routineId,
    Value<String>? templateId,
    Value<String>? templateJson,
    Value<int>? rowid,
  }) {
    return RoutineCloudTemplatesCompanion(
      ownerId: ownerId ?? this.ownerId,
      routineId: routineId ?? this.routineId,
      templateId: templateId ?? this.templateId,
      templateJson: templateJson ?? this.templateJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (routineId.present) {
      map['routine_id'] = Variable<String>(routineId.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (templateJson.present) {
      map['template_json'] = Variable<String>(templateJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutineCloudTemplatesCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('templateId: $templateId, ')
          ..write('templateJson: $templateJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class RoutineResolutions extends Table
    with TableInfo<RoutineResolutions, RoutineResolution> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  RoutineResolutions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _routineIdMeta = const VerificationMeta(
    'routineId',
  );
  late final GeneratedColumn<String> routineId = GeneratedColumn<String>(
    'routine_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _decisionMeta = const VerificationMeta(
    'decision',
  );
  late final GeneratedColumn<String> decision = GeneratedColumn<String>(
    'decision',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _generationMeta = const VerificationMeta(
    'generation',
  );
  late final GeneratedColumn<String> generation = GeneratedColumn<String>(
    'generation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _cloudTemplateIdMeta = const VerificationMeta(
    'cloudTemplateId',
  );
  late final GeneratedColumn<String> cloudTemplateId = GeneratedColumn<String>(
    'cloud_template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localTemplateIdMeta = const VerificationMeta(
    'localTemplateId',
  );
  late final GeneratedColumn<String> localTemplateId = GeneratedColumn<String>(
    'local_template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _copyIdMeta = const VerificationMeta('copyId');
  late final GeneratedColumn<String> copyId = GeneratedColumn<String>(
    'copy_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _archivedMutationsMeta = const VerificationMeta(
    'archivedMutations',
  );
  late final GeneratedColumn<String> archivedMutations =
      GeneratedColumn<String>(
        'archived_mutations',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    routineId,
    localRevision,
    decision,
    generation,
    cloudTemplateId,
    localTemplateId,
    copyId,
    archivedMutations,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routine_resolutions';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoutineResolution> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('routine_id')) {
      context.handle(
        _routineIdMeta,
        routineId.isAcceptableOrUnknown(data['routine_id']!, _routineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routineIdMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localRevisionMeta);
    }
    if (data.containsKey('decision')) {
      context.handle(
        _decisionMeta,
        decision.isAcceptableOrUnknown(data['decision']!, _decisionMeta),
      );
    } else if (isInserting) {
      context.missing(_decisionMeta);
    }
    if (data.containsKey('generation')) {
      context.handle(
        _generationMeta,
        generation.isAcceptableOrUnknown(data['generation']!, _generationMeta),
      );
    }
    if (data.containsKey('cloud_template_id')) {
      context.handle(
        _cloudTemplateIdMeta,
        cloudTemplateId.isAcceptableOrUnknown(
          data['cloud_template_id']!,
          _cloudTemplateIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cloudTemplateIdMeta);
    }
    if (data.containsKey('local_template_id')) {
      context.handle(
        _localTemplateIdMeta,
        localTemplateId.isAcceptableOrUnknown(
          data['local_template_id']!,
          _localTemplateIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localTemplateIdMeta);
    }
    if (data.containsKey('copy_id')) {
      context.handle(
        _copyIdMeta,
        copyId.isAcceptableOrUnknown(data['copy_id']!, _copyIdMeta),
      );
    }
    if (data.containsKey('archived_mutations')) {
      context.handle(
        _archivedMutationsMeta,
        archivedMutations.isAcceptableOrUnknown(
          data['archived_mutations']!,
          _archivedMutationsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_archivedMutationsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId, routineId, localRevision};
  @override
  RoutineResolution map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoutineResolution(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      routineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}routine_id'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      decision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decision'],
      )!,
      generation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}generation'],
      ),
      cloudTemplateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cloud_template_id'],
      )!,
      localTemplateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_template_id'],
      )!,
      copyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}copy_id'],
      ),
      archivedMutations: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}archived_mutations'],
      )!,
    );
  }

  @override
  RoutineResolutions createAlias(String alias) {
    return RoutineResolutions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(owner_id, routine_id, local_revision)',
    'FOREIGN KEY(owner_id, routine_id)REFERENCES routines(owner_id, id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class RoutineResolution extends DataClass
    implements Insertable<RoutineResolution> {
  final String ownerId;
  final String routineId;
  final int localRevision;
  final String decision;
  final String? generation;
  final String cloudTemplateId;
  final String localTemplateId;
  final String? copyId;
  final String archivedMutations;
  const RoutineResolution({
    required this.ownerId,
    required this.routineId,
    required this.localRevision,
    required this.decision,
    this.generation,
    required this.cloudTemplateId,
    required this.localTemplateId,
    this.copyId,
    required this.archivedMutations,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['routine_id'] = Variable<String>(routineId);
    map['local_revision'] = Variable<int>(localRevision);
    map['decision'] = Variable<String>(decision);
    if (!nullToAbsent || generation != null) {
      map['generation'] = Variable<String>(generation);
    }
    map['cloud_template_id'] = Variable<String>(cloudTemplateId);
    map['local_template_id'] = Variable<String>(localTemplateId);
    if (!nullToAbsent || copyId != null) {
      map['copy_id'] = Variable<String>(copyId);
    }
    map['archived_mutations'] = Variable<String>(archivedMutations);
    return map;
  }

  RoutineResolutionsCompanion toCompanion(bool nullToAbsent) {
    return RoutineResolutionsCompanion(
      ownerId: Value(ownerId),
      routineId: Value(routineId),
      localRevision: Value(localRevision),
      decision: Value(decision),
      generation: generation == null && nullToAbsent
          ? const Value.absent()
          : Value(generation),
      cloudTemplateId: Value(cloudTemplateId),
      localTemplateId: Value(localTemplateId),
      copyId: copyId == null && nullToAbsent
          ? const Value.absent()
          : Value(copyId),
      archivedMutations: Value(archivedMutations),
    );
  }

  factory RoutineResolution.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoutineResolution(
      ownerId: serializer.fromJson<String>(json['owner_id']),
      routineId: serializer.fromJson<String>(json['routine_id']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      decision: serializer.fromJson<String>(json['decision']),
      generation: serializer.fromJson<String?>(json['generation']),
      cloudTemplateId: serializer.fromJson<String>(json['cloud_template_id']),
      localTemplateId: serializer.fromJson<String>(json['local_template_id']),
      copyId: serializer.fromJson<String?>(json['copy_id']),
      archivedMutations: serializer.fromJson<String>(
        json['archived_mutations'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'owner_id': serializer.toJson<String>(ownerId),
      'routine_id': serializer.toJson<String>(routineId),
      'local_revision': serializer.toJson<int>(localRevision),
      'decision': serializer.toJson<String>(decision),
      'generation': serializer.toJson<String?>(generation),
      'cloud_template_id': serializer.toJson<String>(cloudTemplateId),
      'local_template_id': serializer.toJson<String>(localTemplateId),
      'copy_id': serializer.toJson<String?>(copyId),
      'archived_mutations': serializer.toJson<String>(archivedMutations),
    };
  }

  RoutineResolution copyWith({
    String? ownerId,
    String? routineId,
    int? localRevision,
    String? decision,
    Value<String?> generation = const Value.absent(),
    String? cloudTemplateId,
    String? localTemplateId,
    Value<String?> copyId = const Value.absent(),
    String? archivedMutations,
  }) => RoutineResolution(
    ownerId: ownerId ?? this.ownerId,
    routineId: routineId ?? this.routineId,
    localRevision: localRevision ?? this.localRevision,
    decision: decision ?? this.decision,
    generation: generation.present ? generation.value : this.generation,
    cloudTemplateId: cloudTemplateId ?? this.cloudTemplateId,
    localTemplateId: localTemplateId ?? this.localTemplateId,
    copyId: copyId.present ? copyId.value : this.copyId,
    archivedMutations: archivedMutations ?? this.archivedMutations,
  );
  RoutineResolution copyWithCompanion(RoutineResolutionsCompanion data) {
    return RoutineResolution(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      routineId: data.routineId.present ? data.routineId.value : this.routineId,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      decision: data.decision.present ? data.decision.value : this.decision,
      generation: data.generation.present
          ? data.generation.value
          : this.generation,
      cloudTemplateId: data.cloudTemplateId.present
          ? data.cloudTemplateId.value
          : this.cloudTemplateId,
      localTemplateId: data.localTemplateId.present
          ? data.localTemplateId.value
          : this.localTemplateId,
      copyId: data.copyId.present ? data.copyId.value : this.copyId,
      archivedMutations: data.archivedMutations.present
          ? data.archivedMutations.value
          : this.archivedMutations,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoutineResolution(')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('localRevision: $localRevision, ')
          ..write('decision: $decision, ')
          ..write('generation: $generation, ')
          ..write('cloudTemplateId: $cloudTemplateId, ')
          ..write('localTemplateId: $localTemplateId, ')
          ..write('copyId: $copyId, ')
          ..write('archivedMutations: $archivedMutations')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerId,
    routineId,
    localRevision,
    decision,
    generation,
    cloudTemplateId,
    localTemplateId,
    copyId,
    archivedMutations,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoutineResolution &&
          other.ownerId == this.ownerId &&
          other.routineId == this.routineId &&
          other.localRevision == this.localRevision &&
          other.decision == this.decision &&
          other.generation == this.generation &&
          other.cloudTemplateId == this.cloudTemplateId &&
          other.localTemplateId == this.localTemplateId &&
          other.copyId == this.copyId &&
          other.archivedMutations == this.archivedMutations);
}

class RoutineResolutionsCompanion extends UpdateCompanion<RoutineResolution> {
  final Value<String> ownerId;
  final Value<String> routineId;
  final Value<int> localRevision;
  final Value<String> decision;
  final Value<String?> generation;
  final Value<String> cloudTemplateId;
  final Value<String> localTemplateId;
  final Value<String?> copyId;
  final Value<String> archivedMutations;
  final Value<int> rowid;
  const RoutineResolutionsCompanion({
    this.ownerId = const Value.absent(),
    this.routineId = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.decision = const Value.absent(),
    this.generation = const Value.absent(),
    this.cloudTemplateId = const Value.absent(),
    this.localTemplateId = const Value.absent(),
    this.copyId = const Value.absent(),
    this.archivedMutations = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RoutineResolutionsCompanion.insert({
    required String ownerId,
    required String routineId,
    required int localRevision,
    required String decision,
    this.generation = const Value.absent(),
    required String cloudTemplateId,
    required String localTemplateId,
    this.copyId = const Value.absent(),
    required String archivedMutations,
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       routineId = Value(routineId),
       localRevision = Value(localRevision),
       decision = Value(decision),
       cloudTemplateId = Value(cloudTemplateId),
       localTemplateId = Value(localTemplateId),
       archivedMutations = Value(archivedMutations);
  static Insertable<RoutineResolution> custom({
    Expression<String>? ownerId,
    Expression<String>? routineId,
    Expression<int>? localRevision,
    Expression<String>? decision,
    Expression<String>? generation,
    Expression<String>? cloudTemplateId,
    Expression<String>? localTemplateId,
    Expression<String>? copyId,
    Expression<String>? archivedMutations,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (routineId != null) 'routine_id': routineId,
      if (localRevision != null) 'local_revision': localRevision,
      if (decision != null) 'decision': decision,
      if (generation != null) 'generation': generation,
      if (cloudTemplateId != null) 'cloud_template_id': cloudTemplateId,
      if (localTemplateId != null) 'local_template_id': localTemplateId,
      if (copyId != null) 'copy_id': copyId,
      if (archivedMutations != null) 'archived_mutations': archivedMutations,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RoutineResolutionsCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? routineId,
    Value<int>? localRevision,
    Value<String>? decision,
    Value<String?>? generation,
    Value<String>? cloudTemplateId,
    Value<String>? localTemplateId,
    Value<String?>? copyId,
    Value<String>? archivedMutations,
    Value<int>? rowid,
  }) {
    return RoutineResolutionsCompanion(
      ownerId: ownerId ?? this.ownerId,
      routineId: routineId ?? this.routineId,
      localRevision: localRevision ?? this.localRevision,
      decision: decision ?? this.decision,
      generation: generation ?? this.generation,
      cloudTemplateId: cloudTemplateId ?? this.cloudTemplateId,
      localTemplateId: localTemplateId ?? this.localTemplateId,
      copyId: copyId ?? this.copyId,
      archivedMutations: archivedMutations ?? this.archivedMutations,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (routineId.present) {
      map['routine_id'] = Variable<String>(routineId.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (decision.present) {
      map['decision'] = Variable<String>(decision.value);
    }
    if (generation.present) {
      map['generation'] = Variable<String>(generation.value);
    }
    if (cloudTemplateId.present) {
      map['cloud_template_id'] = Variable<String>(cloudTemplateId.value);
    }
    if (localTemplateId.present) {
      map['local_template_id'] = Variable<String>(localTemplateId.value);
    }
    if (copyId.present) {
      map['copy_id'] = Variable<String>(copyId.value);
    }
    if (archivedMutations.present) {
      map['archived_mutations'] = Variable<String>(archivedMutations.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutineResolutionsCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('routineId: $routineId, ')
          ..write('localRevision: $localRevision, ')
          ..write('decision: $decision, ')
          ..write('generation: $generation, ')
          ..write('cloudTemplateId: $cloudTemplateId, ')
          ..write('localTemplateId: $localTemplateId, ')
          ..write('copyId: $copyId, ')
          ..write('archivedMutations: $archivedMutations, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class EntryPreferences extends Table
    with TableInfo<EntryPreferences, EntryPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  EntryPreferences(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY REFERENCES local_identity(owner_id)ON DELETE CASCADE',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (local_revision > 0)',
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (unit IS NULL OR unit IN (\'kg\', \'lb\'))',
  );
  static const VerificationMeta _effortScaleMeta = const VerificationMeta(
    'effortScale',
  );
  late final GeneratedColumn<String> effortScale = GeneratedColumn<String>(
    'effort_scale',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints:
        'CHECK (effort_scale IS NULL OR effort_scale IN (\'rir\', \'rpe\'))',
  );
  static const VerificationMeta _focusMeta = const VerificationMeta('focus');
  late final GeneratedColumn<String> focus = GeneratedColumn<String>(
    'focus',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints:
        'CHECK (focus IS NULL OR focus IN (\'strength\', \'hypertrophy\'))',
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    localRevision,
    unit,
    effortScale,
    focus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entry_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryPreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localRevisionMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('effort_scale')) {
      context.handle(
        _effortScaleMeta,
        effortScale.isAcceptableOrUnknown(
          data['effort_scale']!,
          _effortScaleMeta,
        ),
      );
    }
    if (data.containsKey('focus')) {
      context.handle(
        _focusMeta,
        focus.isAcceptableOrUnknown(data['focus']!, _focusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId};
  @override
  EntryPreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryPreference(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      ),
      effortScale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effort_scale'],
      ),
      focus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}focus'],
      ),
    );
  }

  @override
  EntryPreferences createAlias(String alias) {
    return EntryPreferences(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class EntryPreference extends DataClass implements Insertable<EntryPreference> {
  final String ownerId;
  final int localRevision;
  final String? unit;
  final String? effortScale;
  final String? focus;
  const EntryPreference({
    required this.ownerId,
    required this.localRevision,
    this.unit,
    this.effortScale,
    this.focus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || unit != null) {
      map['unit'] = Variable<String>(unit);
    }
    if (!nullToAbsent || effortScale != null) {
      map['effort_scale'] = Variable<String>(effortScale);
    }
    if (!nullToAbsent || focus != null) {
      map['focus'] = Variable<String>(focus);
    }
    return map;
  }

  EntryPreferencesCompanion toCompanion(bool nullToAbsent) {
    return EntryPreferencesCompanion(
      ownerId: Value(ownerId),
      localRevision: Value(localRevision),
      unit: unit == null && nullToAbsent ? const Value.absent() : Value(unit),
      effortScale: effortScale == null && nullToAbsent
          ? const Value.absent()
          : Value(effortScale),
      focus: focus == null && nullToAbsent
          ? const Value.absent()
          : Value(focus),
    );
  }

  factory EntryPreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryPreference(
      ownerId: serializer.fromJson<String>(json['owner_id']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      unit: serializer.fromJson<String?>(json['unit']),
      effortScale: serializer.fromJson<String?>(json['effort_scale']),
      focus: serializer.fromJson<String?>(json['focus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'owner_id': serializer.toJson<String>(ownerId),
      'local_revision': serializer.toJson<int>(localRevision),
      'unit': serializer.toJson<String?>(unit),
      'effort_scale': serializer.toJson<String?>(effortScale),
      'focus': serializer.toJson<String?>(focus),
    };
  }

  EntryPreference copyWith({
    String? ownerId,
    int? localRevision,
    Value<String?> unit = const Value.absent(),
    Value<String?> effortScale = const Value.absent(),
    Value<String?> focus = const Value.absent(),
  }) => EntryPreference(
    ownerId: ownerId ?? this.ownerId,
    localRevision: localRevision ?? this.localRevision,
    unit: unit.present ? unit.value : this.unit,
    effortScale: effortScale.present ? effortScale.value : this.effortScale,
    focus: focus.present ? focus.value : this.focus,
  );
  EntryPreference copyWithCompanion(EntryPreferencesCompanion data) {
    return EntryPreference(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      unit: data.unit.present ? data.unit.value : this.unit,
      effortScale: data.effortScale.present
          ? data.effortScale.value
          : this.effortScale,
      focus: data.focus.present ? data.focus.value : this.focus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryPreference(')
          ..write('ownerId: $ownerId, ')
          ..write('localRevision: $localRevision, ')
          ..write('unit: $unit, ')
          ..write('effortScale: $effortScale, ')
          ..write('focus: $focus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(ownerId, localRevision, unit, effortScale, focus);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryPreference &&
          other.ownerId == this.ownerId &&
          other.localRevision == this.localRevision &&
          other.unit == this.unit &&
          other.effortScale == this.effortScale &&
          other.focus == this.focus);
}

class EntryPreferencesCompanion extends UpdateCompanion<EntryPreference> {
  final Value<String> ownerId;
  final Value<int> localRevision;
  final Value<String?> unit;
  final Value<String?> effortScale;
  final Value<String?> focus;
  final Value<int> rowid;
  const EntryPreferencesCompanion({
    this.ownerId = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.unit = const Value.absent(),
    this.effortScale = const Value.absent(),
    this.focus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntryPreferencesCompanion.insert({
    required String ownerId,
    required int localRevision,
    this.unit = const Value.absent(),
    this.effortScale = const Value.absent(),
    this.focus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       localRevision = Value(localRevision);
  static Insertable<EntryPreference> custom({
    Expression<String>? ownerId,
    Expression<int>? localRevision,
    Expression<String>? unit,
    Expression<String>? effortScale,
    Expression<String>? focus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (localRevision != null) 'local_revision': localRevision,
      if (unit != null) 'unit': unit,
      if (effortScale != null) 'effort_scale': effortScale,
      if (focus != null) 'focus': focus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntryPreferencesCompanion copyWith({
    Value<String>? ownerId,
    Value<int>? localRevision,
    Value<String?>? unit,
    Value<String?>? effortScale,
    Value<String?>? focus,
    Value<int>? rowid,
  }) {
    return EntryPreferencesCompanion(
      ownerId: ownerId ?? this.ownerId,
      localRevision: localRevision ?? this.localRevision,
      unit: unit ?? this.unit,
      effortScale: effortScale ?? this.effortScale,
      focus: focus ?? this.focus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (effortScale.present) {
      map['effort_scale'] = Variable<String>(effortScale.value);
    }
    if (focus.present) {
      map['focus'] = Variable<String>(focus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntryPreferencesCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('localRevision: $localRevision, ')
          ..write('unit: $unit, ')
          ..write('effortScale: $effortScale, ')
          ..write('focus: $focus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutResolutions extends Table
    with TableInfo<WorkoutResolutions, WorkoutResolution> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutResolutions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mutationIdMeta = const VerificationMeta(
    'mutationId',
  );
  late final GeneratedColumn<String> mutationId = GeneratedColumn<String>(
    'mutation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES sessions(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _requestBodyMeta = const VerificationMeta(
    'requestBody',
  );
  late final GeneratedColumn<String> requestBody = GeneratedColumn<String>(
    'request_body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localSeqMeta = const VerificationMeta(
    'localSeq',
  );
  late final GeneratedColumn<int> localSeq = GeneratedColumn<int>(
    'local_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (state IN (\'pending\', \'accepted\', \'failed\'))',
  );
  static const VerificationMeta _archivedOutboxMeta = const VerificationMeta(
    'archivedOutbox',
  );
  late final GeneratedColumn<String> archivedOutbox = GeneratedColumn<String>(
    'archived_outbox',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _errorCodeMeta = const VerificationMeta(
    'errorCode',
  );
  late final GeneratedColumn<String> errorCode = GeneratedColumn<String>(
    'error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    mutationId,
    sessionId,
    requestBody,
    localSeq,
    state,
    archivedOutbox,
    errorCode,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_resolutions';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutResolution> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('mutation_id')) {
      context.handle(
        _mutationIdMeta,
        mutationId.isAcceptableOrUnknown(data['mutation_id']!, _mutationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mutationIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('request_body')) {
      context.handle(
        _requestBodyMeta,
        requestBody.isAcceptableOrUnknown(
          data['request_body']!,
          _requestBodyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestBodyMeta);
    }
    if (data.containsKey('local_seq')) {
      context.handle(
        _localSeqMeta,
        localSeq.isAcceptableOrUnknown(data['local_seq']!, _localSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_localSeqMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('archived_outbox')) {
      context.handle(
        _archivedOutboxMeta,
        archivedOutbox.isAcceptableOrUnknown(
          data['archived_outbox']!,
          _archivedOutboxMeta,
        ),
      );
    }
    if (data.containsKey('error_code')) {
      context.handle(
        _errorCodeMeta,
        errorCode.isAcceptableOrUnknown(data['error_code']!, _errorCodeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mutationId};
  @override
  WorkoutResolution map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutResolution(
      mutationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mutation_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      requestBody: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_body'],
      )!,
      localSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_seq'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      archivedOutbox: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}archived_outbox'],
      ),
      errorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_code'],
      ),
    );
  }

  @override
  WorkoutResolutions createAlias(String alias) {
    return WorkoutResolutions(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutResolution extends DataClass
    implements Insertable<WorkoutResolution> {
  final String mutationId;
  final String sessionId;
  final String requestBody;
  final int localSeq;
  final String state;
  final String? archivedOutbox;
  final String? errorCode;
  const WorkoutResolution({
    required this.mutationId,
    required this.sessionId,
    required this.requestBody,
    required this.localSeq,
    required this.state,
    this.archivedOutbox,
    this.errorCode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['mutation_id'] = Variable<String>(mutationId);
    map['session_id'] = Variable<String>(sessionId);
    map['request_body'] = Variable<String>(requestBody);
    map['local_seq'] = Variable<int>(localSeq);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || archivedOutbox != null) {
      map['archived_outbox'] = Variable<String>(archivedOutbox);
    }
    if (!nullToAbsent || errorCode != null) {
      map['error_code'] = Variable<String>(errorCode);
    }
    return map;
  }

  WorkoutResolutionsCompanion toCompanion(bool nullToAbsent) {
    return WorkoutResolutionsCompanion(
      mutationId: Value(mutationId),
      sessionId: Value(sessionId),
      requestBody: Value(requestBody),
      localSeq: Value(localSeq),
      state: Value(state),
      archivedOutbox: archivedOutbox == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedOutbox),
      errorCode: errorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(errorCode),
    );
  }

  factory WorkoutResolution.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutResolution(
      mutationId: serializer.fromJson<String>(json['mutation_id']),
      sessionId: serializer.fromJson<String>(json['session_id']),
      requestBody: serializer.fromJson<String>(json['request_body']),
      localSeq: serializer.fromJson<int>(json['local_seq']),
      state: serializer.fromJson<String>(json['state']),
      archivedOutbox: serializer.fromJson<String?>(json['archived_outbox']),
      errorCode: serializer.fromJson<String?>(json['error_code']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mutation_id': serializer.toJson<String>(mutationId),
      'session_id': serializer.toJson<String>(sessionId),
      'request_body': serializer.toJson<String>(requestBody),
      'local_seq': serializer.toJson<int>(localSeq),
      'state': serializer.toJson<String>(state),
      'archived_outbox': serializer.toJson<String?>(archivedOutbox),
      'error_code': serializer.toJson<String?>(errorCode),
    };
  }

  WorkoutResolution copyWith({
    String? mutationId,
    String? sessionId,
    String? requestBody,
    int? localSeq,
    String? state,
    Value<String?> archivedOutbox = const Value.absent(),
    Value<String?> errorCode = const Value.absent(),
  }) => WorkoutResolution(
    mutationId: mutationId ?? this.mutationId,
    sessionId: sessionId ?? this.sessionId,
    requestBody: requestBody ?? this.requestBody,
    localSeq: localSeq ?? this.localSeq,
    state: state ?? this.state,
    archivedOutbox: archivedOutbox.present
        ? archivedOutbox.value
        : this.archivedOutbox,
    errorCode: errorCode.present ? errorCode.value : this.errorCode,
  );
  WorkoutResolution copyWithCompanion(WorkoutResolutionsCompanion data) {
    return WorkoutResolution(
      mutationId: data.mutationId.present
          ? data.mutationId.value
          : this.mutationId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      requestBody: data.requestBody.present
          ? data.requestBody.value
          : this.requestBody,
      localSeq: data.localSeq.present ? data.localSeq.value : this.localSeq,
      state: data.state.present ? data.state.value : this.state,
      archivedOutbox: data.archivedOutbox.present
          ? data.archivedOutbox.value
          : this.archivedOutbox,
      errorCode: data.errorCode.present ? data.errorCode.value : this.errorCode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutResolution(')
          ..write('mutationId: $mutationId, ')
          ..write('sessionId: $sessionId, ')
          ..write('requestBody: $requestBody, ')
          ..write('localSeq: $localSeq, ')
          ..write('state: $state, ')
          ..write('archivedOutbox: $archivedOutbox, ')
          ..write('errorCode: $errorCode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    mutationId,
    sessionId,
    requestBody,
    localSeq,
    state,
    archivedOutbox,
    errorCode,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutResolution &&
          other.mutationId == this.mutationId &&
          other.sessionId == this.sessionId &&
          other.requestBody == this.requestBody &&
          other.localSeq == this.localSeq &&
          other.state == this.state &&
          other.archivedOutbox == this.archivedOutbox &&
          other.errorCode == this.errorCode);
}

class WorkoutResolutionsCompanion extends UpdateCompanion<WorkoutResolution> {
  final Value<String> mutationId;
  final Value<String> sessionId;
  final Value<String> requestBody;
  final Value<int> localSeq;
  final Value<String> state;
  final Value<String?> archivedOutbox;
  final Value<String?> errorCode;
  final Value<int> rowid;
  const WorkoutResolutionsCompanion({
    this.mutationId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.requestBody = const Value.absent(),
    this.localSeq = const Value.absent(),
    this.state = const Value.absent(),
    this.archivedOutbox = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutResolutionsCompanion.insert({
    required String mutationId,
    required String sessionId,
    required String requestBody,
    required int localSeq,
    required String state,
    this.archivedOutbox = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : mutationId = Value(mutationId),
       sessionId = Value(sessionId),
       requestBody = Value(requestBody),
       localSeq = Value(localSeq),
       state = Value(state);
  static Insertable<WorkoutResolution> custom({
    Expression<String>? mutationId,
    Expression<String>? sessionId,
    Expression<String>? requestBody,
    Expression<int>? localSeq,
    Expression<String>? state,
    Expression<String>? archivedOutbox,
    Expression<String>? errorCode,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mutationId != null) 'mutation_id': mutationId,
      if (sessionId != null) 'session_id': sessionId,
      if (requestBody != null) 'request_body': requestBody,
      if (localSeq != null) 'local_seq': localSeq,
      if (state != null) 'state': state,
      if (archivedOutbox != null) 'archived_outbox': archivedOutbox,
      if (errorCode != null) 'error_code': errorCode,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutResolutionsCompanion copyWith({
    Value<String>? mutationId,
    Value<String>? sessionId,
    Value<String>? requestBody,
    Value<int>? localSeq,
    Value<String>? state,
    Value<String?>? archivedOutbox,
    Value<String?>? errorCode,
    Value<int>? rowid,
  }) {
    return WorkoutResolutionsCompanion(
      mutationId: mutationId ?? this.mutationId,
      sessionId: sessionId ?? this.sessionId,
      requestBody: requestBody ?? this.requestBody,
      localSeq: localSeq ?? this.localSeq,
      state: state ?? this.state,
      archivedOutbox: archivedOutbox ?? this.archivedOutbox,
      errorCode: errorCode ?? this.errorCode,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mutationId.present) {
      map['mutation_id'] = Variable<String>(mutationId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (requestBody.present) {
      map['request_body'] = Variable<String>(requestBody.value);
    }
    if (localSeq.present) {
      map['local_seq'] = Variable<int>(localSeq.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (archivedOutbox.present) {
      map['archived_outbox'] = Variable<String>(archivedOutbox.value);
    }
    if (errorCode.present) {
      map['error_code'] = Variable<String>(errorCode.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutResolutionsCompanion(')
          ..write('mutationId: $mutationId, ')
          ..write('sessionId: $sessionId, ')
          ..write('requestBody: $requestBody, ')
          ..write('localSeq: $localSeq, ')
          ..write('state: $state, ')
          ..write('archivedOutbox: $archivedOutbox, ')
          ..write('errorCode: $errorCode, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class AccountTrainingPreferences extends Table
    with TableInfo<AccountTrainingPreferences, AccountTrainingPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AccountTrainingPreferences(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY REFERENCES local_identity(owner_id)ON DELETE CASCADE',
  );
  static const VerificationMeta _cloudMeta = const VerificationMeta('cloud');
  late final GeneratedColumn<String> cloud = GeneratedColumn<String>(
    'cloud',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _pendingBodyMeta = const VerificationMeta(
    'pendingBody',
  );
  late final GeneratedColumn<String> pendingBody = GeneratedColumn<String>(
    'pending_body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _conflictedMeta = const VerificationMeta(
    'conflicted',
  );
  late final GeneratedColumn<int> conflicted = GeneratedColumn<int>(
    'conflicted',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (conflicted IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _discoverMeta = const VerificationMeta(
    'discover',
  );
  late final GeneratedColumn<int> discover = GeneratedColumn<int>(
    'discover',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (discover IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _useAccountMeta = const VerificationMeta(
    'useAccount',
  );
  late final GeneratedColumn<int> useAccount = GeneratedColumn<int>(
    'use_account',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (use_account IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    cloud,
    pendingBody,
    conflicted,
    discover,
    useAccount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'account_training_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountTrainingPreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('cloud')) {
      context.handle(
        _cloudMeta,
        cloud.isAcceptableOrUnknown(data['cloud']!, _cloudMeta),
      );
    }
    if (data.containsKey('pending_body')) {
      context.handle(
        _pendingBodyMeta,
        pendingBody.isAcceptableOrUnknown(
          data['pending_body']!,
          _pendingBodyMeta,
        ),
      );
    }
    if (data.containsKey('conflicted')) {
      context.handle(
        _conflictedMeta,
        conflicted.isAcceptableOrUnknown(data['conflicted']!, _conflictedMeta),
      );
    }
    if (data.containsKey('discover')) {
      context.handle(
        _discoverMeta,
        discover.isAcceptableOrUnknown(data['discover']!, _discoverMeta),
      );
    }
    if (data.containsKey('use_account')) {
      context.handle(
        _useAccountMeta,
        useAccount.isAcceptableOrUnknown(data['use_account']!, _useAccountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId};
  @override
  AccountTrainingPreference map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountTrainingPreference(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      cloud: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cloud'],
      ),
      pendingBody: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pending_body'],
      ),
      conflicted: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}conflicted'],
      )!,
      discover: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discover'],
      )!,
      useAccount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}use_account'],
      )!,
    );
  }

  @override
  AccountTrainingPreferences createAlias(String alias) {
    return AccountTrainingPreferences(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class AccountTrainingPreference extends DataClass
    implements Insertable<AccountTrainingPreference> {
  final String ownerId;
  final String? cloud;
  final String? pendingBody;
  final int conflicted;
  final int discover;
  final int useAccount;
  const AccountTrainingPreference({
    required this.ownerId,
    this.cloud,
    this.pendingBody,
    required this.conflicted,
    required this.discover,
    required this.useAccount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || cloud != null) {
      map['cloud'] = Variable<String>(cloud);
    }
    if (!nullToAbsent || pendingBody != null) {
      map['pending_body'] = Variable<String>(pendingBody);
    }
    map['conflicted'] = Variable<int>(conflicted);
    map['discover'] = Variable<int>(discover);
    map['use_account'] = Variable<int>(useAccount);
    return map;
  }

  AccountTrainingPreferencesCompanion toCompanion(bool nullToAbsent) {
    return AccountTrainingPreferencesCompanion(
      ownerId: Value(ownerId),
      cloud: cloud == null && nullToAbsent
          ? const Value.absent()
          : Value(cloud),
      pendingBody: pendingBody == null && nullToAbsent
          ? const Value.absent()
          : Value(pendingBody),
      conflicted: Value(conflicted),
      discover: Value(discover),
      useAccount: Value(useAccount),
    );
  }

  factory AccountTrainingPreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountTrainingPreference(
      ownerId: serializer.fromJson<String>(json['owner_id']),
      cloud: serializer.fromJson<String?>(json['cloud']),
      pendingBody: serializer.fromJson<String?>(json['pending_body']),
      conflicted: serializer.fromJson<int>(json['conflicted']),
      discover: serializer.fromJson<int>(json['discover']),
      useAccount: serializer.fromJson<int>(json['use_account']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'owner_id': serializer.toJson<String>(ownerId),
      'cloud': serializer.toJson<String?>(cloud),
      'pending_body': serializer.toJson<String?>(pendingBody),
      'conflicted': serializer.toJson<int>(conflicted),
      'discover': serializer.toJson<int>(discover),
      'use_account': serializer.toJson<int>(useAccount),
    };
  }

  AccountTrainingPreference copyWith({
    String? ownerId,
    Value<String?> cloud = const Value.absent(),
    Value<String?> pendingBody = const Value.absent(),
    int? conflicted,
    int? discover,
    int? useAccount,
  }) => AccountTrainingPreference(
    ownerId: ownerId ?? this.ownerId,
    cloud: cloud.present ? cloud.value : this.cloud,
    pendingBody: pendingBody.present ? pendingBody.value : this.pendingBody,
    conflicted: conflicted ?? this.conflicted,
    discover: discover ?? this.discover,
    useAccount: useAccount ?? this.useAccount,
  );
  AccountTrainingPreference copyWithCompanion(
    AccountTrainingPreferencesCompanion data,
  ) {
    return AccountTrainingPreference(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      cloud: data.cloud.present ? data.cloud.value : this.cloud,
      pendingBody: data.pendingBody.present
          ? data.pendingBody.value
          : this.pendingBody,
      conflicted: data.conflicted.present
          ? data.conflicted.value
          : this.conflicted,
      discover: data.discover.present ? data.discover.value : this.discover,
      useAccount: data.useAccount.present
          ? data.useAccount.value
          : this.useAccount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountTrainingPreference(')
          ..write('ownerId: $ownerId, ')
          ..write('cloud: $cloud, ')
          ..write('pendingBody: $pendingBody, ')
          ..write('conflicted: $conflicted, ')
          ..write('discover: $discover, ')
          ..write('useAccount: $useAccount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerId,
    cloud,
    pendingBody,
    conflicted,
    discover,
    useAccount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountTrainingPreference &&
          other.ownerId == this.ownerId &&
          other.cloud == this.cloud &&
          other.pendingBody == this.pendingBody &&
          other.conflicted == this.conflicted &&
          other.discover == this.discover &&
          other.useAccount == this.useAccount);
}

class AccountTrainingPreferencesCompanion
    extends UpdateCompanion<AccountTrainingPreference> {
  final Value<String> ownerId;
  final Value<String?> cloud;
  final Value<String?> pendingBody;
  final Value<int> conflicted;
  final Value<int> discover;
  final Value<int> useAccount;
  final Value<int> rowid;
  const AccountTrainingPreferencesCompanion({
    this.ownerId = const Value.absent(),
    this.cloud = const Value.absent(),
    this.pendingBody = const Value.absent(),
    this.conflicted = const Value.absent(),
    this.discover = const Value.absent(),
    this.useAccount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountTrainingPreferencesCompanion.insert({
    required String ownerId,
    this.cloud = const Value.absent(),
    this.pendingBody = const Value.absent(),
    this.conflicted = const Value.absent(),
    this.discover = const Value.absent(),
    this.useAccount = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId);
  static Insertable<AccountTrainingPreference> custom({
    Expression<String>? ownerId,
    Expression<String>? cloud,
    Expression<String>? pendingBody,
    Expression<int>? conflicted,
    Expression<int>? discover,
    Expression<int>? useAccount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (cloud != null) 'cloud': cloud,
      if (pendingBody != null) 'pending_body': pendingBody,
      if (conflicted != null) 'conflicted': conflicted,
      if (discover != null) 'discover': discover,
      if (useAccount != null) 'use_account': useAccount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountTrainingPreferencesCompanion copyWith({
    Value<String>? ownerId,
    Value<String?>? cloud,
    Value<String?>? pendingBody,
    Value<int>? conflicted,
    Value<int>? discover,
    Value<int>? useAccount,
    Value<int>? rowid,
  }) {
    return AccountTrainingPreferencesCompanion(
      ownerId: ownerId ?? this.ownerId,
      cloud: cloud ?? this.cloud,
      pendingBody: pendingBody ?? this.pendingBody,
      conflicted: conflicted ?? this.conflicted,
      discover: discover ?? this.discover,
      useAccount: useAccount ?? this.useAccount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (cloud.present) {
      map['cloud'] = Variable<String>(cloud.value);
    }
    if (pendingBody.present) {
      map['pending_body'] = Variable<String>(pendingBody.value);
    }
    if (conflicted.present) {
      map['conflicted'] = Variable<int>(conflicted.value);
    }
    if (discover.present) {
      map['discover'] = Variable<int>(discover.value);
    }
    if (useAccount.present) {
      map['use_account'] = Variable<int>(useAccount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountTrainingPreferencesCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('cloud: $cloud, ')
          ..write('pendingBody: $pendingBody, ')
          ..write('conflicted: $conflicted, ')
          ..write('discover: $discover, ')
          ..write('useAccount: $useAccount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$TrainingDatabase extends GeneratedDatabase {
  _$TrainingDatabase(QueryExecutor e) : super(e);
  $TrainingDatabaseManager get managers => $TrainingDatabaseManager(this);
  late final LocalIdentity localIdentity = LocalIdentity(this);
  late final Sessions sessions = Sessions(this);
  late final WorkoutNotes workoutNotes = WorkoutNotes(this);
  late final WorkoutNoteSync workoutNoteSync = WorkoutNoteSync(this);
  late final Exercises exercises = Exercises(this);
  late final Index exercisesBySession = Index(
    'exercises_by_session',
    'CREATE INDEX exercises_by_session ON exercises (session_id, ordinal)',
  );
  late final WorkoutSets workoutSets = WorkoutSets(this);
  late final Index setsByExercise = Index(
    'sets_by_exercise',
    'CREATE INDEX sets_by_exercise ON workout_sets (exercise_id, ordinal)',
  );
  late final LocalObservations localObservations = LocalObservations(this);
  late final Outbox outbox = Outbox(this);
  late final Shadows shadows = Shadows(this);
  late final Drafts drafts = Drafts(this);
  late final RestTimers restTimers = RestTimers(this);
  late final RetiredIds retiredIds = RetiredIds(this);
  late final SyncMetadata syncMetadata = SyncMetadata(this);
  late final BootstrapStage bootstrapStage = BootstrapStage(this);
  late final BootstrapPages bootstrapPages = BootstrapPages(this);
  late final RecoveryState recoveryState = RecoveryState(this);
  late final HistoricalReceipts historicalReceipts = HistoricalReceipts(this);
  late final Index localIdentityOwner = Index(
    'local_identity_owner',
    'CREATE UNIQUE INDEX local_identity_owner ON local_identity (owner_id)',
  );
  late final WorkoutTemplates workoutTemplates = WorkoutTemplates(this);
  late final Routines routines = Routines(this);
  late final RoutineStarts routineStarts = RoutineStarts(this);
  late final RoutineDeletions routineDeletions = RoutineDeletions(this);
  late final CustomExerciseDefinitions customExerciseDefinitions =
      CustomExerciseDefinitions(this);
  late final RoutineSyncState routineSyncState = RoutineSyncState(this);
  late final RoutineMutations routineMutations = RoutineMutations(this);
  late final RoutineCloudTemplates routineCloudTemplates =
      RoutineCloudTemplates(this);
  late final RoutineResolutions routineResolutions = RoutineResolutions(this);
  late final EntryPreferences entryPreferences = EntryPreferences(this);
  late final WorkoutResolutions workoutResolutions = WorkoutResolutions(this);
  late final AccountTrainingPreferences accountTrainingPreferences =
      AccountTrainingPreferences(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localIdentity,
    sessions,
    workoutNotes,
    workoutNoteSync,
    exercises,
    exercisesBySession,
    workoutSets,
    setsByExercise,
    localObservations,
    outbox,
    shadows,
    drafts,
    restTimers,
    retiredIds,
    syncMetadata,
    bootstrapStage,
    bootstrapPages,
    recoveryState,
    historicalReceipts,
    localIdentityOwner,
    workoutTemplates,
    routines,
    routineStarts,
    routineDeletions,
    customExerciseDefinitions,
    routineSyncState,
    routineMutations,
    routineCloudTemplates,
    routineResolutions,
    entryPreferences,
    workoutResolutions,
    accountTrainingPreferences,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('workout_notes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('workout_note_sync', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('exercises', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'exercises',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('workout_sets', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('local_observations', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workout_sets',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('drafts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('rest_timers', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'routines',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('workout_templates', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'routines',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('routine_deletions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'routines',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('routine_sync_state', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'routine_sync_state',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('routine_mutations', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'routines',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('routine_cloud_templates', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'routines',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('routine_resolutions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_identity',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('entry_preferences', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('workout_resolutions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_identity',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('account_training_preferences', kind: UpdateKind.delete),
      ],
    ),
  ]);
}

typedef $LocalIdentityCreateCompanionBuilder = LocalIdentityCompanion Function({
  Value<int> singleton,
  required String ownerId,
  required String installationId,
  Value<int> locked,
  Value<String?> cursor,
});
typedef $LocalIdentityUpdateCompanionBuilder = LocalIdentityCompanion Function({
  Value<int> singleton,
  Value<String> ownerId,
  Value<String> installationId,
  Value<int> locked,
  Value<String?> cursor,
});

final class $LocalIdentityReferences
    extends
        BaseReferences<_$TrainingDatabase, LocalIdentity, LocalIdentityData> {
  $LocalIdentityReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<Routines, List<Routine>> _routinesRefsTable(
    _$TrainingDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.routines,
    aliasName: 'local_identity__owner_id__routines__owner_id',
  );

  $RoutinesProcessedTableManager get routinesRefs {
    final manager = $RoutinesTableManager($_db, $_db.routines).filter(
      (f) => f.ownerId.ownerId.sqlEquals($_itemColumn<String>('owner_id')!),
    );

    final cache = $_typedResult.readTableOrNull(_routinesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    CustomExerciseDefinitions,
    List<CustomExerciseDefinition>
  >
  _customExerciseDefinitionsRefsTable(_$TrainingDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.customExerciseDefinitions,
        aliasName:
            'local_identity__owner_id__custom_exercise_definitions__owner_id',
      );

  $CustomExerciseDefinitionsProcessedTableManager
  get customExerciseDefinitionsRefs {
    final manager =
        $CustomExerciseDefinitionsTableManager(
          $_db,
          $_db.customExerciseDefinitions,
        ).filter(
          (f) => f.ownerId.ownerId.sqlEquals($_itemColumn<String>('owner_id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _customExerciseDefinitionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<EntryPreferences, List<EntryPreference>>
  _entryPreferencesRefsTable(_$TrainingDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.entryPreferences,
        aliasName: 'local_identity__owner_id__entry_preferences__owner_id',
      );

  $EntryPreferencesProcessedTableManager get entryPreferencesRefs {
    final manager = $EntryPreferencesTableManager($_db, $_db.entryPreferences)
        .filter(
          (f) => f.ownerId.ownerId.sqlEquals($_itemColumn<String>('owner_id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _entryPreferencesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    AccountTrainingPreferences,
    List<AccountTrainingPreference>
  >
  _accountTrainingPreferencesRefsTable(_$TrainingDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.accountTrainingPreferences,
        aliasName:
            'local_identity__owner_id__account_training_preferences__owner_id',
      );

  $AccountTrainingPreferencesProcessedTableManager
  get accountTrainingPreferencesRefs {
    final manager =
        $AccountTrainingPreferencesTableManager(
          $_db,
          $_db.accountTrainingPreferences,
        ).filter(
          (f) => f.ownerId.ownerId.sqlEquals($_itemColumn<String>('owner_id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _accountTrainingPreferencesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $LocalIdentityFilterComposer
    extends Composer<_$TrainingDatabase, LocalIdentity> {
  $LocalIdentityFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get singleton => $composableBuilder(
    column: $table.singleton,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get installationId => $composableBuilder(
    column: $table.installationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get locked => $composableBuilder(
    column: $table.locked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> routinesRefs(
    Expression<bool> Function($RoutinesFilterComposer f) f,
  ) {
    final $RoutinesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.routines,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $RoutinesFilterComposer(
            $db: $db,
            $table: $db.routines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> customExerciseDefinitionsRefs(
    Expression<bool> Function($CustomExerciseDefinitionsFilterComposer f) f,
  ) {
    final $CustomExerciseDefinitionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.customExerciseDefinitions,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CustomExerciseDefinitionsFilterComposer(
            $db: $db,
            $table: $db.customExerciseDefinitions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> entryPreferencesRefs(
    Expression<bool> Function($EntryPreferencesFilterComposer f) f,
  ) {
    final $EntryPreferencesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.entryPreferences,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $EntryPreferencesFilterComposer(
            $db: $db,
            $table: $db.entryPreferences,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> accountTrainingPreferencesRefs(
    Expression<bool> Function($AccountTrainingPreferencesFilterComposer f) f,
  ) {
    final $AccountTrainingPreferencesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.accountTrainingPreferences,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AccountTrainingPreferencesFilterComposer(
            $db: $db,
            $table: $db.accountTrainingPreferences,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalIdentityOrderingComposer
    extends Composer<_$TrainingDatabase, LocalIdentity> {
  $LocalIdentityOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get singleton => $composableBuilder(
    column: $table.singleton,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get installationId => $composableBuilder(
    column: $table.installationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get locked => $composableBuilder(
    column: $table.locked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalIdentityAnnotationComposer
    extends Composer<_$TrainingDatabase, LocalIdentity> {
  $LocalIdentityAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get singleton =>
      $composableBuilder(column: $table.singleton, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get installationId => $composableBuilder(
    column: $table.installationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get locked =>
      $composableBuilder(column: $table.locked, builder: (column) => column);

  GeneratedColumn<String> get cursor =>
      $composableBuilder(column: $table.cursor, builder: (column) => column);

  Expression<T> routinesRefs<T extends Object>(
    Expression<T> Function($RoutinesAnnotationComposer a) f,
  ) {
    final $RoutinesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.routines,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $RoutinesAnnotationComposer(
            $db: $db,
            $table: $db.routines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> customExerciseDefinitionsRefs<T extends Object>(
    Expression<T> Function($CustomExerciseDefinitionsAnnotationComposer a) f,
  ) {
    final $CustomExerciseDefinitionsAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.ownerId,
          referencedTable: $db.customExerciseDefinitions,
          getReferencedColumn: (t) => t.ownerId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $CustomExerciseDefinitionsAnnotationComposer(
                $db: $db,
                $table: $db.customExerciseDefinitions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> entryPreferencesRefs<T extends Object>(
    Expression<T> Function($EntryPreferencesAnnotationComposer a) f,
  ) {
    final $EntryPreferencesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.entryPreferences,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $EntryPreferencesAnnotationComposer(
            $db: $db,
            $table: $db.entryPreferences,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> accountTrainingPreferencesRefs<T extends Object>(
    Expression<T> Function($AccountTrainingPreferencesAnnotationComposer a) f,
  ) {
    final $AccountTrainingPreferencesAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.ownerId,
          referencedTable: $db.accountTrainingPreferences,
          getReferencedColumn: (t) => t.ownerId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $AccountTrainingPreferencesAnnotationComposer(
                $db: $db,
                $table: $db.accountTrainingPreferences,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $LocalIdentityTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          LocalIdentity,
          LocalIdentityData,
          $LocalIdentityFilterComposer,
          $LocalIdentityOrderingComposer,
          $LocalIdentityAnnotationComposer,
          $LocalIdentityCreateCompanionBuilder,
          $LocalIdentityUpdateCompanionBuilder,
          (LocalIdentityData, $LocalIdentityReferences),
          LocalIdentityData,
          PrefetchHooks Function({
            bool routinesRefs,
            bool customExerciseDefinitionsRefs,
            bool entryPreferencesRefs,
            bool accountTrainingPreferencesRefs,
          })
        > {
  $LocalIdentityTableManager(_$TrainingDatabase db, LocalIdentity table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalIdentityFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalIdentityOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalIdentityAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> singleton = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> installationId = const Value.absent(),
                Value<int> locked = const Value.absent(),
                Value<String?> cursor = const Value.absent(),
              }) => LocalIdentityCompanion(
                singleton: singleton,
                ownerId: ownerId,
                installationId: installationId,
                locked: locked,
                cursor: cursor,
              ),
          createCompanionCallback:
              ({
                Value<int> singleton = const Value.absent(),
                required String ownerId,
                required String installationId,
                Value<int> locked = const Value.absent(),
                Value<String?> cursor = const Value.absent(),
              }) => LocalIdentityCompanion.insert(
                singleton: singleton,
                ownerId: ownerId,
                installationId: installationId,
                locked: locked,
                cursor: cursor,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalIdentity, LocalIdentityData>(table),
                  $LocalIdentityReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                routinesRefs = false,
                customExerciseDefinitionsRefs = false,
                entryPreferencesRefs = false,
                accountTrainingPreferencesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (routinesRefs) db.routines,
                    if (customExerciseDefinitionsRefs)
                      db.customExerciseDefinitions,
                    if (entryPreferencesRefs) db.entryPreferences,
                    if (accountTrainingPreferencesRefs)
                      db.accountTrainingPreferences,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (routinesRefs)
                        await $_getPrefetchedData<
                          LocalIdentityData,
                          LocalIdentity,
                          Routine
                        >(
                          currentTable: table,
                          referencedTable: $LocalIdentityReferences
                              ._routinesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalIdentityReferences(
                                db,
                                table,
                                p0,
                              ).routinesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.ownerId == item.ownerId,
                              ),
                          typedResults: items,
                        ),
                      if (customExerciseDefinitionsRefs)
                        await $_getPrefetchedData<
                          LocalIdentityData,
                          LocalIdentity,
                          CustomExerciseDefinition
                        >(
                          currentTable: table,
                          referencedTable: $LocalIdentityReferences
                              ._customExerciseDefinitionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalIdentityReferences(
                                db,
                                table,
                                p0,
                              ).customExerciseDefinitionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.ownerId == item.ownerId,
                              ),
                          typedResults: items,
                        ),
                      if (entryPreferencesRefs)
                        await $_getPrefetchedData<
                          LocalIdentityData,
                          LocalIdentity,
                          EntryPreference
                        >(
                          currentTable: table,
                          referencedTable: $LocalIdentityReferences
                              ._entryPreferencesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalIdentityReferences(
                                db,
                                table,
                                p0,
                              ).entryPreferencesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.ownerId == item.ownerId,
                              ),
                          typedResults: items,
                        ),
                      if (accountTrainingPreferencesRefs)
                        await $_getPrefetchedData<
                          LocalIdentityData,
                          LocalIdentity,
                          AccountTrainingPreference
                        >(
                          currentTable: table,
                          referencedTable: $LocalIdentityReferences
                              ._accountTrainingPreferencesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalIdentityReferences(
                                db,
                                table,
                                p0,
                              ).accountTrainingPreferencesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.ownerId == item.ownerId,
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

typedef $LocalIdentityProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      LocalIdentity,
      LocalIdentityData,
      $LocalIdentityFilterComposer,
      $LocalIdentityOrderingComposer,
      $LocalIdentityAnnotationComposer,
      $LocalIdentityCreateCompanionBuilder,
      $LocalIdentityUpdateCompanionBuilder,
      (LocalIdentityData, $LocalIdentityReferences),
      LocalIdentityData,
      PrefetchHooks Function({
        bool routinesRefs,
        bool customExerciseDefinitionsRefs,
        bool entryPreferencesRefs,
        bool accountTrainingPreferencesRefs,
      })
    >;
typedef $SessionsCreateCompanionBuilder = SessionsCompanion Function({
  required String id,
  required String metadata,
  required int localSeq,
  Value<int> hasConflict,
  Value<int?> branchBase,
  Value<int> rowid,
});
typedef $SessionsUpdateCompanionBuilder = SessionsCompanion Function({
  Value<String> id,
  Value<String> metadata,
  Value<int> localSeq,
  Value<int> hasConflict,
  Value<int?> branchBase,
  Value<int> rowid,
});

final class $SessionsReferences
    extends BaseReferences<_$TrainingDatabase, Sessions, Session> {
  $SessionsReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<WorkoutNotes, List<WorkoutNote>>
  _workoutNotesRefsTable(_$TrainingDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.workoutNotes,
        aliasName: 'sessions__id__workout_notes__session_id',
      );

  $WorkoutNotesProcessedTableManager get workoutNotesRefs {
    final manager = $WorkoutNotesTableManager(
      $_db,
      $_db.workoutNotes,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_workoutNotesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<WorkoutNoteSync, List<WorkoutNoteSyncData>>
  _workoutNoteSyncRefsTable(_$TrainingDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.workoutNoteSync,
        aliasName: 'sessions__id__workout_note_sync__session_id',
      );

  $WorkoutNoteSyncProcessedTableManager get workoutNoteSyncRefs {
    final manager = $WorkoutNoteSyncTableManager(
      $_db,
      $_db.workoutNoteSync,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _workoutNoteSyncRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<Exercises, List<Exercise>> _exercisesRefsTable(
    _$TrainingDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.exercises,
    aliasName: 'sessions__id__exercises__session_id',
  );

  $ExercisesProcessedTableManager get exercisesRefs {
    final manager = $ExercisesTableManager(
      $_db,
      $_db.exercises,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_exercisesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<LocalObservations, List<LocalObservation>>
  _localObservationsRefsTable(_$TrainingDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localObservations,
        aliasName: 'sessions__id__local_observations__session_id',
      );

  $LocalObservationsProcessedTableManager get localObservationsRefs {
    final manager = $LocalObservationsTableManager(
      $_db,
      $_db.localObservations,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _localObservationsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<RestTimers, List<RestTimer>> _restTimersRefsTable(
    _$TrainingDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.restTimers,
    aliasName: 'sessions__id__rest_timers__session_id',
  );

  $RestTimersProcessedTableManager get restTimersRefs {
    final manager = $RestTimersTableManager(
      $_db,
      $_db.restTimers,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_restTimersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<WorkoutResolutions, List<WorkoutResolution>>
  _workoutResolutionsRefsTable(_$TrainingDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.workoutResolutions,
        aliasName: 'sessions__id__workout_resolutions__session_id',
      );

  $WorkoutResolutionsProcessedTableManager get workoutResolutionsRefs {
    final manager = $WorkoutResolutionsTableManager(
      $_db,
      $_db.workoutResolutions,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _workoutResolutionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $SessionsFilterComposer extends Composer<_$TrainingDatabase, Sessions> {
  $SessionsFilterComposer({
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

  ColumnFilters<String> get metadata => $composableBuilder(
    column: $table.metadata,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localSeq => $composableBuilder(
    column: $table.localSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hasConflict => $composableBuilder(
    column: $table.hasConflict,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get branchBase => $composableBuilder(
    column: $table.branchBase,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> workoutNotesRefs(
    Expression<bool> Function($WorkoutNotesFilterComposer f) f,
  ) {
    final $WorkoutNotesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutNotes,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutNotesFilterComposer(
            $db: $db,
            $table: $db.workoutNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> workoutNoteSyncRefs(
    Expression<bool> Function($WorkoutNoteSyncFilterComposer f) f,
  ) {
    final $WorkoutNoteSyncFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutNoteSync,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutNoteSyncFilterComposer(
            $db: $db,
            $table: $db.workoutNoteSync,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> exercisesRefs(
    Expression<bool> Function($ExercisesFilterComposer f) f,
  ) {
    final $ExercisesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.exercises,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ExercisesFilterComposer(
            $db: $db,
            $table: $db.exercises,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> localObservationsRefs(
    Expression<bool> Function($LocalObservationsFilterComposer f) f,
  ) {
    final $LocalObservationsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localObservations,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalObservationsFilterComposer(
            $db: $db,
            $table: $db.localObservations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> restTimersRefs(
    Expression<bool> Function($RestTimersFilterComposer f) f,
  ) {
    final $RestTimersFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.restTimers,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $RestTimersFilterComposer(
            $db: $db,
            $table: $db.restTimers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> workoutResolutionsRefs(
    Expression<bool> Function($WorkoutResolutionsFilterComposer f) f,
  ) {
    final $WorkoutResolutionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutResolutions,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutResolutionsFilterComposer(
            $db: $db,
            $table: $db.workoutResolutions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $SessionsOrderingComposer extends Composer<_$TrainingDatabase, Sessions> {
  $SessionsOrderingComposer({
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

  ColumnOrderings<String> get metadata => $composableBuilder(
    column: $table.metadata,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localSeq => $composableBuilder(
    column: $table.localSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hasConflict => $composableBuilder(
    column: $table.hasConflict,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get branchBase => $composableBuilder(
    column: $table.branchBase,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SessionsAnnotationComposer
    extends Composer<_$TrainingDatabase, Sessions> {
  $SessionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get metadata =>
      $composableBuilder(column: $table.metadata, builder: (column) => column);

  GeneratedColumn<int> get localSeq =>
      $composableBuilder(column: $table.localSeq, builder: (column) => column);

  GeneratedColumn<int> get hasConflict => $composableBuilder(
    column: $table.hasConflict,
    builder: (column) => column,
  );

  GeneratedColumn<int> get branchBase => $composableBuilder(
    column: $table.branchBase,
    builder: (column) => column,
  );

  Expression<T> workoutNotesRefs<T extends Object>(
    Expression<T> Function($WorkoutNotesAnnotationComposer a) f,
  ) {
    final $WorkoutNotesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutNotes,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutNotesAnnotationComposer(
            $db: $db,
            $table: $db.workoutNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> workoutNoteSyncRefs<T extends Object>(
    Expression<T> Function($WorkoutNoteSyncAnnotationComposer a) f,
  ) {
    final $WorkoutNoteSyncAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutNoteSync,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutNoteSyncAnnotationComposer(
            $db: $db,
            $table: $db.workoutNoteSync,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> exercisesRefs<T extends Object>(
    Expression<T> Function($ExercisesAnnotationComposer a) f,
  ) {
    final $ExercisesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.exercises,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ExercisesAnnotationComposer(
            $db: $db,
            $table: $db.exercises,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> localObservationsRefs<T extends Object>(
    Expression<T> Function($LocalObservationsAnnotationComposer a) f,
  ) {
    final $LocalObservationsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localObservations,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalObservationsAnnotationComposer(
            $db: $db,
            $table: $db.localObservations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> restTimersRefs<T extends Object>(
    Expression<T> Function($RestTimersAnnotationComposer a) f,
  ) {
    final $RestTimersAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.restTimers,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $RestTimersAnnotationComposer(
            $db: $db,
            $table: $db.restTimers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> workoutResolutionsRefs<T extends Object>(
    Expression<T> Function($WorkoutResolutionsAnnotationComposer a) f,
  ) {
    final $WorkoutResolutionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutResolutions,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutResolutionsAnnotationComposer(
            $db: $db,
            $table: $db.workoutResolutions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $SessionsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          Sessions,
          Session,
          $SessionsFilterComposer,
          $SessionsOrderingComposer,
          $SessionsAnnotationComposer,
          $SessionsCreateCompanionBuilder,
          $SessionsUpdateCompanionBuilder,
          (Session, $SessionsReferences),
          Session,
          PrefetchHooks Function({
            bool workoutNotesRefs,
            bool workoutNoteSyncRefs,
            bool exercisesRefs,
            bool localObservationsRefs,
            bool restTimersRefs,
            bool workoutResolutionsRefs,
          })
        > {
  $SessionsTableManager(_$TrainingDatabase db, Sessions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SessionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SessionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SessionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> metadata = const Value.absent(),
                Value<int> localSeq = const Value.absent(),
                Value<int> hasConflict = const Value.absent(),
                Value<int?> branchBase = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion(
                id: id,
                metadata: metadata,
                localSeq: localSeq,
                hasConflict: hasConflict,
                branchBase: branchBase,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String metadata,
                required int localSeq,
                Value<int> hasConflict = const Value.absent(),
                Value<int?> branchBase = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                metadata: metadata,
                localSeq: localSeq,
                hasConflict: hasConflict,
                branchBase: branchBase,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Sessions, Session>(table),
                  $SessionsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                workoutNotesRefs = false,
                workoutNoteSyncRefs = false,
                exercisesRefs = false,
                localObservationsRefs = false,
                restTimersRefs = false,
                workoutResolutionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (workoutNotesRefs) db.workoutNotes,
                    if (workoutNoteSyncRefs) db.workoutNoteSync,
                    if (exercisesRefs) db.exercises,
                    if (localObservationsRefs) db.localObservations,
                    if (restTimersRefs) db.restTimers,
                    if (workoutResolutionsRefs) db.workoutResolutions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (workoutNotesRefs)
                        await $_getPrefetchedData<
                          Session,
                          Sessions,
                          WorkoutNote
                        >(
                          currentTable: table,
                          referencedTable: $SessionsReferences
                              ._workoutNotesRefsTable(db),
                          managerFromTypedResult: (p0) => $SessionsReferences(
                            db,
                            table,
                            p0,
                          ).workoutNotesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (workoutNoteSyncRefs)
                        await $_getPrefetchedData<
                          Session,
                          Sessions,
                          WorkoutNoteSyncData
                        >(
                          currentTable: table,
                          referencedTable: $SessionsReferences
                              ._workoutNoteSyncRefsTable(db),
                          managerFromTypedResult: (p0) => $SessionsReferences(
                            db,
                            table,
                            p0,
                          ).workoutNoteSyncRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (exercisesRefs)
                        await $_getPrefetchedData<Session, Sessions, Exercise>(
                          currentTable: table,
                          referencedTable: $SessionsReferences
                              ._exercisesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $SessionsReferences(db, table, p0).exercisesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (localObservationsRefs)
                        await $_getPrefetchedData<
                          Session,
                          Sessions,
                          LocalObservation
                        >(
                          currentTable: table,
                          referencedTable: $SessionsReferences
                              ._localObservationsRefsTable(db),
                          managerFromTypedResult: (p0) => $SessionsReferences(
                            db,
                            table,
                            p0,
                          ).localObservationsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (restTimersRefs)
                        await $_getPrefetchedData<Session, Sessions, RestTimer>(
                          currentTable: table,
                          referencedTable: $SessionsReferences
                              ._restTimersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $SessionsReferences(db, table, p0).restTimersRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (workoutResolutionsRefs)
                        await $_getPrefetchedData<
                          Session,
                          Sessions,
                          WorkoutResolution
                        >(
                          currentTable: table,
                          referencedTable: $SessionsReferences
                              ._workoutResolutionsRefsTable(db),
                          managerFromTypedResult: (p0) => $SessionsReferences(
                            db,
                            table,
                            p0,
                          ).workoutResolutionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionId == item.id,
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

typedef $SessionsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      Sessions,
      Session,
      $SessionsFilterComposer,
      $SessionsOrderingComposer,
      $SessionsAnnotationComposer,
      $SessionsCreateCompanionBuilder,
      $SessionsUpdateCompanionBuilder,
      (Session, $SessionsReferences),
      Session,
      PrefetchHooks Function({
        bool workoutNotesRefs,
        bool workoutNoteSyncRefs,
        bool exercisesRefs,
        bool localObservationsRefs,
        bool restTimersRefs,
        bool workoutResolutionsRefs,
      })
    >;
typedef $WorkoutNotesCreateCompanionBuilder = WorkoutNotesCompanion Function({
  required String sessionId,
  required int revision,
  Value<String?> body,
  Value<int> rowid,
});
typedef $WorkoutNotesUpdateCompanionBuilder = WorkoutNotesCompanion Function({
  Value<String> sessionId,
  Value<int> revision,
  Value<String?> body,
  Value<int> rowid,
});

final class $WorkoutNotesReferences
    extends BaseReferences<_$TrainingDatabase, WorkoutNotes, WorkoutNote> {
  $WorkoutNotesReferences(super.$_db, super.$_table, super.$_typedResult);

  static Sessions _sessionIdTable(_$TrainingDatabase db) =>
      db.sessions.createAlias('workout_notes__session_id__sessions__id');

  $SessionsProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $SessionsTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $WorkoutNotesFilterComposer
    extends Composer<_$TrainingDatabase, WorkoutNotes> {
  $WorkoutNotesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  $SessionsFilterComposer get sessionId {
    final $SessionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutNotesOrderingComposer
    extends Composer<_$TrainingDatabase, WorkoutNotes> {
  $WorkoutNotesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  $SessionsOrderingComposer get sessionId {
    final $SessionsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutNotesAnnotationComposer
    extends Composer<_$TrainingDatabase, WorkoutNotes> {
  $WorkoutNotesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  $SessionsAnnotationComposer get sessionId {
    final $SessionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutNotesTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          WorkoutNotes,
          WorkoutNote,
          $WorkoutNotesFilterComposer,
          $WorkoutNotesOrderingComposer,
          $WorkoutNotesAnnotationComposer,
          $WorkoutNotesCreateCompanionBuilder,
          $WorkoutNotesUpdateCompanionBuilder,
          (WorkoutNote, $WorkoutNotesReferences),
          WorkoutNote,
          PrefetchHooks Function({bool sessionId})
        > {
  $WorkoutNotesTableManager(_$TrainingDatabase db, WorkoutNotes table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutNotesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutNotesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutNotesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String?> body = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutNotesCompanion(
                sessionId: sessionId,
                revision: revision,
                body: body,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required int revision,
                Value<String?> body = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutNotesCompanion.insert(
                sessionId: sessionId,
                revision: revision,
                body: body,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutNotes, WorkoutNote>(table),
                  $WorkoutNotesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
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
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $WorkoutNotesReferences
                            ._sessionIdTable(db),
                        referencedColumn: $WorkoutNotesReferences
                            ._sessionIdTable(db)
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

typedef $WorkoutNotesProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      WorkoutNotes,
      WorkoutNote,
      $WorkoutNotesFilterComposer,
      $WorkoutNotesOrderingComposer,
      $WorkoutNotesAnnotationComposer,
      $WorkoutNotesCreateCompanionBuilder,
      $WorkoutNotesUpdateCompanionBuilder,
      (WorkoutNote, $WorkoutNotesReferences),
      WorkoutNote,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $WorkoutNoteSyncCreateCompanionBuilder =
    WorkoutNoteSyncCompanion Function({
      required String sessionId,
      Value<int> enabled,
      Value<String?> cloud,
      Value<String?> pendingBody,
      Value<int?> pendingRevision,
      Value<int> conflicted,
      Value<int> rowid,
    });
typedef $WorkoutNoteSyncUpdateCompanionBuilder =
    WorkoutNoteSyncCompanion Function({
      Value<String> sessionId,
      Value<int> enabled,
      Value<String?> cloud,
      Value<String?> pendingBody,
      Value<int?> pendingRevision,
      Value<int> conflicted,
      Value<int> rowid,
    });

final class $WorkoutNoteSyncReferences
    extends
        BaseReferences<
          _$TrainingDatabase,
          WorkoutNoteSync,
          WorkoutNoteSyncData
        > {
  $WorkoutNoteSyncReferences(super.$_db, super.$_table, super.$_typedResult);

  static Sessions _sessionIdTable(_$TrainingDatabase db) =>
      db.sessions.createAlias('workout_note_sync__session_id__sessions__id');

  $SessionsProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $SessionsTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $WorkoutNoteSyncFilterComposer
    extends Composer<_$TrainingDatabase, WorkoutNoteSync> {
  $WorkoutNoteSyncFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cloud => $composableBuilder(
    column: $table.cloud,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pendingBody => $composableBuilder(
    column: $table.pendingBody,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pendingRevision => $composableBuilder(
    column: $table.pendingRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get conflicted => $composableBuilder(
    column: $table.conflicted,
    builder: (column) => ColumnFilters(column),
  );

  $SessionsFilterComposer get sessionId {
    final $SessionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutNoteSyncOrderingComposer
    extends Composer<_$TrainingDatabase, WorkoutNoteSync> {
  $WorkoutNoteSyncOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cloud => $composableBuilder(
    column: $table.cloud,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pendingBody => $composableBuilder(
    column: $table.pendingBody,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pendingRevision => $composableBuilder(
    column: $table.pendingRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get conflicted => $composableBuilder(
    column: $table.conflicted,
    builder: (column) => ColumnOrderings(column),
  );

  $SessionsOrderingComposer get sessionId {
    final $SessionsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutNoteSyncAnnotationComposer
    extends Composer<_$TrainingDatabase, WorkoutNoteSync> {
  $WorkoutNoteSyncAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<String> get cloud =>
      $composableBuilder(column: $table.cloud, builder: (column) => column);

  GeneratedColumn<String> get pendingBody => $composableBuilder(
    column: $table.pendingBody,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pendingRevision => $composableBuilder(
    column: $table.pendingRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get conflicted => $composableBuilder(
    column: $table.conflicted,
    builder: (column) => column,
  );

  $SessionsAnnotationComposer get sessionId {
    final $SessionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutNoteSyncTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          WorkoutNoteSync,
          WorkoutNoteSyncData,
          $WorkoutNoteSyncFilterComposer,
          $WorkoutNoteSyncOrderingComposer,
          $WorkoutNoteSyncAnnotationComposer,
          $WorkoutNoteSyncCreateCompanionBuilder,
          $WorkoutNoteSyncUpdateCompanionBuilder,
          (WorkoutNoteSyncData, $WorkoutNoteSyncReferences),
          WorkoutNoteSyncData,
          PrefetchHooks Function({bool sessionId})
        > {
  $WorkoutNoteSyncTableManager(_$TrainingDatabase db, WorkoutNoteSync table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutNoteSyncFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutNoteSyncOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutNoteSyncAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<int> enabled = const Value.absent(),
                Value<String?> cloud = const Value.absent(),
                Value<String?> pendingBody = const Value.absent(),
                Value<int?> pendingRevision = const Value.absent(),
                Value<int> conflicted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutNoteSyncCompanion(
                sessionId: sessionId,
                enabled: enabled,
                cloud: cloud,
                pendingBody: pendingBody,
                pendingRevision: pendingRevision,
                conflicted: conflicted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                Value<int> enabled = const Value.absent(),
                Value<String?> cloud = const Value.absent(),
                Value<String?> pendingBody = const Value.absent(),
                Value<int?> pendingRevision = const Value.absent(),
                Value<int> conflicted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutNoteSyncCompanion.insert(
                sessionId: sessionId,
                enabled: enabled,
                cloud: cloud,
                pendingBody: pendingBody,
                pendingRevision: pendingRevision,
                conflicted: conflicted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutNoteSync, WorkoutNoteSyncData>(table),
                  $WorkoutNoteSyncReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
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
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $WorkoutNoteSyncReferences
                            ._sessionIdTable(db),
                        referencedColumn: $WorkoutNoteSyncReferences
                            ._sessionIdTable(db)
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

typedef $WorkoutNoteSyncProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      WorkoutNoteSync,
      WorkoutNoteSyncData,
      $WorkoutNoteSyncFilterComposer,
      $WorkoutNoteSyncOrderingComposer,
      $WorkoutNoteSyncAnnotationComposer,
      $WorkoutNoteSyncCreateCompanionBuilder,
      $WorkoutNoteSyncUpdateCompanionBuilder,
      (WorkoutNoteSyncData, $WorkoutNoteSyncReferences),
      WorkoutNoteSyncData,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $ExercisesCreateCompanionBuilder = ExercisesCompanion Function({
  required String id,
  required String sessionId,
  required int ordinal,
  required String definition,
  Value<int> rowid,
});
typedef $ExercisesUpdateCompanionBuilder = ExercisesCompanion Function({
  Value<String> id,
  Value<String> sessionId,
  Value<int> ordinal,
  Value<String> definition,
  Value<int> rowid,
});

final class $ExercisesReferences
    extends BaseReferences<_$TrainingDatabase, Exercises, Exercise> {
  $ExercisesReferences(super.$_db, super.$_table, super.$_typedResult);

  static Sessions _sessionIdTable(_$TrainingDatabase db) =>
      db.sessions.createAlias('exercises__session_id__sessions__id');

  $SessionsProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $SessionsTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<WorkoutSets, List<WorkoutSet>>
  _workoutSetsRefsTable(_$TrainingDatabase db) => MultiTypedResultKey.fromTable(
    db.workoutSets,
    aliasName: 'exercises__id__workout_sets__exercise_id',
  );

  $WorkoutSetsProcessedTableManager get workoutSetsRefs {
    final manager = $WorkoutSetsTableManager(
      $_db,
      $_db.workoutSets,
    ).filter((f) => f.exerciseId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_workoutSetsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $ExercisesFilterComposer extends Composer<_$TrainingDatabase, Exercises> {
  $ExercisesFilterComposer({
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

  ColumnFilters<int> get ordinal => $composableBuilder(
    column: $table.ordinal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => ColumnFilters(column),
  );

  $SessionsFilterComposer get sessionId {
    final $SessionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> workoutSetsRefs(
    Expression<bool> Function($WorkoutSetsFilterComposer f) f,
  ) {
    final $WorkoutSetsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutSets,
      getReferencedColumn: (t) => t.exerciseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutSetsFilterComposer(
            $db: $db,
            $table: $db.workoutSets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $ExercisesOrderingComposer
    extends Composer<_$TrainingDatabase, Exercises> {
  $ExercisesOrderingComposer({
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

  ColumnOrderings<int> get ordinal => $composableBuilder(
    column: $table.ordinal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => ColumnOrderings(column),
  );

  $SessionsOrderingComposer get sessionId {
    final $SessionsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ExercisesAnnotationComposer
    extends Composer<_$TrainingDatabase, Exercises> {
  $ExercisesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get ordinal =>
      $composableBuilder(column: $table.ordinal, builder: (column) => column);

  GeneratedColumn<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => column,
  );

  $SessionsAnnotationComposer get sessionId {
    final $SessionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> workoutSetsRefs<T extends Object>(
    Expression<T> Function($WorkoutSetsAnnotationComposer a) f,
  ) {
    final $WorkoutSetsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutSets,
      getReferencedColumn: (t) => t.exerciseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutSetsAnnotationComposer(
            $db: $db,
            $table: $db.workoutSets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $ExercisesTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          Exercises,
          Exercise,
          $ExercisesFilterComposer,
          $ExercisesOrderingComposer,
          $ExercisesAnnotationComposer,
          $ExercisesCreateCompanionBuilder,
          $ExercisesUpdateCompanionBuilder,
          (Exercise, $ExercisesReferences),
          Exercise,
          PrefetchHooks Function({bool sessionId, bool workoutSetsRefs})
        > {
  $ExercisesTableManager(_$TrainingDatabase db, Exercises table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ExercisesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ExercisesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ExercisesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<int> ordinal = const Value.absent(),
                Value<String> definition = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExercisesCompanion(
                id: id,
                sessionId: sessionId,
                ordinal: ordinal,
                definition: definition,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required int ordinal,
                required String definition,
                Value<int> rowid = const Value.absent(),
              }) => ExercisesCompanion.insert(
                id: id,
                sessionId: sessionId,
                ordinal: ordinal,
                definition: definition,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Exercises, Exercise>(table),
                  $ExercisesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({sessionId = false, workoutSetsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (workoutSetsRefs) db.workoutSets,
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
                        if (sessionId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.sessionId,
                            referencedTable: $ExercisesReferences
                                ._sessionIdTable(db),
                            referencedColumn: $ExercisesReferences
                                ._sessionIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (workoutSetsRefs)
                        await $_getPrefetchedData<
                          Exercise,
                          Exercises,
                          WorkoutSet
                        >(
                          currentTable: table,
                          referencedTable: $ExercisesReferences
                              ._workoutSetsRefsTable(db),
                          managerFromTypedResult: (p0) => $ExercisesReferences(
                            db,
                            table,
                            p0,
                          ).workoutSetsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.exerciseId == item.id,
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

typedef $ExercisesProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      Exercises,
      Exercise,
      $ExercisesFilterComposer,
      $ExercisesOrderingComposer,
      $ExercisesAnnotationComposer,
      $ExercisesCreateCompanionBuilder,
      $ExercisesUpdateCompanionBuilder,
      (Exercise, $ExercisesReferences),
      Exercise,
      PrefetchHooks Function({bool sessionId, bool workoutSetsRefs})
    >;
typedef $WorkoutSetsCreateCompanionBuilder = WorkoutSetsCompanion Function({
  required String id,
  required String exerciseId,
  required int ordinal,
  required String prescription,
  Value<String?> observation,
  Value<int> rowid,
});
typedef $WorkoutSetsUpdateCompanionBuilder = WorkoutSetsCompanion Function({
  Value<String> id,
  Value<String> exerciseId,
  Value<int> ordinal,
  Value<String> prescription,
  Value<String?> observation,
  Value<int> rowid,
});

final class $WorkoutSetsReferences
    extends BaseReferences<_$TrainingDatabase, WorkoutSets, WorkoutSet> {
  $WorkoutSetsReferences(super.$_db, super.$_table, super.$_typedResult);

  static Exercises _exerciseIdTable(_$TrainingDatabase db) =>
      db.exercises.createAlias('workout_sets__exercise_id__exercises__id');

  $ExercisesProcessedTableManager get exerciseId {
    final $_column = $_itemColumn<String>('exercise_id')!;

    final manager = $ExercisesTableManager(
      $_db,
      $_db.exercises,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_exerciseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<Drafts, List<Draft>> _draftsRefsTable(
    _$TrainingDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.drafts,
    aliasName: 'workout_sets__id__drafts__set_id',
  );

  $DraftsProcessedTableManager get draftsRefs {
    final manager = $DraftsTableManager(
      $_db,
      $_db.drafts,
    ).filter((f) => f.setId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_draftsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $WorkoutSetsFilterComposer
    extends Composer<_$TrainingDatabase, WorkoutSets> {
  $WorkoutSetsFilterComposer({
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

  ColumnFilters<int> get ordinal => $composableBuilder(
    column: $table.ordinal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prescription => $composableBuilder(
    column: $table.prescription,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observation => $composableBuilder(
    column: $table.observation,
    builder: (column) => ColumnFilters(column),
  );

  $ExercisesFilterComposer get exerciseId {
    final $ExercisesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseId,
      referencedTable: $db.exercises,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ExercisesFilterComposer(
            $db: $db,
            $table: $db.exercises,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> draftsRefs(
    Expression<bool> Function($DraftsFilterComposer f) f,
  ) {
    final $DraftsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.drafts,
      getReferencedColumn: (t) => t.setId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $DraftsFilterComposer(
            $db: $db,
            $table: $db.drafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $WorkoutSetsOrderingComposer
    extends Composer<_$TrainingDatabase, WorkoutSets> {
  $WorkoutSetsOrderingComposer({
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

  ColumnOrderings<int> get ordinal => $composableBuilder(
    column: $table.ordinal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prescription => $composableBuilder(
    column: $table.prescription,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observation => $composableBuilder(
    column: $table.observation,
    builder: (column) => ColumnOrderings(column),
  );

  $ExercisesOrderingComposer get exerciseId {
    final $ExercisesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseId,
      referencedTable: $db.exercises,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ExercisesOrderingComposer(
            $db: $db,
            $table: $db.exercises,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutSetsAnnotationComposer
    extends Composer<_$TrainingDatabase, WorkoutSets> {
  $WorkoutSetsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get ordinal =>
      $composableBuilder(column: $table.ordinal, builder: (column) => column);

  GeneratedColumn<String> get prescription => $composableBuilder(
    column: $table.prescription,
    builder: (column) => column,
  );

  GeneratedColumn<String> get observation => $composableBuilder(
    column: $table.observation,
    builder: (column) => column,
  );

  $ExercisesAnnotationComposer get exerciseId {
    final $ExercisesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseId,
      referencedTable: $db.exercises,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ExercisesAnnotationComposer(
            $db: $db,
            $table: $db.exercises,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> draftsRefs<T extends Object>(
    Expression<T> Function($DraftsAnnotationComposer a) f,
  ) {
    final $DraftsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.drafts,
      getReferencedColumn: (t) => t.setId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $DraftsAnnotationComposer(
            $db: $db,
            $table: $db.drafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $WorkoutSetsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          WorkoutSets,
          WorkoutSet,
          $WorkoutSetsFilterComposer,
          $WorkoutSetsOrderingComposer,
          $WorkoutSetsAnnotationComposer,
          $WorkoutSetsCreateCompanionBuilder,
          $WorkoutSetsUpdateCompanionBuilder,
          (WorkoutSet, $WorkoutSetsReferences),
          WorkoutSet,
          PrefetchHooks Function({bool exerciseId, bool draftsRefs})
        > {
  $WorkoutSetsTableManager(_$TrainingDatabase db, WorkoutSets table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutSetsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutSetsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutSetsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> exerciseId = const Value.absent(),
                Value<int> ordinal = const Value.absent(),
                Value<String> prescription = const Value.absent(),
                Value<String?> observation = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSetsCompanion(
                id: id,
                exerciseId: exerciseId,
                ordinal: ordinal,
                prescription: prescription,
                observation: observation,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String exerciseId,
                required int ordinal,
                required String prescription,
                Value<String?> observation = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSetsCompanion.insert(
                id: id,
                exerciseId: exerciseId,
                ordinal: ordinal,
                prescription: prescription,
                observation: observation,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutSets, WorkoutSet>(table),
                  $WorkoutSetsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({exerciseId = false, draftsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (draftsRefs) db.drafts],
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
                    if (exerciseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.exerciseId,
                        referencedTable: $WorkoutSetsReferences
                            ._exerciseIdTable(db),
                        referencedColumn: $WorkoutSetsReferences
                            ._exerciseIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (draftsRefs)
                    await $_getPrefetchedData<WorkoutSet, WorkoutSets, Draft>(
                      currentTable: table,
                      referencedTable: $WorkoutSetsReferences._draftsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $WorkoutSetsReferences(db, table, p0).draftsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.setId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $WorkoutSetsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      WorkoutSets,
      WorkoutSet,
      $WorkoutSetsFilterComposer,
      $WorkoutSetsOrderingComposer,
      $WorkoutSetsAnnotationComposer,
      $WorkoutSetsCreateCompanionBuilder,
      $WorkoutSetsUpdateCompanionBuilder,
      (WorkoutSet, $WorkoutSetsReferences),
      WorkoutSet,
      PrefetchHooks Function({bool exerciseId, bool draftsRefs})
    >;
typedef $LocalObservationsCreateCompanionBuilder =
    LocalObservationsCompanion Function({
      required String sessionId,
      required int localSeq,
      required String setId,
      required String payload,
      Value<int> rowid,
    });
typedef $LocalObservationsUpdateCompanionBuilder =
    LocalObservationsCompanion Function({
      Value<String> sessionId,
      Value<int> localSeq,
      Value<String> setId,
      Value<String> payload,
      Value<int> rowid,
    });

final class $LocalObservationsReferences
    extends
        BaseReferences<
          _$TrainingDatabase,
          LocalObservations,
          LocalObservation
        > {
  $LocalObservationsReferences(super.$_db, super.$_table, super.$_typedResult);

  static Sessions _sessionIdTable(_$TrainingDatabase db) =>
      db.sessions.createAlias('local_observations__session_id__sessions__id');

  $SessionsProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $SessionsTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $LocalObservationsFilterComposer
    extends Composer<_$TrainingDatabase, LocalObservations> {
  $LocalObservationsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get localSeq => $composableBuilder(
    column: $table.localSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get setId => $composableBuilder(
    column: $table.setId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  $SessionsFilterComposer get sessionId {
    final $SessionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalObservationsOrderingComposer
    extends Composer<_$TrainingDatabase, LocalObservations> {
  $LocalObservationsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get localSeq => $composableBuilder(
    column: $table.localSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get setId => $composableBuilder(
    column: $table.setId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  $SessionsOrderingComposer get sessionId {
    final $SessionsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalObservationsAnnotationComposer
    extends Composer<_$TrainingDatabase, LocalObservations> {
  $LocalObservationsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get localSeq =>
      $composableBuilder(column: $table.localSeq, builder: (column) => column);

  GeneratedColumn<String> get setId =>
      $composableBuilder(column: $table.setId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  $SessionsAnnotationComposer get sessionId {
    final $SessionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalObservationsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          LocalObservations,
          LocalObservation,
          $LocalObservationsFilterComposer,
          $LocalObservationsOrderingComposer,
          $LocalObservationsAnnotationComposer,
          $LocalObservationsCreateCompanionBuilder,
          $LocalObservationsUpdateCompanionBuilder,
          (LocalObservation, $LocalObservationsReferences),
          LocalObservation,
          PrefetchHooks Function({bool sessionId})
        > {
  $LocalObservationsTableManager(_$TrainingDatabase db, LocalObservations table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalObservationsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalObservationsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalObservationsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<int> localSeq = const Value.absent(),
                Value<String> setId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalObservationsCompanion(
                sessionId: sessionId,
                localSeq: localSeq,
                setId: setId,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required int localSeq,
                required String setId,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => LocalObservationsCompanion.insert(
                sessionId: sessionId,
                localSeq: localSeq,
                setId: setId,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalObservations, LocalObservation>(table),
                  $LocalObservationsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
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
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $LocalObservationsReferences
                            ._sessionIdTable(db),
                        referencedColumn: $LocalObservationsReferences
                            ._sessionIdTable(db)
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

typedef $LocalObservationsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      LocalObservations,
      LocalObservation,
      $LocalObservationsFilterComposer,
      $LocalObservationsOrderingComposer,
      $LocalObservationsAnnotationComposer,
      $LocalObservationsCreateCompanionBuilder,
      $LocalObservationsUpdateCompanionBuilder,
      (LocalObservation, $LocalObservationsReferences),
      LocalObservation,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $OutboxCreateCompanionBuilder = OutboxCompanion Function({
  required String mutationId,
  required String sessionId,
  required int localSeq,
  Value<String?> predecessorId,
  required int originBase,
  required String operation,
  Value<String?> frozenBody,
  Value<int?> acceptedRevision,
  required String state,
  Value<int> attemptCount,
  Value<String?> lastError,
  Value<String?> requestDigest,
  Value<int> wireVersion,
  Value<String?> originContext,
  Value<String?> acceptedContext,
  Value<int> rowid,
});
typedef $OutboxUpdateCompanionBuilder = OutboxCompanion Function({
  Value<String> mutationId,
  Value<String> sessionId,
  Value<int> localSeq,
  Value<String?> predecessorId,
  Value<int> originBase,
  Value<String> operation,
  Value<String?> frozenBody,
  Value<int?> acceptedRevision,
  Value<String> state,
  Value<int> attemptCount,
  Value<String?> lastError,
  Value<String?> requestDigest,
  Value<int> wireVersion,
  Value<String?> originContext,
  Value<String?> acceptedContext,
  Value<int> rowid,
});

class $OutboxFilterComposer extends Composer<_$TrainingDatabase, Outbox> {
  $OutboxFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localSeq => $composableBuilder(
    column: $table.localSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get predecessorId => $composableBuilder(
    column: $table.predecessorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get originBase => $composableBuilder(
    column: $table.originBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frozenBody => $composableBuilder(
    column: $table.frozenBody,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get acceptedRevision => $composableBuilder(
    column: $table.acceptedRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestDigest => $composableBuilder(
    column: $table.requestDigest,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wireVersion => $composableBuilder(
    column: $table.wireVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originContext => $composableBuilder(
    column: $table.originContext,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acceptedContext => $composableBuilder(
    column: $table.acceptedContext,
    builder: (column) => ColumnFilters(column),
  );
}

class $OutboxOrderingComposer extends Composer<_$TrainingDatabase, Outbox> {
  $OutboxOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localSeq => $composableBuilder(
    column: $table.localSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get predecessorId => $composableBuilder(
    column: $table.predecessorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get originBase => $composableBuilder(
    column: $table.originBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frozenBody => $composableBuilder(
    column: $table.frozenBody,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get acceptedRevision => $composableBuilder(
    column: $table.acceptedRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestDigest => $composableBuilder(
    column: $table.requestDigest,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wireVersion => $composableBuilder(
    column: $table.wireVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originContext => $composableBuilder(
    column: $table.originContext,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acceptedContext => $composableBuilder(
    column: $table.acceptedContext,
    builder: (column) => ColumnOrderings(column),
  );
}

class $OutboxAnnotationComposer extends Composer<_$TrainingDatabase, Outbox> {
  $OutboxAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<int> get localSeq =>
      $composableBuilder(column: $table.localSeq, builder: (column) => column);

  GeneratedColumn<String> get predecessorId => $composableBuilder(
    column: $table.predecessorId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get originBase => $composableBuilder(
    column: $table.originBase,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get frozenBody => $composableBuilder(
    column: $table.frozenBody,
    builder: (column) => column,
  );

  GeneratedColumn<int> get acceptedRevision => $composableBuilder(
    column: $table.acceptedRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get requestDigest => $composableBuilder(
    column: $table.requestDigest,
    builder: (column) => column,
  );

  GeneratedColumn<int> get wireVersion => $composableBuilder(
    column: $table.wireVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get originContext => $composableBuilder(
    column: $table.originContext,
    builder: (column) => column,
  );

  GeneratedColumn<String> get acceptedContext => $composableBuilder(
    column: $table.acceptedContext,
    builder: (column) => column,
  );
}

class $OutboxTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          Outbox,
          OutboxData,
          $OutboxFilterComposer,
          $OutboxOrderingComposer,
          $OutboxAnnotationComposer,
          $OutboxCreateCompanionBuilder,
          $OutboxUpdateCompanionBuilder,
          (OutboxData, BaseReferences<_$TrainingDatabase, Outbox, OutboxData>),
          OutboxData,
          PrefetchHooks Function()
        > {
  $OutboxTableManager(_$TrainingDatabase db, Outbox table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $OutboxFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $OutboxOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $OutboxAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mutationId = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<int> localSeq = const Value.absent(),
                Value<String?> predecessorId = const Value.absent(),
                Value<int> originBase = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<String?> frozenBody = const Value.absent(),
                Value<int?> acceptedRevision = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> requestDigest = const Value.absent(),
                Value<int> wireVersion = const Value.absent(),
                Value<String?> originContext = const Value.absent(),
                Value<String?> acceptedContext = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion(
                mutationId: mutationId,
                sessionId: sessionId,
                localSeq: localSeq,
                predecessorId: predecessorId,
                originBase: originBase,
                operation: operation,
                frozenBody: frozenBody,
                acceptedRevision: acceptedRevision,
                state: state,
                attemptCount: attemptCount,
                lastError: lastError,
                requestDigest: requestDigest,
                wireVersion: wireVersion,
                originContext: originContext,
                acceptedContext: acceptedContext,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mutationId,
                required String sessionId,
                required int localSeq,
                Value<String?> predecessorId = const Value.absent(),
                required int originBase,
                required String operation,
                Value<String?> frozenBody = const Value.absent(),
                Value<int?> acceptedRevision = const Value.absent(),
                required String state,
                Value<int> attemptCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> requestDigest = const Value.absent(),
                Value<int> wireVersion = const Value.absent(),
                Value<String?> originContext = const Value.absent(),
                Value<String?> acceptedContext = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion.insert(
                mutationId: mutationId,
                sessionId: sessionId,
                localSeq: localSeq,
                predecessorId: predecessorId,
                originBase: originBase,
                operation: operation,
                frozenBody: frozenBody,
                acceptedRevision: acceptedRevision,
                state: state,
                attemptCount: attemptCount,
                lastError: lastError,
                requestDigest: requestDigest,
                wireVersion: wireVersion,
                originContext: originContext,
                acceptedContext: acceptedContext,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Outbox, OutboxData>(table),
                  BaseReferences<_$TrainingDatabase, Outbox, OutboxData>(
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

typedef $OutboxProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      Outbox,
      OutboxData,
      $OutboxFilterComposer,
      $OutboxOrderingComposer,
      $OutboxAnnotationComposer,
      $OutboxCreateCompanionBuilder,
      $OutboxUpdateCompanionBuilder,
      (OutboxData, BaseReferences<_$TrainingDatabase, Outbox, OutboxData>),
      OutboxData,
      PrefetchHooks Function()
    >;
typedef $ShadowsCreateCompanionBuilder = ShadowsCompanion Function({
  required String sessionId,
  required int revision,
  Value<String?> projection,
  Value<String?> recoveryContext,
  Value<int> rowid,
});
typedef $ShadowsUpdateCompanionBuilder = ShadowsCompanion Function({
  Value<String> sessionId,
  Value<int> revision,
  Value<String?> projection,
  Value<String?> recoveryContext,
  Value<int> rowid,
});

class $ShadowsFilterComposer extends Composer<_$TrainingDatabase, Shadows> {
  $ShadowsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projection => $composableBuilder(
    column: $table.projection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recoveryContext => $composableBuilder(
    column: $table.recoveryContext,
    builder: (column) => ColumnFilters(column),
  );
}

class $ShadowsOrderingComposer extends Composer<_$TrainingDatabase, Shadows> {
  $ShadowsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projection => $composableBuilder(
    column: $table.projection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recoveryContext => $composableBuilder(
    column: $table.recoveryContext,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ShadowsAnnotationComposer extends Composer<_$TrainingDatabase, Shadows> {
  $ShadowsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get projection => $composableBuilder(
    column: $table.projection,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recoveryContext => $composableBuilder(
    column: $table.recoveryContext,
    builder: (column) => column,
  );
}

class $ShadowsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          Shadows,
          Shadow,
          $ShadowsFilterComposer,
          $ShadowsOrderingComposer,
          $ShadowsAnnotationComposer,
          $ShadowsCreateCompanionBuilder,
          $ShadowsUpdateCompanionBuilder,
          (Shadow, BaseReferences<_$TrainingDatabase, Shadows, Shadow>),
          Shadow,
          PrefetchHooks Function()
        > {
  $ShadowsTableManager(_$TrainingDatabase db, Shadows table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ShadowsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ShadowsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ShadowsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String?> projection = const Value.absent(),
                Value<String?> recoveryContext = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShadowsCompanion(
                sessionId: sessionId,
                revision: revision,
                projection: projection,
                recoveryContext: recoveryContext,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required int revision,
                Value<String?> projection = const Value.absent(),
                Value<String?> recoveryContext = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShadowsCompanion.insert(
                sessionId: sessionId,
                revision: revision,
                projection: projection,
                recoveryContext: recoveryContext,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Shadows, Shadow>(table),
                  BaseReferences<_$TrainingDatabase, Shadows, Shadow>(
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

typedef $ShadowsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      Shadows,
      Shadow,
      $ShadowsFilterComposer,
      $ShadowsOrderingComposer,
      $ShadowsAnnotationComposer,
      $ShadowsCreateCompanionBuilder,
      $ShadowsUpdateCompanionBuilder,
      (Shadow, BaseReferences<_$TrainingDatabase, Shadows, Shadow>),
      Shadow,
      PrefetchHooks Function()
    >;
typedef $DraftsCreateCompanionBuilder = DraftsCompanion Function({
  required String setId,
  required String valuesJson,
  Value<int> rowid,
});
typedef $DraftsUpdateCompanionBuilder = DraftsCompanion Function({
  Value<String> setId,
  Value<String> valuesJson,
  Value<int> rowid,
});

final class $DraftsReferences
    extends BaseReferences<_$TrainingDatabase, Drafts, Draft> {
  $DraftsReferences(super.$_db, super.$_table, super.$_typedResult);

  static WorkoutSets _setIdTable(_$TrainingDatabase db) =>
      db.workoutSets.createAlias('drafts__set_id__workout_sets__id');

  $WorkoutSetsProcessedTableManager get setId {
    final $_column = $_itemColumn<String>('set_id')!;

    final manager = $WorkoutSetsTableManager(
      $_db,
      $_db.workoutSets,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_setIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $DraftsFilterComposer extends Composer<_$TrainingDatabase, Drafts> {
  $DraftsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get valuesJson => $composableBuilder(
    column: $table.valuesJson,
    builder: (column) => ColumnFilters(column),
  );

  $WorkoutSetsFilterComposer get setId {
    final $WorkoutSetsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.setId,
      referencedTable: $db.workoutSets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutSetsFilterComposer(
            $db: $db,
            $table: $db.workoutSets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $DraftsOrderingComposer extends Composer<_$TrainingDatabase, Drafts> {
  $DraftsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get valuesJson => $composableBuilder(
    column: $table.valuesJson,
    builder: (column) => ColumnOrderings(column),
  );

  $WorkoutSetsOrderingComposer get setId {
    final $WorkoutSetsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.setId,
      referencedTable: $db.workoutSets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutSetsOrderingComposer(
            $db: $db,
            $table: $db.workoutSets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $DraftsAnnotationComposer extends Composer<_$TrainingDatabase, Drafts> {
  $DraftsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get valuesJson => $composableBuilder(
    column: $table.valuesJson,
    builder: (column) => column,
  );

  $WorkoutSetsAnnotationComposer get setId {
    final $WorkoutSetsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.setId,
      referencedTable: $db.workoutSets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutSetsAnnotationComposer(
            $db: $db,
            $table: $db.workoutSets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $DraftsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          Drafts,
          Draft,
          $DraftsFilterComposer,
          $DraftsOrderingComposer,
          $DraftsAnnotationComposer,
          $DraftsCreateCompanionBuilder,
          $DraftsUpdateCompanionBuilder,
          (Draft, $DraftsReferences),
          Draft,
          PrefetchHooks Function({bool setId})
        > {
  $DraftsTableManager(_$TrainingDatabase db, Drafts table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $DraftsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $DraftsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $DraftsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> setId = const Value.absent(),
                Value<String> valuesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftsCompanion(
                setId: setId,
                valuesJson: valuesJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String setId,
                required String valuesJson,
                Value<int> rowid = const Value.absent(),
              }) => DraftsCompanion.insert(
                setId: setId,
                valuesJson: valuesJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Drafts, Draft>(table),
                  $DraftsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({setId = false}) {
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
                    if (setId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.setId,
                        referencedTable: $DraftsReferences._setIdTable(db),
                        referencedColumn: $DraftsReferences._setIdTable(db).id,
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

typedef $DraftsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      Drafts,
      Draft,
      $DraftsFilterComposer,
      $DraftsOrderingComposer,
      $DraftsAnnotationComposer,
      $DraftsCreateCompanionBuilder,
      $DraftsUpdateCompanionBuilder,
      (Draft, $DraftsReferences),
      Draft,
      PrefetchHooks Function({bool setId})
    >;
typedef $RestTimersCreateCompanionBuilder = RestTimersCompanion Function({
  required String sessionId,
  required String anchor,
  required String deadline,
  Value<int?> monotonicUs,
  Value<String?> continuityId,
  Value<int> uncertain,
  Value<int> rowid,
});
typedef $RestTimersUpdateCompanionBuilder = RestTimersCompanion Function({
  Value<String> sessionId,
  Value<String> anchor,
  Value<String> deadline,
  Value<int?> monotonicUs,
  Value<String?> continuityId,
  Value<int> uncertain,
  Value<int> rowid,
});

final class $RestTimersReferences
    extends BaseReferences<_$TrainingDatabase, RestTimers, RestTimer> {
  $RestTimersReferences(super.$_db, super.$_table, super.$_typedResult);

  static Sessions _sessionIdTable(_$TrainingDatabase db) =>
      db.sessions.createAlias('rest_timers__session_id__sessions__id');

  $SessionsProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $SessionsTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $RestTimersFilterComposer
    extends Composer<_$TrainingDatabase, RestTimers> {
  $RestTimersFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get anchor => $composableBuilder(
    column: $table.anchor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monotonicUs => $composableBuilder(
    column: $table.monotonicUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get continuityId => $composableBuilder(
    column: $table.continuityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get uncertain => $composableBuilder(
    column: $table.uncertain,
    builder: (column) => ColumnFilters(column),
  );

  $SessionsFilterComposer get sessionId {
    final $SessionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $RestTimersOrderingComposer
    extends Composer<_$TrainingDatabase, RestTimers> {
  $RestTimersOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get anchor => $composableBuilder(
    column: $table.anchor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monotonicUs => $composableBuilder(
    column: $table.monotonicUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get continuityId => $composableBuilder(
    column: $table.continuityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get uncertain => $composableBuilder(
    column: $table.uncertain,
    builder: (column) => ColumnOrderings(column),
  );

  $SessionsOrderingComposer get sessionId {
    final $SessionsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $RestTimersAnnotationComposer
    extends Composer<_$TrainingDatabase, RestTimers> {
  $RestTimersAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get anchor =>
      $composableBuilder(column: $table.anchor, builder: (column) => column);

  GeneratedColumn<String> get deadline =>
      $composableBuilder(column: $table.deadline, builder: (column) => column);

  GeneratedColumn<int> get monotonicUs => $composableBuilder(
    column: $table.monotonicUs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get continuityId => $composableBuilder(
    column: $table.continuityId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get uncertain =>
      $composableBuilder(column: $table.uncertain, builder: (column) => column);

  $SessionsAnnotationComposer get sessionId {
    final $SessionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $RestTimersTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          RestTimers,
          RestTimer,
          $RestTimersFilterComposer,
          $RestTimersOrderingComposer,
          $RestTimersAnnotationComposer,
          $RestTimersCreateCompanionBuilder,
          $RestTimersUpdateCompanionBuilder,
          (RestTimer, $RestTimersReferences),
          RestTimer,
          PrefetchHooks Function({bool sessionId})
        > {
  $RestTimersTableManager(_$TrainingDatabase db, RestTimers table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $RestTimersFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $RestTimersOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $RestTimersAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<String> anchor = const Value.absent(),
                Value<String> deadline = const Value.absent(),
                Value<int?> monotonicUs = const Value.absent(),
                Value<String?> continuityId = const Value.absent(),
                Value<int> uncertain = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RestTimersCompanion(
                sessionId: sessionId,
                anchor: anchor,
                deadline: deadline,
                monotonicUs: monotonicUs,
                continuityId: continuityId,
                uncertain: uncertain,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required String anchor,
                required String deadline,
                Value<int?> monotonicUs = const Value.absent(),
                Value<String?> continuityId = const Value.absent(),
                Value<int> uncertain = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RestTimersCompanion.insert(
                sessionId: sessionId,
                anchor: anchor,
                deadline: deadline,
                monotonicUs: monotonicUs,
                continuityId: continuityId,
                uncertain: uncertain,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<RestTimers, RestTimer>(table),
                  $RestTimersReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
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
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $RestTimersReferences._sessionIdTable(
                          db,
                        ),
                        referencedColumn: $RestTimersReferences
                            ._sessionIdTable(db)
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

typedef $RestTimersProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      RestTimers,
      RestTimer,
      $RestTimersFilterComposer,
      $RestTimersOrderingComposer,
      $RestTimersAnnotationComposer,
      $RestTimersCreateCompanionBuilder,
      $RestTimersUpdateCompanionBuilder,
      (RestTimer, $RestTimersReferences),
      RestTimer,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $RetiredIdsCreateCompanionBuilder = RetiredIdsCompanion Function({
  required String id,
  Value<int> rowid,
});
typedef $RetiredIdsUpdateCompanionBuilder = RetiredIdsCompanion Function({
  Value<String> id,
  Value<int> rowid,
});

class $RetiredIdsFilterComposer
    extends Composer<_$TrainingDatabase, RetiredIds> {
  $RetiredIdsFilterComposer({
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
}

class $RetiredIdsOrderingComposer
    extends Composer<_$TrainingDatabase, RetiredIds> {
  $RetiredIdsOrderingComposer({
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
}

class $RetiredIdsAnnotationComposer
    extends Composer<_$TrainingDatabase, RetiredIds> {
  $RetiredIdsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);
}

class $RetiredIdsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          RetiredIds,
          RetiredId,
          $RetiredIdsFilterComposer,
          $RetiredIdsOrderingComposer,
          $RetiredIdsAnnotationComposer,
          $RetiredIdsCreateCompanionBuilder,
          $RetiredIdsUpdateCompanionBuilder,
          (
            RetiredId,
            BaseReferences<_$TrainingDatabase, RetiredIds, RetiredId>,
          ),
          RetiredId,
          PrefetchHooks Function()
        > {
  $RetiredIdsTableManager(_$TrainingDatabase db, RetiredIds table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $RetiredIdsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $RetiredIdsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $RetiredIdsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => RetiredIdsCompanion(id: id, rowid: rowid),
          createCompanionCallback: ({
            required String id,
            Value<int> rowid = const Value.absent(),
          }) => RetiredIdsCompanion.insert(id: id, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<RetiredIds, RetiredId>(table),
                  BaseReferences<_$TrainingDatabase, RetiredIds, RetiredId>(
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

typedef $RetiredIdsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      RetiredIds,
      RetiredId,
      $RetiredIdsFilterComposer,
      $RetiredIdsOrderingComposer,
      $RetiredIdsAnnotationComposer,
      $RetiredIdsCreateCompanionBuilder,
      $RetiredIdsUpdateCompanionBuilder,
      (RetiredId, BaseReferences<_$TrainingDatabase, RetiredIds, RetiredId>),
      RetiredId,
      PrefetchHooks Function()
    >;
typedef $SyncMetadataCreateCompanionBuilder = SyncMetadataCompanion Function({
  Value<int> singleton,
  Value<String?> generation,
  Value<int> position,
  Value<int> erasureEpoch,
  Value<int> remoteDisabled,
  Value<int> retryAttempt,
  Value<String?> nextAttempt,
  Value<String?> lastError,
});
typedef $SyncMetadataUpdateCompanionBuilder = SyncMetadataCompanion Function({
  Value<int> singleton,
  Value<String?> generation,
  Value<int> position,
  Value<int> erasureEpoch,
  Value<int> remoteDisabled,
  Value<int> retryAttempt,
  Value<String?> nextAttempt,
  Value<String?> lastError,
});

class $SyncMetadataFilterComposer
    extends Composer<_$TrainingDatabase, SyncMetadata> {
  $SyncMetadataFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get singleton => $composableBuilder(
    column: $table.singleton,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get erasureEpoch => $composableBuilder(
    column: $table.erasureEpoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remoteDisabled => $composableBuilder(
    column: $table.remoteDisabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryAttempt => $composableBuilder(
    column: $table.retryAttempt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nextAttempt => $composableBuilder(
    column: $table.nextAttempt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $SyncMetadataOrderingComposer
    extends Composer<_$TrainingDatabase, SyncMetadata> {
  $SyncMetadataOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get singleton => $composableBuilder(
    column: $table.singleton,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get erasureEpoch => $composableBuilder(
    column: $table.erasureEpoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remoteDisabled => $composableBuilder(
    column: $table.remoteDisabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryAttempt => $composableBuilder(
    column: $table.retryAttempt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nextAttempt => $composableBuilder(
    column: $table.nextAttempt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SyncMetadataAnnotationComposer
    extends Composer<_$TrainingDatabase, SyncMetadata> {
  $SyncMetadataAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get singleton =>
      $composableBuilder(column: $table.singleton, builder: (column) => column);

  GeneratedColumn<String> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get erasureEpoch => $composableBuilder(
    column: $table.erasureEpoch,
    builder: (column) => column,
  );

  GeneratedColumn<int> get remoteDisabled => $composableBuilder(
    column: $table.remoteDisabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retryAttempt => $composableBuilder(
    column: $table.retryAttempt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nextAttempt => $composableBuilder(
    column: $table.nextAttempt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $SyncMetadataTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          SyncMetadata,
          SyncMetadataData,
          $SyncMetadataFilterComposer,
          $SyncMetadataOrderingComposer,
          $SyncMetadataAnnotationComposer,
          $SyncMetadataCreateCompanionBuilder,
          $SyncMetadataUpdateCompanionBuilder,
          (
            SyncMetadataData,
            BaseReferences<_$TrainingDatabase, SyncMetadata, SyncMetadataData>,
          ),
          SyncMetadataData,
          PrefetchHooks Function()
        > {
  $SyncMetadataTableManager(_$TrainingDatabase db, SyncMetadata table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SyncMetadataFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SyncMetadataOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SyncMetadataAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> singleton = const Value.absent(),
                Value<String?> generation = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> erasureEpoch = const Value.absent(),
                Value<int> remoteDisabled = const Value.absent(),
                Value<int> retryAttempt = const Value.absent(),
                Value<String?> nextAttempt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => SyncMetadataCompanion(
                singleton: singleton,
                generation: generation,
                position: position,
                erasureEpoch: erasureEpoch,
                remoteDisabled: remoteDisabled,
                retryAttempt: retryAttempt,
                nextAttempt: nextAttempt,
                lastError: lastError,
              ),
          createCompanionCallback:
              ({
                Value<int> singleton = const Value.absent(),
                Value<String?> generation = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> erasureEpoch = const Value.absent(),
                Value<int> remoteDisabled = const Value.absent(),
                Value<int> retryAttempt = const Value.absent(),
                Value<String?> nextAttempt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => SyncMetadataCompanion.insert(
                singleton: singleton,
                generation: generation,
                position: position,
                erasureEpoch: erasureEpoch,
                remoteDisabled: remoteDisabled,
                retryAttempt: retryAttempt,
                nextAttempt: nextAttempt,
                lastError: lastError,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<SyncMetadata, SyncMetadataData>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    SyncMetadata,
                    SyncMetadataData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SyncMetadataProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      SyncMetadata,
      SyncMetadataData,
      $SyncMetadataFilterComposer,
      $SyncMetadataOrderingComposer,
      $SyncMetadataAnnotationComposer,
      $SyncMetadataCreateCompanionBuilder,
      $SyncMetadataUpdateCompanionBuilder,
      (
        SyncMetadataData,
        BaseReferences<_$TrainingDatabase, SyncMetadata, SyncMetadataData>,
      ),
      SyncMetadataData,
      PrefetchHooks Function()
    >;
typedef $BootstrapStageCreateCompanionBuilder =
    BootstrapStageCompanion Function({
      Value<int> singleton,
      required String manifest,
    });
typedef $BootstrapStageUpdateCompanionBuilder =
    BootstrapStageCompanion Function({
      Value<int> singleton,
      Value<String> manifest,
    });

class $BootstrapStageFilterComposer
    extends Composer<_$TrainingDatabase, BootstrapStage> {
  $BootstrapStageFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get singleton => $composableBuilder(
    column: $table.singleton,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get manifest => $composableBuilder(
    column: $table.manifest,
    builder: (column) => ColumnFilters(column),
  );
}

class $BootstrapStageOrderingComposer
    extends Composer<_$TrainingDatabase, BootstrapStage> {
  $BootstrapStageOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get singleton => $composableBuilder(
    column: $table.singleton,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get manifest => $composableBuilder(
    column: $table.manifest,
    builder: (column) => ColumnOrderings(column),
  );
}

class $BootstrapStageAnnotationComposer
    extends Composer<_$TrainingDatabase, BootstrapStage> {
  $BootstrapStageAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get singleton =>
      $composableBuilder(column: $table.singleton, builder: (column) => column);

  GeneratedColumn<String> get manifest =>
      $composableBuilder(column: $table.manifest, builder: (column) => column);
}

class $BootstrapStageTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          BootstrapStage,
          BootstrapStageData,
          $BootstrapStageFilterComposer,
          $BootstrapStageOrderingComposer,
          $BootstrapStageAnnotationComposer,
          $BootstrapStageCreateCompanionBuilder,
          $BootstrapStageUpdateCompanionBuilder,
          (
            BootstrapStageData,
            BaseReferences<
              _$TrainingDatabase,
              BootstrapStage,
              BootstrapStageData
            >,
          ),
          BootstrapStageData,
          PrefetchHooks Function()
        > {
  $BootstrapStageTableManager(_$TrainingDatabase db, BootstrapStage table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $BootstrapStageFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $BootstrapStageOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $BootstrapStageAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> singleton = const Value.absent(),
                Value<String> manifest = const Value.absent(),
              }) => BootstrapStageCompanion(
                singleton: singleton,
                manifest: manifest,
              ),
          createCompanionCallback:
              ({
                Value<int> singleton = const Value.absent(),
                required String manifest,
              }) => BootstrapStageCompanion.insert(
                singleton: singleton,
                manifest: manifest,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<BootstrapStage, BootstrapStageData>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    BootstrapStage,
                    BootstrapStageData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $BootstrapStageProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      BootstrapStage,
      BootstrapStageData,
      $BootstrapStageFilterComposer,
      $BootstrapStageOrderingComposer,
      $BootstrapStageAnnotationComposer,
      $BootstrapStageCreateCompanionBuilder,
      $BootstrapStageUpdateCompanionBuilder,
      (
        BootstrapStageData,
        BaseReferences<_$TrainingDatabase, BootstrapStage, BootstrapStageData>,
      ),
      BootstrapStageData,
      PrefetchHooks Function()
    >;
typedef $BootstrapPagesCreateCompanionBuilder =
    BootstrapPagesCompanion Function({
      Value<int> pageIndex,
      required String body,
    });
typedef $BootstrapPagesUpdateCompanionBuilder =
    BootstrapPagesCompanion Function({
      Value<int> pageIndex,
      Value<String> body,
    });

class $BootstrapPagesFilterComposer
    extends Composer<_$TrainingDatabase, BootstrapPages> {
  $BootstrapPagesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get pageIndex => $composableBuilder(
    column: $table.pageIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );
}

class $BootstrapPagesOrderingComposer
    extends Composer<_$TrainingDatabase, BootstrapPages> {
  $BootstrapPagesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get pageIndex => $composableBuilder(
    column: $table.pageIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );
}

class $BootstrapPagesAnnotationComposer
    extends Composer<_$TrainingDatabase, BootstrapPages> {
  $BootstrapPagesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get pageIndex =>
      $composableBuilder(column: $table.pageIndex, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);
}

class $BootstrapPagesTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          BootstrapPages,
          BootstrapPage,
          $BootstrapPagesFilterComposer,
          $BootstrapPagesOrderingComposer,
          $BootstrapPagesAnnotationComposer,
          $BootstrapPagesCreateCompanionBuilder,
          $BootstrapPagesUpdateCompanionBuilder,
          (
            BootstrapPage,
            BaseReferences<_$TrainingDatabase, BootstrapPages, BootstrapPage>,
          ),
          BootstrapPage,
          PrefetchHooks Function()
        > {
  $BootstrapPagesTableManager(_$TrainingDatabase db, BootstrapPages table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $BootstrapPagesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $BootstrapPagesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $BootstrapPagesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> pageIndex = const Value.absent(),
            Value<String> body = const Value.absent(),
          }) => BootstrapPagesCompanion(pageIndex: pageIndex, body: body),
          createCompanionCallback:
              ({
                Value<int> pageIndex = const Value.absent(),
                required String body,
              }) => BootstrapPagesCompanion.insert(
                pageIndex: pageIndex,
                body: body,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<BootstrapPages, BootstrapPage>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    BootstrapPages,
                    BootstrapPage
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $BootstrapPagesProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      BootstrapPages,
      BootstrapPage,
      $BootstrapPagesFilterComposer,
      $BootstrapPagesOrderingComposer,
      $BootstrapPagesAnnotationComposer,
      $BootstrapPagesCreateCompanionBuilder,
      $BootstrapPagesUpdateCompanionBuilder,
      (
        BootstrapPage,
        BaseReferences<_$TrainingDatabase, BootstrapPages, BootstrapPage>,
      ),
      BootstrapPage,
      PrefetchHooks Function()
    >;
typedef $RecoveryStateCreateCompanionBuilder = RecoveryStateCompanion Function({
  Value<int> singleton,
  Value<int> required,
  Value<String?> currentContext,
  Value<int> highWater,
});
typedef $RecoveryStateUpdateCompanionBuilder = RecoveryStateCompanion Function({
  Value<int> singleton,
  Value<int> required,
  Value<String?> currentContext,
  Value<int> highWater,
});

class $RecoveryStateFilterComposer
    extends Composer<_$TrainingDatabase, RecoveryState> {
  $RecoveryStateFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get singleton => $composableBuilder(
    column: $table.singleton,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get required => $composableBuilder(
    column: $table.required,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currentContext => $composableBuilder(
    column: $table.currentContext,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get highWater => $composableBuilder(
    column: $table.highWater,
    builder: (column) => ColumnFilters(column),
  );
}

class $RecoveryStateOrderingComposer
    extends Composer<_$TrainingDatabase, RecoveryState> {
  $RecoveryStateOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get singleton => $composableBuilder(
    column: $table.singleton,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get required => $composableBuilder(
    column: $table.required,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currentContext => $composableBuilder(
    column: $table.currentContext,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get highWater => $composableBuilder(
    column: $table.highWater,
    builder: (column) => ColumnOrderings(column),
  );
}

class $RecoveryStateAnnotationComposer
    extends Composer<_$TrainingDatabase, RecoveryState> {
  $RecoveryStateAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get singleton =>
      $composableBuilder(column: $table.singleton, builder: (column) => column);

  GeneratedColumn<int> get required =>
      $composableBuilder(column: $table.required, builder: (column) => column);

  GeneratedColumn<String> get currentContext => $composableBuilder(
    column: $table.currentContext,
    builder: (column) => column,
  );

  GeneratedColumn<int> get highWater =>
      $composableBuilder(column: $table.highWater, builder: (column) => column);
}

class $RecoveryStateTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          RecoveryState,
          RecoveryStateData,
          $RecoveryStateFilterComposer,
          $RecoveryStateOrderingComposer,
          $RecoveryStateAnnotationComposer,
          $RecoveryStateCreateCompanionBuilder,
          $RecoveryStateUpdateCompanionBuilder,
          (
            RecoveryStateData,
            BaseReferences<
              _$TrainingDatabase,
              RecoveryState,
              RecoveryStateData
            >,
          ),
          RecoveryStateData,
          PrefetchHooks Function()
        > {
  $RecoveryStateTableManager(_$TrainingDatabase db, RecoveryState table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $RecoveryStateFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $RecoveryStateOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $RecoveryStateAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> singleton = const Value.absent(),
                Value<int> required = const Value.absent(),
                Value<String?> currentContext = const Value.absent(),
                Value<int> highWater = const Value.absent(),
              }) => RecoveryStateCompanion(
                singleton: singleton,
                required: required,
                currentContext: currentContext,
                highWater: highWater,
              ),
          createCompanionCallback:
              ({
                Value<int> singleton = const Value.absent(),
                Value<int> required = const Value.absent(),
                Value<String?> currentContext = const Value.absent(),
                Value<int> highWater = const Value.absent(),
              }) => RecoveryStateCompanion.insert(
                singleton: singleton,
                required: required,
                currentContext: currentContext,
                highWater: highWater,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<RecoveryState, RecoveryStateData>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    RecoveryState,
                    RecoveryStateData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $RecoveryStateProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      RecoveryState,
      RecoveryStateData,
      $RecoveryStateFilterComposer,
      $RecoveryStateOrderingComposer,
      $RecoveryStateAnnotationComposer,
      $RecoveryStateCreateCompanionBuilder,
      $RecoveryStateUpdateCompanionBuilder,
      (
        RecoveryStateData,
        BaseReferences<_$TrainingDatabase, RecoveryState, RecoveryStateData>,
      ),
      RecoveryStateData,
      PrefetchHooks Function()
    >;
typedef $HistoricalReceiptsCreateCompanionBuilder =
    HistoricalReceiptsCompanion Function({
      required String mutationId,
      required String evidence,
      Value<int> rowid,
    });
typedef $HistoricalReceiptsUpdateCompanionBuilder =
    HistoricalReceiptsCompanion Function({
      Value<String> mutationId,
      Value<String> evidence,
      Value<int> rowid,
    });

class $HistoricalReceiptsFilterComposer
    extends Composer<_$TrainingDatabase, HistoricalReceipts> {
  $HistoricalReceiptsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get evidence => $composableBuilder(
    column: $table.evidence,
    builder: (column) => ColumnFilters(column),
  );
}

class $HistoricalReceiptsOrderingComposer
    extends Composer<_$TrainingDatabase, HistoricalReceipts> {
  $HistoricalReceiptsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get evidence => $composableBuilder(
    column: $table.evidence,
    builder: (column) => ColumnOrderings(column),
  );
}

class $HistoricalReceiptsAnnotationComposer
    extends Composer<_$TrainingDatabase, HistoricalReceipts> {
  $HistoricalReceiptsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get evidence =>
      $composableBuilder(column: $table.evidence, builder: (column) => column);
}

class $HistoricalReceiptsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          HistoricalReceipts,
          HistoricalReceipt,
          $HistoricalReceiptsFilterComposer,
          $HistoricalReceiptsOrderingComposer,
          $HistoricalReceiptsAnnotationComposer,
          $HistoricalReceiptsCreateCompanionBuilder,
          $HistoricalReceiptsUpdateCompanionBuilder,
          (
            HistoricalReceipt,
            BaseReferences<
              _$TrainingDatabase,
              HistoricalReceipts,
              HistoricalReceipt
            >,
          ),
          HistoricalReceipt,
          PrefetchHooks Function()
        > {
  $HistoricalReceiptsTableManager(
    _$TrainingDatabase db,
    HistoricalReceipts table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $HistoricalReceiptsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $HistoricalReceiptsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $HistoricalReceiptsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mutationId = const Value.absent(),
                Value<String> evidence = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HistoricalReceiptsCompanion(
                mutationId: mutationId,
                evidence: evidence,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mutationId,
                required String evidence,
                Value<int> rowid = const Value.absent(),
              }) => HistoricalReceiptsCompanion.insert(
                mutationId: mutationId,
                evidence: evidence,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<HistoricalReceipts, HistoricalReceipt>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    HistoricalReceipts,
                    HistoricalReceipt
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $HistoricalReceiptsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      HistoricalReceipts,
      HistoricalReceipt,
      $HistoricalReceiptsFilterComposer,
      $HistoricalReceiptsOrderingComposer,
      $HistoricalReceiptsAnnotationComposer,
      $HistoricalReceiptsCreateCompanionBuilder,
      $HistoricalReceiptsUpdateCompanionBuilder,
      (
        HistoricalReceipt,
        BaseReferences<
          _$TrainingDatabase,
          HistoricalReceipts,
          HistoricalReceipt
        >,
      ),
      HistoricalReceipt,
      PrefetchHooks Function()
    >;
typedef $WorkoutTemplatesCreateCompanionBuilder =
    WorkoutTemplatesCompanion Function({
      required String id,
      required String ownerId,
      required String routineId,
      required int localRevision,
      required String prescription,
      Value<int> rowid,
    });
typedef $WorkoutTemplatesUpdateCompanionBuilder =
    WorkoutTemplatesCompanion Function({
      Value<String> id,
      Value<String> ownerId,
      Value<String> routineId,
      Value<int> localRevision,
      Value<String> prescription,
      Value<int> rowid,
    });

class $WorkoutTemplatesFilterComposer
    extends Composer<_$TrainingDatabase, WorkoutTemplates> {
  $WorkoutTemplatesFilterComposer({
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

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prescription => $composableBuilder(
    column: $table.prescription,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkoutTemplatesOrderingComposer
    extends Composer<_$TrainingDatabase, WorkoutTemplates> {
  $WorkoutTemplatesOrderingComposer({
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

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prescription => $composableBuilder(
    column: $table.prescription,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkoutTemplatesAnnotationComposer
    extends Composer<_$TrainingDatabase, WorkoutTemplates> {
  $WorkoutTemplatesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get routineId =>
      $composableBuilder(column: $table.routineId, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get prescription => $composableBuilder(
    column: $table.prescription,
    builder: (column) => column,
  );
}

class $WorkoutTemplatesTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          WorkoutTemplates,
          WorkoutTemplate,
          $WorkoutTemplatesFilterComposer,
          $WorkoutTemplatesOrderingComposer,
          $WorkoutTemplatesAnnotationComposer,
          $WorkoutTemplatesCreateCompanionBuilder,
          $WorkoutTemplatesUpdateCompanionBuilder,
          (
            WorkoutTemplate,
            BaseReferences<
              _$TrainingDatabase,
              WorkoutTemplates,
              WorkoutTemplate
            >,
          ),
          WorkoutTemplate,
          PrefetchHooks Function()
        > {
  $WorkoutTemplatesTableManager(_$TrainingDatabase db, WorkoutTemplates table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutTemplatesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutTemplatesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutTemplatesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> routineId = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String> prescription = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutTemplatesCompanion(
                id: id,
                ownerId: ownerId,
                routineId: routineId,
                localRevision: localRevision,
                prescription: prescription,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String routineId,
                required int localRevision,
                required String prescription,
                Value<int> rowid = const Value.absent(),
              }) => WorkoutTemplatesCompanion.insert(
                id: id,
                ownerId: ownerId,
                routineId: routineId,
                localRevision: localRevision,
                prescription: prescription,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutTemplates, WorkoutTemplate>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    WorkoutTemplates,
                    WorkoutTemplate
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkoutTemplatesProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      WorkoutTemplates,
      WorkoutTemplate,
      $WorkoutTemplatesFilterComposer,
      $WorkoutTemplatesOrderingComposer,
      $WorkoutTemplatesAnnotationComposer,
      $WorkoutTemplatesCreateCompanionBuilder,
      $WorkoutTemplatesUpdateCompanionBuilder,
      (
        WorkoutTemplate,
        BaseReferences<_$TrainingDatabase, WorkoutTemplates, WorkoutTemplate>,
      ),
      WorkoutTemplate,
      PrefetchHooks Function()
    >;
typedef $RoutinesCreateCompanionBuilder = RoutinesCompanion Function({
  required String id,
  required String ownerId,
  Value<String?> currentTemplateId,
  required int localRevision,
  Value<int> rowid,
});
typedef $RoutinesUpdateCompanionBuilder = RoutinesCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String?> currentTemplateId,
  Value<int> localRevision,
  Value<int> rowid,
});

final class $RoutinesReferences
    extends BaseReferences<_$TrainingDatabase, Routines, Routine> {
  $RoutinesReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalIdentity _ownerIdTable(_$TrainingDatabase db) => db.localIdentity
      .createAlias('routines__owner_id__local_identity__owner_id');

  $LocalIdentityProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalIdentityTableManager(
      $_db,
      $_db.localIdentity,
    ).filter((f) => f.ownerId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $RoutinesFilterComposer extends Composer<_$TrainingDatabase, Routines> {
  $RoutinesFilterComposer({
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

  ColumnFilters<String> get currentTemplateId => $composableBuilder(
    column: $table.currentTemplateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  $LocalIdentityFilterComposer get ownerId {
    final $LocalIdentityFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityFilterComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $RoutinesOrderingComposer extends Composer<_$TrainingDatabase, Routines> {
  $RoutinesOrderingComposer({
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

  ColumnOrderings<String> get currentTemplateId => $composableBuilder(
    column: $table.currentTemplateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalIdentityOrderingComposer get ownerId {
    final $LocalIdentityOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityOrderingComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $RoutinesAnnotationComposer
    extends Composer<_$TrainingDatabase, Routines> {
  $RoutinesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get currentTemplateId => $composableBuilder(
    column: $table.currentTemplateId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  $LocalIdentityAnnotationComposer get ownerId {
    final $LocalIdentityAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityAnnotationComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $RoutinesTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          Routines,
          Routine,
          $RoutinesFilterComposer,
          $RoutinesOrderingComposer,
          $RoutinesAnnotationComposer,
          $RoutinesCreateCompanionBuilder,
          $RoutinesUpdateCompanionBuilder,
          (Routine, $RoutinesReferences),
          Routine,
          PrefetchHooks Function({bool ownerId})
        > {
  $RoutinesTableManager(_$TrainingDatabase db, Routines table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $RoutinesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $RoutinesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $RoutinesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String?> currentTemplateId = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutinesCompanion(
                id: id,
                ownerId: ownerId,
                currentTemplateId: currentTemplateId,
                localRevision: localRevision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                Value<String?> currentTemplateId = const Value.absent(),
                required int localRevision,
                Value<int> rowid = const Value.absent(),
              }) => RoutinesCompanion.insert(
                id: id,
                ownerId: ownerId,
                currentTemplateId: currentTemplateId,
                localRevision: localRevision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Routines, Routine>(table),
                  $RoutinesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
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
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $RoutinesReferences._ownerIdTable(db),
                        referencedColumn: $RoutinesReferences
                            ._ownerIdTable(db)
                            .ownerId,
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

typedef $RoutinesProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      Routines,
      Routine,
      $RoutinesFilterComposer,
      $RoutinesOrderingComposer,
      $RoutinesAnnotationComposer,
      $RoutinesCreateCompanionBuilder,
      $RoutinesUpdateCompanionBuilder,
      (Routine, $RoutinesReferences),
      Routine,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $RoutineStartsCreateCompanionBuilder = RoutineStartsCompanion Function({
  required String attemptId,
  required String ownerId,
  required String routineId,
  required String templateId,
  required String timezone,
  required String sessionId,
  Value<int> rowid,
});
typedef $RoutineStartsUpdateCompanionBuilder = RoutineStartsCompanion Function({
  Value<String> attemptId,
  Value<String> ownerId,
  Value<String> routineId,
  Value<String> templateId,
  Value<String> timezone,
  Value<String> sessionId,
  Value<int> rowid,
});

class $RoutineStartsFilterComposer
    extends Composer<_$TrainingDatabase, RoutineStarts> {
  $RoutineStartsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get attemptId => $composableBuilder(
    column: $table.attemptId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );
}

class $RoutineStartsOrderingComposer
    extends Composer<_$TrainingDatabase, RoutineStarts> {
  $RoutineStartsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get attemptId => $composableBuilder(
    column: $table.attemptId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $RoutineStartsAnnotationComposer
    extends Composer<_$TrainingDatabase, RoutineStarts> {
  $RoutineStartsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get attemptId =>
      $composableBuilder(column: $table.attemptId, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get routineId =>
      $composableBuilder(column: $table.routineId, builder: (column) => column);

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timezone =>
      $composableBuilder(column: $table.timezone, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);
}

class $RoutineStartsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          RoutineStarts,
          RoutineStart,
          $RoutineStartsFilterComposer,
          $RoutineStartsOrderingComposer,
          $RoutineStartsAnnotationComposer,
          $RoutineStartsCreateCompanionBuilder,
          $RoutineStartsUpdateCompanionBuilder,
          (
            RoutineStart,
            BaseReferences<_$TrainingDatabase, RoutineStarts, RoutineStart>,
          ),
          RoutineStart,
          PrefetchHooks Function()
        > {
  $RoutineStartsTableManager(_$TrainingDatabase db, RoutineStarts table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $RoutineStartsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $RoutineStartsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $RoutineStartsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> attemptId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> routineId = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String> timezone = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutineStartsCompanion(
                attemptId: attemptId,
                ownerId: ownerId,
                routineId: routineId,
                templateId: templateId,
                timezone: timezone,
                sessionId: sessionId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String attemptId,
                required String ownerId,
                required String routineId,
                required String templateId,
                required String timezone,
                required String sessionId,
                Value<int> rowid = const Value.absent(),
              }) => RoutineStartsCompanion.insert(
                attemptId: attemptId,
                ownerId: ownerId,
                routineId: routineId,
                templateId: templateId,
                timezone: timezone,
                sessionId: sessionId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<RoutineStarts, RoutineStart>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    RoutineStarts,
                    RoutineStart
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $RoutineStartsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      RoutineStarts,
      RoutineStart,
      $RoutineStartsFilterComposer,
      $RoutineStartsOrderingComposer,
      $RoutineStartsAnnotationComposer,
      $RoutineStartsCreateCompanionBuilder,
      $RoutineStartsUpdateCompanionBuilder,
      (
        RoutineStart,
        BaseReferences<_$TrainingDatabase, RoutineStarts, RoutineStart>,
      ),
      RoutineStart,
      PrefetchHooks Function()
    >;
typedef $RoutineDeletionsCreateCompanionBuilder =
    RoutineDeletionsCompanion Function({
      required String routineId,
      required String ownerId,
      required String mutationId,
      required int expectedRevision,
      required String generation,
      required String body,
      required String status,
      Value<int> minimumReviewRevision,
      Value<int> rowid,
    });
typedef $RoutineDeletionsUpdateCompanionBuilder =
    RoutineDeletionsCompanion Function({
      Value<String> routineId,
      Value<String> ownerId,
      Value<String> mutationId,
      Value<int> expectedRevision,
      Value<String> generation,
      Value<String> body,
      Value<String> status,
      Value<int> minimumReviewRevision,
      Value<int> rowid,
    });

class $RoutineDeletionsFilterComposer
    extends Composer<_$TrainingDatabase, RoutineDeletions> {
  $RoutineDeletionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedRevision => $composableBuilder(
    column: $table.expectedRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minimumReviewRevision => $composableBuilder(
    column: $table.minimumReviewRevision,
    builder: (column) => ColumnFilters(column),
  );
}

class $RoutineDeletionsOrderingComposer
    extends Composer<_$TrainingDatabase, RoutineDeletions> {
  $RoutineDeletionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedRevision => $composableBuilder(
    column: $table.expectedRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minimumReviewRevision => $composableBuilder(
    column: $table.minimumReviewRevision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $RoutineDeletionsAnnotationComposer
    extends Composer<_$TrainingDatabase, RoutineDeletions> {
  $RoutineDeletionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get routineId =>
      $composableBuilder(column: $table.routineId, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expectedRevision => $composableBuilder(
    column: $table.expectedRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get minimumReviewRevision => $composableBuilder(
    column: $table.minimumReviewRevision,
    builder: (column) => column,
  );
}

class $RoutineDeletionsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          RoutineDeletions,
          RoutineDeletion,
          $RoutineDeletionsFilterComposer,
          $RoutineDeletionsOrderingComposer,
          $RoutineDeletionsAnnotationComposer,
          $RoutineDeletionsCreateCompanionBuilder,
          $RoutineDeletionsUpdateCompanionBuilder,
          (
            RoutineDeletion,
            BaseReferences<
              _$TrainingDatabase,
              RoutineDeletions,
              RoutineDeletion
            >,
          ),
          RoutineDeletion,
          PrefetchHooks Function()
        > {
  $RoutineDeletionsTableManager(_$TrainingDatabase db, RoutineDeletions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $RoutineDeletionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $RoutineDeletionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $RoutineDeletionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> routineId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> mutationId = const Value.absent(),
                Value<int> expectedRevision = const Value.absent(),
                Value<String> generation = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> minimumReviewRevision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutineDeletionsCompanion(
                routineId: routineId,
                ownerId: ownerId,
                mutationId: mutationId,
                expectedRevision: expectedRevision,
                generation: generation,
                body: body,
                status: status,
                minimumReviewRevision: minimumReviewRevision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String routineId,
                required String ownerId,
                required String mutationId,
                required int expectedRevision,
                required String generation,
                required String body,
                required String status,
                Value<int> minimumReviewRevision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutineDeletionsCompanion.insert(
                routineId: routineId,
                ownerId: ownerId,
                mutationId: mutationId,
                expectedRevision: expectedRevision,
                generation: generation,
                body: body,
                status: status,
                minimumReviewRevision: minimumReviewRevision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<RoutineDeletions, RoutineDeletion>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    RoutineDeletions,
                    RoutineDeletion
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $RoutineDeletionsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      RoutineDeletions,
      RoutineDeletion,
      $RoutineDeletionsFilterComposer,
      $RoutineDeletionsOrderingComposer,
      $RoutineDeletionsAnnotationComposer,
      $RoutineDeletionsCreateCompanionBuilder,
      $RoutineDeletionsUpdateCompanionBuilder,
      (
        RoutineDeletion,
        BaseReferences<_$TrainingDatabase, RoutineDeletions, RoutineDeletion>,
      ),
      RoutineDeletion,
      PrefetchHooks Function()
    >;
typedef $CustomExerciseDefinitionsCreateCompanionBuilder =
    CustomExerciseDefinitionsCompanion Function({
      required String ownerId,
      required String variantId,
      required int definitionRevision,
      required String definition,
      Value<int> rowid,
    });
typedef $CustomExerciseDefinitionsUpdateCompanionBuilder =
    CustomExerciseDefinitionsCompanion Function({
      Value<String> ownerId,
      Value<String> variantId,
      Value<int> definitionRevision,
      Value<String> definition,
      Value<int> rowid,
    });

final class $CustomExerciseDefinitionsReferences
    extends
        BaseReferences<
          _$TrainingDatabase,
          CustomExerciseDefinitions,
          CustomExerciseDefinition
        > {
  $CustomExerciseDefinitionsReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static LocalIdentity _ownerIdTable(_$TrainingDatabase db) =>
      db.localIdentity.createAlias(
        'custom_exercise_definitions__owner_id__local_identity__owner_id',
      );

  $LocalIdentityProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalIdentityTableManager(
      $_db,
      $_db.localIdentity,
    ).filter((f) => f.ownerId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $CustomExerciseDefinitionsFilterComposer
    extends Composer<_$TrainingDatabase, CustomExerciseDefinitions> {
  $CustomExerciseDefinitionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get variantId => $composableBuilder(
    column: $table.variantId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get definitionRevision => $composableBuilder(
    column: $table.definitionRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => ColumnFilters(column),
  );

  $LocalIdentityFilterComposer get ownerId {
    final $LocalIdentityFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityFilterComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CustomExerciseDefinitionsOrderingComposer
    extends Composer<_$TrainingDatabase, CustomExerciseDefinitions> {
  $CustomExerciseDefinitionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get variantId => $composableBuilder(
    column: $table.variantId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get definitionRevision => $composableBuilder(
    column: $table.definitionRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalIdentityOrderingComposer get ownerId {
    final $LocalIdentityOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityOrderingComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CustomExerciseDefinitionsAnnotationComposer
    extends Composer<_$TrainingDatabase, CustomExerciseDefinitions> {
  $CustomExerciseDefinitionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get variantId =>
      $composableBuilder(column: $table.variantId, builder: (column) => column);

  GeneratedColumn<int> get definitionRevision => $composableBuilder(
    column: $table.definitionRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => column,
  );

  $LocalIdentityAnnotationComposer get ownerId {
    final $LocalIdentityAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityAnnotationComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CustomExerciseDefinitionsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          CustomExerciseDefinitions,
          CustomExerciseDefinition,
          $CustomExerciseDefinitionsFilterComposer,
          $CustomExerciseDefinitionsOrderingComposer,
          $CustomExerciseDefinitionsAnnotationComposer,
          $CustomExerciseDefinitionsCreateCompanionBuilder,
          $CustomExerciseDefinitionsUpdateCompanionBuilder,
          (CustomExerciseDefinition, $CustomExerciseDefinitionsReferences),
          CustomExerciseDefinition,
          PrefetchHooks Function({bool ownerId})
        > {
  $CustomExerciseDefinitionsTableManager(
    _$TrainingDatabase db,
    CustomExerciseDefinitions table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CustomExerciseDefinitionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CustomExerciseDefinitionsOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $CustomExerciseDefinitionsAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> variantId = const Value.absent(),
                Value<int> definitionRevision = const Value.absent(),
                Value<String> definition = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomExerciseDefinitionsCompanion(
                ownerId: ownerId,
                variantId: variantId,
                definitionRevision: definitionRevision,
                definition: definition,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String variantId,
                required int definitionRevision,
                required String definition,
                Value<int> rowid = const Value.absent(),
              }) => CustomExerciseDefinitionsCompanion.insert(
                ownerId: ownerId,
                variantId: variantId,
                definitionRevision: definitionRevision,
                definition: definition,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    CustomExerciseDefinitions,
                    CustomExerciseDefinition
                  >(table),
                  $CustomExerciseDefinitionsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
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
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $CustomExerciseDefinitionsReferences
                            ._ownerIdTable(db),
                        referencedColumn: $CustomExerciseDefinitionsReferences
                            ._ownerIdTable(db)
                            .ownerId,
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

typedef $CustomExerciseDefinitionsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      CustomExerciseDefinitions,
      CustomExerciseDefinition,
      $CustomExerciseDefinitionsFilterComposer,
      $CustomExerciseDefinitionsOrderingComposer,
      $CustomExerciseDefinitionsAnnotationComposer,
      $CustomExerciseDefinitionsCreateCompanionBuilder,
      $CustomExerciseDefinitionsUpdateCompanionBuilder,
      (CustomExerciseDefinition, $CustomExerciseDefinitionsReferences),
      CustomExerciseDefinition,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $RoutineSyncStateCreateCompanionBuilder =
    RoutineSyncStateCompanion Function({
      required String ownerId,
      required String routineId,
      Value<int> serverRevision,
      Value<int> localSequence,
      Value<String?> serverShadow,
      Value<int> hasConflict,
      Value<int> rowid,
    });
typedef $RoutineSyncStateUpdateCompanionBuilder =
    RoutineSyncStateCompanion Function({
      Value<String> ownerId,
      Value<String> routineId,
      Value<int> serverRevision,
      Value<int> localSequence,
      Value<String?> serverShadow,
      Value<int> hasConflict,
      Value<int> rowid,
    });

class $RoutineSyncStateFilterComposer
    extends Composer<_$TrainingDatabase, RoutineSyncState> {
  $RoutineSyncStateFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverRevision => $composableBuilder(
    column: $table.serverRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverShadow => $composableBuilder(
    column: $table.serverShadow,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hasConflict => $composableBuilder(
    column: $table.hasConflict,
    builder: (column) => ColumnFilters(column),
  );
}

class $RoutineSyncStateOrderingComposer
    extends Composer<_$TrainingDatabase, RoutineSyncState> {
  $RoutineSyncStateOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverRevision => $composableBuilder(
    column: $table.serverRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverShadow => $composableBuilder(
    column: $table.serverShadow,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hasConflict => $composableBuilder(
    column: $table.hasConflict,
    builder: (column) => ColumnOrderings(column),
  );
}

class $RoutineSyncStateAnnotationComposer
    extends Composer<_$TrainingDatabase, RoutineSyncState> {
  $RoutineSyncStateAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get routineId =>
      $composableBuilder(column: $table.routineId, builder: (column) => column);

  GeneratedColumn<int> get serverRevision => $composableBuilder(
    column: $table.serverRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverShadow => $composableBuilder(
    column: $table.serverShadow,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hasConflict => $composableBuilder(
    column: $table.hasConflict,
    builder: (column) => column,
  );
}

class $RoutineSyncStateTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          RoutineSyncState,
          RoutineSyncStateData,
          $RoutineSyncStateFilterComposer,
          $RoutineSyncStateOrderingComposer,
          $RoutineSyncStateAnnotationComposer,
          $RoutineSyncStateCreateCompanionBuilder,
          $RoutineSyncStateUpdateCompanionBuilder,
          (
            RoutineSyncStateData,
            BaseReferences<
              _$TrainingDatabase,
              RoutineSyncState,
              RoutineSyncStateData
            >,
          ),
          RoutineSyncStateData,
          PrefetchHooks Function()
        > {
  $RoutineSyncStateTableManager(_$TrainingDatabase db, RoutineSyncState table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $RoutineSyncStateFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $RoutineSyncStateOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $RoutineSyncStateAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> routineId = const Value.absent(),
                Value<int> serverRevision = const Value.absent(),
                Value<int> localSequence = const Value.absent(),
                Value<String?> serverShadow = const Value.absent(),
                Value<int> hasConflict = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutineSyncStateCompanion(
                ownerId: ownerId,
                routineId: routineId,
                serverRevision: serverRevision,
                localSequence: localSequence,
                serverShadow: serverShadow,
                hasConflict: hasConflict,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String routineId,
                Value<int> serverRevision = const Value.absent(),
                Value<int> localSequence = const Value.absent(),
                Value<String?> serverShadow = const Value.absent(),
                Value<int> hasConflict = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutineSyncStateCompanion.insert(
                ownerId: ownerId,
                routineId: routineId,
                serverRevision: serverRevision,
                localSequence: localSequence,
                serverShadow: serverShadow,
                hasConflict: hasConflict,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<RoutineSyncState, RoutineSyncStateData>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    RoutineSyncState,
                    RoutineSyncStateData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $RoutineSyncStateProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      RoutineSyncState,
      RoutineSyncStateData,
      $RoutineSyncStateFilterComposer,
      $RoutineSyncStateOrderingComposer,
      $RoutineSyncStateAnnotationComposer,
      $RoutineSyncStateCreateCompanionBuilder,
      $RoutineSyncStateUpdateCompanionBuilder,
      (
        RoutineSyncStateData,
        BaseReferences<
          _$TrainingDatabase,
          RoutineSyncState,
          RoutineSyncStateData
        >,
      ),
      RoutineSyncStateData,
      PrefetchHooks Function()
    >;
typedef $RoutineMutationsCreateCompanionBuilder =
    RoutineMutationsCompanion Function({
      required String mutationId,
      required String ownerId,
      required String routineId,
      required int localSequence,
      required String templateId,
      Value<String?> predecessorId,
      Value<int> originBase,
      Value<String?> baseTemplateId,
      Value<String> enqueuedAt,
      Value<String?> frozenBody,
      Value<String?> requestDigest,
      Value<int?> acceptedRevision,
      Value<String> state,
      Value<int> attemptCount,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $RoutineMutationsUpdateCompanionBuilder =
    RoutineMutationsCompanion Function({
      Value<String> mutationId,
      Value<String> ownerId,
      Value<String> routineId,
      Value<int> localSequence,
      Value<String> templateId,
      Value<String?> predecessorId,
      Value<int> originBase,
      Value<String?> baseTemplateId,
      Value<String> enqueuedAt,
      Value<String?> frozenBody,
      Value<String?> requestDigest,
      Value<int?> acceptedRevision,
      Value<String> state,
      Value<int> attemptCount,
      Value<String?> lastError,
      Value<int> rowid,
    });

class $RoutineMutationsFilterComposer
    extends Composer<_$TrainingDatabase, RoutineMutations> {
  $RoutineMutationsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get predecessorId => $composableBuilder(
    column: $table.predecessorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get originBase => $composableBuilder(
    column: $table.originBase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseTemplateId => $composableBuilder(
    column: $table.baseTemplateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get enqueuedAt => $composableBuilder(
    column: $table.enqueuedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frozenBody => $composableBuilder(
    column: $table.frozenBody,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestDigest => $composableBuilder(
    column: $table.requestDigest,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get acceptedRevision => $composableBuilder(
    column: $table.acceptedRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $RoutineMutationsOrderingComposer
    extends Composer<_$TrainingDatabase, RoutineMutations> {
  $RoutineMutationsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get predecessorId => $composableBuilder(
    column: $table.predecessorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get originBase => $composableBuilder(
    column: $table.originBase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseTemplateId => $composableBuilder(
    column: $table.baseTemplateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get enqueuedAt => $composableBuilder(
    column: $table.enqueuedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frozenBody => $composableBuilder(
    column: $table.frozenBody,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestDigest => $composableBuilder(
    column: $table.requestDigest,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get acceptedRevision => $composableBuilder(
    column: $table.acceptedRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $RoutineMutationsAnnotationComposer
    extends Composer<_$TrainingDatabase, RoutineMutations> {
  $RoutineMutationsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get routineId =>
      $composableBuilder(column: $table.routineId, builder: (column) => column);

  GeneratedColumn<int> get localSequence => $composableBuilder(
    column: $table.localSequence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get predecessorId => $composableBuilder(
    column: $table.predecessorId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get originBase => $composableBuilder(
    column: $table.originBase,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseTemplateId => $composableBuilder(
    column: $table.baseTemplateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get enqueuedAt => $composableBuilder(
    column: $table.enqueuedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frozenBody => $composableBuilder(
    column: $table.frozenBody,
    builder: (column) => column,
  );

  GeneratedColumn<String> get requestDigest => $composableBuilder(
    column: $table.requestDigest,
    builder: (column) => column,
  );

  GeneratedColumn<int> get acceptedRevision => $composableBuilder(
    column: $table.acceptedRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $RoutineMutationsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          RoutineMutations,
          RoutineMutation,
          $RoutineMutationsFilterComposer,
          $RoutineMutationsOrderingComposer,
          $RoutineMutationsAnnotationComposer,
          $RoutineMutationsCreateCompanionBuilder,
          $RoutineMutationsUpdateCompanionBuilder,
          (
            RoutineMutation,
            BaseReferences<
              _$TrainingDatabase,
              RoutineMutations,
              RoutineMutation
            >,
          ),
          RoutineMutation,
          PrefetchHooks Function()
        > {
  $RoutineMutationsTableManager(_$TrainingDatabase db, RoutineMutations table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $RoutineMutationsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $RoutineMutationsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $RoutineMutationsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mutationId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> routineId = const Value.absent(),
                Value<int> localSequence = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String?> predecessorId = const Value.absent(),
                Value<int> originBase = const Value.absent(),
                Value<String?> baseTemplateId = const Value.absent(),
                Value<String> enqueuedAt = const Value.absent(),
                Value<String?> frozenBody = const Value.absent(),
                Value<String?> requestDigest = const Value.absent(),
                Value<int?> acceptedRevision = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutineMutationsCompanion(
                mutationId: mutationId,
                ownerId: ownerId,
                routineId: routineId,
                localSequence: localSequence,
                templateId: templateId,
                predecessorId: predecessorId,
                originBase: originBase,
                baseTemplateId: baseTemplateId,
                enqueuedAt: enqueuedAt,
                frozenBody: frozenBody,
                requestDigest: requestDigest,
                acceptedRevision: acceptedRevision,
                state: state,
                attemptCount: attemptCount,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mutationId,
                required String ownerId,
                required String routineId,
                required int localSequence,
                required String templateId,
                Value<String?> predecessorId = const Value.absent(),
                Value<int> originBase = const Value.absent(),
                Value<String?> baseTemplateId = const Value.absent(),
                Value<String> enqueuedAt = const Value.absent(),
                Value<String?> frozenBody = const Value.absent(),
                Value<String?> requestDigest = const Value.absent(),
                Value<int?> acceptedRevision = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutineMutationsCompanion.insert(
                mutationId: mutationId,
                ownerId: ownerId,
                routineId: routineId,
                localSequence: localSequence,
                templateId: templateId,
                predecessorId: predecessorId,
                originBase: originBase,
                baseTemplateId: baseTemplateId,
                enqueuedAt: enqueuedAt,
                frozenBody: frozenBody,
                requestDigest: requestDigest,
                acceptedRevision: acceptedRevision,
                state: state,
                attemptCount: attemptCount,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<RoutineMutations, RoutineMutation>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    RoutineMutations,
                    RoutineMutation
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $RoutineMutationsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      RoutineMutations,
      RoutineMutation,
      $RoutineMutationsFilterComposer,
      $RoutineMutationsOrderingComposer,
      $RoutineMutationsAnnotationComposer,
      $RoutineMutationsCreateCompanionBuilder,
      $RoutineMutationsUpdateCompanionBuilder,
      (
        RoutineMutation,
        BaseReferences<_$TrainingDatabase, RoutineMutations, RoutineMutation>,
      ),
      RoutineMutation,
      PrefetchHooks Function()
    >;
typedef $RoutineCloudTemplatesCreateCompanionBuilder =
    RoutineCloudTemplatesCompanion Function({
      required String ownerId,
      required String routineId,
      required String templateId,
      required String templateJson,
      Value<int> rowid,
    });
typedef $RoutineCloudTemplatesUpdateCompanionBuilder =
    RoutineCloudTemplatesCompanion Function({
      Value<String> ownerId,
      Value<String> routineId,
      Value<String> templateId,
      Value<String> templateJson,
      Value<int> rowid,
    });

class $RoutineCloudTemplatesFilterComposer
    extends Composer<_$TrainingDatabase, RoutineCloudTemplates> {
  $RoutineCloudTemplatesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateJson => $composableBuilder(
    column: $table.templateJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $RoutineCloudTemplatesOrderingComposer
    extends Composer<_$TrainingDatabase, RoutineCloudTemplates> {
  $RoutineCloudTemplatesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateJson => $composableBuilder(
    column: $table.templateJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $RoutineCloudTemplatesAnnotationComposer
    extends Composer<_$TrainingDatabase, RoutineCloudTemplates> {
  $RoutineCloudTemplatesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get routineId =>
      $composableBuilder(column: $table.routineId, builder: (column) => column);

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateJson => $composableBuilder(
    column: $table.templateJson,
    builder: (column) => column,
  );
}

class $RoutineCloudTemplatesTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          RoutineCloudTemplates,
          RoutineCloudTemplate,
          $RoutineCloudTemplatesFilterComposer,
          $RoutineCloudTemplatesOrderingComposer,
          $RoutineCloudTemplatesAnnotationComposer,
          $RoutineCloudTemplatesCreateCompanionBuilder,
          $RoutineCloudTemplatesUpdateCompanionBuilder,
          (
            RoutineCloudTemplate,
            BaseReferences<
              _$TrainingDatabase,
              RoutineCloudTemplates,
              RoutineCloudTemplate
            >,
          ),
          RoutineCloudTemplate,
          PrefetchHooks Function()
        > {
  $RoutineCloudTemplatesTableManager(
    _$TrainingDatabase db,
    RoutineCloudTemplates table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $RoutineCloudTemplatesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $RoutineCloudTemplatesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $RoutineCloudTemplatesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> routineId = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String> templateJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutineCloudTemplatesCompanion(
                ownerId: ownerId,
                routineId: routineId,
                templateId: templateId,
                templateJson: templateJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String routineId,
                required String templateId,
                required String templateJson,
                Value<int> rowid = const Value.absent(),
              }) => RoutineCloudTemplatesCompanion.insert(
                ownerId: ownerId,
                routineId: routineId,
                templateId: templateId,
                templateJson: templateJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<RoutineCloudTemplates, RoutineCloudTemplate>(
                    table,
                  ),
                  BaseReferences<
                    _$TrainingDatabase,
                    RoutineCloudTemplates,
                    RoutineCloudTemplate
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $RoutineCloudTemplatesProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      RoutineCloudTemplates,
      RoutineCloudTemplate,
      $RoutineCloudTemplatesFilterComposer,
      $RoutineCloudTemplatesOrderingComposer,
      $RoutineCloudTemplatesAnnotationComposer,
      $RoutineCloudTemplatesCreateCompanionBuilder,
      $RoutineCloudTemplatesUpdateCompanionBuilder,
      (
        RoutineCloudTemplate,
        BaseReferences<
          _$TrainingDatabase,
          RoutineCloudTemplates,
          RoutineCloudTemplate
        >,
      ),
      RoutineCloudTemplate,
      PrefetchHooks Function()
    >;
typedef $RoutineResolutionsCreateCompanionBuilder =
    RoutineResolutionsCompanion Function({
      required String ownerId,
      required String routineId,
      required int localRevision,
      required String decision,
      Value<String?> generation,
      required String cloudTemplateId,
      required String localTemplateId,
      Value<String?> copyId,
      required String archivedMutations,
      Value<int> rowid,
    });
typedef $RoutineResolutionsUpdateCompanionBuilder =
    RoutineResolutionsCompanion Function({
      Value<String> ownerId,
      Value<String> routineId,
      Value<int> localRevision,
      Value<String> decision,
      Value<String?> generation,
      Value<String> cloudTemplateId,
      Value<String> localTemplateId,
      Value<String?> copyId,
      Value<String> archivedMutations,
      Value<int> rowid,
    });

class $RoutineResolutionsFilterComposer
    extends Composer<_$TrainingDatabase, RoutineResolutions> {
  $RoutineResolutionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get decision => $composableBuilder(
    column: $table.decision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cloudTemplateId => $composableBuilder(
    column: $table.cloudTemplateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localTemplateId => $composableBuilder(
    column: $table.localTemplateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get copyId => $composableBuilder(
    column: $table.copyId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get archivedMutations => $composableBuilder(
    column: $table.archivedMutations,
    builder: (column) => ColumnFilters(column),
  );
}

class $RoutineResolutionsOrderingComposer
    extends Composer<_$TrainingDatabase, RoutineResolutions> {
  $RoutineResolutionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routineId => $composableBuilder(
    column: $table.routineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get decision => $composableBuilder(
    column: $table.decision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cloudTemplateId => $composableBuilder(
    column: $table.cloudTemplateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localTemplateId => $composableBuilder(
    column: $table.localTemplateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get copyId => $composableBuilder(
    column: $table.copyId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get archivedMutations => $composableBuilder(
    column: $table.archivedMutations,
    builder: (column) => ColumnOrderings(column),
  );
}

class $RoutineResolutionsAnnotationComposer
    extends Composer<_$TrainingDatabase, RoutineResolutions> {
  $RoutineResolutionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get routineId =>
      $composableBuilder(column: $table.routineId, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get decision =>
      $composableBuilder(column: $table.decision, builder: (column) => column);

  GeneratedColumn<String> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cloudTemplateId => $composableBuilder(
    column: $table.cloudTemplateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localTemplateId => $composableBuilder(
    column: $table.localTemplateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get copyId =>
      $composableBuilder(column: $table.copyId, builder: (column) => column);

  GeneratedColumn<String> get archivedMutations => $composableBuilder(
    column: $table.archivedMutations,
    builder: (column) => column,
  );
}

class $RoutineResolutionsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          RoutineResolutions,
          RoutineResolution,
          $RoutineResolutionsFilterComposer,
          $RoutineResolutionsOrderingComposer,
          $RoutineResolutionsAnnotationComposer,
          $RoutineResolutionsCreateCompanionBuilder,
          $RoutineResolutionsUpdateCompanionBuilder,
          (
            RoutineResolution,
            BaseReferences<
              _$TrainingDatabase,
              RoutineResolutions,
              RoutineResolution
            >,
          ),
          RoutineResolution,
          PrefetchHooks Function()
        > {
  $RoutineResolutionsTableManager(
    _$TrainingDatabase db,
    RoutineResolutions table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $RoutineResolutionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $RoutineResolutionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $RoutineResolutionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> routineId = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String> decision = const Value.absent(),
                Value<String?> generation = const Value.absent(),
                Value<String> cloudTemplateId = const Value.absent(),
                Value<String> localTemplateId = const Value.absent(),
                Value<String?> copyId = const Value.absent(),
                Value<String> archivedMutations = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RoutineResolutionsCompanion(
                ownerId: ownerId,
                routineId: routineId,
                localRevision: localRevision,
                decision: decision,
                generation: generation,
                cloudTemplateId: cloudTemplateId,
                localTemplateId: localTemplateId,
                copyId: copyId,
                archivedMutations: archivedMutations,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String routineId,
                required int localRevision,
                required String decision,
                Value<String?> generation = const Value.absent(),
                required String cloudTemplateId,
                required String localTemplateId,
                Value<String?> copyId = const Value.absent(),
                required String archivedMutations,
                Value<int> rowid = const Value.absent(),
              }) => RoutineResolutionsCompanion.insert(
                ownerId: ownerId,
                routineId: routineId,
                localRevision: localRevision,
                decision: decision,
                generation: generation,
                cloudTemplateId: cloudTemplateId,
                localTemplateId: localTemplateId,
                copyId: copyId,
                archivedMutations: archivedMutations,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<RoutineResolutions, RoutineResolution>(table),
                  BaseReferences<
                    _$TrainingDatabase,
                    RoutineResolutions,
                    RoutineResolution
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $RoutineResolutionsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      RoutineResolutions,
      RoutineResolution,
      $RoutineResolutionsFilterComposer,
      $RoutineResolutionsOrderingComposer,
      $RoutineResolutionsAnnotationComposer,
      $RoutineResolutionsCreateCompanionBuilder,
      $RoutineResolutionsUpdateCompanionBuilder,
      (
        RoutineResolution,
        BaseReferences<
          _$TrainingDatabase,
          RoutineResolutions,
          RoutineResolution
        >,
      ),
      RoutineResolution,
      PrefetchHooks Function()
    >;
typedef $EntryPreferencesCreateCompanionBuilder =
    EntryPreferencesCompanion Function({
      required String ownerId,
      required int localRevision,
      Value<String?> unit,
      Value<String?> effortScale,
      Value<String?> focus,
      Value<int> rowid,
    });
typedef $EntryPreferencesUpdateCompanionBuilder =
    EntryPreferencesCompanion Function({
      Value<String> ownerId,
      Value<int> localRevision,
      Value<String?> unit,
      Value<String?> effortScale,
      Value<String?> focus,
      Value<int> rowid,
    });

final class $EntryPreferencesReferences
    extends
        BaseReferences<_$TrainingDatabase, EntryPreferences, EntryPreference> {
  $EntryPreferencesReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalIdentity _ownerIdTable(_$TrainingDatabase db) => db.localIdentity
      .createAlias('entry_preferences__owner_id__local_identity__owner_id');

  $LocalIdentityProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalIdentityTableManager(
      $_db,
      $_db.localIdentity,
    ).filter((f) => f.ownerId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $EntryPreferencesFilterComposer
    extends Composer<_$TrainingDatabase, EntryPreferences> {
  $EntryPreferencesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get effortScale => $composableBuilder(
    column: $table.effortScale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get focus => $composableBuilder(
    column: $table.focus,
    builder: (column) => ColumnFilters(column),
  );

  $LocalIdentityFilterComposer get ownerId {
    final $LocalIdentityFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityFilterComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $EntryPreferencesOrderingComposer
    extends Composer<_$TrainingDatabase, EntryPreferences> {
  $EntryPreferencesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effortScale => $composableBuilder(
    column: $table.effortScale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get focus => $composableBuilder(
    column: $table.focus,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalIdentityOrderingComposer get ownerId {
    final $LocalIdentityOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityOrderingComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $EntryPreferencesAnnotationComposer
    extends Composer<_$TrainingDatabase, EntryPreferences> {
  $EntryPreferencesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get effortScale => $composableBuilder(
    column: $table.effortScale,
    builder: (column) => column,
  );

  GeneratedColumn<String> get focus =>
      $composableBuilder(column: $table.focus, builder: (column) => column);

  $LocalIdentityAnnotationComposer get ownerId {
    final $LocalIdentityAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityAnnotationComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $EntryPreferencesTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          EntryPreferences,
          EntryPreference,
          $EntryPreferencesFilterComposer,
          $EntryPreferencesOrderingComposer,
          $EntryPreferencesAnnotationComposer,
          $EntryPreferencesCreateCompanionBuilder,
          $EntryPreferencesUpdateCompanionBuilder,
          (EntryPreference, $EntryPreferencesReferences),
          EntryPreference,
          PrefetchHooks Function({bool ownerId})
        > {
  $EntryPreferencesTableManager(_$TrainingDatabase db, EntryPreferences table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $EntryPreferencesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $EntryPreferencesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $EntryPreferencesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> unit = const Value.absent(),
                Value<String?> effortScale = const Value.absent(),
                Value<String?> focus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntryPreferencesCompanion(
                ownerId: ownerId,
                localRevision: localRevision,
                unit: unit,
                effortScale: effortScale,
                focus: focus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required int localRevision,
                Value<String?> unit = const Value.absent(),
                Value<String?> effortScale = const Value.absent(),
                Value<String?> focus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntryPreferencesCompanion.insert(
                ownerId: ownerId,
                localRevision: localRevision,
                unit: unit,
                effortScale: effortScale,
                focus: focus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<EntryPreferences, EntryPreference>(table),
                  $EntryPreferencesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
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
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $EntryPreferencesReferences
                            ._ownerIdTable(db),
                        referencedColumn: $EntryPreferencesReferences
                            ._ownerIdTable(db)
                            .ownerId,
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

typedef $EntryPreferencesProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      EntryPreferences,
      EntryPreference,
      $EntryPreferencesFilterComposer,
      $EntryPreferencesOrderingComposer,
      $EntryPreferencesAnnotationComposer,
      $EntryPreferencesCreateCompanionBuilder,
      $EntryPreferencesUpdateCompanionBuilder,
      (EntryPreference, $EntryPreferencesReferences),
      EntryPreference,
      PrefetchHooks Function({bool ownerId})
    >;
typedef $WorkoutResolutionsCreateCompanionBuilder =
    WorkoutResolutionsCompanion Function({
      required String mutationId,
      required String sessionId,
      required String requestBody,
      required int localSeq,
      required String state,
      Value<String?> archivedOutbox,
      Value<String?> errorCode,
      Value<int> rowid,
    });
typedef $WorkoutResolutionsUpdateCompanionBuilder =
    WorkoutResolutionsCompanion Function({
      Value<String> mutationId,
      Value<String> sessionId,
      Value<String> requestBody,
      Value<int> localSeq,
      Value<String> state,
      Value<String?> archivedOutbox,
      Value<String?> errorCode,
      Value<int> rowid,
    });

final class $WorkoutResolutionsReferences
    extends
        BaseReferences<
          _$TrainingDatabase,
          WorkoutResolutions,
          WorkoutResolution
        > {
  $WorkoutResolutionsReferences(super.$_db, super.$_table, super.$_typedResult);

  static Sessions _sessionIdTable(_$TrainingDatabase db) =>
      db.sessions.createAlias('workout_resolutions__session_id__sessions__id');

  $SessionsProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $SessionsTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $WorkoutResolutionsFilterComposer
    extends Composer<_$TrainingDatabase, WorkoutResolutions> {
  $WorkoutResolutionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestBody => $composableBuilder(
    column: $table.requestBody,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localSeq => $composableBuilder(
    column: $table.localSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get archivedOutbox => $composableBuilder(
    column: $table.archivedOutbox,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnFilters(column),
  );

  $SessionsFilterComposer get sessionId {
    final $SessionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutResolutionsOrderingComposer
    extends Composer<_$TrainingDatabase, WorkoutResolutions> {
  $WorkoutResolutionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestBody => $composableBuilder(
    column: $table.requestBody,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localSeq => $composableBuilder(
    column: $table.localSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get archivedOutbox => $composableBuilder(
    column: $table.archivedOutbox,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnOrderings(column),
  );

  $SessionsOrderingComposer get sessionId {
    final $SessionsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutResolutionsAnnotationComposer
    extends Composer<_$TrainingDatabase, WorkoutResolutions> {
  $WorkoutResolutionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mutationId => $composableBuilder(
    column: $table.mutationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get requestBody => $composableBuilder(
    column: $table.requestBody,
    builder: (column) => column,
  );

  GeneratedColumn<int> get localSeq =>
      $composableBuilder(column: $table.localSeq, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get archivedOutbox => $composableBuilder(
    column: $table.archivedOutbox,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorCode =>
      $composableBuilder(column: $table.errorCode, builder: (column) => column);

  $SessionsAnnotationComposer get sessionId {
    final $SessionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $SessionsAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutResolutionsTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          WorkoutResolutions,
          WorkoutResolution,
          $WorkoutResolutionsFilterComposer,
          $WorkoutResolutionsOrderingComposer,
          $WorkoutResolutionsAnnotationComposer,
          $WorkoutResolutionsCreateCompanionBuilder,
          $WorkoutResolutionsUpdateCompanionBuilder,
          (WorkoutResolution, $WorkoutResolutionsReferences),
          WorkoutResolution,
          PrefetchHooks Function({bool sessionId})
        > {
  $WorkoutResolutionsTableManager(
    _$TrainingDatabase db,
    WorkoutResolutions table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutResolutionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutResolutionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutResolutionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mutationId = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> requestBody = const Value.absent(),
                Value<int> localSeq = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> archivedOutbox = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutResolutionsCompanion(
                mutationId: mutationId,
                sessionId: sessionId,
                requestBody: requestBody,
                localSeq: localSeq,
                state: state,
                archivedOutbox: archivedOutbox,
                errorCode: errorCode,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mutationId,
                required String sessionId,
                required String requestBody,
                required int localSeq,
                required String state,
                Value<String?> archivedOutbox = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutResolutionsCompanion.insert(
                mutationId: mutationId,
                sessionId: sessionId,
                requestBody: requestBody,
                localSeq: localSeq,
                state: state,
                archivedOutbox: archivedOutbox,
                errorCode: errorCode,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutResolutions, WorkoutResolution>(table),
                  $WorkoutResolutionsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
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
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $WorkoutResolutionsReferences
                            ._sessionIdTable(db),
                        referencedColumn: $WorkoutResolutionsReferences
                            ._sessionIdTable(db)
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

typedef $WorkoutResolutionsProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      WorkoutResolutions,
      WorkoutResolution,
      $WorkoutResolutionsFilterComposer,
      $WorkoutResolutionsOrderingComposer,
      $WorkoutResolutionsAnnotationComposer,
      $WorkoutResolutionsCreateCompanionBuilder,
      $WorkoutResolutionsUpdateCompanionBuilder,
      (WorkoutResolution, $WorkoutResolutionsReferences),
      WorkoutResolution,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $AccountTrainingPreferencesCreateCompanionBuilder =
    AccountTrainingPreferencesCompanion Function({
      required String ownerId,
      Value<String?> cloud,
      Value<String?> pendingBody,
      Value<int> conflicted,
      Value<int> discover,
      Value<int> useAccount,
      Value<int> rowid,
    });
typedef $AccountTrainingPreferencesUpdateCompanionBuilder =
    AccountTrainingPreferencesCompanion Function({
      Value<String> ownerId,
      Value<String?> cloud,
      Value<String?> pendingBody,
      Value<int> conflicted,
      Value<int> discover,
      Value<int> useAccount,
      Value<int> rowid,
    });

final class $AccountTrainingPreferencesReferences
    extends
        BaseReferences<
          _$TrainingDatabase,
          AccountTrainingPreferences,
          AccountTrainingPreference
        > {
  $AccountTrainingPreferencesReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static LocalIdentity _ownerIdTable(_$TrainingDatabase db) =>
      db.localIdentity.createAlias(
        'account_training_preferences__owner_id__local_identity__owner_id',
      );

  $LocalIdentityProcessedTableManager get ownerId {
    final $_column = $_itemColumn<String>('owner_id')!;

    final manager = $LocalIdentityTableManager(
      $_db,
      $_db.localIdentity,
    ).filter((f) => f.ownerId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $AccountTrainingPreferencesFilterComposer
    extends Composer<_$TrainingDatabase, AccountTrainingPreferences> {
  $AccountTrainingPreferencesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cloud => $composableBuilder(
    column: $table.cloud,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pendingBody => $composableBuilder(
    column: $table.pendingBody,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get conflicted => $composableBuilder(
    column: $table.conflicted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discover => $composableBuilder(
    column: $table.discover,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get useAccount => $composableBuilder(
    column: $table.useAccount,
    builder: (column) => ColumnFilters(column),
  );

  $LocalIdentityFilterComposer get ownerId {
    final $LocalIdentityFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityFilterComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $AccountTrainingPreferencesOrderingComposer
    extends Composer<_$TrainingDatabase, AccountTrainingPreferences> {
  $AccountTrainingPreferencesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cloud => $composableBuilder(
    column: $table.cloud,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pendingBody => $composableBuilder(
    column: $table.pendingBody,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get conflicted => $composableBuilder(
    column: $table.conflicted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discover => $composableBuilder(
    column: $table.discover,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get useAccount => $composableBuilder(
    column: $table.useAccount,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalIdentityOrderingComposer get ownerId {
    final $LocalIdentityOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityOrderingComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $AccountTrainingPreferencesAnnotationComposer
    extends Composer<_$TrainingDatabase, AccountTrainingPreferences> {
  $AccountTrainingPreferencesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cloud =>
      $composableBuilder(column: $table.cloud, builder: (column) => column);

  GeneratedColumn<String> get pendingBody => $composableBuilder(
    column: $table.pendingBody,
    builder: (column) => column,
  );

  GeneratedColumn<int> get conflicted => $composableBuilder(
    column: $table.conflicted,
    builder: (column) => column,
  );

  GeneratedColumn<int> get discover =>
      $composableBuilder(column: $table.discover, builder: (column) => column);

  GeneratedColumn<int> get useAccount => $composableBuilder(
    column: $table.useAccount,
    builder: (column) => column,
  );

  $LocalIdentityAnnotationComposer get ownerId {
    final $LocalIdentityAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerId,
      referencedTable: $db.localIdentity,
      getReferencedColumn: (t) => t.ownerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalIdentityAnnotationComposer(
            $db: $db,
            $table: $db.localIdentity,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $AccountTrainingPreferencesTableManager
    extends
        RootTableManager<
          _$TrainingDatabase,
          AccountTrainingPreferences,
          AccountTrainingPreference,
          $AccountTrainingPreferencesFilterComposer,
          $AccountTrainingPreferencesOrderingComposer,
          $AccountTrainingPreferencesAnnotationComposer,
          $AccountTrainingPreferencesCreateCompanionBuilder,
          $AccountTrainingPreferencesUpdateCompanionBuilder,
          (AccountTrainingPreference, $AccountTrainingPreferencesReferences),
          AccountTrainingPreference,
          PrefetchHooks Function({bool ownerId})
        > {
  $AccountTrainingPreferencesTableManager(
    _$TrainingDatabase db,
    AccountTrainingPreferences table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AccountTrainingPreferencesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AccountTrainingPreferencesOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $AccountTrainingPreferencesAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String?> cloud = const Value.absent(),
                Value<String?> pendingBody = const Value.absent(),
                Value<int> conflicted = const Value.absent(),
                Value<int> discover = const Value.absent(),
                Value<int> useAccount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountTrainingPreferencesCompanion(
                ownerId: ownerId,
                cloud: cloud,
                pendingBody: pendingBody,
                conflicted: conflicted,
                discover: discover,
                useAccount: useAccount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                Value<String?> cloud = const Value.absent(),
                Value<String?> pendingBody = const Value.absent(),
                Value<int> conflicted = const Value.absent(),
                Value<int> discover = const Value.absent(),
                Value<int> useAccount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountTrainingPreferencesCompanion.insert(
                ownerId: ownerId,
                cloud: cloud,
                pendingBody: pendingBody,
                conflicted: conflicted,
                discover: discover,
                useAccount: useAccount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    AccountTrainingPreferences,
                    AccountTrainingPreference
                  >(table),
                  $AccountTrainingPreferencesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ownerId = false}) {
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
                    if (ownerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerId,
                        referencedTable: $AccountTrainingPreferencesReferences
                            ._ownerIdTable(db),
                        referencedColumn: $AccountTrainingPreferencesReferences
                            ._ownerIdTable(db)
                            .ownerId,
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

typedef $AccountTrainingPreferencesProcessedTableManager =
    ProcessedTableManager<
      _$TrainingDatabase,
      AccountTrainingPreferences,
      AccountTrainingPreference,
      $AccountTrainingPreferencesFilterComposer,
      $AccountTrainingPreferencesOrderingComposer,
      $AccountTrainingPreferencesAnnotationComposer,
      $AccountTrainingPreferencesCreateCompanionBuilder,
      $AccountTrainingPreferencesUpdateCompanionBuilder,
      (AccountTrainingPreference, $AccountTrainingPreferencesReferences),
      AccountTrainingPreference,
      PrefetchHooks Function({bool ownerId})
    >;

class $TrainingDatabaseManager {
  final _$TrainingDatabase _db;
  $TrainingDatabaseManager(this._db);
  $LocalIdentityTableManager get localIdentity =>
      $LocalIdentityTableManager(_db, _db.localIdentity);
  $SessionsTableManager get sessions =>
      $SessionsTableManager(_db, _db.sessions);
  $WorkoutNotesTableManager get workoutNotes =>
      $WorkoutNotesTableManager(_db, _db.workoutNotes);
  $WorkoutNoteSyncTableManager get workoutNoteSync =>
      $WorkoutNoteSyncTableManager(_db, _db.workoutNoteSync);
  $ExercisesTableManager get exercises =>
      $ExercisesTableManager(_db, _db.exercises);
  $WorkoutSetsTableManager get workoutSets =>
      $WorkoutSetsTableManager(_db, _db.workoutSets);
  $LocalObservationsTableManager get localObservations =>
      $LocalObservationsTableManager(_db, _db.localObservations);
  $OutboxTableManager get outbox => $OutboxTableManager(_db, _db.outbox);
  $ShadowsTableManager get shadows => $ShadowsTableManager(_db, _db.shadows);
  $DraftsTableManager get drafts => $DraftsTableManager(_db, _db.drafts);
  $RestTimersTableManager get restTimers =>
      $RestTimersTableManager(_db, _db.restTimers);
  $RetiredIdsTableManager get retiredIds =>
      $RetiredIdsTableManager(_db, _db.retiredIds);
  $SyncMetadataTableManager get syncMetadata =>
      $SyncMetadataTableManager(_db, _db.syncMetadata);
  $BootstrapStageTableManager get bootstrapStage =>
      $BootstrapStageTableManager(_db, _db.bootstrapStage);
  $BootstrapPagesTableManager get bootstrapPages =>
      $BootstrapPagesTableManager(_db, _db.bootstrapPages);
  $RecoveryStateTableManager get recoveryState =>
      $RecoveryStateTableManager(_db, _db.recoveryState);
  $HistoricalReceiptsTableManager get historicalReceipts =>
      $HistoricalReceiptsTableManager(_db, _db.historicalReceipts);
  $WorkoutTemplatesTableManager get workoutTemplates =>
      $WorkoutTemplatesTableManager(_db, _db.workoutTemplates);
  $RoutinesTableManager get routines =>
      $RoutinesTableManager(_db, _db.routines);
  $RoutineStartsTableManager get routineStarts =>
      $RoutineStartsTableManager(_db, _db.routineStarts);
  $RoutineDeletionsTableManager get routineDeletions =>
      $RoutineDeletionsTableManager(_db, _db.routineDeletions);
  $CustomExerciseDefinitionsTableManager get customExerciseDefinitions =>
      $CustomExerciseDefinitionsTableManager(
        _db,
        _db.customExerciseDefinitions,
      );
  $RoutineSyncStateTableManager get routineSyncState =>
      $RoutineSyncStateTableManager(_db, _db.routineSyncState);
  $RoutineMutationsTableManager get routineMutations =>
      $RoutineMutationsTableManager(_db, _db.routineMutations);
  $RoutineCloudTemplatesTableManager get routineCloudTemplates =>
      $RoutineCloudTemplatesTableManager(_db, _db.routineCloudTemplates);
  $RoutineResolutionsTableManager get routineResolutions =>
      $RoutineResolutionsTableManager(_db, _db.routineResolutions);
  $EntryPreferencesTableManager get entryPreferences =>
      $EntryPreferencesTableManager(_db, _db.entryPreferences);
  $WorkoutResolutionsTableManager get workoutResolutions =>
      $WorkoutResolutionsTableManager(_db, _db.workoutResolutions);
  $AccountTrainingPreferencesTableManager get accountTrainingPreferences =>
      $AccountTrainingPreferencesTableManager(
        _db,
        _db.accountTrainingPreferences,
      );
}
