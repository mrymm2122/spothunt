import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/spot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/spot_provider.dart';
import '../providers/wishlist_provider.dart';
import 'spot_detail_page.dart';

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  static const Color primaryColor = Color(0xFF263746);
  static const Color accentColor = Color(0xFFE6A84C);
  static const Color backgroundColor = Color(0xFFF8F7F4);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final user = context.read<AuthProvider>().user;

      if (user != null) {
        context.read<WishlistProvider>().listenWishlist(user.uid);
      }
    });
  }

  Future<void> _removeWishlist(String spotId) async {
    final user = context.read<AuthProvider>().user;

    if (user == null) return;

    try {
      await context.read<WishlistProvider>().removeWishlist(
        userId: user.uid,
        spotId: spotId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Spot berhasil dihapus dari favorit.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menghapus spot: $e')));
    }
  }

  void _openSpotDetail(SpotModel spot) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => SpotDetailPage(spot: spot)));
  }

  Widget _buildImage(SpotModel spot) {
    if (spot.imageUrls.isEmpty) {
      return _imagePlaceholder();
    }

    return Image.network(
      spot.imageUrls.first,
      height: 190,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return _imagePlaceholder();
      },
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      height: 190,
      width: double.infinity,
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
            Icon(icon, size: 70, color: Colors.grey.shade400),
            const SizedBox(height: 16),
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
                color: Colors.black54,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWishlistCard(String spotId) {
    return FutureBuilder<SpotModel?>(
      future: context.read<SpotProvider>().getSpotById(spotId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            color: Colors.white,
            child: SizedBox(
              height: 100,
              child: Center(
                child: CircularProgressIndicator(color: accentColor),
              ),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            color: Colors.white,
            child: ListTile(
              leading: const Icon(
                Icons.location_off_outlined,
                size: 35,
                color: Colors.grey,
              ),
              title: const Text(
                'Spot tidak tersedia',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              subtitle: const Text('Data spot mungkin sudah dihapus.'),
              trailing: IconButton(
                tooltip: 'Hapus dari favorit',
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () => _removeWishlist(spotId),
              ),
            ),
          );
        }

        final spot = snapshot.data!;

        return Card(
          margin: const EdgeInsets.only(bottom: 18),
          elevation: 2,
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openSpotDetail(spot),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    _buildImage(spot),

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

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              spot.title,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus dari favorit',
                            onPressed: () => _removeWishlist(spotId),
                            icon: const Icon(
                              Icons.bookmark,
                              color: accentColor,
                              size: 25,
                            ),
                          ),
                        ],
                      ),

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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Consumer<WishlistProvider>(
          builder: (context, wishlistProvider, child) {
            if (wishlistProvider.isLoading &&
                wishlistProvider.wishlists.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: accentColor),
              );
            }

            if (wishlistProvider.errorMessage != null &&
                wishlistProvider.wishlists.isEmpty) {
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
                        wishlistProvider.errorMessage!,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            if (wishlistProvider.wishlists.isEmpty) {
              return _buildEmptyState(
                icon: Icons.bookmark_border,
                title: 'Belum Ada Spot Favorit',
                description:
                    'Spot yang kamu simpan dari halaman Peta '
                    'atau Jelajah akan muncul di sini.',
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                const Text(
                  'Spot Favorit Saya',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),

                const SizedBox(height: 7),

                const Text(
                  'Kumpulan lokasi fotografi yang kamu simpan.',
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                ),

                const SizedBox(height: 18),

                ...wishlistProvider.wishlists.map(
                  (item) => _buildWishlistCard(item.spotId),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
