// العملاء — إضافة عميل + سجلهم + حالة فارغة بأيقونة وCTA (موكأب f5).
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';
import 'customer_detail.dart';

class CustomersScreen extends StatefulWidget {
  final AppStore store;
  const CustomersScreen({super.key, required this.store});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _loc = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _loc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('إضافة عميل'),
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'اسم العميل'),
        ),
        TextField(
          controller: _phone,
          decoration: const InputDecoration(labelText: 'الهاتف'),
          keyboardType: TextInputType.phone,
        ),
        TextField(
          controller: _loc,
          decoration: const InputDecoration(labelText: 'الموقع'),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _name.text.isEmpty
              ? null
              : () {
                  setState(() {
                    widget.store.addCustomer(
                      _name.text,
                      _phone.text,
                      _loc.text,
                    );
                    _name.clear();
                    _phone.clear();
                    _loc.clear();
                  });
                },
          child: const Text(
            'حفظ العميل',
            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800),
          ),
        ),
        sectionTitle('سجل العملاء'),
        if (widget.store.customers.isEmpty)
          EmptyState(
            icon: HugeIcons.strokeRoundedUserGroup,
            message: 'لا يوجد عملاء بعد — أضف أول عميل من النموذج بالأعلى.',
          )
        else
          ...widget.store.customers.map((c) {
            final due = widget.store.totalRemainingFor(c.id);
            final phoneText = c.phone.trim().isEmpty ? '—' : c.phone.trim();
            final locText = c.location.trim().isEmpty ? '—' : c.location.trim();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: HabbaWhiteCard(
                child: Material(
                  color: Colors.transparent,
                  child: ListTile(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CustomerDetailScreen(
                            store: widget.store,
                            customer: c,
                          ),
                        ),
                      );
                    },
                    leading: CircleAvatar(
                      backgroundColor: HabbaColors.green.withValues(alpha: 0.12),
                      child: const HugeIcon(
                        icon: HugeIcons.strokeRoundedUser,
                        color: HabbaColors.green,
                        size: 24,
                      ),
                    ),
                    title: Text(
                      c.name.trim().isEmpty ? '—' : c.name.trim(),
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      '$phoneText — $locText\nالباقي عليه: ${fmtInt(due)} ريال',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    isThreeLine: true,
                    trailing: due > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: HabbaColors.gold.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${fmtInt(due)} ر.ي',
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontWeight: FontWeight.w800,
                                color: HabbaColors.gold,
                              ),
                            ),
                          )
                        : const HugeIcon(
                            icon: HugeIcons.strokeRoundedCheckmarkCircle01,
                            color: HabbaColors.green,
                            size: 24,
                          ),
                  ),
                ),
              ),
            ).stagger(0);
          }),
      ],
    );
  }
}