import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/validation.dart';
import '../widgets/form_fields.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth, required this.onUnlock});
  final AuthService auth;
  final Future<void> Function(String key) onUnlock;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool? _configured;
  bool _busy = false;
  bool _obscure = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final configured = await widget.auth.isConfigured();
      if (mounted) setState(() => _configured = configured);
    } catch (_) {
      if (mounted)
        setState(
          () => _loadError = 'No se pudo acceder al almacenamiento seguro.',
        );
    }
  }

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _configured == null) return;
    setState(() => _busy = true);
    try {
      final String key;
      if (!_configured!) {
        if (_password.text != _confirmation.text)
          throw const AppException('Las contraseñas no coinciden.');
        key = await widget.auth.configure(_password.text);
        if (mounted) setState(() => _configured = true);
      } else {
        key = await widget.auth.unlock(_password.text);
      }
      await widget.onUnlock(key);
    } on AppException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (error, stackTrace) {
      assert(() {
        debugPrint('No se pudo abrir el acceso seguro: $error');
        debugPrintStack(stackTrace: stackTrace);
        return true;
      }());
      if (mounted) showMessage(context, 'No se pudo abrir el acceso seguro.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.medical_services_outlined,
                  size: 60,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 20),
                Text(
                  'Registro de pacientes',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                if (_loadError != null) ...[
                  Text(_loadError!, textAlign: TextAlign.center),
                  TextButton(onPressed: _load, child: const Text('Reintentar')),
                ] else if (_configured == null)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  Text(
                    _configured!
                        ? 'Ingresa tu contraseña para acceder.'
                        : 'Crea una contraseña local de al menos 8 caracteres.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _password,
                    obscureText: _obscure,
                    maxLength: 128,
                    enableSuggestions: false,
                    autocorrect: false,
                    onSubmitted: _configured! ? (_) => _submit() : null,
                    decoration:
                        const InputDecoration(
                          labelText: 'Contraseña',
                          prefixIcon: Icon(Icons.lock_outline),
                        ).copyWith(
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Mostrar contraseña'
                                : 'Ocultar contraseña',
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                  ),
                  if (!_configured!) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _confirmation,
                      obscureText: _obscure,
                      maxLength: 128,
                      enableSuggestions: false,
                      autocorrect: false,
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        labelText: 'Confirmar contraseña',
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  ActionButton(
                    label: _configured! ? 'Ingresar' : 'Configurar acceso',
                    busy: _busy,
                    onPressed: _submit,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
