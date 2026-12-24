// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

import '../domain/entities/entities.dart';

@immutable
abstract class ConfigEvent {
  const ConfigEvent();
}

class LoadConfigs extends ConfigEvent {
  const LoadConfigs();
}

class UpdateLLMProvider extends ConfigEvent {
  final LLMProviderConfig provider;

  const UpdateLLMProvider(this.provider);
}

class ToggleMCPServer extends ConfigEvent {
  final MCPServer server;

  const ToggleMCPServer(this.server);
}

class AddMCPServer extends ConfigEvent {
  final MCPServer server;

  const AddMCPServer(this.server);
}

class DeleteMCPServer extends ConfigEvent {
  final String name;

  const DeleteMCPServer(this.name);
}

class TrustMCPServerEvent extends ConfigEvent {
  final String name;
  final String trustStatus;

  const TrustMCPServerEvent({required this.name, required this.trustStatus});
}

class SaveLLMModelEvent extends ConfigEvent {
  final LLMModel model;

  const SaveLLMModelEvent(this.model);
}

class DeleteLLMModelEvent extends ConfigEvent {
  final String id;

  const DeleteLLMModelEvent(this.id);
}

class ToggleLLMModelActiveEvent extends ConfigEvent {
  final String id;
  final bool isActive;

  const ToggleLLMModelActiveEvent({required this.id, required this.isActive});
}

class SelectModelEvent extends ConfigEvent {
  final String modelName;

  const SelectModelEvent(this.modelName);
}

class LoadSecuritySettings extends ConfigEvent {
  const LoadSecuritySettings();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoadSecuritySettings && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

class UpdateSecuritySettingsEvent extends ConfigEvent {
  final SecuritySettings settings;

  const UpdateSecuritySettingsEvent(this.settings);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateSecuritySettingsEvent &&
          runtimeType == other.runtimeType &&
          settings == other.settings;

  @override
  int get hashCode => settings.hashCode;
}

class AddSafeCommandEvent extends ConfigEvent {
  final String pattern;

  const AddSafeCommandEvent(this.pattern);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AddSafeCommandEvent &&
          runtimeType == other.runtimeType &&
          pattern == other.pattern;

  @override
  int get hashCode => pattern.hashCode;
}

class DeleteSafeCommandEvent extends ConfigEvent {
  final String id;

  const DeleteSafeCommandEvent(this.id);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeleteSafeCommandEvent &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
