// lib/presentation/screens/account/edit_profile_screen.dart
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

const _defaultAvatarSeeds = [
  'felix',
  'riley',
  'alex',
  'sam',
  'jordan',
  'casey',
  'taylor',
  'morgan',
  'avery',
  'quinn',
  'cosmic',
  'nova',
  'luna',
  'solar',
  'aurora',
  'pixel',
  'byte',
  'chip',
  'dash',
  'zap',
];

String _avatarUrl(String seed) =>
    'https://api.dicebear.com/7.x/adventurer/png?seed=$seed&size=128&backgroundColor=b6e3f4,c0aede,d1d4f9,ffdfbf,ffd5dc';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  DateTime? _birthDate;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _selectedAvatarUrl;
  File? _pickedFile;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final user = ref.read(authProvider).value;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    _displayNameController.text = user.displayName;
    _selectedAvatarUrl = user.photoUrl;

    if (user.isClient) {
      final doc = await getIt<FirebaseFirestore>()
          .collection('clients')
          .doc(user.id)
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _firstNameController.text = data['first_name'] ?? '';
        _lastNameController.text = data['last_name'] ?? '';
        _phoneController.text = data['phone'] ?? '';
        if (data['birth_date'] != null) {
          _birthDate = DateTime.tryParse(data['birth_date']);
        }
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() {
        _pickedFile = File(picked.path);
        _selectedAvatarUrl = null;
      });
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Gap(8),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Tomar una foto'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Elegir de la galería'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            const Gap(8),
          ],
        ),
      ),
    );
  }

  Future<void> _selectBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: Theme.of(context).colorScheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _birthDate = picked);
    }
  }

  Future<String?> _uploadPhoto(String uid) async {
    if (_pickedFile == null) return null;
    final ref = FirebaseStorage.instance
        .ref()
        .child('profile_photos')
        .child('$uid.jpg');
    await ref.putFile(
      _pickedFile!,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return ref.getDownloadURL();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(authProvider).value;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      String? photoUrl = _selectedAvatarUrl;
      if (_pickedFile != null) {
        photoUrl = await _uploadPhoto(user.id);
      }

      final data = <String, dynamic>{
        'display_name': _displayNameController.text.trim(),
      };

      if (user.isClient) {
        data['first_name'] = _firstNameController.text.trim();
        data['last_name'] = _lastNameController.text.trim();
        data['phone'] = _phoneController.text.trim();
        if (_birthDate != null) {
          data['birth_date'] = _birthDate!.toUtc().toIso8601String();
        }
      }

      await ref
          .read(authProvider.notifier)
          .updateUserProfile(uid: user.id, data: data, photoUrl: photoUrl);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Perfil actualizado exitosamente'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final user = ref.watch(authProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Editar Perfil',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (!_isLoading)
            _isSaving
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : TextButton(
                    onPressed: _save,
                    child: const Text(
                      'Guardar',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                children: [
                  // ── Avatar Preview ──
                  Center(
                    child: Stack(
                      children: [
                        Hero(
                          tag: 'profile_avatar',
                          child: CircleAvatar(
                            radius: 64,
                            backgroundColor: cs.primaryContainer,
                            backgroundImage: _pickedFile != null
                                ? FileImage(_pickedFile!) as ImageProvider
                                : (_selectedAvatarUrl != null
                                      ? CachedNetworkImageProvider(
                                          _selectedAvatarUrl!,
                                        )
                                      : null),
                            child:
                                (_pickedFile == null &&
                                    _selectedAvatarUrl == null)
                                ? Text(
                                    user?.displayName.isNotEmpty == true
                                        ? user!.displayName[0].toUpperCase()
                                        : '?',
                                    style: theme.textTheme.displayMedium
                                        ?.copyWith(color: cs.primary),
                                  )
                                : null,
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 4,
                          child: GestureDetector(
                            onTap: _showImageSourceSheet,
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: cs.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: cs.surface, width: 3),
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Gap(40),

                  // ── Form Fields ──
                  const _SectionHeader(
                    title: 'Información Pública',
                    icon: Icons.public_rounded,
                  ),
                  const Gap(16),
                  _PremiumTextField(
                    controller: _displayNameController,
                    label: 'Nombre de usuario',
                    icon: Icons.alternate_email_rounded,
                    validator: (v) => v == null || v.trim().length < 2
                        ? 'Debe tener al menos 2 caracteres'
                        : null,
                  ),

                  if (user?.isClient == true) ...[
                    const Gap(32),
                    const _SectionHeader(
                      title: 'Datos Personales',
                      icon: Icons.badge_rounded,
                    ),
                    const Gap(16),
                    Row(
                      children: [
                        Expanded(
                          child: _PremiumTextField(
                            controller: _firstNameController,
                            label: 'Nombre',
                            icon: Icons.person_outline_rounded,
                          ),
                        ),
                        const Gap(16),
                        Expanded(
                          child: _PremiumTextField(
                            controller: _lastNameController,
                            label: 'Apellido',
                            icon: null,
                          ),
                        ),
                      ],
                    ),
                    const Gap(16),
                    _PremiumTextField(
                      controller: _phoneController,
                      label: 'Teléfono',
                      icon: Icons.phone_android_rounded,
                      keyboardType: TextInputType.phone,
                    ),
                    const Gap(16),
                    GestureDetector(
                      onTap: _selectBirthDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: cs.outlineVariant.withAlpha(100),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.cake_rounded,
                              color: cs.primary,
                              size: 22,
                            ),
                            const Gap(12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Fecha de nacimiento',
                                    style: TextStyle(
                                      color: cs.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const Gap(2),
                                  Text(
                                    _birthDate != null
                                        ? '${_birthDate!.day}/${_birthDate!.month}/${_birthDate!.year}'
                                        : 'Seleccionar fecha',
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.calendar_today_rounded,
                              color: cs.onSurfaceVariant,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const Gap(40),
                  const _SectionHeader(
                    title: 'Avatares Predeterminados',
                    icon: Icons.face_rounded,
                  ),
                  const Gap(16),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: _defaultAvatarSeeds.length,
                    itemBuilder: (context, i) {
                      final url = _avatarUrl(_defaultAvatarSeeds[i]);
                      final isSelected =
                          _selectedAvatarUrl == url && _pickedFile == null;
                      return GestureDetector(
                        onTap: () => setState(() {
                          _selectedAvatarUrl = url;
                          _pickedFile = null;
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? cs.primary
                                  : Colors.transparent,
                              width: 3,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: cs.primary.withAlpha(80),
                                      blurRadius: 8,
                                      spreadRadius: 1,
                                    ),
                                  ]
                                : null,
                          ),
                          child: ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: url,
                              fit: BoxFit.cover,
                              placeholder: (_, __) =>
                                  Container(color: cs.surfaceContainerHigh),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const Gap(32),
                ],
              ),
            ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const Gap(8),
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _PremiumTextField extends StatelessWidget {
  const _PremiumTextField({
    required this.controller,
    required this.label,
    this.icon,
    this.keyboardType,
    this.validator,
  });
  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TextFormField(
      controller: controller,
      textCapitalization: TextCapitalization.words,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon, color: cs.primary) : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: cs.outlineVariant.withAlpha(100)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: cs.primary, width: 2),
        ),
        filled: true,
        fillColor: cs.surfaceContainerLow,
      ),
    );
  }
}
