import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/spot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/spot_provider.dart';
import '../services/storage_service.dart';

class AddSpotPage extends StatefulWidget {
  const AddSpotPage({super.key});

  @override
  State<AddSpotPage> createState() => _AddSpotPageState();
}

class _AddSpotPageState extends State<AddSpotPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  final _isoController = TextEditingController();
  final _shutterController = TextEditingController();
  final _apertureController = TextEditingController();
  final _bestTimeController = TextEditingController();

  static const List<String> _categories = [
    'Alam',
    'Pantai',
    'Arsitektur',
    'Perkotaan',
    'Bangunan Bersejarah',
    'Lainnya',
  ];

  String? _selectedCategory;

  final ImagePicker _picker = ImagePicker();
  final StorageService _storageService = StorageService();

  final List<XFile> _selectedImages = [];
  final List<Uint8List> _imageBytes = [];

  bool _isLoading = false;

  Future<void> _pickImages() async {
    try {
      final images = await _picker.pickMultiImage(imageQuality: 80);

      if (images.isEmpty) return;

      final newImageBytes = <Uint8List>[];

      for (final image in images) {
        final bytes = await image.readAsBytes();
        newImageBytes.add(bytes);
      }

      if (!mounted) return;

      setState(() {
        _selectedImages.addAll(images);
        _imageBytes.addAll(newImageBytes);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memilih gambar: $e')));
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
      _imageBytes.removeAt(index);
    });
  }

  Future<void> _saveSpot() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan pilih kategori spot.')),
      );
      return;
    }

    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal satu foto lokasi.')),
      );
      return;
    }

    final latitude = double.tryParse(
      _latitudeController.text.trim().replaceAll(',', '.'),
    );

    final longitude = double.tryParse(
      _longitudeController.text.trim().replaceAll(',', '.'),
    );

    if (latitude == null || latitude < -90 || latitude > 90) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Latitude harus berupa angka antara -90 dan 90.'),
        ),
      );
      return;
    }

    if (longitude == null || longitude < -180 || longitude > 180) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Longitude harus berupa angka antara -180 dan 180.'),
        ),
      );
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final spotProvider = context.read<SpotProvider>();
    final user = authProvider.user;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final spotId = DateTime.now().millisecondsSinceEpoch.toString();

    try {
      final imageUrls = await _storageService.uploadMultipleImages(
        imageFiles: _selectedImages,
        spotId: spotId,
      );

      final spot = SpotModel(
        id: spotId,
        userId: user.uid,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory!,
        address: _addressController.text.trim(),
        latitude: latitude,
        longitude: longitude,
        imageUrls: imageUrls,
        iso: _isoController.text.trim().isEmpty
            ? null
            : _isoController.text.trim(),
        shutterSpeed: _shutterController.text.trim().isEmpty
            ? null
            : _shutterController.text.trim(),
        aperture: _apertureController.text.trim().isEmpty
            ? null
            : _apertureController.text.trim(),
        bestTime: _bestTimeController.text.trim().isEmpty
            ? null
            : _bestTimeController.text.trim(),
        status: 'pending',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await spotProvider.addSpot(spot);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Spot berhasil dikirim untuk ditinjau.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan spot: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildField(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return '$label wajib diisi';
                }
                return null;
              }
            : null,
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _isoController.dispose();
    _shutterController.dispose();
    _apertureController.dispose();
    _bestTimeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Spot Foto')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Informasi Lokasi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              _buildField('Nama Spot', _titleController),
              _buildField('Deskripsi', _descriptionController, maxLines: 3),

              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  hint: const Text('Pilih kategori spot'),
                  items: _categories.map((category) {
                    return DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCategory = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Kategori wajib dipilih';
                    }
                    return null;
                  },
                ),
              ),

              _buildField('Alamat', _addressController),
              _buildField(
                'Latitude',
                _latitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
              _buildField(
                'Longitude',
                _longitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),

              const Divider(height: 32),

              const Text(
                'Parameter Kamera',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              _buildField('ISO', _isoController, required: false),
              _buildField('Shutter Speed', _shutterController, required: false),
              _buildField('Aperture', _apertureController, required: false),
              _buildField(
                'Waktu Terbaik untuk Foto',
                _bestTimeController,
                required: false,
              ),

              const Divider(height: 32),

              const Text(
                'Dokumentasi Foto',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: _isLoading ? null : _pickImages,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Pilih Foto dari Galeri'),
              ),

              const SizedBox(height: 12),

              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(_selectedImages.length, (index) {
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          _imageBytes[index],
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: IconButton(
                          onPressed: _isLoading
                              ? null
                              : () => _removeImage(index),
                          icon: const Icon(Icons.cancel, color: Colors.red),
                        ),
                      ),
                    ],
                  );
                }),
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveSpot,
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Simpan Spot'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
