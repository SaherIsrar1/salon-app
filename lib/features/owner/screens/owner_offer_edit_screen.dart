import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/photo_picker.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/photo_preview.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../deals/models/offer.dart';
import '../../deals/viewmodels/offers_view_model.dart';
import '../../services/models/salon_service.dart';
import '../../services/viewmodels/services_view_model.dart';

/// Create or edit a deal. [offerId] is 'new' for a new one; [template] optionally pre-fills it
/// from a ready-made template (title, description, discount and how long it runs).
///
/// A deal is made of services the owner picks. Its normal price is the total of those services and
/// the offer price follows from the discount, so the numbers always add up. When a customer books
/// the deal, the server applies this price.
class OwnerOfferEditScreen extends StatefulWidget {
  final String offerId;
  final String? template;
  const OwnerOfferEditScreen({super.key, required this.offerId, this.template});

  @override
  State<OwnerOfferEditScreen> createState() => _OwnerOfferEditScreenState();
}

class _OwnerOfferEditScreenState extends State<OwnerOfferEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _discount;
  final Set<String> _serviceIds = {};
  DateTime? _from;
  DateTime? _until;
  bool _active = true;
  bool _saving = false;
  Offer? _existing;
  PickedPhoto? _photo;
  late String? _templateName = widget.template;

  bool get _isNew => widget.offerId == 'new';

  @override
  void initState() {
    super.initState();
    _existing = context.read<OffersViewModel>().byId(widget.offerId);
    final t = OfferTemplate.byName(widget.template);
    _title = TextEditingController(text: _existing?.title ?? t?.title ?? '');
    _description = TextEditingController(text: _existing?.description ?? t?.description ?? '');
    int? existingPct;
    if (_existing != null && _existing!.oldPrice > 0) {
      existingPct = (((_existing!.oldPrice - _existing!.price) / _existing!.oldPrice) * 100).round();
    }
    _discount = TextEditingController(text: (existingPct ?? t?.discountPercent)?.toString() ?? '');
    _serviceIds.addAll(_existing?.serviceIds ?? const []);
    _from = _existing?.validFrom;
    _until = _existing?.validUntil ?? (t == null ? null : DateTime.now().add(Duration(days: t.validDays)));
    _active = _existing?.isActive ?? true;
    _discount.addListener(() => setState(() {})); // refresh the calculated price as the owner types
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _discount.dispose();
    super.dispose();
  }

  List<SalonService> get _chosen =>
      context.read<ServicesViewModel>().all.where((s) => _serviceIds.contains(s.id)).toList();

  int get _regularPrice => _chosen.fold(0, (sum, s) => sum + s.price);

  int? get _offerPrice {
    final pct = int.tryParse(_discount.text.trim());
    if (pct == null || _serviceIds.isEmpty) return null;
    return (_regularPrice * (100 - pct) / 100).round();
  }

  void _say(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _pickDate(bool isFrom) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _from : _until) ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => isFrom ? _from = picked : _until = picked);
  }

  Future<void> _pickPhoto() async {
    try {
      final p = await pickPhoto();
      if (p != null) setState(() => _photo = p);
    } on PhotoPickException catch (e) {
      _say(e.message);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_serviceIds.isEmpty) {
      _say('Choose at least one service for this deal.');
      return;
    }
    if (_from != null && _until != null && _until!.isBefore(_from!)) {
      _say('The end date must be after the start date.');
      return;
    }
    final pct = int.parse(_discount.text.trim());
    final chosen = _chosen;
    setState(() => _saving = true);
    final offer = Offer(
      id: _existing?.id ?? '',
      title: _title.text.trim(),
      description: _description.text.trim(),
      tag: pct > 0 ? '$pct% OFF' : 'SPECIAL OFFER',
      price: _offerPrice ?? _regularPrice,
      oldPrice: _regularPrice,
      validFrom: _from,
      validUntil: _until,
      serviceNames: chosen.map((s) => s.name).toList(),
      serviceIds: chosen.map((s) => s.id).toList(),
      photoSeed: _existing?.photoSeed ?? 3,
      photoPath: _existing?.photoPath,
      isActive: _active,
    );
    final error = await context.read<OffersViewModel>().save(offer, photo: _photo);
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
        title: const Text('Delete this offer?'),
        content: const Text('Customers will no longer see it. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || _existing == null) return;
    final error = await context.read<OffersViewModel>().remove(_existing!);
    if (!mounted) return;
    if (error != null) {
      _say(error);
    } else {
      context.pop();
    }
  }

  void _applyTemplate(OfferTemplate t) {
    setState(() {
      _templateName = t.name;
      _title.text = t.title;
      _description.text = t.description;
      _discount.text = t.discountPercent.toString();
      _until = DateTime.now().add(Duration(days: t.validDays));
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final services = context.watch<ServicesViewModel>().all.where((s) => s.isActive).toList();
    final price = _offerPrice;
    String? percent(String? v) {
      final n = int.tryParse((v ?? '').trim());
      return (n == null || n < 0 || n > 90) ? 'Enter 0 to 90' : null;
    }

    Widget dateButton(String label, DateTime? value, bool isFrom) => OutlinedButton.icon(
          onPressed: () => _pickDate(isFrom),
          icon: const Icon(Icons.event_outlined, size: 18),
          label: Text(value == null ? label : '$label ${DateFormat('d MMM yyyy').format(value)}'),
        );

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: Text(_isNew ? 'New offer' : 'Edit offer'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  if (_isNew) ...[
                    Text('Start from a template', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in OfferTemplate.all)
                          ChoiceChip(
                            label: Text(t.name),
                            avatar: const Icon(Icons.auto_awesome_outlined, size: 16, color: AppColors.rose),
                            selected: _templateName == t.name,
                            showCheckmark: false,
                            onSelected: (_) => _applyTemplate(t),
                            selectedColor: AppColors.paleRose,
                            backgroundColor: AppColors.white,
                            side: const BorderSide(color: AppColors.border),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  PhotoPreview(
                    bytes: _photo?.bytes,
                    url: _existing?.photoUrl,
                    emptyLabel: 'Add a deal picture',
                    onTap: _pickPhoto,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Deal title',
                    hint: 'e.g. Bridal Glow Package',
                    controller: _title,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Description',
                    hint: 'What does the customer get?',
                    controller: _description,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  Text('Services in this deal', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('Customers who book the deal get exactly these services at the deal price.',
                      style: text.labelSmall?.copyWith(color: AppColors.muted)),
                  const SizedBox(height: 8),
                  if (services.isEmpty)
                    Text('Add services first (Services tab).',
                        style: text.bodySmall?.copyWith(color: AppColors.danger))
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in services)
                          FilterChip(
                            label: Text('${s.name} · ${formatPkr(s.price)}'),
                            selected: _serviceIds.contains(s.id),
                            showCheckmark: true,
                            selectedColor: AppColors.paleRose,
                            checkmarkColor: AppColors.deepRose,
                            backgroundColor: AppColors.white,
                            side: BorderSide(
                                color: _serviceIds.contains(s.id) ? AppColors.rose : AppColors.border),
                            onSelected: (on) => setState(() {
                              if (on) {
                                _serviceIds.add(s.id);
                              } else {
                                _serviceIds.remove(s.id);
                              }
                            }),
                          ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Discount (%)',
                    hint: '20',
                    controller: _discount,
                    keyboardType: TextInputType.number,
                    validator: percent,
                  ),
                  if (_serviceIds.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppColors.paleRose, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('Normal price ${formatPkr(_regularPrice)}',
                                  style: text.bodySmall?.copyWith(color: AppColors.muted)),
                            ),
                            Text(price == null ? 'Offer price: —' : 'Offer price ${formatPkr(price)}',
                                style: text.titleSmall?.copyWith(
                                    color: AppColors.deepRose, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text('Validity', style: text.labelLarge),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [dateButton('From', _from, true), dateButton('Until', _until, false)],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: AppColors.paleRose, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Published', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                              Text('Customers see it while it is inside its dates.',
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
                Expanded(
                  child: AppButton(
                    label: _isNew ? 'Publish offer' : 'Save changes',
                    loading: _saving,
                    onPressed: _save,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
