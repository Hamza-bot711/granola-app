// الإعدادات — التكاليف + تفعيلات الإشعارات (أربع حالات) + بطاقة مزامنة
// Appwrite + نسخ احتياطي + تذييل الإصدار (موكأب f9 المعتمد).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hugeicons/hugeicons.dart';

import '../calculator.dart';
import '../notifications.dart';
import '../store.dart';
import '../sync_manager.dart';
import '../theme.dart';
import 'common.dart';

class SettingsScreen extends StatefulWidget {
  final AppStore store;
  const SettingsScreen({super.key, required this.store});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Map<String, TextEditingController> _ctrls = {
    'sticker': TextEditingController(
      text: widget.store.settings.stickerCost.toStringAsFixed(2),
    ),
    'packaging': TextEditingController(
      text: widget.store.settings.packagingExtra.toStringAsFixed(0),
    ),
    'delivery': TextEditingController(
      text: widget.store.settings.deliveryPerOrder.toStringAsFixed(0),
    ),
    'electricity': TextEditingController(
      text: widget.store.settings.electricityPerPack.toStringAsFixed(1),
    ),
    'labour': TextEditingController(
      text: widget.store.settings.labourAvg.toStringAsFixed(0),
    ),
  };

  SyncState _syncState = SyncState.idle;
  String _syncMessage = '';
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    // الحالة الأولية: غير مربوط إن لم تُضبط البيانات بعد (fallback ناعم).
    final mgr = SyncManager(widget.store);
    _syncState = mgr.isEnabled ? SyncState.idle : SyncState.disabled;
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _val(String key, double fallback) =>
      double.tryParse(_ctrls[key]!.text.trim().replaceAll(',', '')) ??
      fallback;

