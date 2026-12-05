import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../core/theme/nalar_colors.dart';
import '../../core/theme/nalar_text_styles.dart';
import '../../core/widgets/nalar_app_bar.dart';
import '../../core/widgets/nalar_card.dart';
import '../../data/models/video_model.dart';

class VideoPlayerScreen extends StatefulWidget {
  final TjktVideo video;

  const VideoPlayerScreen({super.key, required this.video});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final YoutubePlayerController _controller;
  StreamSubscription<YoutubePlayerValue>? _sub;
  bool _fullscreen = false;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.video.youtubeVideoId,
      autoPlay: false,
      params: const YoutubePlayerParams(
        // Kontrol bawaan YouTube dimatikan; diganti kontrol Nalar sendiri.
        showControls: false,
        showFullscreenButton: false,
        pointerEvents: PointerEvents.none,
        strictRelatedVideos: true,
        showVideoAnnotations: false,
        enableKeyboard: false,
        interfaceLanguage: 'id',
        captionLanguage: 'id',
        videoStateUpdateInterval: 250,
      ),
    );

    // Sinkronkan orientasi layar & system UI dengan status fullscreen,
    // baik dari tombol kita maupun dari rotasi otomatis perangkat.
    _sub = _controller.stream.listen((value) {
      final fs = value.fullScreenOption.enabled;
      if (fs != _fullscreen) {
        _fullscreen = fs;
        _applyFullscreenSystemUi(fs);
      }
    });
  }

  void _applyFullscreenSystemUi(bool fullscreen) {
    if (fullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    // Pulihkan tampilan normal saat keluar dari halaman video.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    _controller.close();
    super.dispose();
  }

  Future<void> _openInYoutube() async {
    final url = Uri.parse(widget.video.youtubeUrl);
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka YouTube.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;

    return Scaffold(
      appBar: NalarAppBar(title: video.title),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pemutar video di dalam aplikasi
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: YoutubePlayer(
                  controller: _controller,
                  aspectRatio: 16 / 9,
                  backgroundColor: Colors.black,
                  controlsBuilder: (context, isFullscreen) => _VideoControls(
                    controller: _controller,
                    title: video.title,
                    isFullscreen: isFullscreen,
                    onOpenInYoutube: _openInYoutube,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title & Category
              Row(
                children: [
                  Flexible(
                    child: Chip(
                      label: Text(video.category,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      backgroundColor: NalarColors.softCoral,
                      labelStyle: const TextStyle(
                        color: NalarColors.primaryCoral,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                      side: BorderSide.none,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.schedule_rounded,
                      size: 16, color: NalarColors.secondaryText),
                  const SizedBox(width: 4),
                  Text(video.duration, style: NalarTextStyles.caption),
                ],
              ),
              const SizedBox(height: 8),

              Text(video.title, style: NalarTextStyles.heading1),
              const SizedBox(height: 20),

              // Description
              Text('Ringkasan Video', style: NalarTextStyles.heading2),
              const SizedBox(height: 6),
              NalarCard(
                child: Text(
                  video.description,
                  style: NalarTextStyles.bodyLarge,
                ),
              ),
              const SizedBox(height: 16),

              // Key Takeaways Card
              NalarCard(
                backgroundColor: NalarColors.softCoral.withOpacity(0.5),
                borderColor: NalarColors.brightCoral.withOpacity(0.3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lightbulb_rounded,
                            color: NalarColors.primaryCoral, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Poin Penting Praktikum:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: NalarColors.primaryCoral,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildPointItem(
                        'Pahami urutan langkah-langkah praktikum sebelum mempraktikkan.'),
                    _buildPointItem(
                        'Gunakan peralatan laboratorium sesuai prosedur K3.'),
                    _buildPointItem(
                        'Uji ulang hasil konfigurasi atau pengkabelan untuk memastikan konektivitas.'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPointItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: NalarColors.primaryCoral)),
          Expanded(child: Text(text, style: NalarTextStyles.bodySmall)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// KONTROL PEMUTAR BUATAN SENDIRI
// Menutupi seluruh area video, jadi ketukan di sekitar video TIDAK pernah
// sampai ke YouTube (logo, judul, dll. tidak bisa diklik).
// ---------------------------------------------------------------------------
class _VideoControls extends StatefulWidget {
  const _VideoControls({
    required this.controller,
    required this.title,
    required this.isFullscreen,
    required this.onOpenInYoutube,
  });

  final YoutubePlayerController controller;
  final String title;
  final bool isFullscreen;
  final VoidCallback onOpenInYoutube;

  @override
  State<_VideoControls> createState() => _VideoControlsState();
}

class _VideoControlsState extends State<_VideoControls> {
  static const _speeds = <double>[0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

  StreamSubscription<YoutubeVideoState>? _posSub;
  Timer? _hideTimer;
  Timer? _flashTimer;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _buffered = 0;
  bool _visible = true;
  bool _dragging = false;
  double _dragValue = 0;
  double _tapX = 0;
  String? _flashText;
  bool _flashLeft = false;

  YoutubePlayerController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _posSub = _c.videoStateStream.listen((s) {
      if (!mounted || _dragging) return;
      setState(() {
        _position = s.position;
        _buffered = s.loadedFraction;
      });
      if (_duration == Duration.zero) _refreshDuration();
    });
    _refreshDuration();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _hideTimer?.cancel();
    _flashTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshDuration() async {
    try {
      final secs = await _c.duration;
      if (!mounted || secs <= 0) return;
      setState(() => _duration = Duration(milliseconds: (secs * 1000).round()));
    } catch (_) {}
  }

  // --- tampil / sembunyi kontrol ----------------------------------------
  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      final state = _c.value.playerState;
      if (state == PlayerState.playing && !_dragging) {
        setState(() => _visible = false);
      }
    });
  }

  void _toggleVisible() {
    setState(() => _visible = !_visible);
    if (_visible) _scheduleHide();
  }

  void _show() {
    if (!_visible) setState(() => _visible = true);
    _scheduleHide();
  }

  // --- aksi -----------------------------------------------------------
  void _togglePlay(PlayerState state) {
    if (state == PlayerState.ended) {
      _c.seekTo(seconds: 0, allowSeekAhead: true);
      _c.playVideo();
    } else if (state == PlayerState.playing ||
        state == PlayerState.buffering) {
      _c.pauseVideo();
    } else {
      _c.playVideo();
    }
    _show();
  }

  void _seekBy(int seconds) {
    final total = _duration.inMilliseconds / 1000.0;
    var target = _position.inMilliseconds / 1000.0 + seconds;
    if (target < 0) target = 0;
    if (total > 0 && target > total) target = total;
    _c.seekTo(seconds: target, allowSeekAhead: true);
    setState(() {
      _position = Duration(milliseconds: (target * 1000).round());
      _flashLeft = seconds < 0;
      _flashText = seconds < 0 ? '−10 detik' : '+10 detik';
    });
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _flashText = null);
    });
  }

  void _toggleFullscreen() {
    // Orientasi layar & system UI ditangani oleh VideoPlayerScreen.
    _c.toggleFullScreen(lock: true);
    _show();
  }

  Future<void> _pickSpeed(double current) async {
    final picked = await showModalBottomSheet<double>(
      context: context,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Kecepatan putar',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            for (final s in _speeds)
              ListTile(
                dense: true,
                title: Text(s == 1.0 ? 'Normal (1x)' : '${_fmtSpeed(s)}x'),
                trailing: s == current
                    ? const Icon(Icons.check, color: NalarColors.primaryCoral)
                    : null,
                onTap: () => Navigator.pop(ctx, s),
              ),
          ],
        ),
      ),
    );
    if (picked != null) _c.setPlaybackRate(picked);
    _show();
  }

  static String _fmtSpeed(double s) =>
      s == s.roundToDouble() ? s.toStringAsFixed(0) : s.toString();

  static String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  String _errorMessage(YoutubeError e) {
    switch (e) {
      case YoutubeError.notEmbeddable:
      case YoutubeError.sameAsNotEmbeddable:
      case YoutubeError.sameAsNotEmbeddable2:
        return 'Pemilik video tidak mengizinkan video ini diputar di dalam aplikasi.';
      case YoutubeError.videoNotFound:
      case YoutubeError.cannotFindVideo:
        return 'Video tidak ditemukan atau sudah dihapus/dibuat privat.';
      default:
        return 'Video tidak dapat diputar saat ini. Periksa koneksi internet.';
    }
  }

  // --- tampilan ---------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return YoutubeValueBuilder(
      controller: _c,
      builder: (context, value) {
        if (value.hasError) return _buildError(value.error);

        final state = value.playerState;
        final playing =
            state == PlayerState.playing || state == PlayerState.buffering;

        // Saat tidak sedang diputar, kontrol selalu tampil
        // (sekaligus menutupi tulisan/logo bawaan YouTube).
        final showControls = _visible || !playing;

        final total = _duration.inMilliseconds.toDouble();
        final pos = _dragging
            ? _dragValue
            : _position.inMilliseconds.toDouble().clamp(0, total > 0 ? total : 1);
        final sliderMax = total > 0 ? total : 1.0;

        return LayoutBuilder(
          builder: (context, box) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _toggleVisible,
              onDoubleTapDown: (d) => _tapX = d.localPosition.dx,
              onDoubleTap: () {
                if (_tapX < box.maxWidth / 2) {
                  _seekBy(-10);
                } else {
                  _seekBy(10);
                }
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Lapisan transparan: menyerap semua ketukan.
                  const ColoredBox(color: Colors.transparent),

                  // Indikator ±10 detik
                  if (_flashText != null)
                    Align(
                      alignment: _flashLeft
                          ? const Alignment(-0.6, 0)
                          : const Alignment(0.6, 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.65),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _flashLeft
                                  ? Icons.fast_rewind_rounded
                                  : Icons.fast_forward_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Text(_flashText!,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),

                  if (showControls) ...[
                    // Bar atas: judul (menutupi judul bawaan YouTube)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        color: Colors.black.withOpacity(0.78),
                        padding: EdgeInsets.fromLTRB(
                            widget.isFullscreen ? 8 : 14, 6, 14, 6),
                        child: Row(
                          children: [
                            if (widget.isFullscreen)
                              IconButton(
                                icon: const Icon(Icons.arrow_back_rounded,
                                    color: Colors.white),
                                onPressed: _toggleFullscreen,
                              ),
                            Expanded(
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Tombol tengah: mundur 10 / putar-jeda / maju 10
                    Align(
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _RoundButton(
                            icon: Icons.replay_10_rounded,
                            size: 30,
                            onTap: () {
                              _seekBy(-10);
                              _show();
                            },
                          ),
                          const SizedBox(width: 20),
                          _RoundButton(
                            icon: state == PlayerState.ended
                                ? Icons.replay_rounded
                                : (playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded),
                            size: 44,
                            filled: true,
                            onTap: () => _togglePlay(state),
                          ),
                          const SizedBox(width: 20),
                          _RoundButton(
                            icon: Icons.forward_10_rounded,
                            size: 30,
                            onTap: () {
                              _seekBy(10);
                              _show();
                            },
                          ),
                        ],
                      ),
                    ),

                    // Bar bawah: garis durasi + kecepatan + fullscreen
                    // (menutupi logo YouTube di pojok kanan bawah)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        color: Colors.black.withOpacity(0.78),
                        padding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
                        child: Row(
                          children: [
                            Text(
                              _fmt(Duration(milliseconds: pos.round())),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                            ),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 3,
                                  thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 7),
                                  overlayShape: const RoundSliderOverlayShape(
                                      overlayRadius: 14),
                                  activeTrackColor: NalarColors.primaryCoral,
                                  inactiveTrackColor: Colors.white24,
                                  thumbColor: NalarColors.primaryCoral,
                                ),
                                child: Slider(
                                  min: 0,
                                  max: sliderMax,
                                  value: pos.toDouble().clamp(0.0, sliderMax).toDouble(),
                                  secondaryTrackValue:
                                  (_buffered * sliderMax).clamp(0.0, sliderMax).toDouble(),
                                  secondaryActiveColor: Colors.white38,
                                  onChangeStart: (v) {
                                    _hideTimer?.cancel();
                                    setState(() {
                                      _dragging = true;
                                      _dragValue = v;
                                    });
                                  },
                                  onChanged: (v) =>
                                      setState(() => _dragValue = v),
                                  onChangeEnd: (v) {
                                    _c.seekTo(
                                        seconds: v / 1000.0,
                                        allowSeekAhead: true);
                                    setState(() {
                                      _dragging = false;
                                      _position = Duration(
                                          milliseconds: v.round());
                                    });
                                    _scheduleHide();
                                  },
                                ),
                              ),
                            ),
                            Text(
                              _fmt(_duration),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(44, 36),
                                padding:
                                const EdgeInsets.symmetric(horizontal: 6),
                              ),
                              onPressed: () => _pickSpeed(value.playbackRate),
                              child: Text(
                                '${_fmtSpeed(value.playbackRate)}x',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13),
                              ),
                            ),
                            IconButton(
                              tooltip: widget.isFullscreen
                                  ? 'Keluar layar penuh'
                                  : 'Layar penuh',
                              icon: Icon(
                                widget.isFullscreen
                                    ? Icons.fullscreen_exit_rounded
                                    : Icons.fullscreen_rounded,
                                color: Colors.white,
                              ),
                              onPressed: _toggleFullscreen,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildError(YoutubeError error) {
    return Container(
      color: const Color(0xFF111827),
      padding: const EdgeInsets.all(16),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: Colors.white70, size: 36),
              const SizedBox(height: 8),
              Text(
                _errorMessage(error),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                onPressed: widget.onOpenInYoutube,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('Buka di YouTube'),
              ),
              if (widget.isFullscreen)
                TextButton(
                  onPressed: _toggleFullscreen,
                  child: const Text('Tutup layar penuh',
                      style: TextStyle(color: Colors.white70)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.onTap,
    this.size = 30,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled
          ? NalarColors.primaryCoral.withOpacity(0.92)
          : Colors.black.withOpacity(0.45),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(filled ? 10 : 8),
          child: Icon(icon, color: Colors.white, size: size),
        ),
      ),
    );
  }
}