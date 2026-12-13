import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/location_service.dart';
import 'package:latlong2/latlong.dart';
import '../../main.dart';
import '../../constants/app_theme.dart';
import '../../constants/app_strings.dart';
import '../../constants/app_constants.dart';
import '../../models/check_in_out_request.dart';
import '../../services/check_in_flow.dart';
import '../../widgets/common_widgets.dart';

/// activity_location_checkin.xml birebir karşılığı
class LocationCheckInScreen extends StatefulWidget {
  const LocationCheckInScreen({super.key});
  @override
  State<LocationCheckInScreen> createState() => _LocationCheckInScreenState();
}

class _LocationCheckInScreenState extends State<LocationCheckInScreen>
    with WidgetsBindingObserver {
  double _lat = 0, _lng = 0, _acc = 0;
  final MapController _map = MapController();
  bool _mapReady = false;
  bool _locationReady = false, _isLoading = false, _btnEnabled = false;
  String _status = AppStrings.locationGetting;
  String _locationInfo = AppStrings.coordsWaiting;
  String _currentTime = '--:--';
  Timer? _clock;
  StreamSubscription<Position>? _posSub;
  Timer? _locTimeout;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startClock();
    _requestLocation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // Arka plana geçince kaynakları durdur
      _clock?.cancel();
      _posSub?.cancel();
      _locTimeout?.cancel();
    } else if (state == AppLifecycleState.resumed) {
      // Ön plana dönünce tekrar başlat
      _startClock();
      if (!_locationReady) _requestLocation();
    }
  }

  void _startClock() {
    _tick();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final n = DateTime.now();
    if (mounted) {
      setState(() => _currentTime =
          '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}:${n.second.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _requestLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      setState(() => _status = AppStrings.locationServiceOff);
      return;
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      setState(() => _status = AppStrings.locationPermissionRequired);
      return;
    }

    _posSub = Geolocator.getPositionStream(
            locationSettings: LocationService.streamSettings())
        .listen((pos) {
      if (pos.isMocked) {
        setState(() {
          _status = AppStrings.locationMockDetected;
          _locationReady = false;
          _btnEnabled = false;
        });
        return;
      }
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _locationReady = true;
        _btnEnabled = true;
        _status = AppStrings.locationReady;
        _acc = pos.accuracy;
        _locationInfo =
            '${_lat.toStringAsFixed(6)}, ${_lng.toStringAsFixed(6)} (±${pos.accuracy.toStringAsFixed(0)}m)';
      });
      // Yeterli doğruluk sağlandığında stream'i kapat — pil tasarrufu
      if (pos.accuracy <= 100) {
        _posSub?.cancel();
        _locTimeout?.cancel();
      }
    });

    // Süre içinde canlı konum gelmezse son bilinen (en fazla 2 dk'lık) konuma
    // bakılır; o da yoksa akış kapatılır.
    _locTimeout = Timer(LocationService.fixTimeout, () async {
      if (_locationReady) return;
      final last = await LocationService.lastKnownFresh();
      if (!mounted || _locationReady) return;
      if (last == null) {
        _posSub?.cancel();
        setState(() => _status = AppStrings.locationFailedRetry);
        return;
      }
      setState(() {
        _lat = last.latitude;
        _lng = last.longitude;
        _acc = last.accuracy;
        _locationReady = true;
        _btnEnabled = true;
        _status =
            AppStrings.locationLastKnown(last.accuracy.toStringAsFixed(0));
        _locationInfo =
            '${_lat.toStringAsFixed(6)}, ${_lng.toStringAsFixed(6)} (±${last.accuracy.toStringAsFixed(0)}m)';
      });
    });
  }

  Future<void> _doCheckIn() async {
    if (!_locationReady || _isLoading) return;
    setState(() {
      _btnEnabled = false;
      _isLoading = true;
    });
    final outcome = await CheckInFlow.run(context,
        send: (devId, confirmed) => apiService.checkInOut(CheckInOutRequest(
            personnelId: sessionManager.personnelId,
            latitude: _lat,
            longitude: _lng,
            type: CheckInType.location,
            deviceId: devId,
            confirmedLastAt: confirmed)));
    if (!mounted) return;
    if (outcome == CheckInOutcome.success) {
      // Pop-up "Tamam" ile kapandı → ana ekrana dön (yeni işlem yapılamaz)
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _isLoading = false;
      _btnEnabled = _locationReady;
    });
  }

  /// OpenStreetMap üzerinde yalnızca personelin anlık konumu ve doğruluk dairesi
  Widget _mapView() {
    final p = LatLng(_lat, _lng);
    if (_mapReady) {
      // Konum güncellendikçe haritayı ortala
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          _map.move(p, _map.camera.zoom);
        } catch (_) {}
      });
    }
    return Container(
      height: 220,
      margin: const EdgeInsets.only(bottom: AppDimens.spacingLg),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        border: Border.all(color: AppColors.divider),
      ),
      child: FlutterMap(
        mapController: _map,
        options: MapOptions(
          initialCenter: p,
          initialZoom: 17,
          onMapReady: () => _mapReady = true,
          interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'tr.com.onlinepdks.mobile',
          ),
          CircleLayer(circles: [
            CircleMarker(
              point: p,
              radius: _acc.clamp(5, 500).toDouble(),
              useRadiusInMeter: true,
              color: AppColors.primary.withValues(alpha: 0.15),
              borderColor: AppColors.primary,
              borderStrokeWidth: 1.5,
            ),
          ]),
          MarkerLayer(markers: [
            Marker(
              point: p,
              width: 36,
              height: 36,
              child: const Icon(Icons.location_on,
                  color: AppColors.primaryDark, size: 36),
            ),
          ]),
          SimpleAttributionLayer.singleLink(text: '© OpenStreetMap'),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _posSub?.cancel();
    _locTimeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PdksToolbar(title: AppStrings.titleLocationCheckin),
      backgroundColor: AppColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimens.spacingLg),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            // Konum hazırsa harita, değilse 120x120 gradient ikon
            if (_locationReady)
              _mapView()
            else
              Container(
                width: 120,
                height: 120,
                margin: const EdgeInsets.only(bottom: AppDimens.spacingLg),
                decoration:
                    const BoxDecoration(gradient: AppColors.orangeGradient),
                padding: const EdgeInsets.all(30),
                child: const Icon(Icons.my_location,
                    color: AppColors.white, size: 60),
              ),

            Text(_status,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _locationReady
                        ? AppColors.textPrimary
                        : AppColors.textSecondary)),
            const SizedBox(height: AppDimens.spacingSm),
            Text(_locationInfo,
                style: TextStyle(
                    fontSize: AppDimens.textCaption,
                    color: AppColors.textSecondary)),
            const SizedBox(height: AppDimens.spacingLg),

            // Saat
            Text(_currentTime,
                style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary)),
            const SizedBox(height: AppDimens.spacingLg),

            // Buton
            SizedBox(
                width: 220,
                height: AppDimens.buttonHeight,
                child: ElevatedButton(
                  onPressed: _btnEnabled && !_isLoading ? _doCheckIn : null,
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.white))
                      : Text(AppStrings.checkInOutButton),
                )),

            if (_isLoading)
              const Padding(
                  padding: EdgeInsets.only(top: AppDimens.spacingMd),
                  child: CircularProgressIndicator(color: AppColors.primary)),
          ]),
        ),
      ),
    );
  }
}
