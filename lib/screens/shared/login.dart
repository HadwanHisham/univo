import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Import Provider
import 'package:beyond_word/services/auth_service.dart';
import 'package:beyond_word/screens/shared/main_screen_navigation.dart';
import 'package:beyond_word/screens/users/register.dart';
import 'package:beyond_word/utils/adminstate.dart'; // Import AdminState

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isExpanded = false;
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  // Show error dialog
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Check and update admin status
  Future<void> _checkAdminStatus() async {
    final authService = AuthService();
    final isAdmin = await authService.isAdmin();

    // Update AdminState using Provider
    Provider.of<AdminState>(context, listen: false).setAdminStatus(isAdmin);
  }

  // Handle email/password login
  Future<void> _handleEmailPasswordLogin() async {
    setState(() => _isLoading = true);

    try {
      final user = await AuthService().loginWithEmailAndPassword(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );
      if (user != null) {
        // Check admin status after login
        await _checkAdminStatus();

        // Navigate to MainScreen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => MainScreen()),
        );
      }
    } catch (e) {
      _showErrorDialog(e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Handle Google Sign-In
  Future<void> _handleGoogleLogin() async {
    setState(() => _isLoading = true);

    try {
      final user = await AuthService().loginWithGoogle();
      if (user != null) {
        // Check admin status after login
        await _checkAdminStatus();

        // Navigate to MainScreen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => MainScreen()),
        );
      }
    } catch (e) {
      _showErrorDialog("Failed to sign in with Google. Please try again.");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: screenHeight - keyboardHeight,
          ),
          child: IntrinsicHeight(
            child: Stack(
              children: [
                // Animated App Logo
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                  top: _isExpanded ? 50 : (screenHeight / 2) - 110,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 40.0),
                      child: Image.asset(
                        'assets/Applogo.png',
                        height: 220,
                      ),
                    ),
                  ),
                ),
                // Expandable Login Form
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                  top: _isExpanded
                      ? screenHeight * 0.47 - keyboardHeight
                      : screenHeight - 70,
                  left: 0,
                  right: 0,
                  child: GestureDetector(
                    onVerticalDragUpdate: (details) {
                      if (details.delta.dy < -10) {
                        setState(() => _isExpanded = true);
                      } else if (details.delta.dy > 10) {
                        setState(() => _isExpanded = false);
                      }
                    },
                    onTap: () => setState(() => _isExpanded = !_isExpanded),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: const BoxDecoration(
                        color: Color(0xFF00928F),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(40),
                          topRight: Radius.circular(40),
                        ),
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Center(
                              child: Text(
                                'Login',
                                style: TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 25),
                            // Email Input
                            _buildTextField(
                              controller: _emailController,
                              label: 'Email',
                              hintText: 'Enter your email',
                              isPassword: false,
                            ),
                            const SizedBox(height: 13),
                            // Password Input
                            _buildTextField(
                              controller: _passwordController,
                              label: 'Password',
                              hintText: 'Enter your password',
                              isPassword: true,
                            ),
                            const SizedBox(height: 15),
                            // Login Button
                            Center(
                              child: SizedBox(
                                width: 200,
                                child: ElevatedButton(
                                  onPressed: _isLoading
                                      ? null
                                      : _handleEmailPasswordLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFdea510),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const CircularProgressIndicator(
                                          color: Colors.black,
                                        )
                                      : const Text(
                                          'Log in',
                                          style: TextStyle(
                                            color: Colors.black,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            // Google Sign-In Button
                            Center(
                              child: GestureDetector(
                                onTap: _isLoading ? null : _handleGoogleLogin,
                                child: Image.asset(
                                  'assets/google.png',
                                  height: 55,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            // Sign-Up Redirect
                            Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    "Don't have an Account?",
                                    style: TextStyle(color: Colors.white),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (context) =>
                                                RegisterScreen()),
                                      );
                                    },
                                    child: const Text(
                                      'Sign Up!',
                                      style: TextStyle(
                                        color: Color(0xFFdea510),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required bool isPassword,
  }) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            obscureText: isPassword && !_isPasswordVisible,
            decoration: InputDecoration(
              hintText: hintText,
              suffixIcon: isPassword
                  ? IconButton(
                      icon: Icon(
                        _isPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () => setState(
                          () => _isPasswordVisible = !_isPasswordVisible),
                    )
                  : null,
              hintStyle: const TextStyle(color: Colors.grey),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
