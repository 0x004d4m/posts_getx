import 'package:get/get.dart';
import '../../../core/config/app_config.dart';
import '../models/post.dart';
import '../services/posts_api_service.dart';

/// GetX Controller for managing posts state and business logic
/// 
/// Responsibilities:
/// - Load initial posts
/// - Handle search with query
/// - Load more posts (pagination)
/// - Handle errors and retry
class PostsController extends GetxController {
  final PostsApiService _apiService;
  
  // Observable state
  final _posts = <Post>[].obs;
  final _isLoading = false.obs;
  final _isLoadingMore = false.obs;
  final _hasMore = false.obs;
  final _error = Rxn<String>();
  final _currentSearchQuery = Rxn<String>();
  
  // Internal state
  int _currentPage = 1;
  
  // Getters
  List<Post> get posts => _posts;
  bool get isLoading => _isLoading.value;
  bool get isLoadingMore => _isLoadingMore.value;
  bool get hasMore => _hasMore.value;
  String? get error => _error.value;
  String? get currentSearchQuery => _currentSearchQuery.value;
  
  PostsController({PostsApiService? apiService})
      : _apiService = apiService ?? PostsApiService();
  
  /// Load initial posts (page 1)
  /// Resets pagination and search
  Future<void> load() async {
    _isLoading.value = true;
    _error.value = null;
    _currentPage = 1;
    _currentSearchQuery.value = null;
    
    try {
      final response = await _apiService.getPosts(
        page: _currentPage,
        perPage: AppConfig.defaultPerPage,
      );
      
      _posts.value = response.posts;
      _hasMore.value = response.hasMore;
      _isLoading.value = false;
    } catch (e) {
      _error.value = e.toString();
      _isLoading.value = false;
    }
  }
  
  /// Search posts with query
  /// Resets to page 1 and replaces current list
  Future<void> search(String query) async {
    // If query is empty, just load normally
    if (query.trim().isEmpty) {
      await load();
      return;
    }
    
    _isLoading.value = true;
    _error.value = null;
    _currentPage = 1;
    _currentSearchQuery.value = query.trim();
    
    try {
      final response = await _apiService.getPosts(
        page: _currentPage,
        perPage: AppConfig.defaultPerPage,
        search: _currentSearchQuery.value,
      );
      
      _posts.value = response.posts;
      _hasMore.value = response.hasMore;
      _isLoading.value = false;
    } catch (e) {
      _error.value = e.toString();
      _isLoading.value = false;
    }
  }
  
  /// Load more posts (next page)
  /// Appends to existing list
  /// Does nothing if already loading or no more pages
  Future<void> loadMore() async {
    // Don't load if already loading more or no more pages
    if (_isLoadingMore.value || !_hasMore.value) return;
    
    _isLoadingMore.value = true;
    
    try {
      _currentPage++;
      final response = await _apiService.getPosts(
        page: _currentPage,
        perPage: AppConfig.defaultPerPage,
        search: _currentSearchQuery.value,
      );
      
      // Append new posts to existing list
      _posts.addAll(response.posts);
      _hasMore.value = response.hasMore;
      _isLoadingMore.value = false;
    } catch (e) {
      // On error, revert page and show error
      _currentPage--;
      _isLoadingMore.value = false;
      // Re-throw to allow UI to show snackbar
      rethrow;
    }
  }
  
  /// Retry loading after error
  /// Reloads current page with current search query
  Future<void> retry() async {
    if (_currentSearchQuery.value != null) {
      await search(_currentSearchQuery.value!);
    } else {
      await load();
    }
  }
  
  /// Clear error message
  void clearError() {
    _error.value = null;
  }
  
  /// Check if posts list is empty
  bool get isEmpty => _posts.isEmpty && !_isLoading.value && _error.value == null;
}

