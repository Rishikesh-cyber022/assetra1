import 'package:material_ui/material_ui.dart';

import '../models/paint_color.dart';
import '../theme/app_theme.dart';

/// Lets the user mix a custom wall colour and give it a name.
class CustomColorDialog extends StatefulWidget {
  const CustomColorDialog({super.key});

  @override
  State<CustomColorDialog> createState() => _CustomColorDialogState();
}

class _CustomColorDialogState extends State<CustomColorDialog> {
  HSVColor _hsv = HSVColor.fromColor(const Color(0xFFB9C7B5));
  final _nameController = TextEditingController();
  final _hexController = TextEditingController(text: 'B9C7B5');
  String _finish = 'Matte';
  String? _hexError;
  bool _syncingSlider = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = 'My Wall Colour';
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

  @override
  Widget build(BuildContext context) {
    final color = _hsv.toColor();
    final lrv = (color.computeLuminance() * 100).round().clamp(1, 99);
    final isLight = color.computeLuminance() > 0.45;
    final theme = Theme.of(context);

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
      actionsPadding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.sageTint,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.goldBorder),
            ),
            child: const Icon(
              Icons.tune_rounded,
              size: 18,
              color: AppColors.forestDeep,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Create a colour',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 108,
              width: double.infinity,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: AppColors.goldBorder, width: 1.4),
                boxShadow: AppShadows.card,
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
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
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      PaintColor.toHex(color),
                      style: TextStyle(
                        color: isLight ? Colors.black87 : Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _SliderRow(
              label: 'Hue',
              value: _hsv.hue,
              max: 360,
              onChanged: (v) => _updateHsv(_hsv.withHue(v)),
            ),
            _SliderRow(
              label: 'Saturation',
              value: _hsv.saturation,
              max: 1,
              onChanged: (v) => _updateHsv(_hsv.withSaturation(v)),
            ),
            _SliderRow(
              label: 'Brightness',
              value: _hsv.value,
              max: 1,
              onChanged: (v) => _updateHsv(_hsv.withValue(v)),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('custom-color-name'),
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Colour name',
                isDense: true,
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('custom-color-hex'),
              controller: _hexController,
              decoration: InputDecoration(
                labelText: 'Hex code',
                isDense: true,
                errorText: _hexError,
                prefixText: '#',
                prefixStyle: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.forestDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormString(
              value: _finish,
              items: const ['Matte', 'Eggshell', 'Satin', 'Gloss'],
              onChanged: (v) => setState(() => _finish = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _hexError != null
              ? null
              : () => Navigator.pop(
                    context,
                    PaintColor(
                      id: 'preview-custom',
                      name: _nameController.text,
                      family: 'Custom',
                      hex: PaintColor.toHex(color),
                      finish: _finish,
                      lrv: lrv,
                      isCustom: true,
                    ),
                  ),
          icon: const Icon(Icons.check_rounded, size: 18),
          label: const Text('Use colour'),
        ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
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

/// Small helper dropdown for paint finish selection.
class DropdownButtonFormString extends StatelessWidget {
  const DropdownButtonFormString({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isDense: true,
      dropdownColor: AppColors.ivoryCard,
      decoration: const InputDecoration(
        labelText: 'Finish',
      ),
      items: items
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
