import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/search_result.dart';

class SearchService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Calls the `search_all` RPC function.
  /// Returns a list of SearchResult and a total count (if needed).
  Future<List<SearchResult>> search({
    required String query,
    String filter = 'all',
    int page = 1,
    int limit = 20,
    bool includeArchived = false,
  }) async {
    if (query.trim().isEmpty) {
      return [];
    }

    try {
      final response = await _supabase.rpc(
        'search_all',
        params: {
          'search_query': query.trim(),
          'filter_type': filter,
          'page_size': limit,
          'page_number': page,
          'include_archived': includeArchived,
        },
      );

      if (response == null) return [];
      final List data = response as List;
      return data.map((json) => SearchResult.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ SearchService.search error: $e');
      rethrow;
    }
  }
}