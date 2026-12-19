import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/spot_model.dart';
import '../providers/spot_provider.dart';
import 'spot_detail_page.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  static const Color primaryColor = Color(0xFF263746);
  static const Color accentColor = Color(0xFFE6A84C);
  static const Color backgroundColor = Color(0xFFF8F7F4);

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

  List<SpotModel> _filterSpots(List<SpotModel> spots) {
    final query = _searchQuery.toLowerCase().trim();

    if (query.isEmpty) {
      return spots;
    }

    return spots.where((spot) {
      return spot.title.toLowerCase().contains(query) ||
          spot.category.toLowerCase().contains(query) ||
          spot.address.toLowerCase().contains(query);
    }).toList();
  }

  void _showSpotDetails(SpotModel spot) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => SpotDetailPage(spot: spot)),
    );
  }

  Widget _imagePlaceholder({
    double width = double.infinity,
    double height = 190,
  }) {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.shade200,
      child: const Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          size: 45,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildSpotCard(SpotModel spot) {
    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      elevation: 2,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: () => _showSpotDetails(spot),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Foto spot.
            Stack(
              children: [
                if (spot.imageUrls.isNotEmpty)
                  Image.network(
                    spot.imageUrls.first,
                    width: double.infinity,
                    height: 195,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return _imagePlaceholder(height: 195);
                    },
                  )
                else
                  _imagePlaceholder(height: 195),

                // Label kategori.
                Positioned(
                  left: 14,
                  top: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      spot.category,
                      style: const TextStyle(
                        color: primaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                // Indikator jumlah foto.
                if (spot.imageUrls.length > 1)
                  Positioned(
                    right: 14,
                    bottom: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.photo_library_outlined,
                            color: Colors.white,
                            size: 15,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${spot.imageUrls.length} foto',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            // Informasi spot.
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spot.title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),

                  const SizedBox(height: 9),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: accentColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          spot.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.blueGrey,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  const Divider(height: 1),

                  const SizedBox(height: 12),

                  const Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'Lihat Detail',
                        style: TextStyle(
                          color: accentColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(width: 5),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: accentColor,
                        size: 18,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 65, color: Colors.grey.shade400),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Consumer<SpotProvider>(
          builder: (context, spotProvider, child) {
            final allSpots = spotProvider.publishedSpots;
            final spots = _filterSpots(allSpots);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Pencarian.
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau lokasi spot...',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                      prefixIcon: const Icon(Icons.search, color: primaryColor),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _searchController.clear();

                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 15),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Judul dan jumlah spot.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Temukan Spot Foto',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE9C7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${spots.length} spot',
                          style: const TextStyle(
                            color: Color(0xFF9B681E),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 7),

                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Jelajahi berbagai lokasi menarik untuk hunting foto.',
                    style: TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ),

                const SizedBox(height: 18),

                // Daftar spot.
                Expanded(
                  child: Builder(
                    builder: (context) {
                      if (spotProvider.isLoading && allSpots.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (spotProvider.errorMessage != null &&
                          allSpots.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  size: 45,
                                  color: Colors.red,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  spotProvider.errorMessage!,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: () {
                                    context
                                        .read<SpotProvider>()
                                        .listenPublishedSpots();
                                  },
                                  child: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      if (allSpots.isEmpty) {
                        return _buildEmptyState(
                          icon: Icons.photo_library_outlined,
                          title: 'Belum Ada Spot',
                          description:
                              'Spot fotografi yang sudah dipublikasikan '
                              'akan muncul di sini.',
                        );
                      }

                      if (spots.isEmpty) {
                        return _buildEmptyState(
                          icon: Icons.search_off,
                          title: 'Spot Tidak Ditemukan',
                          description:
                              'Coba gunakan kata kunci lain untuk '
                              'menemukan spot fotografi.',
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: () async {
                          context.read<SpotProvider>().listenPublishedSpots();
                        },
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          itemCount: spots.length,
                          itemBuilder: (context, index) {
                            return _buildSpotCard(spots[index]);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
