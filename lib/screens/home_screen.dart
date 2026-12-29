// الرئيسية — واجهة البطل v2 المعتمدة لتطبيق حَبّة:
// صورة بطل كاملة مع الشعار والعبارة الترحيبية + شريط أفقي لبطاقات النكهات
// الأربع (سادة، زبيب ودبس، شوكولاتة، فواكه مجففة) + شريط «ملخص اليوم»
// المختصر (المبيعات/المدفوع/المتبقي) + بطاقة تنبيه مختصرة + زر «طلب جديد» الذهبي.
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../forms.dart';
import '../models.dart';
import '../product_images.dart';
import '../store.dart';
import '../theme.dart';

class HomeScreen extends StatefulWidget {
  final AppStore store;
  final ValueChanged<int> onNavigate;

  const HomeScreen({super.key, required this.store, required this.onNavigate});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<String> _featuredIds = [
    'plain',
    'raisin',
    'chocolate',
    'fruits',
  ];

  static const Map<String, String> _shortNames = {
    'plain': 'سادة',
    'raisin': 'زبيب ودبس',
    'chocolate': 'شوكولاتة',
    'fruits': 'فواكه مجففة',
  };

  static const Map<String, String> _flavorAssets = {
    'plain': 'assets/flavor-plain.jpg',
    'raisin': 'assets/flavor-raisin.jpg',
    'chocolate': 'assets/flavor-chocolate.jpg',
    'fruits': 'assets/flavor-fruits.jpg',
  };

  Future<void> _openOrderForm(
    BuildContext context, {
    String? initialRecipeId,
  }) async {
    await showOrderForm(
      context,
      widget.store,
      initialRecipeId: initialRecipeId,
    );
    if (mounted) setState(() {});
  }

  String _priceFor(String recipeId, double roundPrice) {
    if (recipeId == 'fruits') return '8,000 ر.ي';
    return '${fmtInt(roundPrice)} ر.ي';
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final imgStore = ProductImageStore.instance;
    final rems = store.reminders();
    final roundPrice =
        store.packageByIdOrNull('round')?.sellPrice ??
        (store.packages.isNotEmpty ? store.packages.first.sellPrice : 6000.0);

    final recipesById = {for (final r in store.recipes) r.id: r};
    final featuredRecipes = <Recipe>[
      for (final id in _featuredIds)
        if (recipesById[id] != null) recipesById[id]!,
    ];

    return ListenableBuilder(
      listenable: imgStore,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.only(bottom: 12),
        children: [
          // 1. صورة البطل مع الشعار والعبارة الترحيبية فوق تدرّج كريمي ناعم.
          _HeroBanner(imgStore: imgStore),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 14),

          // 2. عنوان قسم النكهات + زر «عرض الكل» (ينقل إلى شاشة الوصفات).
          Row(
            children: [
              const Expanded(
                child: Text(
                  'نكهات جرانولا حَبّة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: HabbaColors.green,
                    height: 1.3,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => widget.onNavigate(2),
                style: TextButton.styleFrom(
                  foregroundColor: HabbaColors.gold,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'عرض الكل',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: HabbaColors.gold,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 3. بطاقات النكهات الأفقية (4 نكهات معتمدة، بدون زعتر).
          SizedBox(
            height: 158,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: featuredRecipes.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final recipe = featuredRecipes[index];
                final shortName = _shortNames[recipe.id] ?? recipe.name;
                final assetPath =
                    _flavorAssets[recipe.id] ?? 'assets/flavor-plain.jpg';
                return _FlavorCard(
                  recipeId: recipe.id,
                  assetPath: assetPath,
                  shortName: shortName,
                  priceText: _priceFor(recipe.id, roundPrice),
                  imgStore: imgStore,
                  onTap: () => _openOrderForm(
                    context,
                    initialRecipeId: recipe.id,
                  ),
                ).stagger(index);
              },
            ),
          ),
          const SizedBox(height: 12),

          // 4. شريط «ملخص اليوم» المختصر (المبيعات / المدفوع / المتبقي).
          HabbaWhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedBarChart,
                      color: HabbaColors.green,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'ملخص اليوم',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: HabbaColors.green,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatCell(
                          label: 'المبيعات',
                          value: '${fmtInt(store.totalSales)} ر.ي',
                          valueColor: HabbaColors.green,
                        ),
                      ),
                      const VerticalDivider(
                        width: 12,
                        thickness: 1,
                        color: HabbaColors.border,
                      ),
                      Expanded(
                        child: _StatCell(
                          label: 'المدفوع',
                          value: '${fmtInt(store.totalPaid)} ر.ي',
                          valueColor: HabbaColors.green,
                        ),
                      ),
                      const VerticalDivider(
                        width: 12,
                        thickness: 1,
                        color: HabbaColors.border,
                      ),
                      Expanded(
                        child: _StatCell(
                          label: 'المتبقي',
                          value: '${fmtInt(store.totalRemaining)} ر.ي',
                          valueColor: HabbaColors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 5. شريط التنبيه (يظهر فقط عند وجود تذكيرات).
          if (rems.isNotEmpty) ...[
            const SizedBox(height: 12),
            HabbaWhiteCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedBellRing,
                    color: HabbaColors.gold,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      rems.first,
                      maxLines: 2,
                      softWrap: true,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: HabbaColors.ink,
                        height: 1.4,
                      ),
                    ),
                  ),
                  if (rems.length > 1) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: HabbaColors.gold,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '+${rems.length - 1}',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: HabbaColors.green,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          // 6. الزر الذهبي الرئيسي «طلب جديد».
          SizedBox(
            height: 56,
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openOrderForm(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: HabbaColors.gold,
                foregroundColor: HabbaColors.green,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
                shadowColor: HabbaColors.gold.withValues(alpha: 0.4),
              ),
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedShoppingBag01,
                color: HabbaColors.green,
                size: 22,
              ),
              label: const Text(
                'طلب جديد',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: HabbaColors.green,
                  height: 1.3,
                ),
              ),
            ),
          ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// بانر البطل العلوي: صورة وعاء الجرانولا مع تدرّج كريمي علوي لإبراز الشعار.
class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.imgStore});

