import 'staff_field_storage.dart';

/// Queued staff action types for offline retry (S9.3).
abstract final class PendingStaffActionType {
  static const statusUpdate = 'status_update';
  static const photoUpload = 'photo_upload';
  static const noteCreate = 'note_create';
  static const inspectionResult = 'inspection_result';
}

/// Queued staff action for offline sync.
class PendingStaffAction {
  const PendingStaffAction({
    required this.id,
    required this.actionType,
    required this.entityType,
    required this.entityId,
    required this.payload,
    required this.createdAt,
    this.retryCount = 0,
  });

  final String id;
  final String actionType;
  final String entityType;
  final String entityId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int retryCount;

  PendingStaffAction copyWith({int? retryCount}) {
    return PendingStaffAction(
      id: id,
      actionType: actionType,
      entityType: entityType,
      entityId: entityId,
      payload: payload,
      createdAt: createdAt,
      retryCount: retryCount ?? this.retryCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'action_type': actionType,
        'entity_type': entityType,
        'entity_id': entityId,
        'payload': payload,
        'created_at': createdAt.toIso8601String(),
        'retry_count': retryCount,
      };

  factory PendingStaffAction.fromJson(Map<String, dynamic> json) {
    return PendingStaffAction(
      id: json['id'] as String,
      actionType: json['action_type'] as String,
      entityType: json['entity_type'] as String,
      entityId: json['entity_id'] as String,
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      createdAt: DateTime.parse(json['created_at'] as String),
      retryCount: json['retry_count'] as int? ?? 0,
    );
  }
}

/// Persistent pending queue with in-memory cache.
class PendingStaffActionQueue {
  PendingStaffActionQueue(this._storage);

  final StaffFieldStorage _storage;
  List<PendingStaffAction> _items = [];
  var _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _items = await _storage.readPendingActions();
    _loaded = true;
  }

  List<PendingStaffAction> get items => List.unmodifiable(_items);

  Future<void> enqueue(PendingStaffAction action) async {
    await _ensureLoaded();
    _items = [..._items.where((a) => a.id != action.id), action];
    await _storage.writePendingActions(_items);
  }

  Future<void> remove(String id) async {
    await _ensureLoaded();
    _items = _items.where((a) => a.id != id).toList();
    await _storage.writePendingActions(_items);
  }

  Future<void> replaceAll(List<PendingStaffAction> actions) async {
    _items = actions;
    _loaded = true;
    await _storage.writePendingActions(_items);
  }

  Future<void> reload() async {
    _items = await _storage.readPendingActions();
    _loaded = true;
  }
}
