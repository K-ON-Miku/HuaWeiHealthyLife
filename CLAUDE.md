# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

健康生活 (Healthy Life) — a HarmonyOS application for tracking daily health habits. Built with ArkTS declarative UI and HarmonyOS relational database (RDB). Users create up to 6 health tasks (wake up early, drink water, eat apples, smile, brush teeth, sleep early), clock in daily, earn streak achievements, and view history.

- **Bundle**: `com.huawei.healthylife`
- **Platform**: HarmonyOS 6.0.2 Release+ (targetSdkVersion 6.0.2(22))
- **DevEco Studio**: 6.0.2 Release+
- **Permissions**: `ohos.permission.PUBLISH_AGENT_REMINDER` (background agent reminders)

## Build & Development

```bash
# Build the project (via Hvigor CLI)
hvigorw assembleHap --mode module -p product=default -p buildMode=debug

# Or within DevEco Studio: Build → Build Hap(s)/APP(s)

# Run CodeLinter (static analysis)
# In DevEco Studio: Analyze → Code Linter
```

## Architecture: Three-Module Structure

```
products/default/     →  Entry module (the application shell)
features/healthylife/ →  Feature module (all business UI + logic)
commons/common/       →  Shared library (database, models, utilities)
```

### Dependency graph
```
products/default → features/healthylife → commons/common
products/default → commons/common (direct)
```

### Navigation flow
`EntryAbility` loads `SplashPage` → `AdvertisingPage` → `Index` → wraps `HealthyLifePage`

`HealthyLifePage` ([features/healthylife/.../pages/HealthyLifePage.ets](features/healthylife/src/main/ets/pages/HealthyLifePage.ets)) is the real app root. It uses `Navigation` + `Tabs` with two tabs: **Home** (health tracking) and **Mine** (achievements/settings). Page navigation within tabs uses `NavPathStack.pushPathByName` with named routes (e.g., `AddTaskComponent`, `EditTaskComponent`).

### State architecture

- **@Provide/@Consume** passes three stores down the component tree: `HomeStore`, `AchievementStore`, and `pageStack` (NavPathStack). All declared in `HealthyLifePage` with `@Provide`.
- **`HomeStore`** (`@Observed`) — holds the current 3-week calendar window, selected day, and day's task list. Initialized from RDB in `initCurrentDateInfo()`.
- **`AchievementStore`** (`@Observed`) — holds consecutive/max streak counters and today's completion status. Persisted via `PreferencesUtils` (Key-Value preferences).
- **`AppStorage`** — used for app-wide singletons (e.g., shared state between pages and Form widgets).

### Database layer (`commons/common`)

RDB with 4 tables, all managed through a static `RdbUtils` singleton:

| Table | Purpose |
|-------|---------|
| `dayInfo` | Per-day summary: date, targetTaskNum, finTaskNum |
| `taskInfo` | Task definitions: isOpen, targetValue, alert settings, reminderId |
| `dayTaskInfo` | Per-day per-task records: date + taskId, finValue, isDone |
| `formInfo` | Service widget metadata: formId, formName, formDimension |

Each table has a dedicated API class implementing the `TableApi<T>` interface (`DayInfoApi`, `TaskInfoApi`, `DayTaskInfoApi`, `FormInfoApi`). All are exported as singletons.

`EntryAbility.onCreate()` initializes `RdbUtils.createRdb()` → creates all tables → `TaskInfoApi.checkDefaultTask()` seeds 6 default tasks → `PreferencesUtils.getPreferencesFromStorage()`.

### Service widgets (ArkTS cards)

Two card types in `products/default`:
- **AgencyCard** (1×2) — task list widget
- **ProgressCard** (2×2) — task completion progress widget

Both use `DefaultFormAbility` as their FormAbility entry point.

## Key Patterns

- **MVVM-like**: `viewmodel/` holds `@Observed` store classes; `views/` contains `@Component` structs that consume them.
- **Custom dialogs**: Dialog params classes in `viewmodel/dialog/`, view implementations in `views/dialog/`.
- **Task clocking logic**: `TaskInfoApi.clockTask()` handles step-based vs. one-shot completion, updates both `taskInfo` and `dayTaskInfo` tables, then calls `DayInfoApi.updateDayByTaskStatus()` to recalculate daily progress.
- **Achievement checking**: `updateAchievementStore()` in `AchievementStore.ets` is called after each task status change. When all tasks are done and today wasn't already counted, it increments the streak and checks against achievement milestones (3/7/30/50/73/99 days).

## Code Linter

Configuration in `code-linter.json5`. Only scans `.ets` files. Uses `@performance/recommended` and `@typescript-eslint/recommended` rule sets, plus strict security rules for cryptographic APIs.
