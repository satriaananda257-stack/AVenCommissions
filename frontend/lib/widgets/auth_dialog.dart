import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../pages/artistHomePage.dart';

enum _AuthMode { login, signup }

class AuthDialog extends StatefulWidget {
  final _AuthMode initialMode;
  const AuthDialog({super.key, this.initialMode = _AuthMode.login});

  static Future<void> showLogin(BuildContext context) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (_) => const AuthDialog(initialMode: _AuthMode.login),
    );
  }

  static Future<void> showSignup(BuildContext context) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (_) => const AuthDialog(initialMode: _AuthMode.signup),
    );
  }

  @override
  State<AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<AuthDialog> {
  late _AuthMode _mode;
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  void _switchMode() {
    setState(() {
      _mode = _mode == _AuthMode.login ? _AuthMode.signup : _AuthMode.login;
      _error = null;
    });
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    Map<String, dynamic> result;
    if (_mode == _AuthMode.login) {
      result = await AuthService.login(
        _emailController.text.trim(),
        _passwordController.text,
      );
    } else {
      result = await AuthService.register(
        _usernameController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text,
      );
    }

    if (!mounted) return;
    setState(() => _loading = false);

    if (result['success'] == true) {
      Navigator.pop(context);
      // Redirect artist ke artistHomePage
      if (AuthService.currentUser?.role == 'artist') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const artistHomePage()),
        );
      }
    } else {
      setState(() => _error = result['message'] as String?);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLogin = _mode == _AuthMode.login;
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth >= 900 ? 420.0 : screenWidth * 0.9;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: screenWidth >= 900 ? (screenWidth - dialogWidth) / 2 : 20,
        vertical: 24,
      ),
      child: Container(
        width: dialogWidth,
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2035),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Close button
            Align(
              alignment: Alignment.topLeft,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.close, color: Colors.white, size: 24),
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              isLogin ? 'Welcome back' : 'Create account',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 28),

            // Error
            if (_error != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _error!,
                  style: GoogleFonts.poppins(color: Colors.redAccent, fontSize: 13),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Sign up only: Username
            if (!isLogin) ...[
              _FieldLabel('Username'),
              const SizedBox(height: 6),
              _InputField(
                controller: _usernameController,
                hint: 'Username',
              ),
              const SizedBox(height: 16),
              _FieldLabel('Email'),
              const SizedBox(height: 6),
              _InputField(
                controller: _emailController,
                hint: 'your@email.com',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
            ] else ...[
              _InputField(
                controller: _emailController,
                hint: 'Username or email',
                keyboardType: TextInputType.emailAddress,
              ),
            ],

            const SizedBox(height: 12),

            // Password
            if (!isLogin) ...[
              _FieldLabel('Password'),
              const SizedBox(height: 6),
            ],
            _InputField(
              controller: _passwordController,
              hint: 'Password',
              obscure: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: Colors.white38,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),

            const SizedBox(height: 28),

            // Submit button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isLogin
                      ? const Color(0xFFB57BFF)
                      : const Color(0xFF2A2D40),
                  disabledBackgroundColor: Colors.white12,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                    side: isLogin
                        ? BorderSide.none
                        : const BorderSide(color: Colors.white24),
                  ),
                  elevation: 0,
                ),
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        isLogin ? 'Log in' : 'Continue',
                        style: GoogleFonts.poppins(
                          color: isLogin ? Colors.black : Colors.white54,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 20),

            // Or divider
            Row(
              children: [
                Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.1))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('Or',
                      style: GoogleFonts.poppins(color: Colors.white38, fontSize: 13)),
                ),
                Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.1))),
              ],
            ),

            const SizedBox(height: 20),

            // Switch mode
            Center(
              child: RichText(
                text: TextSpan(
                  style: GoogleFonts.poppins(color: Colors.white54, fontSize: 13),
                  children: [
                    TextSpan(
                      text: isLogin
                          ? "Don't have an account yet? "
                          : "Already have an account yet? ",
                    ),
                    WidgetSpan(
                      child: GestureDetector(
                        onTap: _switchMode,
                        child: Text(
                          isLogin ? 'Sign up' : 'Log in',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 13,
                            decoration: TextDecoration.underline,
                            decorationColor: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: GoogleFonts.poppins(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;

  const _InputField({
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 14),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: Colors.white38, size: 18)
            : null,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: const Color(0xFF2A2D40),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFB57BFF), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}






