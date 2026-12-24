// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/data/file_prompt_repository.dart';
import 'package:jun_client/src/features/chat/domain/prompt_repository.dart';
import 'package:jun_client/src/features/chat/domain/system_prompt.dart';

void main() {
  late Directory tempDir;
  late File tempFile;
  late FilePromptRepository repository;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('jun_prompts_test_');
    tempFile = File('${tempDir.path}/prompts.json');
    repository = FilePromptRepository(tempFile);
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('FilePromptRepository Tests', () {
    test('initially returns empty list when file does not exist (clean, no built-ins)', () async {
      final prompts = await repository.loadPrompts();
      expect(prompts, isEmpty);
    });

    test('saves and loads prompts successfully', () async {
      final prompt1 = SystemPrompt(
        id: 'p1',
        title: 'Go Expert',
        content: 'You are a Senior Go Architect.',
        createdAt: DateTime(2026, 1, 1),
      );

      await repository.savePrompt(prompt1);

      final loaded = await repository.loadPrompts();
      expect(loaded.length, 1);
      expect(loaded.first.id, 'p1');
      expect(loaded.first.title, 'Go Expert');
      expect(loaded.first.content, 'You are a Senior Go Architect.');
    });

    test('updating prompt with same ID replaces it', () async {
      final prompt1 = SystemPrompt(
        id: 'p1',
        title: 'Original Title',
        content: 'Original Content',
        createdAt: DateTime(2026, 1, 1),
      );
      await repository.savePrompt(prompt1);

      final updatedPrompt = SystemPrompt(
        id: 'p1',
        title: 'Updated Title',
        content: 'Updated Content',
        createdAt: DateTime(2026, 1, 1),
      );
      await repository.savePrompt(updatedPrompt);

      final loaded = await repository.loadPrompts();
      expect(loaded.length, 1);
      expect(loaded.first.title, 'Updated Title');
      expect(loaded.first.content, 'Updated Content');
    });

    test('deletes a prompt by ID', () async {
      final prompt1 = SystemPrompt(
        id: 'p1',
        title: 'Prompt 1',
        content: 'Content 1',
        createdAt: DateTime(2026, 1, 1),
      );
      final prompt2 = SystemPrompt(
        id: 'p2',
        title: 'Prompt 2',
        content: 'Content 2',
        createdAt: DateTime(2026, 1, 2),
      );
      await repository.savePrompt(prompt1);
      await repository.savePrompt(prompt2);

      expect((await repository.loadPrompts()).length, 2);

      await repository.deletePrompt('p1');

      final remaining = await repository.loadPrompts();
      expect(remaining.length, 1);
      expect(remaining.first.id, 'p2');
    });
  });

  group('corrupted store (C-B9)', () {
    SystemPrompt prompt(String id) => SystemPrompt(
      id: id,
      title: 'Prompt $id',
      content: 'content $id',
      createdAt: DateTime(2026, 1, 1),
    );

    List<File> backups() => tempDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.contains('.corrupt-'))
        .toList();

    test('is backed up and reported instead of being read as empty', () async {
      await tempFile.writeAsString('invalid json {[');

      await expectLater(
        repository.loadPrompts(),
        throwsA(isA<PromptStoreCorruptedException>()),
      );

      expect(backups(), hasLength(1));
      expect(backups().single.readAsStringSync(), 'invalid json {[');
      expect(
        await repository.loadPrompts(),
        isEmpty,
      ); // recovered, store usable
    });

    test(
      'saving after corruption never overwrites the original prompts',
      () async {
        // Used to: loadPrompts -> [] on corruption, then savePrompt wrote [new] over everything.
        const original =
            '[{"id":"p1","title":"kept","content":"x","createdAt":"oops"}]';
        await tempFile.writeAsString(original);

        await expectLater(
          repository.savePrompt(prompt('new')),
          throwsA(isA<PromptStoreCorruptedException>()),
        );
        expect(backups().single.readAsStringSync(), original);

        await repository.savePrompt(
          prompt('new'),
        ); // retry works on a clean store
        expect((await repository.loadPrompts()).map((p) => p.id), ['new']);
        expect(backups().single.readAsStringSync(), original);
      },
    );

    test('one malformed item is treated as corruption, not skipped', () async {
      await repository.savePrompt(prompt('p1'));
      final valid = tempFile.readAsStringSync();
      await tempFile.writeAsString(
        valid.replaceFirst(RegExp(r'\]\s*$'), ', 42]'),
      );

      await expectLater(
        repository.loadPrompts(),
        throwsA(isA<PromptStoreCorruptedException>()),
      );
      expect(backups(), hasLength(1));
    });
  });

  group('writes', () {
    test('concurrent saves do not lose updates', () async {
      // PromptBloc handlers run concurrently: two quick saves each read the list, then each
      // wrote back its own copy, dropping the other's prompt.
      await Future.wait([
        for (var i = 0; i < 20; i++)
          repository.savePrompt(
            SystemPrompt(
              id: 'p$i',
              title: 't$i',
              content: 'c$i',
              createdAt: DateTime(2026, 1, 1),
            ),
          ),
      ]);

      final ids = (await repository.loadPrompts()).map((p) => p.id).toSet();
      expect(ids, {for (var i = 0; i < 20; i++) 'p$i'});
    });

    test('leave no temporary files behind', () async {
      await repository.savePrompt(
        SystemPrompt(
          id: 'p1',
          title: 't',
          content: 'c',
          createdAt: DateTime(2026, 1, 1),
        ),
      );
      final names = tempDir.listSync().map((e) => e.uri.pathSegments.last);
      expect(names, ['prompts.json']);
    });
  });
}
