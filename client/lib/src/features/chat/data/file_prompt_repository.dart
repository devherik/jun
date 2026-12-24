// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/prompt_repository.dart';
import '../domain/system_prompt.dart';

/// Concrete implementation of [PromptRepository] using a local JSON file.
class FilePromptRepository implements PromptRepository {
  final File file;

  /// Tail of the operation queue: every read-modify-write runs after the previous one finished.
  /// PromptBloc handles events concurrently, and two interleaved saves used to each write back
  /// their own copy of the list, dropping each other's prompts.
  Future<void> _queue = Future.value();

  FilePromptRepository([File? file]) : file = file ?? _getDefaultFile();

  static File _getDefaultFile() {
    final home =
        Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'] ??
        '.';
    final dir = Directory('$home/.jun');
    if (!dir.existsSync()) {
      try {
        dir.createSync(recursive: true);
      } catch (_) {}
    }
    return File('${dir.path}/system_prompts.json');
  }

  @override
  Future<List<SystemPrompt>> loadPrompts() => _serialized(_read);

  @override
  Future<void> savePrompt(SystemPrompt prompt) => _serialized(() async {
    final list = await _read();
    final index = list.indexWhere((p) => p.id == prompt.id);
    if (index >= 0) {
      list[index] = prompt;
    } else {
      list.add(prompt);
    }
    await _writeList(list);
  });

  @override
  Future<void> deletePrompt(String id) => _serialized(() async {
    final list = await _read();
    list.removeWhere((p) => p.id == id);
    await _writeList(list);
  });

  Future<T> _serialized<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Reads the store. A missing or blank file is an empty store; anything unparseable (including a
  /// single malformed entry) is corruption: the file is moved aside and reported, never treated as
  /// empty — the next save would otherwise overwrite every prompt.
  Future<List<SystemPrompt>> _read() async {
    if (!await file.exists()) {
      return [];
    }
    final content = await file.readAsString();
    if (content.trim().isEmpty) {
      return [];
    }
    try {
      final decoded = jsonDecode(content);
      if (decoded is! List) {
        throw const FormatException('expected a JSON list of prompts');
      }
      return decoded
          .map((item) => SystemPrompt.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      final backup = await _moveAside();
      throw PromptStoreCorruptedException(backup.path, e);
    }
  }

  Future<File> _moveAside() async {
    final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(':', '-');
    return file.rename('${file.path}.corrupt-$stamp');
  }

  /// Writes atomically: a crash mid-write leaves the previous file intact instead of a truncated
  /// one, which the next load would have to treat as corrupted.
  Future<void> _writeList(List<SystemPrompt> list) async {
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    final data = const JsonEncoder.withIndent('  ')
        .convert(list.map((p) => p.toJson()).toList());
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(data, flush: true);
    await tmp.rename(file.path);
  }
}
