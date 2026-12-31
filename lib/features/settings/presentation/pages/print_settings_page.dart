// lib/features/settings/presentation/pages/print_settings_page.dart

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/utils/thermal_receipt_printer.dart';

class PrintSettingsPage extends StatefulWidget {
  const PrintSettingsPage({super.key});

  @override
  State<PrintSettingsPage> createState() => _PrintSettingsPageState();
}

class _PrintSettingsPageState extends State<PrintSettingsPage> {
  ThermalPrintConfig _cfg = const ThermalPrintConfig();
  List<Printer> _printers = [];
  String? _selectedPrinter;
  bool _loading = true;
  bool _saving = false;

  final _disc1Ctrl = TextEditingController();
  final _disc2Ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _disc1Ctrl.dispose();
    _disc2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final cfg = await ThermalReceiptPrinter.loadConfig();
    final savedPrinter = await ThermalReceiptPrinter.getSelectedPrinterName();
    List<Printer> printers = [];
    try {
      printers = await Printing.listPrinters();
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _cfg = cfg;
      _printers = printers;
      _selectedPrinter =
          printers.any((p) => p.name == savedPrinter) ? savedPrinter : null;
      _disc1Ctrl.text = cfg.disclaimer1;
      _disc2Ctrl.text = cfg.disclaimer2;
      _loading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final updated = _cfg.copyWith(
      disclaimer1: _disc1Ctrl.text.trim(),
      disclaimer2: _disc2Ctrl.text.trim(),
    );
    await ThermalReceiptPrinter.saveConfig(updated);
    await ThermalReceiptPrinter.setSelectedPrinterName(_selectedPrinter);
    if (!mounted) return;
    setState(() {
      _cfg = updated;
      _saving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم حفظ إعدادات الطباعة الحرارية بنجاح'),
        backgroundColor: Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _resetDefaults() {
    const def = ThermalPrintConfig();
    setState(() {
      _cfg = def;
      _disc1Ctrl.text = def.disclaimer1;
      _disc2Ctrl.text = def.disclaimer2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('إعدادات الطباعة الحرارية'),
        actions: [
          IconButton(
            tooltip: 'استعادة الافتراضي',
            onPressed: _resetDefaults,
            icon: const Icon(Icons.restore),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSizes.spaceMd),
              children: [
                // ═══ 1) الطابعة ═══
                _SectionCard(
                  title: 'الطابعة',
                  icon: Icons.print_outlined,
                  children: [
                    DropdownButtonFormField<String?>(
                      value: _selectedPrinter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'اختر الطابعة',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('الطابعة الافتراضية للنظام'),
                        ),
                        ..._printers.map(
                          (p) => DropdownMenuItem<String?>(
                            value: p.name,
                            child: Text(
                              p.isDefault ? '${p.name} (افتراضية)' : p.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedPrinter = v),
                    ),
                  ],
                ),

                const SizedBox(height: AppSizes.spaceMd),

                // ═══ 2) حجم الخط والمسافات ═══
                _SectionCard(
                  title: 'الخط وطول الورقة',
                  icon: Icons.format_size,
                  children: [
                    _SliderRow(
                      label: 'حجم الخط العام',
                      valueText: '${(_cfg.fontScale * 100).round()}%',
                      value: _cfg.fontScale,
                      min: 0.70,
                      max: 1.40,
                      divisions: 14,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(fontScale: v)),
                    ),
                    _SliderRow(
                      label: 'ارتفاع السطر (تقصير الورقة)',
                      valueText: _cfg.lineHeight.toStringAsFixed(2),
                      value: _cfg.lineHeight,
                      min: 0.70,
                      max: 1.30,
                      divisions: 12,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(lineHeight: v)),
                    ),
                    _SliderRow(
                      label: 'المسافة بين السطور',
                      valueText: _cfg.rowSpacing.toStringAsFixed(1),
                      value: _cfg.rowSpacing,
                      min: 0.0,
                      max: 3.0,
                      divisions: 30,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(rowSpacing: v)),
                    ),
                  ],
                ),

                const SizedBox(height: AppSizes.spaceMd),

                // ═══ 3) أبعاد الورقة والهوامش ═══
                _SectionCard(
                  title: 'عرض الورقة والهوامش (مم)',
                  icon: Icons.aspect_ratio,
                  children: [
                    _SliderRow(
                      label: 'عرض الطباعة الفعلي',
                      valueText: '${_cfg.paperWidthMm.toStringAsFixed(0)} مم',
                      value: _cfg.paperWidthMm,
                      min: 50,
                      max: 80,
                      divisions: 30,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(paperWidthMm: v)),
                    ),
                    _SliderRow(
                      label: 'الهامش العلوي',
                      valueText: '${_cfg.marginTopMm.toStringAsFixed(1)} مم',
                      value: _cfg.marginTopMm,
                      min: 0,
                      max: 15,
                      divisions: 30,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(marginTopMm: v)),
                    ),
                    _SliderRow(
                      label: 'الهامش السفلي',
                      valueText: '${_cfg.marginBottomMm.toStringAsFixed(1)} مم',
                      value: _cfg.marginBottomMm,
                      min: 0,
                      max: 30,
                      divisions: 60,
                      onChanged: (v) => setState(
                        () => _cfg = _cfg.copyWith(marginBottomMm: v),
                      ),
                    ),
                    _SliderRow(
                      label: 'الهامش الأيمن',
                      valueText: '${_cfg.marginRightMm.toStringAsFixed(1)} مم',
                      value: _cfg.marginRightMm,
                      min: 0,
                      max: 10,
                      divisions: 20,
                      onChanged: (v) => setState(
                        () => _cfg = _cfg.copyWith(marginRightMm: v),
                      ),
                    ),
                    _SliderRow(
                      label: 'الهامش الأيسر',
                      valueText: '${_cfg.marginLeftMm.toStringAsFixed(1)} مم',
                      value: _cfg.marginLeftMm,
                      min: 0,
                      max: 10,
                      divisions: 20,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(marginLeftMm: v)),
                    ),
                  ],
                ),

                const SizedBox(height: AppSizes.spaceMd),

                // ═══ 4) إظهار / إخفاء حقول الإيصال ═══
                _SectionCard(
                  title: 'الحقول الظاهرة في الإيصال',
                  icon: Icons.visibility_outlined,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('رقم التليفون'),
                      value: _cfg.showPhone,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(showPhone: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('لون الجهاز'),
                      value: _cfg.showColor,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(showColor: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('كلمة السر / القفل'),
                      value: _cfg.showPassword,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(showPassword: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('نمط القفل'),
                      value: _cfg.showPattern,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(showPattern: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('السيريال / IMEI'),
                      value: _cfg.showImei,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(showImei: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('حالة الجهاز عند الاستلام'),
                      value: _cfg.showCondition,
                      onChanged: (v) => setState(
                        () => _cfg = _cfg.copyWith(showCondition: v),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('الملحقات'),
                      value: _cfg.showAccessories,
                      onChanged: (v) => setState(
                        () => _cfg = _cfg.copyWith(showAccessories: v),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('الملاحظات'),
                      value: _cfg.showNotes,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(showNotes: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('سطر توقيع العميل'),
                      value: _cfg.showSignature,
                      onChanged: (v) => setState(
                        () => _cfg = _cfg.copyWith(showSignature: v),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('الباركود (كعب العميل)'),
                      value: _cfg.showBarcode,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(showBarcode: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('مدة الضمان'),
                      value: _cfg.showWarranty,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(showWarranty: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('رمز QR لمتابعة الجهاز'),
                      subtitle: const Text(
                        'مغلق مؤقتاً حتى يتم تفعيل صفحة التتبع',
                      ),
                      value: _cfg.showQrCode,
                      onChanged: (v) =>
                          setState(() => _cfg = _cfg.copyWith(showQrCode: v)),
                    ),
                  ],
                ),

                const SizedBox(height: AppSizes.spaceMd),

                // ═══ 5) نصوص إخلاء المسؤولية ═══
                _SectionCard(
                  title: 'نصوص إخلاء المسؤولية (كعب العميل)',
                  icon: Icons.gavel_outlined,
                  children: [
                    TextField(
                      controller: _disc1Ctrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'البند الأول',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _disc2Ctrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'البند الثاني',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSizes.spaceLg),

                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: const Text('حفظ إعدادات الطباعة'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),

                const SizedBox(height: AppSizes.spaceXl),
              ],
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              valueText,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}