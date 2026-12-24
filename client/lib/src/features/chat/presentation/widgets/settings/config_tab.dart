// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/core/widgets/dialog_controllers.dart';

class ConfigTab extends StatefulWidget {
  final ConfigState state;
  const ConfigTab({super.key, required this.state});

  @override
  State<ConfigTab> createState() => _ConfigTabState();
}

class _ConfigTabState extends State<ConfigTab> {
  int _selectedProviderIndex = 0;
  bool _isInitialized = false;

  final _apiKeyController = TextEditingController();
  final _baseUrlController = TextEditingController();
  bool _obscureApiKey = true;

  /// Whether the user changed the provider fields since they were last filled from the state.
  /// Every LoadConfigs (after saving a model, toggling an MCP server...) yields a new providers
  /// list; re-filling on each one used to wipe a key the user was still typing.
  bool _fieldsEdited = false;
  bool _fillingFields = false;

  final List<String> _providerTypes = ['GEMINI', 'CUSTOM'];

  @override
  void initState() {
    super.initState();
    _apiKeyController.addListener(_markEdited);
    _baseUrlController.addListener(_markEdited);
    _initializeFromState();
  }

  void _markEdited() {
    if (!_fillingFields) _fieldsEdited = true;
  }

  void _fillFields(LLMProviderConfig provider) {
    _fillingFields = true;
    _apiKeyController.text = provider.apiKey;
    _baseUrlController.text = provider.baseUrl;
    _fillingFields = false;
    _fieldsEdited = false;
  }

  LLMProviderConfig _selectedProviderIn(ConfigState state) {
    final providerType = _providerTypes[_selectedProviderIndex];
    return state.providers.firstWhere(
      (p) => p.provider.toUpperCase() == providerType,
      orElse: () => LLMProviderConfig(id: '', provider: providerType),
    );
  }

