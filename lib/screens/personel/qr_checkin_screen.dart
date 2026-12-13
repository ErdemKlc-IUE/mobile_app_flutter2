import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../main.dart';
import '../../constants/app_theme.dart';
import '../../constants/app_strings.dart';
import '../../constants/app_constants.dart';
import '../../models/check_in_out_request.dart';
import '../../services/check_in_flow.dart';
import '../../services/location_service.dart';

/// activity_qr_checkin.xml birebir karşılığı
class QrCheckInScreen extends StatefulWidget {
  const QrCheckInScreen({super.key});
  @override
  State<QrCheckInScreen> createState() => _QrCheckInScreenState();
}

class _QrCheckInScreenState extends State<QrCheckInScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tab;
  double _lat = 0, _lng = 0;
  bool _locReady = false, _processing = false;
  String _scanStatus = AppStrings.qrWaiting;
  String _scanLocInfo = AppStrings.locationGetting;

  /// Kamera denetleyicisi: geçerli bir okumadan sonra durdurulur, pop-up kapanana
  /// kadar yeni kare işlenmez.
  final MobileScannerController _scanner = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal, autoStart: true);
  String _genLocInfo = AppStrings.locationGetting;
  String _qrData = '';
  int _countdown = 0;
  Timer? _timer;
  StreamSubscription<Position>? _posSub;
  Timer? _locTimeout;
  bool _locDialogShown = false;
  bool _isRequestingLoc = false;
  bool _cameraAllowed = false;
  static const _validity = 30;
  static const _securityChannel = MethodChannel('com.pdks.mobile/security');
  static const _qrSecretMask = [19, 71, 91, 23, 42, 61, 8];
  static const _qrSecretBytes = [
    86,
    53,
    63,
    114,
    71,
    109,
    108,
    120,
    52,
    4,
    37,
    26,
    15,
    62,
    76,
    102,
    8,
    114,
    73,
    72,
    122,
    118,
    12,
    62,
    110,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setScreenCaptureBlocked(true);
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() {
      if (_tab.index == 1 && _qrData.isEmpty) _genQr();
    });
    _initPermissions();
  }

  Future<void> _setScreenCaptureBlocked(bool blocked) async {
    if (!Platform.isAndroid) return;
    try {
      await _securityChannel
          .invokeMethod<void>('setSecureWindow', {'enabled': blocked});
    } catch (_) {
      // Best effort hardening; QR generation should still work if the channel fails.
    }
  }

  String _qrSecret() {
    return String.fromCharCodes(List<int>.generate(
      _qrSecretBytes.length,
      (index) =>
          _qrSecretBytes[index] ^ _qrSecretMask[index % _qrSecretMask.length],
    ));
  }

  /// Kamera ve konum izinlerini sıralı olarak iste
  Future<void> _initPermissions() async {
    // 1. Önce kamera izni
    await _requestCameraPermission();
    // 2. Sonra konum izni (kamera sonucundan bağımsız)
    await _requestLoc();
  }

  Future<void> _requestCameraPermission() async {
    var status = await Permission.camera.status;
    if (status.isDenied) {
      status = await Permission.camera.request();
    }
    if (mounted) {
      setState(() => _cameraAllowed = status.isGranted || status.isLimited);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _posSub?.cancel();
      _timer?.cancel();
      _locTimeout?.cancel();
      _stopScanner();
    } else if (state == AppLifecycleState.resumed) {
      // Ön plana dönünce izinleri sessizce kontrol et
      _silentPermissionCheck();
      if (!_processing) _startScanner();
    }
  }

  /// Kullanıcı ayarlardan izin verdiyse güncelle — dialog göstermeden
  Future<void> _silentPermissionCheck() async {
    // Kamera izni kontrolü
    if (!_cameraAllowed) {
      final camStatus = await Permission.camera.status;
      if (mounted && (camStatus.isGranted || camStatus.isLimited)) {
        setState(() => _cameraAllowed = true);
      }
    }

    // Konum izni kontrolü
    if (!_locReady && !_isRequestingLoc) {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      final p = await Geolocator.checkPermission();
      if (p == LocationPermission.whileInUse ||
          p == LocationPermission.always) {
        _locDialogShown = false;
        _startLocStream();
      }
    }
  }

  Future<void> _requestLoc() async {
    if (_isRequestingLoc) return;
    _isRequestingLoc = true;
    try {
      // Konum servisi açık mı kontrol et
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _scanLocInfo = AppStrings.locationServiceOff;
            _genLocInfo = AppStrings.locationServiceOff;
          });
          if (!_locDialogShown) {
            _showLocationDialog(
              title: AppStrings.locationServiceOffTitle,
              message: AppStrings.locationServiceOffMsg,
            );
          }
        }
        return;
      }

      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }

      if (p == LocationPermission.denied) {
        if (mounted) {
          setState(() {
            _scanLocInfo = AppStrings.locationDenied;
            _genLocInfo = AppStrings.locationDenied;
          });
          if (!_locDialogShown) {
            _showLocationDialog(
              title: AppStrings.locationPermTitle,
              message: AppStrings.locationPermMsg,
              showRetry: true,
            );
          }
        }
        return;
      }

      if (p == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _scanLocInfo = AppStrings.locationDeniedForever;
            _genLocInfo = AppStrings.locationDeniedForever;
          });
          if (!_locDialogShown) {
            _showLocationDialog(
              title: AppStrings.locationPermTitle,
              message: AppStrings.locationDeniedForeverMsg,
              showSettings: true,
            );
          }
        }
        return;
      }

      // İzin verildi — stream başlat
      _startLocStream();
    } finally {
      _isRequestingLoc = false;
    }
  }

  /// Konum stream'ini başlat (izin kontrolü yapılmış varsayılır)
  void _startLocStream() {
    _posSub?.cancel();
    _locTimeout?.cancel();

    _posSub = Geolocator.getPositionStream(
            locationSettings: LocationService.streamSettings())
        .listen((pos) {
      if (pos.isMocked) {
        setState(() {
          _locReady = false;
          _scanLocInfo = AppStrings.locationMockDetected;
          _genLocInfo = AppStrings.locationMockDetected;
        });
        return;
      }
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _locReady = true;
        final info =
            AppStrings.locationReadyAccuracy(pos.accuracy.toStringAsFixed(0));
        _scanLocInfo = info;
        _genLocInfo = info;
      });
      if (pos.accuracy <= 100) {
        _posSub?.cancel();
        _locTimeout?.cancel();
      }
    });

    // Süre içinde canlı konum gelmezse son bilinen (en fazla 2 dk'lık) konuma
    // bakılır; o da yoksa akış kapatılır.
    _locTimeout = Timer(LocationService.fixTimeout, () async {
      if (_locReady) return;
      final last = await LocationService.lastKnownFresh();
      if (!mounted || _locReady) return;
      if (last == null) {
        _posSub?.cancel();
        setState(() {
          _scanLocInfo = AppStrings.locationFailed;
          _genLocInfo = AppStrings.locationFailed;
        });
        return;
      }
      setState(() {
        _lat = last.latitude;
        _lng = last.longitude;
        _locReady = true;
        final info =
            AppStrings.locationLastKnown(last.accuracy.toStringAsFixed(0));
        _scanLocInfo = info;
        _genLocInfo = info;
      });
    });
  }

  void _showLocationDialog(
      {required String title,
      required String message,
      bool showRetry = false,
      bool showSettings = false}) {
    _locDialogShown = true;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          if (showSettings)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Geolocator.openAppSettings();
              },
              child: Text(AppStrings.openSettings),
            ),
          if (showRetry)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _locDialogShown = false;
                _requestLoc();
              },
              child: Text(AppStrings.btnRetry),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.btnOk),
          ),
        ],
      ),
    );
  }

  Future<void> _stopScanner() async {
    try {
      await _scanner.stop();
    } catch (_) {}
  }

  Future<void> _startScanner() async {
    if (!_cameraAllowed || !mounted) return;
    try {
      await _scanner.start();
    } catch (_) {}
  }

  void _onDetect(BarcodeCapture c) {
    // Okuma kilidi: bir istek sürerken veya pop-up açıkken yeni kare işlenmez
    if (_processing) return;
    final code = c.barcodes.firstOrNull?.rawValue;
    if (code == null || code.isEmpty) return;
    _processing = true;
    _stopScanner();
    _sendScan(code);
  }

  Future<void> _sendScan(String qr) async {
    setState(() => _scanStatus = AppStrings.qrScannedProcessing);
    if (!_locReady) {
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      if (!_locReady) {
        setState(() => _scanStatus = AppStrings.locationWaiting);
        _resumeScanning();
        return;
      }
    }
    final outcome = await CheckInFlow.run(context,
        qr: qr,
        send: (devId, confirmed) => apiService.qrCheckInOut(CheckInOutRequest(
            personnelId: sessionManager.personnelId,
            latitude: _lat,
            longitude: _lng,
            qrCode: qr,
            type: CheckInType.qrScan,
            deviceId: devId,
            confirmedLastAt: confirmed)));
    if (!mounted) return;
    if (outcome == CheckInOutcome.success) {
      // Pop-up "Tamam" ile kapandı → ana ekrana dön; kamera kapalı kalır
      Navigator.pop(context, true);
      return;
    }
    _resumeScanning();
  }

  /// Başarısız/iptal sonrası kısa bir beklemeyle taramaya geri dön
  void _resumeScanning() {
    setState(() => _scanStatus = AppStrings.qrWaiting);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      _processing = false;
      _startScanner();
    });
  }

  void _genQr() {
    _timer?.cancel();

    // 1. C# tarafıyla tamamen aynı olması gereken gizli anahtarınız
    final secretKey = _qrSecret();

    // 2. Dinamik veriler
    final int ts = DateTime.now().millisecondsSinceEpoch;
    final int personnelId = sessionManager.personnelId;

    // 3. Güvenlik İmzası (Hash) Oluşturma
    // Personel ID, Timestamp ve SecretKey'i birleştirip SHA-256 ile şifreliyoruz.
    final String rawData = "$personnelId$ts$secretKey";
    final bytes = utf8.encode(rawData);
    final String signature = sha256
        .convert(bytes)
        .toString(); // Küçük harflerle hex formatında imza üretir

    setState(() {
      // 4. Yeni güvenli QR Formatı: PDKS_CHECKIN | PersonelId | İmza | Timestamp
      _qrData = 'PDKS_CHECKIN|$personnelId|$signature|$ts';
      _countdown = _validity;
    });

    // Geri sayım sayacı
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_countdown <= 1) {
        t.cancel();
        setState(() {
          _countdown = 0;
          _qrData = '';
        });
      } else {
        setState(() => _countdown--);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tab.dispose();
    _timer?.cancel();
    _posSub?.cancel();
    _locTimeout?.cancel();
    _setScreenCaptureBlocked(false);
    _scanner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            onPressed: () => Navigator.pop(context)),
        title: Text(AppStrings.titleQrCheckin),
        bottom: TabBar(
            controller: _tab,
            labelColor: AppColors.white,
            unselectedLabelColor: AppColors.white.withValues(alpha: 0.7),
            indicatorColor: AppColors.white,
            tabs: [
              Tab(text: AppStrings.tabQrScan),
              Tab(text: AppStrings.tabQrGenerate)
            ]),
      ),
      body: TabBarView(controller: _tab, children: [_scanTab(), _genTab()]),
    );
  }

  Widget _scanTab() => Column(children: [
        Expanded(
          child: _cameraAllowed
              ? Stack(children: [
                  MobileScanner(
                    controller: _scanner,
                    onDetect: _onDetect,
                    errorBuilder: (context, error) {
                      return Container(
                        color: Colors.black87,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppDimens.spacingLg),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.error_outline,
                                    color: AppColors.white, size: 64),
                                const SizedBox(height: AppDimens.spacingMd),
                                Text(
                                  AppStrings.cameraFailedTitle,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: AppColors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: AppDimens.spacingSm),
                                Text(
                                  AppStrings.cameraFailedMsg,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: AppColors.white
                                          .withValues(alpha: 0.8),
                                      fontSize: AppDimens.textBody),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        color: Colors.black54,
                        padding: const EdgeInsets.all(AppDimens.spacingMd),
                        child: Text(AppStrings.scanDoorQr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppColors.white,
                                fontSize: AppDimens.textBody)),
                      )),
                ])
              : _cameraPermissionDeniedWidget(),
        ),
        Container(
            color: AppColors.cardBackground,
            padding: const EdgeInsets.all(AppDimens.spacingMd),
            child: Column(children: [
              Text(_scanStatus,
                  style: TextStyle(
                      fontSize: AppDimens.textSubtitle,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              Text(_scanLocInfo,
                  style: TextStyle(
                      fontSize: AppDimens.textCaption,
                      color: AppColors.textSecondary)),
            ])),
      ]);

  Widget _cameraPermissionDeniedWidget() {
    return Container(
      color: Colors.black87,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.no_photography,
                  color: AppColors.white, size: 64),
              const SizedBox(height: AppDimens.spacingMd),
              Text(
                AppStrings.cameraPermTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppColors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppDimens.spacingSm),
              Text(
                AppStrings.cameraPermMsg,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.8),
                    fontSize: AppDimens.textBody),
              ),
              const SizedBox(height: AppDimens.spacingLg),
              SizedBox(
                width: 200,
                height: AppDimens.buttonHeight,
                child: ElevatedButton.icon(
                  onPressed: () => openAppSettings(),
                  icon: const Icon(Icons.settings),
                  label: Text(AppStrings.openSettings),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _genTab() => SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimens.spacingLg),
        child: Column(children: [
          Text(AppStrings.showToReader,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: AppDimens.textSubtitle,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary)),
          const SizedBox(height: AppDimens.spacingLg),
          // QR kart
          Material(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            elevation: 4,
            child: SizedBox(
                width: 280,
                height: 280,
                child: Padding(
                  padding: const EdgeInsets.all(AppDimens.spacingMd),
                  child: _qrData.isNotEmpty && _countdown > 0
                      ? QrImageView(
                          data: _qrData, version: QrVersions.auto, size: 248)
                      : Center(
                          child: Icon(Icons.qr_code,
                              size: 100, color: AppColors.textHint)),
                )),
          ),
          const SizedBox(height: AppDimens.spacingMd),
          Text(_genLocInfo,
              style: TextStyle(
                  fontSize: AppDimens.textCaption,
                  color: AppColors.textSecondary)),
          const SizedBox(height: AppDimens.spacingSm),
          if (_countdown > 0)
            Text(AppStrings.qrTimerValidity(_countdown),
                style: TextStyle(
                    fontSize: AppDimens.textBody,
                    fontWeight: FontWeight.bold,
                    color: _countdown <= 10
                        ? AppColors.statusDanger
                        : AppColors.primary))
          else if (_qrData.isEmpty && _countdown == 0)
            const Text('')
          else
            Text(AppStrings.qrTimerExpired,
                style: TextStyle(
                    color: AppColors.statusDanger,
                    fontWeight: FontWeight.bold)),
          const SizedBox(height: AppDimens.spacingMd),
          SizedBox(
              width: 200,
              height: AppDimens.buttonHeight,
              child: ElevatedButton(
                  onPressed: _genQr, child: Text(AppStrings.newQr))),
        ]),
      );
}
