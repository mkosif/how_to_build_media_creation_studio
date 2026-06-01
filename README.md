# How To Build Media Creation Studio

**How To Build Media Creation Studio** is a HarmonyOS wearable codelab for a compact media recording and generation workflow.
The project starts from a clean scaffold for learning MediaKit recording, thumbnail extraction, and streaming source loading.

# Preview

<div>
  <img src="screenshots/1.png" width="24%" />
  <img src="screenshots/2.png" width="24%" />
  <img src="screenshots/3.png" width="24%" />
  <img src="screenshots/4.png" width="24%" />
</div>

# Use Cases

- **Voice notes:** Capture short audio notes with wearable-friendly controls and storage-aware defaults.
- **Video clips:** Record quick clips from the wrist and prepare frame previews for review.
- **Cloud backup:** Prepare streaming upload flows for custom media sources and progressive loading.

# Technology

## Stack

- **Languages**: ArkTS, ArkUI
- **Frameworks**: HarmonyOS SDK 6.0.1
- **Tools**: DevEco Studio NEXT
- **Libraries**:
  - `@kit.MediaKit`
  - `@kit.ArkUI`
  - `@kit.PerformanceAnalysisKit`

# Directory Structure

```text
entry/src/main/ets/
+-- entryability/
|   +-- EntryAbility.ets
+-- entrybackupability/
|   +-- EntryBackupAbility.ets
+-- pages/
    +-- Index.ets
```

# Constraints and Restrictions

## Supported Devices

- Huawei Watch 5
- DevEco Studio Simulator

# License

**How To Build Media Creation Studio** is distributed under the terms of the MIT License.

See the [LICENSE](/LICENSE) for more information.
