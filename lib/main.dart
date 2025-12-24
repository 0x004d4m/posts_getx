import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'features/posts/controllers/posts_controller.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/posts/ui/posts_page.dart';
import 'features/auth/ui/login_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Posts Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      initialBinding: AppBinding(),
      home: const AuthWrapper(),
    );
  }
}

/// Initial binding to register all controllers
class AppBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => AuthController(), fenix: true);
    Get.lazyPut(() => PostsController(), fenix: true);
  }
}

/// Wrapper widget that handles authentication routing
/// Shows login page if unauthenticated, posts page if authenticated
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});
  
  @override
  Widget build(BuildContext context) {
    final AuthController authController = Get.find<AuthController>();
    
    return Obx(() {
      if (authController.isLoading) {
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        );
      }
      
      if (authController.isAuthenticated) {
        return const PostsPage();
      }
      
      // Unauthenticated
      return const LoginPage();
    });
  }
}

