import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../config/validators.dart';
import '../core/storage/local_storage_service.dart';
import '../models/user.dart';
import '../state/auth_provider.dart';
import '../state/task_provider.dart';
import '../state/user_provider.dart';
import '../widgets/animated_app_background.dart';
import '../widgets/motion_widgets.dart';
import 'barcode_scanner_screen.dart';

/// 3-Step Create Inspection Task Wizard matching the Qualiflow web modal:
/// 1. Category -> 2. Sub-category -> 3. Task Form (with Barcode Scanner for Device Inspection).
class CreateTaskWizardScreen extends StatefulWidget {
  const CreateTaskWizardScreen({super.key});

  @override
  State<CreateTaskWizardScreen> createState() => _CreateTaskWizardScreenState();
}

class _CreateTaskWizardScreenState extends State<CreateTaskWizardScreen> {
  int _step = 0; // 0: Category, 1: Sub-category, 2: Task Form
  int _stepDirection = 1; // 1 = forward, -1 = back
  String _selectedCategory = 'Device Inspection';
  String _selectedSubCategory = 'Intermediate QC';
  bool _savedLocallyVisible = false;
  bool _submittedVisible = false;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _deviceModelController = TextEditingController();
  final _serialNumberController = TextEditingController();
  final _firmwareController = TextEditingController();
  final _testRigController = TextEditingController();
  final _partNameController = TextEditingController();
  final _vendorNameController = TextEditingController();
  final _receivedQtyController = TextEditingController(text: '100');
  final _taskCodeController = TextEditingController();
  final _notesController = TextEditingController();

  String _deviceStage = 'Final Functional QC';
  String? _assignedToId;
  String _dueDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
  String _priority = 'Medium';
  bool _submitting = false;
  bool _hasUnsavedChanges = false;
  bool _draftHandledOnPop = false;
  late final LocalStorageService _storage;
  String? _userScope;

  @override
  void initState() {
    super.initState();
    _storage = context.read<LocalStorageService>();
    final auth = context.read<AuthProvider>();
    final currentUser = auth.currentUser;
    final allowedCats = auth.permissions.allowedCreateCategories;
    if (allowedCats.isNotEmpty && !allowedCats.contains(_selectedCategory)) {
      _selectedCategory = allowedCats.first;
      final subs =
          AppConfig.subCategoriesByCategory[_selectedCategory] ?? const [];
      _selectedSubCategory = subs.isNotEmpty ? subs.first : '';
    }
    _userScope = currentUser?.email;
    final users = context.read<UserProvider>().users;
    if (users.isNotEmpty) {
      _assignedToId = users.first.id;
    } else {
      _assignedToId = currentUser?.id;
    }
    _attachChangeListeners();
    _restoreDraft();
  }

  void _attachChangeListeners() {
    for (final c in [
      _titleController,
      _deviceModelController,
      _serialNumberController,
      _firmwareController,
      _testRigController,
      _partNameController,
      _vendorNameController,
      _receivedQtyController,
      _taskCodeController,
      _notesController,
    ]) {
      c.addListener(_markDirty);
    }
  }

  void _markDirty() {
    if (!_hasUnsavedChanges && mounted) {
      setState(() => _hasUnsavedChanges = true);
    }
  }

  Map<String, dynamic> _buildDraftMap() {
    return {
      'step': _step,
      'category': _selectedCategory,
      'subCategory': _selectedSubCategory,
      'title': _titleController.text,
      'deviceModel': _deviceModelController.text,
      'serialNumber': _serialNumberController.text,
      'firmware': _firmwareController.text,
      'testRig': _testRigController.text,
      'partName': _partNameController.text,
      'vendorName': _vendorNameController.text,
      'receivedQty': _receivedQtyController.text,
      'taskCode': _taskCodeController.text,
      'notes': _notesController.text,
      'deviceStage': _deviceStage,
      'assignedToId': _assignedToId,
      'dueDate': _dueDate,
      'priority': _priority,
    };
  }

