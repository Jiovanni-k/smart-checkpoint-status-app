import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/checkpoint_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<List<Checkpoint>> get checkpointsStream {
    return _firestore.collection('checkpoints').snapshots().map(
          (snapshot) =>
              snapshot.docs.map(Checkpoint.fromFirestore).toList(),
        );
  }

  Future<void> addCheckpoint({
    required String name,
    required double latitude,
    required double longitude,
  }) async {
    final user = _auth.currentUser;
    await _firestore.collection('checkpoints').add({
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'entranceStatus': CheckpointStatus.open.name,
      'exitStatus': CheckpointStatus.open.name,
      'lastUpdatedBy': user?.email ?? '',
      'lastUpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteCheckpoint(String checkpointId) async {
    await _firestore.collection('checkpoints').doc(checkpointId).delete();
  }

  Future<void> updateStatus({
    required String checkpointId,
    required String direction,
    required CheckpointStatus status,
  }) async {
    final user = _auth.currentUser;
    final field =
        direction == 'entrance' ? 'entranceStatus' : 'exitStatus';

    await _firestore
        .collection('checkpoints')
        .doc(checkpointId)
        .update({
      field: status.name,
      'lastUpdatedBy': user?.email ?? '',
      'lastUpdatedAt': FieldValue.serverTimestamp(),
    });

    await _logStatusHistory(
      checkpointId: checkpointId,
      direction: direction,
      status: status,
      updatedBy: user?.email ?? '',
    );
  }

  // Standout feature: every status change is stored in a history subcollection
  Future<void> _logStatusHistory({
    required String checkpointId,
    required String direction,
    required CheckpointStatus status,
    required String updatedBy,
  }) async {
    await _firestore
        .collection('checkpoints')
        .doc(checkpointId)
        .collection('history')
        .add({
      'direction': direction,
      'status': status.name,
      'updatedBy': updatedBy,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<StatusHistoryEntry>> getHistoryStream(String checkpointId) {
    return _firestore
        .collection('checkpoints')
        .doc(checkpointId)
        .collection('history')
        .orderBy('updatedAt', descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(StatusHistoryEntry.fromFirestore).toList());
  }
}
