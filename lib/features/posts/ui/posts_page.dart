import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/posts_controller.dart';
import '../../../core/utils/debouncer.dart';
import '../../auth/controllers/auth_controller.dart';
import 'widgets/post_card.dart';
import 'widgets/loading_view.dart';
import 'widgets/error_view.dart';
import 'widgets/empty_view.dart';

/// Main posts page
/// Displays search bar, posts list, and load more button
class PostsPage extends StatefulWidget {
  const PostsPage({super.key});
  
  @override
  State<PostsPage> createState() => _PostsPageState();
}

class _PostsPageState extends State<PostsPage> {
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _debouncer = Debouncer(delay: const Duration(milliseconds: 500));
  late PostsController _postsController;
  late AuthController _authController;
  
  @override
  void initState() {
    super.initState();
    _postsController = Get.find<PostsController>();
    _authController = Get.find<AuthController>();
    // Load initial posts
    _postsController.load();
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.dispose();
    super.dispose();
  }
  
  void _onSearchChanged(String query) {
    // Debounce search to avoid too many API calls
    _debouncer.call(() {
      _postsController.search(query);
    });
  }
  
  void _onLoadMore() {
    _postsController.loadMore().catchError((error) {
      // Show snackbar for load more errors (non-blocking)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load more posts: ${error.toString()}'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _postsController.loadMore(),
            ),
          ),
        );
      }
    });
  }
  
  void _handleLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _authController.logout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Posts'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search posts...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (context, value, child) {
                    return value.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _postsController.load();
                            },
                          )
                        : const SizedBox.shrink();
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          // Posts list
          Expanded(
            child: Obx(() {
              if (_postsController.isLoading) {
                return const LoadingView();
              }
              
              if (_postsController.error != null) {
                return ErrorView(
                  message: _postsController.error!,
                  onRetry: () => _postsController.retry(),
                );
              }
              
              if (_postsController.isEmpty) {
                return EmptyView(searchQuery: _postsController.currentSearchQuery);
              }
              
              if (_postsController.posts.isEmpty) {
                return EmptyView(searchQuery: _postsController.currentSearchQuery);
              }
              
              return Column(
                children: [
                  // Posts list
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        if (_postsController.currentSearchQuery != null) {
                          await _postsController.search(_postsController.currentSearchQuery!);
                        } else {
                          await _postsController.load();
                        }
                      },
                      child: ListView.builder(
                        itemCount: _postsController.posts.length,
                        itemBuilder: (context, index) {
                          return PostCard(post: _postsController.posts[index]);
                        },
                      ),
                    ),
                  ),
                  // Load more button
                  if (_postsController.hasMore)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _postsController.isLoadingMore ? null : _onLoadMore,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _postsController.isLoadingMore
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Text('Load More'),
                        ),
                      ),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