  Future<void> _restoreDraft() async {
    final draft = await _storage.readCreateTaskDraft(userScope: _userScope);
    if (draft == null || !mounted) return;
    setState(() {
      _step = (draft['step'] as num?)?.toInt() ?? 0;
      _selectedCategory =
          draft['category']?.toString() ?? _selectedCategory;
      _selectedSubCategory =
          draft['subCategory']?.toString() ?? _selectedSubCategory;
      _titleController.text = draft['title']?.toString() ?? '';
      _deviceModelController.text = draft['deviceModel']?.toString() ?? '';
      _serialNumberController.text = draft['serialNumber']?.toString() ?? '';
      _firmwareController.text = draft['firmware']?.toString() ?? '';
      _testRigController.text = draft['testRig']?.toString() ?? '';
      _partNameController.text = draft['partName']?.toString() ?? '';
      _vendorNameController.text = draft['vendorName']?.toString() ?? '';
      _receivedQtyController.text =
          draft['receivedQty']?.toString() ?? '100';
      _taskCodeController.text = draft['taskCode']?.toString() ?? '';
      _notesController.text = draft['notes']?.toString() ?? '';
      _deviceStage = draft['deviceStage']?.toString() ?? _deviceStage;
      _assignedToId = draft['assignedToId']?.toString() ?? _assignedToId;
      _dueDate = draft['dueDate']?.toString() ?? _dueDate;
      _priority = draft['priority']?.toString() ?? _priority;
      _hasUnsavedChanges = true;
    });
  }

