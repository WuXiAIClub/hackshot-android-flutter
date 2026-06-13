import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:camera/camera.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';

late List<CameraDescription> _cameras;

// === Design Tokens ===
class _C {
  static const bg = Color(0xFF0A0A0A);
  static const warmWhite = Color(0xFFF5F0EB);
  static const gold = Color(0xFFB8A080);
  static const warmWhite30 = Color(0x4DF5F0EB);
  static const warmWhite50 = Color(0x80F5F0EB);
  static const warmWhite70 = Color(0xB3F5F0EB);
}

enum _PhysicalOrientation { portrait, landscapeLeft, landscapeRight }

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  _cameras = await availableCameras();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const PoseGuideApp());
}

class PoseGuideApp extends StatelessWidget {
  const PoseGuideApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PoseGuide',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: _C.bg,
        colorScheme: const ColorScheme.dark(primary: _C.warmWhite, secondary: _C.gold),
      ),
      home: const CameraScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// === Models ===
class PoseVariant {
  final String id;
  final String pose;
  PoseVariant({required this.id, required this.pose});
  factory PoseVariant.fromJson(Map<String, dynamic> j) => PoseVariant(
    id: j['id'] ?? '', pose: j['pose'] ?? '',
  );
}

class CompositionItem {
  final String id, name, nameEn, guide, photo, thumb, tips;
  final String? guideEn, photoEn, thumbEn; // English versions
  final String? pose; // single pose image path
  final String? poseEn; // English pose image path
  final String? tipsEn; // English tips
  final String? category; // composition category
  final List<PoseVariant> poses; // multiple pose variants (e.g. fibonacci)

  CompositionItem({
    required this.id, required this.name, required this.nameEn,
    required this.guide, required this.photo, required this.thumb, required this.tips,
    this.guideEn, this.photoEn, this.thumbEn,
    this.pose, this.poseEn, this.tipsEn, this.category, this.poses = const [],
  });

  /// Get localized asset paths based on locale
  String localizedGuide(bool isEn) => (isEn && guideEn != null) ? guideEn! : guide;
  String localizedPhoto(bool isEn) => (isEn && photoEn != null) ? photoEn! : photo;
  String localizedThumb(bool isEn) => (isEn && thumbEn != null) ? thumbEn! : thumb;
  String? localizedPose(bool isEn) => (isEn && poseEn != null) ? poseEn : pose;
  String localizedTips(bool isEn) => (isEn && tipsEn != null) ? tipsEn! : tips;

  factory CompositionItem.fromJson(Map<String, dynamic> j) => CompositionItem(
    id: j['id'] ?? '', name: j['name'] ?? '', nameEn: j['name_en'] ?? '',
    guide: j['guide'] ?? '', photo: j['photo'] ?? '', thumb: j['thumb'] ?? '', tips: j['tips'] ?? '',
    guideEn: j['guide_en'], photoEn: j['photo_en'], thumbEn: j['thumb_en'],
    pose: j['pose'], poseEn: j['pose_en'], tipsEn: j['tips_en'], category: j['category'],
    poses: (j['poses'] as List<dynamic>?)?.map((e) => PoseVariant.fromJson(e)).toList() ?? [],
  );

  /// Whether this composition has any pose reference
  bool get hasPose => pose != null || poses.isNotEmpty;

