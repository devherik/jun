# Domain Model: Core Entities and Use Cases

## 1. Core Bounds
The domain covers the orchestrating logic of a daily-driver conversational and agentic workflow. It completely abstracts data sources (disk, network, subprocesses) using explicit interface abstractions (Repositories/Gateways).

## 2. Entities (Pure Data Models)

### ChatSession
Represents an isolated chronological sequence of communication between a human and an artificial identity.
*   `ID` (UUID)
*   `Title` (String)
*   `CreatedAt` (Timestamp)
*   `SystemPromptOverride` (String)

### Message
An immutable entry within a ChatSession.
*   `ID` (UUID)
*   `SessionID` (UUID)
*   `Sender` (Enum: USER, AGENT, SYSTEM, TOOL)
*   `Content` (String)
*   `Timestamp` (Timestamp)

### Agent
An orchestration persona capable of recursive task execution.
*   `ID` (String)
*   `Name` (String)
*   `SystemInstructions` (String)
*   `AllowedTools` (List of ToolDefinitions)

### ToolDefinition
The structural schema declaration of a function an Agent can request to invoke.
*   `Name` (String)
*   `Description` (String)
*   `InputSchemaJSON` (String / JSON Schema)

### MCPServer
An external capability provider configured by the user.
*   `Name` (String)
*   `Transport` (Enum: STDIO, SSE)
*   `ExecutionPath` (String)
*   `Args` (List of Strings)
*   `IsActive` (Boolean)

### LLMProviderConfig
Represents user-configured external LLM credentials and endpoints (BYOK).
*   `ID` (String/UUID)
*   `Provider` (Enum: GEMINI, OPENAI, ANTHROPIC, OLLAMA, CUSTOM)
*   `APIKey` (String)
*   `BaseURL` (String, optional)
*   `IsActive` (Boolean)

### LLMCallTelemetry
Telemetry record for an execution cycle with an LLM.
*   `ID` (String/UUID)
*   `SessionID` (String/UUID, optional)
*   `Model` (String)
*   `PromptTokens` (Integer)
*   `CompletionTokens` (Integer)
*   `TotalTokens` (Integer)
*   `DurationMs` (Integer)
*   `CreatedAt` (Timestamp)

### ToolCallTelemetry
Telemetry record for an execution cycle of an MCP tool.
*   `ID` (String/UUID)
*   `SessionID` (String/UUID, optional)
*   `LLMCallID` (String/UUID, optional)
*   `ToolName` (String)
*   `Arguments` (String/JSON)
*   `Status` (Enum: SUCCESS, FAILURE, TIMEOUT)
*   `DurationMs` (Integer)
*   `CreatedAt` (Timestamp)

---

## 3. Use Cases (Business Logic Interactors)

### Use Case 1: ExecuteAgentWorkflow
*   **Trigger:** User sends a query or tasks an agent.
*   **Flow:**
    1. Retrieve the `ChatSession` history.
    2. Prompt the local LLM with the history, system instructions, and available `ToolDefinitions`.
    3. Parse the LLM output into a deterministic decision: `EmitToken`, `InvokeTool`, or `FinalizeResponse`.
    4. If `InvokeTool` is chosen, delegate execution to the designated `MCPServer`.
    5. Feed the tool output back into the loop until a final answer is derived.
*   **Boundary Outputs:** Continuous execution telemetry stream passed to the outer UI layer.

### Use Case 2: SynchronizeConfiguration
*   **Trigger:** Application initialization or manual configuration update.
*   **Flow:**
    1. Read configuration state from the physical repository (`config.json`).
    2. Validate all server transport definitions against domain rules.
    3. Re-initialize active connection pools for `stdio` and `SSE` processes.
    4. Gracefully terminate decommissioned server instances.

### Use Case 3: ArchiveChatSession
*   **Trigger:** Conversational updates or explicit user request.
*   **Flow:**
    1. Commit the immutable text content and tracking states directly into the data persistence engine.
    2. Enforce historical indexing limits to optimize subsequent warm lookups.
