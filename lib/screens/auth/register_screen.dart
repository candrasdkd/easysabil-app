import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  int? _selectedStatus;
  String? _selectedKelompok;

  final List<Map<String, dynamic>> _statusOptions = [
    {'value': 2, 'label': 'Pengurus Desa'},
    {'value': 3, 'label': 'Pengurus Kelompok'},
    {'value': 4, 'label': 'Pengurus Muda/i Desa'},
    {'value': 5, 'label': 'Pengurus Muda/i Kelompok'},
  ];

  final List<String> _kelompokOptions = [
    'Kelompok 1',
    'Kelompok 2',
    'Kelompok 3',
    'Kelompok 4',
    'Kelompok 5',
  ];

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    // 1. Validasi Form Dasar (Email & Password)
    if (!_formKey.currentState!.validate()) return;

    // 2. Validasi tambahan untuk Kelompok
    if ((_selectedStatus == 3 || _selectedStatus == 5) &&
        _selectedKelompok == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih Kelompok terlebih dahulu'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 3. Buat akun di Firebase Auth (Secara default akan otomatis login)
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );

      // 4. Simpan data tambahan ke Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'uid': userCredential.user!.uid,
            'email': _emailController.text.trim(),
            'status': _selectedStatus,
            'kelompok':
                _selectedKelompok ??
                '', // Simpan string kosong jika tidak butuh kelompok
            'isActive': false, // Akun baru harus di-approve admin
            'createdAt': FieldValue.serverTimestamp(),
          });

      // 5. Jika berhasil, beri notifikasi sukses dan kembali ke Login
      // User akan otomatis diarahkan ke WaitingApprovalScreen oleh AuthWrapper
      if (mounted) {
        // Matikan loading sebelum pindah halaman
        setState(() => _isLoading = false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registrasi berhasil! Menunggu persetujuan admin.'),
            backgroundColor: Colors.green, // Warna hijau untuk sukses
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 4), // Tampilkan sedikit lebih lama
          ),
        );
        Navigator.of(context).pop(); // Pindah ke layar Login
      }
    } on FirebaseAuthException catch (e) {
      // 7. Penanganan Error Spesifik (Pesan yang lebih ramah)
      String errorMessage = 'Terjadi kesalahan saat pendaftaran';

      if (e.code == 'email-already-in-use') {
        errorMessage =
            'Email ini sudah terdaftar! Silakan gunakan email lain atau Login.';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Format email tidak valid. Cek kembali pengetikanmu.';
      } else if (e.code == 'weak-password') {
        errorMessage = 'Password terlalu lemah. Gunakan minimal 6 karakter.';
      } else {
        errorMessage = e.message ?? errorMessage;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      // Pastikan loading dimatikan jika terjadi error atau proses selesai
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Desain Input Field Flat & Clean
  InputDecoration _modernInputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400),
      prefixIcon: Icon(icon, color: const Color(0xFF2563EB)),
      filled: true,
      fillColor: Colors.grey.shade100,
      contentPadding: const EdgeInsets.symmetric(vertical: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 1. BACKGROUND GRADIENT (Bagian Atas)
          Container(
            height: size.height * 0.40,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 12.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tombol Back
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      "Buat Akun\nBaru",
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Lengkapi data di bawah ini untuk\nbergabung dengan EasySabil.",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. BOTTOM SHEET FORM
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: size.height * 0.65,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(40),
                  topRight: Radius.circular(40),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, -5),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32.0),
                child: Form(
                  key: _formKey,
                  child: AbsorbPointer(
                    absorbing: _isLoading,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Input Email
                        TextFormField(
                          controller: _emailController,
                          enabled: !_isLoading,
                          keyboardType: TextInputType.emailAddress,
                          decoration: _modernInputDecoration(
                            hint: 'Email Address',
                            icon: Icons.email_outlined,
                          ),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Email tidak boleh kosong'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // Input Password
                        TextFormField(
                          controller: _passwordController,
                          enabled: !_isLoading,
                          obscureText: _obscurePassword,
                          decoration:
                              _modernInputDecoration(
                                hint: 'Password',
                                icon: Icons.lock_outline,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: Colors.grey.shade400,
                                  ),
                                  onPressed: _isLoading
                                      ? null
                                      : () => setState(
                                        () => _obscurePassword = !_obscurePassword,
                                      ),
                                ),
                              ),
                          validator: (value) => value != null && value.length < 6
                              ? 'Minimal 6 karakter'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // Input Confirm Password
                        TextFormField(
                          controller: _confirmPasswordController,
                          enabled: !_isLoading,
                          obscureText: _obscureConfirmPassword,
                          decoration:
                              _modernInputDecoration(
                                hint: 'Konfirmasi Password',
                                icon: Icons.lock_reset_outlined,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureConfirmPassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: Colors.grey.shade400,
                                  ),
                                  onPressed: _isLoading
                                      ? null
                                      : () => setState(
                                        () => _obscureConfirmPassword =
                                            !_obscureConfirmPassword,
                                      ),
                                ),
                              ),
                          validator: (value) {
                            if (value != _passwordController.text) {
                              return 'Password tidak cocok';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Dropdown Status
                        DropdownButtonFormField<int>(
                          value: _selectedStatus,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          decoration: _modernInputDecoration(
                            hint: 'Pilih Status',
                            icon: Icons.work_outline,
                          ),
                          items: _statusOptions.map((status) {
                            return DropdownMenuItem<int>(
                              value: status['value'],
                              child: Text(
                                status['label'],
                                style: TextStyle(color: Colors.grey.shade800),
                              ),
                            );
                          }).toList(),
                          validator: (value) =>
                              value == null ? 'Wajib pilih status' : null,
                          onChanged: _isLoading
                              ? null
                              : (value) {
                                  setState(() {
                                    _selectedStatus = value;
                                    if (value == 2 || value == 4) {
                                      _selectedKelompok =
                                          null; // Reset kelompok jika tidak diperlukan
                                    }
                                  });
                                },
                        ),
                        const SizedBox(height: 16),

                        // Dropdown Kelompok (Muncul/Hilang pakai If biasa)
                        if (_selectedStatus == 3 || _selectedStatus == 5) ...[
                          DropdownButtonFormField<String>(
                            value: _selectedKelompok,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded),
                            decoration: _modernInputDecoration(
                              hint: 'Pilih Kelompok',
                              icon: Icons.group_outlined,
                            ),
                            items: _kelompokOptions.map((kelompok) {
                              return DropdownMenuItem<String>(
                                value: kelompok,
                                child: Text(
                                  kelompok,
                                  style: TextStyle(color: Colors.grey.shade800),
                                ),
                              );
                            }).toList(),
                            validator: (value) =>
                                value == null ? 'Wajib pilih kelompok' : null,
                            onChanged: _isLoading
                                ? null
                                : (value) {
                                    setState(() {
                                      _selectedKelompok = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Tombol Register
                        Container(
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2563EB).withOpacity(0.3),
                                blurRadius: 15,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _register,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: _isLoading
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : const Text(
                                    'DAFTAR',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Login Link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Sudah punya akun? ",
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                            GestureDetector(
                              onTap: _isLoading ? null : () => Navigator.pop(context),
                              child: Text(
                                "Login di sini",
                                style: TextStyle(
                                  color: _isLoading ? Colors.grey : const Color(0xFF2563EB),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
