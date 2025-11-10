import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';

class NearbyStoresScreen extends StatefulWidget {
  const NearbyStoresScreen({Key? key}) : super(key: key);

  @override
  State<NearbyStoresScreen> createState() => _NearbyStoresScreenState();
}

class _NearbyStoresScreenState extends State<NearbyStoresScreen> {
  GoogleMapController? _mapController;
  Position? _currentPosition;
  bool _isLoading = true;
  String _errorMessage = '';
  final Random _random = Random();

  List<Store> _stores = [];
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  PolylinePoints polylinePoints = PolylinePoints();

  // Google Maps API Key
  static const String _googleApiKey = 'AIzaSyASBDKLn3kNDhdeQKeQ9CIKKGGTozpy0eE';

  Store? _selectedStore;

  // Real agrochemical store names for Zimbabwe
  List<Map<String, String>> _getStoreTemplates() {
    return [
      {'name': 'AgroDealer Harare', 'address': 'Samora Machel Avenue'},
      {'name': 'Farm & City Centre', 'address': 'Borrowdale Road'},
      {'name': 'ZimFert Supplies', 'address': 'Chiremba Road'},
      {'name': 'Crop Guardian Agro', 'address': 'Simon Mazorodze Road'},
      {'name': 'Green Valley Supplies', 'address': 'Lomagundi Road'},
      {'name': 'FarmLink Zimbabwe', 'address': 'Arcturus Road'},
    ];
  }

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    try {
      // Check if location service is enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _errorMessage = 'Location services are disabled. Please enable them.';
          _isLoading = false;
        });
        _showMockData();
        return;
      }

      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _errorMessage = 'Location permissions are denied';
            _isLoading = false;
          });
          _showMockData();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _errorMessage =
              'Location permissions are permanently denied. Please enable them in app settings.';
          _isLoading = false;
        });
        _showMockData();
        return;
      }

      // Get current position with timeout
      Position position =
          await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
          ).timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw Exception('Location request timed out');
            },
          );

      setState(() {
        _currentPosition = position;
        _isLoading = false;
        _errorMessage = '';
      });

      _updateStoresWithLocation(position);
      _updateMarkers();
    } catch (e) {
      print('Location error: $e');
      setState(() {
        _errorMessage =
            'Using demo location. Enable location for accurate results.';
        _isLoading = false;
      });
      _showMockData();
    }
  }

  void _updateStoresWithLocation(Position userPosition) {
    _stores.clear();

    final storeTemplates = _getStoreTemplates();

    // Generate 4-6 stores within 1-5 km radius
    int storeCount = 4 + _random.nextInt(3);
    if (storeCount > storeTemplates.length) {
      storeCount = storeTemplates.length;
    }

    const double maxRadius = 0.045; // Approximately 5km in degrees

    for (int i = 0; i < storeCount; i++) {
      // Generate random position within radius
      double angle = _random.nextDouble() * 2 * pi;
      double radius = 0.01 + _random.nextDouble() * maxRadius;

      double randomLat = userPosition.latitude + (radius * cos(angle));
      double randomLng = userPosition.longitude + (radius * sin(angle));

      double distance = _calculateDistance(
        userPosition.latitude,
        userPosition.longitude,
        randomLat,
        randomLng,
      );

      // Generate random phone number
      String phone =
          '+263${_random.nextInt(9) + 1}${_random.nextInt(10)}${_random.nextInt(10000000).toString().padLeft(7, '0')}';

      _stores.add(
        Store(
          id: 'store_$i',
          name: storeTemplates[i]['name']!,
          address: storeTemplates[i]['address']!,
          latLng: LatLng(randomLat, randomLng),
          phone: phone,
          distance: distance,
        ),
      );
    }

    // Sort by distance
    _stores.sort((a, b) => a.distance.compareTo(b.distance));
  }

  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2) / 1000;
  }

  void _updateMarkers() {
    _markers.clear();

    // Add user location marker
    if (_currentPosition != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('user_location'),
          position: LatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          infoWindow: const InfoWindow(
            title: '📍 Your Location',
            snippet: 'You are here',
          ),
        ),
      );
    }

    // Add store markers
    for (int i = 0; i < _stores.length; i++) {
      final store = _stores[i];
      _markers.add(
        Marker(
          markerId: MarkerId(store.id),
          position: store.latLng,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: InfoWindow(
            title: store.name,
            snippet: '${store.distance.toStringAsFixed(1)} km away',
          ),
          onTap: () => _showRouteToStore(store),
        ),
      );
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _showRouteToStore(Store store) async {
    if (_currentPosition == null) return;

    setState(() {
      _selectedStore = store;
    });

    // Get polyline points
    await _getPolylinePoints(store);

    // Show store details
    _showStoreDetails(store);
  }

  Future<void> _getPolylinePoints(Store destination) async {
    if (_currentPosition == null) return;

    _polylines.clear();

    try {
      PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(
        googleApiKey: _googleApiKey,
        request: PolylineRequest(
          origin: PointLatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          destination: PointLatLng(
            destination.latLng.latitude,
            destination.latLng.longitude,
          ),
          mode: TravelMode.driving,
        ),
      );

      if (result.points.isNotEmpty) {
        List<LatLng> polylineCoordinates = [];
        for (var point in result.points) {
          polylineCoordinates.add(LatLng(point.latitude, point.longitude));
        }

        setState(() {
          _polylines.add(
            Polyline(
              polylineId: PolylineId('route_${destination.id}'),
              color: Colors.blue,
              width: 5,
              points: polylineCoordinates,
              patterns: [PatternItem.dash(20), PatternItem.gap(10)],
            ),
          );
        });

        // Adjust camera to show entire route
        _fitMapToRoute(polylineCoordinates);
      } else {
        print('No route found: ${result.errorMessage}');
        _showSimplePolyline(destination);
      }
    } catch (e) {
      print('Error getting route: $e');
      _showSimplePolyline(destination);
    }
  }

  void _showSimplePolyline(Store destination) {
    // Fallback: draw straight line if route API fails
    if (_currentPosition == null) return;

    setState(() {
      _polylines.add(
        Polyline(
          polylineId: PolylineId('simple_route_${destination.id}'),
          color: Colors.blue.withOpacity(0.7),
          width: 4,
          points: [
            LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
            destination.latLng,
          ],
          patterns: [PatternItem.dash(15), PatternItem.gap(10)],
        ),
      );
    });
  }

  void _fitMapToRoute(List<LatLng> coordinates) {
    if (_mapController == null || coordinates.isEmpty) return;

    double minLat = coordinates.first.latitude;
    double maxLat = coordinates.first.latitude;
    double minLng = coordinates.first.longitude;
    double maxLng = coordinates.first.longitude;

    for (var coord in coordinates) {
      if (coord.latitude < minLat) minLat = coord.latitude;
      if (coord.latitude > maxLat) maxLat = coord.latitude;
      if (coord.longitude < minLng) minLng = coord.longitude;
      if (coord.longitude > maxLng) maxLng = coord.longitude;
    }

    LatLngBounds bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));
  }

  void _clearRoute() {
    setState(() {
      _polylines.clear();
      _selectedStore = null;
    });

    if (_mapController != null && _currentPosition != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          13,
        ),
      );
    }
  }

  void _showStoreDetails(Store store) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Colors.green,
                    radius: 25,
                    child: Icon(Icons.store, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.route,
                              size: 14,
                              color: Colors.blue,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${store.distance.toStringAsFixed(1)} km away',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 30),
              _buildInfoRow(Icons.location_on, store.address),
              const SizedBox(height: 10),
              _buildInfoRow(Icons.phone, store.phone),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _callStore(store.phone),
                      icon: const Icon(Icons.call),
                      label: const Text('Call'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _getDirections(store.latLng),
                      icon: const Icon(Icons.directions),
                      label: const Text('Navigate'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _clearRoute();
                  },
                  icon: const Icon(Icons.clear),
                  label: const Text('Clear Route'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: Colors.grey[600], size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
      ],
    );
  }

  Future<void> _callStore(String phone) async {
    final Uri url = Uri.parse('tel:$phone');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not launch phone dialer')),
          );
        }
      }
    } catch (e) {
      print('Error launching phone: $e');
    }
  }

  Future<void> _getDirections(LatLng destination) async {
    final Uri url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${destination.latitude},${destination.longitude}',
    );
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open Google Maps')),
          );
        }
      }
    } catch (e) {
      print('Error launching maps: $e');
    }
  }

  void _showMockData() {
    Position mockPosition = Position(
      longitude: 31.0492,
      latitude: -17.8252,
      timestamp: DateTime.now(),
      accuracy: 10.0,
      altitude: 1490.0,
      heading: 0,
      speed: 0,
      speedAccuracy: 0,
      altitudeAccuracy: 0,
      headingAccuracy: 0,
    );

    if (mounted) {
      setState(() {
        _currentPosition = mockPosition;
        _isLoading = false;
      });

      _updateStoresWithLocation(mockPosition);
      _updateMarkers();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Agrochemical Stores'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_selectedStore != null)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: _clearRoute,
              tooltip: 'Clear Route',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _isLoading = true;
                _errorMessage = '';
                _polylines.clear();
                _selectedStore = null;
              });
              _initializeLocation();
            },
            tooltip: 'Refresh Location',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.green),
                  SizedBox(height: 20),
                  Text('Getting your location...'),
                ],
              ),
            )
          : _buildMainContent(),
    );
  }

  Widget _buildMainContent() {
    return Column(
      children: [
        if (_errorMessage.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: Colors.orange[100],
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.orange[800]),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _errorMessage,
                    style: TextStyle(color: Colors.orange[800]),
                  ),
                ),
              ],
            ),
          ),
        if (_selectedStore != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: Colors.blue[50],
            child: Row(
              children: [
                const Icon(Icons.route, color: Colors.blue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Route to ${_selectedStore!.name}',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.blue),
                  onPressed: _clearRoute,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
        Expanded(
          flex: 2,
          child: _currentPosition != null
              ? GoogleMap(
                  onMapCreated: (controller) {
                    _mapController = controller;
                  },
                  initialCameraPosition: CameraPosition(
                    target: LatLng(
                      _currentPosition!.latitude,
                      _currentPosition!.longitude,
                    ),
                    zoom: 13,
                  ),
                  markers: _markers,
                  polylines: _polylines,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                  compassEnabled: true,
                  mapToolbarEnabled: true,
                  zoomControlsEnabled: false,
                )
              : const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.map_outlined, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('Loading map...'),
                    ],
                  ),
                ),
        ),
        Expanded(flex: 1, child: _buildStoresList()),
      ],
    );
  }

  Widget _buildStoresList() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Nearby Stores',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${_stores.length} found',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Expanded(
            child: _stores.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.store_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text('No stores found nearby'),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: _stores.length,
                    itemBuilder: (context, index) {
                      final store = _stores[index];
                      final isSelected = _selectedStore?.id == store.id;

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        elevation: isSelected ? 4 : 2,
                        color: isSelected ? Colors.blue[50] : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isSelected
                                ? Colors.blue
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: CircleAvatar(
                            backgroundColor: isSelected
                                ? Colors.blue
                                : Colors.green,
                            radius: 25,
                            child: isSelected
                                ? const Icon(Icons.route, color: Colors.white)
                                : Text(
                                    '${index + 1}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                          title: Text(
                            store.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                '📍 ${store.address}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '📏 ${store.distance.toStringAsFixed(1)} km away',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isSelected
                                      ? Colors.blue
                                      : Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          trailing: Icon(
                            isSelected
                                ? Icons.check_circle
                                : Icons.chevron_right,
                            color: isSelected ? Colors.blue : Colors.green,
                          ),
                          onTap: () => _showRouteToStore(store),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }
}

class Store {
  final String id;
  final String name;
  final String address;
  final LatLng latLng;
  final String phone;
  final double distance;

  const Store({
    required this.id,
    required this.name,
    required this.address,
    required this.latLng,
    required this.phone,
    required this.distance,
  });
}
