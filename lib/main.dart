import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'crm_core.dart';

void main() {
  runApp(const TamasYarProApp());
}

class TamasYarProApp extends StatelessWidget {
  const TamasYarProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تماس‌یار پرو',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0F766E),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: SellerHomeScreen(),
      ),
    );
  }
}

class SellerHomeScreen extends StatefulWidget {
  const SellerHomeScreen({super.key});

  @override
  State<SellerHomeScreen> createState() => _SellerHomeScreenState();
}

class _SellerHomeScreenState extends State<SellerHomeScreen> {
  final _moneyFmt = NumberFormat('#,###');
  DealStage? _selectedStage;
  bool _focusOnly = false;

  final List<Customer> _customers = [
    Customer(
      id: 'c1',
      name: 'علی رضایی',
      phone: '+989121112233',
      company: 'پخش شمال',
      region: 'تهران - بازار',
      stage: DealStage.quoted,
      estimatedValue: 85000000,
      isStarred: true,
      logs: [
        InteractionLog(
          id: 'l1',
          outcome: CallOutcome.needQuote,
          summary: 'پیش‌فاکتور ۵۰ کارتن فرستاده شد؛ پیگیری قیمت عمده.',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
          nextFollowUp: DateTime.now().subtract(const Duration(hours: 1)),
        ),
      ],
    ),
    Customer(
      id: 'c2',
      name: 'مریم کاظمی',
      phone: '+989124445566',
      company: 'هایپر افق',
      region: 'کرج',
      stage: DealStage.negotiating,
      estimatedValue: 140000000,
      logs: [
        InteractionLog(
          id: 'l2',
          outcome: CallOutcome.busy,
          summary: 'روی شرایط تسویه ۳۰ روزه صحبت شد.',
          createdAt: DateTime.now().subtract(const Duration(hours: 6)),
          nextFollowUp: DateTime.now().add(const Duration(hours: 1)),
        ),
      ],
    ),
  ];

  List<Customer> get _visibleCustomers {
    return _customers.where((c) {
      if (_focusOnly && !c.isDueOrOverdue) return false;
      if (_selectedStage != null && c.stage != _selectedStage) return false;
      return true;
    }).toList();
  }

  Future<void> _launchPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _launchWhatsApp(String phone) async {
    final clean = phone.replaceAll('+', '');
    final uri = Uri.parse('https://wa.me/$clean');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openQuickLog(Customer customer) async {
    final result = await showModalBottomSheet<InteractionLog>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: QuickLogSheet(customer: customer),
      ),
    );
    if (result == null) return;

