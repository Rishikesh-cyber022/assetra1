import 'package:material_ui/material_ui.dart';

import '../models/paint_color.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';

/// Full-page custom colour mixer and room assignment studio for the Add tab.
class AddColorScreen extends StatefulWidget {
  const AddColorScreen({
    super.key,
    required this.state,
    required this.onOpenPreview,
    this.onOpenAssetForm,
  });

  final HomeState state;
  final VoidCallback onOpenPreview;
  final VoidCallback? onOpenAssetForm;

  @override
  State<AddColorScreen> createState() => _AddColorScreenState();
}

class _AddColorScreenState extends State<AddColorScreen> {
  HSVColor _hsv = HSVColor.fromColor(AppColors.forest);
  final _nameController = TextEditingController(text: 'Atelier Botanical');
  final _hexController = TextEditingController(text: '1F4534');
  String _finish = 'Matte';
  String? _hexError;
  bool _syncingSlider = false;
  RoomKind? _assignRoom;

  @override
  void initState() {
    super.initState();
    _hexController.addListener(_syncFromHex);
  }

  void _syncFromHex() {
    if (_syncingSlider) return;
    final text = _hexController.text.trim().replaceAll('#', '');
    final ok = RegExp(r'^([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$').hasMatch(text);
    if (ok) {
      setState(() {
        _hexError = null;
        _hsv = HSVColor.fromColor(PaintColor.colorFromHex(text));
      });
    } else {
      setState(() => _hexError = 'Enter a 3- or 6-digit hex code');
    }
  }

  void _updateHsv(HSVColor value) {
    _syncingSlider = true;
    final hexWithoutHash = PaintColor.toHex(value.toColor()).substring(1);
    setState(() {
      _hsv = value;
      _hexError = null;
      _hexController.value = TextEditingValue(
        text: hexWithoutHash,
        selection: TextSelection.collapsed(offset: hexWithoutHash.length),
      );
    });
    _syncingSlider = false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _hexController.dispose();
    super.dispose();
  }

  void _saveAndPreview() {
    if (_hexError != null) return;
    final color = widget.state.addCustomColor(
      name: _nameController.text,
      hex: PaintColor.toHex(_hsv.toColor()),
      finish: _finish,
    );
    if (_assignRoom != null) {
      widget.state.assignColorToRoom(_assignRoom!, color);
    }
    widget.onOpenPreview();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _hsv.toColor();
    final lrv = (color.computeLuminance() * 100).round().clamp(1, 99);
    final isLight = color.computeLuminance() > 0.45;

    return Scaffold(
      key: const Key('add-color-screen'),
      appBar: AppBar(
        leadingWidth: 52,
        leading: const Padding(
          padding: EdgeInsets.only(left: AppSpacing.md),
          child: Center(child: AssetraLogo(size: 32)),
        ),
        titleSpacing: 10,
        title: const Text('Mix a Shade'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 6, AppSpacing.md, 24),
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 138,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadii.hero),
              border: Border.all(color: AppColors.goldBorder, width: 1.5),
              boxShadow: AppShadows.hero,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (isLight ? Colors.black : Colors.white)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          _finish,
                          style: TextStyle(
                            color: isLight ? Colors.black87 : Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (isLight ? Colors.black : Colors.white)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          'LRV $lrv%',
                          style: TextStyle(
                            color: isLight ? Colors.black87 : Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    PaintColor.toHex(color),
                    style: TextStyle(
                      color: isLight ? Colors.black87 : Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          AtelierCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AtelierSectionHeader(title: 'Colour Studio'),
                _MixerSlider(
                  label: 'Hue',
                  value: _hsv.hue,
                  max: 360,
                  onChanged: (v) => _updateHsv(_hsv.withHue(v)),
                ),
                _MixerSlider(
                  label: 'Saturation',
                  value: _hsv.saturation,
                  max: 1,
                  onChanged: (v) => _updateHsv(_hsv.withSaturation(v)),
                ),
                _MixerSlider(
                  label: 'Brightness',
                  value: _hsv.value,
                  max: 1,
                  onChanged: (v) => _updateHsv(_hsv.withValue(v)),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('add-color-name'),
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Colour name',
                    prefixIcon: Icon(Icons.edit_outlined),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('add-color-hex'),
                  controller: _hexController,
                  decoration: InputDecoration(
                    labelText: 'Hex code',
                    errorText: _hexError,
                    prefixText: '#',
                    prefixStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.forestDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _finish,
                  isDense: true,
                  isExpanded: true,
                  dropdownColor: AppColors.ivoryCard,
                  decoration: const InputDecoration(
                    labelText: 'Finish',
                    prefixIcon: Icon(Icons.layers_outlined),
                  ),
                  items: const ['Matte', 'Eggshell', 'Satin', 'Gloss']
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(item),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _finish = v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const AtelierSectionHeader(
            title: 'Assign to a room (optional)',
            subtitle: 'Immediately apply this shade to a room or just preview it',
          ),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kRooms.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  final selected = _assignRoom == null;
                  return ChoiceChip(
                    label: Text(
                      'Preview only',
                      style: TextStyle(
                        color: selected
                            ? AppColors.ivoryCard
                            : AppColors.forestDeep,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: AppColors.forest,
                    backgroundColor: AppColors.ivoryCard,
                    onSelected: (_) => setState(() => _assignRoom = null),
                  );
                }
                final room = kRooms[index - 1];
                final selected = _assignRoom?.id == room.id;
                return ChoiceChip(
                  avatar: Icon(
                    room.icon,
                    size: 16,
                    color: selected ? AppColors.goldBright : AppColors.forest,
                  ),
                  label: Text(
                    room.name,
                    style: TextStyle(
                      color: selected
                          ? AppColors.ivoryCard
                          : AppColors.forestDeep,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: AppColors.forest,
                  backgroundColor: AppColors.ivoryCard,
                  onSelected: (_) => setState(() => _assignRoom = room),
                );
              },
            ),
          ),
          const SizedBox(height: 22),

          FilledButton.icon(
            key: const Key('add-color-submit'),
            onPressed: _hexError != null ? null : _saveAndPreview,
            icon: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.goldBright,
            ),
            label: Text(
              _assignRoom == null
                  ? 'Save & Preview Shade'
                  : 'Save to ${_assignRoom!.name} & Preview',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.input),
                side: const BorderSide(color: AppColors.goldBorder),
              ),
            ),
          ),
          if (widget.onOpenAssetForm != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('add-open-asset-form'),
              onPressed: widget.onOpenAssetForm,
              icon: const Icon(Icons.cloud_upload_outlined, size: 18),
              label: const Text('Create Full Asset Listing'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MixerSlider extends StatelessWidget {
  const _MixerSlider({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(0, max),
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
