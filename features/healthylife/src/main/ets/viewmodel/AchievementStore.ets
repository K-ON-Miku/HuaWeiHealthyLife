/*
 *
 *  * Copyright (c) 2025 Huawei Device Co., Ltd.
 *  * Licensed under the Apache License, Version 2.0 (the "License");
 *  * you may not use this file except in compliance with the License.
 *  * You may obtain a copy of the License at
 *  *
 *  *     http://www.apache.org/licenses/LICENSE-2.0
 *  *
 *  * Unless required by applicable law or agreed to in writing, software
 *  * distributed under the License is distributed on an "AS IS" BASIS,
 *  * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 *  * See the License for the specific language governing permissions and
 *  * limitations under the License.
 *
 */

import { JSON } from '@kit.ArkTS';
import { relationalStore } from '@kit.ArkData';
import { CommonConstants as Const } from 'common';
import { AchievementList, getAchievementDoneIndex } from '../model/AchievementModel';
import { TaskInfoDialogParams } from './dialog/TaskInfoDialogParams';
import { PreferencesUtils } from 'common/src/main/ets/utils/PreferencesUtils';
import { RdbUtils } from 'common/src/main/ets/database/RdbUtils';
import { openAchievementCustomDialog } from '../views/dialog/AchievementDialog';

/*
 * Global achievement information storage.
 */
@Observed
export class AchievementStore {
  public maxConsecutiveDays: number;
  public currentConsecutiveDays: number;
  public currentDayStatus: boolean;

  constructor(maxConsecutiveDays: number, currentConsecutiveDays: number, currentDayStatus: boolean) {
    this.maxConsecutiveDays = maxConsecutiveDays;
    this.currentConsecutiveDays = currentConsecutiveDays;
    this.currentDayStatus = currentDayStatus;
  }
}

/*
 * Initialize global achievement information.
 */
export async function initAchievementStore() {
  const maxConsecutiveDays = Number(await PreferencesUtils.getPreference(Const.MAX_CONSECUTIVE_DAYS));
  const currentConsecutiveDays = Number(await PreferencesUtils.getPreference(Const.CURRENT_CONSECUTIVE_DAYS));
  const currentDayStatusStr: string = await PreferencesUtils.getPreference(Const.CURRENT_DAY_STATUS);
  const currentDayStatus = JSON.parse(currentDayStatusStr) as boolean;
  // Scan historical data to unlock any already-met achievements (no popup animation).
  await initTaskAchievementsFromHistory();
  return new AchievementStore(maxConsecutiveDays, currentConsecutiveDays, currentDayStatus)
}

/*
 * Update the information when the achievement information changes.
 * @param { TaskInfoDialogParams } params Task info for clock custom dialog parameters.
 */
export async function updateAchievementStore(params: TaskInfoDialogParams) {
  //Judge whether all tasks are completed that day, and return if not.
  const dayInfo = params.homeStore.weekList[params.homeStore.selectedDay];
  if (dayInfo.finTaskNum < dayInfo.targetTaskNum || params.achievementStore.currentDayStatus) {
    return;
  }

  // If all tasks have been completed that day, the number of consecutive days of completion is added to the user preferences.
  params.achievementStore.currentConsecutiveDays += 1;
  await PreferencesUtils.putPreference(Const.CURRENT_CONSECUTIVE_DAYS,
    String(params.achievementStore.currentConsecutiveDays));
  params.achievementStore.currentDayStatus = true;
  await PreferencesUtils.putPreference(Const.CURRENT_DAY_STATUS, String(params.achievementStore.currentDayStatus));

  // Determine whether the current number of consecutive days exceeds the maximum number of consecutive days.
  if (params.achievementStore.currentConsecutiveDays > params.achievementStore.maxConsecutiveDays) {
    // If it exceeds, synchronize the global storage and user preference content to update.
    params.achievementStore.maxConsecutiveDays = params.achievementStore.currentConsecutiveDays;
    await PreferencesUtils.putPreference(Const.MAX_CONSECUTIVE_DAYS,
      String(params.achievementStore.maxConsecutiveDays));
    // Get the achievement for a specified number of days, and if so, open a pop-up window to display the achievement animation.
    const achievementDoneIndex = getAchievementDoneIndex(params.achievementStore.maxConsecutiveDays);
    if (achievementDoneIndex !== -1) {
      openAchievementCustomDialog(params.uIContext, achievementDoneIndex);
    }
  }
}

/*
 * Get the list of unlocked achievement indices from Preferences.
 * @returns { Promise<number[]> } Array of unlocked achievement indices.
 */
export async function getUnlockedAchievements(): Promise<number[]> {
  const str = await PreferencesUtils.getPreference(Const.UNLOCKED_ACHIEVEMENTS);
  if (!str || str === '' || str === 'default') {
    return [];
  }
  try {
    return JSON.parse(str) as number[];
  } catch (e) {
    return [];
  }
}