    setState(() {
      final idx = _customers.indexWhere((c) => c.id == customer.id);
      if (idx == -1) return;
      final updatedLogs = [..._customers[idx].logs, result];
      final nextStage = result.outcome == CallOutcome.won
          ? DealStage.won
          : result.outcome == CallOutcome.lost
              ? DealStage.lost
              : _customers[idx].stage;
      _customers[idx] = _customers[idx].copyWith(
        logs: updatedLogs,
        stage: nextStage,
      );
    });
  }

  void _showBackupDialog() {
    final jsonText = BackupService.exportJson(_customers);
    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('خروجی JSON (بکاپ)'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: SelectableText(jsonText, style: const TextStyle(fontSize: 12)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: jsonText));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('کپی JSON'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('بستن'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pipelineValue = _customers
        .where((c) => c.stage != DealStage.lost)
        .fold<int>(0, (sum, c) => sum + c.estimatedValue);
    final dueCount = _customers.where((c) => c.isDueOrOverdue).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تماس‌یار پرو • فروش'),
        actions: [
          IconButton(
            onPressed: _showBackupDialog,
            icon: const Icon(Icons.download_for_offline_outlined),
            tooltip: 'بکاپ JSON',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    title: 'ارزش قیف فروش',
                    value: '${_moneyFmt.format(pipelineValue)} ریال',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(
                    title: 'پیگیری فوری',
                    value: '$dueCount مشتری',
                    highlighted: dueCount > 0,
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Focus Mode'),
                  selected: _focusOnly,
                  onSelected: (v) => setState(() => _focusOnly = v),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('همه'),
                  selected: _selectedStage == null,
                  onSelected: (_) => setState(() => _selectedStage = null),
                ),
                ...DealStage.values.map(
                  (stage) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(stage.faLabel),
                      selected: _selectedStage == stage,
                      onSelected: (_) => setState(() => _selectedStage = stage),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: _visibleCustomers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final c = _visibleCustomers[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${c.name} • ${c.company}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            if (c.isDueOrOverdue)
                              const Chip(label: Text('فوری')),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${c.stage.faLabel} | ${_moneyFmt.format(c.estimatedValue)} ریال | ${c.region}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (c.lastLog != null) ...[
                          const SizedBox(height: 8),
                          Text('آخرین ثبت: ${c.lastLog!.summary}'),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: () => _launchPhone(c.phone),
                              icon: const Icon(Icons.call, size: 18),
                              label: const Text('تماس'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => _launchWhatsApp(c.phone),
                              icon: const Icon(Icons.chat, size: 18),
                              label: const Text('واتساپ'),
                            ),
                            const Spacer(),
                            IconButton.filled(
                              onPressed: () => _openQuickLog(c),
                              icon: const Icon(Icons.bolt),
                              tooltip: 'ثبت سریع',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final bool highlighted;

  const _MetricCard({
    required this.title,
    required this.value,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlighted ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

class QuickLogSheet extends StatefulWidget {
  final Customer customer;

  const QuickLogSheet({super.key, required this.customer});

  @override
  State<QuickLogSheet> createState() => _QuickLogSheetState();
}

class _QuickLogSheetState extends State<QuickLogSheet> {
  CallOutcome _outcome = CallOutcome.needQuote;
  int _followUpHours = 48;
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  String _outcomeLabel(CallOutcome o) {
    switch (o) {
      case CallOutcome.noAnswer:
        return 'پاسخ نداد';
      case CallOutcome.busy:
        return 'مشغول';
      case CallOutcome.needQuote:
        return 'نیاز به قیمت';
      case CallOutcome.won:
        return 'خرید قطعی';
      case CallOutcome.lost:
        return 'رد شد';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ثبت سریع تماس • ${widget.customer.name}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CallOutcome.values.map((o) {
                return ChoiceChip(
                  label: Text(_outcomeLabel(o)),
                  selected: _outcome == o,
                  onSelected: (_) {
                    setState(() {
                      _outcome = o;
                      if (o == CallOutcome.busy) _followUpHours = 2;
                      if (o == CallOutcome.noAnswer) _followUpHours = 24;
                      if (o == CallOutcome.needQuote) _followUpHours = 48;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'یادداشت ۱ خطی (اختیاری)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('پیگیری بعدی:'),
                const SizedBox(width: 10),
                DropdownButton<int>(
                  value: _followUpHours,
                  items: const [
                    DropdownMenuItem(value: 2, child: Text('+۲ ساعت')),
                    DropdownMenuItem(value: 24, child: Text('فردا')),
                    DropdownMenuItem(value: 48, child: Text('۴۸ ساعت بعد')),
                    DropdownMenuItem(value: 168, child: Text('هفته آینده')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _followUpHours = v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final summary = _noteCtrl.text.trim().isEmpty
                      ? _outcomeLabel(_outcome)
                      : _noteCtrl.text.trim();
                  final log = InteractionLog(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    outcome: _outcome,
                    summary: summary,
                    createdAt: DateTime.now(),
                    nextFollowUp: (_outcome == CallOutcome.won || _outcome == CallOutcome.lost)
                        ? null
                        : DateTime.now().add(Duration(hours: _followUpHours)),
                  );
                  Navigator.pop(context, log);
                },
                child: const Text('ذخیره و به‌روزرسانی قیف'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

