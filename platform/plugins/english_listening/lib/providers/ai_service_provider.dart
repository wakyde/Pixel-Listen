import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_auth/shared_auth.dart';

import '../services/ai_service.dart';

/// 统一的 AIService 入口：baseUrl 取自设置（ApiConfig），token 取自 AuthService。
/// 后端地址热切换（Phase 3）通过 ref.invalidate(aiServiceProvider) 生效。
final aiServiceProvider = Provider<AIService>((ref) {
  return AIService(
    baseUrl: ApiConfig.currentBaseUrl,
    getToken: () => AuthService.accessToken ?? 'mock-token',
  );
});