/*
 * Unlock an achievement and persist it to Preferences.
 * @param { number } index Achievement index in AchievementList.
 */
export async function unlockAchievement(index: number): Promise<void> {
  const unlocked = await getUnlockedAchievements();
  if (!unlocked.includes(index)) {
    unlocked.push(index);
    await PreferencesUtils.putPreference(Const.UNLOCKED_ACHIEVEMENTS, JSON.stringify(unlocked));
  }
}

/*
 * Check whether a task achievement or overachievement has been triggered,
 * and unlock it if so. Returns the index of the newly unlocked achievement, or -1.
 * @param { number } taskId The task ID.
 * @param { number } percentage The current completion percentage (finValue / targetValue * 100).
 * @param { number } step The step value of the task (0 for one-shot tasks, >0 for increment-based).
 * @param { UIContext } uiContext The UI context for showing the achievement dialog.
 * @returns { Promise<number> } The index of the newly unlocked achievement, or -1.
 */
export async function checkAndUnlockTaskAchievement(taskId: number, percentage: number, step: number, uiContext: UIContext): Promise<number> {
  const unlocked = await getUnlockedAchievements();

  // Check task_complete achievements (100% = first time completing this task) — applies to all tasks.
  if (percentage >= 100) {
    for (let i = 0; i < AchievementList.length; i++) {
      const item = AchievementList[i];
      if (item.type === 'task_complete' && item.taskId === taskId && !unlocked.includes(i)) {
        await unlockAchievement(i);
        openAchievementCustomDialog(uiContext, i);
        return i;
      }
    }
  }

  // Check overachievement (200%, 300%, 400%) — only for step-based tasks, per-task.
  if (step > 0) {
    const thresholds = [200, 300, 400];
    for (const threshold of thresholds) {
      if (percentage >= threshold) {
        for (let i = 0; i < AchievementList.length; i++) {
          const item = AchievementList[i];
          if (item.type === 'overachievement' && item.level === threshold && item.taskId === taskId && !unlocked.includes(i)) {
            await unlockAchievement(i);
            openAchievementCustomDialog(uiContext, i);
            return i;
          }
        }
      }
    }
  }

  return -1;
}

/*
 * Scan historical dayTaskInfo records and unlock any achievements that were already met
 * before the achievement system was introduced. Runs once at app startup (no popup).
 */
async function initTaskAchievementsFromHistory(): Promise<void> {
  const unlocked = await getUnlockedAchievements();
  if (!RdbUtils.rdbStore) {
    return;
  }

  // 1. Task completion achievements: any day with isDone=true
  try {
    const doneSql = 'SELECT DISTINCT taskId FROM dayTaskInfo WHERE isDone = 1';
    const doneTaskIds: number[] = [];
    const doneRs = await RdbUtils.rdbStore.querySql(doneSql);
    while (doneRs.goToNextRow()) {
      doneTaskIds.push(doneRs.getValue(0) as number);
    }
    doneRs.close();

    for (const taskId of doneTaskIds) {
      for (let i = 0; i < AchievementList.length; i++) {
        const item = AchievementList[i];
        if (item.type === 'task_complete' && item.taskId === taskId && !unlocked.includes(i)) {
          await unlockAchievement(i);
          unlocked.push(i);
        }
      }
    }
  } catch (e) {
    // Ignore errors during history scan.
  }

  // 2. Overachievement: for each step-based task, find max completion percentage in history
  const stepTaskIds = [1, 2, 3, 4, 6];  // 喝水, 吃苹果, 每日微笑, 每日刷牙, 跑步
  const thresholds = [200, 300, 400];
  for (const taskId of stepTaskIds) {
    try {
      let maxPct = 0;
      const sql = `SELECT targetValue, finValue FROM dayTaskInfo WHERE taskId = ${taskId} AND targetValue != '' AND finValue != ''`;
      const rs = await RdbUtils.rdbStore.querySql(sql);
      while (rs.goToNextRow()) {
        const targetValue = Number(rs.getValue(0) as string);
        const finValue = Number(rs.getValue(1) as string);
        if (targetValue > 0) {
          const pct = Math.floor((finValue / targetValue) * 100);
          if (pct > maxPct) {
            maxPct = pct;
          }
        }
      }
      rs.close();

      for (const threshold of thresholds) {
        if (maxPct >= threshold) {
          for (let i = 0; i < AchievementList.length; i++) {
            const item = AchievementList[i];
            if (item.type === 'overachievement' && item.level === threshold && item.taskId === taskId &&
              !unlocked.includes(i)) {
              await unlockAchievement(i);
              unlocked.push(i);
            }
          }
        }
      }
    } catch (e) {
      // Ignore errors during history scan.
    }
  }
}