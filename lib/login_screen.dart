import 'package:flutter/material.dart';
import 'package:tripease/services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _auth = AuthService();
  final _formKey = GlobalKey<FormState>();
  
  String email = '';
  String password = '';
  bool isLogin = true;
  bool isLoading = false;
  String errorMessage = '';

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      if (isLogin) {
        await _auth.signIn(email, password);
      } else {
        await _auth.signUp(email, password);
      }
    } catch (e) {
      setState(() {
        String msg = e.toString();
        if (msg.contains('HTTP request failed')) {
          errorMessage = 'Network error. Please check your connection.';
        } else {
          errorMessage = msg.contains('] ') 
              ? msg.split('] ')[1] 
              : msg;
        }
      });
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _handleGoogleSignIn() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      await _auth.signInWithGoogle();
    } catch (e) {
      setState(() {
        String msg = e.toString();
        if (msg.contains('HTTP request failed')) {
          errorMessage = 'Network error. Please check your connection.';
        } else {
          errorMessage = msg.contains('] ') 
              ? msg.split('] ')[1] 
              : msg;
        }
      });
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.teal.shade700, Colors.teal.shade900],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  height: 120,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 10),
                const Text(
                  "TripEase",
                  style: TextStyle(
                    fontSize: 32, 
                    fontWeight: FontWeight.bold, 
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                ),
                const Text(
                  "Your AI Travel Companion",
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 30),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 10,
                  child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          Text(
                            isLogin ? "Welcome Back" : "Create Account",
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal),
                          ),
                          const SizedBox(height: 20),
                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: "Email",
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            onChanged: (val) => email = val,
                            validator: (val) => val!.isEmpty ? "Enter email" : null,
                          ),
                          const SizedBox(height: 15),
                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: "Password",
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            obscureText: true,
                            onChanged: (val) => password = val,
                            validator: (val) => val!.length < 6 ? "Password too short" : null,
                          ),
                          if (errorMessage.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5),
                              child: Text(
                                errorMessage,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                          const SizedBox(height: 25),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.teal,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: isLoading ? null : _submit,
                              child: isLoading 
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : Text(isLogin ? "Login" : "Sign Up", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => isLogin = !isLogin),
                            child: Text(isLogin ? "New here? Create account" : "Already have an account? Login"),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Expanded(child: Divider()),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: Text("OR", style: TextStyle(color: Colors.grey, fontSize: 12)),
                                ),
                                Expanded(child: Divider()),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                side: const BorderSide(color: Colors.teal),
                              ),
                              icon: Image.network(
                                'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/1200px-Google_%22G%22_logo.svg.png',
                                height: 20,
                                errorBuilder: (context, error, stackTrace) => const Icon(Icons.g_mobiledata, color: Colors.teal),
                              ),
                              label: const Text("Continue with Google", style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                              onPressed: isLoading ? null : _handleGoogleSignIn,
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
      ),
    );
  }
}
