import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/repositories.dart';
import 'firestore_refs.dart';

class AuthRepositoryFirebase implements AuthRepository {
  AuthRepositoryFirebase({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  Stream<AppUser?> watchCurrentUser() => _auth.authStateChanges().asyncMap(
        (User? u) async => u == null ? null : _profile(u.uid),
      );

  @override
  Future<AppUser?> currentUser() async {
    final User? signedIn = _auth.currentUser;
    if (signedIn == null) return null;

    final AppUser? user = await _profile(signedIn.uid);
    if (user == null || !user.isActive) {
      await _auth.signOut();
      return null;
    }
    return user;
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final String cleanEmail = email.trim().toLowerCase();

    final UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AppException(
        e.code == 'email-already-in-use' ? 'email_taken' : e.code,
        e.message,
      );
    }

    final AppUser user = AppUser(
      id: credential.user!.uid,
      name: name.trim(),
      email: cleanEmail,
      role: role,
      createdAt: DateTime.now(),
    );

    await db.collection(Collections.users).doc(user.id).set(user.toMap());
    await credential.user!.updateDisplayName(user.name);
    return user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AppException('invalid_credentials', e.message);
    }

    final AppUser? user = await _profile(_auth.currentUser!.uid);
    if (user == null) throw AppException('invalid_credentials');

    if (!user.isActive) {
      await _auth.signOut();
      throw AppException('account_disabled');
    }
    return user;
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> requestPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on FirebaseAuthException {
      return;
    }
  }

  @override
  Future<void> deleteAccount(String userId) async {
    for (final String collection in Collections.ownedByUser) {
      await _deleteOwned(collection, userId);
    }

    await _deleteWhere(Collections.appointments, 'student_id', userId);
    await _deleteWhere(Collections.appointments, 'counsellor_id', userId);
    await _deleteWhere(Collections.moodShares, 'student_id', userId);
    await _deleteWhere(Collections.moodShares, 'counsellor_id', userId);

    await db.collection(Collections.users).doc(userId).delete();

    await _auth.currentUser?.delete();
  }

  Future<void> _deleteOwned(String collection, String userId) =>
      _deleteWhere(collection, 'user_id', userId);

  Future<void> _deleteWhere(
    String collection,
    String field,
    String value,
  ) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await db
        .collection(collection)
        .where(field, isEqualTo: value)
        .get();
    if (snap.docs.isEmpty) return;

    final WriteBatch batch = db.batch();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Future<AppUser?> _profile(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> doc =
        await db.collection(Collections.users).doc(uid).get();
    final Map<String, dynamic>? data = doc.data();
    return data == null ? null : AppUser.fromMap(data);
  }
}
