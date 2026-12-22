import '../../models/dummy_account.dart';

abstract class IAuthRepository {
  Future<void> init();
  Future<DummyAccount?> getActiveAccount();
  Future<DummyAccount> register({
    required String role,
    required String registerNo,
    required String name,
    required String fullName,
    required String email,
    required String password,
    String? department,
  });
  Future<DummyAccount> login({
    required String identifier,
    required String password,
  });
  Future<void> logout();
  Future<void> switchAccount(String targetAccountId);
  Future<List<DummyAccount>> getAllAccounts();
}
