import 'package:cloud_firestore/cloud_firestore.dart';

enum CheckpointStatus { open, closed, crowded }

extension CheckpointStatusExtension on CheckpointStatus {
  String get label {
    switch (this) {
      case CheckpointStatus.open:
        return 'Open';
      case CheckpointStatus.closed:
        return 'Closed';
      case CheckpointStatus.crowded:
        return 'Crowded';
    }
  }

  String get emoji {
    switch (this) {
      case CheckpointStatus.open:
        return '🟢';
      case CheckpointStatus.closed:
        return '🔴';
      case CheckpointStatus.crowded:
        return '🟡';
    }
  }
}

CheckpointStatus statusFromString(String s) {
  switch (s.toLowerCase()) {
    case 'closed':
      return CheckpointStatus.closed;
    case 'crowded':
      return CheckpointStatus.crowded;
    default:
      return CheckpointStatus.open;
  }
}

class Checkpoint {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final CheckpointStatus entranceStatus;
  final CheckpointStatus exitStatus;
  final String lastUpdatedBy;
  final DateTime lastUpdatedAt;

  const Checkpoint({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.entranceStatus,
    required this.exitStatus,
    required this.lastUpdatedBy,
    required this.lastUpdatedAt,
  });

  factory Checkpoint.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Checkpoint(
      id: doc.id,
      name: data['name'] ?? '',
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      entranceStatus: statusFromString(data['entranceStatus'] ?? 'open'),
      exitStatus: statusFromString(data['exitStatus'] ?? 'open'),
      lastUpdatedBy: data['lastUpdatedBy'] ?? '',
      lastUpdatedAt:
          (data['lastUpdatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'entranceStatus': entranceStatus.name,
      'exitStatus': exitStatus.name,
      'lastUpdatedBy': lastUpdatedBy,
      'lastUpdatedAt': Timestamp.fromDate(lastUpdatedAt),
    };
  }
}

class StatusHistoryEntry {
  final String id;
  final String direction; // 'entrance' or 'exit'
  final CheckpointStatus status;
  final String updatedBy;
  final DateTime updatedAt;

  const StatusHistoryEntry({
    required this.id,
    required this.direction,
    required this.status,
    required this.updatedBy,
    required this.updatedAt,
  });

  factory StatusHistoryEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StatusHistoryEntry(
      id: doc.id,
      direction: data['direction'] ?? 'entrance',
      status: statusFromString(data['status'] ?? 'open'),
      updatedBy: data['updatedBy'] ?? '',
      updatedAt:
          (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'direction': direction,
      'status': status.name,
      'updatedBy': updatedBy,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

class AppUser {
  final String uid;
  final String email;
  final String displayName;
  final String photoURL;
  final bool isAdmin;

  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.photoURL,
    required this.isAdmin,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      email: data['email'] ?? '',
      displayName: data['displayName'] ?? '',
      photoURL: data['photoURL'] ?? '',
      isAdmin: data['isAdmin'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'photoURL': photoURL,
      'isAdmin': isAdmin,
    };
  }
}
