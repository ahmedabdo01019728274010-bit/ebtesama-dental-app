import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/clinic_models.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.valueColor,
  });

  final String title;
  final String value;
  final String? subtitle;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _ToothPainter extends CustomPainter {
  _ToothPainter({required this.status, required this.surfaceColor, required this.borderColor});
  final ToothStatus status;
  final Color surfaceColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.50, h * 0.16)
      ..cubicTo(w * 0.36, h * 0.04, w * 0.14, h * 0.08, w * 0.12, h * 0.28)
      ..cubicTo(w * 0.10, h * 0.44, w * 0.16, h * 0.64, w * 0.22, h * 0.80)
      ..cubicTo(w * 0.26, h * 0.94, w * 0.36, h * 0.96, w * 0.42, h * 0.80)
      ..quadraticBezierTo(w * 0.50, h * 0.68, w * 0.58, h * 0.80)
      ..cubicTo(w * 0.64, h * 0.96, w * 0.74, h * 0.94, w * 0.78, h * 0.80)
      ..cubicTo(w * 0.84, h * 0.64, w * 0.90, h * 0.44, w * 0.88, h * 0.28)
      ..cubicTo(w * 0.86, h * 0.08, w * 0.64, h * 0.04, w * 0.50, h * 0.16)
      ..close();

    final isHealthy = status == ToothStatus.healthy;
    final isMissing = status == ToothStatus.missing;

    if (!isMissing) {
      final fillPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = isHealthy ? surfaceColor : status.color.withValues(alpha: 0.88);
      canvas.drawPath(path, fillPaint);
    }

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isHealthy ? 1.4 : 1.8
      ..color = isHealthy ? borderColor : status.color;
    canvas.drawPath(path, strokePaint);

    if (isMissing) {
      final xPaint = Paint()
        ..color = AppTheme.errorRed
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(w * 0.26, h * 0.26), Offset(w * 0.74, h * 0.74), xPaint);
      canvas.drawLine(Offset(w * 0.74, h * 0.26), Offset(w * 0.26, h * 0.74), xPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ToothPainter oldDelegate) =>
      oldDelegate.status != status ||
      oldDelegate.surfaceColor != surfaceColor ||
      oldDelegate.borderColor != borderColor;
}

class DentalChartWidget extends StatefulWidget {
  const DentalChartWidget({
    super.key,
    required this.patient,
    required this.editable,
    required this.onToothTap,
  });

  final Patient patient;
  final bool editable;
  final void Function(int toothNumber) onToothTap;

  @override
  State<DentalChartWidget> createState() => _DentalChartWidgetState();
}

class _DentalChartWidgetState extends State<DentalChartWidget> {
  String _arch = 'upper';

  Widget _buildArch(List<int> teeth, String label) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Directionality(
          textDirection: TextDirection.ltr,
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: teeth.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 8,
              mainAxisSpacing: 6,
              crossAxisSpacing: 5,
              childAspectRatio: 0.74,
            ),
            itemBuilder: (context, index) {
              final num = teeth[index];
              final record = widget.patient.teeth[num];
              final status = record?.status ?? ToothStatus.healthy;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => widget.onToothTap(num),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: status == ToothStatus.healthy
                          ? theme.dividerColor.withValues(alpha: 0.35)
                          : status.color.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: CustomPaint(
                          size: const Size(24, 26),
                          painter: _ToothPainter(
                            status: status,
                            surfaceColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                            borderColor: theme.colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$num',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'خريطة الأسنان التفاعلية',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        widget.editable ? 'اضغط على أي سن لتحديث حالته' : 'اضغط على أي سن لعرض التفاصيل',
                        style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    textStyle: WidgetStateProperty.all(const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 6)),
                  ),
                  segments: const [
                    ButtonSegment(value: 'upper', label: Text('علوي')),
                    ButtonSegment(value: 'lower', label: Text('سفلي')),
                    ButtonSegment(value: 'all', label: Text('الكل')),
                  ],
                  selected: {_arch},
                  onSelectionChanged: (v) => setState(() => _arch = v.first),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_arch != 'lower') _buildArch(kUpperTeeth, 'الفك العلوي (يمين ← يسار)'),
            if (_arch == 'all') const SizedBox(height: 12),
            if (_arch != 'upper') _buildArch(kLowerTeeth, 'الفك السفلي (يمين ← يسار)'),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: ToothStatus.values
                  .where((s) => s != ToothStatus.healthy)
                  .map((s) => StatusPill(label: s.label, color: s.color))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class WeeklyRevenueChart extends StatelessWidget {
  const WeeklyRevenueChart({super.key, required this.points});
  final List<WeeklyRevenuePoint> points;

  @override
  Widget build(BuildContext context) {
    final total = points.fold<int>(0, (sum, p) => sum + p.amount);
    final maxVal = points.fold<int>(1, (m, p) => math.max(m, p.amount));
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('إيرادات الأسبوع', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                Text(
                  formatMoney(total),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.colorScheme.primary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 118,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: points.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final pt = entry.value;
                  final hFactor = (pt.amount / maxVal).clamp(0.14, 1.0);
                  final isPeak = idx == 5;
                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${(pt.amount / 1000).round()}k',
                          style: TextStyle(fontSize: 10.5, color: theme.colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 22,
                          height: 70 * hFactor,
                          decoration: BoxDecoration(
                            color: isPeak
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(alpha: 0.42),
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          pt.dayLabel,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class XrayPreviewWidget extends StatelessWidget {
  const XrayPreviewWidget({super.key, required this.date});
  final String date;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 170,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: CustomPaint(
        painter: _XrayPainter(),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'معاينة تخطيطية • $date',
              style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5),
            ),
          ),
        ),
      ),
    );
  }
}

class _XrayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final arcPaint = Paint()
      ..color = const Color(0xFF94A3B8).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final upperArc = Path()
      ..moveTo(w * 0.08, h * 0.38)
      ..quadraticBezierTo(w * 0.50, h * 0.65, w * 0.92, h * 0.38);
    final lowerArc = Path()
      ..moveTo(w * 0.12, h * 0.62)
      ..quadraticBezierTo(w * 0.50, h * 0.85, w * 0.88, h * 0.62);
    canvas.drawPath(upperArc, arcPaint);
    canvas.drawPath(lowerArc, arcPaint);

    for (int i = 0; i < 12; i++) {
      final t = i / 11;
      final x = w * 0.12 + t * (w * 0.72);
      final curve = math.sin(t * math.pi) * 16;
      final highlight = i == 2 || i == 9;
      final toothPaint = Paint()
        ..color = (highlight ? const Color(0xFF38BDF8) : const Color(0xFFE2E8F0))
            .withValues(alpha: highlight ? 0.85 : 0.48);

      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, h * 0.25 + curve, 12, 26), const Radius.circular(4)),
        toothPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, h * 0.50 + curve * 0.7, 12, 26), const Radius.circular(4)),
        Paint()..color = const Color(0xFFE2E8F0).withValues(alpha: 0.42),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
