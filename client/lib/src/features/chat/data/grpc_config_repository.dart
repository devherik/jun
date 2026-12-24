// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import '../../../../src/core/grpc/daemon_client.dart';
import '../../../../src/core/utils/result.dart';
import '../domain/config_repository.dart';
import '../domain/entities/entities.dart';
import 'mappers/daemon_mapper.dart';

/// Concrete implementation of [ConfigRepository] delegating to [DaemonClient],
/// mapping protobuf payloads to pure domain entities, and wrapping output in [Result] containers.
class GrpcConfigRepository implements ConfigRepository {
  final DaemonClient _client;

  GrpcConfigRepository(this._client);

  @override
  Future<Result<List<LLMProviderConfig>, Exception>> listLLMProviders() async {
    try {
      final response = await _client.listLLMProviders();
      return Success(
        response.providers
            .map(DaemonMapper.toDomainLLMProviderConfig)
            .toList(growable: false),
      );
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> saveLLMProvider(
    LLMProviderConfig provider,
  ) async {
    try {
      await _client.saveLLMProvider(
        DaemonMapper.toProtoLLMProviderConfig(provider),
      );
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteLLMProvider(String id) async {
    try {
      await _client.deleteLLMProvider(id);
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<List<LLMModel>, Exception>> listLLMModels({
    String? providerId,
    bool activeOnly = false,
  }) async {
    try {
      final response = await _client.listLLMModels(
        providerId: providerId,
        activeOnly: activeOnly,
      );
      return Success(
        response.models
            .map(DaemonMapper.toDomainLLMModel)
            .toList(growable: false),
      );
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> saveLLMModel(LLMModel model) async {
    try {
      await _client.saveLLMModel(DaemonMapper.toProtoLLMModel(model));
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteLLMModel(String id) async {
    try {
      await _client.deleteLLMModel(id);
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> setLLMModelActive({
    required String id,
    required bool isActive,
  }) async {
    try {
      await _client.setLLMModelActive(id: id, isActive: isActive);
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<List<MCPServer>, Exception>> listMCPServers() async {
    try {
      final response = await _client.listMCPServers();
      return Success(
        response.servers
            .map(DaemonMapper.toDomainMCPServer)
            .toList(growable: false),
      );
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> saveMCPServer(MCPServer server) async {
    try {
      await _client.saveMCPServer(DaemonMapper.toProtoMCPServer(server));
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteMCPServer(String name) async {
    try {
      await _client.deleteMCPServer(name);
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> syncConfiguration() async {
    try {
      await _client.syncConfiguration();
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> trustMCPServer({
    required String name,
    required String trustStatus,
  }) async {
    try {
      await _client.trustMCPServer(name: name, trustStatus: trustStatus);
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<SecuritySettings, Exception>> getSecuritySettings() async {
    try {
      final settings = await _client.getSecuritySettings();
      return Success(DaemonMapper.toDomainSecuritySettings(settings));
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<SecuritySettings, Exception>> updateSecuritySettings(
    SecuritySettings settings,
  ) async {
    try {
      final updated = await _client.updateSecuritySettings(
        DaemonMapper.toProtoSecuritySettings(settings),
      );
      return Success(DaemonMapper.toDomainSecuritySettings(updated));
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<List<SafeCommand>, Exception>> listSafeCommands() async {
    try {
      final res = await _client.listSafeCommands();
      return Success(
        res.commands
            .map(DaemonMapper.toDomainSafeCommand)
            .toList(growable: false),
      );
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<SafeCommand, Exception>> addSafeCommand(String pattern) async {
    try {
      final created = await _client.addSafeCommand(pattern);
      return Success(DaemonMapper.toDomainSafeCommand(created));
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteSafeCommand(String id) async {
    try {
      await _client.deleteSafeCommand(id);
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }
}
