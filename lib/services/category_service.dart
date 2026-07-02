import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/category .dart';


class CategoryService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Category>> fetchCategories() async {
    final response = await _supabase
        .from('categories')
        .select()
        .order('name');
    return (response as List).map((json) => Category.fromJson(json)).toList();
  }

  Future<Category> createCategory(Category category) async {
    final response = await _supabase
        .from('categories')
        .insert(category.toJson())
        .select()
        .single();
    return Category.fromJson(response);
  }

  Future<Category> updateCategory(Category category) async {
    final response = await _supabase
        .from('categories')
        .update(category.toJson())
        .eq('id', category.id)
        .select()
        .single();
    return Category.fromJson(response);
  }

  Future<void> deleteCategory(String id) async {
    await _supabase.from('categories').delete().eq('id', id);
  }
}