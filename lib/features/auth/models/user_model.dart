class UserModel {
  final String id;
  final String? nickname;
  final String? thumbnailImage;

  UserModel({required this.id, this.nickname, this.thumbnailImage});

  factory UserModel.fromKakaoUser(Map<String, dynamic> properties) {
    return UserModel(
      id: properties['id'].toString(),
      nickname: properties['nickname'],
      thumbnailImage: properties['thumbnail_image'],
    );
  }
}
