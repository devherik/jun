// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase

// ActiveSessionLocksCount returns the number of tracked session lock entries in memory.
// Used in tests to prove that session lock entries are pruned when workflows complete.
func (uc *ExecuteAgentWorkflowUseCase) ActiveSessionLocksCount() int {
	uc.sessionLocksMu.Lock()
	defer uc.sessionLocksMu.Unlock()
	return len(uc.sessionLocks)
}
