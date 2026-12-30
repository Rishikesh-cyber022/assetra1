import 'package:material_ui/material_ui.dart';

import '../models/asset_item.dart';
import '../models/paint_color.dart';
import '../services/asset_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/atelier_components.dart';
import '../widgets/color_swatch.dart';
import '../widgets/room_preview.dart';

/// Detailed Asset page showing images, description, location, availability,
/// owner info, and Edit / Delete controls.
class AssetDetailsScreen extends StatefulWidget {
  const AssetDetailsScreen({
    super.key,
    required this.item,
    required this.state,
    required this.repository,
    required this.onOpenPreview,
  });

  final AssetItem item;
  final HomeState state;
  final AssetRepository repository;
  final VoidCallback onOpenPreview;

  @override
  State<AssetDetailsScreen> createState() => _AssetDetailsScreenState();
}

class _AssetDetailsScreenState extends State<AssetDetailsScreen> {
  late AssetItem _item;
  int _galleryIndex = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
  }

  Color _availabilityBg(String status) => switch (status) {
        'Available' => AppColors.sageTint,
        'Low Stock' => AppColors.goldTint,
        _ => const Color(0xFFFBECE9),
      };

  Color _availabilityFg(String status) => switch (status) {
        'Available' => AppColors.forestDeep,
        'Low Stock' => AppColors.goldDeep,
        _ => AppColors.roseHeart,
      };

  Future<void> _editAsset() async {
    final updated = await showModalBottomSheet<AssetItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivoryCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EditAssetSheet(item: _item),
    );
    if (updated == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final saved = await widget.repository.updateAsset(updated);
      if (!mounted) return;
      setState(() => _item = saved);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Updated "${saved.name}"')),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteAsset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('delete-asset-confirm-dialog'),
        title: const Text('Delete Asset'),
        content: Text(
          'Remove "${_item.name}" from your Assetra catalogue? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('delete-asset-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.roseHeart,
              foregroundColor: AppColors.ivoryCard,
            ),
            child: const Text('Delete Asset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await widget.repository.deleteAsset(_item.id, state: widget.state);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Deleted "${_item.name}"')),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openInRoomPreview() {
    widget.state.selectColor(_item.toPaintColor());
    widget.state.selectRoom(_item.resolveRoom());
    widget.onOpenPreview();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paintColor = _item.toPaintColor();
    final room = _item.resolveRoom();
    final urls = _item.allImageUrls;
    final slideCount = urls.isNotEmpty ? urls.length : 3;

    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final isFav = widget.state.isFavourite(_item.id);
        return Scaffold(
          key: const Key('asset-details-screen'),
          appBar: AppBar(
            leading: IconButton(
              key: const Key('asset-details-back'),
              tooltip: 'Back',
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            titleSpacing: 4,
            title: Text(
              _item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: IconButton.filledTonal(
                  key: const Key('asset-details-fav'),
                  tooltip:
                      isFav ? 'Remove from favourites' : 'Add to favourites',
                  onPressed: () => widget.state.toggleFavourite(_item.id),
                  style: IconButton.styleFrom(
                    backgroundColor:
                        isFav ? AppColors.goldTint : AppColors.ivoryCard,
                    foregroundColor:
                        isFav ? AppColors.roseHeart : AppColors.forestDeep,
                    side: BorderSide(
                      color: isFav ? AppColors.goldBorder : AppColors.hairline,
                    ),
                  ),
                  icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            key: const Key('asset-details-scroll'),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              6,
              AppSpacing.md,
              24,
            ),
            children: [
              // Multi-image gallery / visualiser carousel
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.hero),
                  border: Border.all(color: AppColors.goldBorder, width: 1.2),
                  boxShadow: AppShadows.hero,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.hero - 1),
                  child: SizedBox(
                    height: 236,
                    child: Stack(
                      children: [
                        PageView.builder(
                          key: const Key('asset-details-gallery'),
                          itemCount: slideCount,
                          onPageChanged: (index) =>
                              setState(() => _galleryIndex = index),
                          itemBuilder: (context, index) {
                            if (urls.isNotEmpty) {
                              return Image.network(
                                urls[index],
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _GalleryVisualSlide(
                                  room: room,
                                  color: paintColor,
                                  slideIndex: index,
                                ),
                              );
                            }
                            return _GalleryVisualSlide(
                              room: room,
                              color: paintColor,
                              slideIndex: index,
                            );
                          },
                        ),
                        Positioned(
                          top: 12,
                          left: 12,
                          child: AtelierPill(
                            label: _item.availability,
                            backgroundColor:
                                _availabilityBg(_item.availability),
                            foregroundColor:
                                _availabilityFg(_item.availability),
                            borderColor: AppColors.goldBorder,
                          ),
                        ),
                        Positioned(
                          top: 12,
                          right: 12,
                          child: AtelierPill(
                            label: '\$${_item.price.toStringAsFixed(0)}',
                            backgroundColor:
                                AppColors.forestDeep.withValues(alpha: 0.88),
                            foregroundColor: AppColors.goldBright,
                            borderColor:
                                AppColors.goldBright.withValues(alpha: 0.6),
                          ),
                        ),
                        Positioned(
                          bottom: 12,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(slideCount, (i) {
                              final active = i == _galleryIndex;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                height: 7,
                                width: active ? 22 : 7,
                                decoration: BoxDecoration(
                                  color: active
                                      ? AppColors.goldBright
                                      : Colors.white.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title & Specifications Card
              AtelierCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ColorDot(
                          color: paintColor.color,
                          size: 46,
                          selected: true,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _item.name,
                                key: const Key('asset-details-name'),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: AppColors.forestDeep,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_item.family} Collection · ${room.name}',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AtelierPill(
                          label: _item.hex,
                          backgroundColor: AppColors.ivoryRecessed,
                          foregroundColor: AppColors.forestDeep,
                        ),
                        AtelierPill(
                          label: _item.finish,
                          backgroundColor: AppColors.sageTint,
                          foregroundColor: AppColors.forest,
                        ),
                        AtelierPill(
                          label: 'LRV ${_item.lrv}%',
                          backgroundColor: AppColors.goldTint,
                          foregroundColor: AppColors.goldDeep,
                          borderColor: AppColors.goldBorder,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Description Card
              const AtelierSectionHeader(title: 'Description'),
              AtelierCard(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _item.effectiveDescription,
                  key: const Key('asset-details-description'),
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              const SizedBox(height: 18),

              // Location & Availability Card
              const AtelierSectionHeader(title: 'Location & Availability'),
              AtelierCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.sageTint,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.goldBorder),
                          ),
                          child: const Icon(
                            Icons.location_on_outlined,
                            color: AppColors.forestDeep,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Location',
                                style: theme.textTheme.labelSmall,
                              ),
                              Text(
                                _item.location,
                                key: const Key('asset-details-location'),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 15,
                                  color: AppColors.forestDeep,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.sageTint,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.goldBorder),
                          ),
                          child: const Icon(
                            Icons.event_available_outlined,
                            color: AppColors.forestDeep,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Availability',
                                style: theme.textTheme.labelSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _item.availability,
                                key: const Key('asset-details-availability'),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 15,
                                  color: _availabilityFg(_item.availability),
                                ),
                              ),
                            ],
                          ),
                        ),
                        AtelierPill(
                          label: _item.availability,
                          backgroundColor: _availabilityBg(_item.availability),
                          foregroundColor: _availabilityFg(_item.availability),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Owner Information Card
              const AtelierSectionHeader(title: 'Owner Information'),
              AtelierCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.forestDeep,
                      child: Text(
                        _item.ownerName.characters.first.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.goldBright,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _item.ownerName,
                            key: const Key('asset-details-owner-name'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.forestDeep,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _item.ownerEmail,
                            key: const Key('asset-details-owner-email'),
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _item.ownerPhone,
                            key: const Key('asset-details-owner-phone'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.forest,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Preview in room CTA
              FilledButton.icon(
                key: const Key('asset-details-open-preview'),
                onPressed: _busy ? null : _openInRoomPreview,
                icon: const Icon(
                  Icons.weekend_outlined,
                  color: AppColors.goldBright,
                  size: 19,
                ),
                label: Text('Preview in ${room.name}'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
              ),
              const SizedBox(height: 12),

              // Edit & Delete buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('asset-details-edit'),
                      onPressed: _busy ? null : _editAsset,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('asset-details-delete'),
                      onPressed: _busy ? null : _deleteAsset,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Delete'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: AppColors.roseHeart,
                        foregroundColor: AppColors.ivoryCard,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GalleryVisualSlide extends StatelessWidget {
  const _GalleryVisualSlide({
    required this.room,
    required this.color,
    required this.slideIndex,
  });

  final RoomKind room;
  final PaintColor color;
  final int slideIndex;

  @override
  Widget build(BuildContext context) {
    if (slideIndex == 2) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(color.color, Colors.white, 0.08)!,
              color.color,
              Color.lerp(color.color, Colors.black, 0.06)!,
            ],
          ),
        ),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Text(
              '${color.name} · ${color.hex}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    final lighting = slideIndex == 1 ? Lighting.evening : Lighting.day;
    return CustomPaint(
      painter: RoomPainter(
        room: room,
        wallColor: color,
        lighting: lighting,
        showTrim: true,
        compact: false,
      ),
    );
  }
}

class _EditAssetSheet extends StatefulWidget {
  const _EditAssetSheet({required this.item});

  final AssetItem item;

  @override
  State<_EditAssetSheet> createState() => _EditAssetSheetState();
}

class _EditAssetSheetState extends State<_EditAssetSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _locationController;
  late final TextEditingController _priceController;
  late final TextEditingController _ownerNameController;
  late final TextEditingController _ownerEmailController;
  late final TextEditingController _ownerPhoneController;
  late String _availability;

  static const _statuses = [
    'Available',
    'Low Stock',
    'Reserved',
    'Out of Stock',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item.name);
    _descController = TextEditingController(
      text: widget.item.effectiveDescription,
    );
    _locationController = TextEditingController(text: widget.item.location);
    _priceController = TextEditingController(
      text: widget.item.price.toStringAsFixed(0),
    );
    _ownerNameController = TextEditingController(text: widget.item.ownerName);
    _ownerEmailController = TextEditingController(
      text: widget.item.ownerEmail,
    );
    _ownerPhoneController = TextEditingController(
      text: widget.item.ownerPhone,
    );
    _availability = _statuses.contains(widget.item.availability)
        ? widget.item.availability
        : 'Available';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    _ownerNameController.dispose();
    _ownerEmailController.dispose();
    _ownerPhoneController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsedPrice =
        double.tryParse(_priceController.text.trim()) ?? widget.item.price;
    Navigator.of(context).pop(
      widget.item.copyWith(
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        location: _locationController.text.trim(),
        availability: _availability,
        price: parsedPrice,
        ownerName: _ownerNameController.text.trim(),
        ownerEmail: _ownerEmailController.text.trim(),
        ownerPhone: _ownerPhoneController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          key: const Key('edit-asset-scroll'),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Edit Asset',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('edit-asset-name'),
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Asset name'),
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'Name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('edit-asset-description'),
                  controller: _descController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('edit-asset-location'),
                  controller: _locationController,
                  decoration: const InputDecoration(labelText: 'Location'),
                  validator: (v) => (v?.trim().isEmpty ?? true)
                      ? 'Location is required'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const Key('edit-asset-availability'),
                  initialValue: _availability,
                  isExpanded: true,
                  dropdownColor: AppColors.ivoryCard,
                  decoration: const InputDecoration(labelText: 'Availability'),
                  items: _statuses
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _availability = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('edit-asset-price'),
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Price (USD)'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('edit-asset-owner-name'),
                  controller: _ownerNameController,
                  decoration: const InputDecoration(labelText: 'Owner name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('edit-asset-owner-email'),
                  controller: _ownerEmailController,
                  decoration: const InputDecoration(labelText: 'Owner email'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('edit-asset-owner-phone'),
                  controller: _ownerPhoneController,
                  decoration: const InputDecoration(labelText: 'Owner phone'),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('edit-asset-save'),
                  onPressed: _save,
                  icon: const Icon(
                    Icons.check_rounded,
                    color: AppColors.goldBright,
                  ),
                  label: const Text('Save Changes'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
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
