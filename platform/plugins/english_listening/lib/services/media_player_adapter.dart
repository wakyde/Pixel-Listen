import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// 播放状态快照，保持与 video_player 的 VideoPlayerValue 相同的使用面。
class MediaControllerValue {
  const MediaControllerValue({
    this.isInitialized = false,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.aspectRatio = 16 / 9,
  });

  final bool isInitialized;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final double aspectRatio;
}

/// media_kit 适配层：对外暴露与 VideoPlayerController 一致的 API
/// （initialize / play / pause / seekTo / setPlaybackSpeed / value / addListener），
/// 使业务代码只需替换「创建控制器」一处。
class MediaController extends ChangeNotifier {
  MediaController.file(File file) : _source = file.path;

  MediaController.networkUrl(Uri uri) : _source = uri.toString();

  final String _source;

  Player? _player;
  VideoController? _videoController;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  bool _disposed = false;
  bool _isInitialized = false;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  int _width = 0;
  int _height = 0;

  /// 供 media_kit_video 的 Video 组件渲染使用。
  VideoController? get videoController => _videoController;

  MediaControllerValue get value => MediaControllerValue(
        isInitialized: _isInitialized,
        isPlaying: _isPlaying,
        position: _position,
        duration: _duration,
        aspectRatio: (_width > 0 && _height > 0) ? _width / _height : 16 / 9,
      );

  Future<void> initialize() async {
    final player = Player(
      configuration: const PlayerConfiguration(logLevel: MPVLogLevel.error),
    );
    _player = player;
    _videoController = VideoController(player);

    _subscriptions.add(player.stream.position.listen((p) {
      _position = p;
      _notify();
    }));
    _subscriptions.add(player.stream.playing.listen((playing) {
      _isPlaying = playing;
      _notify();
    }));
    _subscriptions.add(player.stream.duration.listen((d) {
      _duration = d;
      _notify();
    }));
    _subscriptions.add(player.stream.width.listen((w) {
      _width = w ?? 0;
      _notify();
    }));
    _subscriptions.add(player.stream.height.listen((h) {
      _height = h ?? 0;
      _notify();
    }));
    _subscriptions.add(player.stream.error.listen((e) {
      debugPrint('[MediaController] player error: $e');
    }));

    await player.open(Media(_source), play: false);

    // 等待时长就绪（音频流可能无时长，超时后照常可用）
    if (player.state.duration == Duration.zero) {
      try {
        await player.stream.duration
            .firstWhere((d) => d > Duration.zero)
            .timeout(const Duration(seconds: 10));
      } catch (_) {
        // 时长未知不影响播放
      }
    }

    _isInitialized = true;
    _notify();
  }

  Future<void> play() async {
    await _player?.play();
  }

  Future<void> pause() async {
    await _player?.pause();
  }

  Future<void> seekTo(Duration position) async {
    await _player?.seek(position);
  }

  Future<void> setPlaybackSpeed(double speed) async {
    await _player?.setRate(speed);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    _player?.dispose();
    _player = null;
    _videoController = null;
    super.dispose();
  }
}