// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

/// A sealed class representing either a successful computation containing a value [S]
/// or a failed computation containing an exception [F].
sealed class Result<S, F extends Exception> {
  const Result();

  /// Executes [onSuccess] if this is [Success], or [onFailure] if this is [Failure].
  R when<R>({
    required R Function(S value) onSuccess,
    required R Function(F exception) onFailure,
  }) {
    return switch (this) {
      Success(value: final v) => onSuccess(v),
      Failure(exception: final e) => onFailure(e),
    };
  }
}

/// Represents a successful [Result] execution containing a value of type [S].
class Success<S, F extends Exception> extends Result<S, F> {
  final S value;
  const Success(this.value);
}

/// Represents a failed [Result] execution containing an exception of type [F].
class Failure<S, F extends Exception> extends Result<S, F> {
  final F exception;
  const Failure(this.exception);
}
