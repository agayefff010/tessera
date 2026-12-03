import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/models/auth_user.dart';

void main() {
  test('AuthUser parses Google backend profile fields', () {
    final user = AuthUser.fromJson({
      '_id': '660111222333444555666777',
      'name': 'Əli Məmmədov',
      'email': 'ali@gmail.com',
      'role': 'USER',
      'avatar': 'https://lh3.googleusercontent.com/a/example',
    });

    expect(user.id, '660111222333444555666777');
    expect(user.name, 'Əli Məmmədov');
    expect(user.email, 'ali@gmail.com');
    expect(user.role, 'USER');
    expect(user.avatar, 'https://lh3.googleusercontent.com/a/example');
  });

  test('AuthUser remains compatible with profiles without an avatar', () {
    final user = AuthUser.fromJson({
      'id': 'user-id',
      'name': 'Existing user',
      'email': 'user@example.com',
    });

    expect(user.id, 'user-id');
    expect(user.avatar, isNull);
  });
}
