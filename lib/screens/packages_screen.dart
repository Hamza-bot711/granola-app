// العبوات — تعديل + صورة منتج يدوية لكل عبوة (اعتماد حمزة: توسيع
// آلية الصور لتغطي كل صنف — وصفة وعبوة). حالة فارغة بأيقونة وCTA.
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../forms.dart';
import '../product_images.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

class PackagesScreen extends StatefulWidget {
  final AppStore store;
  const PackagesScreen({super.key, required this.store});
  @override
  State<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends State<PackagesScreen> {
  @override
  Widget build(BuildContext context) {
    final imgStore = ProductImageStore.instance;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('العبوات'),
        if (widget.store.packages.isEmpty)
          EmptyState(
            icon: HugeIcons.strokeRoundedPackage01,
            message: 'لا توجد عبوات بعد — أضف أول عبوة.',
            ctaLabel: 'إضافة عبوة',
            onCta: () => showPackageEditor(context, widget.store),
          )
        else
          ...widget.store.packages.asMap().entries.map((e) {
            final p = e.value;
            final imgKey = ProductImageStore.packageKey(p.id);
            return AnimatedBuilder(
              animation: imgStore,
              builder: (context, _) => HabbaWhiteCard(
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: imgStore.imageFor(
                        imgKey,
                        Container(
                          color: HabbaColors.cream,
                          alignment: Alignment.center,
                          child: const HugeIcon(
                            icon: HugeIcons.strokeRoundedPackage01,
                            color: HabbaColors.gold,
                            size: 28,
                          ),
                        ),
                        width: 52,
                        height: 52,
                      ),
                    ),
                  ),
                  title: Text(
                    p.name,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    'السعة ${fmt(p.capacityGrams, 0)}غ — سعر العبوة ${fmtInt(p.packagePrice)} ريال — بيع ${fmtInt(p.sellPrice)} ريال',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'تغيير صورة العبوة',
                        onPressed: () async {
                          final ok = await imgStore.pickAndSave(imgKey);
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'لم يتم تغيير الصورة',
                                  style: TextStyle(fontFamily: 'Cairo'),
                                ),
                              ),
                            );
                          }
                        },
                        icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedCamera01,
                          color: HabbaColors.gold,
                          size: 24,
                        ),
                      ),
                      IconButton(
                        tooltip: 'تعديل العبوة',
                        onPressed: () => showPackageEditor(
                          context,
                          widget.store,
                          existing: p,
                        ),
                        icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedPencilEdit02,
                          color: HabbaColors.green,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ).stagger(e.key);
          }),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () => showPackageEditor(context, widget.store),
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedAddCircle,
            color: HabbaColors.green,
            size: 22,
          ),
          label: const Text('إضافة عبوة جديدة'),
        ),
      ],
    );
  }
}