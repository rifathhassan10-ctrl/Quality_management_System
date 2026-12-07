import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../config/validators.dart';
import '../models/iir_report.dart';
import '../models/task.dart';
import '../state/auth_provider.dart';
import '../state/task_provider.dart';
import '../widgets/status_badge.dart';
import 'barcode_scanner_screen.dart';

class IirScreen extends StatefulWidget {
  const IirScreen({super.key, required this.task});

  final InspectionTask task;

  @override
  State<IirScreen> createState() => _IirScreenState();
}

class _IirScreenState extends State<IirScreen> {
  final _formKey = GlobalKey<FormState>();
  late IirReport _report;
  late TextEditingController _serialController;
  late TextEditingController _sampledController;
  late TextEditingController _acceptedController;
  late TextEditingController _rejectedController;
  late TextEditingController _remarksController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.task.iirReport;
    _report = existing != null
        ? IirReport.fromJson(existing.toJson())
        : IirReport(
            taskId: widget.task.id,
            deviceSerialNumber: widget.task.serialNumber ?? '',
            inspectionDate: DateFormat('yyyy-MM-dd').format(DateTime.now()),
            sampledQty: widget.task.receivedQty ?? 1,
            acceptedQty: widget.task.receivedQty ?? 1,
            rejectedQty: 0,
            disposition: 'Accepted',
          );
    if (_report.deviceSerialNumber.isEmpty &&
        (widget.task.serialNumber?.isNotEmpty ?? false)) {
      _report.deviceSerialNumber = widget.task.serialNumber!;
    }
    _serialController =
        TextEditingController(text: _report.deviceSerialNumber);
    _sampledController =
        TextEditingController(text: '${_report.sampledQty}');
    _acceptedController =
        TextEditingController(text: '${_report.acceptedQty}');
    _rejectedController =
        TextEditingController(text: '${_report.rejectedQty}');
    _remarksController = TextEditingController(text: _report.remarks);
  }

  @override
  void dispose() {
    _serialController.dispose();
    _sampledController.dispose();
    _acceptedController.dispose();
    _rejectedController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  bool get _hasUnsavedParam => _report.parameters.any((p) => !p.isSaved);

  Future<void> _scanDeviceBarcode() async {
    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => BarcodeScannerScreen(
          title: 'Scan ${widget.task.subCategory} Barcode',
          fieldLabel: 'Serial / Unit Number',
        ),
      ),
    );
    if (scanned != null && mounted) {
      setState(() {
        _serialController.text = scanned;
        _report.deviceSerialNumber = scanned;
      });
    }
  }

  void _addParameter() {
    if (_hasUnsavedParam) return;
    setState(() {
      _report.parameters.add(
        IirParameterRow(
          id: 'p-${DateTime.now().microsecondsSinceEpoch}',
          parameter: AppConfig.iirParameters.first,
          instrument: AppConfig.iirInstruments.first,
          uom: AppConfig.iirUoms.first,
          isSaved: false,
        ),
      );
    });
  }

  Future<void> _pickInspectionDate() async {
    final initial =
        DateTime.tryParse(_report.inspectionDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _report.inspectionDate = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _save({String? nextStatus}) async {
    if (widget.task.isDeviceInspection &&
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    _report.deviceSerialNumber = _serialController.text.trim();
    _report.sampledQty = int.tryParse(_sampledController.text.trim()) ?? 1;
    _report.acceptedQty = int.tryParse(_acceptedController.text.trim()) ?? 0;
    _report.rejectedQty = int.tryParse(_rejectedController.text.trim()) ?? 0;
    _report.remarks = _remarksController.text.trim();

    setState(() => _saving = true);
    try {
      await context.read<TaskProvider>().saveIir(
            taskId: widget.task.id,
            report: _report,
            nextStatus: nextStatus,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextStatus == 'Complete'
                ? 'IIR completed successfully'
                : nextStatus == 'Review'
                    ? 'IIR sent to Review'
                    : 'IIR draft saved',
          ),
        ),
      );
      if (nextStatus != null) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save IIR: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final currentUser = context.watch<AuthProvider>().currentUser;
    final sampled = int.tryParse(_sampledController.text.trim()) ?? 0;
    final accepted = int.tryParse(_acceptedController.text.trim()) ?? 0;
    final rejected = int.tryParse(_rejectedController.text.trim()) ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text('Inspection Report (${task.taskCode})'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusBadge(
                          label: task.taskCode,
                          backgroundColor: const Color(0xFFF1F5F9),
                          foregroundColor: AppTheme.textPrimary,
                        ),
                        StatusBadge.priority(task.priority),
                        StatusBadge.taskStatus(task.status),
                        StatusBadge(
                          label: task.subCategory.isNotEmpty
                              ? '${task.category} · ${task.subCategory}'
                              : task.category,
                          backgroundColor: const Color(0xFFEEF2FF),
                          foregroundColor: AppTheme.indigoDark,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      task.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _MetaGrid(
                      items: [
                        (
                          'Inspector',
                          task.assignedToName ?? currentUser?.name ?? '-'
                        ),
                        ('Assigned By', task.assignedByName ?? '-'),
                        ('IIR Reference', task.reference),
                        if (task.isDeviceInspection) ...[
                          ('Device Model', task.deviceModel ?? '-'),
                          ('Test Rig ID', task.testRigId ?? '-'),
                          ('Device Stage', task.deviceStage ?? '-'),
                        ] else ...[
                          ('Part Name', task.partName ?? '-'),
                          ('Vendor Name', task.vendorName ?? '-'),
                          ('Received Qty', '${task.receivedQty ?? '-'}'),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (task.isDeviceInspection) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${task.subCategory} — Device Identifier',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _serialController,
                        decoration: InputDecoration(
                          labelText: 'Serial / Unit Number *',
                          hintText: 'Scan barcode or enter unit serial',
                          suffixIcon: IconButton(
                            tooltip: 'Scan Barcode',
                            onPressed: _scanDeviceBarcode,
                            icon: const Icon(
                              Icons.qr_code_scanner,
                              color: AppTheme.indigoAccent,
                            ),
                          ),
                        ),
                        validator: (v) => FormValidators.deviceIdentifier(v),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _scanDeviceBarcode,
                        icon: const Icon(Icons.qr_code_scanner, size: 18),
                        label: Text('Scan ${task.subCategory} Barcode'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Parameters',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _hasUnsavedParam ? null : _addParameter,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Parameter'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_report.parameters.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No parameters added yet. Tap "+ Add Parameter" to record inspection measurements.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
              )
            else
              for (int i = 0; i < _report.parameters.length; i++)
                _ParameterCard(
                  index: i,
                  row: _report.parameters[i],
                  onChanged: () => setState(() {}),
                  onRemove: () => setState(() {
                    _report.parameters.removeAt(i);
                  }),
                ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        const Text(
                          'Lot Disposition & Sign-Off',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        StatusBadge(
                          label: '${accepted + rejected} / $sampled accounted',
                          backgroundColor: const Color(0xFFDCFCE7),
                          foregroundColor: AppTheme.greenSuccess,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: _pickInspectionDate,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Inspection Date',
                          suffixIcon:
                              Icon(Icons.calendar_today_outlined, size: 18),
                        ),
                        child: Text(_report.inspectionDate),
                      ),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final sampledField = TextFormField(
                          controller: _sampledController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Sampled Qty *',
                          ),
                          onChanged: (_) => setState(() {}),
                        );
                        final acceptedField = TextFormField(
                          controller: _acceptedController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Accepted Qty *',
                          ),
                          onChanged: (_) => setState(() {}),
                        );
                        final rejectedField = TextFormField(
                          controller: _rejectedController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Rejected Qty *',
                          ),
                          onChanged: (_) => setState(() {}),
                        );

                        if (constraints.maxWidth < 380) {
                          return Column(
                            children: [
                              sampledField,
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(child: acceptedField),
                                  const SizedBox(width: 10),
                                  Expanded(child: rejectedField),
                                ],
                              ),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: sampledField),
                            const SizedBox(width: 10),
                            Expanded(child: acceptedField),
                            const SizedBox(width: 10),
                            Expanded(child: rejectedField),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: AppConfig.dispositions
                              .contains(_report.disposition)
                          ? _report.disposition
                          : AppConfig.dispositions.first,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Disposition'),
                      items: AppConfig.dispositions
                          .map(
                            (d) => DropdownMenuItem(
                              value: d,
                              child: Text(d, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _report.disposition = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _remarksController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Inspector Remarks',
                        hintText:
                            'Deviations, NCR reference, calibration IDs, or release notes...',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton(
                  onPressed: _saving ? null : () => _save(),
                  child: const Text('Save Draft'),
                ),
                OutlinedButton(
                  onPressed:
                      _saving ? null : () => _save(nextStatus: 'Review'),
                  child: const Text('Send to Review'),
                ),
                ElevatedButton.icon(
                  onPressed:
                      _saving ? null : () => _save(nextStatus: 'Complete'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.greenSuccess,
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Complete IIR'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaGrid extends StatelessWidget {
  const _MetaGrid({required this.items});
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 10,
      children: items
          .map(
            (item) => SizedBox(
              width: 150,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.$1,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.$2,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _ParameterCard extends StatelessWidget {
  const _ParameterCard({
    required this.index,
    required this.row,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final IirParameterRow row;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final rowNum = (index + 1).toString().padLeft(2, '0');
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Parameter #$rowNum',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.indigoDark,
                  ),
                ),
                Row(
                  children: [
                    if (!row.isSaved)
                      TextButton(
                        onPressed: row.isComplete
                            ? () {
                                row.isSaved = true;
                                onChanged();
                              }
                            : null,
                        child: const Text('Done'),
                      )
                    else
                      TextButton(
                        onPressed: () {
                          row.isSaved = false;
                          onChanged();
                        },
                        child: const Text('Edit'),
                      ),
                    IconButton(
                      tooltip: 'Remove parameter',
                      onPressed: onRemove,
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppTheme.redDanger,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: AppConfig.iirParameters.contains(row.parameter)
                  ? row.parameter
                  : AppConfig.iirParameters.first,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Parameter'),
              items: AppConfig.iirParameters
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  row.parameter = v;
                  onChanged();
                }
              },
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final specField = TextFormField(
                  initialValue: row.spec,
                  decoration: const InputDecoration(labelText: 'Spec'),
                  onChanged: (v) => row.spec = v,
                );
                final minField = TextFormField(
                  initialValue: row.minVal,
                  decoration: const InputDecoration(labelText: 'Min'),
                  onChanged: (v) => row.minVal = v,
                );
                final maxField = TextFormField(
                  initialValue: row.maxVal,
                  decoration: const InputDecoration(labelText: 'Max'),
                  onChanged: (v) => row.maxVal = v,
                );
                final nominalField = TextFormField(
                  initialValue: row.nominal,
                  decoration: const InputDecoration(labelText: 'Nominal'),
                  onChanged: (v) => row.nominal = v,
                );

                if (constraints.maxWidth < 460) {
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: specField),
                          const SizedBox(width: 8),
                          Expanded(child: nominalField),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: minField),
                          const SizedBox(width: 8),
                          Expanded(child: maxField),
                        ],
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: specField),
                    const SizedBox(width: 8),
                    Expanded(child: minField),
                    const SizedBox(width: 8),
                    Expanded(child: maxField),
                    const SizedBox(width: 8),
                    Expanded(child: nominalField),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final instrumentField = DropdownButtonFormField<String>(
                  initialValue:
                      AppConfig.iirInstruments.contains(row.instrument)
                          ? row.instrument
                          : AppConfig.iirInstruments.first,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Instrument'),
                  items: AppConfig.iirInstruments
                      .map((ins) =>
                          DropdownMenuItem(value: ins, child: Text(ins)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      row.instrument = v;
                      onChanged();
                    }
                  },
                );
                final uomField = DropdownButtonFormField<String>(
                  initialValue: AppConfig.iirUoms.contains(row.uom)
                      ? row.uom
                      : AppConfig.iirUoms.first,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'UOM'),
                  items: AppConfig.iirUoms
                      .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      row.uom = v;
                      onChanged();
                    }
                  },
                );

                if (constraints.maxWidth < 400) {
                  return Column(
                    children: [
                      instrumentField,
                      const SizedBox(height: 10),
                      uomField,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(flex: 2, child: instrumentField),
                    const SizedBox(width: 10),
                    Expanded(child: uomField),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'Samples (${row.sampleCount}):',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                IconButton(
                  onPressed: row.sampleCount > 1
                      ? () {
                          row.resizeObservations(row.sampleCount - 1);
                          onChanged();
                        }
                      : null,
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                ),
                IconButton(
                  onPressed: row.sampleCount < 20
                      ? () {
                          row.resizeObservations(row.sampleCount + 1);
                          onChanged();
                        }
                      : null,
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(row.sampleCount, (sIdx) {
                return SizedBox(
                  width: 84,
                  child: TextFormField(
                    initialValue: row.observations[sIdx],
                    decoration: InputDecoration(
                      labelText: 'S${sIdx + 1}',
                      isDense: true,
                    ),
                    onChanged: (v) => row.observations[sIdx] = v,
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