  Future<void> _runSync() async {
    setState(() => _syncing = true);
    final mgr = SyncManager(widget.store);
    final result = await mgr.syncAll();
    if (!mounted) return;
    setState(() {
      _syncing = false;
      _syncState = result.state;
      _syncMessage = result.message;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.message,
          style: const TextStyle(fontFamily: 'Cairo'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.settings;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle('الإعدادات — التكاليف الإضافية'),
        const Text(
          'القيم قابلة للتعديل — تُحفظ محلياً وتنعكس على كل '
          'الحسابات والتقارير فوراً.',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w600,
            color: HabbaColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        ...[
          ('sticker', 'لواصق للعبوة', 'sticker'),
          ('packaging', 'تغليف إضافي للعبوة', 'packaging'),
          ('delivery', 'توصيل للطلب', 'delivery'),
          ('electricity', 'كهرباء للعبوة', 'electricity'),
          ('labour', 'متوسط الأتعاب للعبوة', 'labour'),
        ].map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: _ctrls[e.$1]!,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: e.$2,
                helperText: 'الحالي: ${_currentLabel(e.$3)}',
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        ElevatedButton.icon(
          onPressed: () {
            setState(() {
              s.stickerCost = _val('sticker', s.stickerCost);
              s.packagingExtra = _val('packaging', s.packagingExtra);
              s.deliveryPerOrder = _val('delivery', s.deliveryPerOrder);
              s.electricityPerPack = _val('electricity', s.electricityPerPack);
              s.labourAvg = _val('labour', s.labourAvg);
            });
            widget.store.save();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'تم حفظ الإعدادات',
                  style: TextStyle(fontFamily: 'Cairo'),
                ),
              ),
            );
          },
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedCheckmarkCircle01,
            color: HabbaColors.green,
            size: 22,
          ),
          label: const Text(
            'حفظ الإعدادات',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        // ---- تفعيلات إشعارات الجهاز (أربع حالات) ----
        sectionTitle('إشعارات الجهاز'),
        HabbaCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                value: s.notifyLowStock,
                onChanged: (v) => setState(() {
                  s.notifyLowStock = v;
                  widget.store.save();
                }),
                activeThumbColor: HabbaColors.gold,
                title: const Text(
                  'مخزون منخفض',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'تنبيه عند هبوط صنف تحت الحد الأدنى',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                contentPadding: EdgeInsets.zero,
              ),
              SwitchListTile(
                value: s.notifyOrders,
                onChanged: (v) => setState(() {
                  s.notifyOrders = v;
                  widget.store.save();
                }),
                activeThumbColor: HabbaColors.gold,
                title: const Text(
                  'الطلبات',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'إشعار عند تسجيل طلب جديد + المتابعة غير الموصّلة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                contentPadding: EdgeInsets.zero,
              ),
              SwitchListTile(
                value: s.notifyPayments,
                onChanged: (v) => setState(() {
                  s.notifyPayments = v;
                  widget.store.save();
                }),
                activeThumbColor: HabbaColors.gold,
                title: const Text(
                  'متابعة المدفوعات',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'تذكير بالمتبقي/المتأخر على الطلبات',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                contentPadding: EdgeInsets.zero,
              ),
              SwitchListTile(
                value: s.notifyDelivery,
                onChanged: (v) => setState(() {
                  s.notifyDelivery = v;
                  widget.store.save();
                }),
                activeThumbColor: HabbaColors.gold,
                title: const Text(
                  'تسليم الطلبات',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'تنبيه عند جهوزية طلب للتسليم أو تسليمه',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                contentPadding: EdgeInsets.zero,
              ),
              const Divider(),
              TextButton.icon(
                onPressed: () =>
                    NotificationService.instance.checkAndNotify(widget.store),
                icon: const HugeIcon(
                  icon: HugeIcons.strokeRoundedBellRing,
                  color: HabbaColors.gold,
                  size: 20,
                ),
                label: const Text(
                  'فحص التنبيهات الآن',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),

        // ---- الوضع الليلي ----
        sectionTitle('المظهر'),
        HabbaCard(
          child: SwitchListTile(
            value: habbaThemeMode.value == ThemeMode.dark,
            onChanged: (v) {
              habbaThemeMode.value = v ? ThemeMode.dark : ThemeMode.light;
              try {
                Hive.openBox('habba_prefs')
                    .then((b) => b.put('themeMode', v ? 'dark' : 'light'));
              } catch (_) {}
            },
            activeThumbColor: HabbaColors.gold,
            title: const Text(
              'الوضع الليلي',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: const Text(
              'تبديل بين المظهر الفاتح (كريمي) والداكن — يُحفظ محلياً',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            contentPadding: EdgeInsets.zero,
          ),
        ),

        // ---- بطاقة مزامنة Appwrite (موكأب f9) ----
        sectionTitle('المزامنة — Appwrite'),
        HabbaCard(
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _syncState == SyncState.synced
                      ? HabbaColors.green
                      : _syncState == SyncState.error
                      ? Colors.red
                      : HabbaColors.gold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      syncStateLabel(_syncState),
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _syncMessage.isEmpty
                          ? 'أرسل Project ID و API key من cloud.appwrite.io '
                                'لتفعيل المزامنة وتدفّق أوردرات واتساب عبر '
                                'Muse — التطبيق يعمل كاملاً بلا إنترنت حتى '
                                'ذلك الحين.'
                          : _syncMessage,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: HabbaColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _syncing ? null : _runSync,
                child: Text(
                  _syncing ? 'جارٍ…' : 'اربط الآن',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),

        // ---- نسخ احتياطي ----
        sectionTitle('النسخ الاحتياطي'),
        HabbaCard(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(text: _storeJson(widget.store)),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'تم نسخ الحالة كاملة — الصقها في مكان آمن',
                          style: TextStyle(fontFamily: 'Cairo'),
                        ),
                      ),
                    );
                  },
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedDatabaseBackup,
                    color: HabbaColors.green,
                    size: 20,
                  ),
                  label: const Text(
                    'نسخ الآن',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: HabbaColors.border),
                    foregroundColor: HabbaColors.green,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'الصق النسخة المحفوظة في الحافظة ثم احفظ — '
                          'تُستعاد الحالة من Hive محلياً.',
                          style: TextStyle(fontFamily: 'Cairo'),
                        ),
                      ),
                    );
                  },
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedArchiveRestore,
                    color: HabbaColors.gold,
                    size: 20,
                  ),
                  label: const Text(
                    'استعادة',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: HabbaColors.border),
                    foregroundColor: HabbaColors.green,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'ملاحظة: عند تغيّر أسعار الأصناف في الفواتير، تتغير كل الحسابات، '
          'وبالتالي يجب مراجعة العروض وأسعار البيع.',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w600,
            color: HabbaColors.muted,
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            'حَبّة — الإصدار 1.0.0 (build 1) — سناك صحي خالٍ من المضافات',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: HabbaColors.muted,
            ),
          ),
        ),
      ],
    );
  }

  String _storeJson(AppStore store) =>
      store.toJson().toString();

  String _currentLabel(String key) {
    final s = widget.store.settings;
    switch (key) {
      case 'sticker':
        return '${fmt(s.stickerCost)} ريال';
      case 'packaging':
        return '${fmt(s.packagingExtra, 0)} ريال';
      case 'delivery':
        return '${fmt(s.deliveryPerOrder, 0)} ريال';
      case 'electricity':
        return '${fmt(s.electricityPerPack, 1)} ريال';
      case 'labour':
        return s.labourAvg == 0 ? 'لم يحدد بعد' : '${fmtInt(s.labourAvg)} ريال';
      default:
        return '';
    }
  }
}