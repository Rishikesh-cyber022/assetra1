import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/paint_catalog.dart';
import '../models/asset_item.dart';
import '../models/paint_color.dart';
import '../services/asset_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';

typedef AssetImagePickerCallback = Future<List<XFile>> Function();

/// Unified Add / Edit Asset form supporting multi-image upload and Firestore persistence.
class AssetFormScreen extends StatefulWidget {
  const AssetFormScreen({
    super.key,
    required this.state,
    required this.repository,
    this.initialItem,
    this.imagePicker,
  });

  final HomeState state;
  final AssetRepository repository;
  final AssetItem? initialItem;
  final AssetImagePickerCallback? imagePicker;

  @override
  State<AssetFormScreen> createState() => _AssetFormScreenState();
}

class _AssetFormScreenState extends State<AssetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;
  late final TextEditingController _priceController;
  late final TextEditingController _hexController;
  final _imageUrlController = TextEditingController();

  late String _category;
  late String _roomId;
  late String _availability;
  late String _finish;

  final List<String> _existingUrls = [];
  final List<XFile> _pickedFiles = [];

  bool _saving = false;
  String? _errorMessage;

  bool get _isEditing => widget.initialItem != null;

  static const _categories = [
    'Neutrals',
    'Warm',
    'Cool',
    'Earthy',
    'Bold',
    'Custom',
  ];

  static const _statuses = [
    'Available',
    'Low Stock',
    'Reserved',
    'Out of Stock',
  ];

  static const _finishes = ['Matte', 'Eggshell', 'Satin', 'Gloss'];

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _nameController = TextEditingController(text: item?.name ?? '');
    _descriptionController = TextEditingController(
      text: item?.effectiveDescription ?? '',
    );
    _locationController = TextEditingController(
      text: item?.location ?? 'Indiranagar Studio · Bengaluru',
    );
    _priceController = TextEditingController(
      text: (item?.price ?? 54).toStringAsFixed(0),
    );
    _hexController = TextEditingController(
      text: (item?.hex ?? '#1F4534').replaceAll('#', ''),
    );

    _category = item != null && _categories.contains(item.family)
        ? item.family
        : kColorFamilies[1];
    _roomId = item?.roomId ?? kRooms.first.id;
    _availability = item != null && _statuses.contains(item.availability)
        ? item.availability
        : _statuses.first;
    _finish = item != null && _finishes.contains(item.finish)
        ? item.finish
        : _finishes.first;

    if (item != null) {
      _existingUrls.addAll(item.allImageUrls);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    _hexController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final picked = widget.imagePicker != null
          ? await widget.imagePicker!()
          : await ImagePicker().pickMultiImage(imageQuality: 85);
      if (picked.isEmpty || !mounted) return;
      setState(() {
        _pickedFiles.addAll(picked);
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'Unable to open gallery picker on this device. You can add an image URL instead.',
      );
    }
  }

  void _addImageUrl() {
    final url = _imageUrlController.text.trim();
    if (url.isEmpty) return;
    setState(() {
      if (!_existingUrls.contains(url)) {
        _existingUrls.add(url);
      }
      _imageUrlController.clear();
    });
  }

  String _normalizedHex() {
    final raw = _hexController.text.trim().replaceAll('#', '');
    final valid = RegExp(r'^([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$').hasMatch(raw);
    if (!valid) return '#1F4534';
    return PaintColor.toHex(PaintColor.colorFromHex(raw));
  }

  Future<void> _saveAsset() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    final assetId = widget.initialItem?.id ??
        'asset-${DateTime.now().microsecondsSinceEpoch}';

    try {
      final uploadedUrls = <String>[..._existingUrls];
      for (final file in _pickedFiles) {
        final url = await widget.repository.uploadAssetImage(
          file,
          assetId: assetId,
        );
        if (url.trim().isNotEmpty && !uploadedUrls.contains(url)) {
          uploadedUrls.add(url);
        }
      }

      final cleanHex = _normalizedHex();
      final lrv = (PaintColor.colorFromHex(cleanHex).computeLuminance() * 100)
          .round()
          .clamp(1, 99);
      final parsedPrice =
          double.tryParse(_priceController.text.trim()) ?? 54.0;

      final ownerName = widget.initialItem?.ownerName ??
          widget.state.userName ??
          'Assetra Studio';
      final ownerEmail = widget.initialItem?.ownerEmail ??
          widget.state.userEmail ??
          'studio@assetra.app';
      final ownerPhone = widget.initialItem?.ownerPhone ??
          widget.state.userPhone ??
          '+91 98765 00100';

      final asset = AssetItem(
        id: assetId,
        name: _nameController.text.trim(),
        family: _category,
        hex: cleanHex,
        finish: _finish,
        lrv: lrv,
        price: parsedPrice,
        roomId: _roomId,
        imageUrl: uploadedUrls.isNotEmpty ? uploadedUrls.first : null,
        galleryImages: uploadedUrls,
        description: _descriptionController.text.trim(),
        location: _locationController.text.trim(),
        availability: _availability,
        ownerName: ownerName,
        ownerEmail: ownerEmail,
        ownerPhone: ownerPhone,
        isFeatured: widget.initialItem?.isFeatured ?? true,
        isCustom: widget.initialItem?.isCustom ?? true,
      );

      final saved = _isEditing
          ? await widget.repository.updateAsset(asset)
          : await widget.repository.createAsset(asset);

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(saved);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Updated "${saved.name}" in Firebase'
                  : 'Saved "${saved.name}" to Firebase',
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not save asset right now. Please try again.';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalImages = _existingUrls.length + _pickedFiles.length;

    return Scaffold(
      key: const Key('asset-form-screen'),
      appBar: AppBar(
        leading: IconButton(
          key: const Key('asset-form-back'),
          tooltip: 'Back',
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        titleSpacing: 4,
        title: Row(
          children: [
            const AssetraLogo(size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _isEditing ? 'Edit Asset' : 'Add Asset',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          key: const Key('asset-form-scroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            8,
            AppSpacing.md,
            24,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  Container(
                    key: const Key('asset-form-error'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBECE9),
                      borderRadius: BorderRadius.circular(AppRadii.input),
                      border: Border.all(
                        color: AppColors.roseHeart.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.roseHeart,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Images Upload Card
                AtelierSectionHeader(
                  title: 'Asset Images',
                  trailing: AtelierPill(
                    label: '$totalImages selected',
                    backgroundColor: AppColors.sageTint,
                    foregroundColor: AppColors.forestDeep,
                  ),
                ),
                AtelierCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (totalImages > 0) ...[
                        SizedBox(
                          height: 92,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              for (var i = 0; i < _existingUrls.length; i++)
                                _ImageThumb(
                                  key: Key('asset-form-url-thumb-$i'),
                                  onRemove: () =>
                                      setState(() => _existingUrls.removeAt(i)),
                                  child: Image.network(
                                    _existingUrls[i],
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Center(
                                      child: Icon(
                                        Icons.image_outlined,
                                        color: AppColors.forest,
                                      ),
                                    ),
                                  ),
                                ),
                              for (var i = 0; i < _pickedFiles.length; i++)
                                _ImageThumb(
                                  key: Key('asset-form-file-thumb-$i'),
                                  onRemove: () =>
                                      setState(() => _pickedFiles.removeAt(i)),
                                  child: FutureBuilder<Uint8List>(
                                    future: _pickedFiles[i].readAsBytes(),
                                    builder: (context, snap) {
                                      if (!snap.hasData) {
                                        return const Center(
                                          child: SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        );
                                      }
                                      return Image.memory(
                                        snap.data!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const Center(
                                          child: Icon(
                                            Icons.image_outlined,
                                            color: AppColors.forest,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      OutlinedButton.icon(
                        key: const Key('asset-form-pick-images'),
                        onPressed: _saving ? null : _pickImages,
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 19,
                        ),
                        label: const Text('Upload Images from Gallery'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const Key('asset-form-url-input'),
                              controller: _imageUrlController,
                              enabled: !_saving,
                              decoration: const InputDecoration(
                                labelText: 'Or paste image URL',
                                hintText: 'https://...',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonal(
                            key: const Key('asset-form-add-url'),
                            onPressed: _saving ? null : _addImageUrl,
                            child: const Text('Add'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Core Asset Details Card
                const AtelierSectionHeader(title: 'Asset Information'),
                AtelierCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        key: const Key('asset-form-name'),
                        controller: _nameController,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Asset name',
                          hintText: 'Botanical Forest Matte',
                          prefixIcon: Icon(Icons.label_outline_rounded),
                        ),
                        validator: (value) {
                          if ((value?.trim() ?? '').length < 2) {
                            return 'Enter an asset name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        key: const Key('asset-form-category'),
                        initialValue: _category,
                        isExpanded: true,
                        dropdownColor: AppColors.ivoryCard,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: _categories
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: _saving
                            ? null
                            : (v) {
                                if (v != null) setState(() => _category = v);
                              },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('asset-form-description'),
                        controller: _descriptionController,
                        enabled: !_saving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText:
                              'Describe the shade, finish mood and best room match...',
                          prefixIcon: Icon(Icons.description_outlined),
                        ),
                        validator: (value) {
                          if ((value?.trim() ?? '').length < 5) {
                            return 'Enter a description (at least 5 characters)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('asset-form-location'),
                        controller: _locationController,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                          labelText: 'Location',
                          hintText: 'Indiranagar Studio · Bengaluru',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        validator: (value) {
                          if ((value?.trim() ?? '').isEmpty) {
                            return 'Location is required';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Specifications Card
                const AtelierSectionHeader(title: 'Studio Specifications'),
                AtelierCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        key: const Key('asset-form-room'),
                        initialValue: _roomId,
                        isExpanded: true,
                        dropdownColor: AppColors.ivoryCard,
                        decoration: const InputDecoration(
                          labelText: 'Paired Room',
                          prefixIcon: Icon(Icons.weekend_outlined),
                        ),
                        items: kRooms
                            .map(
                              (r) => DropdownMenuItem(
                                value: r.id,
                                child: Text(r.name),
                              ),
                            )
                            .toList(),
                        onChanged: _saving
                            ? null
                            : (v) {
                                if (v != null) setState(() => _roomId = v);
                              },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        key: const Key('asset-form-availability'),
                        initialValue: _availability,
                        isExpanded: true,
                        dropdownColor: AppColors.ivoryCard,
                        decoration: const InputDecoration(
                          labelText: 'Availability',
                          prefixIcon: Icon(Icons.event_available_outlined),
                        ),
                        items: _statuses
                            .map(
                              (s) => DropdownMenuItem(value: s, child: Text(s)),
                            )
                            .toList(),
                        onChanged: _saving
                            ? null
                            : (v) {
                                if (v != null) {
                                  setState(() => _availability = v);
                                }
                              },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        key: const Key('asset-form-finish'),
                        initialValue: _finish,
                        isExpanded: true,
                        dropdownColor: AppColors.ivoryCard,
                        decoration: const InputDecoration(
                          labelText: 'Finish',
                          prefixIcon: Icon(Icons.layers_outlined),
                        ),
                        items: _finishes
                            .map(
                              (f) => DropdownMenuItem(value: f, child: Text(f)),
                            )
                            .toList(),
                        onChanged: _saving
                            ? null
                            : (v) {
                                if (v != null) setState(() => _finish = v);
                              },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: const Key('asset-form-hex'),
                              controller: _hexController,
                              enabled: !_saving,
                              decoration: const InputDecoration(
                                labelText: 'Hex',
                                prefixText: '#',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              key: const Key('asset-form-price'),
                              controller: _priceController,
                              enabled: !_saving,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Price (USD)',
                                prefixText: '\$',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                FilledButton.icon(
                  key: const Key('asset-form-submit'),
                  onPressed: _saving ? null : _saveAsset,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.goldBright,
                          ),
                        )
                      : const Icon(
                          Icons.cloud_upload_outlined,
                          color: AppColors.goldBright,
                          size: 19,
                        ),
                  label: Text(
                    _saving
                        ? 'Saving to Firebase...'
                        : (_isEditing
                            ? 'Save Asset Changes'
                            : 'Save Asset to Firebase'),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.input),
                      side: const BorderSide(color: AppColors.goldBorder),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageThumb extends StatelessWidget {
  const _ImageThumb({
    super.key,
    required this.child,
    required this.onRemove,
  });

  final Widget child;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Stack(
        children: [
          Container(
            width: 92,
            height: 92,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.ivoryRecessed,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.goldBorder),
            ),
            child: child,
          ),
          Positioned(
            top: 4,
            right: 4,
            child: InkWell(
              onTap: onRemove,
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: AppColors.forestDeep,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: AppColors.ivoryCard,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
