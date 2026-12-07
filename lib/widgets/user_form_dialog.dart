import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/validators.dart';
import '../models/role.dart';
import '../models/user.dart';
import '../state/user_provider.dart';

class UserFormDialog extends StatefulWidget {
  const UserFormDialog({super.key, this.existingUser});

  final AppUser? existingUser;

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _designationController;
  late String _joiningDate;
  late QmsRole _role;
  bool _obscure = true;
  bool _saving = false;

  bool get _isEdit => widget.existingUser != null;

  @override
  void initState() {
    super.initState();
    final u = widget.existingUser;
    _nameController = TextEditingController(text: u?.name ?? '');
    _emailController = TextEditingController(text: u?.email ?? '');
    _passwordController = TextEditingController();
    _designationController = TextEditingController(text: u?.designation ?? '');
    _joiningDate = u?.dateOfJoining ??
        DateFormat('yyyy-MM-dd').format(DateTime.now());
    _role = u?.role ?? QmsRole.qcInspector;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _designationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_joiningDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _joiningDate = DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final payload = <String, dynamic>{
      'name': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      if (_passwordController.text.isNotEmpty)
        'password': _passwordController.text,
      'dateOfJoining': _joiningDate,
      'role': _role.label,
      'designation': _designationController.text.trim(),
    };

    try {
      final provider = context.read<UserProvider>();
      if (_isEdit) {
        await provider.updateUser(widget.existingUser!.id, payload);
      } else {
        await provider.createUser(payload);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Edit User' : 'Add User'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'User name *'),
                validator: (v) => FormValidators.requiredText(v, 'User name'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email *'),
                validator: FormValidators.email,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: _isEdit ? 'Password (optional)' : 'Password *',
                  suffixIcon: TextButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    child: Text(_obscure ? 'Show' : 'Hide'),
                  ),
                ),
                validator: (v) =>
                    FormValidators.password(v, required: !_isEdit),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date of joining',
                    suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                  ),
                  child: Text(_joiningDate),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<QmsRole>(
                initialValue: _role,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'User role'),
                items: QmsRole.values
                    .map(
                      (r) => DropdownMenuItem(value: r, child: Text(r.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _role = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _designationController,
                decoration: const InputDecoration(labelText: 'Designation *'),
                validator: (v) =>
                    FormValidators.requiredText(v, 'Designation'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          child: Text(_isEdit ? 'Save Changes' : 'Add User'),
        ),
      ],
    );
  }
}