  final ProductImageStore imgStore;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      child: SizedBox(
        height: 240,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            imgStore.imageFor(
              ProductImageStore.heroKey,
              Image.asset(
                'assets/hero-bowl.jpg',
                fit: BoxFit.cover,
                width: double.infinity,
                height: 240,
                cacheWidth: 1080,
                gaplessPlayback: true,
                errorBuilder: (c, e, s) => Container(
                  color: HabbaColors.cream,
                  alignment: Alignment.center,
                  child: const HugeIcon(
                    icon: HugeIcons.strokeRoundedCookie,
                    color: HabbaColors.gold,
                    size: 48,
                  ),
                ),
              ),
              width: double.infinity,
              height: 240,
              fit: BoxFit.cover,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.34, 0.56],
                  colors: [
                    HabbaColors.cream.withValues(alpha: 0.95),
                    HabbaColors.cream.withValues(alpha: 0.78),
                    HabbaColors.cream.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/logo-habba-only.png',
                      height: 56,
                      fit: BoxFit.contain,
                      cacheWidth: 400,
                      errorBuilder: (c, e, s) => const Text(
                        'حَبّة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: HabbaColors.green,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'سناك صحي خالٍ من المضافات',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: HabbaColors.green,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// بطاقة نكهة في الشريط الأفقي: صورة برطمان + شارة «+» ذهبية + اسم مختصر وسعر.
class _FlavorCard extends StatelessWidget {
  const _FlavorCard({
    required this.recipeId,
    required this.assetPath,
    required this.shortName,
    required this.priceText,
    required this.imgStore,
    required this.onTap,
  });

  final String recipeId;
  final String assetPath;
  final String shortName;
  final String priceText;
  final ProductImageStore imgStore;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 158,
      child: Material(
        color: HabbaColors.creamCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: HabbaColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 88,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    imgStore.imageFor(
                      ProductImageStore.recipeKey(recipeId),
                      Image.asset(
                        assetPath,
                        width: 132,
                        height: 88,
                        fit: BoxFit.cover,
                        cacheWidth: 396,
                        gaplessPlayback: true,
                        errorBuilder: (c, e, s) => Container(
                          color: HabbaColors.cream,
                          alignment: Alignment.center,
                          child: const HugeIcon(
                            icon: HugeIcons.strokeRoundedCookie,
                            color: HabbaColors.gold,
                            size: 32,
                          ),
                        ),
                      ),
                      width: 132,
                      height: 88,
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: HabbaColors.gold,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const HugeIcon(
                          icon: HugeIcons.strokeRoundedPlusSign,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          shortName,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: HabbaColors.ink,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          priceText,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: HabbaColors.gold,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// خلية إحصائية مفردة داخل شريط «ملخص اليوم».
class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: HabbaColors.muted,
              height: 1.3,
            ),
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: valueColor,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
