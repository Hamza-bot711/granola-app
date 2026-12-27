// الوصفات — سعر الجرام من فواتير اليوم + صور منتجات محلية (موكأب f3).
// صورة البطل أصل محلي (assets/hero-packs.jpg) تعمل offline — لا Unsplash.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../forms.dart';
import '../product_images.dart';
import '../store.dart';
import '../theme.dart';
import 'common.dart';

class RecipesScreen extends StatefulWidget {
  final AppStore store;
  const RecipesScreen({super.key, required this.store});
  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الوصفات — سعر الجرام من فواتير اليوم'),
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Image.asset(
            'assets/hero-packs.jpg', // أصل محلي — يعمل offline.
            height: 150,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) => Container(
              height: 150,
              color: HabbaColors.cream,
              alignment: Alignment.center,
              child: const HugeIcon(
                icon: HugeIcons.strokeRoundedCookingPot,
                color: HabbaColors.gold,
                size: 44,
              ),
            ),
          ),
        ).animate().fadeIn(duration: 500.ms),
        const SizedBox(height: 8),
        const Text(
          'إذا تغيّر سعر أي صنف في الفواتير، تتغير كل الحسابات والعروض تلقائياً.',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w600,
            color: HabbaColors.muted,
          ),
        ),
        ...widget.store.recipes.toList().asMap().entries.map((e) {
          final r = e.value;
          final calc = calculateBatch(
            recipe: r,
            oatsGrams: 50,
            prices: widget.store.currentPrices,
          );
          final imgKey = ProductImageStore.recipeKey(r.id);
          final imgStore = ProductImageStore.instance;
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
                          icon: HugeIcons.strokeRoundedCookingPot,
                          color: HabbaColors.gold,
                          size: 30,
                        ),
                      ),
                      width: 52,
                      height: 52,
                    ),
                  ),
                ),
                title: Text(
                  r.name,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  r.isPlaceholder
                      ? 'قيد التحديد — الكمية والسعر لم يحددا بعد'
                      : 'سعر الجرام: ${fmt(calc.pricePerGram)} ريال — الوزن: ${fmt(calc.finalWeight, 0)}غ',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'تعديل الوصفة',
                      onPressed: () =>
                          showRecipeEditor(context, widget.store, existing: r),
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedPencilEdit02,
                        color: HabbaColors.green,
                        size: 24,
                      ),
                    ),
                    IconButton(
                      tooltip: 'تغيير صورة المنتج',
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
                    Text(
                      '${fmtInt(calc.totalCost)} ريال',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                        color: HabbaColors.green,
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
          onPressed: () => showRecipeEditor(context, widget.store),
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedAddCircle,
            color: HabbaColors.green,
            size: 22,
          ),
          label: const Text('إضافة وصفة جديدة'),
        ),
      ],
    );
  }
}