  Future<void> _saveDraftLocally({String message = 'Saved locally'}) async {
    await _storage.saveCreateTaskDraft(
      _buildDraftMap(),
      userScope: _userScope,
    );
    if (!mounted) return;
    setState(() => _savedLocallyVisible = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _goToStep(int target) {
    if (_step == target) return;
    setState(() {
      _stepDirection = target >= _step ? 1 : -1;
      _step = target;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _deviceModelController.dispose();
    _serialNumberController.dispose();
    _firmwareController.dispose();
    _testRigController.dispose();
    _partNameController.dispose();
    _vendorNameController.dispose();
    _receivedQtyController.dispose();
    _taskCodeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _scanBarcode() async {
    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => BarcodeScannerScreen(
          title: 'Scan $_selectedSubCategory Barcode',
          fieldLabel: 'Serial / Unit Number',
        ),
      ),
    );
    if (scanned != null && mounted) {
      setState(() {
        _serialNumberController.text = scanned;
      });
    }
  }

  Future<void> _pickDueDate() async {
    final initial = DateTime.tryParse(_dueDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _dueDate = DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);

    final users = context.read<UserProvider>().users;
    final currentUser = context.read<AuthProvider>().currentUser;
    final assignee = users.where((u) => u.id == _assignedToId).firstOrNull ??
        currentUser;

    final isDevice = _selectedCategory == 'Device Inspection';
    final details = isDevice
        ? <String, dynamic>{
            'deviceModel': _deviceModelController.text.trim(),
            'serialNumber': _serialNumberController.text.trim(),
            if (_firmwareController.text.trim().isNotEmpty)
              'firmwareVersion': _firmwareController.text.trim(),
            'testRigId': _testRigController.text.trim(),
            'deviceStage': _deviceStage,
          }
        : <String, dynamic>{
            'partName': _partNameController.text.trim(),
            'vendorName': _vendorNameController.text.trim(),
            'receivedQty': _receivedQtyController.text.trim(),
          };

    final payload = <String, dynamic>{
      'title': _titleController.text.trim(),
      'category': _selectedCategory,
      'subCategory': _selectedSubCategory,
      'priority': _priority,
      'dueDate': _dueDate,
      if (_taskCodeController.text.trim().isNotEmpty)
        'taskCode': _taskCodeController.text.trim(),
      'description': _notesController.text.trim(),
      if (assignee != null) ...{
        'assignedTo': assignee.name,
        'assignedToEmail': assignee.email,
      },
      if (currentUser != null) ...{
        'assignedBy': currentUser.email,
        'assignedByName': currentUser.name,
      },
      'details': details,
    };

    try {
      await context.read<TaskProvider>().createTask(payload);
      await _storage.clearCreateTaskDraft(userScope: _userScope);
      _hasUnsavedChanges = false;
      _draftHandledOnPop = true;
      if (!mounted) return;
      setState(() {
        _savedLocallyVisible = false;
        _submittedVisible = true;
      });
      final pause = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 300);
      if (pause > Duration.zero) {
        await Future.delayed(pause);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      await _saveDraftLocally(
        message: 'Saved locally — submit when online ($e)',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasUnsavedChanges || _draftHandledOnPop || _submitting,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _draftHandledOnPop) return;
        _draftHandledOnPop = true;
        final navigator = Navigator.of(context);
        await _saveDraftLocally();
        if (mounted) navigator.pop();
      },
      child: AnimatedAppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: const Text('Create Inspection Task'),
            actions: [
              if (_submittedVisible)
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Center(child: AnimatedSubmittedBadge()),
                )
              else
                AnimatedOpacity(
                  opacity: _savedLocallyVisible ? 1.0 : 0.0,
                  duration: AppMotion.resolve(context, AppMotion.normal),
                  child: IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Local draft',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              _WizardStepper(currentStep: _step),
              const Divider(height: 1),
              Expanded(
                child: AnimatedSwitcher(
                  duration: AppMotion.resolve(context, AppMotion.normal),
                  transitionBuilder: (child, animation) {
                    if (MediaQuery.disableAnimationsOf(context)) {
                      return child;
                    }
                    final isIncoming = child.key == ValueKey(_step);
                    final offset = isIncoming
                        ? Offset(0.08 * _stepDirection, 0)
                        : Offset(-0.08 * _stepDirection, 0);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: offset,
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        child: child,
                      ),
                    );
                  },
                  child: SingleChildScrollView(
                    key: ValueKey(_step),
                    padding: const EdgeInsets.all(16),
                    child: switch (_step) {
                      0 => _buildCategoryStep(),
                      1 => _buildSubCategoryStep(),
                      _ => _buildFormStep(),
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryStep() {
    final allowedCats = context.select<AuthProvider, List<String>>(
      (a) => a.permissions.allowedCreateCategories,
    );
    const allCategories = [
      (
        key: 'Inward Inspection',
        title: 'Inward Inspection (IIR)',
        desc: 'Incoming raw material, lot sampling & CoA checks',
        icon: Icons.inventory_2_outlined,
      ),
      (
        key: 'Device Inspection',
        title: 'Device Inspection (FIR)',
        desc: 'Device assembly verification, functional & safety QC',
        icon: Icons.memory_outlined,
      ),
      (
        key: 'Vendor-line Inspection',
        title: 'Vendor - line QC (VIR)',
        desc: 'Supplier production line & pre-dispatch inspection',
        icon: Icons.factory_outlined,
      ),
    ];
    final categories = allCategories
        .where((c) => allowedCats.isEmpty || allowedCats.contains(c.key))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '1. Select Task Category',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        for (final cat in categories)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                backgroundColor: AppTheme.indigoAccent.withValues(alpha: 0.12),
                child: Icon(cat.icon, color: AppTheme.indigoAccent),
              ),
              title: Text(
                cat.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(cat.desc),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                final subs =
                    AppConfig.subCategoriesByCategory[cat.key] ?? const [];
                setState(() {
                  _selectedCategory = cat.key;
                  _selectedSubCategory = subs.isNotEmpty ? subs.first : '';
                  _stepDirection = 1;
                  _step = 1;
                });
              },
            ),
          ),
      ],
    );
  }

  Widget _buildSubCategoryStep() {
    final subs =
        AppConfig.subCategoriesByCategory[_selectedCategory] ?? const [];
    const deviceSubDescs = {
      'Intermediate QC':
          'In-process assembly verification, torque & mid-line build checks',
      'Final QC':
          'End-of-line calibration, functional testing, firmware & burn-in',
      'Final Visual Inspection':
          'Cosmetic finish, labeling, serialization & dispatch readiness',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '2. Select Sub-category',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            TextButton(
              onPressed: () => _goToStep(0),
              child: const Text('Switch Category'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final sub in subs)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              title: Text(
                sub,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15.5,
                ),
              ),
              subtitle: deviceSubDescs.containsKey(sub)
                  ? Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(deviceSubDescs[sub]!),
                    )
                  : null,
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                setState(() {
                  _selectedSubCategory = sub;
                  if (sub == 'Intermediate QC') {
                    _deviceStage = 'In-Process Assembly';
                  } else if (sub == 'Final QC') {
                    _deviceStage = 'Final Functional QC';
                  }
                  _stepDirection = 1;
                  _step = 2;
                });
              },
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _goToStep(0),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Back'),
        ),
      ],
    );
  }

  Widget _buildFormStep() {
    final isDevice = _selectedCategory == 'Device Inspection';
    final users = context.select<UserProvider, List<AppUser>>((u) => u.users);
    final currentUser =
        context.select<AuthProvider, AppUser?>((a) => a.currentUser);
    final assigneeOptions = users.isNotEmpty
        ? users
        : [if (currentUser != null) currentUser];

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '3. Task Form — $_selectedSubCategory',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Task Title *'),
            validator: (v) => FormValidators.requiredText(v, 'Task Title'),
          ),
          const SizedBox(height: 14),
          if (isDevice) ...[
            TextFormField(
              controller: _deviceModelController,
              decoration: const InputDecoration(labelText: 'Device Model *'),
              validator: (v) => FormValidators.requiredText(v, 'Device Model'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _serialNumberController,
              decoration: InputDecoration(
                labelText: 'Serial / Unit Number *',
                hintText: 'Scan barcode or enter unit serial',
                suffixIcon: IconButton(
                  tooltip: 'Scan Barcode',
                  onPressed: _scanBarcode,
                  icon: const Icon(
                    Icons.qr_code_scanner,
                    color: AppTheme.indigoAccent,
                  ),
                ),
              ),
              validator: (v) => FormValidators.deviceIdentifier(v),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _scanBarcode,
                icon: const Icon(Icons.qr_code_scanner, size: 18),
                label: Text('Scan $_selectedSubCategory Barcode'),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _firmwareController,
              decoration: const InputDecoration(
                labelText: 'Firmware / Build Version',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _testRigController,
              decoration: const InputDecoration(
                labelText: 'Test Rig / Calibration ID *',
              ),
              validator: (v) =>
                  FormValidators.requiredText(v, 'Test Rig / Calibration ID'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _deviceStage,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Device Stage'),
              items: AppConfig.deviceStages
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Text(s, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _deviceStage = v);
              },
            ),
          ] else ...[
            TextFormField(
              controller: _partNameController,
              decoration: const InputDecoration(labelText: 'Part Name *'),
              validator: (v) => FormValidators.requiredText(v, 'Part Name'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _vendorNameController,
              decoration: const InputDecoration(labelText: 'Vendor Name *'),
              validator: (v) => FormValidators.requiredText(v, 'Vendor Name'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _receivedQtyController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Received Qty *'),
              validator: (v) => FormValidators.positiveInt(v, 'Received Qty'),
            ),
          ],
          const SizedBox(height: 14),
          if (assigneeOptions.isNotEmpty)
            DropdownButtonFormField<String>(
              initialValue: assigneeOptions.any((u) => u.id == _assignedToId)
                  ? _assignedToId
                  : assigneeOptions.first.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Assigned To'),
              items: assigneeOptions
                  .map(
                    (u) => DropdownMenuItem(
                      value: u.id,
                      child: Text(
                        '${u.name} (${u.role.label})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _assignedToId = v),
            ),
          const SizedBox(height: 14),
          InkWell(
            onTap: _pickDueDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Due Date',
                suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
              ),
              child: Text(_dueDate),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _taskCodeController,
            decoration: const InputDecoration(
              labelText: 'Task Code (optional)',
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Priority Level',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: AppConfig.priorityLevels.map((level) {
              return ChoiceChip(
                label: Text(level),
                selected: _priority == level,
                onSelected: (_) => setState(() => _priority = level),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _notesController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Inspection Notes / Scope',
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _submitting ? null : () => _goToStep(1),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: PressScale(
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              isDevice
                                  ? 'Create Device Inspection Task'
                                  : 'Create Inspection Task',
                              maxLines: 1,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WizardStepper extends StatelessWidget {
  const _WizardStepper({required this.currentStep});
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    const labels = ['1. Category', '2. Sub-category', '3. Task Form'];
    return Container(
      color: AppTheme.cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = i == currentStep;
          final done = i < currentStep;
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              decoration: BoxDecoration(
                color: active
                    ? AppTheme.indigoAccent.withValues(alpha: 0.12)
                    : (done
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFF1F5F9)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  labels[i],
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? AppTheme.indigoAccent
                        : (done
                            ? AppTheme.greenSuccess
                            : AppTheme.textSecondary),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
