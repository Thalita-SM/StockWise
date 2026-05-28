import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import '../models/app_user.dart';

class AuthService {
  // Singleton
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  /// Retorna o usuário autenticado atualmente (ou null)
  User? get currentUser => supabase.auth.currentUser;

  /// Stream de mudanças no estado de autenticação
  Stream<AuthState> get authStateChanges => supabase.auth.onAuthStateChange;

  /// Verifica se há sessão ativa
  bool get isAuthenticated => currentUser != null;

  // ─────────────────────────────── REGISTRO ───────────────────────────────

  /// Registra um novo usuário com e-mail, senha e nome completo
  Future<AuthResult> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final response = await supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
      );

      if (response.user == null) {
        return AuthResult.error('Não foi possível criar a conta.');
      }

      // Cria o perfil na tabela profiles
      await _upsertProfile(
        userId: response.user!.id,
        email: email.trim(),
        fullName: fullName.trim(),
      );

      return AuthResult.success();
    } on AuthException catch (e) {
      return AuthResult.error(_parseAuthError(e.message));
    } catch (e) {
      return AuthResult.error('Erro inesperado: $e');
    }
  }

  // ─────────────────────────────── LOGIN ──────────────────────────────────

  /// Autentica usuário com e-mail e senha
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      await supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return AuthResult.success();
    } on AuthException catch (e) {
      return AuthResult.error(_parseAuthError(e.message));
    } catch (e) {
      return AuthResult.error('Erro inesperado: $e');
    }
  }

  // ─────────────────────────────── LOGOUT ─────────────────────────────────

  Future<void> logout() async {
    await supabase.auth.signOut();
  }

  // ─────────────────────────────── PERFIL ─────────────────────────────────

  Future<AppUser?> getProfile() async {
    try {
      final user = currentUser;
      if (user == null) return null;

      final data = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();

      return AppUser.fromJson(data);
    } catch (_) {
      // Retorna dados básicos do auth se o perfil não existir ainda
      final user = currentUser;
      if (user == null) return null;
      return AppUser(
        id: user.id,
        email: user.email ?? '',
        fullName: user.userMetadata?['full_name'] as String?,
      );
    }
  }

  Future<AuthResult> updateProfile({
    required String fullName,
  }) async {
    try {
      final user = currentUser;
      if (user == null) return AuthResult.error('Usuário não autenticado.');

      await supabase
          .from('profiles')
          .update({'full_name': fullName.trim()}).eq('id', user.id);

      await supabase.auth.updateUser(
        UserAttributes(data: {'full_name': fullName.trim()}),
      );

      return AuthResult.success();
    } catch (e) {
      return AuthResult.error('Erro ao atualizar perfil: $e');
    }
  }

  // ─────────────────────────────── HELPERS ────────────────────────────────

  Future<void> _upsertProfile({
    required String userId,
    required String email,
    required String fullName,
  }) async {
    await supabase.from('profiles').upsert({
      'id': userId,
      'email': email,
      'full_name': fullName,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  String _parseAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return 'E-mail ou senha inválidos.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already been registered')) {
      return 'Este e-mail já está cadastrado.';
    }
    if (lower.contains('email not confirmed')) {
      return 'E-mail não confirmado. Verifique sua caixa de entrada.';
    }
    if (lower.contains('password')) {
      return 'A senha deve ter pelo menos 6 caracteres.';
    }
    if (lower.contains('rate limit')) {
      return 'Muitas tentativas. Aguarde alguns minutos.';
    }
    return message;
  }
}

class AuthResult {
  final bool success;
  final String? errorMessage;

  AuthResult._({required this.success, this.errorMessage});

  factory AuthResult.success() => AuthResult._(success: true);
  factory AuthResult.error(String message) =>
      AuthResult._(success: false, errorMessage: message);
}
