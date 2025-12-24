import 'package:get/get.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/network/dio_client.dart';
import '../models/auth_response.dart';
import '../models/user.dart';
import '../services/auth_api_service.dart';

/// GetX Controller for managing authentication state
class AuthController extends GetxController {
  final AuthApiService _authApiService;
  final TokenStorage _tokenStorage;
  
  // Observable state
  final _isLoading = false.obs;
  final _user = Rxn<User>();
  final _error = Rxn<String>();
  
  // Getters
  bool get isLoading => _isLoading.value;
  User? get user => _user.value;
  String? get error => _error.value;
  bool get isAuthenticated => _user.value != null;
  
  AuthController({
    AuthApiService? authApiService,
    TokenStorage? tokenStorage,
  })  : _authApiService = authApiService ?? AuthApiService(),
        _tokenStorage = tokenStorage ?? TokenStorage();
  
  @override
  void onInit() {
    super.onInit();
    initialize();
  }
  
  /// Register a new user
  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    _isLoading.value = true;
    _error.value = null;
    
    try {
      final authResponse = await _authApiService.register(
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      
      // Save token and user data
      await _tokenStorage.saveToken(authResponse.token);
      await _tokenStorage.saveUser(authResponse.user);
      
      // Update Dio client with token
      _updateDioToken(authResponse.token);
      
      _user.value = authResponse.user;
      _isLoading.value = false;
    } catch (e) {
      final errorMessage = e.toString().replaceAll('Exception: ', '');
      _error.value = errorMessage;
      _isLoading.value = false;
    }
  }
  
  /// Login with email and password
  Future<void> login({
    required String email,
    required String password,
  }) async {
    _isLoading.value = true;
    _error.value = null;
    
    try {
      final authResponse = await _authApiService.login(
        email: email,
        password: password,
      );
      
      // Save token and user data
      await _tokenStorage.saveToken(authResponse.token);
      await _tokenStorage.saveUser(authResponse.user);
      
      // Update Dio client with token
      _updateDioToken(authResponse.token);
      
      _user.value = authResponse.user;
      _isLoading.value = false;
    } catch (e) {
      final errorMessage = e.toString().replaceAll('Exception: ', '');
      _error.value = errorMessage;
      _isLoading.value = false;
    }
  }
  
  /// Logout current user
  Future<void> logout() async {
    _isLoading.value = true;
    
    try {
      await _authApiService.logout();
    } catch (e) {
      // Even if logout fails on server, clear local token
    } finally {
      // Clear token from storage
      await _tokenStorage.deleteToken();
      
      // Remove token from Dio client
      _updateDioToken(null);
      
      _user.value = null;
      _error.value = null;
      _isLoading.value = false;
    }
  }
  
  /// Update Dio client with authentication token
  void _updateDioToken(String? token) {
    final dio = DioClient.instance.dio;
    if (token != null) {
      dio.options.headers['Authorization'] = 'Bearer $token';
    } else {
      dio.options.headers.remove('Authorization');
    }
  }
  
  /// Initialize auth state with stored token and user data
  Future<void> initialize() async {
    _isLoading.value = true;
    
    final token = await _tokenStorage.getToken();
    final storedUser = await _tokenStorage.getUser();
    
    if (token != null && token.isNotEmpty && storedUser != null) {
      // Restore authentication state
      _updateDioToken(token);
      _user.value = storedUser;
    } else {
      // Clear any partial data
      if (token != null) await _tokenStorage.deleteToken();
      _user.value = null;
    }
    
    _isLoading.value = false;
  }
  
  /// Clear error message
  void clearError() {
    _error.value = null;
  }
}

