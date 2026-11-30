import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  final String uid;
  final String email;
  final String displayName;
  final String photoUrl;
  final bool isAnonymous;

  const AuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.photoUrl,
    this.isAnonymous = false,
  });

  static const empty = AuthUser(
    uid: '',
    email: '',
    displayName: '',
    photoUrl: '',
    isAnonymous: true,
  );

  bool get isEmpty => uid.isEmpty;

  @override
  List<Object?> get props => [uid, email, displayName, photoUrl, isAnonymous];
}
