import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';

/// Searchable customer list built from the appointments we know about.
class OwnerCustomersScreen extends StatefulWidget {
  const OwnerCustomersScreen({super.key});

  @override
  State<OwnerCustomersScreen> createState() => _OwnerCustomersScreenState();
}

class _OwnerCustomersScreenState extends State<OwnerCustomersScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final all = context.watch<AppointmentsViewModel>().all;

    // Group appointments by customer name.
    final byCustomer = <String, List<Appointment>>{};
    for (final a in all) {
      byCustomer.putIfAbsent(a.customerName, () => []).add(a);
    }
    final names = byCustomer.keys
        .where((n) => n.toLowerCase().contains(_query.toLowerCase()))
        .toList()
      ..sort();

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Customers'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search customers',
                prefixIcon: Icon(Icons.search, color: AppColors.muted),
              ),
            ),
          ),
          Expanded(
            child: names.isEmpty
                ? Center(
                    child: Text('No customers found',
                        style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: names.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final name = names[i];
                      final list = byCustomer[name]!;
                      final last = (List.of(list)..sort((x, y) => y.date.compareTo(x.date))).first;
                      return AppCard(
                        radius: 16,
                        child: Row(
                          children: [
                            InitialsAvatar(name: name),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                  Text(last.customerPhone,
                                      style: text.bodySmall?.copyWith(color: AppColors.muted)),
                                  Text(
                                    '${list.length} booking${list.length == 1 ? '' : 's'} · last ${formatShortDate(last.date)}',
                                    style: text.labelSmall?.copyWith(color: AppColors.deepRose),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
