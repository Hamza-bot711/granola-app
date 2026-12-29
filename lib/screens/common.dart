// عناصر مشتركة بين الشاشات — بطاقة KPI، حالة فارغة، بلاطة خدمة.
// التصميم حسب الموكأب المعتمد (f0–f9): كريمي/أخضر داكن/ذهبي، Cairo.
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../theme.dart';

const teal = HabbaColors.green;
const gold = HabbaColors.gold;

Widget sectionTitle(String t) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Text(
    t,
    style: const TextStyle(
      fontFamily: 'Cairo',
      fontSize: 20,
      fontWeight: FontWeight.w900, // عنوان — w800–900
      color: HabbaColors.green,
    ),
  ),
);

Widget infoRow(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        flex: 3,
        child: Text(
          label,
          maxLines: 2,
          softWrap: true,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 15,
            fontWeight: FontWeight.w600, // نص جسم — w600–700
          ),
        ),
      ),
      const SizedBox(width: 12),
      Flexible(
        flex: 2,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerEnd,
          child: Text(
            value,
            maxLines: 1,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: HabbaColors.green,
            ),
          ),
        ),
      ),
    ],
  ),
);

/// بطاقة KPI بلوحة التحكم (موكأب f1): أيقونة + رقم + شرح.
class KpiCard extends StatelessWidget {
  const KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sublabel,
    this.color = HabbaColors.green,
    super.key,
  });

  final List<List<dynamic>> icon;
  final String label;
  final String value;
  final String sublabel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return HabbaCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: HugeIcon(icon: icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    height: 1.35, // خطوط مضغوطة: Cairo الافتراضي طويل
                    // فيفيض العمود (78dp) — ملاحظة قصّ حمزة.
                    fontWeight: FontWeight.w600,
                    color: HabbaColors.muted,
                  ),
                ),
                // FittedBox: القيمة الطويلة (مثل «12,345 ر.ي») تتقلّص
                // لتناسب عرض العمود بدل أن تلتف سطرين وتفيض عمودياً.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 19,
                      height: 1.3,
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                ),
                Text(
                  sublabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: HabbaColors.muted,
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

/// حالة فارغة: أيقونة + رسالة عربية + CTA (موكأب f0).
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.message,
    this.ctaLabel,
    this.onCta,
    super.key,
  });

  final List<List<dynamic>> icon;
  final String message;
  final String? ctaLabel;
  final VoidCallback? onCta;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: HabbaColors.gold.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(22),
            ),
            child: HugeIcon(icon: icon, color: HabbaColors.gold, size: 36),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: HabbaColors.muted,
            ),
          ),
          if (ctaLabel != null) ...[
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: onCta,
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedAddCircle,
                color: HabbaColors.green,
                size: 22,
              ),
              label: Text(
                ctaLabel!,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// بلاطة خدمة في شبكة الرئيسية (موكأب f1): أيقونة + اسم.
class ServiceTile extends StatelessWidget {
  const ServiceTile({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final List<List<dynamic>> icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: HabbaCard(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: HabbaColors.green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(15),
              ),
              child: HugeIcon(
                icon: icon,
                color: HabbaColors.green,
                size: 25,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: HabbaColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}