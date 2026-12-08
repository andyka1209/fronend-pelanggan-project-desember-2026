// lib/screens/edit_profile_screen.dart

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../utils/format.dart';
import '../widgets/app_components.dart';
import '../widgets/app_widgets.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/motion.dart';
import '../widgets/top_bar.dart';
import '../widgets/user_avatar.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final _name = TextEditingController(
    text: AuthService.currentUser?.name ?? '',
  );
  late final _phone = TextEditingController(
    text: AuthService.currentUser?.phone ?? '',
  );
  late final _address = TextEditingController(
    text: AuthService.currentUser?.address ?? '',
  );
  bool _busy = false;
  bool _uploadingPhoto = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  // Pilih foto dari galeri -> unggah -> simpan URL ke profil.
  // Foto tersimpan langsung, tidak menunggu tombol "Simpan perubahan".
  Future<void> _pickPhoto() async {
    if (_uploadingPhoto || _busy) return;

    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
    } catch (_) {
      if (mounted) showSnack(context, 'Galeri tidak bisa dibuka', error: true);
      return;
    }
    if (picked == null || !mounted) return;

    setState(() {
      _uploadingPhoto = true;
      _error = null;
    });
    try {
      final bytes = await picked.readAsBytes();
      final mime = picked.mimeType ?? _mimeFromName(picked.name);
      final url = await ProfileService.uploadAvatar(
        bytes: bytes,
        filename: picked.name,
        mimeType: mime,
      );
      await AuthService.updateProfile({'avatarUrl': url});
      if (mounted) showSnack(context, 'Foto profil diperbarui');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.displayMessage);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  // Web/some platform tidak memberi mimeType: tebak dari ekstensi.
  String _mimeFromName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _removePhoto() async {
    if (_uploadingPhoto || _busy) return;
    final yes = await confirmDialog(
      context,
      title: 'Hapus foto profil?',
      message: 'Avatar akan kembali menampilkan inisial namamu.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!yes || !mounted) return;

    setState(() => _uploadingPhoto = true);
    try {
      await AuthService.updateProfile({'avatarUrl': null});
      if (mounted) showSnack(context, 'Foto profil dihapus');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.displayMessage);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _submit() async {
    final u = AuthService.currentUser;
    if (u == null ||
        _busy ||
        _uploadingPhoto ||
        !_formKey.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();

    // Backend menolak body kosong, jadi kirim hanya kolom yang berubah.
    final changes = <String, dynamic>{};
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final address = _address.text.trim();
    if (name != u.name) changes['name'] = name;
    if (phone != (u.phone ?? '')) {
      changes['phone'] = phone.isEmpty ? null : phone;
    }
    if (address != (u.address ?? '')) {
      changes['address'] = address.isEmpty ? null : address;
    }

    if (changes.isEmpty) {
      showSnack(context, 'Tidak ada perubahan');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthService.updateProfile(changes);
      if (!mounted) return;
      showSnack(context, 'Profil diperbarui');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.displayMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mist,
      body: PageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const PageTopBar(title: 'Edit profil'),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FadeSlideIn(
                          child: Center(
                            child: Column(
                              children: [
                                Pressable(
                                  onTap: _pickPhoto,
                                  scale: 0.95,
                                  semanticLabel: 'Ganti foto profil',
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      UserAvatar(
                                        user: AuthService.currentUser,
                                        size: 92,
                                        borderWidth: 3,
                                      ),
                                      if (_uploadingPhoto)
                                        Positioned.fill(
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: AppColors.navy.withValues(
                                                alpha: 0.55,
                                              ),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Center(
                                              child: SizedBox(
                                                width: 24,
                                                height: 24,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2.4,
                                                      color: Colors.white,
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      Positioned(
                                        right: -2,
                                        bottom: -2,
                                        child: Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: AppColors.pool,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2.5,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.photo_camera_rounded,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextButton(
                                      onPressed: _uploadingPhoto
                                          ? null
                                          : _pickPhoto,
                                      child: const Text('Ganti foto'),
                                    ),
                                    if ((AuthService.currentUser?.avatarUrl ??
                                            '')
                                        .isNotEmpty)
                                      TextButton(
                                        onPressed: _uploadingPhoto
                                            ? null
                                            : _removePhoto,
                                        child: const Text('Hapus'),
                                      ),
                                  ],
                                ),
                                const Text(
                                  'JPG/PNG/WEBP, maksimal 2 MB',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        AuthError(_error),
                        FadeSlideIn(
                          index: 1,
                          child: AuthField(
                            controller: _name,
                            label: 'Nama lengkap',
                            icon: Icons.person_outline_rounded,
                            action: TextInputAction.next,
                            validator: Validators.name,
                            autofillHints: const [AutofillHints.name],
                          ),
                        ),
                        const SizedBox(height: 14),
                        FadeSlideIn(
                          index: 2,
                          child: AuthField(
                            controller: _phone,
                            label: 'Nomor HP',
                            icon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            action: TextInputAction.next,
                            validator: (v) => (v ?? '').trim().isEmpty
                                ? null
                                : Validators.phone(v),
                            autofillHints: const [
                              AutofillHints.telephoneNumber,
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        FadeSlideIn(
                          index: 3,
                          child: TextFormField(
                            controller: _address,
                            maxLines: 3,
                            maxLength: 500,
                            decoration: const InputDecoration(
                              labelText: 'Alamat',
                              alignLabelWithHint: true,
                              prefixIcon: Padding(
                                padding: EdgeInsets.only(bottom: 44),
                                child: Icon(
                                  Icons.location_on_outlined,
                                  size: 20,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        FadeSlideIn(
                          index: 4,
                          child: GradientButton(
                            label: 'Simpan perubahan',
                            loading: _busy,
                            onPressed: _uploadingPhoto ? null : _submit,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FadeSlideIn(
                          index: 5,
                          child: Text(
                            'Email ${AuthService.currentUser?.email ?? ''} tidak bisa diubah.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
