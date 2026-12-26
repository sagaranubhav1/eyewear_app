import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/fitting/face_landmarks.dart';
import '../../../core/fitting/frame_fit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/money.dart';
import '../../../data/face/face_scan_engine.dart';
import '../../../domain/entities/catalog.dart';
import '../../../domain/entities/people.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/ui_kit.dart';

class FaceSizeScreen extends ConsumerStatefulWidget {
  const FaceSizeScreen({super.key, this.customerId});

  final String? customerId;

  @override
  ConsumerState<FaceSizeScreen> createState() => _FaceSizeScreenState();
}

class _FaceSizeScreenState extends ConsumerState<FaceSizeScreen> with WidgetsBindingObserver {
  final _engine = createFaceScanEngine();
  final _picker = ImagePicker();
  CameraController? _camera;
  String? _cameraError;
  bool _busy = false;
  Uint8List? _photo;
  FaceMetrics? _metrics;
  String? _customerId;
  final _faceWidth = TextEditingController();
  final _pd = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _customerId = widget.customerId;
    if (_customerId != null) {
      final matches = ref.read(shopProvider).customers.where((item) => item.id == _customerId);
      if (matches.isNotEmpty) {
        final customer = matches.first;
        if (customer.faceWidthMm > 0) _faceWidth.text = customer.faceWidthMm.toStringAsFixed(1);
        if (customer.scannedPd > 0) {
          _pd.text = customer.scannedPd.toStringAsFixed(1);
        } else {
          final rx = ref.read(shopProvider).prescriptions.where((item) => item.customerId == customer.id);
          if (rx.isNotEmpty && rx.first.binocularPd > 0) {
            _pd.text = rx.first.binocularPd.toStringAsFixed(1);
          }
        }
      }
    }
    _bootCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    _engine.dispose();
    _faceWidth.dispose();
    _pd.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      camera.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _bootCamera();
    }
  }

  Future<void> _bootCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _cameraError = 'No camera found. Upload a photo or enter measurements.');
        return;
      }
      final front = cameras.where((item) => item.lensDirection == CameraLensDirection.front);
      final selected = front.isEmpty ? cameras.first : front.first;
      final controller = CameraController(selected, ResolutionPreset.medium, enableAudio: false);
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _cameraError = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _cameraError = 'Camera permission is needed to scan a face.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopProvider);
    final customer = shop.customers.cast<Customer?>().firstWhere(
          (item) => item?.id == _customerId,
          orElse: () => null,
        );
    final matches = _metrics == null
        ? const <Product>[]
        : FrameFit.recommend(shop.products, _metrics!);

    return ListView(
      children: [
        PageHeader(
          title: 'Face size scan',
          subtitle: 'Align the face, scan once, and get the Lenskart-style frame size.',
          actions: [
            OutlinedButton(
              onPressed: _pickCustomer,
              child: Text(customer?.name ?? 'Choose customer'),
            ),
          ],
        ),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Remove glasses. Look straight at the camera in even light.', style: AppTypography.instance.bodyMuted),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _faceWidth,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Face width mm'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _pd,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'PD mm'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final band in FrameSizeBand.values)
                    ActionChip(
                      label: Text(band.label),
                      onPressed: () => _applyBand(band),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : _capture,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Scan face'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _upload,
                    icon: const Icon(Icons.photo_outlined),
                    label: const Text('Upload photo'),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : _applyManual,
                    child: const Text('Enter measurements'),
                  ),
                ],
              ),
              if (_metrics != null) ...[
                const SizedBox(height: 16),
                _results(_metrics!, matches, shop.settings.currency, customer),
              ],
              const SizedBox(height: 12),
              _preview(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _preview() {
    final camera = _camera;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_photo != null)
              Image.memory(_photo!, fit: BoxFit.cover)
            else if (camera != null && camera.value.isInitialized)
              CameraPreview(camera)
            else
              ColoredBox(
                color: AppColors.ink,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _cameraError ?? 'Starting camera…',
                      textAlign: TextAlign.center,
                      style: AppTypography.instance.body.copyWith(color: Colors.white),
                    ),
                  ),
                ),
              ),
            IgnorePointer(
              child: CustomPaint(painter: _FaceGuidePainter()),
            ),
            if (_busy)
              const ColoredBox(
                color: Color(0x66000000),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _results(FaceMetrics metrics, List<Product> matches, String currency, Customer? customer) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(metrics.sizeLabel, style: AppTypography.instance.headline),
              const SizedBox(height: 6),
              Text(
                '${metrics.band.rangeLabel} · face ${metrics.faceWidthMm.toStringAsFixed(1)} mm · PD ${metrics.pdMm.toStringAsFixed(1)} mm',
                style: AppTypography.instance.bodyMuted,
              ),
              const SizedBox(height: 10),
              Text('Face shape · ${metrics.shapeLabel}', style: AppTypography.instance.titleSm),
              const SizedBox(height: 4),
              Text(
                'Try ${FrameFit.suggestedShapes(metrics.faceShape).join(', ')}. Suggested lens width ${FrameFit.recommendedLensWidth(metrics).toStringAsFixed(0)} mm.',
                style: AppTypography.instance.body,
              ),
              const SizedBox(height: 12),
              if (customer != null)
                FilledButton(
                  onPressed: () => _save(customer, metrics),
                  child: Text('Save to ${customer.name}'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionTitle('Frames that fit'),
        const SizedBox(height: 8),
        if (matches.isEmpty)
          const EmptyState(
            title: 'No close stock match',
            message: 'No frame in stock sits within the recommended width and PD.',
          ),
        for (final product in matches)
          Card(
            child: ListTile(
              title: Text(product.name),
              subtitle: Text('${product.size} · ${product.brand} · ${product.stock} in stock'),
              trailing: Text(Money.format(product.price, currency: currency)),
              onTap: () => context.go('/inventory'),
            ),
          ),
      ],
    );
  }

  Future<void> _pickCustomer() async {
    final shop = ref.read(shopProvider);
    final selected = await showAppOptionSheet<String>(
      context: context,
      title: 'Customer',
      options: [
        for (final customer in shop.customers)
          SheetOption(value: customer.id, label: customer.name, subtitle: customer.phone),
      ],
    );
    if (selected?.value != null) {
      setState(() {
        _customerId = selected!.value;
        final customer = ref.read(shopProvider).customers.firstWhere((item) => item.id == selected.value);
        if (customer.faceWidthMm > 0) _faceWidth.text = customer.faceWidthMm.toStringAsFixed(1);
        if (customer.scannedPd > 0) _pd.text = customer.scannedPd.toStringAsFixed(1);
      });
    }
  }

  Future<void> _capture() async {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) {
      await showFailure(context, _cameraError ?? 'Camera is not ready.');
      return;
    }
    setState(() => _busy = true);
    try {
      final file = await camera.takePicture();
      await _analyze(await file.readAsBytes(), path: file.path);
    } catch (_) {
      if (mounted) await showFailure(context, 'Could not capture that frame.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 92);
    if (file == null) return;
    setState(() => _busy = true);
    try {
      await _analyze(await file.readAsBytes(), path: file.path);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _analyze(Uint8List bytes, {String? path}) async {
    setState(() => _photo = bytes);
    final sample = await _engine.detect(bytes, path: path);
    final knownPd = double.tryParse(_pd.text);
    FaceMetrics? metrics;
    if (sample != null && sample.hasMesh) {
      metrics = FaceLandmarkMath.metricsFromMesh(sample, knownPdMm: knownPd);
    } else if (sample != null && sample.points.length >= 2) {
      final left = sample.points[0].offset;
      final right = sample.points[1].offset;
      final leftCheek = sample.points.length > 2 && sample.points[2].x != 0
          ? sample.points[2].offset
          : null;
      final rightCheek = sample.points.length > 3 && sample.points[3].x != 0
          ? sample.points[3].offset
          : null;
      final bounds = sample.points.length > 5
          ? Rect.fromLTRB(
              sample.points[4].x,
              sample.points[4].y,
              sample.points[5].x,
              sample.points[5].y,
            )
          : Rect.fromLTWH(0, 0, sample.imageWidth, sample.imageHeight);
      metrics = FaceLandmarkMath.metricsFromEyes(
        leftEye: left,
        rightEye: right,
        leftCheek: leftCheek,
        rightCheek: rightCheek,
        bounds: bounds,
        knownPdMm: knownPd,
      );
    }
    if (metrics == null) {
      if (mounted) {
        await showFailure(
          context,
          'Could not read a clear face. Retake the photo or enter face width and PD.',
        );
      }
      return;
    }
    _applyMetrics(metrics);
  }

  void _applyBand(FrameSizeBand band) {
    final width = switch (band) {
      FrameSizeBand.extraNarrow => 128.0,
      FrameSizeBand.narrow => 132.0,
      FrameSizeBand.medium => 136.0,
      FrameSizeBand.wide => 140.0,
      FrameSizeBand.extraWide => 144.0,
    };
    final pd = double.tryParse(_pd.text) ?? (width / 2.15);
    _faceWidth.text = width.toStringAsFixed(0);
    _pd.text = pd.toStringAsFixed(1);
    _applyMetrics(
      FaceMetrics(
        faceWidthMm: width,
        pdMm: pd,
        faceShape: FaceShape.oval,
        source: 'size-band',
      ),
    );
  }

  void _applyManual() {
    final width = double.tryParse(_faceWidth.text);
    final pd = double.tryParse(_pd.text);
    if (width == null || width < 110 || pd == null || pd < 45) {
      showFailure(context, 'Enter a face width and PD in millimetres.');
      return;
    }
    _applyMetrics(
      FaceMetrics(
        faceWidthMm: width,
        pdMm: pd,
        faceShape: FaceShape.oval,
        source: 'manual',
      ),
    );
  }

  void _applyMetrics(FaceMetrics metrics) {
    setState(() {
      _metrics = metrics;
      _faceWidth.text = metrics.faceWidthMm.toStringAsFixed(1);
      _pd.text = metrics.pdMm.toStringAsFixed(1);
    });
  }

  Future<void> _save(Customer customer, FaceMetrics metrics) async {
    final result = await ref.read(shopRepositoryProvider).saveCustomer(
          customer.copyWith(
            faceWidthMm: metrics.faceWidthMm,
            scannedPd: metrics.pdMm,
            faceShape: metrics.shapeLabel,
            frameSize: metrics.sizeLabel,
            faceScannedAt: DateTime.now(),
          ),
        );
    if (!mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (_) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('Frame size saved for ${customer.name}.', title: 'Face scan saved');
      },
    );
  }
}

class _FaceGuidePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final oval = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.62,
      height: size.height * 0.72,
    );
    final overlay = Path()
      ..addRect(Offset.zero & size)
      ..addOval(oval)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(overlay, Paint()..color = const Color(0x66000000));
    canvas.drawOval(
      oval,
      Paint()
        ..color = AppColors.tealBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
