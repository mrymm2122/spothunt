import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/spot_model.dart';
import '../providers/spot_provider.dart';
import 'add_spot_page.dart';
import 'explore_page.dart';
import 'wishlist_page.dart';
import 'profile_page.dart';
import 'spot_detail_page.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    MapContent(),
    ExplorePage(),
    WishlistPage(),
    ProfilePage(),
  ];

  final List<String> _titles = [
    'SpotHunt Camera',
    'Jelajahi Spot',
    'Wishlist',
    'Profil Saya',
  ];

  Future<void> _openAddSpot() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddSpotPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(
            color: Color(0xFF263746),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.notifications_none,
              color: Color(0xFF263746),
            ),
          ),
        ],
      ),
      body: _pages[_selectedIndex],
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _openAddSpot,
              backgroundColor: const Color(0xFFE6A84C),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Tambah Spot'),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFFE6A84C),
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.map_outlined),
            activeIcon: Icon(Icons.map),
            label: 'Peta',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: 'Jelajah',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_border),
            activeIcon: Icon(Icons.bookmark),
            label: 'Wishlist',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class MapContent extends StatefulWidget {
  const MapContent({super.key});

  @override
  State<MapContent> createState() => _MapContentState();
}

class _MapContentState extends State<MapContent> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  Position? _currentPosition;
  bool _isGettingLocation = false;

  static const Color primaryColor = Color(0xFF263746);
  static const Color accentColor = Color(0xFFE6A84C);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<SpotProvider>().listenPublishedSpots();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    if (_isGettingLocation) return;

    setState(() {
      _isGettingLocation = true;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('Layanan GPS belum aktif.');
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw Exception('Izin lokasi ditolak.');
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Izin lokasi ditolak permanen. '
          'Aktifkan izin lokasi melalui pengaturan perangkat atau browser.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
      });

      _mapController.move(LatLng(position.latitude, position.longitude), 15);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mendapatkan lokasi: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isGettingLocation = false;
        });
      }
    }
  }

  List<String> _getCategories(List<SpotModel> spots) {
    final categories =
        spots
            .map((spot) => spot.category.trim())
            .where((category) => category.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    return ['Semua', ...categories];
  }

  List<SpotModel> _filterSpots(List<SpotModel> spots) {
    final query = _searchQuery.trim().toLowerCase();

    final filteredSpots = spots.where((spot) {
      final matchesCategory =
          _selectedCategory == 'Semua' ||
          spot.category.trim() == _selectedCategory;

      final matchesSearch =
          query.isEmpty ||
          spot.title.toLowerCase().contains(query) ||
          spot.address.toLowerCase().contains(query) ||
          spot.category.toLowerCase().contains(query);

      return matchesCategory && matchesSearch;
    }).toList();

    if (_currentPosition != null) {
      filteredSpots.sort((a, b) => _distanceTo(a).compareTo(_distanceTo(b)));
    }

    return filteredSpots;
  }

  double _distanceTo(SpotModel spot) {
    return Geolocator.distanceBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      spot.latitude,
      spot.longitude,
    );
  }

  String _getDistanceText(SpotModel spot) {
    if (_currentPosition == null) {
      return 'Aktifkan GPS untuk melihat jarak';
    }

    final distance = _distanceTo(spot);

    if (distance < 1000) {
      return '${distance.round()} m dari lokasi kamu';
    }

    return '${(distance / 1000).toStringAsFixed(1)} km dari lokasi kamu';
  }

  Widget _buildImagePlaceholder({double height = 180, double? width}) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      color: Colors.grey.shade200,
      child: const Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: Colors.grey,
          size: 45,
        ),
      ),
    );
  }

  void _showSpotInfo(SpotModel spot) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Foto spot.
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(22),
                    ),
                    child: spot.imageUrls.isNotEmpty
                        ? Image.network(
                            spot.imageUrls.first,
                            width: double.infinity,
                            height: 200,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _buildImagePlaceholder(height: 200);
                            },
                          )
                        : _buildImagePlaceholder(height: 200),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Kategori.
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFE9C7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            spot.category,
                            style: const TextStyle(
                              color: Color(0xFF9B681E),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Nama spot.
                        Text(
                          spot.title,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Alamat.
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: accentColor,
                              size: 20,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                spot.address,
                                style: const TextStyle(
                                  color: Colors.blueGrey,
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // Tombol detail.
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(sheetContext);

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SpotDetailPage(spot: spot),
                                ),
                              );
                            },
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Lihat Detail Spot'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _moveToSpot(SpotModel spot) {
    _mapController.move(LatLng(spot.latitude, spot.longitude), 15);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SpotProvider>(
      builder: (context, spotProvider, child) {
        final categories = _getCategories(spotProvider.publishedSpots);

        final spots = _filterSpots(spotProvider.publishedSpots);

        final initialCenter = spots.isNotEmpty
            ? LatLng(spots.first.latitude, spots.first.longitude)
            : const LatLng(-6.200000, 106.816666);

        final markers = <Marker>[
          ...spots.map(
            (spot) => Marker(
              point: LatLng(spot.latitude, spot.longitude),
              width: 45,
              height: 55,
              child: GestureDetector(
                onTap: () {
                  _showSpotInfo(spot);
                },
                child: const Icon(
                  Icons.location_on,
                  size: 45,
                  color: accentColor,
                ),
              ),
            ),
          ),

          if (_currentPosition != null)
            Marker(
              point: LatLng(
                _currentPosition!.latitude,
                _currentPosition!.longitude,
              ),
              width: 35,
              height: 35,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ),
            ),
        ];

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Temukan Spot Foto Menarik',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Temukan dan simpan lokasi terbaik untuk hunting fotomu.',
                style: TextStyle(color: Colors.black54, fontSize: 14),
              ),

              const SizedBox(height: 22),

              // Pencarian.
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Cari lokasi atau nama spot...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();

                            setState(() {
                              _searchQuery = '';
                            });
                          },
                          icon: const Icon(Icons.close),
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Filter kategori.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: categories.map((category) {
                    final isSelected = _selectedCategory == category;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (!selected) return;

                          setState(() {
                            _selectedCategory = category;
                          });
                        },
                        selectedColor: accentColor,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide(
                          color: isSelected ? accentColor : Colors.black12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 22),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Peta Lokasi',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  Text(
                    '${spots.length} spot',
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Peta.
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 350,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: initialCenter,
                          initialZoom: 5,
                          minZoom: 3,
                          maxZoom: 18,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.spothunt',
                          ),
                          MarkerLayer(markers: markers),
                        ],
                      ),

                      if (spotProvider.isLoading)
                        const Positioned(
                          top: 12,
                          right: 12,
                          child: CircularProgressIndicator(),
                        ),

                      if (spotProvider.errorMessage != null)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            color: Colors.white,
                            child: Text(
                              'Gagal memuat spot: ${spotProvider.errorMessage}',
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),

                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: FloatingActionButton.small(
                          heroTag: 'currentLocationButton',
                          onPressed: _isGettingLocation
                              ? null
                              : _getCurrentLocation,
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.blue,
                          tooltip: 'Lokasi saya',
                          child: _isGettingLocation
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.my_location),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'Daftar Spot Terdekat',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),

              const SizedBox(height: 12),

              if (spotProvider.isLoading && spots.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (spotProvider.errorMessage != null && spots.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Tidak dapat memuat data spot.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                )
              else if (spots.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada spot yang tersedia.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
                )
              else
                ...spots.map(
                  (spot) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    color: Colors.white,
                    child: ListTile(
                      leading: const Icon(
                        Icons.location_on,
                        color: accentColor,
                        size: 30,
                      ),
                      title: Text(
                        spot.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            spot.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _getDistanceText(spot),
                            style: const TextStyle(
                              color: accentColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        _moveToSpot(spot);
                        _showSpotInfo(spot);
                      },
                    ),
                  ),
                ),

              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }
}
