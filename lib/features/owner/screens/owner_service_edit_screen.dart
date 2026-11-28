import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/photo_preview.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../services/models/salon_service.dart';
import '../../services/viewmodels/services_view_model.dart';

/// Add a new service (serviceId == 'new') or edit an existing one, including its photo.
class OwnerServiceEditScreen extends StatefulWidget {
  final String serviceId;
  const OwnerServiceEditScreen({super.key, required this.serviceId});

  @override
  State<OwnerServiceEditScreen> createState() => _OwnerServiceEditScreenState();
}

class _OwnerServiceEditScreenState extends State<OwnerServiceEditScreen> {
  static const _maxPhotoBytes = 5 * 1024 * 1024; // keep uploads small (free plan storage)
  static const _allowed = {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'};

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _duration;
  late final TextEditingController _description;
  String _category = 'Hair';
  bool _active = true;
  bool _saving = false;
  SalonService? _existing;

  Uint8List? _photoBytes;
  String? _photoExt;
  String? _photoMime;

  bool get _isNew => widget.serviceId == 'new';

  @override
  void initState() {
    super.initState();
    _existing = context.read<ServicesViewModel>().byId(widget.serviceId);
    _name = TextEditingController(text: _existing?.name ?? '');
    _price = TextEditingController(text: _existing?.price.toString() ?? '');
    _duration = TextEditingController(text: _existing?.durationMinutes.toString() ?? '');
    _description = TextEditingController(text: _existing?.description ?? '');
    _category = _existing?.category ?? 'Hair';
    _active = _existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _duration.dispose();
    _description.dispose();
    super.dispose();
  }

  void _say(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1280, imageQuality: 80);
    if (file == null) return;
    final ext = file.name.split('.').last.toLowerCase();
    final mime = _allowed[ext];
    if (mime == null) {
      _say('Please choose a JPG, PNG or WebP picture.');
      return;
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > _maxPhotoBytes) {
      _say('That picture is too large (max 5 MB).');
      return;
    }
    setState(() {
      _photoBytes = bytes;
      _photoExt = ext == 'jpeg' ? 'jpg' : ext;
      _photoMime = mime;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final service = SalonService(
      id: _existing?.id ?? '',
      name: _name.text.trim(),
      description: _description.text.trim(),
      category: _category,
      durationMinutes: int.parse(_duration.text.trim()),
      price: int.parse(_price.text.trim()),
      photoSeed: _existing?.photoSeed ?? 0,
      photoPath: _existing?.photoPath,
      included: _existing?.included ?? const [],
      isActive: _active,
    );
    final error = await context.read<ServicesViewModel>().save(
          service,
          photoBytes: _photoBytes,
          photoExtension: _photoExt,
          photoMime: _photoMime,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      _say(error);
    } else {
      context.pop();
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this service?'),
        content: const Text('Existing bookings keep their price and name. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final error = await context.read<ServicesViewModel>().remove(widget.serviceId);
    if (!mounted) return;
    if (error != null) {
      _say(error);
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final categories = ServicesViewModel.categories.where((c) => c != 'All').toList();

    String? positiveNumber(String? v) {
      final n = int.tryParse((v ?? '').trim());
      return (n == null || n <= 0) ? 'Enter a number' : null;
    }

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: Text(_isNew ? 'Add service' : 'Edit service'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  PhotoPreview(
                    bytes: _photoBytes,
                    url: _existing?.photoUrl,
                    emptyLabel: 'Upload service photo',
                    onTap: _pickPhoto,
                  ),
                  if (_photoBytes != null || _existing?.photoUrl != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: _pickPhoto, child: const Text('Change photo')),
                    ),
                  const SizedBox(height: 8),
                  AppTextField(
                    label: 'Service name',
                    hint: 'e.g. Haircut & Styling',
                    controller: _name,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
                  ),
                  const SizedBox(height: 14),
                  Text('Category', style: text.labelLarge),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    items: [for (final c in categories) DropdownMenuItem(value: c, child: Text(c))],
                    onChanged: (v) => setState(() => _category = v ?? _category),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Price (PKR)',
                          hint: '1500',
                          controller: _price,
                          keyboardType: TextInputType.number,
                          validator: positiveNumber,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTextField(
                          label: 'Duration (min)',
                          hint: '45',
                          controller: _duration,
                          keyboardType: TextInputType.number,
                          validator: positiveNumber,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Description',
                    hint: 'What does this service include?',
                    controller: _description,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.paleRose,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Active',
                                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                              Text('Customers can see and book this service.',
                                  style: text.labelSmall?.copyWith(color: AppColors.muted)),
                            ],
                          ),
                        ),
                        Switch(
                          value: _active,
                          activeThumbColor: Colors.white,
                          activeTrackColor: AppColors.rose,
                          onChanged: (v) => setState(() => _active = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          BottomActionBar(
            child: Row(
              children: [
                if (!_isNew) ...[
                  SizedBox(
                    width: 110,
                    child: AppButton(label: 'Delete', kind: AppButtonKind.danger, onPressed: _saving ? null : _delete),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(child: AppButton(label: 'Save changes', loading: _saving, onPressed: _save)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
