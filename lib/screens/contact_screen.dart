import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/widgets/app_menu.dart';

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  bool _isSending = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contact'),
        actions: const [AppMenu()],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: EdgeInsets.all(
                  largeTextOf(context) ? AppSpacing.lg : AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    container: true,
                    header: true,
                    child: Text('Contactez-nous', style: tt.titleLarge),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Vous avez une question, une suggestion ou un problème ? '
                    'N\'hésitez pas à nous contacter en remplissant le formulaire ci-dessous.',
                    style: tt.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  _buildContactInfo(context),
                  const SizedBox(height: AppSpacing.xxl),
                  AppCard(
                    // Texte très agrandi : la largeur revient aux libellés.
                    padding: EdgeInsets.all(largeTextOf(context)
                        ? AppSpacing.md
                        : AppSpacing.xl),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SectionHeader(
                            title: 'Formulaire de contact',
                            compact: true,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          _buildFormField(
                            controller: _nameController,
                            label: 'Nom complet',
                            hint: 'Votre nom et prénom',
                            icon: Icons.person,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Veuillez entrer votre nom';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildFormField(
                            controller: _emailController,
                            label: 'Adresse e-mail',
                            hint: 'exemple@email.com',
                            icon: Icons.email,
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) {
                              if (value == null ||
                                  value.isEmpty ||
                                  !value.contains('@') ||
                                  !value.contains('.')) {
                                return 'Veuillez entrer une adresse e-mail valide';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildFormField(
                            controller: _subjectController,
                            label: 'Sujet',
                            hint: 'Le sujet de votre message',
                            icon: Icons.subject,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Veuillez entrer un sujet';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildFormField(
                            controller: _messageController,
                            label: 'Message',
                            hint: 'Votre message ici...',
                            icon: Icons.message,
                            maxLines: 5,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Veuillez entrer votre message';
                              }
                              if (value.length < 10) {
                                return 'Votre message doit contenir au moins 10 caractères';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          if (_statusMessage != null) ...[
                            Semantics(
                              container: true,
                              liveRegion: true,
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: _isError
                                      ? cs.errorContainer
                                      : cs.secondaryContainer,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.sm),
                                  border: Border.all(
                                    color: _isError ? cs.error : cs.secondary,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _isError ? Icons.error : Icons.check_circle,
                                      color: _isError ? cs.error : cs.secondary,
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Text(
                                        _statusMessage!,
                                        style: tt.bodyMedium?.copyWith(
                                          color: _isError
                                              ? cs.onErrorContainer
                                              : cs.onSecondaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                          ],
                          AppButton(
                            label: _isSending
                                ? 'Envoi en cours...'
                                : 'Envoyer le message',
                            loading: _isSending,
                            expand: true,
                            onPressed: _sendMessage,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContactInfo(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Informations de contact', compact: true),
          const SizedBox(height: AppSpacing.lg),
          _buildContactRow(
            context,
            icon: Icons.email,
            text: 'vigilconso@gmail.com',
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow(BuildContext context,
      {required IconData icon, required String text}) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, color: cs.primary, size: 20),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(text, style: tt.bodyLarge),
        ),
      ],
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        // L'icône décorative cède sa place au libellé.
        prefixIcon: largeTextOf(context) ? null : Icon(icon),
      ),
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
    );
  }

  Future<void> _sendMessage() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSending = true;
      _statusMessage = null;
    });

    try {
      // NEWSLETTER_API_URL depuis dart-define; fallback = alias localhost émulateur Android
      const newsletterApiUrl = String.fromEnvironment(
        'NEWSLETTER_API_URL',
        defaultValue: 'http://10.0.2.2:3000',
      );
      final response = await http
          .post(
            Uri.parse('$newsletterApiUrl/contact'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': _nameController.text.trim(),
              'email': _emailController.text.trim(),
              'subject': _subjectController.text.trim(),
              'message': _messageController.text.trim(),
            }),
          )
          .timeout(const Duration(seconds: 60));
      if (!mounted) return;

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        setState(() {
          _isSending = false;
          _isError = false;
          _statusMessage = body['message'] as String? ?? 'Envoyé !';
        });
        _nameController.clear();
        _emailController.clear();
        _subjectController.clear();
        _messageController.clear();
      } else {
        setState(() {
          _isSending = false;
          _isError = true;
          _statusMessage = body['message'] as String? ?? 'Erreur serveur.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _isError = true;
        _statusMessage = 'Erreur réseau. Réessayez.';
      });
    }
  }
}