  /// Get the default (or only) pose path
  String? get defaultPose => pose ?? (poses.isNotEmpty ? poses.first.pose : null);
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with TickerProviderStateMixin {
  // Top toolbar height (excluding system status bar / Dynamic Island).
  // The full top inset = MediaQuery.padding.top (status bar) + _topBarHeight.
  static const double _topBarHeight = 44.0;

  CameraController? _controller;
  bool _isReady = false;

  double _currentZoom = 1.0, _minZoom = 1.0, _maxZoom = 1.0, _baseZoom = 1.0;
  Offset? _focusPoint;
  bool _showFocusCircle = false;
  bool _showFlash = false;

  List<CompositionItem> _compositions = [];
  CompositionItem? _selectedComposition;
  String? _selectedPosePath; // currently active pose image path
  String? _selectedCategory; // current category filter (null = all)
  bool _isEnglish = false; // system language detection
  double _poseOpacity = 0.5;
  bool _showCompositionPicker = false;
  bool _showPoseOpacitySlider = false;

  // Guide overlay (构图辅助线)
  bool _guideVisible = false;
  final double _guideOpacity = 0.5;

  // User image mask (导入照片蒙版)
  File? _userImage;
  double _userImageOpacity = 0.4;
  final ImagePicker _picker = ImagePicker();

  late AnimationController _pickerAnimController;
  late Animation<double> _pickerSlideAnim;

  // Flash mode
  FlashMode _flashMode = FlashMode.off;
  bool _isFrontCamera = false;

  // Physical orientation detection
  _PhysicalOrientation _physicalOrientation = _PhysicalOrientation.portrait;
  StreamSubscription? _accelSubscription;

  Widget _orientedText(Widget child) {
    final turns = switch (_physicalOrientation) {
      _PhysicalOrientation.portrait => 0.0,
      _PhysicalOrientation.landscapeLeft => -0.25,
      _PhysicalOrientation.landscapeRight => 0.25,
    };
    final isLandscape = _physicalOrientation != _PhysicalOrientation.portrait;
    Widget content = child;
    if (isLandscape) {
      content = ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.height * 0.5),
        child: child,
      );
    }
    return AnimatedRotation(
      turns: turns,
      duration: const Duration(milliseconds: 300),
      alignment: Alignment.center,
      child: content,
    );
  }

  /// Counter-rotates a full-bleed overlay image (guide / pose / user mask)
  /// so it stays visually upright as the user rotates the device, while the
  /// app itself remains portrait-locked.
  ///
  /// Wrapped in [FittedBox] with [BoxFit.contain] so the rotated image
  /// shrinks to fit inside the original portrait viewport (instead of
  /// overflowing horizontally / clipping). Expect visible letterboxing in
  /// landscape — this is intentional per design decision on Issue #7.
  Widget _orientedOverlay(Widget child) {
    final turns = switch (_physicalOrientation) {
      _PhysicalOrientation.portrait => 0.0,
      _PhysicalOrientation.landscapeLeft => -0.25,
      _PhysicalOrientation.landscapeRight => 0.25,
    };
    return AnimatedRotation(
      turns: turns,
      duration: const Duration(milliseconds: 300),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.contain,
        child: child,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Detect system language
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    _isEnglish = locale.languageCode != 'zh';
    _pickerAnimController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _pickerSlideAnim = CurvedAnimation(parent: _pickerAnimController, curve: Curves.easeOutCubic);
    _initCamera();
    _loadCompositions();

    _accelSubscription = accelerometerEventStream(samplingPeriod: const Duration(milliseconds: 200)).listen((event) {
      _PhysicalOrientation newOrientation;
      if (event.x.abs() > event.y.abs() && event.x.abs() > 5) {
        newOrientation = event.x > 0 ? _PhysicalOrientation.landscapeRight : _PhysicalOrientation.landscapeLeft;
      } else {
        newOrientation = _PhysicalOrientation.portrait;
      }
      if (newOrientation != _physicalOrientation) {
        setState(() => _physicalOrientation = newOrientation);
      }
    });
  }

  Future<void> _loadCompositions() async {
    try {
      final jsonStr = await rootBundle.loadString('assets/compositions/catalog.json');
      final List<dynamic> list = json.decode(jsonStr);
      setState(() => _compositions = list.map((e) => CompositionItem.fromJson(e)).toList());
    } catch (e) { debugPrint('Load compositions error: $e'); }
  }

  Future<void> _initCamera() async {
    await Permission.camera.request();
    await Permission.storage.request();
    await Permission.photos.request();
    final back = _cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back, orElse: () => _cameras.first);
    _controller = CameraController(back, ResolutionPreset.high, enableAudio: false);
    await _controller!.initialize();
    _minZoom = await _controller!.getMinZoomLevel();
    _maxZoom = await _controller!.getMaxZoomLevel();
    if (mounted) setState(() => _isReady = true);
  }

  void _onScaleStart(ScaleStartDetails d) => _baseZoom = _currentZoom;

  void _onScaleUpdate(ScaleUpdateDetails d) async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (d.pointerCount >= 2) {
      double nz = (_baseZoom * d.scale).clamp(_minZoom, _maxZoom);
      if ((nz - _currentZoom).abs() > 0.01) {
        _currentZoom = nz;
        await _controller!.setZoomLevel(_currentZoom);
        setState(() {});
      }
    }
  }

  Future<void> _onTapToFocus(TapUpDetails details) async {
    if (_showCompositionPicker) { _closePickers(); return; }
    if (_showPoseOpacitySlider) { setState(() => _showPoseOpacitySlider = false); return; }
    if (_controller == null || !_controller!.value.isInitialized) return;
    final rb = context.findRenderObject() as RenderBox;
    final s = rb.size;
    final x = details.localPosition.dx / s.width;
    final y = details.localPosition.dy / s.height;
    try {
      await _controller!.setFocusPoint(Offset(x, y));
      await _controller!.setExposurePoint(Offset(x, y));
    } catch (_) {}
    setState(() { _focusPoint = details.localPosition; _showFocusCircle = true; });
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) setState(() => _showFocusCircle = false);
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      setState(() => _showFlash = true);
      await Future.delayed(const Duration(milliseconds: 100));
      if (mounted) setState(() => _showFlash = false);

      final xFile = await _controller!.takePicture();
      final bytes = await File(xFile.path).readAsBytes();
      await ImageGallerySaverPlus.saveImage(Uint8List.fromList(bytes), name: 'PoseGuide_${DateTime.now().millisecondsSinceEpoch}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_isEnglish ? 'Saved' : '已保存', style: const TextStyle(color: _C.warmWhite, fontWeight: FontWeight.w300, letterSpacing: 1.5)),
          backgroundColor: _C.bg.withValues(alpha: 0.9),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ));
      }
    } catch (e) { debugPrint('拍照失败: $e'); }
  }

  void _closePickers() {
    _pickerAnimController.reverse().then((_) {
      if (mounted) setState(() { _showCompositionPicker = false; });
    });
  }

  void _openCompositionPicker() {
    setState(() { _showCompositionPicker = true; });
    _pickerAnimController.forward();
  }

  Future<void> _toggleFlash() async {
    if (_controller == null) return;
    final modes = [FlashMode.off, FlashMode.auto, FlashMode.always];
    final nextIndex = (modes.indexOf(_flashMode) + 1) % modes.length;
    _flashMode = modes[nextIndex];
    await _controller!.setFlashMode(_flashMode);
    setState(() {});
  }

  IconData get _flashIcon => switch (_flashMode) {
    FlashMode.off => Icons.flash_off_rounded,
    FlashMode.auto => Icons.flash_auto_rounded,
    FlashMode.always => Icons.flash_on_rounded,
    _ => Icons.flash_off_rounded,
  };

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    _isFrontCamera = !_isFrontCamera;
    final target = _cameras.firstWhere(
      (c) => c.lensDirection == (_isFrontCamera ? CameraLensDirection.front : CameraLensDirection.back),
      orElse: () => _cameras.first,
    );
    await _controller?.dispose();
    _controller = CameraController(target, ResolutionPreset.high, enableAudio: false);
    await _controller!.initialize();
    _minZoom = await _controller!.getMinZoomLevel();
    _maxZoom = await _controller!.getMaxZoomLevel();
    _currentZoom = 1.0;
    if (_isFrontCamera) {
      _flashMode = FlashMode.off;
    }
    if (mounted) setState(() {});
  }

  void _selectComposition(CompositionItem item, {String? poseVariantId}) {
    setState(() {
      _selectedComposition = item;
      if (item.poses.isNotEmpty) {
        // Multi-variant (e.g. fibonacci)
        if (poseVariantId != null) {
          _selectedPosePath = item.poses.firstWhere((p) => p.id == poseVariantId, orElse: () => item.poses.first).pose;
        } else {
          _selectedPosePath = item.poses.first.pose;
        }
      } else {
        _selectedPosePath = item.localizedPose(_isEnglish);
      }
    });
    _closePickers();
  }

  Future<void> _openGallery() async {
    if (Platform.isAndroid) {
      final intent = Uri.parse('content://media/internal/images/media');
      if (await canLaunchUrl(intent)) {
        await launchUrl(intent);
      } else {
        await launchUrl(Uri.parse('content://media/external/images/media'));
      }
    } else {
      await launchUrl(Uri.parse('photos-redirect://'));
    }
  }

  Future<void> _pickUserImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    setState(() {
      _userImage = File(image.path);
      _userImageOpacity = 0.4;
    });
  }

  @override
  void dispose() {
    _accelSubscription?.cancel();
    _controller?.dispose();
    _pickerAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isReady || _controller == null) {
      return const Scaffold(backgroundColor: _C.bg, body: Center(
        child: CircularProgressIndicator(color: _C.warmWhite, strokeWidth: 1),
      ));
    }

    final mq = MediaQuery.of(context);
    // Top inset for the camera preview area: device safe-area top (status bar /
    // Dynamic Island) + our top toolbar height. Single source of truth so the
    // preview, overlays, focus ring and shutter flash all anchor consistently.
    final double previewTop = mq.padding.top + _topBarHeight;

    return Scaffold(
      backgroundColor: _C.bg,
      body: Stack(
        children: [
          Column(
            children: [
              // === Camera preview area ===
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Camera
                    Positioned(
                      top: previewTop,
                      left: 0, right: 0, bottom: 0,
                      child: GestureDetector(
                        onScaleStart: _onScaleStart,
                        onScaleUpdate: _onScaleUpdate,
                        onTapUp: _onTapToFocus,
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: _controller!.value.previewSize!.height,
                            height: _controller!.value.previewSize!.width,
                            child: CameraPreview(_controller!),
                          ),
                        ),
                      ),
                    ),

                    // Guide overlay (构图辅助线)
                    if (_guideVisible && _selectedComposition != null)
                      Positioned(
                        top: previewTop, left: 0, right: 0, bottom: 0,
                        child: IgnorePointer(child: Opacity(
                          opacity: _guideOpacity,
                          child: _orientedOverlay(
                            Image.asset(_selectedComposition!.localizedGuide(_isEnglish), fit: BoxFit.contain),
                          ),
                        )),
                      ),

                    // Pose overlay
                    if (_selectedPosePath != null)
                      Positioned(
                        top: previewTop, left: 0, right: 0, bottom: 0,
                        child: IgnorePointer(child: Opacity(
                          opacity: _poseOpacity,
                          child: _orientedOverlay(
                            Image.asset(_selectedPosePath!, fit: BoxFit.contain),
                          ),
                        )),
                      ),

                    // User image mask (导入照片蒙版)
                    if (_userImage != null)
                      Positioned(
                        top: previewTop, left: 0, right: 0, bottom: 0,
                        child: IgnorePointer(child: Opacity(
                          opacity: _userImageOpacity,
                          child: _orientedOverlay(
                            Image.file(_userImage!, fit: BoxFit.contain),
                          ),
                        )),
                      ),

                    // Composition name label
                    if (_selectedComposition != null)
                      Positioned(
                        top: previewTop + 8, left: 12, right: 12,
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: 0.6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_selectedComposition!.name, style: const TextStyle(
                                    color: Color(0xE6F5F0EB), fontSize: 14, fontWeight: FontWeight.w400, letterSpacing: 1.5,
                                    shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                                  )),
                                  Text(_selectedComposition!.nameEn.toUpperCase(), style: TextStyle(
                                    color: _C.warmWhite.withValues(alpha: 0.5), fontSize: 10, fontWeight: FontWeight.w400, letterSpacing: 2,
                                  )),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Focus circle
                    if (_showFocusCircle && _focusPoint != null)
                      Positioned(
                        left: _focusPoint!.dx - 28, top: previewTop + _focusPoint!.dy - 28,
                        child: Container(
                          width: 56, height: 56,
                          decoration: BoxDecoration(
                            border: Border.all(color: _C.gold, width: 1),
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                      ),

                    // Zoom indicator
                    if (_currentZoom > 1.05)
                      Positioned(
                        bottom: 12, left: 0, right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('${_currentZoom.toStringAsFixed(1)}×',
                              style: const TextStyle(color: _C.warmWhite70, fontSize: 12, fontWeight: FontWeight.w300, letterSpacing: 1)),
                          ),
                        ),
                      ),

                    // Shutter flash overlay
                    if (_showFlash)
                      Positioned(
                        top: previewTop, left: 0, right: 0, bottom: 0,
                        child: const ColoredBox(color: Colors.white),
                      ),

                    // === Top toolbar ===
                    Positioned(
                      top: 0, left: 0, right: 0,
                      child: Container(
                        color: _C.bg,
                        child: SafeArea(
                          bottom: false,
                          child: SizedBox(
                            height: _topBarHeight,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              GestureDetector(
                                onTap: _toggleFlash,
                                child: Container(
                                  width: 36, height: 36,
                                  decoration: BoxDecoration(
                                    color: _flashMode != FlashMode.off ? _C.gold.withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(_flashIcon, size: 22,
                                    color: _flashMode == FlashMode.off ? _C.warmWhite70 : _C.gold),
                                ),
                              ),
                              Text('PoseGuide', style: TextStyle(
                                color: _C.warmWhite.withValues(alpha: 0.5), fontSize: 13,
                                fontWeight: FontWeight.w300, letterSpacing: 2,
                              )),
                              GestureDetector(
                                onTap: _switchCamera,
                                child: Container(
                                  width: 36, height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.1),
                                  ),
                                  child: const Icon(Icons.flip_camera_ios_rounded, size: 22, color: _C.warmWhite70),
                                ),
                              ),
                            ],
                          ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // === Bottom controls ===
              Container(
                color: _C.bg,
                child: _buildBottomControls(),
              ),
            ],
          ),
          // Composition picker overlay
          if (_showCompositionPicker)
            Positioned(
              left: 0, right: 0, bottom: 0,
              height: MediaQuery.of(context).size.height * 0.45,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(_pickerSlideAnim),
                child: _buildCompositionGrid(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          // Pose opacity slider (shown on long-press of composition button)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _showPoseOpacitySlider && _selectedPosePath != null
                ? Container(
                    key: const ValueKey('opacity-slider'),
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        Icon(Icons.opacity_rounded, size: 16, color: _C.warmWhite.withValues(alpha: 0.4)),
                        const SizedBox(width: 4),
                        Text('${(_poseOpacity * 100).round()}', style: TextStyle(
                          color: _C.warmWhite.withValues(alpha: 0.4), fontSize: 11, fontWeight: FontWeight.w300, letterSpacing: 1,
                        )),
                        Expanded(
                          child: SliderTheme(
                            data: SliderThemeData(
                              trackHeight: 0.5,
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                              activeTrackColor: _C.gold,
                              inactiveTrackColor: _C.warmWhite.withValues(alpha: 0.1),
                              thumbColor: _C.warmWhite,
                              overlayColor: _C.gold.withValues(alpha: 0.1),
                            ),
                            child: Slider(
                              value: _poseOpacity,
                              onChanged: (v) => setState(() => _poseOpacity = v),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('empty')),
          ),
          // Pose variant selector (for multi-pose compositions like fibonacci)
          if (_selectedComposition != null && _selectedComposition!.poses.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: _selectedComposition!.poses.map((variant) {
                  final isActive = _selectedPosePath == variant.pose;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedPosePath = variant.pose),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: isActive ? _C.gold.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.05),
                          border: Border.all(color: isActive ? _C.gold : _C.warmWhite30, width: 0.5),
                        ),
                        child: Text(
                          variant.id == 'standing' ? (_isEnglish ? 'Stand' : '站姿') : variant.id == 'sitting' ? (_isEnglish ? 'Sit' : '坐姿') : (_isEnglish ? 'Walk' : '走姿'),
                          style: TextStyle(
                            color: isActive ? _C.gold : _C.warmWhite50,
                            fontSize: 11, fontWeight: FontWeight.w300,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 4),
          // Shutter row: 构图 | 快门 | 蒙版 | 清空 | 相册
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1: 构图 picker
                GestureDetector(
                  onTap: () {
                    if (_showCompositionPicker) { _closePickers(); } else { _openCompositionPicker(); }
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _selectedComposition != null ? _C.gold : _C.warmWhite30, width: 1),
                        ),
                        child: _selectedComposition != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: Image.asset(_selectedComposition!.thumb, fit: BoxFit.cover),
                            )
                          : const Icon(Icons.auto_awesome_mosaic_outlined, size: 22, color: _C.warmWhite50),
                      ),
                      const SizedBox(height: 4),
                      Text(_isEnglish ? 'Guide' : '\u6784\u56fe', style: TextStyle(
                        color: _C.warmWhite.withValues(alpha: 0.4), fontSize: 10, fontWeight: FontWeight.w300,
                      )),
                    ],
                  ),
                ),
                // 2: 蒙版
                GestureDetector(
                  onTap: _pickUserImage,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _userImage != null ? _C.gold : _C.warmWhite30, width: 1),
                        ),
                        child: Icon(Icons.add_photo_alternate_outlined, size: 22, color: _userImage != null ? _C.gold : _C.warmWhite50),
                      ),
                      const SizedBox(height: 4),
                      Text(_isEnglish ? 'Mask' : '\u8499\u7248', style: TextStyle(
                        color: _C.warmWhite.withValues(alpha: 0.4), fontSize: 10, fontWeight: FontWeight.w300,
                      )),
                    ],
                  ),
                ),
                // 3: 快门
                GestureDetector(
                  onTap: _takePicture,
                  child: Container(
                    width: 68, height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _C.warmWhite.withValues(alpha: 0.9), width: 3),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: _C.warmWhite,
                      ),
                    ),
                  ),
                ),
                // 4: 清空
                GestureDetector(
                  onTap: (_selectedComposition != null || _userImage != null) ? () {
                    setState(() {
                      _selectedComposition = null;
                      _selectedPosePath = null;
                      _userImage = null;
                      _guideVisible = false;
                      _showPoseOpacitySlider = false;
                    });
                  } : null,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: (_selectedComposition != null || _userImage != null)
                              ? _C.warmWhite50 : _C.warmWhite.withValues(alpha: 0.1),
                            width: 1,
                          ),
                        ),
                        child: Icon(Icons.layers_clear_rounded, size: 22,
                          color: (_selectedComposition != null || _userImage != null)
                            ? _C.warmWhite70 : _C.warmWhite.withValues(alpha: 0.15)),
                      ),
                      const SizedBox(height: 4),
                      Text(_isEnglish ? 'Clear' : '\u6e05\u7a7a', style: TextStyle(
                        color: _C.warmWhite.withValues(alpha: 0.4), fontSize: 10, fontWeight: FontWeight.w300,
                      )),
                    ],
                  ),
                ),
                // 5: 相册
                GestureDetector(
                  onTap: _openGallery,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _C.warmWhite30, width: 1),
                        ),
                        child: const Icon(Icons.photo_library_outlined, size: 22, color: _C.warmWhite50),
                      ),
                      const SizedBox(height: 4),
                      Text(_isEnglish ? 'Album' : '\u76f8\u518c', style: TextStyle(
                        color: _C.warmWhite.withValues(alpha: 0.4), fontSize: 10, fontWeight: FontWeight.w300,
                      )),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 24),
        ],
      ),
    );
  }

  Widget _buildCompositionGrid() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          color: Colors.black.withValues(alpha: 0.7),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 14),
                width: 32, height: 3,
                decoration: BoxDecoration(color: _C.warmWhite.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(2)),
              ),
              // Close / clear row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_selectedComposition != null)
                      GestureDetector(
                        onTap: () {
                          setState(() { _selectedComposition = null; _selectedPosePath = null; });
                          _closePickers();
                        },
                        child: Text(_isEnglish ? 'Clear' : '清除', style: TextStyle(
                          color: _C.warmWhite.withValues(alpha: 0.5), fontSize: 13, fontWeight: FontWeight.w300,
                        )),
                      )
                    else
                      const SizedBox(width: 40),
                    Text(_isEnglish ? 'Templates' : '构图模板', style: TextStyle(
                      color: _C.warmWhite.withValues(alpha: 0.6), fontSize: 13, fontWeight: FontWeight.w400,
                    )),
                    GestureDetector(
                      onTap: _closePickers,
                      child: Icon(Icons.close_rounded, size: 20, color: _C.warmWhite.withValues(alpha: 0.5)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              // Category tabs
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _buildCategoryChip(null, _isEnglish ? 'All' : '全部'),
                    ...(_compositions.map((c) => c.category).whereType<String>().toSet().toList()
                      ..sort((a, b) {
                        const order = ['腿长显高', '显瘦技巧', '街拍随性', '坐姿系列', '旅拍风景', '表情引导',
                          '经典构图', '黄金比例', '线条引导', '几何框架', '空间透视', '专业技法'];
                        final ai = order.indexOf(a), bi = order.indexOf(b);
                        return (ai < 0 ? 99 : ai).compareTo(bi < 0 ? 99 : bi);
                      })).map((cat) => _buildCategoryChip(cat, _isEnglish ? _categoryEnName(cat) : cat)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4, childAspectRatio: 0.72, crossAxisSpacing: 10, mainAxisSpacing: 12,
                  ),
                  itemCount: _filteredCompositions.length,
                  itemBuilder: (ctx, i) {
                    final item = _filteredCompositions[i];
                    final isSelected = _selectedComposition?.id == item.id;
                    return GestureDetector(
                      onTap: () {
                        if (isSelected) {
                          setState(() { _selectedComposition = null; _selectedPosePath = null; });
                          _closePickers();
                        } else {
                          _selectComposition(item);
                        }
                      },
                      child: Column(
                        children: [
                          Expanded(
                            child: Stack(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(color: isSelected ? _C.gold : Colors.transparent, width: 1.5),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: Image.asset(item.localizedThumb(_isEnglish), fit: BoxFit.cover),
                                  ),
                                ),
                                // Pose indicator
                                if (item.hasPose)
                                  Positioned(
                                    top: 2, right: 2,
                                    child: Container(
                                      width: 14, height: 14,
                                      decoration: BoxDecoration(
                                        color: _C.gold.withValues(alpha: 0.8),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.accessibility_new_rounded, size: 9, color: Colors.white),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          _orientedText(
                            Text(_isEnglish ? item.nameEn : item.name, style: TextStyle(
                              color: isSelected ? _C.gold : _C.warmWhite.withValues(alpha: 0.5),
                              fontSize: 9, fontWeight: FontWeight.w300,
                            ), overflow: TextOverflow.ellipsis),
                          ),
                          _orientedText(
                            Text(_isEnglish ? item.name : item.nameEn.toUpperCase(), style: TextStyle(
                              color: _C.warmWhite.withValues(alpha: 0.25),
                              fontSize: 7, fontWeight: FontWeight.w300, letterSpacing: 0.5,
                            ), overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<CompositionItem> get _filteredCompositions =>
      _selectedCategory == null
          ? _compositions
          : _compositions.where((c) => c.category == _selectedCategory).toList();

  Widget _buildCategoryChip(String? category, String label) {
    final isActive = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: () => setState(() => _selectedCategory = category),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isActive ? _C.gold.withValues(alpha: 0.2) : Colors.transparent,
            border: Border.all(
              color: isActive ? _C.gold : _C.warmWhite.withValues(alpha: 0.15),
              width: 1,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isActive ? _C.gold : _C.warmWhite.withValues(alpha: 0.5),
              fontSize: 11,
              fontWeight: isActive ? FontWeight.w500 : FontWeight.w300,
            ),
          ),
        ),
      ),
    );
  }

  static String _categoryEnName(String zhName) {
    const map = {
      '经典构图': 'Classic',
      '黄金比例': 'Golden Ratio',
      '线条引导': 'Lines',
      '几何框架': 'Geometry',
      '空间透视': 'Space',
      '专业技法': 'Advanced',
      '腿长显高': 'Long Legs',
      '显瘦技巧': 'Slimming',
      '街拍随性': 'Street',
      '坐姿系列': 'Sitting',
      '旅拍风景': 'Travel',
      '表情引导': 'Expression',
      '自拍角度': 'Selfie',
    };
    return map[zhName] ?? zhName;
  }
}
