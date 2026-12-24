// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/domain/attachment_envelope.dart';
import 'package:jun_client/src/features/chat/domain/attachment_file.dart';
import 'package:jun_client/src/features/chat/domain/attachment_guardrail.dart';
import 'package:jun_client/src/features/chat/domain/compose_message.dart';
import 'package:jun_client/src/features/chat/domain/file_processor.dart';
import 'package:jun_client/src/features/chat/presentation/attachment_cubit.dart';

AttachedFile attached(String name, {String? path, String content = 'c'}) =>
    AttachedFile(
      id: '$name-$content',
      fileName: name,
      originalPath: path,
      fileType: AttachmentFileType.fromFileName(name),
      sizeBytes: content.length,
      processedContent: content,
    );

/// Returns [results] by file name; an [Exception] value is thrown instead. [gate], when set,
/// holds every call until completed.
class FakeFileProcessor implements AttachmentFileProcessor {
  final Map<String, Object> results;
  final Completer<void>? gate;
  final processedPaths = <String>[];
  final processedBytes = <String>[];

  FakeFileProcessor(this.results, {this.gate});

  Future<AttachedFile> _result(String name) async {
    await gate?.future;
    final r = results[name];
    if (r is Exception) throw r;
    return r as AttachedFile;
  }

  @override
  Future<AttachedFile> processFile(String filePath, {bool addToRag = true}) {
    processedPaths.add(filePath);
    return _result(filePath.split('/').last);
  }

  @override
  Future<AttachedFile> processBytes(
    String fileName,
    List<int> bytes, {
    String? filePath,
    bool addToRag = true,
  }) {
    processedBytes.add(fileName);
    return _result(fileName);
  }
}

void main() {
  group('AttachmentCubit', () {
    final a = attached('a.md', path: '/tmp/a.md');
    final b = attached('b.csv');

    blocTest<AttachmentCubit, AttachmentState>(
      'processes picked files by path or bytes while reporting progress',
      build: () => AttachmentCubit(
        fileProcessor: FakeFileProcessor({'a.md': a, 'b.csv': b}),
      ),
      act: (cubit) => cubit.addFiles(const [
        PickedAttachment(name: 'a.md', path: '/tmp/a.md'),
        PickedAttachment(name: 'b.csv', bytes: [1, 2]),
      ]),
      expect: () => [
        const AttachmentState(isProcessing: true),
        AttachmentState(attachments: [a, b]),
      ],
    );

    blocTest<AttachmentCubit, AttachmentState>(
      're-attaching the same file replaces it instead of duplicating it',
      build: () {
        final updated = attached('a.md', path: '/tmp/a.md', content: 'v2');
        return AttachmentCubit(
          fileProcessor: FakeFileProcessor({'a.md': updated}),
        );
      },
      seed: () => AttachmentState(attachments: [a, b]),
      act: (cubit) => cubit.addFiles(const [
        PickedAttachment(name: 'a.md', path: '/tmp/a.md'),
      ]),
      verify: (cubit) {
        expect(cubit.state.attachments.map((f) => f.fileName), [
          'b.csv',
          'a.md',
        ]);
        expect(cubit.state.attachments.last.processedContent, 'v2');
      },
    );

    blocTest<AttachmentCubit, AttachmentState>(
      'reports guardrail and read failures per file and keeps the valid ones',
      build: () => AttachmentCubit(
        fileProcessor: FakeFileProcessor({
          'a.md': a,
          'evil.md': const AttachmentGuardrailException(
            fileName: 'evil.md',
            violationType: GuardrailViolationType.promptInjection,
            reason: 'Prompt injection detected',
          ),
          'broken.csv': const FormatException('bad encoding'),
        }),
      ),
      act: (cubit) => cubit.addFiles(const [
        PickedAttachment(name: 'evil.md', path: '/tmp/evil.md'),
        PickedAttachment(name: 'a.md', path: '/tmp/a.md'),
        PickedAttachment(name: 'broken.csv', bytes: [0]),
        PickedAttachment(name: 'ghost.txt'), // neither path nor bytes
      ]),
      verify: (cubit) {
        expect(cubit.state.attachments, [a]);
        expect(cubit.state.isProcessing, isFalse);
        expect(cubit.state.rejections, [
          'evil.md: Prompt injection detected',
          'broken.csv: FormatException: bad encoding',
          'ghost.txt: Unable to read file bytes or path',
        ]);
      },
    );

    blocTest<AttachmentCubit, AttachmentState>(
      'a new batch clears the previous rejections',
      build: () =>
          AttachmentCubit(fileProcessor: FakeFileProcessor({'a.md': a})),
      seed: () => const AttachmentState(rejections: ['old.md: too large']),
      act: (cubit) => cubit.addFiles(const [
        PickedAttachment(name: 'a.md', path: '/tmp/a.md'),
      ]),
      verify: (cubit) => expect(cubit.state.rejections, isEmpty),
    );

    blocTest<AttachmentCubit, AttachmentState>(
      'toggles RAG indexing on one attachment only',
      build: () => AttachmentCubit(fileProcessor: FakeFileProcessor({})),
      seed: () => AttachmentState(attachments: [a, b]),
      act: (cubit) => cubit.toggleRag(b, false),
      expect: () => [
        AttachmentState(attachments: [a, b.copyWith(addToRag: false)]),
      ],
    );

    blocTest<AttachmentCubit, AttachmentState>(
      'removes one attachment, then clears the rest',
      build: () => AttachmentCubit(fileProcessor: FakeFileProcessor({})),
      seed: () => AttachmentState(attachments: [a, b]),
      act: (cubit) => cubit
        ..remove(a)
        ..clear(),
      expect: () => [
        AttachmentState(attachments: [b]),
        const AttachmentState(),
      ],
    );

    test(
      'composeAndClear returns the composed message and empties the tray',
      () async {
        final cubit = AttachmentCubit(
          fileProcessor: FakeFileProcessor({'a.md': a, 'b.csv': b}),
        );
        await cubit.addFiles(const [
          PickedAttachment(name: 'a.md', path: '/tmp/a.md'),
          PickedAttachment(name: 'b.csv', bytes: [1]),
        ]);
        cubit.toggleRag(b, false);

        final msg = cubit.composeAndClear('Compare these')!;

        expect(AttachmentEnvelope.parse(msg.content).userText, 'Compare these');
        expect(msg.ragAttachments, [a]);
        expect(msg.agent, ComposeMessageWithAttachments.defaultAgent);
        expect(cubit.state.attachments, isEmpty);
      },
    );

    test('composeAndClear with nothing to send changes nothing', () {
      final cubit = AttachmentCubit(fileProcessor: FakeFileProcessor({}));

      expect(cubit.composeAndClear('   '), isNull);
      expect(cubit.state, const AttachmentState());
    });

    test(
      'closing while files are processing does not emit afterwards',
      () async {
        final gate = Completer<void>();
        final cubit = AttachmentCubit(
          fileProcessor: FakeFileProcessor({'a.md': a}, gate: gate),
        );

        final pending = cubit.addFiles(const [
          PickedAttachment(name: 'a.md', path: '/tmp/a.md'),
        ]);
        await cubit.close();
        gate.complete();

        await expectLater(
          pending,
          completes,
        ); // emitting after close would throw
      },
    );
  });
}
