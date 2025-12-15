class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final String? status;
  final DateTime? lastSeen;
  final bool isOnline;

  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.status,
    this.lastSeen,
    this.isOnline = false,
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'status': status,
      'lastSeen': lastSeen?.toIso8601String(),
      'isOnline': isOnline,
    };
  }

  // Create from Firestore document
  factory UserModel.fromMap(Map<String, dynamic> map) {
    DateTime? parsedLastSeen;
    if (map['lastSeen'] != null) {
      try {
        // Handle both String and Timestamp from Firestore
        if (map['lastSeen'] is String) {
          parsedLastSeen = DateTime.parse(map['lastSeen']);
        } else if (map['lastSeen'] is DateTime) {
          parsedLastSeen = map['lastSeen'];
        } else {
          // Handle Firestore Timestamp
          parsedLastSeen = (map['lastSeen'] as dynamic).toDate();
        }
      } catch (e) {
        parsedLastSeen = DateTime.now();
      }
    }

    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      displayName: map['displayName'] ?? '',
      photoUrl: map['photoUrl'],
      status: map['status'],
      lastSeen: parsedLastSeen,
      isOnline: map['isOnline'] ?? false,
    );
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
    String? status,
    DateTime? lastSeen,
    bool? isOnline,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      status: status ?? this.status,
      lastSeen: lastSeen ?? this.lastSeen,
      isOnline: isOnline ?? this.isOnline,
    );
  }
}
