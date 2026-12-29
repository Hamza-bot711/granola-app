// الرئيسية — واجهة البطل v2 المعتمدة لتطبيق حَبّة:
// صورة بطل كاملة مع الشعار والعبارة الترحيبية + شريط أفقي لبطاقات النكهات
// الأربع (سادة، زبيب ودبس، شوكولاتة، فواكه مجففة) + شريط «ملخص اليوم»
// المختصر (المبيعات/المدفوع/المتبقي) + بطاقة تنبيه مختصرة + زر «طلب جديد» الذهبي.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../forms.dart';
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

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final imgStore = ProductImageStore.instance;
    final rems = store.reminders();
    final roundPrice =
        store.packageByIdOrNull('round')?.sellPrice ??
        (store.packages.isNotEmpty ? store.packages.first.sellPrice : 0.0);
    final recipes = store.recipes;
    final priceText = '${fmtInt(roundPrice)} ر.ي';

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

          // 3. بطاقات النكهات الأفقية (كل الوصفات في المخزن).
          SizedBox(
            height: 158,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recipes.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final recipe = recipes[index];
                final shortName = recipe.name.split(' (').first.trim();
                final assetPath =
                    _flavorAssets[recipe.id] ?? 'assets/hero-bowl.jpg';
                return _FlavorCard(
                  recipeId: recipe.id,
                  assetPath: assetPath,
                  shortName: shortName,
                  priceText: priceText,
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
                          value: '${fmtInt(store.todaySales)} ر.ي',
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
                          value: '${fmtInt(store.todayPaid)} ر.ي',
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
                          value: '${fmtInt(store.todayRemaining)} ر.ي',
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

/// بانر البطل العلوي: سلايدر تلقائي للصور (مخصصة أو افتراضية) مع تدرّج
/// كريمي علوي لإبراز الشعار، وزر كاميرا لإضافة صور وزر حذف للصور المخصصة.
class _HeroBanner extends StatefulWidget {
  const _HeroBanner({required this.imgStore});

  final ProductImageStore imgStore;

  @override
  State<_HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<_HeroBanner> {
  static const List<String> _defaultSlides = [
    'assets/hero-bowl.jpg',
    'assets/hero-packs.jpg',
    'assets/flavor-plain.jpg',
    'assets/flavor-raisin.jpg',
    'assets/flavor-chocolate.jpg',
    'assets/flavor-fruits.jpg',
  ];

  late final PageController _controller = PageController();
  Timer? _timer;
  int _currentIndex = 0;

  int get _slideCount {
    final custom = widget.imgStore.imagesFor(ProductImageStore.heroKey);
    return custom.isNotEmpty ? custom.length : _defaultSlides.length;
  }

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant _HeroBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    final count = _slideCount;
    if (_currentIndex >= count) {
      _currentIndex = count - 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) {
          _controller.jumpToPage(_currentIndex);
        }
      });
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 4500), (_) {
      if (!mounted || !_controller.hasClients) return;
      final count = _slideCount;
      if (count <= 1) return;
      final next = (_currentIndex + 1) % count;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _onAddPhotos() async {
    final wasCustom = widget.imgStore.hasImages(ProductImageStore.heroKey);
    final ok = await widget.imgStore.pickMultiAndSave(
      ProductImageStore.heroKey,
    );
    if (!mounted) return;
    if (ok) {
      if (!wasCustom) {
        setState(() => _currentIndex = 0);
        if (_controller.hasClients) _controller.jumpToPage(0);
      }
      _startTimer();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'لم يتم إضافة صور جديدة',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
        ),
      );
    }
  }

  Future<void> _onRemoveCurrentPhoto(int index) async {
    final ok = await widget.imgStore.removeImageAt(
      ProductImageStore.heroKey,
      index,
    );
    if (!mounted) return;
    if (ok) {
      final remaining = widget.imgStore.imagesFor(ProductImageStore.heroKey);
      final nextIndex = remaining.isEmpty
          ? 0
          : index.clamp(0, remaining.length - 1);
      setState(() => _currentIndex = nextIndex);
      if (_controller.hasClients) _controller.jumpToPage(nextIndex);
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildFallback() => Container(
    color: HabbaColors.cream,
    alignment: Alignment.center,
    child: const HugeIcon(
      icon: HugeIcons.strokeRoundedCookie,
      color: HabbaColors.gold,
      size: 48,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final customImages = widget.imgStore.imagesFor(ProductImageStore.heroKey);
    final hasCustom = customImages.isNotEmpty;
    final slideCount = hasCustom ? customImages.length : _defaultSlides.length;
    final currentIndex = _currentIndex.clamp(0, slideCount - 1);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      child: SizedBox(
        height: 240,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: slideCount,
              onPageChanged: (i) {
                if (!mounted) return;
                setState(() => _currentIndex = i);
                _startTimer();
              },
              itemBuilder: (context, index) {
                if (hasCustom) {
                  return Image.memory(
                    customImages[index],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: 240,
                    cacheWidth: 1080,
                    gaplessPlayback: true,
                    errorBuilder: (c, e, s) => _buildFallback(),
                  );
                }
                return Image.asset(
                  _defaultSlides[index],
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: 240,
                  cacheWidth: 1080,
                  gaplessPlayback: true,
                  errorBuilder: (c, e, s) => _buildFallback(),
                );
              },
            ),
            IgnorePointer(
              child: DecoratedBox(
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
            ),
            IgnorePointer(
              child: Align(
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
            ),
            if (slideCount > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 12,
                child: IgnorePointer(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(slideCount, (i) {
                      final isCurrent = i == currentIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isCurrent ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? HabbaColors.gold
                              : HabbaColors.cream.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 3,
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ),
            Positioned(
              left: 12,
              bottom: 10,
              child: Tooltip(
                message: 'إضافة صور للعرض',
                child: Material(
                  color: HabbaColors.gold,
                  shape: const CircleBorder(),
                  elevation: 3,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _onAddPhotos,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedCamera01,
                        color: HabbaColors.green,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (hasCustom)
              Positioned(
                right: 12,
                bottom: 10,
                child: Tooltip(
                  message: 'حذف هذه الصورة',
                  child: Material(
                    color: HabbaStatusTokens.late.withValues(alpha: 0.9),
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _onRemoveCurrentPhoto(currentIndex),
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedDelete02,
                          color: HabbaColors.cream,
                          size: 18,
                        ),
                      ),
                    ),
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
