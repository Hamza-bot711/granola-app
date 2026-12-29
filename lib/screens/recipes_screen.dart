// الوصفات — صورة متعددة كسلايدات لكل صنف + إضافة صور من المعرض
// (موكأب f3 المعتمد). الكاميرا تضيف صوراً متعددة؛ السلايدات تتحرك بالسحب.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../forms.dart';
import '../product_images.dart';
import '../store.dart';
import '../theme.dart';

class RecipesScreen extends StatelessWidget {
  final AppStore store;
  const RecipesScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final imgStore = ProductImageStore.instance;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: store.recipes.length + 1,
      itemBuilder: (context, i) {
        if (i == store.recipes.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 4),
            child: ElevatedButton.icon(
              onPressed: () => showRecipeEditor(context, store),
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedPlusSign,
                color: HabbaColors.green,
                size: 22,
              ),
              label: const Text(
                'إضافة صنف',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: HabbaColors.gold,
                foregroundColor: Colors.white,
              ),
            ),
          );
        }
        final r = store.recipes[i];
        final calc = calculateBatch(
          recipe: r,
          oatsGrams: 50,
          prices: store.currentPrices,
        );
        final imgKey = ProductImageStore.recipeKey(r.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AnimatedBuilder(
            animation: imgStore,
            builder: (context, _) {
              final hasImages = imgStore.hasImages(imgKey);
              return HabbaWhiteCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // سلايدات الصور — تظهر فقط عند وجود صور.
                    if (hasImages) ...[
                      _RecipeCarousel(recipeId: r.id),
                      const SizedBox(height: 10),
                    ],
                    // صف العنوان: اسم الوصفة بكامل العرض دون تزاحم مع الأزرار.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (!hasImages) ...[
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color:
                                  HabbaColors.green.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Center(
                              child: HugeIcon(
                                icon: HugeIcons.strokeRoundedCookingPot,
                                color: HabbaColors.green,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Text(
                            r.name,
                            maxLines: 2,
                            softWrap: true,
                            style: HabbaTextStyles.heading.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${fmt(calc.pricePerGram, 2)} ريال/غ — '
                      'الوزن النهائي ${fmt(calc.finalWeight, 0)} غ',
                      softWrap: true,
                      style: HabbaTextStyles.caption,
                    ),
                    const SizedBox(height: 8),
                    const Divider(height: 1),
                    const SizedBox(height: 4),
                    // صف الإجراءات السفلي: تعديل + إضافة صور + التكلفة الكلية.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const HugeIcon(
                                icon: HugeIcons.strokeRoundedPencilEdit01,
                                color: HabbaColors.gold,
                                size: 22,
                              ),
                              tooltip: 'تعديل',
                              onPressed: () =>
                                  showRecipeEditor(context, store, existing: r),
                            ),
                            IconButton(
                              icon: const HugeIcon(
                                icon: HugeIcons.strokeRoundedCamera01,
                                color: HabbaColors.green,
                                size: 22,
                              ),
                              tooltip: 'إضافة صور',
                              onPressed: () async {
                                final ok =
                                    await imgStore.pickMultiAndSave(imgKey);
                                if (context.mounted && !ok) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'لم تُضف الصورة — تحقق من الصلاحية.',
                                        style: TextStyle(fontFamily: 'Cairo'),
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              '${fmtInt(calc.totalCost)} ريال',
                              maxLines: 1,
                              style: HabbaTextStyles.money.copyWith(
                                color: HabbaColors.green,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 200.ms);
            },
          ),
        );
      },
    );
  }
}

/// سلايدات صور الصنف — صور متعددة تتحرك بالسحب مع نقاط تحرك دلالية.
class _RecipeCarousel extends StatefulWidget {
  final String recipeId;
  const _RecipeCarousel({required this.recipeId});

  @override
  State<_RecipeCarousel> createState() => _RecipeCarouselState();
}

class _RecipeCarouselState extends State<_RecipeCarousel> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = ProductImageStore.instance
        .imagesFor(ProductImageStore.recipeKey(widget.recipeId));
    if (images.isEmpty) return const SizedBox.shrink();
    final page = _page.clamp(0, images.length - 1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 170,
              child: PageView.builder(
                controller: _controller,
                itemCount: images.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => Image.memory(
                  images[i],
                  width: double.infinity,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
          if (images.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(images.length, (i) {
                  final sel = i == page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: sel ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: sel ? HabbaColors.gold : HabbaColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}