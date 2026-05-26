import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const CampusApp());
}

class CampusApp extends StatelessWidget {
  const CampusApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Navigator',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const MapScreen(),
    );
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  Position? _currentPosition;

  // App State
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  LatLng? _selectedDestination;

  // Default initial camera position (Center of Campus)
  final CameraPosition _initialCameraPosition = const CameraPosition(
    target: LatLng(3.1390, 101.6869),
    zoom: 15,
  );

  // Campus Data
  final List<Map<String, dynamic>> campusPlaces = [
  {'id': 'library', 'name': 'Main Library', 'lat': 3.1390, 'lng': 101.6869},
  {'id': 'cafeteria', 'name': 'Student Cafeteria', 'lat': 3.1402, 'lng': 101.6881},
  {'id': 'lab', 'name': 'Computing Lab', 'lat': 3.1381, 'lng': 101.6875},
  ];

  @override
  void initState() {
    super.initState();
    _loadCampusMarkers();
    _determinePosition(); // Request permission and get location on startup
  }

  // 1. Setup initial markers
  void _loadCampusMarkers() {
    for (var place in campusPlaces) {
      final marker = Marker(
        markerId: MarkerId(place['id'] as String),
        position: LatLng(place['lat'] as double, place['lng'] as double),
        infoWindow: InfoWindow(title: place['name'] as String),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        onTap: () => _onDestinationSelected(LatLng(place['lat'] as double, place['lng'] as double)),
      );
      _markers.add(marker);
    }
    setState(() {});
  }

  // 2. Request Permission & Get Location
  Future _determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return; // Handle UI feedback in real app

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    if (permission == LocationPermission.deniedForever) return;

    // Get actual position
    Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high)
    );

    setState(() {
      _currentPosition = position;
    });

    // Move camera to user
    _mapController?.animateCamera(
      CameraUpdate.newLatLng(LatLng(position.latitude, position.longitude)),
    );
  }

  // 3. Handle Destination Selection and Routing
  void _onDestinationSelected(LatLng destination) {
    setState(() {
      _selectedDestination = destination;

      // Draw straight line if user location is known
      if (_currentPosition != null) {
        _polylines.clear();
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: [
              LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
              destination
            ],
            color: Colors.blue,
            width: 5,
          ),
        );
      }
    });

    // Move camera to destination
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(destination, 16));
  }

  // 4. Open External Navigation App (Google/Apple Maps)
  Future _openExternalNavigation() async {
    if (_selectedDestination == null) return;

    // Construct Google Maps URL intent
    final lat = _selectedDestination!.latitude;
    final lng = _selectedDestination!.longitude;
    final Uri url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      debugPrint('Could not launch navigation map app.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus Navigator')),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _initialCameraPosition,
            myLocationEnabled: true, // Shows blue dot automatically
            myLocationButtonEnabled: false, // Custom button below
            markers: _markers,
            polylines: _polylines,
            onMapCreated: (GoogleMapController controller) {
              _mapController = controller;
            },
          ),

          // Custom Floating Controls
          Positioned(
            bottom: 30,
            right: 16,
            child: Column(
              children: [
                FloatingActionButton(
                  heroTag: 'loc',
                  onPressed: _determinePosition,
                  backgroundColor: Colors.white,
                  child: const Icon(Icons.my_location, color: Colors.blue),
                ),
                const SizedBox(height: 16),
                if (_selectedDestination != null)
                  FloatingActionButton.extended(
                    heroTag: 'nav',
                    onPressed: _openExternalNavigation,
                    icon: const Icon(Icons.directions),
                    label: const Text('Navigate'),
                    backgroundColor: Colors.blue,
                  ),
              ],
            ),
          )
        ],
      ),
    );
  }
}