  @override
  void didUpdateWidget(ConfigTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isInitialized) {
      _initializeFromState();
      return;
    }
    // Re-fill only when the stored values actually changed, and never over the user's edits.
    final before = _selectedProviderIn(oldWidget.state);
    final after = _selectedProviderIn(widget.state);
    final storedChanged =
        before.apiKey != after.apiKey || before.baseUrl != after.baseUrl;
    if (storedChanged && !_fieldsEdited) {
      _fillFields(after);
    }
  }

  void _initializeFromState() {
    if (widget.state.providers.isEmpty) return;

    final activeProvider = widget.state.providers.firstWhere(
      (p) => p.isActive,
      orElse: () => widget.state.providers.first,
    );

    final index = _providerTypes.indexOf(activeProvider.provider.toUpperCase());
    if (index != -1) {
      _selectedProviderIndex = index;
    }
    _fillFields(activeProvider);
    _isInitialized = true;
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _baseUrlController.dispose();
    super.dispose();
  }

  void _onProviderChanged(int index, ConfigState state) {
    setState(() {
      _selectedProviderIndex = index;
    });

    _fillFields(_selectedProviderIn(state));
  }

  void _saveProviderSettings(ConfigState state) {
    final providerType = _providerTypes[_selectedProviderIndex];
    final existingProvider = state.providers.firstWhere(
      (p) => p.provider.toUpperCase() == providerType,
      orElse: () => LLMProviderConfig(id: '', provider: providerType),
    );

    final updatedProvider = LLMProviderConfig(
      id: existingProvider.id,
      provider: providerType,
      apiKey: _apiKeyController.text,
      baseUrl: _baseUrlController.text,
      isActive: true, // User saving it makes it the active one
    );

    context.read<ConfigBloc>().add(UpdateLLMProvider(updatedProvider));
    // Saved: the next state carries the stored (masked) values, which should be shown again.
    _fieldsEdited = false;
  }

  @override
  Widget build(BuildContext context) {
    final providerType = _providerTypes[_selectedProviderIndex];
    final existingProvider = widget.state.providers.firstWhere(
      (p) => p.provider.toUpperCase() == providerType,
      orElse: () => LLMProviderConfig(id: '', provider: providerType),
    );
    final currentProviderId = existingProvider.id.isNotEmpty
        ? existingProvider.id
        : 'provider-${providerType.toLowerCase()}';

    final providerModels = widget.state.modelsForProvider(existingProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'LLM Provider',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: JunTheme.textDark,
          ),
        ),
        const SizedBox(height: 12),
        RadioGroup<int>(
          groupValue: _selectedProviderIndex,
          onChanged: (val) {
            if (val != null) _onProviderChanged(val, widget.state);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(_providerTypes.length, (index) {
              final type = _providerTypes[index];
              final isSelected = _selectedProviderIndex == index;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => _onProviderChanged(index, widget.state),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isSelected ? JunTheme.primary : JunTheme.border,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      color: isSelected
                          ? JunTheme.primaryLight.withValues(alpha: 0.2)
                          : Colors.white,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          index == 0
                              ? Icons.stars_outlined
                              : index == 1
                              ? Icons.auto_awesome
                              : index == 2
                              ? Icons.psychology
                              : index == 3
                              ? Icons.offline_bolt_outlined
                              : Icons.tune,
                          size: 18,
                          color: isSelected
                              ? JunTheme.primary
                              : JunTheme.textMedium,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            type,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? JunTheme.primary
                                  : JunTheme.textDark,
                            ),
                          ),
                        ),
                        Radio<int>(value: index, activeColor: JunTheme.primary),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Provider Settings',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: JunTheme.textDark,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'API Key (Encrypted at rest)',
          style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: JunTheme.border),
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            controller: _apiKeyController,
            obscureText: _obscureApiKey,
            decoration: InputDecoration(
              border: InputBorder.none,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureApiKey
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 16,
                ),
                onPressed: () {
                  setState(() {
                    _obscureApiKey = !_obscureApiKey;
                  });
                },
              ),
              suffixIconConstraints: const BoxConstraints(minWidth: 16),
              hintText: 'Enter API key...',
              hintStyle: const TextStyle(
                fontSize: 12,
                color: JunTheme.textLight,
              ),
            ),
            style: const TextStyle(fontSize: 12, color: JunTheme.textDark),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Base URL (Optional)',
          style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: JunTheme.border),
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            controller: _baseUrlController,
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'http://localhost:...',
              hintStyle: TextStyle(fontSize: 12, color: JunTheme.textLight),
            ),
            style: const TextStyle(fontSize: 12, color: JunTheme.textDark),
          ),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: widget.state.isSaving
              ? null
              : () => _saveProviderSettings(widget.state),
          style: ElevatedButton.styleFrom(
            backgroundColor: JunTheme.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: widget.state.isSaving
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Apply & Sync Provider',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
        ),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 12),
        // Available Models Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Available Models',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: JunTheme.textDark,
              ),
            ),
            TextButton.icon(
              onPressed: () => _showAddModelDialog(context, currentProviderId),
              icon: const Icon(Icons.add, size: 14),
              label: const Text('Add Model', style: TextStyle(fontSize: 11)),
              style: TextButton.styleFrom(
                foregroundColor: JunTheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (providerModels.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: JunTheme.border),
            ),
            child: const Center(
              child: Text(
                'No models registered for this provider.\nClick "Add Model" to configure one.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: JunTheme.textLight),
              ),
            ),
          )
        else
          ...providerModels.map((model) => _buildModelTile(context, model)),
      ],
    );
  }

  Widget _buildModelTile(BuildContext context, LLMModel model) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: JunTheme.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  model.displayName.isNotEmpty
                      ? model.displayName
                      : model.modelName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: JunTheme.textDark,
                  ),
                ),
                Text(
                  model.modelName,
                  style: const TextStyle(
                    fontSize: 10,
                    color: JunTheme.textLight,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: model.isActive,
            activeThumbColor: JunTheme.primary,
            onChanged: (active) {
              context.read<ConfigBloc>().add(
                ToggleLLMModelActiveEvent(id: model.id, isActive: active),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 16),
            color: Colors.red.shade400,
            onPressed: () {
              context.read<ConfigBloc>().add(DeleteLLMModelEvent(model.id));
            },
          ),
        ],
      ),
    );
  }

  void _showAddModelDialog(BuildContext context, String providerId) {
    bool isActive = true;

    showDialog(
      context: context,
      builder: (_) => DialogControllers(
        initialTexts: ['', ''],
        builder: (dialogCtx, controllers) {
          final modelNameCtrl = controllers[0];
          final displayNameCtrl = controllers[1];

          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text(
                  'Add Model',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Model Name / Identifier (e.g. gemini-2.0-flash, llama3.1)',
                      style: TextStyle(
                        fontSize: 11,
                        color: JunTheme.textMedium,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: modelNameCtrl,
                      decoration: const InputDecoration(
                        hintText: 'e.g. gemini-2.0-flash',
                        hintStyle: TextStyle(fontSize: 12),
                      ),
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Display Name',
                      style: TextStyle(
                        fontSize: 11,
                        color: JunTheme.textMedium,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: displayNameCtrl,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Gemini 2.0 Flash',
                        hintStyle: TextStyle(fontSize: 12),
                      ),
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Set Active',
                          style: TextStyle(fontSize: 12),
                        ),
                        Switch(
                          value: isActive,
                          activeThumbColor: JunTheme.primary,
                          onChanged: (val) {
                            setDialogState(() {
                              isActive = val;
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      final name = modelNameCtrl.text.trim();
                      if (name.isEmpty) return;

                      final model = LLMModel(
                        id: '',
                        providerId: providerId,
                        modelName: name,
                        displayName: displayNameCtrl.text.trim().isNotEmpty
                            ? displayNameCtrl.text.trim()
                            : name,
                        isActive: isActive,
                      );

                      context.read<ConfigBloc>().add(SaveLLMModelEvent(model));
                      Navigator.of(dialogCtx).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: JunTheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Add'),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
