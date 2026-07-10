import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/category.dart';

class CategoryService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ─── Fetch categories ─────────────────────────────────────────────
  Future<List<Category>> fetchCategories({bool includeArchived = false}) async {
    try {
      var query = _supabase
          .from('categories')
          .select();
      if (!includeArchived) {
        query = query.eq('is_archived', false);
      }
      final response = await query.order('name');
      return (response as List).map((json) => Category.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ fetchCategories error: $e');
      rethrow;
    }
  }

  // ─── Create category ──────────────────────────────────────────────
  Future<Category> createCategory(Category category) async {
    try {
      final response = await _supabase
          .from('categories')
          .insert(category.toJson())
          .select()
          .single();
      debugPrint('✅ Category created: ${category.name}');
      return Category.fromJson(response);
    } catch (e) {
      debugPrint('❌ createCategory error: $e');
      rethrow;
    }
  }

  // ─── Update category ──────────────────────────────────────────────
  Future<Category> updateCategory(Category category) async {
    try {
      final response = await _supabase
          .from('categories')
          .update(category.toJson())
          .eq('id', category.id)
          .select()
          .single();
      debugPrint('✅ Category updated: ${category.name}');
      return Category.fromJson(response);
    } catch (e) {
      debugPrint('❌ updateCategory error: $e');
      rethrow;
    }
  }

  // ─── Archive category ─────────────────────────────────────────────
  Future<Category> archiveCategory(String id) async {
    try {
      final response = await _supabase
          .from('categories')
          .update({'is_archived': true})
          .eq('id', id)
          .select()
          .single();
      debugPrint('✅ Category archived: $id');
      return Category.fromJson(response);
    } catch (e) {
      debugPrint('❌ archiveCategory error: $e');
      rethrow;
    }
  }

  // ─── Unarchive category ───────────────────────────────────────────
  Future<Category> unarchiveCategory(String id) async {
    try {
      final response = await _supabase
          .from('categories')
          .update({'is_archived': false})
          .eq('id', id)
          .select()
          .single();
      debugPrint('✅ Category unarchived: $id');
      return Category.fromJson(response);
    } catch (e) {
      debugPrint('❌ unarchiveCategory error: $e');
      rethrow;
    }
  }

  // ─── Delete category ──────────────────────────────────────────────
  Future<void> deleteCategory(String id) async {
    try {
      await _supabase.from('categories').delete().eq('id', id);
      debugPrint('✅ Category deleted: $id');
    } catch (e) {
      debugPrint('❌ deleteCategory error: $e');
      rethrow;
    }
  }
}