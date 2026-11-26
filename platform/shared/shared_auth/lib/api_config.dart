import 'package:shared_preferences/shared_preferences.dart';

/// 统一的后端地址配置入口。
/// 设置页写入 prefs 的 `backend_url`，所有网络服务从这里读取。
class ApiConfig {
  static const defaultBaseUrl = 'http://localhost:8000';

  static String? _cached;

  /// 异步读取（App 启动时调用一次，结果会缓存供同步读取）。
  static Future<String> baseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    _cached = prefs.getString('backend_url') ?? defaultBaseUrl;
    return _cached!;
  }

  /// 同步读取缓存值（启动后有效；未初始化时回退默认地址）。
  static String get currentBaseUrl => _cached ?? defaultBaseUrl;
}