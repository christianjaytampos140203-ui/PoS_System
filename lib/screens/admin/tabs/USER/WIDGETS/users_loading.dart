// lib/admin/users/widgets/states/users_loading.dart
import 'package:flutter/material.dart';

class UsersLoading extends StatelessWidget {
  const UsersLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}