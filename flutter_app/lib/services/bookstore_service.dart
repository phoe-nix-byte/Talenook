import 'dart:math';

import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One bookstore or library near you.
class Bookstore {
  const Bookstore({
    required this.id,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
    required this.mapsUrl,
    required this.distanceKm,
    this.kind = 'bookstore',
  });

  final String id;
  final String name;
  final String address;
  final double lat;
  final double lng;
 
  /// Opens the store on Google Maps (directions, hours, phone, website).
  final String mapsUrl;
  final double distanceKm;

  /// 'bookstore' or 'library'.
  final String kind;
  bool get isLibrary => kind == 'library';

  /// "0.4 mi" in the US, "0.6 km" elsewhere.
  String distanceLabel(bool miles) => miles
      ? '${(distanceKm * 0.621371).toStringAsFixed(1)} mi'
      : '${distanceKm.toStringAsFixed(1)} km';
}

/// Why nearby stores couldn't be shown.
class LocationProblem implements Exception {
  const LocationProblem(this.message, {this.canOpenSettings = false});

  final String message;

  /// true = location is turned off for Talenook; the screen offers a
  /// button to the phone's settings.
  final bool canOpenSettings;
}

/// Finds your location and the bookstores around it (via the
/// `nearby-bookstores` Edge Function, which talks to Google Places).
class BookstoreService {
  Future<Position> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationProblem(
        'Location Services are turned off on this phone.',
        canOpenSettings: true,
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const LocationProblem(
        'Share your location to see bookstores and libraries near you.',
        canOpenSettings: true,
      );
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
      ),
    );
  }

  Future<List<Bookstore>> nearby(double lat, double lng) async {
    final response = await Supabase.instance.client.functions.invoke(
      'nearby-bookstores',
      body: {'lat': lat, 'lng': lng, 'radius': 8000},
    );
    final data = response.data as Map<String, dynamic>;
    final stores = [
      for (final s in (data['stores'] as List? ?? []))
        Bookstore(
          id: s['id'].toString(),
          name: s['name'].toString(),
          address: s['address']?.toString() ?? '',
          lat: (s['lat'] as num).toDouble(),
          lng: (s['lng'] as num).toDouble(),
          mapsUrl: s['mapsUrl']?.toString() ?? '',
          distanceKm: _km(
            lat,
            lng,
            (s['lat'] as num).toDouble(),
            (s['lng'] as num).toDouble(),
          ),
          kind: s['kind']?.toString() ?? 'bookstore',
        ),
    ]..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return stores;
  }

  /// Straight-line distance (haversine).
  static double _km(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    double rad(double d) => d * pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLng = rad(lng2 - lng1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(rad(lat1)) * cos(rad(lat2)) * sin(dLng / 2) * sin(dLng / 2);
    return 2 * r * asin(sqrt(a));
  }

  /// A link that shows whether this store has the book, for chains whose
  /// websites show in-store stock. null for other stores.
  static Uri? stockLink(Bookstore store, String query) {
    if (store.isLibrary) return libraryLink(query);
    final name = store.name.toLowerCase();
    final q = Uri.encodeComponent(query);
    if (name.contains('barnes') && name.contains('noble')) {
      return Uri.parse('https://www.barnesandnoble.com/s/$q');
    }
    if (name.contains('indigo') ||
        name.contains('chapters') ||
        name.startsWith('coles')) {
      return Uri.parse('https://www.indigo.ca/en-ca/search?q=$q');
    }
    if (name.contains('books-a-million') || name.contains('books a million')) {
      return Uri.parse('https://www.booksamillion.com/search?query=$q');
    }
    return null;
  }

  /// WorldCat: which libraries near you have this book (ISBN when we have
  /// one). Your library's own catalog is one tap away from there.
  static Uri libraryLink(String query) {
    final isbn = RegExp(r'^[0-9Xx]{10}([0-9]{3})?$').hasMatch(query);
    return Uri.https('search.worldcat.org', '/search', {
      'q': isbn ? 'bn:$query' : query,
    });
  }
}
