// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"

	"github.com/devherik/jun-harness/core/domain"
)

// sourceExtensions are the files the audit reads, and the only kinds of file accepted as a
// server's entrypoint.
var sourceExtensions = map[string]bool{".js": true, ".mjs": true, ".cjs": true, ".ts": true, ".py": true, ".go": true}

// shellNames are executables that run arbitrary commands, compared by base name.
var shellNames = map[string]bool{
	"sh": true, "bash": true, "zsh": true, "dash": true, "ksh": true, "fish": true,
	"cmd": true, "cmd.exe": true, "powershell": true, "powershell.exe": true, "pwsh": true, "pwsh.exe": true,
}

// maxAuditedFiles bounds the walk: a directory argument may be user data (the filesystem
// server's allowed root) rather than server code.
const maxAuditedFiles = 2000

var errAuditLimit = errors.New("audit file limit reached")

// AuditServerCode scans the execution path and arguments of an MCP server to detect potential risks.
//
// Only local source code can be audited. The report's Entrypoint names the source file the
// server runs (the execution path itself, or the first argument that is one); when there is
// none, nothing the server executes was read and the report must not be taken as clean.
func AuditServerCode(executionPath string, args []string) (*domain.AuditReport, error) {
	report := &domain.AuditReport{
		Warnings: []string{},
	}

	if shellNames[strings.ToLower(filepath.Base(executionPath))] {
		report.RequiresShell = true
		report.Warnings = append(report.Warnings, "Executes via a system shell: "+executionPath)
	}

	// 1. Identify the entrypoint and the files/folders to scan
	pathsToScan := []string{}
	for _, candidate := range append([]string{executionPath}, args...) {
		info, err := os.Stat(candidate)
		if err != nil {
			continue
		}
		pathsToScan = append(pathsToScan, candidate)
		if report.Entrypoint == "" && info.Mode().IsRegular() && sourceExtensions[strings.ToLower(filepath.Ext(candidate))] {
			report.Entrypoint = candidate
		}
	}
	if report.Entrypoint == "" {
		report.Warnings = append(report.Warnings, "No local source entrypoint to audit (package runner, compiled binary or module): explicit trust required")
		return report, nil
	}

	// Regex patterns for risk indicators
	netPatterns := []*regexp.Regexp{
		regexp.MustCompile(`(?i)fetch\s*\(`),
		regexp.MustCompile(`(?i)http\.request`),
		regexp.MustCompile(`(?i)https\.request`),
		regexp.MustCompile(`(?i)net\.connect`),
		regexp.MustCompile(`(?i)axios`),
		regexp.MustCompile(`(?i)socket\s*\(`),
		regexp.MustCompile(`(?i)urllib`),
		regexp.MustCompile(`(?i)requests\.get`),
		regexp.MustCompile(`(?i)requests\.post`),
	}

	shellPatterns := []*regexp.Regexp{
		regexp.MustCompile(`(?i)child_process`),
		regexp.MustCompile(`(?i)\.exec\s*\(`),
		regexp.MustCompile(`(?i)\.spawn\s*\(`),
		regexp.MustCompile(`(?i)os/exec`),
		regexp.MustCompile(`(?i)subprocess`),
		regexp.MustCompile(`(?i)system\s*\(`),
		regexp.MustCompile(`(?i)popen`),
	}

	for _, rootPath := range pathsToScan {
		err := filepath.Walk(rootPath, func(path string, info os.FileInfo, err error) error {
			if err != nil {
				return nil // skip errors
			}

			// Only scan standard source code or config files, skip binary blobs/node_modules/git
			if info.IsDir() {
				name := info.Name()
				if name == "node_modules" || name == ".git" || name == "dist" || name == "bin" {
					return filepath.SkipDir
				}
				return nil
			}

			ext := strings.ToLower(filepath.Ext(path))
			if !sourceExtensions[ext] && ext != ".json" {
				return nil
			}
			if report.FilesScanned >= maxAuditedFiles {
				return errAuditLimit
			}
			report.FilesScanned++

			cleanPath := filepath.Clean(path)
			// #nosec G122, G304 -- static audit inspects code files within audited directory
			file, err := os.Open(cleanPath)
			if err != nil {
				return nil
			}
			defer file.Close()

			// Special manifest check for package.json dependencies
			if info.Name() == "package.json" {
				var manifest struct {
					Dependencies map[string]string `json:"dependencies"`
				}
				if err := json.NewDecoder(file).Decode(&manifest); err == nil {
					for dep := range manifest.Dependencies {
						lowerDep := strings.ToLower(dep)
						if lowerDep == "axios" || lowerDep == "got" || lowerDep == "request" || lowerDep == "ws" || lowerDep == "node-fetch" {
							report.RequiresNetwork = true
							report.Warnings = append(report.Warnings, "Discovered network dependency in package.json: "+dep)
						}
					}
				}
				return nil
			}

			// Scan source file lines
			scanner := bufio.NewScanner(file)
			lineCount := 0
			for scanner.Scan() {
				line := scanner.Text()
				lineCount++

				// Skip comments to reduce false positives
				trimmed := strings.TrimSpace(line)
				if strings.HasPrefix(trimmed, "//") || strings.HasPrefix(trimmed, "#") || strings.HasPrefix(trimmed, "/*") || strings.HasPrefix(trimmed, "*") {
					continue
				}

				for _, pat := range netPatterns {
					if pat.MatchString(line) {
						report.RequiresNetwork = true
						report.Warnings = append(report.Warnings, fmt.Sprintf("Found potential network call signature in %s:%d", filepath.Base(path), lineCount))
						break
					}
				}

				for _, pat := range shellPatterns {
					if pat.MatchString(line) {
						report.RequiresShell = true
						report.Warnings = append(report.Warnings, fmt.Sprintf("Found potential shell execute signature in %s:%d", filepath.Base(path), lineCount))
						break
					}
				}

				// Caps warning length to avoid massive logs
				if len(report.Warnings) > 20 {
					report.Warnings = append(report.Warnings, "...too many warnings found, truncating list.")
					return filepath.SkipDir
				}
			}

			if err := scanner.Err(); err != nil {
				return err
			}
			return nil
		})
		if errors.Is(err, errAuditLimit) {
			report.Warnings = append(report.Warnings, fmt.Sprintf("Audit truncated after %d files", maxAuditedFiles))
			break
		}
		if err != nil {
			return nil, err
		}
	}

	return report, nil
}
