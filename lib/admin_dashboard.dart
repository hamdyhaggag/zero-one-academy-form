// lib/admin_dashboard.dart
// Admin Dashboard — Zero One Academy Registration Viewer

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'firebase_service.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

// ─── Admin Colors ─────────────────────────────────────────────────────────────
class _AC {
  static const bg = Color(0xFF0F172A);
  static const surface = Color(0xFF1E293B);
  static const card = Color(0xFF263044);
  static const border = Color(0xFF334155);
  static const primary = Color(0xFF7C3AED);
  static const primaryLight = Color(0xFF9333EA);
  static const text = Color(0xFFF1F5F9);
  static const textMuted = Color(0xFF94A3B8);
  static const red = Color(0xFFEF4444);
}

// ─── Admin Entry ──────────────────────────────────────────────────────────────
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  bool _unlocked = false;
  final _pinCtrl = TextEditingController();
  bool _pinError = false;
  List<Map<String, dynamic>> _registrations = [];
  StreamSubscription<List<Map<String, dynamic>>>? _sub;
  int? _sortColumnIndex;
  bool _sortAscending = true;
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;

  static const _pin = '0101';

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 25),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: 0.0), weight: 25),
    ]).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.easeInOut));
  }

  void _startStream() {
    _sub = FirebaseService.registrationsStream().listen((list) {
      if (mounted) setState(() => _registrations = list);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _pinCtrl.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _tryPin() {
    if (_pinCtrl.text.trim() == _pin) {
      setState(() => _unlocked = true);
      _startStream();
    } else {
      setState(() => _pinError = true);
      _shakeCtrl.forward(from: 0);
      HapticFeedback.heavyImpact();
      Future.delayed(const Duration(seconds: 2),
          () => setState(() => _pinError = false));
    }
  }

  void _reload() {}
  // Stream auto-updates; reload is no-op

  void _confirmClear(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _AC.card,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: Text('حذف جميع البيانات؟',
              style: GoogleFonts.ibmPlexSansArabic(
                  color: _AC.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 18)),
          content: Text(
            'سيتم حذف جميع بيانات التسجيل من Firestore بشكل نهائي.',
            style: GoogleFonts.ibmPlexSansArabic(
                color: _AC.textMuted, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('إلغاء',
                  style: GoogleFonts.ibmPlexSansArabic(color: _AC.textMuted)),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await FirebaseService.clearAll();
              },
              child: Text('حذف',
                  style: GoogleFonts.ibmPlexSansArabic(
                      color: _AC.red, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  void _exportCsv() {
    if (_registrations.isEmpty) return;
    final header = 'الاسم,رقم الواتساب,الصف,الأيام,الوقت,سمارت فون,وقت التسجيل\n';
    final rows = _registrations.map((r) {
      final dt = _fmtDate(r['submittedAt'] as String? ?? '');
      return '"${r['fullName']}","${r['phone']}","${r['grade']}","${r['preferredDays']}","${r['preferredTime']}","${(r['hasSmartphone'] as bool? ?? false) ? "نعم" : "لا"}","$dt"';
    }).join('\n');
    final csv = '\uFEFF$header$rows'; // BOM for Excel Arabic
    final blob = html.Blob([csv], 'text/csv;charset=utf-8');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'zero_one_registrations.csv')
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  String _fmtDate(String iso) {
    if (iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }



  void _sort(int colIndex, bool asc) {
    final keys = ['fullName', 'phone', 'grade', 'preferredDays', 'preferredTime', 'hasSmartphone', 'submittedAt'];
    setState(() {
      _sortColumnIndex = colIndex;
      _sortAscending = asc;
      _registrations.sort((a, b) {
        final key = keys[colIndex];
        final va = a[key]?.toString() ?? '';
        final vb = b[key]?.toString() ?? '';
        return asc ? va.compareTo(vb) : vb.compareTo(va);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _AC.bg,
        body: _unlocked ? _buildDashboard() : _buildPinGate(),
      ),
    );
  }

  // ── PIN Gate ─────────────────────────────────────────────────────────────────
  Widget _buildPinGate() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Logo
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: _AC.surface,
                  border: Border.all(color: _AC.border),
                  boxShadow: [
                    BoxShadow(
                      color: _AC.primary.withValues(alpha: 0.3),
                      blurRadius: 30,
                      spreadRadius: 2,
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.asset('assets/images/logo.jpg',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                            child: Text('01',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 22)),
                          )),
                ),
              ),
              const SizedBox(height: 24),
              Text('لوحة الأدمن',
                  style: GoogleFonts.ibmPlexSansArabic(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: _AC.text)),
              const SizedBox(height: 8),
              Text('أدخل كود الدخول للمتابعة',
                  style: GoogleFonts.ibmPlexSansArabic(
                      fontSize: 14, color: _AC.textMuted)),
              const SizedBox(height: 36),

              // PIN input with shake
              AnimatedBuilder(
                animation: _shakeAnim,
                builder: (_, child) =>
                    Transform.translate(offset: Offset(_shakeAnim.value, 0), child: child),
                child: Container(
                  decoration: BoxDecoration(
                    color: _AC.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: _pinError ? _AC.red : _AC.border, width: 1.5),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: _pinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    style: GoogleFonts.ibmPlexSansArabic(
                        color: _AC.text, fontSize: 22, letterSpacing: 8),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '• • • •',
                      hintStyle: GoogleFonts.ibmPlexSansArabic(
                          color: _AC.textMuted, letterSpacing: 8),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _tryPin(),
                  ),
                ),
              ),

              if (_pinError)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text('كود خاطئ، حاول تاني',
                      style: GoogleFonts.ibmPlexSansArabic(
                          color: _AC.red, fontSize: 13)),
                ),

              const SizedBox(height: 20),

              // Enter button
              GestureDetector(
                onTap: _tryPin,
                child: Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF7C3AED), Color(0xFF9333EA)],
                        begin: Alignment.centerRight,
                        end: Alignment.centerLeft),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: _AC.primary.withValues(alpha: 0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      )
                    ],
                  ),
                  child: Center(
                    child: Text('دخول',
                        style: GoogleFonts.ibmPlexSansArabic(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Dashboard ────────────────────────────────────────────────────────────────
  Widget _buildDashboard() {
    final total = _registrations.length;
    final grade1 = _registrations.where((r) => (r['grade'] as String?)?.contains('أول') == true).length;
    final grade2 = _registrations.where((r) => (r['grade'] as String?)?.contains('ثاني') == true).length;
    final hasSmart = _registrations.where((r) => r['hasSmartphone'] == true).length;
    final smartPct = total == 0 ? 0 : ((hasSmart / total) * 100).round();

    return Column(
      children: [
        // ── Top Bar ────────────────────────────────────────────────────────────
        Container(
          color: _AC.surface,
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 16),
          child: Row(
            children: [
              // Logo
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: _AC.card,
                    border: Border.all(color: _AC.border)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('assets/images/logo.jpg',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                          child: Text('01',
                              style: TextStyle(
                                  color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)))),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('لوحة الأدمن',
                        style: GoogleFonts.ibmPlexSansArabic(
                            color: _AC.text,
                            fontWeight: FontWeight.w800,
                            fontSize: 18)),
                    Text('زيرو وان أكاديمي',
                        style: GoogleFonts.ibmPlexSansArabic(
                            color: _AC.textMuted, fontSize: 12)),
                  ],
                ),
              ),
              // Actions

              _iconBtn(Icons.refresh_rounded, _reload),
              const SizedBox(width: 8),
              _iconBtn(Icons.download_rounded, _exportCsv,
                  tooltip: 'تصدير CSV', color: _AC.primaryLight),
              const SizedBox(width: 8),
              _iconBtn(Icons.delete_outline_rounded,
                  () => _confirmClear(context),
                  tooltip: 'حذف الكل', color: _AC.red),
            ],
          ),
        ),

        // ── Stats Row ──────────────────────────────────────────────────────────
        Container(
          color: _AC.surface,
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
          child: Row(
            children: [
              _statCard('إجمالي الطلاب', '$total', Icons.people_rounded, _AC.primary),
              const SizedBox(width: 12),
              _statCard('الصف الأول', '$grade1', Icons.looks_one_rounded, _AC.primaryLight),
              const SizedBox(width: 12),
              _statCard('الصف الثاني', '$grade2', Icons.looks_two_rounded, const Color(0xFF3B82F6)),
              const SizedBox(width: 12),
              _statCard('سمارت فون', '$smartPct%', Icons.smartphone_rounded, const Color(0xFFF59E0B)),
            ],
          ),
        ),

        const Divider(color: _AC.border, height: 1),

        // ── Table ──────────────────────────────────────────────────────────────
        Expanded(
          child: _registrations.isEmpty
              ? _buildEmpty()
              : _buildTable(),
        ),
      ],
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('📋', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text('لا يوجد تسجيلات بعد',
              style: GoogleFonts.ibmPlexSansArabic(
                  color: _AC.textMuted, fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('اطلب من الطلاب ملء الفورم',
              style: GoogleFonts.ibmPlexSansArabic(color: _AC.textMuted, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildTable() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Theme(
          data: Theme.of(context).copyWith(
            dataTableTheme: DataTableThemeData(
              headingRowColor: WidgetStatePropertyAll(_AC.card),
              dataRowColor: WidgetStatePropertyAll(_AC.surface),
              headingTextStyle: GoogleFonts.ibmPlexSansArabic(
                  color: _AC.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13),
              dataTextStyle: GoogleFonts.ibmPlexSansArabic(
                  color: _AC.text, fontSize: 13),
              dividerThickness: 1,
              columnSpacing: 24,
              horizontalMargin: 20,
            ),
          ),
          child: DataTable(
            sortColumnIndex: _sortColumnIndex,
            sortAscending: _sortAscending,
            border: TableBorder.all(color: _AC.border, borderRadius: BorderRadius.circular(16)),
            columns: [
              DataColumn(
                label: const Text('الاسم'),
                onSort: (i, a) => _sort(i, a),
              ),
              DataColumn(
                label: const Text('رقم الواتساب 💬'),
                onSort: (i, a) => _sort(i, a),
              ),
              DataColumn(
                label: const Text('الصف'),
                onSort: (i, a) => _sort(i, a),
              ),
              DataColumn(
                label: const Text('الأيام'),
                onSort: (i, a) => _sort(i, a),
              ),
              DataColumn(
                label: const Text('الوقت'),
                onSort: (i, a) => _sort(i, a),
              ),
              DataColumn(
                label: const Text('سمارت'),
                onSort: (i, a) => _sort(i, a),
              ),
              DataColumn(
                label: const Text('وقت التسجيل'),
                onSort: (i, a) => _sort(i, a),
              ),
            ],
            rows: _registrations.asMap().entries.map((entry) {
              final i = entry.key;
              final r = entry.value;
              final phone = r['phone']?.toString() ?? '';
              final hasSmart = r['hasSmartphone'] as bool? ?? false;
              return DataRow(
                color: WidgetStatePropertyAll(
                  i.isEven ? _AC.surface : _AC.surface.withValues(alpha: 0.6),
                ),
                cells: [
                  DataCell(Text(r['fullName']?.toString() ?? '-')),
                  DataCell(
                    phone.isEmpty
                        ? const Text('-')
                        : InkWell(
                            onTap: () {
                              final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
                              final formatted = cleanPhone.startsWith('01') ? '2$cleanPhone' : cleanPhone;
                              html.window.open('https://wa.me/$formatted', '_blank');
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.chat_bubble_rounded,
                                    color: Color(0xFF22C55E), size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  phone,
                                  style: GoogleFonts.ibmPlexSansArabic(
                                    color: const Color(0xFF34D399),
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                  DataCell(Text(r['grade']?.toString() ?? '-')),
                  DataCell(Text(r['preferredDays']?.toString() ?? '-')),
                  DataCell(Text(r['preferredTime']?.toString() ?? '-')),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: hasSmart
                            ? _AC.primary.withValues(alpha: 0.15)
                            : _AC.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        hasSmart ? 'نعم ✓' : 'لا ✗',
                        style: GoogleFonts.ibmPlexSansArabic(
                          color: hasSmart ? _AC.primaryLight : _AC.red,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  DataCell(Text(_fmtDate(r['submittedAt']?.toString() ?? ''))),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _AC.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: GoogleFonts.ibmPlexSansArabic(
                        color: _AC.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 18)),
                Text(label,
                    style: GoogleFonts.ibmPlexSansArabic(
                        color: _AC.textMuted, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap,
      {String? tooltip, Color? color}) {
    return Tooltip(
      message: tooltip ?? '',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: _AC.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _AC.border),
          ),
          child: Icon(icon, color: color ?? _AC.textMuted, size: 20),
        ),
      ),
    );
  }
}
